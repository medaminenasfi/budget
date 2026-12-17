import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;

import '../../core/theme/app_theme.dart';

export '../../core/theme/app_theme.dart';

/// Surface card used across the app: one radius, one border, one padding.
class AppCard extends StatelessWidget {
  const AppCard({
    required this.child,
    this.padding = const EdgeInsets.all(AppSpacing.md),
    this.onTap,
    this.onLongPress,
    this.color,
    this.borderColor,
    this.margin,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final Color? color;
  final Color? borderColor;
  final EdgeInsetsGeometry? margin;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final brightness = Theme.of(context).brightness;
    // Light mode: borderless with a soft shadow. Dark mode: hairline border.
    final side = borderColor != null
        ? BorderSide(color: borderColor!)
        : brightness == Brightness.dark
            ? BorderSide(color: palette.border)
            : BorderSide.none;
    return Padding(
      padding: margin ?? EdgeInsets.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: AppRadius.large,
          boxShadow: color == null ? AppShadows.card(brightness) : null,
        ),
        child: Material(
          color: color ?? palette.surface,
          shape: RoundedRectangleBorder(
            borderRadius: AppRadius.large,
            side: side,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Section title with an optional trailing action ("See all").
class SectionHeader extends StatelessWidget {
  const SectionHeader(
    this.title, {
    this.actionLabel,
    this.onAction,
    this.trailing,
    this.padding =
        const EdgeInsets.only(top: AppSpacing.xl, bottom: AppSpacing.sm),
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Row(
        children: [
          Expanded(
            child: Text(title, style: context.text.titleMedium),
          ),
          if (trailing != null) trailing!,
          if (actionLabel != null)
            TextButton(
              onPressed: onAction,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

/// Tinted rounded-square icon container.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon({
    required this.icon,
    required this.color,
    this.size = 44,
    super.key,
  });

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withAlpha(dark ? 45 : 28),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      child: Icon(icon, color: color, size: size * 0.5),
    );
  }
}

/// Progress bar that animates to its value.
class AnimatedProgressBar extends StatelessWidget {
  const AnimatedProgressBar({
    required this.value,
    this.color,
    this.backgroundColor,
    this.height = 8,
    super.key,
  });

  final double value;
  final Color? color;
  final Color? backgroundColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final target = value.isNaN ? 0.0 : value.clamp(0.0, 1.0);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: target),
      duration: AppMotion.slow,
      curve: AppMotion.curve,
      builder: (context, animated, _) => ClipRRect(
        borderRadius: BorderRadius.circular(height),
        child: LinearProgressIndicator(
          value: animated,
          minHeight: height,
          color: color ?? context.colors.primary,
          backgroundColor: backgroundColor ?? context.palette.surfaceAlt,
        ),
      ),
    );
  }
}

/// Small label + value pair used in summary cards.
class MetricColumn extends StatelessWidget {
  const MetricColumn({
    required this.label,
    required this.value,
    this.valueColor,
    this.labelColor,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    super.key,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final Color? labelColor;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: crossAxisAlignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label,
            style: context.text.labelMedium?.copyWith(color: labelColor),
            maxLines: 1,
            overflow: TextOverflow.ellipsis),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Text(
            value,
            style: context.text.titleMedium?.copyWith(
              color: valueColor,
              fontFeatures: AppTypography.tabular,
            ),
          ),
        ),
      ],
    );
  }
}

/// Small rounded status label.
class StatusPill extends StatelessWidget {
  const StatusPill(
      {required this.label, required this.color, this.icon, super.key});

  final String label;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(label,
              style: context.text.labelSmall
                  ?.copyWith(color: color, letterSpacing: 0)),
        ],
      ),
    );
  }
}

