import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/models/enums.dart';
import '../../../../core/models/money.dart';
import '../../../../core/widgets/async_view.dart';
import '../../../../core/widgets/tier_badge.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../members/domain/member_models.dart';
import '../../members/presentation/members_providers.dart';
import '../domain/report_models.dart';
import 'reports_providers.dart';

/// Metric cards of the admin dashboard (section 9.3 #1).
class DashboardCards extends ConsumerWidget {
  const DashboardCards({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => AsyncView(
    value: ref.watch(dashboardStatsProvider),
    onRetry: () => ref.invalidate(dashboardStatsProvider),
    data: (stats) => _Cards(stats: stats),
  );
}

class _Cards extends ConsumerWidget {
  const _Cards({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    void members(MemberStatusFilter status) {
      ref.read(memberFiltersControllerProvider.notifier).show(status);
      context.go('/admin/members');
    }

    Widget pair(Widget a, Widget b) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Expanded(child: a),
          Expanded(child: b),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          pair(
            _StatCard(
              key: const Key('dashboard.checkinsToday'),
              icon: Icons.login,
              label: l10n.dashboardCheckinsToday,
              value: '${stats.checkinsToday}',
              onTap: () => context.go('/admin/checkins'),
            ),
            _StatCard(
              key: const Key('dashboard.insideNow'),
              icon: Icons.groups_outlined,
              label: l10n.dashboardInsideNow,
              value: '${stats.insideNow}',
              onTap: () => context.go('/admin/checkins'),
            ),
          ),
          _StatCard(
            key: const Key('dashboard.activeMembers'),
            icon: Icons.verified_user_outlined,
            label: l10n.dashboardActiveMembers,
            value: '${stats.activeTotal}',
            onTap: () => members(MemberStatusFilter.active),
            footer: Wrap(
              spacing: 12,
              runSpacing: 4,
              children: [
                for (final tier in Tier.values)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TierBadge(tier),
                      const SizedBox(width: 4),
                      Text(
                        '${stats.activeByTier[tier]}',
                        key: Key('dashboard.active.${tier.name}'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          pair(
            _StatCard(
              key: const Key('dashboard.expiring'),
              icon: Icons.hourglass_bottom,
              label: l10n.dashboardExpiring,
              value: '${stats.expiringIn7Days}',
              warning: stats.expiringIn7Days > 0,
              onTap: () => members(MemberStatusFilter.expiring),
            ),
            _StatCard(
              key: const Key('dashboard.expired'),
              icon: Icons.event_busy_outlined,
              label: l10n.dashboardExpired,
              value: '${stats.expiredLast30Days}',
              onTap: () => members(MemberStatusFilter.expired),
            ),
          ),
          _StatCard(
            key: const Key('dashboard.revenue'),
            icon: Icons.payments_outlined,
            label: l10n.dashboardRevenue,
            value: Money.format(
              stats.revenueThisMonthCents,
              currency: stats.currency,
            ),
            onTap: () => context.go('/admin/more/payments'),
            footer: _RevenueComparison(stats: stats),
          ),
        ],
      ),
    );
  }
}

class _RevenueComparison extends StatelessWidget {
  const _RevenueComparison({required this.stats});

  final DashboardStats stats;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final change = stats.revenueChangePercent;
    final last = Text(
      l10n.dashboardRevenueLastMonth(
        Money.format(stats.revenueLastMonthCents, currency: stats.currency),
      ),
    );
    if (change == null) return last;
    final up = change >= 0;
    // Never color alone (section 10): the arrow and the sign say it too.
    final color = up ? Colors.green.shade700 : theme.colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        last,
        Row(
          children: [
            Icon(
              up ? Icons.trending_up : Icons.trending_down,
              size: 18,
              color: color,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                l10n.dashboardRevenueChange(up ? '+$change' : '$change'),
                key: const Key('dashboard.revenueChange'),
                style: TextStyle(color: color),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.footer,
    this.warning = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final Widget? footer;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final accent = warning ? Colors.orange.shade800 : theme.colorScheme.primary;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, size: 20, color: accent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(label, style: theme.textTheme.labelLarge),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                value,
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: accent,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (footer != null) ...[const SizedBox(height: 6), footer!],
            ],
          ),
        ),
      ),
    );
  }
}
