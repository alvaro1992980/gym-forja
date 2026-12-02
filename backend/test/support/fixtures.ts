import { INestApplication } from '@nestjs/common';
import { Role, User } from '@prisma/client';
import request from 'supertest';
import type { App } from 'supertest/types';
import { hashPassword } from '../../src/common/security/password';
import { ActivationService } from '../../src/modules/auth/activation.service';
import { PrismaService } from '../../src/prisma/prisma.service';
import { seedBase } from '../../prisma/seed-core';

export const SEED_ADMIN = {
  phone: '+59170000000',
  password: 'SeedPass123',
};

/** Runs the real seed against the test database. */
export async function seedTestBase(prisma: PrismaService) {
  return seedBase(prisma, {
    SEED_ADMIN_PHONE: SEED_ADMIN.phone,
    SEED_ADMIN_PASSWORD: SEED_ADMIN.password,
    GYM_TIMEZONE: 'America/La_Paz',
  });
}

let phoneCounter = 0;
/** A unique, valid Bolivian phone per call within a test run. */
export function uniquePhone(): string {
  phoneCounter += 1;
  return `+5917${String(1_000_000 + phoneCounter).slice(-7)}`;
}

export const DEFAULT_PASSWORD = 'Password123';

/** Creates a user directly in the database (test fixture, password already changed). */
export async function createUser(
  prisma: PrismaService,
  data: Partial<Omit<User, 'passwordHash'>> & { role: Role; password?: string },
): Promise<User & { password: string }> {
  const { password = DEFAULT_PASSWORD, ...rest } = data;
  const user = await prisma.user.create({
    data: {
      firstName: 'Test',
      lastName: rest.role,
      phone: uniquePhone(),
      mustChangePassword: false,
      ...rest,
      passwordHash: await hashPassword(password),
    },
  });
  return { ...user, password };
}

export interface Session {
  accessToken: string;
  refreshToken: string;
  user: { id: string; role: Role; mustChangePassword: boolean };
}

export async function login(
  app: INestApplication<App>,
  phone: string,
  password: string,
): Promise<Session> {
  const res = await request(app.getHttpServer())
    .post('/api/v1/auth/login')
    .send({ phone, password })
    .expect(200);
  return res.body as Session;
}

/**
 * Signs a member in with an activation code [R-47]. Calls the service, not POST /auth/activate,
 * so suites that create many members do not hit the per-IP activation throttle
 * (activation.e2e-spec.ts covers the HTTP endpoint).
 */
export async function signInWithCode(app: INestApplication<App>, code: string): Promise<Session> {
  return await app.get(ActivationService).activate(code);
}

/** Issues a fresh code for a member and signs in with it (a new phone). */
export async function signInMember(app: INestApplication<App>, memberId: string): Promise<Session> {
  const { code } = await app.get(ActivationService).issueFor(memberId, memberId);
  return signInWithCode(app, code);
}

/** Creates a user and logs in (members with an activation code, staff with the password). */
export async function createAndLogin(
  app: INestApplication<App>,
  prisma: PrismaService,
  role: Role,
  extra: Partial<Omit<User, 'passwordHash'>> = {},
): Promise<{ user: User & { password: string }; session: Session }> {
  const user = await createUser(prisma, { role, ...extra });
  const session =
    role === Role.MEMBER
      ? await signInMember(app, user.id)
      : await login(app, user.phone, user.password);
  return { user, session };
}

export function bearer(token: string): [string, string] {
  return ['Authorization', `Bearer ${token}`];
}

export interface CreatedMember {
  id: string;
  phone: string;
  activationCode: string;
  activationCodeExpiresAt: string;
  membership: { tier: string; startDate: string; endDate: string; daysLeft: number };
  payments: { id: string; kind: string; amount: string }[];
}

/** POST /admin/members with sensible defaults (BASIC, 1 month, suggested amount, CASH). */
export async function createMemberViaApi(
  app: INestApplication<App>,
  adminToken: string,
  body: Record<string, unknown> = {},
): Promise<CreatedMember> {
  const res = await request(app.getHttpServer())
    .post('/api/v1/admin/members')
    .set(...bearer(adminToken))
    .send({
      firstName: 'Juan',
      lastName: 'Pérez',
      phone: uniquePhone(),
      tier: 'BASIC',
      months: 1,
      amount: 150,
      method: 'CASH',
      ...body,
    })
    .expect(201);
  return res.body as CreatedMember;
}

/** Signs a member created through the API in with the code from the create response. */
export async function activateMember(
  app: INestApplication<App>,
  member: CreatedMember,
): Promise<Session> {
  return signInWithCode(app, member.activationCode);
}
