import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../core/user_avatar.dart';
import '../../../data/repositories/budget_repository.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/charts.dart';
import '../../widgets/common_widgets.dart';
import '../debt/debt_tracker_screen.dart';
import '../monthly/monthly_expenses_screen.dart';
import '../savings/savings_screen.dart';
import '../settings/settings_screen.dart';
import '../special/special_purchases_screen.dart';
import '../travel/travel_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final dashboard = ref.watch(dashboardProvider);
    final alerts = ref.watch(budgetAlertsProvider);
    final currency = ref.watch(appCurrencyProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.homeTitle),
        actions: [
          IconButton(
            tooltip: l10n.accountAndSettings,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
            icon: Consumer(builder: (context, ref, _) {
              final user = ref.watch(currentUserProvider);
              return UserAvatar(
                name: user?.name ?? '?',
                path: user?.avatarPath,
                radius: 16,
              );
            }),
          ),
        ],
      ),
      body: dashboard.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => LoadError(error),
        data: (summaries) => RefreshIndicator(
          onRefresh: () async => ref.invalidate(dashboardProvider),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 96),
            children: [
              Consumer(builder: (context, ref, _) {
                final user = ref.watch(currentUserProvider);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user != null
                          ? l10n.helloName(user.name.split(' ').first)
                          : l10n.yourBudgetSummary,
                      style: Theme.of(context)
                          .textTheme
                          .headlineMedium
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.thisMonthIn(currency),
                      style: Theme.of(context)
                          .textTheme
                          .bodyLarge
                          ?.copyWith(color: subtleTextColor(context)),
                    ),
                  ],
                );
              }),
              const SizedBox(height: 16),
              alerts.when(
                loading: () => const SizedBox.shrink(),
                error: (_, __) => const SizedBox.shrink(),
                data: (items) => items.isEmpty
                    ? const SizedBox.shrink()
                    : Card(
                        elevation: 0,
                        color: Theme.of(context).colorScheme.errorContainer,
                        child: ListTile(
                          leading: Icon(Icons.warning_amber,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onErrorContainer),
                          title: Text(l10n.budgetAlerts),
                          subtitle: Text(items
                              .map((alert) => budgetAlertLine(l10n, alert))
                              .join('\n')),
                        ),
                      ),
              ),
              const SizedBox(height: 6),
              ...summaries.map((summary) => _SummaryCard(summary: summary)),
              const _DebtSummaryCard(),
              const SizedBox(height: 14),
              const _HomeTrendChart(),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showQuickAdd(context),
        icon: const Icon(Icons.add),
        label: Text(l10n.quickAdd),
      ),
    );
  }
}

/// Quick-add sheet (spec §6): jump straight into any add form.
Future<void> showQuickAdd(BuildContext context) {
  final l10n = context.l10n;
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) {
      void open(Widget dialog) {
        Navigator.pop(sheetContext);
        showDialog<void>(context: context, builder: (_) => dialog);
      }

      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.calendar_month),
              title: Text(l10n.addExpense),
              onTap: () => open(const AddExpenseDialog()),
            ),
            ListTile(
              leading: const Icon(Icons.shopping_bag_outlined),
              title: Text(l10n.addSpecialPurchase),
              onTap: () => open(const AddSpecialPurchaseDialog()),
            ),
            ListTile(
              leading: const Icon(Icons.flight_takeoff),
              title: Text(l10n.addTrip),
              onTap: () => open(const AddTripDialog()),
            ),
            ListTile(
              leading: const Icon(Icons.savings_outlined),
              title: Text(l10n.addSavingsGoal),
              onTap: () => open(const AddSavingDialog()),
            ),
            ListTile(
              leading: const Icon(Icons.account_balance_outlined),
              title: Text(l10n.addDebt),
              onTap: () => open(const AddDebtDialog()),
            ),
          ],
        ),
      );
    },
  );
}

