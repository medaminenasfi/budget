import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../logic/budget_providers.dart';
import '../../shell/main_shell.dart';
import '../../widgets/ui_kit.dart';
import '../savings/savings_screen.dart';
import '../settings/recurring_rules_screen.dart';
import '../special/special_purchases_screen.dart';
import '../travel/travel_screen.dart';

/// Plans tab: special purchases, trips and savings goals behind one
/// segmented switch, so the bottom bar only carries the main destinations.
class PlansScreen extends ConsumerWidget {
  const PlansScreen({super.key});

  static const _sections = <Widget>[
    SpecialPurchasesScreen(embedded: true),
    TravelScreen(embedded: true),
    SavingsScreen(embedded: true),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final section = ref.watch(planSectionProvider);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page, AppSpacing.md, AppSpacing.xs, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l10n.navPlans, style: context.text.headlineSmall),
                        const SizedBox(height: 2),
                        Text(l10n.plansSubtitle, style: context.text.bodySmall),
                      ],
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: AppMotion.fast,
                    child: section == PlanSection.savings
                        ? IconButton(
                            key: const ValueKey('auto-save'),
                            tooltip: l10n.autoSave,
                            onPressed: () => showDialog<void>(
                              context: context,
                              builder: (_) => const AddRecurringRuleDialog(
                                  initialKind: RuleKind.autoSave),
                            ),
                            icon: const Icon(Icons.event_repeat),
                          )
                        : const SizedBox(width: 48, height: 48),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(AppSpacing.page, AppSpacing.md,
                  AppSpacing.page, AppSpacing.sm),
              child: _SectionSwitcher(
                selected: section.index,
                onSelected: (i) => ref
                    .read(planSectionProvider.notifier)
                    .state = PlanSection.values[i],
                items: [
                  (
                    Icons.shopping_bag_outlined,
                    l10n.navPurchases,
                    AppColors.special
                  ),
                  (Icons.flight_takeoff_rounded, l10n.travel, AppColors.travel),
                  (Icons.savings_outlined, l10n.savings, AppColors.savings),
                ],
              ),
            ),
            Expanded(
              child: FadeIndexedStack(
                index: section.index,
                children: _sections,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segmented control with a sliding highlight.
class _SectionSwitcher extends StatelessWidget {
  const _SectionSwitcher({
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  final List<(IconData, String, Color)> items;
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: AppRadius.medium,
      ),
      child: LayoutBuilder(builder: (context, constraints) {
        final width = constraints.maxWidth / items.length;
        return Stack(
          children: [
            AnimatedPositioned(
              duration: AppMotion.medium,
              curve: AppMotion.curve,
              left: (rtl ? items.length - 1 - selected : selected) * width,
              top: 0,
              bottom: 0,
              width: width,
              child: Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  boxShadow: AppShadows.card(Theme.of(context).brightness),
                ),
              ),
            ),
            Positioned.fill(
              child: Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      child: Semantics(
                        selected: i == selected,
                        button: true,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          onTap: () {
                            if (i != selected) HapticFeedback.selectionClick();
                            onSelected(i);
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(items[i].$1,
                                  size: 18,
                                  color: i == selected
                                      ? items[i].$3
                                      : palette.textSecondary),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  items[i].$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.labelLarge?.copyWith(
                                    fontSize: 13,
                                    color: i == selected
                                        ? palette.textPrimary
                                        : palette.textSecondary,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        );
      }),
    );
  }
}
