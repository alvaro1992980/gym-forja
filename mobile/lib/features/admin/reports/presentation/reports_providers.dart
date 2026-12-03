import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../../../core/realtime/realtime_client.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../members/domain/member_models.dart';
import '../data/reports_repository.dart';
import '../domain/report_models.dart';

part 'reports_providers.g.dart';

/// Dashboard cards (section 9.3 #1). Reloads on a live check-in (today's
/// count, inside now) and after the socket reconnects.
@riverpod
Future<DashboardStats> dashboardStats(Ref ref) {
  ref.listen(realtimeEventsProvider, (_, next) {
    if (next case AsyncData(value: CheckinCreated() || RealtimeReady())) {
      ref.invalidateSelf();
    }
  });
  return ref.watch(reportsRepositoryProvider).dashboard();
}

/// The period the reports screen shows.
enum ReportRange {
  days30,
  months3,
  months6,
  months12;

  /// Revenue by day for 30 days, by month otherwise.
  ReportGroupBy get groupBy =>
      this == days30 ? ReportGroupBy.day : ReportGroupBy.month;

  /// First day of the range: 30 days back, or the 1st of the month
  /// 2, 5 or 11 months back (so every bar is a whole month).
  DateTime from(DateTime today) => switch (this) {
    days30 => today.subtract(const Duration(days: 29)),
    months3 => DateTime(today.year, today.month - 2),
    months6 => DateTime(today.year, today.month - 5),
    months12 => DateTime(today.year, today.month - 11),
  };
}

@riverpod
class ReportRangeController extends _$ReportRangeController {
  @override
  ReportRange build() => ReportRange.months6;

  void select(ReportRange range) => state = range;
}

/// Revenue for the selected range (non-voided payments).
@riverpod
Future<RevenueReport> revenueReport(Ref ref) {
  final range = ref.watch(reportRangeControllerProvider);
  final today = ref.watch(clockProvider).today();
  return ref
      .watch(reportsRepositoryProvider)
      .revenue(
        groupBy: range.groupBy,
        from: toApiDate(range.from(today)),
        to: toApiDate(today),
      );
}

/// Check-ins per day and busy hours for the selected range.
@riverpod
Future<AttendanceReport> attendanceReport(Ref ref) {
  final range = ref.watch(reportRangeControllerProvider);
  final today = ref.watch(clockProvider).today();
  return ref
      .watch(reportsRepositoryProvider)
      .attendance(from: toApiDate(range.from(today)), to: toApiDate(today));
}

/// Members whose membership ends within 7 days, to call.
@riverpod
Future<List<ExpiringMember>> expiringMembers(Ref ref) =>
    ref.watch(reportsRepositoryProvider).expiring();

/// Inclusive date range of the payments list.
typedef DateSpan = ({DateTime from, DateTime to});

/// The payments list's range: this month by default.
@riverpod
class PaymentsRangeController extends _$PaymentsRangeController {
  @override
  DateSpan build() {
    final today = ref.watch(clockProvider).today();
    return (from: DateTime(today.year, today.month), to: today);
  }

  void select(DateSpan span) => state = span;
}

class PaymentsListState {
  const PaymentsListState({
    required this.items,
    required this.page,
    required this.hasMore,
    required this.totals,
    this.loadingMore = false,
  });

  final List<Payment> items;
  final int page;
  final bool hasMore;

  /// Every non-voided payment in the range, not only the loaded page.
  final AmountCount totals;
  final bool loadingMore;

  PaymentsListState copyWith({
    List<Payment>? items,
    int? page,
    bool? hasMore,
    bool? loadingMore,
  }) => PaymentsListState(
    items: items ?? this.items,
    page: page ?? this.page,
    hasMore: hasMore ?? this.hasMore,
    totals: totals,
    loadingMore: loadingMore ?? false,
  );
}

/// Pages of `GET /admin/payments` for the selected range, newest first.
@riverpod
class PaymentsList extends _$PaymentsList {
  @override
  Future<PaymentsListState> build() async {
    final page = await _fetch(ref.watch(paymentsRangeControllerProvider), 1);
    return PaymentsListState(
      items: page.items,
      page: 1,
      hasMore: page.hasMore,
      totals: page.totals,
    );
  }

  Future<PaymentsPage> _fetch(DateSpan span, int page) => ref
      .read(reportsRepositoryProvider)
      .payments(from: toApiDate(span.from), to: toApiDate(span.to), page: page);

  /// Infinite scroll; errors keep the loaded rows.
  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || !current.hasMore || current.loadingMore) return;
    state = AsyncData(current.copyWith(loadingMore: true));
    try {
      final next = await _fetch(
        ref.read(paymentsRangeControllerProvider),
        current.page + 1,
      );
      state = AsyncData(
        current.copyWith(
          items: [...current.items, ...next.items],
          page: next.page,
          hasMore: next.hasMore,
        ),
      );
    } on Object {
      state = AsyncData(current);
    }
  }
}
