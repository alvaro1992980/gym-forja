import { Injectable } from '@nestjs/common';
import { PaymentMethod, Prisma, Role, Tier } from '@prisma/client';
import { Decimal } from '@prisma/client/runtime/library';
import { ClockService } from '../../common/clock/clock.service';
import {
  addDays,
  daysLeft,
  formatLocalDate,
  startOfLocalDayUtc,
  startOfMonth,
} from '../../common/date/gym-date';
import { PrismaService } from '../../prisma/prisma.service';
import { insideSince } from '../checkins/checkin-rules';
import { DEFAULT_CURRENCY, formatMoney } from '../memberships/membership-rules';
import { SettingsService } from '../settings/settings.controller';
import {
  AttendanceReportDto,
  DashboardDto,
  ExpiringReportDto,
  ReportRangeQueryDto,
  RevenueQueryDto,
  RevenueReportDto,
} from './dto';
import {
  DEFAULT_EXPIRING_DAYS,
  DateRange,
  EXPIRED_LOOKBACK_DAYS,
  GroupBy,
  heatmapCells,
  periodKeys,
  resolveRange,
} from './report-rules';

const TIERS = Object.values(Tier);
const METHODS = Object.values(PaymentMethod);

/** Active member accounts (inactive accounts never count [R-43]). */
const ACTIVE_MEMBER = { role: Role.MEMBER, isActive: true } as const;

