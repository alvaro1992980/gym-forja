/**
 * Demo data for D9 (docs/PLAN.md): 40 members with about 3 months of payments and check-ins,
 * for demos and the report tests. Shared by `npm run seed:demo` and test/reports.e2e-spec.ts.
 *
 * Deterministic: the same `now` gives the same data (seeded random numbers, no `new Date()`).
 * Demo members are recognised by their phones (+591 6800 0001 … 0040); when any of them
 * exists the seed does nothing, so running it twice never duplicates data.
 *
 * Every row follows the business rules: periods from [R-04], early renewals continue the
 * period [R-07], late ones start on the payment day [R-08], at most one check-in per day and
 * only while the membership was active [R-17], with the tier and days-left snapshots.
 */
import { randomUUID } from 'node:crypto';
import { PaymentKind, PaymentMethod, Prisma, PrismaClient, Role, Tier } from '@prisma/client';
import { fromZonedTime } from 'date-fns-tz';
import {
  LocalDate,
  addDays,
  addMonthsInclusive,
  daysLeft,
  diffInDays,
  formatLocalDate,
  toLocalDate,
} from '../src/common/date/gym-date';
import { hashPassword } from '../src/common/security/password';

export const DEMO_MEMBER_COUNT = 40;
/** How far back the oldest demo member joined (about 3 months). */
export const DEMO_HISTORY_DAYS = 95;
export const DEMO_PHONE_PREFIX = '+5916800';
const RANDOM_SEED = 20261119;

const FIRST_NAMES = [
  'Ana',
  'Carlos',
  'Lucía',
  'Jorge',
  'María',
  'Diego',
  'Valeria',
  'Luis',
  'Camila',
  'José',
  'Daniela',
  'Miguel',
  'Sofía',
  'Andrés',
  'Gabriela',
  'Fernando',
  'Paola',
  'Ricardo',
  'Natalia',
  'Sergio',
  'Carla',
  'Pablo',
  'Mariana',
  'Javier',
  'Andrea',
  'Rodrigo',
  'Fernanda',
  'Marcelo',
  'Patricia',
  'Gonzalo',
  'Rocío',
  'Mauricio',
  'Verónica',
  'Álvaro',
  'Claudia',
  'Eduardo',
  'Silvia',
  'Hugo',
  'Lorena',
  'Raúl',
];
const LAST_NAMES = [
  'Quispe',
  'Mamani',
  'Flores',
  'Gutiérrez',
  'Rojas',
  'Vargas',
  'Choque',
  'Rodríguez',
  'López',
  'Torrez',
  'Fernández',
  'Mendoza',
  'Condori',
  'Gonzales',
  'Pérez',
  'Morales',
  'Rivera',
  'Castro',
  'Salazar',
  'Ortiz',
];

export interface DemoSeedOptions {
  /** The current instant (ClockService in tests, the real clock in the script). */
  now: Date;
  timeZone: string;
  log?: (msg: string) => void;
}

export interface DemoSeedResult {
  skipped: boolean;
  members: number;
  payments: number;
  checkins: number;
}

