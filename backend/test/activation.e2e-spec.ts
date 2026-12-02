import { Role } from '@prisma/client';
import request from 'supertest';
import { ACTIVATION_GLOBAL_FAILURES_PER_MINUTE } from '../src/modules/auth/activation.service';
import { TestApp, createTestApp } from './support/app';
import { resetDatabase } from './support/database';
import {
  activateMember,
  bearer,
  createAndLogin,
  createMemberViaApi,
  login,
  seedTestBase,
  Session,
  signInWithCode,
} from './support/fixtures';

// 2026-11-19 12:00 in La Paz
const NOW = '2026-11-19T16:00:00.000Z';
const MINUTE = 60_000;
const DAY = 24 * 60 * MINUTE;

describe('Member activation codes and single session (e2e)', () => {
  let t: TestApp;
  let admin: Session;
  const http = () => request(t.app.getHttpServer());

  beforeAll(async () => {
    t = await createTestApp({ now: NOW });
    await resetDatabase(t.prisma);
    await seedTestBase(t.prisma);
    admin = (await createAndLogin(t.app, t.prisma, Role.ADMIN)).session;
  });

  beforeEach(() => t.clock!.set(NOW));

  afterAll(async () => {
    await t.app.close();
  });

  async function newCode(memberId: string): Promise<string> {
    const res = await http()
      .post(`/api/v1/admin/members/${memberId}/activation-code`)
      .set(...bearer(admin.accessToken))
      .expect(200);
    return res.body.activationCode as string;
  }

  describe('[R-46] codes', () => {
    it('are single use', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      await signInWithCode(t.app, m.activationCode);
      const res = await http()
        .post('/api/v1/auth/activate')
        .send({ code: m.activationCode })
        .expect(401);
      expect(res.body.code).toBe('INVALID_ACTIVATION_CODE');
    });

    it('expire after 15 minutes', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      t.clock!.advanceMs(15 * MINUTE + 1000);
      await http().post('/api/v1/auth/activate').send({ code: m.activationCode }).expect(401);
    });

    it('still work just before 15 minutes, typed with a dash and lowercase', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      t.clock!.advanceMs(14 * MINUTE);
      const code = m.activationCode.toLowerCase();
      await http()
        .post('/api/v1/auth/activate')
        .send({ code: `${code.slice(0, 2)}-${code.slice(2)}` })
        .expect(200);
    });

    it('a new code voids the previous unused one', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      const second = await newCode(m.id);
      await http().post('/api/v1/auth/activate').send({ code: m.activationCode }).expect(401);
      await http().post('/api/v1/auth/activate').send({ code: second }).expect(200);
    });

    it('are stored only as a hash', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      const rows = await t.prisma.activationCode.findMany({ where: { userId: m.id } });
      expect(rows).toHaveLength(1);
      expect(rows[0].codeHash).not.toContain(m.activationCode);
      expect(rows[0].codeHash).toMatch(/^[0-9a-f]{64}$/);
    });

    it('an inactive member cannot activate', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      await t.prisma.user.update({ where: { id: m.id }, data: { isActive: false } });
      const res = await http()
        .post('/api/v1/auth/activate')
        .send({ code: m.activationCode })
        .expect(403);
      expect(res.body.code).toBe('ACCOUNT_INACTIVE');
    });

    it('only an admin can generate one', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      const member = await activateMember(t.app, m);
      await http()
        .post(`/api/v1/admin/members/${m.id}/activation-code`)
        .set(...bearer(member.accessToken))
        .expect(403);
    });
  });

  describe('[R-47] members do not use passwords', () => {
    it('password login with correct member credentials → 403 MEMBER_USE_ACTIVATION_CODE', async () => {
      const { user } = await createAndLogin(t.app, t.prisma, Role.MEMBER);
      const res = await http()
        .post('/api/v1/auth/login')
        .send({ phone: user.phone, password: user.password })
        .expect(403);
      expect(res.body.code).toBe('MEMBER_USE_ACTIVATION_CODE');
    });

    it('a wrong member password still gets the generic 401 (nothing revealed)', async () => {
      const { user } = await createAndLogin(t.app, t.prisma, Role.MEMBER);
      const res = await http()
        .post('/api/v1/auth/login')
        .send({ phone: user.phone, password: 'not-the-password' })
        .expect(401);
      expect(res.body.code).toBe('INVALID_CREDENTIALS');
    });

    it('members cannot change a password', async () => {
      const { user, session } = await createAndLogin(t.app, t.prisma, Role.MEMBER);
      await http()
        .post('/api/v1/auth/change-password')
        .set(...bearer(session.accessToken))
        .send({ currentPassword: user.password, newPassword: 'Another123' })
        .expect(403);
    });

    it('staff still sign in with phone and password', async () => {
      const { user } = await createAndLogin(t.app, t.prisma, Role.TRAINER);
      await login(t.app, user.phone, user.password);
    });
  });

  describe('[R-48] one session per member', () => {
    it('activating on phone B signs phone A out at once (access, refresh, check-in)', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      const phoneA = await activateMember(t.app, m);
      await t.prisma.device.create({
        data: { userId: m.id, fcmToken: `fcm-a-${m.id}`, platform: 'android' },
      });

      const phoneB = await signInWithCode(t.app, await newCode(m.id));

      await http()
        .get('/api/v1/me')
        .set(...bearer(phoneA.accessToken))
        .expect(401);
      const refresh = await http()
        .post('/api/v1/auth/refresh')
        .send({ refreshToken: phoneA.refreshToken })
        .expect(401);
      expect(refresh.body.code).toBe('SESSION_REPLACED');
      await http()
        .post('/api/v1/checkins')
        .set(...bearer(phoneA.accessToken))
        .send({ qrToken: 'whatever' })
        .expect(401);
      // Phone A's push registration is gone too.
      expect(await t.prisma.device.count({ where: { userId: m.id } })).toBe(0);

      // Phone A trying its old refresh token must not sign phone B out (no reuse cascade).
      const next = await http()
        .post('/api/v1/auth/refresh')
        .send({ refreshToken: phoneB.refreshToken })
        .expect(200);
      await http()
        .get('/api/v1/me')
        .set(...bearer((next.body as Session).accessToken))
        .expect(200);
    });

    it('a copied refresh token is caught by reuse detection: both copies are signed out', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      const s = await activateMember(t.app, m);
      const rotated = (
        await http().post('/api/v1/auth/refresh').send({ refreshToken: s.refreshToken }).expect(200)
      ).body as Session;
      await http().post('/api/v1/auth/refresh').send({ refreshToken: s.refreshToken }).expect(401);
      await http()
        .post('/api/v1/auth/refresh')
        .send({ refreshToken: rotated.refreshToken })
        .expect(401);
    });

    it('two phones racing with the same code: only one wins', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      const results = await Promise.allSettled([
        signInWithCode(t.app, m.activationCode),
        signInWithCode(t.app, m.activationCode),
      ]);
      expect(results.filter((r) => r.status === 'fulfilled')).toHaveLength(1);
    });
  });

  describe('[R-49] the member session is persistent', () => {
    it('lasts 365 days without use and renewing does not touch it', async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      const s = await activateMember(t.app, m);
      const token = await t.prisma.refreshToken.findFirstOrThrow({
        where: { userId: m.id, revokedAt: null },
      });
      expect(token.expiresAt.getTime() - Date.parse(NOW)).toBe(365 * DAY);

      await http()
        .post(`/api/v1/admin/members/${m.id}/payments`)
        .set(...bearer(admin.accessToken))
        .send({ tier: 'BASIC', months: 1, amount: 150, method: 'CASH' })
        .expect(201);

      t.clock!.advanceMs(200 * DAY);
      await http().post('/api/v1/auth/refresh').send({ refreshToken: s.refreshToken }).expect(200);
    });
  });

  describe('brute-force guard', () => {
    it('10 attempts per minute per IP, then 429', async () => {
      for (let i = 0; i < 10; i++) {
        await http().post('/api/v1/auth/activate').send({ code: 'ZZZZ' });
      }
      const res = await http().post('/api/v1/auth/activate').send({ code: 'ZZZZ' }).expect(429);
      expect(res.body.code).toBe('TOO_MANY_REQUESTS');
    });

    it(`after ${ACTIVATION_GLOBAL_FAILURES_PER_MINUTE} failures in a minute from anywhere, activation pauses`, async () => {
      const m = await createMemberViaApi(t.app, admin.accessToken);
      // Failures counted by the service (the test client shares one IP, so call it directly).
      for (let i = 0; i < ACTIVATION_GLOBAL_FAILURES_PER_MINUTE; i++) {
        await expect(signInWithCode(t.app, 'ZZZZ')).rejects.toBeDefined();
      }
      await expect(signInWithCode(t.app, m.activationCode)).rejects.toMatchObject({
        status: 429,
      });
      t.clock!.advanceMs(MINUTE + 1000);
      // The code is still valid (15 min) once the minute has passed.
      await signInWithCode(t.app, m.activationCode);
    });
  });
});
