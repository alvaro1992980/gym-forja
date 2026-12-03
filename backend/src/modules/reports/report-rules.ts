import { HttpStatus } from '@nestjs/common';
import {
  LocalDate,
  addDays,
  diffInDays,
  formatLocalDate,
  parseLocalDate,
  startOfMonth,
} from '../../common/date/gym-date';
import { AppException } from '../../common/errors/app.exception';
import { ErrorCode } from '../../common/errors/error-codes';

export type GroupBy = 'day' | 'month';

/** Longest range a daily series may cover (one bar or point per day). */
export const MAX_DAILY_RANGE_DAYS = 366;
/** Longest range a monthly series may cover (three years). */
export const MAX_MONTHLY_RANGE_DAYS = 3 * 366;
/** Expiring list: how far ahead the admin may look. */
export const MAX_EXPIRING_DAYS = 60;
/** Dashboard and reports default: "expiring in 7 days" (section 9.3 #1). */
export const DEFAULT_EXPIRING_DAYS = 7;
/** Dashboard: members whose membership ended in the last 30 days. */
export const EXPIRED_LOOKBACK_DAYS = 30;

export interface DateRange {
  from: LocalDate;
  to: LocalDate;
}

/**
 * Default ranges when the query leaves `from` / `to` out: the last 6 calendar months for a
 * monthly series, the last 30 days for a daily one. `to` defaults to today.
 */
export function defaultFrom(groupBy: GroupBy, to: LocalDate): LocalDate {
  return groupBy === 'month' ? startOfMonth(to, -5) : addDays(to, -29);
}

/** Resolves and validates a report range (inclusive gym dates). */
export function resolveRange(
  query: { from?: string; to?: string },
  today: LocalDate,
  groupBy: GroupBy,
): DateRange {
  const to = query.to ? parseLocalDate(query.to) : today;
  const from = query.from ? parseLocalDate(query.from) : defaultFrom(groupBy, to);
  const maxDays = groupBy === 'month' ? MAX_MONTHLY_RANGE_DAYS : MAX_DAILY_RANGE_DAYS;
  const days = diffInDays(to, from) + 1;
  if (days < 1 || days > maxDays) {
    throw new AppException(HttpStatus.BAD_REQUEST, ErrorCode.DATE_RANGE_INVALID, undefined, {
      from: formatLocalDate(from),
      to: formatLocalDate(to),
      maxDays,
    });
  }
  return { from, to };
}

/** Key of the period containing `d`: `2026-11-19` by day, `2026-11` by month. */
export function periodKey(d: LocalDate, groupBy: GroupBy): string {
  const iso = formatLocalDate(d);
  return groupBy === 'month' ? iso.slice(0, 7) : iso;
}

/** Every period key from `from` to `to`, oldest first (charts need the empty ones too). */
export function periodKeys({ from, to }: DateRange, groupBy: GroupBy): string[] {
  const keys: string[] = [];
  if (groupBy === 'month') {
    for (let d = startOfMonth(from); d <= to; d = startOfMonth(d, 1)) {
      keys.push(periodKey(d, 'month'));
    }
  } else {
    for (let d = from; d <= to; d = addDays(d, 1)) keys.push(periodKey(d, 'day'));
  }
  return keys;
}

/** Busy-hours grid: ISO weekday (1 = Monday … 7 = Sunday) × hour of day (0–23). */
export function heatmapCells(
  counts: { weekday: number; hour: number; count: number }[],
): { weekday: number; hour: number; count: number }[] {
  const byCell = new Map(counts.map((c) => [`${c.weekday}:${c.hour}`, c.count]));
  const cells: { weekday: number; hour: number; count: number }[] = [];
  for (let weekday = 1; weekday <= 7; weekday += 1) {
    for (let hour = 0; hour < 24; hour += 1) {
      cells.push({ weekday, hour, count: byCell.get(`${weekday}:${hour}`) ?? 0 });
    }
  }
  return cells;
}
