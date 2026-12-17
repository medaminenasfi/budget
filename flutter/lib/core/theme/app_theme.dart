import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Smart Budget design system: one source for color, type, spacing, radius
/// and elevation. Screens read semantic colors through [AppPalette]
/// (`context.palette`) so light and dark mode stay in step.

// ---------------------------------------------------------------------------
// Color
// ---------------------------------------------------------------------------

abstract final class AppColors {
  // Brand — indigo with a violet accent.
  static const primary = Color(0xFF4F46E5);
  static const primaryDark = Color(0xFF3730A3);
  static const primaryLight = Color(0xFFEEF0FF);
  static const accent = Color(0xFF7C3AED);

  /// Hero cards (Home overview, Settings profile).
  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF4F46E5), Color(0xFF7C3AED)],
  );
  static const heroGradientDark = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF3B34B8), Color(0xFF5B2BB5)],
  );

  // Light surfaces.
  static const background = Color(0xFFF4F5FA);
  static const surface = Color(0xFFFFFFFF);
  static const surfaceAlt = Color(0xFFEFF1F7);
  static const border = Color(0xFFE7E9F2);

  // Light text.
  static const textPrimary = Color(0xFF151A30);
  static const textSecondary = Color(0xFF6B7290);
  static const textMuted = Color(0xFFA3A9C2);

  // Dark surfaces & text.
  static const darkBackground = Color(0xFF0B0E1A);
  static const darkSurface = Color(0xFF151A2C);
  static const darkSurfaceAlt = Color(0xFF1E2439);
  static const darkBorder = Color(0xFF272E47);
  static const darkPrimary = Color(0xFF8B93FF);
  static const darkTextPrimary = Color(0xFFEDEFF7);
  static const darkTextSecondary = Color(0xFF9CA3C0);
  static const darkTextMuted = Color(0xFF666E8C);

  // Semantic.
  static const success = Color(0xFF16A36A);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);
  static const info = Color(0xFF3B82F6);

  /// Category accents — clear and distinct, used for icons and bars.
  static const monthly = Color(0xFF4F46E5);
  static const special = Color(0xFFEC4899);
  static const travel = Color(0xFF0EA5E9);
  static const savings = Color(0xFFF59E0B);

  /// Chart series, in order.
  static const chart = [
    Color(0xFF4F46E5),
    Color(0xFF0EA5E9),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF10B981),
    Color(0xFF8B5CF6),
    Color(0xFFF97316),
    Color(0xFF14B8A6),
  ];

  static Color forCategory(String type) {
    switch (type) {
      case 'special':
        return special;
      case 'travel':
        return travel;
      case 'savings':
        return savings;
      default:
        return monthly;
    }
  }
}

// ---------------------------------------------------------------------------
// Spacing, radius, elevation, motion
// ---------------------------------------------------------------------------

abstract final class AppSpacing {
  static const xxs = 4.0;
  static const xs = 8.0;
  static const sm = 12.0;
  static const md = 16.0;
  static const lg = 20.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Horizontal page margin used by every screen.
  static const page = 20.0;

  /// Bottom padding for scrolling lists so a FAB never covers the last item.
  static const fabClearance = 96.0;

  static const pagePadding = EdgeInsets.fromLTRB(page, xs, page, fabClearance);
}

abstract final class AppRadius {
  static const sm = 10.0;
  static const md = 14.0;
  static const lg = 20.0;
  static const xl = 28.0;

  static final small = BorderRadius.circular(sm);
  static final medium = BorderRadius.circular(md);
  static final large = BorderRadius.circular(lg);
  static final extraLarge = BorderRadius.circular(xl);
}

abstract final class AppShadows {
  static List<BoxShadow> card(Brightness brightness) =>
      brightness == Brightness.dark
          ? const []
          : [
              BoxShadow(
                color: const Color(0xFF1E2350).withAlpha(9),
                blurRadius: 14,
                offset: const Offset(0, 2),
              ),
            ];