/** Mulberry32: small, fast, deterministic. */
function random(seed: number): () => number {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

export async function seedDemo(
  prisma: PrismaClient,
  { now, timeZone, log = () => undefined }: DemoSeedOptions,
): Promise<DemoSeedResult> {
  const existing = await prisma.user.count({ where: { phone: { startsWith: DEMO_PHONE_PREFIX } } });
  if (existing > 0) {
    log(`Demo data: ${existing} demo members already exist, nothing to do`);
    return { skipped: true, members: 0, payments: 0, checkins: 0 };
  }
  const admin = await prisma.user.findFirst({
    where: { role: Role.ADMIN, isActive: true },
    orderBy: { createdAt: 'asc' },
  });
  if (!admin) throw new Error('No active ADMIN: run `npx prisma db seed` first');
  const prices = new Map(
    (await prisma.tierPrice.findMany()).map((p) => [p.tier, new Prisma.Decimal(p.monthlyPrice)]),
  );
  if (prices.size < 3) throw new Error('Tier prices missing: run `npx prisma db seed` first');
  const kiosk = await prisma.user.findFirst({ where: { role: Role.KIOSK } });
  const kioskId = kiosk?.id ?? 'demo-kiosk';

  const rnd = random(RANDOM_SEED);
  const int = (min: number, max: number) => min + Math.floor(rnd() * (max - min + 1));
  const pick = <T>(weighted: [T, number][]): T => {
    let r = rnd();
    for (const [value, weight] of weighted) {
      if ((r -= weight) < 0) return value;
    }
    return weighted[weighted.length - 1][0];
  };
  const today = toLocalDate(now, timeZone);
  /** An instant on a gym date at a local hour and minute, never after `now`. */
  const at = (day: LocalDate, hour: number, minute: number): Date => {
    const hh = String(hour).padStart(2, '0');
    const mm = String(minute).padStart(2, '0');
    const instant = fromZonedTime(`${formatLocalDate(day)}T${hh}:${mm}:00`, timeZone);
    return instant > now ? new Date(now.getTime() - 60_000) : instant;
  };

  const passwordHash = await hashPassword(randomUUID()); // members sign in with codes [R-47]
  const users: Prisma.UserCreateManyInput[] = [];
  const memberships: Prisma.MembershipCreateManyInput[] = [];
  const payments: Prisma.PaymentCreateManyInput[] = [];
  const checkins: Prisma.CheckinCreateManyInput[] = [];

  for (let i = 0; i < DEMO_MEMBER_COUNT; i += 1) {
    const userId = randomUUID();
    const membershipId = randomUUID();
    const tier = pick<Tier>([
      [Tier.BASIC, 0.6],
      [Tier.PLUS, 0.25],
      [Tier.PREMIUM, 0.15],
    ]);
    const price = prices.get(tier)!;
    const joined = addDays(today, -int(0, DEMO_HISTORY_DAYS));
    const attendance = 0.25 + rnd() * 0.45; // share of open days this member trains

    // Paid periods: a NEW payment, then renewals until the member stops or reaches today.
    const periods: { start: LocalDate; end: LocalDate }[] = [];
    let periodStart = joined;
    let paidOn = joined;
    let kind: PaymentKind = PaymentKind.NEW;
    let continuousStart = joined;
    for (;;) {
      const months = pick<number>([
        [1, 0.8],
        [3, 0.15],
        [6, 0.05],
      ]);
      const end = addMonthsInclusive(periodStart, months);
      const suggested = price.mul(months);
      const discounted = rnd() < 0.1;
      payments.push({
        id: randomUUID(),
        membershipId,
        kind,
        tier,
        months,
        periodStart,
        periodEnd: end,
        amount: discounted ? suggested.mul(0.9).toDecimalPlaces(2) : suggested,
        suggestedAmount: suggested,
        currency: 'BOB',
        method: pick<PaymentMethod>([
          [PaymentMethod.CASH, 0.5],
          [PaymentMethod.QR, 0.25],
          [PaymentMethod.TRANSFER, 0.15],
          [PaymentMethod.CARD, 0.1],
        ]),
        note: discounted ? 'Descuento (datos de demostración)' : null,
        recordedById: admin.id,
        paidAt: at(paidOn, int(7, 20), int(0, 59)),
      });
      periods.push({ start: periodStart, end });
      if (end >= today || rnd() > 0.75) break; // still active, or the member stopped
      kind = PaymentKind.RENEWAL;
      if (rnd() < 0.7) {
        // [R-07] Early renewal: paid in the last days, the period continues.
        paidOn = addDays(end, -int(0, 3));
        periodStart = addDays(end, 1);
      } else {
        // [R-08] Late renewal: paid after expiry, the new period starts that day.
        paidOn = addDays(end, int(1, 10));
        if (paidOn > today) break;
        periodStart = paidOn;
        continuousStart = paidOn;
      }
    }
    const last = periods[periods.length - 1];

    // At most one successful check-in per day, only on days covered by a paid period.
    for (const p of periods) {
      const lastDay = p.end < today ? p.end : today;
      for (let day = p.start; day <= lastDay; day = addDays(day, 1)) {
        const weekday = day.getUTCDay(); // 0 = Sunday
        const factor = weekday === 0 ? 0.2 : weekday === 6 ? 0.5 : 1;
        if (rnd() >= attendance * factor) continue;
        const hour = pick<number>([
          [int(6, 9), 0.4],
          [int(11, 13), 0.15],
          [int(17, 21), 0.45],
        ]);
        const createdAt = at(day, hour, int(0, 59));
        if (toLocalDate(createdAt, timeZone).getTime() !== day.getTime()) continue;
        checkins.push({
          memberId: userId,
          tier,
          daysLeft: daysLeft(p.end, day),
          kioskId,
          createdAt,
        });
      }
    }

    users.push({
      id: userId,
      role: Role.MEMBER,
      firstName: FIRST_NAMES[i % FIRST_NAMES.length],
      lastName: `${LAST_NAMES[(i * 7) % LAST_NAMES.length]} ${LAST_NAMES[(i * 3 + 5) % LAST_NAMES.length]}`,
      phone: `${DEMO_PHONE_PREFIX}${String(i + 1).padStart(4, '0')}`,
      passwordHash,
      mustChangePassword: false,
      isActive: i % 20 !== 19, // two deactivated accounts [R-43]
      createdAt: at(joined, 8, 0),
    });
    memberships.push({
      id: membershipId,
      memberId: userId,
      tier,
      startDate: continuousStart,
      endDate: last.end,
    });
  }

  await prisma.$transaction([
    prisma.user.createMany({ data: users }),
    prisma.membership.createMany({ data: memberships }),
    prisma.payment.createMany({ data: payments }),
    prisma.checkin.createMany({ data: checkins }),
  ]);
  const active = memberships.filter((m) => diffInDays(m.endDate as Date, today) >= 0).length;
  log(
    `Demo data: ${users.length} members (${active} with an active period), ` +
      `${payments.length} payments, ${checkins.length} check-ins`,
  );
  return {
    skipped: false,
    members: users.length,
    payments: payments.length,
    checkins: checkins.length,
  };
}
