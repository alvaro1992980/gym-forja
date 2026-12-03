import { Role } from '@prisma/client';
import request from 'supertest';
import { DEMO_MEMBER_COUNT, seedDemo } from '../prisma/seed-demo-core';
import { TestApp, createTestApp } from './support/app';
import { resetDatabase } from './support/database';
import { bearer, createAndLogin, seedTestBase, Session } from './support/fixtures';

/**
 * D9 acceptance: the report numbers match a SQL check on the demo data
 * (prisma/seed-demo-core.ts, 40 members, about 3 months of payments and check-ins).
 * Each expected value is computed here with plain SQL, independently of ReportsService.
 */
const TZ = 'America/La_Paz';
const TODAY = '2026-11-19';
const NOW = `${TODAY}T16:00:00Z`; // 12:00 in La Paz

interface Dashboard {
  checkinsToday: number;
  insideNow: number;
  activeMembers: { BASIC: number; PLUS: number; PREMIUM: number; total: number };
  expiringIn7Days: number;
  expiredLast30Days: number;
  revenueThisMonth: string;
  revenueLastMonth: string;
  currency: string;
}
interface AmountCount {
  amount: string;
  count: number;
}
interface Revenue {
  from: string;
  to: string;
  groupBy: string;
  total: AmountCount;
  periods: (AmountCount & { period: string })[];
  byTier: (AmountCount & { tier: string })[];
  byMethod: (AmountCount & { method: string })[];
}
interface Attendance {
  from: string;
  to: string;
  total: number;
  days: { date: string; count: number }[];
  hours: { weekday: number; hour: number; count: number }[];
}
interface Expiring {
  days: number;
  items: { id: string; endDate: string; daysLeft: number; lastCheckinAt: string | null }[];
}

const sum = (values: string[]) => values.reduce((s, v) => s + Number(v), 0).toFixed(2);