  static List<BoxShadow> raised(Brightness brightness) => [
        BoxShadow(
          color: const Color(0xFF3B2FC9)
              .withAlpha(brightness == Brightness.dark ? 40 : 38),
          blurRadius: 24,
          offset: const Offset(0, 12),
          spreadRadius: -10,
        ),
      ];
}

abstract final class AppMotion {
  static const fast = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 280);
  static const slow = Duration(milliseconds: 600);
  static const curve = Curves.easeOutCubic;
}

// ---------------------------------------------------------------------------
// Semantic palette (theme extension)
// ---------------------------------------------------------------------------

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.textPrimary,
    required this.textSecondary,
    required this.textMuted,
    required this.surface,
    required this.surfaceAlt,
    required this.border,
    required this.primarySoft,
    required this.success,
    required this.warning,
    required this.error,
    required this.info,
  });

  final Color textPrimary;
  final Color textSecondary;
  final Color textMuted;
  final Color surface;
  final Color surfaceAlt;
  final Color border;
  final Color primarySoft;
  final Color success;
  final Color warning;
  final Color error;
  final Color info;

  static const light = AppPalette(
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textMuted: AppColors.textMuted,
    surface: AppColors.surface,
    surfaceAlt: AppColors.surfaceAlt,
    border: AppColors.border,
    primarySoft: AppColors.primaryLight,
    success: AppColors.success,
    warning: AppColors.warning,
    error: AppColors.error,
    info: AppColors.info,
  );

  static const dark = AppPalette(
    textPrimary: AppColors.darkTextPrimary,
    textSecondary: AppColors.darkTextSecondary,
    textMuted: AppColors.darkTextMuted,
    surface: AppColors.darkSurface,
    surfaceAlt: AppColors.darkSurfaceAlt,
    border: AppColors.darkBorder,
    primarySoft: Color(0xFF242A55),
    success: Color(0xFF34D399),
    warning: Color(0xFFFBBF24),
    error: Color(0xFFF87171),
    info: Color(0xFF60A5FA),
  );

  @override
  AppPalette copyWith() => this;

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppPalette(
      textPrimary: l(textPrimary, other.textPrimary),
      textSecondary: l(textSecondary, other.textSecondary),
      textMuted: l(textMuted, other.textMuted),
      surface: l(surface, other.surface),
      surfaceAlt: l(surfaceAlt, other.surfaceAlt),
      border: l(border, other.border),
      primarySoft: l(primarySoft, other.primarySoft),
      success: l(success, other.success),
      warning: l(warning, other.warning),
      error: l(error, other.error),
      info: l(info, other.info),
    );
  }
}

extension AppThemeContext on BuildContext {
  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
  TextTheme get text => Theme.of(this).textTheme;
  ColorScheme get colors => Theme.of(this).colorScheme;
}

// ---------------------------------------------------------------------------
// Typography
// ---------------------------------------------------------------------------

abstract final class AppTypography {
  static const fontFamily = 'Manrope';

  /// Tabular figures keep amounts aligned in lists and totals.
  static const tabular = [FontFeature.tabularFigures()];

  static TextTheme textTheme(Color primary, Color secondary) {
    TextStyle s(double size, FontWeight weight, double height,
            {Color? color, double spacing = 0}) =>
        TextStyle(
          fontFamily: fontFamily,
          fontSize: size,
          fontWeight: weight,
          height: height,
          letterSpacing: spacing,
          color: color ?? primary,
        );
    return TextTheme(
      // Hero amounts.
      displayLarge: s(40, FontWeight.w800, 1.1, spacing: -1),
      displayMedium: s(34, FontWeight.w800, 1.1, spacing: -0.8),
      displaySmall: s(28, FontWeight.w800, 1.15, spacing: -0.5),
      // Screen titles.
      headlineLarge: s(28, FontWeight.w800, 1.2, spacing: -0.5),
      headlineMedium: s(24, FontWeight.w800, 1.2, spacing: -0.4),
      headlineSmall: s(20, FontWeight.w700, 1.25, spacing: -0.2),
      // Section and card titles.
      titleLarge: s(18, FontWeight.w700, 1.3, spacing: -0.2),
      titleMedium: s(16, FontWeight.w700, 1.35),
      titleSmall: s(14, FontWeight.w700, 1.35),
      // Body.
      bodyLarge: s(16, FontWeight.w500, 1.45),
      bodyMedium: s(14, FontWeight.w500, 1.45),
      bodySmall: s(12.5, FontWeight.w500, 1.4, color: secondary),
      // Labels, buttons, navigation.
      labelLarge: s(14, FontWeight.w700, 1.2),
      labelMedium: s(12.5, FontWeight.w600, 1.2, color: secondary),
      labelSmall: s(11, FontWeight.w700, 1.2, color: secondary, spacing: 0.3),
    );
  }
}

