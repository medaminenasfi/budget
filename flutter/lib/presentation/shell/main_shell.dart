import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/l10n.dart';
import '../../logic/budget_providers.dart';
import '../screens/home/home_screen.dart';
import '../screens/monthly/monthly_expenses_screen.dart';
import '../screens/plans/plans_screen.dart';
import '../screens/settings/settings_screen.dart';
import '../widgets/ui_kit.dart';

/// The signed-in app: four top-level tabs behind a floating bottom bar.
/// Each tab keeps its state and scroll position (IndexedStack); detail
/// pages are pushed on top.
class MainShell extends ConsumerWidget {
  const MainShell({super.key});

  static const _pages = <Widget>[
    HomeScreen(),
    MonthlyExpensesScreen(),
    PlansScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final tab = ref.watch(appTabProvider);

    return PopScope(
      // Back from another tab returns Home before leaving the app.
      canPop: tab == AppTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) ref.read(appTabProvider.notifier).state = AppTab.home;
      },
      child: Scaffold(
        body: FadeIndexedStack(index: tab.index, children: _pages),
        bottomNavigationBar: AppBottomNavigation(
          selectedIndex: tab.index,
          onSelected: (index) =>
              ref.read(appTabProvider.notifier).state = AppTab.values[index],
          items: [
            AppNavItem(
              icon: Icons.space_dashboard_outlined,
              selectedIcon: Icons.space_dashboard_rounded,
              label: l10n.navHome,
            ),
            AppNavItem(
              icon: Icons.receipt_long_outlined,
              selectedIcon: Icons.receipt_long_rounded,
              label: l10n.navExpenses,
            ),
            AppNavItem(
              icon: Icons.flag_outlined,
              selectedIcon: Icons.flag_rounded,
              label: l10n.navPlans,
            ),
            AppNavItem(
              icon: Icons.settings_outlined,
              selectedIcon: Icons.settings_rounded,
              label: l10n.navSettings,
            ),
          ],
        ),
      ),
    );
  }
}

class AppNavItem {
  const AppNavItem({
    required this.icon,
    required this.selectedIcon,
    required this.label,
  });

  final IconData icon;
  final IconData selectedIcon;
  final String label;
}

/// Floating, rounded bottom bar. The selected item grows into a tinted pill
/// with its label; the others show their icon and a small label.
class AppBottomNavigation extends StatelessWidget {
  const AppBottomNavigation({
    required this.items,
    required this.selectedIndex,
    required this.onSelected,
    super.key,
  });

  final List<AppNavItem> items;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final brightness = Theme.of(context).brightness;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
              AppSpacing.md, AppSpacing.xs, AppSpacing.md, 0),
          child: Container(
            height: 68,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: AppRadius.extraLarge,
              border: Border.all(color: palette.border),
              boxShadow: AppShadows.raised(brightness),
            ),
            // Narrow phones show only icons for the unselected items.
            child: LayoutBuilder(builder: (context, constraints) {
              final compact = constraints.maxWidth < 340;
              return Row(
                children: [
                  for (var i = 0; i < items.length; i++)
                    Expanded(
                      flex: i == selectedIndex
                          ? (compact ? 7 : 5)
                          : (compact ? 2 : 3),
                      child: _NavButton(
                        item: items[i],
                        compact: compact,
                        selected: i == selectedIndex,
                        onTap: () {
                          if (i != selectedIndex) {
                            HapticFeedback.selectionClick();
                          }
                          onSelected(i);
                        },
                      ),
                    ),
                ],
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.item,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final AppNavItem item;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    // Brand indigo in both themes (see the FAB theme).
    const primary = AppColors.primary;
    return Semantics(
      selected: selected,
      button: true,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.large,
        child: Center(
          child: AnimatedContainer(
            duration: AppMotion.medium,
            curve: AppMotion.curve,
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: selected ? primary : Colors.transparent,
              borderRadius: AppRadius.large,
            ),
            child: selected
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(item.selectedIcon,
                          color: Colors.white, size: 22),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.fade,
                          softWrap: false,
                          style: context.text.labelLarge
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                    ],
                  )
                : compact
                    ? Tooltip(
                        message: item.label,
                        child: Icon(item.icon,
                            color: palette.textSecondary, size: 22),
                      )
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(item.icon,
                              color: palette.textSecondary, size: 22),
                          const SizedBox(height: 2),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                            style: context.text.labelSmall?.copyWith(
                              fontSize: 10.5,
                              letterSpacing: 0,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
          ),
        ),
      ),
    );
  }
}

/// IndexedStack that fades the newly selected child in, keeping every child
/// alive so lists keep their scroll position.
class FadeIndexedStack extends StatefulWidget {
  const FadeIndexedStack(
      {required this.index, required this.children, super.key});

  final int index;
  final List<Widget> children;

  @override
  State<FadeIndexedStack> createState() => _FadeIndexedStackState();
}

class _FadeIndexedStackState extends State<FadeIndexedStack>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: AppMotion.fast,
    value: 1,
  );

  @override
  void didUpdateWidget(FadeIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: CurvedAnimation(parent: _controller, curve: Curves.easeOut),
      child: IndexedStack(
        index: widget.index,
        children: [
          for (var i = 0; i < widget.children.length; i++)
            // Off-screen children don't animate or take focus.
            TickerMode(
              enabled: i == widget.index,
              child: ExcludeFocus(
                excluding: i != widget.index,
                child: widget.children[i],
              ),
            ),
        ],
      ),
    );
  }
}