describe('Reports (e2e)', () => {
  let t: TestApp;
  let admin: Session;
  const http = () => request(t.app.getHttpServer());
  const get = async <T>(path: string, status = 200) =>
    (
      await http()
        .get(`/api/v1/admin/reports/${path}`)
        .set(...bearer(admin.accessToken))
        .expect(status)
    ).body as T;

  /** Local (gym) date of a timestamp column, in SQL. */
  const localDate = (column: string) =>
    `(("${column}" AT TIME ZONE 'UTC') AT TIME ZONE '${TZ}')::date`;

  const sqlRevenue = async (from: string, to: string) => {
    const [row] = await t.prisma.$queryRawUnsafe<{ amount: string | null; count: number }[]>(
      `SELECT SUM(amount)::text AS amount, COUNT(*)::int AS count FROM "Payment"
       WHERE "voidedAt" IS NULL AND ${localDate('paidAt')} BETWEEN $1::date AND $2::date`,
      from,
      to,
    );
    return { amount: Number(row.amount ?? 0).toFixed(2), count: row.count };
  };

  const sqlCheckins = async (from: string, to: string) => {
    const [row] = await t.prisma.$queryRawUnsafe<{ count: number }[]>(
      `SELECT COUNT(*)::int AS count FROM "Checkin"
       WHERE ${localDate('createdAt')} BETWEEN $1::date AND $2::date`,
      from,
      to,
    );
    return row.count;
  };

  let voidedPaymentAmount: string;

  beforeAll(async () => {
    t = await createTestApp({ now: NOW });
    await resetDatabase(t.prisma);
    await seedTestBase(t.prisma);
    admin = (await createAndLogin(t.app, t.prisma, Role.ADMIN)).session;
    const result = await seedDemo(t.prisma, { now: t.clock!.now(), timeZone: TZ });
    expect(result).toMatchObject({ skipped: false, members: DEMO_MEMBER_COUNT });

    // One voided payment this month: reports must leave it out [R-12].
    const payment = await t.prisma.payment.findFirstOrThrow({
      where: { paidAt: { gte: new Date('2026-11-01T04:00:00Z') } },
      orderBy: { paidAt: 'asc' },
    });
    await t.prisma.payment.update({
      where: { id: payment.id },
      data: { voidedAt: new Date(NOW), voidedById: admin.user.id, voidReason: 'test' },
    });
    voidedPaymentAmount = payment.amount.toFixed(2);
  });

  afterAll(async () => {
    await t.app.close();
  });

  describe('demo seed', () => {
    it('creates 40 members with about 3 months of payments and check-ins', async () => {
      const [row] = await t.prisma.$queryRawUnsafe<
        { members: number; payments: number; checkins: number; first: string }[]
      >(
        `SELECT (SELECT COUNT(*)::int FROM "User" WHERE phone LIKE '+5916800%') AS members,
                (SELECT COUNT(*)::int FROM "Payment") AS payments,
                (SELECT COUNT(*)::int FROM "Checkin") AS checkins,
                (SELECT MIN(${localDate('paidAt')})::text FROM "Payment") AS first`,
      );
      expect(row.members).toBe(DEMO_MEMBER_COUNT);
      expect(row.payments).toBeGreaterThan(DEMO_MEMBER_COUNT);
      expect(row.checkins).toBeGreaterThan(500);
      expect(row.first >= '2026-08-16').toBe(true); // at most 95 days back
    });

    it('running it again changes nothing', async () => {
      const before = await t.prisma.payment.count();
      const again = await seedDemo(t.prisma, { now: t.clock!.now(), timeZone: TZ });
      expect(again.skipped).toBe(true);
      expect(await t.prisma.payment.count()).toBe(before);
    });

    it('never has two check-ins of one member on the same day, nor one outside a paid period', async () => {
      const [dup] = await t.prisma.$queryRawUnsafe<{ n: number }[]>(
        `SELECT COUNT(*)::int AS n FROM (
           SELECT "memberId", ${localDate('createdAt')} FROM "Checkin" GROUP BY 1, 2 HAVING COUNT(*) > 1
         ) d`,
      );
      expect(dup.n).toBe(0);
      const [outside] = await t.prisma.$queryRawUnsafe<{ n: number }[]>(
        `SELECT COUNT(*)::int AS n FROM "Checkin" c
         JOIN "Membership" m ON m."memberId" = c."memberId"
         WHERE NOT EXISTS (
           SELECT 1 FROM "Payment" p WHERE p."membershipId" = m.id
             AND ${localDate('createdAt').replace('"createdAt"', 'c."createdAt"')}
                 BETWEEN p."periodStart" AND p."periodEnd")`,
      );
      expect(outside.n).toBe(0);
    });
  });

  describe('GET /admin/reports/dashboard', () => {
    let dashboard: Dashboard;
    beforeAll(async () => {
      dashboard = await get<Dashboard>('dashboard');
    });

    it('active members by tier match SQL [R-01]', async () => {
      const rows = await t.prisma.$queryRawUnsafe<{ tier: string; n: number }[]>(
        `SELECT m.tier::text AS tier, COUNT(*)::int AS n FROM "Membership" m
         JOIN "User" u ON u.id = m."memberId"
         WHERE u."isActive" AND u.role = 'MEMBER' AND m."endDate" >= $1::date
         GROUP BY 1`,
        TODAY,
      );
      const expected = { BASIC: 0, PLUS: 0, PREMIUM: 0, total: 0 };
      for (const r of rows) {
        expected[r.tier as 'BASIC'] = r.n;
        expected.total += r.n;
      }
      expect(dashboard.activeMembers).toEqual(expected);
      expect(expected.total).toBeGreaterThan(10);
    });

    it('expiring in 7 days and expired in the last 30 days match SQL [R-02]', async () => {
      const [row] = await t.prisma.$queryRawUnsafe<{ expiring: number; expired: number }[]>(
        `SELECT
           COUNT(*) FILTER (WHERE m."endDate" BETWEEN $1::date AND $1::date + 6)::int AS expiring,
           COUNT(*) FILTER (WHERE m."endDate" BETWEEN $1::date - 30 AND $1::date - 1)::int AS expired
         FROM "Membership" m JOIN "User" u ON u.id = m."memberId"
         WHERE u."isActive" AND u.role = 'MEMBER'`,
        TODAY,
      );
      expect(dashboard.expiringIn7Days).toBe(row.expiring);
      expect(dashboard.expiredLast30Days).toBe(row.expired);
    });

    it('check-ins today and inside now match SQL [R-23]', async () => {
      expect(dashboard.checkinsToday).toBe(await sqlCheckins(TODAY, TODAY));
      const [inside] = await t.prisma.$queryRawUnsafe<{ n: number }[]>(
        `SELECT COUNT(DISTINCT "memberId")::int AS n FROM "Checkin"
         WHERE "createdAt" >= $1::timestamp - make_interval(mins => (
           SELECT "insideWindowMinutes" FROM "GymSettings" WHERE id = 1))`,
        new Date(NOW).toISOString().replace('Z', ''),
      );
      expect(dashboard.insideNow).toBe(inside.n);
    });

    it('revenue this month and last month match SQL, voided payments excluded [R-12]', async () => {
      expect(dashboard.revenueThisMonth).toBe(
        (await sqlRevenue('2026-11-01', '2026-11-30')).amount,
      );
      expect(dashboard.revenueLastMonth).toBe(
        (await sqlRevenue('2026-10-01', '2026-10-31')).amount,
      );
      expect(Number(dashboard.revenueLastMonth)).toBeGreaterThan(0);
      expect(dashboard.currency).toBe('BOB');

      const [withVoided] = await t.prisma.$queryRawUnsafe<{ amount: string }[]>(
        `SELECT SUM(amount)::text AS amount FROM "Payment"
         WHERE ${localDate('paidAt')} BETWEEN '2026-11-01' AND '2026-11-30'`,
      );
      expect(sum([dashboard.revenueThisMonth, voidedPaymentAmount])).toBe(
        Number(withVoided.amount).toFixed(2),
      );
    });
  });

  describe('GET /admin/reports/revenue', () => {
    it('by month (default: the last 6 months) matches SQL for every month', async () => {
      const r = await get<Revenue>('revenue');
      expect(r).toMatchObject({ from: '2026-06-01', to: TODAY, groupBy: 'month' });
      expect(r.periods.map((p) => p.period)).toEqual([
        '2026-06',
        '2026-07',
        '2026-08',
        '2026-09',
        '2026-10',
        '2026-11',
      ]);
      const ends: Record<string, string> = {
        '2026-06': '2026-06-30',
        '2026-07': '2026-07-31',
        '2026-08': '2026-08-31',
        '2026-09': '2026-09-30',
        '2026-10': '2026-10-31',
        '2026-11': TODAY,
      };
      for (const p of r.periods) {
        const expected = await sqlRevenue(`${p.period}-01`, ends[p.period]);
        expect({ period: p.period, amount: p.amount, count: p.count }).toEqual({
          period: p.period,
          ...expected,
        });
      }
      expect(r.periods[0]).toEqual({ period: '2026-06', amount: '0.00', count: 0 });
      expect(r.total).toEqual(await sqlRevenue('2026-06-01', TODAY));
    });

    it('totals by tier and by method add up to the total and match SQL', async () => {
      const r = await get<Revenue>('revenue?from=2026-09-01&to=2026-11-19');
      expect(r.byTier.map((x) => x.tier)).toEqual(['BASIC', 'PLUS', 'PREMIUM']);
      expect(r.byMethod.map((x) => x.method)).toEqual(['CASH', 'TRANSFER', 'QR', 'CARD', 'OTHER']);
      expect(sum(r.byTier.map((x) => x.amount))).toBe(r.total.amount);
      expect(sum(r.byMethod.map((x) => x.amount))).toBe(r.total.amount);
      expect(r.byMethod.find((x) => x.method === 'OTHER')).toEqual({
        method: 'OTHER',
        amount: '0.00',
        count: 0,
      });

      const rows = await t.prisma.$queryRawUnsafe<
        { tier: string; amount: string; count: number }[]
      >(
        `SELECT tier::text AS tier, SUM(amount)::text AS amount, COUNT(*)::int AS count
         FROM "Payment" WHERE "voidedAt" IS NULL
           AND ${localDate('paidAt')} BETWEEN '2026-09-01' AND '2026-11-19'
         GROUP BY 1`,
      );
      for (const row of rows) {
        expect(r.byTier.find((x) => x.tier === row.tier)).toEqual({
          tier: row.tier,
          amount: Number(row.amount).toFixed(2),
          count: row.count,
        });
      }
    });

    it('by day lists every day and matches SQL', async () => {
      const r = await get<Revenue>('revenue?groupBy=day&from=2026-11-01&to=2026-11-19');
      expect(r.periods).toHaveLength(19);
      expect(r.periods[0].period).toBe('2026-11-01');
      for (const p of r.periods) {
        const expected = await sqlRevenue(p.period, p.period);
        expect({ period: p.period, amount: p.amount, count: p.count }).toEqual({
          period: p.period,
          ...expected,
        });
      }
      expect(sum(r.periods.map((p) => p.amount))).toBe(r.total.amount);
    });
  });

  describe('GET /admin/reports/attendance', () => {
    it('check-ins per day (default: the last 30 days) match SQL', async () => {
      const r = await get<Attendance>('attendance');
      expect(r).toMatchObject({ from: '2026-10-21', to: TODAY });
      expect(r.days).toHaveLength(30);
      expect(r.total).toBe(await sqlCheckins('2026-10-21', TODAY));
      expect(r.total).toBeGreaterThan(100);
      for (const day of r.days.slice(-7)) {
        expect(day.count).toBe(await sqlCheckins(day.date, day.date));
      }
    });

    it('the busy-hours grid is 7 × 24, adds up to the total and matches SQL', async () => {
      const r = await get<Attendance>('attendance?from=2026-09-01&to=2026-11-19');
      expect(r.hours).toHaveLength(168);
      expect(r.hours.reduce((s, c) => s + c.count, 0)).toBe(r.total);

      const rows = await t.prisma.$queryRawUnsafe<
        { weekday: number; hour: number; count: number }[]
      >(
        `SELECT EXTRACT(ISODOW FROM ("createdAt" AT TIME ZONE 'UTC') AT TIME ZONE '${TZ}')::int AS weekday,
                EXTRACT(HOUR FROM ("createdAt" AT TIME ZONE 'UTC') AT TIME ZONE '${TZ}')::int AS hour,
                COUNT(*)::int AS count
         FROM "Checkin" WHERE ${localDate('createdAt')} BETWEEN '2026-09-01' AND '2026-11-19'
         GROUP BY 1, 2`,
      );
      for (const row of rows) {
        expect(r.hours.find((c) => c.weekday === row.weekday && c.hour === row.hour)).toEqual(row);
      }
      // The demo's check-ins come in the morning and the evening, not at night.
      expect(r.hours.filter((c) => c.hour < 5).every((c) => c.count === 0)).toBe(true);
    });
  });

  describe('GET /admin/reports/expiring', () => {
    it('lists active members with 1..7 days left, soonest first, as SQL [R-02]', async () => {
      const r = await get<Expiring>('expiring');
      const rows = await t.prisma.$queryRawUnsafe<{ id: string; end: string }[]>(
        `SELECT u.id, m."endDate"::text AS end FROM "Membership" m
         JOIN "User" u ON u.id = m."memberId"
         WHERE u."isActive" AND u.role = 'MEMBER'
           AND m."endDate" BETWEEN $1::date AND $1::date + 6
         ORDER BY m."endDate", u."firstName"`,
        TODAY,
      );
      expect(r.days).toBe(7);
      expect(r.items.map((i) => i.id)).toEqual(rows.map((row) => row.id));
      for (const item of r.items) {
        const daysLeft = (Date.parse(item.endDate) - Date.parse(TODAY)) / 86_400_000 + 1;
        expect(item.daysLeft).toBe(daysLeft);
        expect(item.daysLeft).toBeGreaterThanOrEqual(1);
        expect(item.daysLeft).toBeLessThanOrEqual(7);
      }
    });

    it('a longer window includes more members', async () => {
      const week = await get<Expiring>('expiring?days=7');
      const month = await get<Expiring>('expiring?days=30');
      expect(month.items.length).toBeGreaterThanOrEqual(week.items.length);
      expect(month.items.every((i) => i.daysLeft <= 30)).toBe(true);
    });
  });

  describe('validation and access', () => {
    it('rejects a range that ends before it starts', async () => {
      const body = await get<{ code: string; details: unknown }>(
        'revenue?from=2026-11-20&to=2026-11-19',
        400,
      );
      expect(body.code).toBe('DATE_RANGE_INVALID');
    });

    it('rejects a daily range longer than 366 days', async () => {
      const body = await get<{ code: string; details: { maxDays: number } }>(
        'attendance?from=2025-01-01&to=2026-11-19',
        400,
      );
      expect(body).toMatchObject({ code: 'DATE_RANGE_INVALID', details: { maxDays: 366 } });
    });

    it.each([
      ['revenue?groupBy=week'],
      ['revenue?from=2026-02-30'],
      ['expiring?days=0'],
      ['expiring?days=61'],
    ])('%s → 400 VALIDATION_ERROR', async (path) => {
      const body = await get<{ code: string }>(path, 400);
      expect(body.code).toBe('VALIDATION_ERROR');
    });

    it.each([Role.TRAINER, Role.MEMBER, Role.KIOSK])('%s → 403', async (role) => {
      const { session } = await createAndLogin(t.app, t.prisma, role);
      await http()
        .get('/api/v1/admin/reports/dashboard')
        .set(...bearer(session.accessToken))
        .expect(403);
    });

    it('anonymous → 401', async () => {
      await http().get('/api/v1/admin/reports/dashboard').expect(401);
    });
  });
});
