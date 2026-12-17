import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/l10n.dart';
import 'logic/budget_providers.dart';
import 'presentation/screens/auth/auth_screens.dart';
import 'presentation/screens/auth/lock_screen.dart';
import 'presentation/shell/main_shell.dart';
import 'presentation/widgets/ui_kit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final demoMode = prefs.getBool(kDemoModeKey) ?? false;
  runApp(ProviderScope(
    overrides: [demoModeProvider.overrideWith((ref) => demoMode)],
    child: const SmartBudgetApp(),
  ));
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
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      builder: (context, child) => ResponsiveFrame(
        child: AppLockGate(navigatorKey: _navigatorKey, child: child!),
      ),
      initialRoute: '/',
      routes: {
        '/': (context) => const _AppStartup(),
        '/home': (context) => const _AuthGuard(child: MainShell()),
      },
    );
  }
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
    try {
      return await _restoreSession();
    } catch (error, stack) {
      // Never leave the user on an endless spinner: fall back to sign-in.
      FlutterError.reportError(FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'app startup',
      ));
      return const LoginScreen();
    }
  }

  Future<Widget> _restoreSession() async {
    final settingsRepo = ref.read(settingsRepositoryProvider);
    if (ref.read(demoModeProvider)) {
      await ref
          .read(demoDataServiceProvider)
          .ensureSeeded(profileId: await settingsRepo.getSessionUserId());
    }

    final profile = await settingsRepo.getProfile();
    if (profile != null) {
      final currency = await settingsRepo.getCurrency();
      await ref.read(appCurrencyProvider.notifier).setCurrency(currency);
      if (await isAppLockConfigured(settingsRepo)) {
        ref.read(appLockedProvider.notifier).state = true;
      }
      ref.read(currentUserProvider.notifier).state = profile;
      return const MainShell();
    }

    // A session whose profile no longer exists is stale.
    if (await settingsRepo.getSessionUserId() != null) {
      await settingsRepo.clearSession();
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
