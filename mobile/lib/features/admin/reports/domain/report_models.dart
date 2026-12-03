import '../../../../core/models/enums.dart';
import '../../../../core/models/money.dart';
import '../../members/domain/member_models.dart';

/// `GET /admin/reports/dashboard` (section 9.3 #1).
class DashboardStats {
  const DashboardStats({
    required this.checkinsToday,
    required this.insideNow,
    required this.activeByTier,
    required this.activeTotal,
    required this.expiringIn7Days,
    required this.expiredLast30Days,
    required this.revenueThisMonthCents,
    required this.revenueLastMonthCents,
    required this.currency,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    final active = json['activeMembers'] as Map<String, dynamic>;
    return DashboardStats(
      checkinsToday: json['checkinsToday'] as int,
      insideNow: json['insideNow'] as int,
      activeByTier: {for (final t in Tier.values) t: active[t.api] as int},
      activeTotal: active['total'] as int,
      expiringIn7Days: json['expiringIn7Days'] as int,
      expiredLast30Days: json['expiredLast30Days'] as int,
      revenueThisMonthCents: Money.centsFromApi(
        json['revenueThisMonth'] as String,
      ),
      revenueLastMonthCents: Money.centsFromApi(
        json['revenueLastMonth'] as String,
      ),
      currency: json['currency'] as String,
    );
  }

  final int checkinsToday;
  final int insideNow;
  final Map<Tier, int> activeByTier;
  final int activeTotal;
  final int expiringIn7Days;
  final int expiredLast30Days;
  final int revenueThisMonthCents;
  final int revenueLastMonthCents;
  final String currency;

  /// Change against last month in percent, or null when last month had none.
  int? get revenueChangePercent => revenueLastMonthCents == 0
      ? null
      : ((revenueThisMonthCents - revenueLastMonthCents) *
                100 /
                revenueLastMonthCents)
            .round();
}

/// An amount and how many payments make it.
class AmountCount {
  const AmountCount({required this.cents, required this.count});

  factory AmountCount.fromJson(Map<String, dynamic> json) => AmountCount(
    cents: Money.centsFromApi(json['amount'] as String),
    count: json['count'] as int,
  );

  final int cents;
  final int count;
}

enum ReportGroupBy {
  day,
  month;

  String get api => name;
}

/// `GET /admin/reports/revenue`: non-voided payments.
class RevenueReport {
  const RevenueReport({
    required this.from,
    required this.to,
    required this.groupBy,
    required this.currency,
    required this.total,
    required this.periods,
    required this.byTier,
    required this.byMethod,
  });

  factory RevenueReport.fromJson(Map<String, dynamic> json) => RevenueReport(
    from: json['from'] as String,
    to: json['to'] as String,
    groupBy: ReportGroupBy.values.byName(json['groupBy'] as String),
    currency: json['currency'] as String,
    total: AmountCount.fromJson(json['total'] as Map<String, dynamic>),
    periods: [
      for (final p in json['periods'] as List<dynamic>)
        (
          period: (p as Map<String, dynamic>)['period'] as String,
          value: AmountCount.fromJson(p),
        ),
    ],
    byTier: {
      for (final r in json['byTier'] as List<dynamic>)
        Tier.fromApi((r as Map<String, dynamic>)['tier'] as String):
            AmountCount.fromJson(r),
    },
    byMethod: {
      for (final r in json['byMethod'] as List<dynamic>)
        PaymentMethod.values.byName(
          ((r as Map<String, dynamic>)['method'] as String).toLowerCase(),
        ): AmountCount.fromJson(
          r,
        ),
    },
  );

  final String from;
  final String to;
  final ReportGroupBy groupBy;
  final String currency;
  final AmountCount total;

  /// Every period, oldest first: `2026-11` by month, `2026-11-19` by day.
  final List<({String period, AmountCount value})> periods;
  final Map<Tier, AmountCount> byTier;
  final Map<PaymentMethod, AmountCount> byMethod;
}

/// `GET /admin/reports/attendance`.
class AttendanceReport {
  const AttendanceReport({
    required this.from,
    required this.to,
    required this.total,
    required this.days,
    required this.cells,
  });

  factory AttendanceReport.fromJson(Map<String, dynamic> json) {
    final cells = List.filled(7 * 24, 0);
    for (final c in json['hours'] as List<dynamic>) {
      final cell = c as Map<String, dynamic>;
      cells[((cell['weekday'] as int) - 1) * 24 + (cell['hour'] as int)] =
          cell['count'] as int;
    }
    return AttendanceReport(
      from: json['from'] as String,
      to: json['to'] as String,
      total: json['total'] as int,
      days: [
        for (final d in json['days'] as List<dynamic>)
          (
            date: (d as Map<String, dynamic>)['date'] as String,
            count: d['count'] as int,
          ),
      ],
      cells: cells,
    );
  }

  final String from;
  final String to;
  final int total;

  /// Every day, oldest first.
  final List<({String date, int count})> days;

  /// 7 × 24 check-ins: index `(weekday − 1) × 24 + hour`, Monday = 1.
  final List<int> cells;

  int count(int weekday, int hour) => cells[(weekday - 1) * 24 + hour];

  int get busiest => cells.fold(0, (m, c) => c > m ? c : m);
}

/// `GET /admin/reports/expiring` item: a member to call.
class ExpiringMember {
  const ExpiringMember({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.phone,
    required this.tier,
    required this.endDate,
    required this.daysLeft,
    required this.lastCheckinAt,
  });

  factory ExpiringMember.fromJson(Map<String, dynamic> json) => ExpiringMember(
    id: json['id'] as String,
    firstName: json['firstName'] as String,
    lastName: json['lastName'] as String,
    phone: json['phone'] as String,
    tier: Tier.fromApi(json['tier'] as String),
    endDate: json['endDate'] as String,
    daysLeft: json['daysLeft'] as int,
    lastCheckinAt: json['lastCheckinAt'] as String?,
  );

  final String id;
  final String firstName;
  final String lastName;
  final String phone;
  final Tier tier;
  final String endDate;
  final int daysLeft;
  final String? lastCheckinAt;

  String get fullName => '$firstName $lastName';
}

/// `GET /admin/payments`: a page plus the totals of every matching,
/// non-voided payment.
class PaymentsPage {
  const PaymentsPage({
    required this.items,
    required this.page,
    required this.total,
    required this.pageSize,
    required this.totals,
  });

  factory PaymentsPage.fromJson(Map<String, dynamic> json) => PaymentsPage(
    items: [
      for (final p in json['items'] as List<dynamic>)
        Payment.fromJson(p as Map<String, dynamic>),
    ],
    page: json['page'] as int,
    pageSize: json['pageSize'] as int,
    total: json['total'] as int,
    totals: AmountCount.fromJson(json['totals'] as Map<String, dynamic>),
  );

  final List<Payment> items;
  final int page;
  final int pageSize;
  final int total;
  final AmountCount totals;

  bool get hasMore => page * pageSize < total;
}
