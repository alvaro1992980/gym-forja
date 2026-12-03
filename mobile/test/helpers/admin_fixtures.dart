import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/auth/token_storage.dart';
import 'package:gym_app/core/models/enums.dart';
import 'package:gym_app/core/models/paginated.dart';
import 'package:gym_app/core/push/push_service.dart';
import 'package:gym_app/core/utils/clock.dart';
import 'package:gym_app/core/utils/device_actions.dart';
import 'package:gym_app/features/admin/members/data/members_repository.dart';
import 'package:gym_app/features/admin/members/domain/member_models.dart';
import 'package:gym_app/features/admin/reports/data/reports_repository.dart';
import 'package:gym_app/features/admin/reports/domain/report_models.dart';
import 'package:gym_app/features/admin/settings/data/gym_admin_repository.dart';
import 'package:gym_app/features/auth/domain/current_user.dart';
import 'package:gym_app/features/notifications/data/notifications_repository.dart';
import 'package:mocktail/mocktail.dart';

import 'fakes.dart';

class MockMembersRepository extends Mock implements MembersRepository {}

class MockGymAdminRepository extends Mock implements GymAdminRepository {}

class MockDeviceActions extends Mock implements DeviceActions {}

class MockReportsRepository extends Mock implements ReportsRepository {}

/// Dashboard figures used by default (D9).
const dashboardStats = DashboardStats(
  checkinsToday: 23,
  insideNow: 7,
  activeByTier: {Tier.basic: 30, Tier.plus: 12, Tier.premium: 5},
  activeTotal: 47,
  expiringIn7Days: 4,
  expiredLast30Days: 3,
  revenueThisMonthCents: 660000,
  revenueLastMonthCents: 600000,
  currency: 'BOB',
);

RevenueReport revenueReport({
  ReportGroupBy groupBy = ReportGroupBy.month,
  List<({String period, AmountCount value})>? periods,
}) {
  final rows =
      periods ??
      [
        (period: '2026-06', value: const AmountCount(cents: 0, count: 0)),
        (period: '2026-07', value: const AmountCount(cents: 0, count: 0)),
        (period: '2026-08', value: const AmountCount(cents: 150000, count: 8)),
        (period: '2026-09', value: const AmountCount(cents: 420000, count: 20)),
        (period: '2026-10', value: const AmountCount(cents: 600000, count: 31)),
        (period: '2026-11', value: const AmountCount(cents: 660000, count: 33)),
      ];
  final total = rows.fold(0, (s, r) => s + r.value.cents);
  final count = rows.fold(0, (s, r) => s + r.value.count);
  return RevenueReport(
    from: groupBy == ReportGroupBy.month ? '2026-06-01' : '2026-10-21',
    to: '2026-11-19',
    groupBy: groupBy,
    currency: 'BOB',
    total: AmountCount(cents: total, count: count),
    periods: rows,
    byTier: {
      Tier.basic: AmountCount(cents: total - 500000, count: count - 12),
      Tier.plus: const AmountCount(cents: 300000, count: 8),
      Tier.premium: const AmountCount(cents: 200000, count: 4),
    },
    byMethod: {
      PaymentMethod.cash: AmountCount(cents: total - 330000, count: count - 9),
      PaymentMethod.transfer: const AmountCount(cents: 0, count: 0),
      PaymentMethod.qr: const AmountCount(cents: 330000, count: 9),
      PaymentMethod.card: const AmountCount(cents: 0, count: 0),
      PaymentMethod.other: const AmountCount(cents: 0, count: 0),
    },
  );
}

/// 30 days; Monday 18:00 is the busiest cell.
AttendanceReport attendanceReport() {
  final cells = List.filled(7 * 24, 0);
  cells[18] = 12; // Monday 18:00
  cells[7] = 5; // Monday 07:00
  cells[5 * 24 + 9] = 2; // Saturday 09:00
  return AttendanceReport(
    from: '2026-10-21',
    to: '2026-11-19',
    total: 19,
    days: [
      for (var i = 0; i < 30; i++)
        (
          date:
              '2026-${i < 11 ? '10-${21 + i}' : '11-${(i - 10).toString().padLeft(2, '0')}'}',
          count: i.isEven ? 1 : 0,
        ),
    ],
    cells: cells,
  );
}

const expiringMember = ExpiringMember(
  id: 'm1',
  firstName: 'Juan',
  lastName: 'Pérez',
  phone: '+59171234567',
  tier: Tier.basic,
  endDate: '2026-11-22',
  daysLeft: 4,
  lastCheckinAt: '2026-11-18T22:05:00.000Z',
);

/// Tests run on 2026-11-19 10:00.
final testClock = Clock(() => DateTime(2026, 11, 19, 10));

/// [R-46] An activation code generated "now" (15 minutes left).
ActivationCode testCode([String code = 'K7MP']) => ActivationCode(
  code: code,
  expiresAt: testClock.now().add(const Duration(minutes: 15)),
);

const admin = PersonRef(id: 'a1', firstName: 'Ana', lastName: 'Rojas');

