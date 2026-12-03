import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/models/enums.dart';
import '../../../../core/models/money.dart';
import '../../../../core/utils/device_actions.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_view.dart';
import '../../../../core/widgets/chip_bar.dart';
import '../../../../core/widgets/edge_to_edge.dart';
import '../../../../core/widgets/tier_badge.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../shared/labels.dart';
import '../domain/report_models.dart';
import 'reports_providers.dart';

/// Reports (section 9.3 #10): revenue by month (bars), attendance by day
/// (line), busy hours (7 × 24 grid) and members to call before they expire.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final range = ref.watch(reportRangeControllerProvider);
    Future<void> refresh() async {
      ref
        ..invalidate(revenueReportProvider)
        ..invalidate(attendanceReportProvider)
        ..invalidate(expiringMembersProvider);
      await ref.read(revenueReportProvider.future);
    }

    return Scaffold(
      appBar: AppBar(title: Text(l10n.reportsTitle)),
      body: RefreshIndicator(
        onRefresh: refresh,
        child: ListView(
          padding: edgeToEdgePadding(context, all: 0),
          children: [
            ChipBar(
              children: [
                for (final r in ReportRange.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      key: Key('reports.range.${r.name}'),
                      label: Text(_rangeLabel(l10n, r)),
                      selected: r == range,
                      onSelected: (_) => ref
                          .read(reportRangeControllerProvider.notifier)
                          .select(r),
                    ),
                  ),
              ],
            ),
            _Section(
              title: l10n.reportsRevenue,
              child: AsyncView(
                value: ref.watch(revenueReportProvider),
                onRetry: () => ref.invalidate(revenueReportProvider),
                data: (r) => _Revenue(report: r),
              ),
            ),
            _Section(
              title: l10n.reportsAttendance,
              child: AsyncView(
                value: ref.watch(attendanceReportProvider),
                onRetry: () => ref.invalidate(attendanceReportProvider),
                data: (r) => _Attendance(report: r),
              ),
            ),
            _Section(
              title: l10n.reportsBusyHours,
              child: AsyncView(
                value: ref.watch(attendanceReportProvider),
                onRetry: () => ref.invalidate(attendanceReportProvider),
                data: (r) => _BusyHours(report: r),
              ),
            ),
            _Section(
              title: l10n.reportsExpiring,
              child: AsyncView(
                value: ref.watch(expiringMembersProvider),
                onRetry: () => ref.invalidate(expiringMembersProvider),
                data: (items) => _Expiring(items: items),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _rangeLabel(AppLocalizations l10n, ReportRange r) =>
      switch (r) {
        ReportRange.days30 => l10n.reportsRange30Days,
        ReportRange.months3 => l10n.reportsRange3Months,
        ReportRange.months6 => l10n.reportsRange6Months,
        ReportRange.months12 => l10n.reportsRange12Months,
      };
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.fromLTRB(16, 4, 16, 12),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}

/// A small bottom-axis label.
Widget _bottomLabel(TitleMeta meta, String text) => SideTitleWidget(
  meta: meta,
  child: Text(text, style: const TextStyle(fontSize: 11)),
);

class _Revenue extends StatelessWidget {
  const _Revenue({required this.report});

  final RevenueReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final byMonth = report.groupBy == ReportGroupBy.month;
    final monthFormat = DateFormat.MMM(locale);
    String label(String period) => byMonth
        ? monthFormat.format(DateTime.parse('$period-01'))
        : '${parseApiDate(period).day}';
    String full(String period) => byMonth
        ? DateFormat.yMMMM(locale).format(DateTime.parse('$period-01'))
        : formatApiDate(period);
    final step = byMonth ? 1 : 5;
    final color = theme.colorScheme.primary;
    String money(int cents) => Money.format(cents, currency: report.currency);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.reportsRevenueTotal(
            money(report.total.cents),
            report.total.count,
          ),
          key: const Key('reports.revenueTotal'),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        Semantics(
          label: [
            for (final p in report.periods)
              '${full(p.period)}: ${money(p.value.cents)}',
          ].join('; '),
          child: ExcludeSemantics(
            child: SizedBox(
              height: 180,
              child: BarChart(
                BarChartData(
                  minY: 0,
                  barGroups: [
                    for (final (i, p) in report.periods.indexed)
                      BarChartGroupData(
                        x: i,
                        barRods: [
                          BarChartRodData(
                            toY: p.value.cents / 100,
                            color: color,
                            width: byMonth ? 18 : 6,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(3),
                            ),
                          ),
                        ],
                      ),
                  ],
                  gridData: const FlGridData(drawVerticalLine: false),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(),
                    rightTitles: const AxisTitles(),
                    topTitles: const AxisTitles(),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 24,
                        getTitlesWidget: (value, meta) {
                          final i = value.toInt();
                          if (i % step != 0 || i >= report.periods.length) {
                            return const SizedBox.shrink();
                          }
                          return _bottomLabel(
                            meta,
                            label(report.periods[i].period),
                          );
                        },
                      ),
                    ),
                  ),
                  barTouchData: BarTouchData(
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (group, _, rod, _) => BarTooltipItem(
                        '${full(report.periods[group.x].period)}\n'
                        '${money(report.periods[group.x].value.cents)}',
                        TextStyle(color: theme.colorScheme.onInverseSurface),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.reportsByTier, style: theme.textTheme.labelLarge),
        for (final tier in Tier.values)
          _AmountRow(
            key: Key('reports.tier.${tier.name}'),
            leading: TierBadge(tier),
            amount: money(report.byTier[tier]?.cents ?? 0),
            count: report.byTier[tier]?.count ?? 0,
          ),
        const SizedBox(height: 12),
        Text(l10n.reportsByMethod, style: theme.textTheme.labelLarge),
        for (final method in PaymentMethod.values)
          if ((report.byMethod[method]?.count ?? 0) > 0)
            _AmountRow(
              key: Key('reports.method.${method.name}'),
              leading: Text(l10n.methodLabel(method)),
              amount: money(report.byMethod[method]!.cents),
              count: report.byMethod[method]!.count,
            ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    super.key,
    required this.leading,
    required this.amount,
    required this.count,
  });

  final Widget leading;
  final String amount;
  final int count;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Flexible(child: leading),
              const SizedBox(width: 8),
              Text('× $count', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(amount),
      ],
    ),
  );
}

class _Attendance extends StatelessWidget {
  const _Attendance({required this.report});

  final AttendanceReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final color = theme.colorScheme.primary;
    final days = report.days;
    final step = days.length <= 31 ? 5 : (days.length / 6).ceil();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.reportsAttendanceTotal(report.total),
          key: const Key('reports.attendanceTotal'),
          style: theme.textTheme.titleSmall,
        ),
        const SizedBox(height: 12),
        ExcludeSemantics(
          child: SizedBox(
            height: 160,
            child: LineChart(
              LineChartData(
                minY: 0,
                lineBarsData: [
                  LineChartBarData(
                    spots: [
                      for (final (i, d) in days.indexed)
                        FlSpot(i.toDouble(), d.count.toDouble()),
                    ],
                    color: color,
                    barWidth: 2,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: color.withValues(alpha: 0.15),
                    ),
                  ),
                ],
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  rightTitles: const AxisTitles(),
                  topTitles: const AxisTitles(),
                  leftTitles: const AxisTitles(
                    sideTitles: SideTitles(showTitles: true, reservedSize: 32),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      interval: 1,
                      getTitlesWidget: (value, meta) {
                        final i = value.toInt();
                        if (value != i || i % step != 0 || i >= days.length) {
                          return const SizedBox.shrink();
                        }
                        final date = parseApiDate(days[i].date);
                        return _bottomLabel(meta, '${date.day}/${date.month}');
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipItems: (spots) => [
                      for (final s in spots)
                        LineTooltipItem(
                          '${formatApiDate(days[s.x.toInt()].date)}\n'
                          '${l10n.reportsAttendanceTotal(s.y.toInt())}',
                          TextStyle(color: theme.colorScheme.onInverseSurface),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Busy hours: one row per weekday, one cell per hour that had check-ins.
class _BusyHours extends StatelessWidget {
  const _BusyHours({required this.report});

  final AttendanceReport report;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final hours = [
      for (var h = 0; h < 24; h++)
        if ([for (var d = 1; d <= 7; d++) report.count(d, h)].any((c) => c > 0))
          h,
    ];
    if (hours.isEmpty) return Text(l10n.reportsAttendanceTotal(0));
    final busiest = report.busiest;
    final weekdayFormat = DateFormat.E(locale);
    final hourStep = hours.length > 12 ? 3 : 2;
    final empty = theme.colorScheme.surfaceContainerHighest;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.reportsBusyHoursHint, style: theme.textTheme.bodySmall),
        const SizedBox(height: 8),
        for (var d = 1; d <= 7; d++)
          Semantics(
            label: _rowLabel(weekdayFormat, d, hours),
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 1),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      // 2024-01-01 was a Monday.
                      child: Text(
                        weekdayFormat.format(DateTime(2024, 1, d)),
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    for (final h in hours)
                      Expanded(
                        child: Container(
                          key: Key('reports.heat.$d.$h'),
                          height: 18,
                          margin: const EdgeInsets.all(1),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: report.count(d, h) == 0
                                ? empty
                                : theme.colorScheme.primary.withValues(
                                    alpha:
                                        0.15 +
                                        0.85 * report.count(d, h) / busiest,
                                  ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ExcludeSemantics(
          child: Row(
            children: [
              const SizedBox(width: 40),
              for (final (i, h) in hours.indexed)
                Expanded(
                  child: Text(
                    i % hourStep == 0 ? '$h' : '',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall,
                    maxLines: 1,
                    overflow: TextOverflow.visible,
                    softWrap: false,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// "lun: 18:00 (12), 19:00 (9), 7:00 (8)" — the three busiest hours.
  String _rowLabel(DateFormat weekdayFormat, int weekday, List<int> hours) {
    final top = [...hours]
      ..sort((a, b) => report.count(weekday, b) - report.count(weekday, a));
    return '${weekdayFormat.format(DateTime(2024, 1, weekday))}: '
        '${top.take(3).where((h) => report.count(weekday, h) > 0).map((h) => '$h:00 (${report.count(weekday, h)})').join(', ')}';
  }
}

class _Expiring extends ConsumerWidget {
  const _Expiring({required this.items});

  final List<ExpiringMember> items;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    if (items.isEmpty) return Text(l10n.reportsExpiringEmpty);
    final actions = ref.read(deviceActionsProvider);
    return Column(
      children: [
        for (final m in items)
          ListTile(
            key: Key('reports.expiring.${m.id}'),
            contentPadding: EdgeInsets.zero,
            title: Text(m.fullName),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    TierBadge(m.tier),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${l10n.memberDaysLeftShort(m.daysLeft)} · '
                        '${formatApiDate(m.endDate)}',
                      ),
                    ),
                  ],
                ),
                Text(
                  m.lastCheckinAt == null
                      ? l10n.memberNoCheckins
                      : l10n.memberLastCheckin(formatInstant(m.lastCheckinAt!)),
                ),
              ],
            ),
            isThreeLine: true,
            onTap: () => context.push('/admin/members/${m.id}'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: l10n.memberCall,
                  icon: const Icon(Icons.call),
                  onPressed: () => actions.call(m.phone),
                ),
                IconButton(
                  tooltip: l10n.memberWhatsApp,
                  icon: const Icon(Icons.chat),
                  onPressed: () => actions.whatsApp(
                    m.phone,
                    text: l10n.reportsExpiringMessage(
                      m.firstName,
                      formatApiDate(m.endDate),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