// ---------------------------------------------------------------------------
// Theme
// ---------------------------------------------------------------------------

ThemeData buildAppTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final palette = dark ? AppPalette.dark : AppPalette.light;
  final primary = dark ? AppColors.darkPrimary : AppColors.primary;
  final background = dark ? AppColors.darkBackground : AppColors.background;

  final scheme = ColorScheme(
    brightness: brightness,
    primary: primary,
    onPrimary: dark ? const Color(0xFF0B0E1A) : Colors.white,
    primaryContainer: palette.primarySoft,
    onPrimaryContainer: dark ? AppColors.darkPrimary : AppColors.primaryDark,
    secondary: AppColors.accent,
    onSecondary: Colors.white,
    secondaryContainer: palette.surfaceAlt,
    onSecondaryContainer: palette.textPrimary,
    tertiary: AppColors.special,
    onTertiary: Colors.white,
    error: palette.error,
    onError: Colors.white,
    errorContainer: palette.error.withAlpha(dark ? 50 : 30),
    onErrorContainer: dark ? const Color(0xFFF3B6B6) : const Color(0xFF8E2F2F),
    surface: palette.surface,
    onSurface: palette.textPrimary,
    onSurfaceVariant: palette.textSecondary,
    surfaceContainerLowest: palette.surface,
    surfaceContainerLow: palette.surface,
    surfaceContainer: palette.surface,
    surfaceContainerHigh: palette.surface,
    surfaceContainerHighest: palette.surfaceAlt,
    outline: palette.border,
    outlineVariant: palette.border,
    shadow: Colors.black,
    inverseSurface: dark ? AppColors.darkTextPrimary : AppColors.textPrimary,
    onInverseSurface: dark ? AppColors.darkBackground : Colors.white,
  );

  final text =
      AppTypography.textTheme(palette.textPrimary, palette.textSecondary);
  final buttonShape = RoundedRectangleBorder(borderRadius: AppRadius.medium);
  const buttonPadding = EdgeInsets.symmetric(horizontal: 20, vertical: 14);

  OutlineInputBorder inputBorder(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: AppRadius.medium,
        borderSide: BorderSide(color: color, width: width),
      );

  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    fontFamily: AppTypography.fontFamily,
    textTheme: text,
    scaffoldBackgroundColor: background,
    canvasColor: background,
    dividerColor: palette.border,
    splashFactory: InkSparkle.splashFactory,
    visualDensity: VisualDensity.standard,
    extensions: [palette],
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      foregroundColor: palette.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: AppSpacing.page,
      toolbarHeight: 64,
      titleTextStyle: text.headlineSmall,
      iconTheme: IconThemeData(color: palette.textPrimary, size: 22),
      systemOverlayStyle:
          dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
    ),
    cardTheme: CardThemeData(
      color: palette.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.large,
        side: BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
    ),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      iconColor: palette.textSecondary,
      titleTextStyle: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600),
      subtitleTextStyle: text.bodySmall,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.medium),
    ),
    dividerTheme: DividerThemeData(
      color: palette.border,
      thickness: 1,
      space: 1,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.surfaceAlt,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: inputBorder(Colors.transparent),
      enabledBorder: inputBorder(Colors.transparent),
      focusedBorder: inputBorder(primary, 1.5),
      errorBorder: inputBorder(palette.error),
      focusedErrorBorder: inputBorder(palette.error, 1.5),
      labelStyle: text.bodyMedium?.copyWith(color: palette.textSecondary),
      floatingLabelStyle: text.bodyMedium
          ?.copyWith(color: primary, fontWeight: FontWeight.w700),
      hintStyle: text.bodyMedium?.copyWith(color: palette.textMuted),
      prefixIconColor: palette.textSecondary,
      suffixIconColor: palette.textSecondary,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: scheme.onPrimary,
        disabledBackgroundColor: palette.surfaceAlt,
        padding: buttonPadding,
        minimumSize: const Size(64, 48),
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: scheme.onPrimary,
        elevation: 0,
        padding: buttonPadding,
        minimumSize: const Size(64, 48),
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: palette.textPrimary,
        side: BorderSide(color: palette.border),
        padding: buttonPadding,
        minimumSize: const Size(64, 48),
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: primary,
        shape: buttonShape,
        textStyle: text.labelLarge,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: palette.textPrimary,
        shape: buttonShape,
      ),
    ),
    // Solid brand indigo in both themes: the pale dark-mode primary looks
    // washed out on large filled shapes.
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      elevation: 2,
      focusElevation: 2,
      hoverElevation: 3,
      highlightElevation: 3,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.large),
      extendedTextStyle: text.labelLarge,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      elevation: 0,
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: palette.primarySoft,
      indicatorShape: RoundedRectangleBorder(borderRadius: AppRadius.medium),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? primary
                : palette.textSecondary,
          )),
      labelTextStyle:
          WidgetStateProperty.resolveWith((states) => text.labelSmall?.copyWith(
                fontSize: 11.5,
                letterSpacing: 0,
                fontWeight: states.contains(WidgetState.selected)
                    ? FontWeight.w800
                    : FontWeight.w600,
                color: states.contains(WidgetState.selected)
                    ? primary
                    : palette.textSecondary,
              )),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.extraLarge),
      titleTextStyle: text.titleLarge,
      contentTextStyle: text.bodyMedium?.copyWith(color: palette.textSecondary),
      insetPadding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: 24),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: palette.surface,
      elevation: 0,
      modalElevation: 0,
      showDragHandle: true,
      dragHandleColor: palette.border,
      dragHandleSize: const Size(40, 4),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: scheme.inverseSurface,
      contentTextStyle:
          text.bodyMedium?.copyWith(color: scheme.onInverseSurface),
      shape: RoundedRectangleBorder(borderRadius: AppRadius.medium),
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: palette.surfaceAlt,
      selectedColor: palette.primarySoft,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.small),
      labelStyle: text.labelMedium?.copyWith(color: palette.textPrimary),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        backgroundColor: palette.surfaceAlt,
        selectedBackgroundColor: primary,
        selectedForegroundColor: scheme.onPrimary,
        foregroundColor: palette.textSecondary,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.medium),
        textStyle: text.labelLarge,
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: primary,
      linearTrackColor: palette.surfaceAlt,
      linearMinHeight: 8,
      borderRadius: BorderRadius.circular(8),
      circularTrackColor: palette.surfaceAlt,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? Colors.white
              : palette.textMuted),
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? primary : palette.surfaceAlt),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected)
              ? Colors.transparent
              : palette.border),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      side: BorderSide(color: palette.textMuted, width: 1.5),
      fillColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? primary : Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: primary,
      inactiveTrackColor: palette.surfaceAlt,
      thumbColor: primary,
      overlayColor: primary.withAlpha(30),
      trackHeight: 4,
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(
        color: scheme.inverseSurface,
        borderRadius: AppRadius.small,
      ),
      textStyle: text.labelMedium?.copyWith(color: scheme.onInverseSurface),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.medium),
      textStyle: text.bodyMedium,
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: palette.surface,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: AppRadius.extraLarge),
      headerBackgroundColor: primary,
      headerForegroundColor: scheme.onPrimary,
    ),
    dropdownMenuTheme: DropdownMenuThemeData(
      menuStyle: MenuStyle(
        backgroundColor: WidgetStatePropertyAll(palette.surface),
        surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: AppRadius.medium)),
      ),
    ),
    badgeTheme: const BadgeThemeData(backgroundColor: AppColors.warning),
  );
}