/// Friendly empty state with an icon, a message and an optional action.
class EmptyState extends StatelessWidget {
  const EmptyState({
    required this.message,
    this.icon = Icons.inbox_outlined,
    this.title,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String message;
  final IconData icon;
  final String? title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(
          vertical: AppSpacing.xxl, horizontal: AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 32, color: context.colors.primary),
          ),
          const SizedBox(height: AppSpacing.md),
          if (title != null) ...[
            Text(title!,
                style: context.text.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 6),
          ],
          Text(
            message,
            textAlign: TextAlign.center,
            style:
                context.text.bodyMedium?.copyWith(color: palette.textSecondary),
          ),
          if (actionLabel != null && onAction != null) ...[
            const SizedBox(height: AppSpacing.md),
            FilledButton.tonalIcon(
              onPressed: onAction,
              icon: const Icon(Icons.add, size: 18),
              label: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

/// Search input with the app's look.
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    required this.hint,
    required this.onChanged,
    this.initialValue = '',
    this.trailing,
    super.key,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final String initialValue;
  final Widget? trailing;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final _controller = TextEditingController(text: widget.initialValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: _controller,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: widget.hint,
              prefixIcon: const Icon(Icons.search_rounded),
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: _controller,
                builder: (context, value, _) => value.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: MaterialLocalizations.of(context)
                            .deleteButtonTooltip,
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: () {
                          _controller.clear();
                          widget.onChanged('');
                        },
                      ),
              ),
            ),
            onChanged: widget.onChanged,
          ),
        ),
        if (widget.trailing != null) ...[
          const SizedBox(width: AppSpacing.xs),
          widget.trailing!,
        ],
      ],
    );
  }
}

/// Square icon button matching input height, used next to search fields.
class SquareIconButton extends StatelessWidget {
  const SquareIconButton({
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.active = false,
    this.badge = false,
    super.key,
  });