/** Reports for the owner (section 8.10). Every date is a gym date; money is never a float. */
@Injectable()
export class ReportsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly clock: ClockService,
    private readonly settings: SettingsService,
  ) {}

  /** GET /admin/reports/dashboard (section 9.3 #1). */
  async dashboard(): Promise<DashboardDto> {
    const now = this.clock.now();
    const today = this.clock.today();
    const { insideWindowMinutes } = await this.settings.get();

    const [checkinsToday, inside, activeByTier, expiring, expired, thisMonth, lastMonth] =
      await this.prisma.$transaction([
        this.prisma.checkin.count({
          where: { createdAt: this.dayRange({ from: today, to: today }) },
        }),
        this.prisma.checkin.findMany({
          where: { createdAt: { gte: insideSince(now, insideWindowMinutes) } },
          select: { memberId: true },
          distinct: ['memberId'],
        }),
        this.prisma.membership.groupBy({
          by: ['tier'],
          where: { endDate: { gte: today }, member: ACTIVE_MEMBER },
          _count: { _all: true },
          orderBy: { tier: 'asc' },
        }),
        // [R-02] daysLeft in 1..7  ⇔  today ≤ endDate ≤ today + 6
        this.prisma.membership.count({
          where: {
            endDate: { gte: today, lte: addDays(today, DEFAULT_EXPIRING_DAYS - 1) },
            member: ACTIVE_MEMBER,
          },
        }),
        this.prisma.membership.count({
          where: {
            endDate: { gte: addDays(today, -EXPIRED_LOOKBACK_DAYS), lt: today },
            member: ACTIVE_MEMBER,
          },
        }),
        this.revenueSum({ from: startOfMonth(today), to: addDays(startOfMonth(today, 1), -1) }),
        this.revenueSum({ from: startOfMonth(today, -1), to: addDays(startOfMonth(today), -1) }),
      ]);

    const byTier = new Map(activeByTier.map((g) => [g.tier, countOf(g._count)]));
    const active = {
      BASIC: byTier.get(Tier.BASIC) ?? 0,
      PLUS: byTier.get(Tier.PLUS) ?? 0,
      PREMIUM: byTier.get(Tier.PREMIUM) ?? 0,
    };
    return {
      checkinsToday,
      insideNow: inside.length,
      activeMembers: { ...active, total: active.BASIC + active.PLUS + active.PREMIUM },
      expiringIn7Days: expiring,
      expiredLast30Days: expired,
      revenueThisMonth: formatMoney(thisMonth._sum.amount ?? 0),
      revenueLastMonth: formatMoney(lastMonth._sum.amount ?? 0),
      currency: DEFAULT_CURRENCY,
    };
  }

  /** GET /admin/reports/revenue: non-voided payments by period, tier and method. */
  async revenue(q: RevenueQueryDto): Promise<RevenueReportDto> {
    const range = resolveRange(q, this.clock.today(), q.groupBy);
    const where = this.paymentsIn(range);
    const [periods, byTier, byMethod, total] = await Promise.all([
      this.revenueByPeriod(range, q.groupBy),
      this.prisma.payment.groupBy({
        by: ['tier'],
        where,
        _sum: { amount: true },
        _count: { _all: true },
        orderBy: { tier: 'asc' },
      }),
      this.prisma.payment.groupBy({
        by: ['method'],
        where,
        _sum: { amount: true },
        _count: { _all: true },
        orderBy: { method: 'asc' },
      }),
      this.revenueSum(range),
    ]);

    const tierRows = new Map(byTier.map((r) => [r.tier, r]));
    const methodRows = new Map(byMethod.map((r) => [r.method, r]));
    return {
      from: formatLocalDate(range.from),
      to: formatLocalDate(range.to),
      groupBy: q.groupBy,
      currency: DEFAULT_CURRENCY,
      total: { amount: formatMoney(total._sum.amount ?? 0), count: countOf(total._count) },
      periods: periodKeys(range, q.groupBy).map((period) => ({
        period,
        ...(periods.get(period) ?? zero()),
      })),
      byTier: TIERS.map((tier) => ({ tier, ...amountCount(tierRows.get(tier)) })),
      byMethod: METHODS.map((method) => ({ method, ...amountCount(methodRows.get(method)) })),
    };
  }

  /** GET /admin/reports/attendance: successful check-ins per day and per weekday × hour. */
  async attendance(q: ReportRangeQueryDto): Promise<AttendanceReportDto> {
    const range = resolveRange(q, this.clock.today(), 'day');
    const { gte, lt } = this.dayRange(range);
    const tz = this.clock.timeZone;
    const local = Prisma.sql`(("createdAt" AT TIME ZONE 'UTC') AT TIME ZONE ${tz})`;

    const [days, cells] = await Promise.all([
      this.prisma.$queryRaw<{ day: string; count: number }[]>`
        SELECT to_char(${local}, 'YYYY-MM-DD') AS day, COUNT(*)::int AS count
        FROM "Checkin" WHERE "createdAt" >= ${gte} AND "createdAt" < ${lt}
        GROUP BY 1`,
      this.prisma.$queryRaw<{ weekday: number; hour: number; count: number }[]>`
        SELECT EXTRACT(ISODOW FROM ${local})::int AS weekday,
               EXTRACT(HOUR FROM ${local})::int AS hour,
               COUNT(*)::int AS count
        FROM "Checkin" WHERE "createdAt" >= ${gte} AND "createdAt" < ${lt}
        GROUP BY 1, 2`,
    ]);

    const keys = periodKeys(range, 'day');
    const byDay = new Map(days.map((d) => [d.day, d.count]));
    return {
      from: formatLocalDate(range.from),
      to: formatLocalDate(range.to),
      total: days.reduce((sum, d) => sum + d.count, 0),
      days: keys.map((date) => ({ date, count: byDay.get(date) ?? 0 })),
      hours: heatmapCells(cells),
    };
  }

  /** GET /admin/reports/expiring: members to call before their membership ends [R-02]. */
  async expiring(days: number): Promise<ExpiringReportDto> {
    const today = this.clock.today();
    const rows = await this.prisma.membership.findMany({
      where: {
        endDate: { gte: today, lte: addDays(today, days - 1) },
        member: ACTIVE_MEMBER,
      },
      include: {
        member: {
          select: {
            id: true,
            firstName: true,
            lastName: true,
            phone: true,
            checkins: { select: { createdAt: true }, orderBy: { createdAt: 'desc' }, take: 1 },
          },
        },
      },
      orderBy: [{ endDate: 'asc' }, { member: { firstName: 'asc' } }],
    });
    return {
      days,
      items: rows.map((m) => ({
        id: m.member.id,
        firstName: m.member.firstName,
        lastName: m.member.lastName,
        phone: m.member.phone,
        tier: m.tier,
        endDate: formatLocalDate(m.endDate),
        daysLeft: daysLeft(m.endDate, today),
        lastCheckinAt: m.member.checkins[0]?.createdAt.toISOString() ?? null,
      })),
    };
  }

  // ------------------------------------------------------------ helpers

  /** Instants covering the gym dates `from`..`to` (inclusive). */
  private dayRange({ from, to }: DateRange): { gte: Date; lt: Date } {
    const tz = this.clock.timeZone;
    return { gte: startOfLocalDayUtc(from, tz), lt: startOfLocalDayUtc(addDays(to, 1), tz) };
  }

  private paymentsIn(range: DateRange): Prisma.PaymentWhereInput {
    return { voidedAt: null, paidAt: this.dayRange(range) };
  }

  private revenueSum(range: DateRange) {
    return this.prisma.payment.aggregate({
      where: this.paymentsIn(range),
      _sum: { amount: true },
      _count: { _all: true },
    });
  }

  /** Non-voided payments grouped by gym day or month, as `period → {amount, count}`. */
  private async revenueByPeriod(
    range: DateRange,
    groupBy: GroupBy,
  ): Promise<Map<string, { amount: string; count: number }>> {
    const { gte, lt } = this.dayRange(range);
    const tz = this.clock.timeZone;
    const format = groupBy === 'month' ? 'YYYY-MM' : 'YYYY-MM-DD';
    const rows = await this.prisma.$queryRaw<{ period: string; amount: Decimal; count: number }[]>`
      SELECT to_char(("paidAt" AT TIME ZONE 'UTC') AT TIME ZONE ${tz}, ${format}) AS period,
             SUM("amount") AS amount, COUNT(*)::int AS count
      FROM "Payment"
      WHERE "voidedAt" IS NULL AND "paidAt" >= ${gte} AND "paidAt" < ${lt}
      GROUP BY 1`;
    return new Map(rows.map((r) => [r.period, { amount: formatMoney(r.amount), count: r.count }]));
  }
}

function zero(): { amount: string; count: number } {
  return { amount: formatMoney(0), count: 0 };
}

function amountCount(
  row: { _sum: { amount: Decimal | null }; _count: { _all?: number } | true } | undefined,
): { amount: string; count: number } {
  if (!row) return zero();
  return { amount: formatMoney(row._sum.amount ?? 0), count: countOf(row._count) };
}

function countOf(c: { _all?: number } | true | undefined): number {
  return typeof c === 'object' ? (c._all ?? 0) : 0;
}
