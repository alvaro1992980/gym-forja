import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gym_app/core/models/enums.dart';
import 'package:gym_app/core/realtime/realtime_client.dart';
import 'package:gym_app/features/admin/members/domain/member_models.dart';
import 'package:gym_app/features/admin/members/presentation/member_detail_screen.dart';
import 'package:gym_app/features/admin/members/presentation/members_list_screen.dart';
import 'package:gym_app/features/admin/reports/domain/report_models.dart';
import 'package:gym_app/features/admin/reports/presentation/payments_screen.dart';
import 'package:gym_app/features/admin/reports/presentation/reports_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/admin_fixtures.dart';
import '../../helpers/fakes.dart';

String cardText(WidgetTester tester, String key) => [
  for (final t in tester.widgetList<Text>(
    find.descendant(of: find.byKey(Key(key)), matching: find.byType(Text)),
  ))
    t.data ?? '',
].join(' | ');

/// Scrolls the reports list (lazy) until [finder] is built and visible.
Future<void> scrollTo(WidgetTester tester, Finder finder) => tester
    .scrollUntilVisible(finder, 300, scrollable: find.byType(Scrollable).first);

void main() {
  setUpAll(registerAdminFallbacks);

  late AdminHarness h;
  setUp(() {
    h = AdminHarness();
    when(() => h.members.detail('m1')).thenAnswer((_) async => detail());
    when(() => h.members.list(any(), page: any(named: 'page')))
        .thenAnswer((_) async => page([listItem()]));
  });

  group('dashboard (9.3 #1)', () {
    testWidgets('shows the cards from GET /admin/reports/dashboard', (
      tester,
    ) async {
      usePhoneScreen(tester);
      await h.open(tester, '/admin');

      expect(cardText(tester, 'dashboard.checkinsToday'), contains('23'));
      expect(cardText(tester, 'dashboard.insideNow'), contains('7'));
      expect(cardText(tester, 'dashboard.activeMembers'), contains('47'));
      expect(find.byKey(const Key('dashboard.active.plus')), findsOneWidget);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('dashboard.active.plus')))
            .data,
        '12',
      );
      expect(cardText(tester, 'dashboard.expiring'), contains('4'));
      expect(cardText(tester, 'dashboard.expired'), contains('3'));
      final revenue = cardText(tester, 'dashboard.revenue');
      expect(revenue, contains('Bs 6.600,00'));
      expect(revenue, contains(en.dashboardRevenueLastMonth('Bs 6.000,00')));
      // +10 %: arrow and sign, not color alone (section 10).
      expect(revenue, contains(en.dashboardRevenueChange('+10')));
      expect(find.byIcon(Icons.trending_up), findsOneWidget);
    });

    testWidgets('"ending in 7 days" opens the members list on Por vencer', (
      tester,
    ) async {
      usePhoneScreen(tester);
      await h.open(tester, '/admin');
      await tapVisible(tester, find.byKey(const Key('dashboard.expiring')));

      expect(find.byType(MembersListScreen), findsOneWidget);
      verify(
        () => h.members.list(
          const MemberFilters(status: MemberStatusFilter.expiring),
          page: any(named: 'page'),
        ),
      ).called(greaterThanOrEqualTo(1));
    });

    testWidgets('a live check-in reloads the figures', (tester) async {
      await h.open(tester, '/admin');
      clearInteractions(h.reports);
      h.realtime.emit(
        const CheckinCreated(
          checkinId: 'c9',
          member: EventMember(id: 'm9', firstName: 'Eva', lastName: 'Live'),
          tier: Tier.basic,
          daysLeft: 20,
          createdAt: '2026-11-19T14:00:00.000Z',
        ),
      );
      await tester.pumpAndSettle();
      verify(h.reports.dashboard).called(1);
    });

    testWidgets('an error shows Retry, which loads again', (tester) async {
      var calls = 0;
      when(h.reports.dashboard).thenAnswer((_) async {
        if (calls++ == 0) throw Exception('offline');
        return dashboardStats;
      });
      await h.open(tester, '/admin');
      expect(find.text(en.commonRetry), findsOneWidget);
      await tester.tap(find.text(en.commonRetry));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('dashboard.revenue')), findsOneWidget);
    });

    testWidgets('a renewal reloads the dashboard figures', (tester) async {
      when(
        () => h.members.previewRenewal(
          'm1',
          tier: any(named: 'tier'),
          months: any(named: 'months'),
        ),
      ).thenAnswer(
        (_) async => const PaymentPreview(
          periodStart: '2026-12-01',
          periodEnd: '2026-12-31',
          suggestedAmount: '250.00',
          currency: 'BOB',
          tierApplies: TierApplies.unchanged,
        ),
      );
      when(
        () => h.members.renew(
          'm1',
          tier: any(named: 'tier'),
          months: any(named: 'months'),
          amountCents: any(named: 'amountCents'),
          method: any(named: 'method'),
          note: any(named: 'note'),
          applyTierNow: any(named: 'applyTierNow'),
        ),
      ).thenAnswer((_) async {});
      usePhoneScreen(tester);
      await h.open(tester, '/admin');
      clearInteractions(h.reports);
      await goTo(tester, '/admin/members/m1/renew');
      await tapVisible(tester, find.byKey(const Key('renew.confirm')));
      await goTo(tester, '/admin');
      verify(h.reports.dashboard).called(1);
    });
  });

  group('reports (9.3 #10)', () {
    testWidgets(
      '6 months by default: revenue bars, totals by tier and method',
      (tester) async {
        usePhoneScreen(tester);
        await h.open(tester, '/admin/more/reports');
        expect(find.byType(ReportsScreen), findsOneWidget);

        verify(
          () => h.reports.revenue(
            groupBy: ReportGroupBy.month,
            from: '2026-06-01',
            to: '2026-11-19',
          ),
        ).called(1);
        final chart = tester.widget<BarChart>(find.byType(BarChart));
        expect(chart.data.barGroups, hasLength(6));
        expect(chart.data.barGroups.last.barRods.single.toY, 6600);
        expect(
          tester
              .widget<Text>(find.byKey(const Key('reports.revenueTotal')))
              .data,
          en.reportsRevenueTotal('Bs 18.300,00', 92),
        );
        expect(find.byKey(const Key('reports.tier.premium')), findsOneWidget);
        // Methods without payments are left out.
        expect(find.byKey(const Key('reports.method.qr')), findsOneWidget);
        expect(find.byKey(const Key('reports.method.card')), findsNothing);
      },
    );

    testWidgets('30 days: revenue by day and attendance from 2026-10-21', (
      tester,
    ) async {
      usePhoneScreen(tester);
      await h.open(tester, '/admin/more/reports');
      await tapVisible(tester, find.byKey(const Key('reports.range.days30')));

      verify(
        () => h.reports.revenue(
          groupBy: ReportGroupBy.day,
          from: '2026-10-21',
          to: '2026-11-19',
        ),
      ).called(1);
      verify(() => h.reports.attendance(from: '2026-10-21', to: '2026-11-19'))
          .called(1);
    });

    testWidgets('attendance line and busy hours grid', (tester) async {
      usePhoneScreen(tester);
      await h.open(tester, '/admin/more/reports');

      final line = tester.widget<LineChart>(find.byType(LineChart));
      expect(line.data.lineBarsData.single.spots, hasLength(30));
      await scrollTo(tester, find.byKey(const Key('reports.heat.1.18')));
      expect(
        tester
            .widget<Text>(find.byKey(const Key('reports.attendanceTotal')))
            .data,
        en.reportsAttendanceTotal(19),
      );
      // Only hours with check-ins get a column: 7, 9 and 18.
      expect(find.byKey(const Key('reports.heat.1.7')), findsOneWidget);
      expect(find.byKey(const Key('reports.heat.6.9')), findsOneWidget);
      expect(find.byKey(const Key('reports.heat.1.12')), findsNothing);
      final busiest = tester.widget<Container>(
        find.byKey(const Key('reports.heat.1.18')),
      );
      final quiet = tester.widget<Container>(
        find.byKey(const Key('reports.heat.6.9')),
      );
      Color colorOf(Container c) => (c.decoration! as BoxDecoration).color!;
      expect(colorOf(busiest).a, greaterThan(colorOf(quiet).a));
    });

    testWidgets('expiring members: WhatsApp with a reminder, tap opens', (
      tester,
    ) async {
      when(() => h.device.whatsApp(any(), text: any(named: 'text')))
          .thenAnswer((_) async => true);
      usePhoneScreen(tester);
      await h.open(tester, '/admin/more/reports');
      final tile = find.byKey(const Key('reports.expiring.m1'));
      await scrollTo(tester, tile);
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: tile, matching: find.text('Juan Pérez')),
        findsOneWidget,
      );

      await tester.tap(
        find.descendant(of: tile, matching: find.byTooltip(en.memberWhatsApp)),
      );
      verify(
        () => h.device.whatsApp(
          '+59171234567',
          text: en.reportsExpiringMessage('Juan', '22/11/2026'),
        ),
      ).called(1);

      await tester.tap(
        find.descendant(of: tile, matching: find.text('Juan Pérez')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(MemberDetailScreen), findsOneWidget);
    });

    testWidgets('nobody expiring shows a message', (tester) async {
      when(() => h.reports.expiring(days: any(named: 'days')))
          .thenAnswer((_) async => []);
      usePhoneScreen(tester);
      await h.open(tester, '/admin/more/reports');
      await scrollTo(tester, find.text(en.reportsExpiringEmpty));
      expect(find.text(en.reportsExpiringEmpty), findsOneWidget);
    });

    testWidgets('Más → Reportes and Pagos', (tester) async {
      when(
        () => h.reports.payments(
          from: any(named: 'from'),
          to: any(named: 'to'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((_) async => paymentsPage([]));
      await h.open(tester, '/admin/more');
      await tester.tap(find.byKey(const Key('more.reports')));
      await tester.pumpAndSettle();
      expect(find.byType(ReportsScreen), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('more.payments')));
      await tester.pumpAndSettle();
      expect(find.byType(PaymentsScreen), findsOneWidget);
    });
  });

  testWidgets('dashboard and reports fit at 1.3× text (section 10)', (
    tester,
  ) async {
    usePhoneScreen(tester);
    tester.platformDispatcher.textScaleFactorTestValue = 1.3;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await h.open(tester, '/admin');
    expect(find.byKey(const Key('dashboard.revenue')), findsOneWidget);
    await goTo(tester, '/admin/more/reports');
    await scrollTo(tester, find.byKey(const Key('reports.expiring.m1')));
    // A RenderFlex overflow would have failed the test already.
    expect(tester.takeException(), isNull);
  });

  group('payments list', () {
    testWidgets('this month by default, with totals and who paid', (
      tester,
    ) async {
      when(
        () => h.reports.payments(
          from: any(named: 'from'),
          to: any(named: 'to'),
          page: any(named: 'page'),
        ),
      ).thenAnswer(
        (_) async => paymentsPage([
          payment(
            id: 'p2',
            kind: PaymentKind.renewal,
            member: const PersonRef(
              id: 'm1',
              firstName: 'Juan',
              lastName: 'Pérez',
            ),
          ),
          payment(
            id: 'p1',
            voidedAt: '2026-11-02T14:00:00.000Z',
            voidReason: 'Error',
            member: const PersonRef(
              id: 'm1',
              firstName: 'Juan',
              lastName: 'Pérez',
            ),
          ),
        ], totals: const AmountCount(cents: 25000, count: 1)),
      );
      usePhoneScreen(tester);
      await h.open(tester, '/admin/more/payments');

      verify(
        () => h.reports.payments(from: '2026-11-01', to: '2026-11-19', page: 1),
      ).called(1);
      expect(
        tester.widget<Text>(find.byKey(const Key('payments.range'))).data,
        en.paymentsRange('01/11/2026', '19/11/2026'),
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('payments.total'))).data,
        en.paymentsTotal('Bs 250,00', 1),
      );
      expect(find.text('Juan Pérez'), findsNWidgets(2));
      expect(find.text(en.paymentVoided('Error')), findsOneWidget);

      await tester.tap(find.byKey(const Key('payment.p2')));
      await tester.pumpAndSettle();
      expect(find.byType(MemberDetailScreen), findsOneWidget);
    });

    testWidgets('no payments in the range', (tester) async {
      when(
        () => h.reports.payments(
          from: any(named: 'from'),
          to: any(named: 'to'),
          page: any(named: 'page'),
        ),
      ).thenAnswer((_) async => paymentsPage([]));
      await h.open(tester, '/admin/more/payments');
      expect(find.text(en.paymentsEmpty), findsOneWidget);
    });
  });
}

PaymentsPage paymentsPage(
  List<Payment> items, {
  AmountCount totals = const AmountCount(cents: 0, count: 0),
}) => PaymentsPage(
  items: items,
  page: 1,
  pageSize: 30,
  total: items.length,
  totals: totals,
);
