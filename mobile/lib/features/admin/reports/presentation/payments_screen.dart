import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/models/money.dart';
import '../../../../core/utils/clock.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/async_view.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../members/presentation/member_detail_screen.dart';
import 'reports_providers.dart';

/// Every payment in a date range, newest first, with the total collected
/// (D9: "payments list with date range filter and totals").
class PaymentsScreen extends ConsumerWidget {
  const PaymentsScreen({super.key});

  Future<void> _pickRange(BuildContext context, WidgetRef ref) async {
    final today = ref.read(clockProvider).today();
    final current = ref.read(paymentsRangeControllerProvider);
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 3),
      lastDate: today,
      initialDateRange: DateTimeRange(start: current.from, end: current.to),
    );
    if (picked == null) return;
    ref.read(paymentsRangeControllerProvider.notifier).select((
      from: picked.start,
      to: picked.end,
    ));
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final span = ref.watch(paymentsRangeControllerProvider);
    final list = ref.watch(paymentsListProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.paymentsTitle)),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          l10n.paymentsRange(
                            formatDate(span.from),
                            formatDate(span.to),
                          ),
                          key: const Key('payments.range'),
                          style: theme.textTheme.titleSmall,
                        ),
                      ),
                      TextButton.icon(
                        key: const Key('payments.changeRange'),
                        onPressed: () => _pickRange(context, ref),
                        icon: const Icon(Icons.date_range),
                        label: Text(l10n.paymentsChangeRange),
                      ),
                    ],
                  ),
                  if (list.value case final state?) ...[
                    Text(
                      l10n.paymentsTotal(
                        Money.format(state.totals.cents),
                        state.totals.count,
                      ),
                      key: const Key('payments.total'),
                      style: theme.textTheme.headlineSmall,
                    ),
                    Text(
                      l10n.paymentsTotalHint,
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(paymentsListProvider.future),
              child: AsyncView(
                value: list,
                onRetry: () => ref.invalidate(paymentsListProvider),
                data: (state) => state.items.isEmpty
                    ? ListView(
                        children: [EmptyView(message: l10n.paymentsEmpty)],
                      )
                    : NotificationListener<ScrollNotification>(
                        onNotification: (n) {
                          if (n.metrics.extentAfter < 400) {
                            ref.read(paymentsListProvider.notifier).loadMore();
                          }
                          return false;
                        },
                        child: ListView.separated(
                          itemCount:
                              state.items.length + (state.hasMore ? 1 : 0),
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            if (i == state.items.length) {
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Center(
                                  child: CircularProgressIndicator(),
                                ),
                              );
                            }
                            final p = state.items[i];
                            return PaymentTile(
                              payment: p,
                              showMember: true,
                              onTap: () =>
                                  context.push('/admin/members/${p.memberId}'),
                            );
                          },
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
