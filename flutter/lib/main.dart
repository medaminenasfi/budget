import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n.dart';
import 'logic/budget_providers.dart';
import 'presentation/screens/auth/auth_screens.dart';
import 'presentation/screens/auth/lock_screen.dart';
import 'presentation/screens/home/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SmartBudgetApp()));
}

final _navigatorKey = GlobalKey<NavigatorState>();

class SmartBudgetApp extends ConsumerStatefulWidget {
  const SmartBudgetApp({super.key});

  @override
  ConsumerState<SmartBudgetApp> createState() => _SmartBudgetAppState();
}

class _SmartBudgetAppState extends ConsumerState<SmartBudgetApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(notificationServiceProvider).initialize();
    });
  }

  @override
  Widget build(BuildContext context) {
    final localeCode = ref.watch(appLocaleProvider);
    final themeMode = ref.watch(appThemeModeProvider);
    return MaterialApp(
      navigatorKey: _navigatorKey,
      onGenerateTitle: (context) => context.l10n.appTitle,
      debugShowCheckedModeBanner: false,
      // Arabic switches the whole app to right-to-left automatically.
      locale: Locale(localeCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      themeMode: themeMode,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      builder: (context, child) =>
          AppLockGate(navigatorKey: _navigatorKey, child: child!),
      initialRoute: '/',
      routes: {
        '/': (context) => const _AppStartup(),
        '/home': (context) => const _AuthGuard(child: HomeScreen()),
      },
    );
  }
}

/// Light and dark themes from the same seed (Phase 6 — dark mode).
ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF2F6690),
    brightness: brightness,
  );
  final accent = dark ? const Color(0xFF7FB2DC) : const Color(0xFF2F6690);
  return ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    scaffoldBackgroundColor:
        dark ? const Color(0xFF171B22) : const Color(0xFFF7F5F0),
    cardTheme: CardThemeData(
      color: dark ? const Color(0xFF232935) : Colors.white,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return accent;
        return dark ? Colors.grey.shade600 : Colors.white;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return accent.withAlpha(115);
        }
        return dark ? Colors.white24 : Colors.black26;
      }),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      filled: true,
      fillColor: dark ? const Color(0xFF232935) : Colors.white,
    ),
  );
}

/// First-launch routing: restores the session, locks the app when a PIN or
/// biometric lock is set, or shows onboarding / login.
class _AppStartup extends ConsumerStatefulWidget {
  const _AppStartup();

  @override
  ConsumerState<_AppStartup> createState() => _AppStartupState();
}

class _AppStartupState extends ConsumerState<_AppStartup> {
  late final Future<Widget> _start = _resolveStartScreen();

  Future<Widget> _resolveStartScreen() async {
    final settingsRepo = ref.read(settingsRepositoryProvider);

    final profile = await settingsRepo.getProfile();
    if (profile != null) {
      final currency = await settingsRepo.getCurrency();
      await ref.read(appCurrencyProvider.notifier).setCurrency(currency);
      if (await isAppLockConfigured(settingsRepo)) {
        ref.read(appLockedProvider.notifier).state = true;
      }
      ref.read(currentUserProvider.notifier).state = profile;
      return const HomeScreen();
    }

    if (await settingsRepo.isOnboardingDone()) return const LoginScreen();
    return const OnboardingScreen();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: _start,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snapshot.data!;
      },
    );
  }
}

/// Wraps any screen that requires authentication.
class _AuthGuard extends ConsumerWidget {
  const _AuthGuard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isAuthenticatedProvider)) return const LoginScreen();
    return child;
  }
}