MemberListItem listItem({
  String id = 'm1',
  String firstName = 'Juan',
  String lastName = 'Pérez',
  Tier tier = Tier.plus,
  MemberStatus status = MemberStatus.active,
  int daysLeft = 12,
  String endDate = '2026-11-30',
  String? lastCheckinAt,
}) => MemberListItem(
  id: id,
  firstName: firstName,
  lastName: lastName,
  phone: '+59171234567',
  isActive: status != MemberStatus.inactive,
  tier: tier,
  endDate: endDate,
  daysLeft: daysLeft,
  status: status,
  lastCheckinAt: lastCheckinAt,
);

Paginated<MemberListItem> page(List<MemberListItem> items, {int total = -1}) =>
    Paginated(
      items: items,
      page: 1,
      pageSize: 20,
      total: total < 0 ? items.length : total,
    );

Payment payment({
  String id = 'p1',
  PaymentKind kind = PaymentKind.newMembership,
  Tier tier = Tier.plus,
  int months = 1,
  String amount = '250.00',
  String? voidedAt,
  String? voidReason,
  PersonRef? member,
}) => Payment(
  id: id,
  memberId: 'm1',
  member: member,
  kind: kind,
  tier: tier,
  months: months,
  periodStart: '2026-11-01',
  periodEnd: '2026-11-30',
  amount: amount,
  suggestedAmount: amount,
  currency: 'BOB',
  method: PaymentMethod.cash,
  recordedBy: admin,
  paidAt: '2026-11-01T14:00:00.000Z',
  voidedAt: voidedAt,
  voidReason: voidReason,
);

MemberDetail detail({
  Tier tier = Tier.plus,
  MembershipStatus status = MembershipStatus.active,
  int daysLeft = 12,
  String endDate = '2026-11-30',
  bool isActive = true,
  List<Payment>? payments,
}) => MemberDetail(
  id: 'm1',
  firstName: 'Juan',
  lastName: 'Pérez',
  phone: '+59171234567',
  isActive: isActive,
  mustChangePassword: true,
  createdAt: '2026-11-01T14:00:00.000Z',
  membership: MembershipSummary(
    tier: tier,
    startDate: '2026-11-01',
    endDate: endDate,
    daysLeft: daysLeft,
    status: status,
  ),
  payments: payments ?? [payment()],
);

const prices = [
  TierPrice(tier: Tier.basic, monthlyCents: 15000, currency: 'BOB'),
  TierPrice(tier: Tier.plus, monthlyCents: 25000, currency: 'BOB'),
  TierPrice(tier: Tier.premium, monthlyCents: 40000, currency: 'BOB'),
];

/// Registers mocktail fallbacks for the admin repositories.
void registerAdminFallbacks() {
  registerFallbackValue(const MemberFilters());
  registerFallbackValue(Tier.basic);
  registerFallbackValue(PaymentMethod.cash);
  registerFallbackValue(StaffRole.trainer);
  registerFallbackValue(ReportGroupBy.month);
  registerFallbackValue(
    const NewMemberInput(
      firstName: '',
      lastName: '',
      phone: '',
      tier: Tier.basic,
      months: 1,
      amountCents: 0,
      method: PaymentMethod.cash,
    ),
  );
}

/// Fakes behind an admin session.
class AdminHarness {
  AdminHarness() {
    when(auth.me).thenAnswer((_) async => fakeUser());
    when(admin.prices).thenAnswer((_) async => prices);
    when(() => device.copy(any())).thenAnswer((_) async {});
    when(() => device.share(any())).thenAnswer((_) async {});
    when(device.alert).thenAnswer((_) async {});
    when(reports.dashboard).thenAnswer((_) async => dashboardStats);
    when(
      () => reports.revenue(
        groupBy: any(named: 'groupBy'),
        from: any(named: 'from'),
        to: any(named: 'to'),
      ),
    ).thenAnswer((_) async => revenueReport());
    when(
      () => reports.attendance(
        from: any(named: 'from'),
        to: any(named: 'to'),
      ),
    ).thenAnswer((_) async => attendanceReport());
    when(() => reports.expiring(days: any(named: 'days')))
        .thenAnswer((_) async => [expiringMember]);
  }

  final auth = MockAuthRepository();
  final members = MockMembersRepository();
  final admin = MockGymAdminRepository();
  final device = MockDeviceActions();
  final reports = MockReportsRepository();
  final checkins = emptyCheckins();
  final realtime = FakeRealtime();
  final preferences = FakePreferences();

  /// Starts the app signed in as an admin and opens [location] (null: stay
  /// where the app lands).
  Future<void> open(
    WidgetTester tester,
    String? location, {
    PushService? push,
    NotificationsRepository? notifications,
  }) async {
    await pumpGymApp(
      tester,
      repo: auth,
      storage: MemoryTokenStorage(storedTokens),
      checkins: checkins,
      realtime: realtime,
      preferences: preferences,
      push: push,
      notifications: notifications,
      overrides: <Override>[
        membersRepositoryProvider.overrideWithValue(members),
        gymAdminRepositoryProvider.overrideWithValue(admin),
        deviceActionsProvider.overrideWithValue(device),
        reportsRepositoryProvider.overrideWithValue(reports),
        clockProvider.overrideWithValue(testClock),
      ],
    );
    if (location != null) await goTo(tester, location);
  }
}
