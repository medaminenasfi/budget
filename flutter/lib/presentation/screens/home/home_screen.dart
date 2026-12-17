import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../core/user_avatar.dart';
import '../../../data/repositories/budget_repository.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/common_widgets.dart';
import '../../widgets/ui_kit.dart';
import '../monthly/monthly_expenses_screen.dart';
import '../savings/savings_screen.dart';
import '../special/special_purchases_screen.dart';
import '../travel/travel_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dashboard = ref.watch(dashboardProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: dashboard.when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => LoadError(error),
          data: (summaries) {
            CategorySummary? find(String type) {
              for (final s in summaries) {
                if (s.category.type == type) return s;
              }
              return null;
            }

            final monthly = find('monthly');
            return RefreshIndicator(
              onRefresh: () async => ref.invalidate(dashboardProvider),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpacing.page,
                    AppSpacing.md, AppSpacing.page, AppSpacing.xxl),
                children: [
                  const _Greeting(),
                  const SizedBox(height: AppSpacing.lg),
                  if (monthly != null) _OverviewCard(summary: monthly),
                  const _AlertsBanner(),
                  SectionHeader(context.l10n.quickActions),
                  const _QuickActions(),
                  SectionHeader(context.l10n.yourBudgets),
                  for (final type in const ['special', 'travel', 'savings'])
                    if (find(type) != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                        child: _BudgetCard(summary: find(type)!),
                      ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Switches the bottom navigation to the tab that shows [type].
void openCategory(WidgetRef ref, String type) {
  final section = switch (type) {
    'special' => PlanSection.purchases,
    'travel' => PlanSection.travel,
    'savings' => PlanSection.savings,
    _ => null,
  };
  if (section == null) {
    ref.read(appTabProvider.notifier).state = AppTab.expenses;
    return;
  }
  ref.read(planSectionProvider.notifier).state = section;
  ref.read(appTabProvider.notifier).state = AppTab.plans;
}

// ---------------------------------------------------------------------------
// Greeting
// ---------------------------------------------------------------------------

class _Greeting extends ConsumerWidget {
  const _Greeting();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final user = ref.watch(currentUserProvider);
    final currency = ref.watch(appCurrencyProvider);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(l10n.thisMonthIn(currency),
                        style: context.text.labelMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis),
                  ),
                  if (ref.watch(demoModeProvider)) ...[
                    const SizedBox(width: AppSpacing.sm),
                    StatusPill(
                      label: l10n.demoBadge,
                      color: AppColors.accent,
                      icon: Icons.auto_awesome,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                user != null
                    ? l10n.helloName(user.name.split(' ').first)
                    : l10n.yourBudgetSummary,
                style: context.text.headlineMedium,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        Tooltip(
          message: l10n.accountAndSettings,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: () =>
                ref.read(appTabProvider.notifier).state = AppTab.settings,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppColors.primary.withAlpha(90), width: 2),
              ),
              child: UserAvatar(
                name: user?.name ?? '?',
                path: user?.avatarPath,
                radius: 20,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Monthly overview (hero)
// ---------------------------------------------------------------------------

class _OverviewCard extends ConsumerWidget {
  const _OverviewCard({required this.summary});

  final CategorySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final currency = ref.watch(appCurrencyProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final budget = summary.budgetMinor;
    final hasBudget = budget != null && budget > 0;
    final ratio = hasBudget ? summary.spentMinor / budget : 0.0;
    final over = hasBudget && summary.remainingMinor < 0;
    const onHero = Colors.white;
    final onHeroSoft = Colors.white.withAlpha(185);

    return Container(
      decoration: BoxDecoration(
        gradient: dark ? AppColors.heroGradientDark : AppColors.heroGradient,
        borderRadius: AppRadius.extraLarge,
        boxShadow: AppShadows.raised(Theme.of(context).brightness),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: () => openCategory(ref, 'monthly'),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(l10n.spentThisMonth,
                            style: context.text.labelMedium
                                ?.copyWith(color: onHeroSoft)),
                        const Spacer(),
                        if (hasBudget)
                          _HeroPill(
                            label: over
                                ? l10n.overBudget
                                : l10n.percentUsed((ratio * 100).round()),
                            warning: over || ratio >= 0.8,
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        formatAmount(summary.spentMinor, currency, whole: true),
                        style: context.text.displaySmall?.copyWith(
                          color: onHero,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                    ),
                    if (hasBudget) ...[
                      const SizedBox(height: 2),
                      Text(l10n.ofBudget(formatAmount(budget, currency, whole: true)),
                          style: context.text.bodyMedium
                              ?.copyWith(color: onHeroSoft)),
                      const SizedBox(height: AppSpacing.md),
                      AnimatedProgressBar(
                        value: ratio,
                        height: 8,
                        color: over ? const Color(0xFFFFB4A8) : onHero,
                        backgroundColor: Colors.white.withAlpha(40),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        over
                            ? l10n.overBudgetBy(
                                formatAmount(-summary.remainingMinor, currency,
                                    whole: true))
                            : l10n.leftToSpend(
                                formatAmount(summary.remainingMinor, currency,
                                    whole: true)),
                        style: context.text.titleSmall?.copyWith(
                          color: over ? const Color(0xFFFFD2CA) : onHero,
                          fontFeatures: AppTypography.tabular,
                        ),
                      ),
                    ] else ...[
                      const SizedBox(height: AppSpacing.sm),
                      Text(l10n.noBudgetHint,
                          style: context.text.bodyMedium
                              ?.copyWith(color: onHeroSoft)),
                      const SizedBox(height: AppSpacing.sm),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryDark,
                          minimumSize: const Size(0, 40),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                        onPressed: () {
                          ref.read(selectedMonthProvider.notifier).state =
                              DateTime(
                                  DateTime.now().year, DateTime.now().month);
                          showDialog<void>(
                            context: context,
                            builder: (_) => const SetBudgetDialog(),
                          );
                        },
                        icon: const Icon(Icons.account_balance_wallet_outlined,
                            size: 18),
                        label: Text(l10n.setBudget),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.label, required this.warning});

  final String label;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: warning
            ? AppColors.warning.withAlpha(60)
            : Colors.white.withAlpha(30),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: context.text.labelSmall?.copyWith(
          color: warning ? const Color(0xFFFFE0B2) : Colors.white,
          letterSpacing: 0,
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Alerts
// ---------------------------------------------------------------------------

class _AlertsBanner extends ConsumerWidget {
  const _AlertsBanner();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The monthly budget's usage is already shown on the hero card, so only
    // surface alerts that add information (e.g. a trip nearing its budget).
    final items = (ref.watch(budgetAlertsProvider).valueOrNull ?? const [])
        .where((a) => !a.isMonthly)
        .toList();
    if (items.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final warning = context.palette.warning;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md),
      child: AppCard(
        color: warning.withAlpha(28),
        borderColor: warning.withAlpha(70),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber_rounded, color: warning),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l10n.budgetAlerts, style: context.text.titleSmall),
                  const SizedBox(height: 4),
                  for (final alert in items)
                    Text(budgetAlertLine(l10n, alert),
                        style: context.text.bodySmall
                            ?.copyWith(color: context.palette.textPrimary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Quick actions
// ---------------------------------------------------------------------------

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void open(Widget dialog) =>
        showDialog<void>(context: context, builder: (_) => dialog);
    return Row(
      children: [
        _QuickAction(
          icon: Icons.receipt_long_outlined,
          label: l10n.expenseShort,
          color: AppColors.monthly,
          onTap: () => open(const AddExpenseDialog()),
        ),
        _QuickAction(
          icon: Icons.shopping_bag_outlined,
          label: l10n.purchaseShort,
          color: AppColors.special,
          onTap: () => open(const AddSpecialPurchaseDialog()),
        ),
        _QuickAction(
          icon: Icons.flight_takeoff_rounded,
          label: l10n.tripShort,
          color: AppColors.travel,
          onTap: () => open(const AddTripDialog()),
        ),
        _QuickAction(
          icon: Icons.savings_outlined,
          label: l10n.goalShort,
          color: AppColors.savings,
          onTap: () => open(const AddSavingDialog()),
        ),
      ],
    );
  }
}

class _QuickAction extends StatelessWidget {
  const _QuickAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: AppCard(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
          onTap: onTap,
          child: Column(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  CategoryIcon(icon: icon, color: color, size: 42),
                  PositionedDirectional(
                    end: -4,
                    bottom: -4,
                    child: Container(
                      decoration: BoxDecoration(
                        color: color,
                        shape: BoxShape.circle,
                        border: Border.all(
                            color: context.palette.surface, width: 2),
                      ),
                      child:
                          const Icon(Icons.add, size: 12, color: Colors.white),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                label,
                style: context.text.labelMedium
                    ?.copyWith(color: context.palette.textPrimary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Category budget cards
// ---------------------------------------------------------------------------

class _BudgetCard extends ConsumerWidget {
  const _BudgetCard({required this.summary});

  final CategorySummary summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final type = summary.category.type;
    final color = AppColors.forCategory(type);
    final currency = ref.watch(appCurrencyProvider);
    final isGoal = type == 'savings' || type == 'special';
    final budget = summary.budgetMinor;
    final hasBudget = budget != null && budget > 0;
    final ratio = hasBudget ? summary.spentMinor / budget : 0.0;
    final over = hasBudget && !isGoal && summary.remainingMinor < 0;
    final palette = context.palette;

    final String status;
    if (!hasBudget) {
      status = type == 'special'
          ? l10n.addPurchaseToStart
          : type == 'savings'
              ? l10n.addGoalToStart
              : l10n.noBudgetSet;
    } else {
      status =
          l10n.remainingAmount(
          formatAmount(summary.remainingMinor, currency, whole: true));
    }

    return AppCard(
      onTap: () => openCategory(ref, type),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CategoryIcon(icon: categoryTypeIcon(type), color: color),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(categoryLabel(l10n, type),
                              style: context.text.titleSmall,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: AppSpacing.xs),
                        Text(
                          formatAmount(summary.spentMinor, currency,
                              whole: true),
                          style: context.text.titleSmall
                              ?.copyWith(fontFeatures: AppTypography.tabular),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            status,
                            style: context.text.bodySmall
                                ?.copyWith(color: over ? palette.error : null),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasBudget)
                          Text(
                            isGoal ? l10n.funded : l10n.spent,
                            style: context.text.labelSmall,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (hasBudget) ...[
            const SizedBox(height: AppSpacing.sm),
            AnimatedProgressBar(
              value: ratio,
              height: 6,
              color: over ? palette.error : color,
            ),
          ],
        ],
      ),
    );
  }
}