/// Debt Tracker card + net position badge (spec §6).
class _DebtSummaryCard extends ConsumerWidget {
  const _DebtSummaryCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final totals = ref.watch(debtTotalsProvider);
    final currency = ref.watch(appCurrencyProvider);
    const color = Color(0xFF9B5DE5);
    final data = totals.valueOrNull;
    final hasDebts = data != null && (data.owe != 0 || data.owed != 0);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: color.withAlpha(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => openCategory(context, 'debt'),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              const CircleAvatar(
                backgroundColor: color,
                foregroundColor: Colors.white,
                child: Icon(Icons.account_balance_outlined),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.debtTracker,
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    if (!hasDebts)
                      Text(l10n.noActiveDebts,
                          style: TextStyle(color: subtleTextColor(context)))
                    else ...[
                      Text(l10n.youOweOwed(
                        formatAmount(data.owe, currency),
                        formatAmount(data.owed, currency),
                      )),
                      Text(
                        l10n.netPosition(
                            formatAmount(data.owed - data.owe, currency)),
                        style: TextStyle(
                          color: data.owed - data.owe < 0
                              ? Colors.red.shade700
                              : subtleTextColor(context),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeTrendChart extends ConsumerWidget {
  const _HomeTrendChart();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trend = ref.watch(sixMonthTrendProvider);
    return trend.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (points) => SixMonthTrendChart(points: points),
    );
  }
}

class _SummaryCard extends ConsumerWidget {
  const _SummaryCard({required this.summary});

  final CategorySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final type = summary.category.type;
    final color = Color(summary.category.colorValue);
    final currency = ref.watch(appCurrencyProvider);
    final isGoal = type == 'savings' || type == 'special';
    final String status;
    if (summary.budgetMinor == null) {
      status = type == 'special'
          ? l10n.addPurchaseToStart
          : type == 'savings'
              ? l10n.addGoalToStart
              : l10n.noBudgetSet;
    } else {
      status = l10n.remainingAmount(
          formatAmount(summary.remainingMinor, currency));
    }
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      color: color.withAlpha(28),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => openCategory(context, type),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color,
                foregroundColor: Colors.white,
                child: Icon(_iconFor(summary.category.icon)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(categoryLabel(l10n, type),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 8),
                    Text(
                      isGoal
                          ? l10n.fundedAmount(
                              formatAmount(summary.spentMinor, currency))
                          : l10n.spentAmount(
                              formatAmount(summary.spentMinor, currency)),
                    ),
                    if (summary.budgetMinor != null && summary.budgetMinor! > 0)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: LinearProgressIndicator(
                          value: (summary.spentMinor / summary.budgetMinor!)
                              .clamp(0.0, 1.0),
                          color: summary.remainingMinor < 0 && !isGoal
                              ? Colors.red.shade700
                              : color,
                          backgroundColor: color.withAlpha(40),
                        ),
                      ),
                    Text(
                      status,
                      style: TextStyle(
                        color: summary.budgetMinor != null &&
                                summary.remainingMinor < 0
                            ? Colors.red.shade700
                            : subtleTextColor(context),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _iconFor(String icon) {
  switch (icon) {
    case 'shopping_bag':
      return Icons.shopping_bag_outlined;
    case 'flight_takeoff':
      return Icons.flight_takeoff;
    case 'savings':
      return Icons.savings_outlined;
    case 'account_balance':
      return Icons.account_balance_outlined;
    default:
      return Icons.calendar_month;
  }
}

void openCategory(BuildContext context, String type) {
  final Widget screen;
  switch (type) {
    case 'special':
      screen = const SpecialPurchasesScreen();
      break;
    case 'travel':
      screen = const TravelScreen();
      break;
    case 'savings':
      screen = const SavingsScreen();
      break;
    case 'debt':
      screen = const DebtTrackerScreen();
      break;
    default:
      screen = const MonthlyExpensesScreen();
  }
  Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
}
