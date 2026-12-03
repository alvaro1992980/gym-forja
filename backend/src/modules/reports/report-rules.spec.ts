import { AppException } from '../../common/errors/app.exception';
import { ErrorCode } from '../../common/errors/error-codes';
import { formatLocalDate, parseLocalDate } from '../../common/date/gym-date';
import {
  MAX_DAILY_RANGE_DAYS,
  heatmapCells,
  periodKey,
  periodKeys,
  resolveRange,
} from './report-rules';

const d = parseLocalDate;
const TODAY = d('2026-11-19');

const range = (q: { from?: string; to?: string }, groupBy: 'day' | 'month') => {
  const r = resolveRange(q, TODAY, groupBy);
  return [formatLocalDate(r.from), formatLocalDate(r.to)];
};

const rangeError = (fn: () => unknown): AppException => {
  try {
    fn();
  } catch (e) {
    return e as AppException;
  }
  throw new Error('expected an error');
};

describe('report rules', () => {
  describe('resolveRange', () => {
    it('defaults to the last 6 calendar months by month', () => {
      expect(range({}, 'month')).toEqual(['2026-06-01', '2026-11-19']);
    });

    it('defaults to the last 30 days by day', () => {
      expect(range({}, 'day')).toEqual(['2026-10-21', '2026-11-19']);
    });

    it('a default `from` follows an explicit `to`', () => {
      expect(range({ to: '2026-03-10' }, 'month')).toEqual(['2025-10-01', '2026-03-10']);
    });

    it('accepts a single day', () => {
      expect(range({ from: '2026-11-19', to: '2026-11-19' }, 'day')).toEqual([
        '2026-11-19',
        '2026-11-19',
      ]);
    });

    it('rejects from after to with DATE_RANGE_INVALID', () => {
      const e = rangeError(() =>
        resolveRange({ from: '2026-11-20', to: '2026-11-19' }, TODAY, 'day'),
      );
      expect(e).toBeInstanceOf(AppException);
      expect(e.code).toBe(ErrorCode.DATE_RANGE_INVALID);
      expect(e.getStatus()).toBe(400);
    });

    it('limits a daily range to 366 days and a monthly one to three years', () => {
      expect(range({ from: '2025-11-19', to: '2026-11-19' }, 'day')).toHaveLength(2); // 366 days
      const e = rangeError(() =>
        resolveRange({ from: '2025-11-18', to: '2026-11-19' }, TODAY, 'day'),
      );
      expect(e.details).toEqual({
        from: '2025-11-18',
        to: '2026-11-19',
        maxDays: MAX_DAILY_RANGE_DAYS,
      });
      expect(range({ from: '2025-11-18', to: '2026-11-19' }, 'month')).toHaveLength(2);
      expect(() => resolveRange({ from: '2023-01-01', to: '2026-11-19' }, TODAY, 'month')).toThrow(
        AppException,
      );
    });
  });

  describe('periodKeys', () => {
    it('lists every month touched by the range, partial months included', () => {
      expect(periodKeys({ from: d('2026-09-15'), to: d('2026-11-19') }, 'month')).toEqual([
        '2026-09',
        '2026-10',
        '2026-11',
      ]);
    });

    it('crosses the year', () => {
      expect(periodKeys({ from: d('2026-12-31'), to: d('2027-01-01') }, 'month')).toEqual([
        '2026-12',
        '2027-01',
      ]);
    });

    it('lists every day, both ends included', () => {
      expect(periodKeys({ from: d('2026-02-27'), to: d('2026-03-02') }, 'day')).toEqual([
        '2026-02-27',
        '2026-02-28',
        '2026-03-01',
        '2026-03-02',
      ]);
    });

    it('periodKey matches the SQL to_char formats', () => {
      expect(periodKey(d('2026-11-09'), 'day')).toBe('2026-11-09');
      expect(periodKey(d('2026-11-09'), 'month')).toBe('2026-11');
    });
  });

  describe('heatmapCells', () => {
    it('returns the full 7 × 24 grid, Monday 00:00 first, zeros filled', () => {
      const cells = heatmapCells([
        { weekday: 1, hour: 7, count: 3 },
        { weekday: 7, hour: 23, count: 2 },
      ]);
      expect(cells).toHaveLength(168);
      expect(cells[0]).toEqual({ weekday: 1, hour: 0, count: 0 });
      expect(cells[7]).toEqual({ weekday: 1, hour: 7, count: 3 });
      expect(cells[167]).toEqual({ weekday: 7, hour: 23, count: 2 });
      expect(cells.reduce((s, c) => s + c.count, 0)).toBe(5);
    });
  });
});