  final IconData icon;
  final VoidCallback onPressed;
  final String? tooltip;
  final bool active;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final primary = context.colors.primary;
    return Tooltip(
      message: tooltip ?? '',
      child: Material(
        color: active ? primary : palette.surfaceAlt,
        borderRadius: AppRadius.medium,
        child: InkWell(
          borderRadius: AppRadius.medium,
          onTap: onPressed,
          child: SizedBox(
            width: 52,
            height: 52,
            child: Badge(
              isLabelVisible: badge,
              smallSize: 8,
              alignment: const AlignmentDirectional(0.5, -0.5),
              child: Center(
                child: Icon(icon,
                    color: active
                        ? context.colors.onPrimary
                        : palette.textPrimary),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon for an expense subcategory (replaces the old emojis).
IconData subcategoryIcon(String? subcategory) {
  switch (subcategory) {
    case 'Food & Dining':
    case 'Food':
      return Icons.restaurant_rounded;
    case 'Groceries':
      return Icons.shopping_cart_outlined;
    case 'Transport':
      return Icons.directions_car_outlined;
    case 'Shopping':
      return Icons.shopping_bag_outlined;
    case 'Bills & Utilities':
      return Icons.receipt_outlined;
    case 'Rent / Housing':
      return Icons.home_outlined;
    case 'Health':
      return Icons.favorite_outline_rounded;
    case 'Entertainment':
      return Icons.movie_outlined;
    case 'Education':
      return Icons.school_outlined;
    case 'Travel':
      return Icons.flight_takeoff_rounded;
    case 'Subscriptions':
      return Icons.subscriptions_outlined;
    case 'Personal Care':
      return Icons.spa_outlined;
    case 'Family':
      return Icons.family_restroom_rounded;
    case 'Hotel':
      return Icons.hotel_outlined;
    case 'Tickets':
      return Icons.confirmation_number_outlined;
    case 'Activities':
      return Icons.hiking_rounded;
    default:
      return Icons.payments_outlined;
  }
}

/// Stable accent color for a subcategory name.
Color subcategoryColor(String? subcategory) {
  const map = {
    'Food & Dining': Color(0xFFF97316),
    'Food': Color(0xFFF97316),
    'Groceries': Color(0xFF10B981),
    'Transport': Color(0xFF0EA5E9),
    'Shopping': Color(0xFFEC4899),
    'Bills & Utilities': Color(0xFFF59E0B),
    'Rent / Housing': Color(0xFF4F46E5),
    'Health': Color(0xFFEF4444),
    'Entertainment': Color(0xFF8B5CF6),
    'Education': Color(0xFF3B82F6),
    'Travel': Color(0xFF0EA5E9),
    'Subscriptions': Color(0xFF06B6D4),
    'Personal Care': Color(0xFFD946EF),
    'Family': Color(0xFF14B8A6),
    'Hotel': Color(0xFF8B5CF6),
    'Tickets': Color(0xFF0EA5E9),
    'Activities': Color(0xFF10B981),
  };
  return map[subcategory] ?? AppColors.primary;
}

/// Icon for a top-level category type.
IconData categoryTypeIcon(String type) {
  switch (type) {
    case 'special':
      return Icons.shopping_bag_outlined;
    case 'travel':
      return Icons.flight_takeoff_rounded;
    case 'savings':
      return Icons.savings_outlined;
    default:
      return Icons.receipt_long_outlined;
  }
}

/// Wrap a Scaffold in this so its [AutoHideFab] slides away while the user
/// scrolls down (to read what is under it) and returns on scroll up.
class FabScrollScope extends StatefulWidget {
  const FabScrollScope({required this.child, super.key});

  final Widget child;

  @override
  State<FabScrollScope> createState() => _FabScrollScopeState();
}

class _FabScrollScopeState extends State<FabScrollScope> {
  final _visible = ValueNotifier<bool>(true);

  @override
  void dispose() {
    _visible.dispose();
    super.dispose();
  }

  bool _onScroll(UserScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    switch (notification.direction) {
      case ScrollDirection.reverse:
        // Content moves up: the user reads further down.
        if (notification.metrics.extentAfter > 0) _visible.value = false;
      case ScrollDirection.forward:
        _visible.value = true;
      case ScrollDirection.idle:
        // Back at the top, or nothing left to scroll: always show it.
        if (notification.metrics.extentBefore == 0) _visible.value = true;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<UserScrollNotification>(
      onNotification: _onScroll,
      child: _FabVisibility(notifier: _visible, child: widget.child),
    );
  }
}

class _FabVisibility extends InheritedWidget {
  const _FabVisibility({required this.notifier, required super.child});

  final ValueNotifier<bool> notifier;

  @override
  bool updateShouldNotify(_FabVisibility oldWidget) =>
      notifier != oldWidget.notifier;
}

/// A floating action button that hides while its [FabScrollScope] scrolls
/// down. Outside a scope it is always shown.
class AutoHideFab extends StatelessWidget {
  const AutoHideFab({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final notifier =
        context.dependOnInheritedWidgetOfExactType<_FabVisibility>()?.notifier;
    if (notifier == null) return child;
    return ValueListenableBuilder<bool>(
      valueListenable: notifier,
      builder: (context, visible, child) => IgnorePointer(
        ignoring: !visible,
        child: AnimatedSlide(
          offset: visible ? Offset.zero : const Offset(0, 2),
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: AnimatedOpacity(
            opacity: visible ? 1 : 0,
            duration: const Duration(milliseconds: 180),
            child: child,
          ),
        ),
      ),
      child: child,
    );
  }
}

/// Keeps the phone-first layout readable on tablets and desktop windows:
/// from [breakpoint] up, the whole app (pages, dialogs, sheets) is laid out
/// in a centered column [maxWidth] wide, with the background filling the
/// sides.
class ResponsiveFrame extends StatelessWidget {
  const ResponsiveFrame({required this.child, super.key});

  static const breakpoint = 700.0;
  static const maxWidth = 600.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width < breakpoint) return child;
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Center(
        child: SizedBox(
          width: maxWidth,
          child: MediaQuery(
            data: media.copyWith(
              size: Size(maxWidth, media.size.height),
              padding: media.padding.copyWith(left: 0, right: 0),
              viewPadding: media.viewPadding.copyWith(left: 0, right: 0),
            ),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}
