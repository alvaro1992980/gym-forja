// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'reports_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning
/// Dashboard cards (section 9.3 #1). Reloads on a live check-in (today's
/// count, inside now) and after the socket reconnects.

@ProviderFor(dashboardStats)
final dashboardStatsProvider = DashboardStatsProvider._();

/// Dashboard cards (section 9.3 #1). Reloads on a live check-in (today's
/// count, inside now) and after the socket reconnects.

final class DashboardStatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<DashboardStats>,
          DashboardStats,
          FutureOr<DashboardStats>
        >
    with $FutureModifier<DashboardStats>, $FutureProvider<DashboardStats> {
  /// Dashboard cards (section 9.3 #1). Reloads on a live check-in (today's
  /// count, inside now) and after the socket reconnects.
  DashboardStatsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'dashboardStatsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$dashboardStatsHash();

  @$internal
  @override
  $FutureProviderElement<DashboardStats> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<DashboardStats> create(Ref ref) {
    return dashboardStats(ref);
  }
}

String _$dashboardStatsHash() => r'8a3a6af38a126f55bb13988c9b07306b855071d5';

@ProviderFor(ReportRangeController)
final reportRangeControllerProvider = ReportRangeControllerProvider._();

final class ReportRangeControllerProvider
    extends $NotifierProvider<ReportRangeController, ReportRange> {
  ReportRangeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'reportRangeControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$reportRangeControllerHash();

  @$internal
  @override
  ReportRangeController create() => ReportRangeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(ReportRange value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<ReportRange>(value),
    );
  }
}

String _$reportRangeControllerHash() =>
    r'3faa76e6147464554e467d71b82e67ee30f079b3';

abstract class _$ReportRangeController extends $Notifier<ReportRange> {
  ReportRange build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<ReportRange, ReportRange>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<ReportRange, ReportRange>,
              ReportRange,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Revenue for the selected range (non-voided payments).

@ProviderFor(revenueReport)
final revenueReportProvider = RevenueReportProvider._();

/// Revenue for the selected range (non-voided payments).

final class RevenueReportProvider
    extends
        $FunctionalProvider<
          AsyncValue<RevenueReport>,
          RevenueReport,
          FutureOr<RevenueReport>
        >
    with $FutureModifier<RevenueReport>, $FutureProvider<RevenueReport> {
  /// Revenue for the selected range (non-voided payments).
  RevenueReportProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'revenueReportProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$revenueReportHash();

  @$internal
  @override
  $FutureProviderElement<RevenueReport> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<RevenueReport> create(Ref ref) {
    return revenueReport(ref);
  }
}

String _$revenueReportHash() => r'908e9748d1a6e1f1778bae571b3971136f5f90e6';

/// Check-ins per day and busy hours for the selected range.

@ProviderFor(attendanceReport)
final attendanceReportProvider = AttendanceReportProvider._();

/// Check-ins per day and busy hours for the selected range.

final class AttendanceReportProvider
    extends
        $FunctionalProvider<
          AsyncValue<AttendanceReport>,
          AttendanceReport,
          FutureOr<AttendanceReport>
        >
    with $FutureModifier<AttendanceReport>, $FutureProvider<AttendanceReport> {
  /// Check-ins per day and busy hours for the selected range.
  AttendanceReportProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'attendanceReportProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$attendanceReportHash();

  @$internal
  @override
  $FutureProviderElement<AttendanceReport> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<AttendanceReport> create(Ref ref) {
    return attendanceReport(ref);
  }
}

String _$attendanceReportHash() => r'df8e5246e251fe7ea098c68645de7b6bde01781f';

/// Members whose membership ends within 7 days, to call.

@ProviderFor(expiringMembers)
final expiringMembersProvider = ExpiringMembersProvider._();

/// Members whose membership ends within 7 days, to call.

final class ExpiringMembersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<ExpiringMember>>,
          List<ExpiringMember>,
          FutureOr<List<ExpiringMember>>
        >
    with
        $FutureModifier<List<ExpiringMember>>,
        $FutureProvider<List<ExpiringMember>> {
  /// Members whose membership ends within 7 days, to call.
  ExpiringMembersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'expiringMembersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$expiringMembersHash();

  @$internal
  @override
  $FutureProviderElement<List<ExpiringMember>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<ExpiringMember>> create(Ref ref) {
    return expiringMembers(ref);
  }
}

String _$expiringMembersHash() => r'50846a2c7efee4c189914c557013d127fd548883';

/// The payments list's range: this month by default.

@ProviderFor(PaymentsRangeController)
final paymentsRangeControllerProvider = PaymentsRangeControllerProvider._();

/// The payments list's range: this month by default.
final class PaymentsRangeControllerProvider
    extends $NotifierProvider<PaymentsRangeController, DateSpan> {
  /// The payments list's range: this month by default.
  PaymentsRangeControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paymentsRangeControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentsRangeControllerHash();

  @$internal
  @override
  PaymentsRangeController create() => PaymentsRangeController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(DateSpan value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<DateSpan>(value),
    );
  }
}

String _$paymentsRangeControllerHash() =>
    r'756368475374a58b411487035f79304d9b7e759a';

/// The payments list's range: this month by default.

abstract class _$PaymentsRangeController extends $Notifier<DateSpan> {
  DateSpan build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<DateSpan, DateSpan>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<DateSpan, DateSpan>,
              DateSpan,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Pages of `GET /admin/payments` for the selected range, newest first.

@ProviderFor(PaymentsList)
final paymentsListProvider = PaymentsListProvider._();

/// Pages of `GET /admin/payments` for the selected range, newest first.
final class PaymentsListProvider
    extends $AsyncNotifierProvider<PaymentsList, PaymentsListState> {
  /// Pages of `GET /admin/payments` for the selected range, newest first.
  PaymentsListProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'paymentsListProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$paymentsListHash();

  @$internal
  @override
  PaymentsList create() => PaymentsList();
}

String _$paymentsListHash() => r'2c779cd009abc4e2491c969babe7815e6ea9d7cc';

/// Pages of `GET /admin/payments` for the selected range, newest first.

abstract class _$PaymentsList extends $AsyncNotifier<PaymentsListState> {
  FutureOr<PaymentsListState> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<AsyncValue<PaymentsListState>, PaymentsListState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<PaymentsListState>, PaymentsListState>,
              AsyncValue<PaymentsListState>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
