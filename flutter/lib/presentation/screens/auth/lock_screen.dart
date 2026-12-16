import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../logic/budget_providers.dart';
import 'auth_screens.dart';

/// Covers the whole app with [LockScreen] while [appLockedProvider] is true,
/// and re-locks after the app spent [relockAfter] in the background
/// (Phase 6 — PIN / biometric lock).
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({
    required this.child,
    required this.navigatorKey,
    this.relockAfter = const Duration(seconds: 30),
    super.key,
  });

  final Widget child;
  final GlobalKey<NavigatorState> navigatorKey;
  final Duration relockAfter;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      final since = _backgroundedAt;
      _backgroundedAt = null;
      if (since != null &&
          DateTime.now().difference(since) >= widget.relockAfter) {
        _lockIfConfigured();
      }
    }
  }

  Future<void> _lockIfConfigured() async {
    if (!ref.read(isAuthenticatedProvider)) return;
    if (await isAppLockConfigured(ref.read(settingsRepositoryProvider))) {
      ref.read(appLockedProvider.notifier).state = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final locked = ref.watch(appLockedProvider);
    return Stack(
      children: [
        // Keep the app alive underneath, but hidden from screen readers.
        ExcludeSemantics(excluding: locked, child: widget.child),
        if (locked) LockScreen(navigatorKey: widget.navigatorKey),
      ],
    );
  }
}

class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({required this.navigatorKey, super.key});

  final GlobalKey<NavigatorState> navigatorKey;

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  static const _maxAttempts = 5;
  static const _cooldown = Duration(seconds: 30);

  String _pin = '';
  String? _error;
  int _failures = 0;
  DateTime? _blockedUntil;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometric());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  bool get _blocked =>
      _blockedUntil != null && DateTime.now().isBefore(_blockedUntil!);

  void _unlock() {
    ref.read(appLockedProvider.notifier).state = false;
  }

  Future<void> _tryBiometric() async {
    if (!ref.read(biometricEnabledProvider)) return;
    final repo = ref.read(biometricRepositoryProvider);
    if (!await repo.isAvailable() || !mounted) return;
    final result =
        await repo.authenticate(localizedReason: context.l10n.authReason);
    if (!mounted) return;
    if (result.isAuthenticated) {
      _unlock();
    } else {
      setState(
          () => _error = biometricFailureMessage(context.l10n, result.failure));
    }
  }

  Future<void> _onDigit(String digit) async {
    if (_blocked || _pin.length >= 6) return;
    setState(() {
      _pin += digit;
      _error = null;
    });
    if (_pin.length >= 4 &&
        await ref.read(settingsRepositoryProvider).verifyPin(_pin)) {
      _unlock();
    }
  }

  void _onBackspace() {
    if (_pin.isEmpty) return;
    setState(() => _pin = _pin.substring(0, _pin.length - 1));
  }

  Future<void> _onSubmit() async {
    if (_blocked || _pin.isEmpty) return;
    if (await ref.read(settingsRepositoryProvider).verifyPin(_pin)) {
      _unlock();
      return;
    }
    if (!mounted) return;
    final l10n = context.l10n;
    _failures++;
    setState(() {
      _pin = '';
      _error = l10n.wrongPin;
      if (_failures >= _maxAttempts) {
        _failures = 0;
        _blockedUntil = DateTime.now().add(_cooldown);
        _ticker?.cancel();
        _ticker = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted) return timer.cancel();
          if (!_blocked) timer.cancel();
          setState(() {});
        });
      }
    });
  }

  Future<void> _signOut() async {
    if (ref.read(demoModeProvider)) await setDemoMode(ref, false);
    await ref.read(googleAuthRepositoryProvider).signOut();
    await ref.read(localAuthRepositoryProvider).logout();
    ref.read(currentUserProvider.notifier).state = null;
    _unlock();
    widget.navigatorKey.currentState?.pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final pinEnabled = ref.watch(pinEnabledProvider);
    final biometricEnabled = ref.watch(biometricEnabledProvider);
    final secondsLeft =
        _blocked ? _blockedUntil!.difference(DateTime.now()).inSeconds + 1 : 0;

    return Material(
      color: theme.scaffoldBackgroundColor,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Icon(Icons.lock_outline,
                        color: theme.colorScheme.onPrimary, size: 38),
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.appLocked,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 6),
                  if (pinEnabled)
                    Text(l10n.enterPin,
                        style: TextStyle(color: subtleTextColor(context))),
                  const SizedBox(height: 20),
                  if (pinEnabled) ...[
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < 6; i++)
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 6),
                            width: 14,
                            height: 14,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: i < _pin.length
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.primary.withAlpha(50),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  SizedBox(
                    height: 20,
                    child: Text(
                      _blocked ? l10n.tryAgainIn(secondsLeft) : (_error ?? ''),
                      textAlign: TextAlign.center,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (pinEnabled)
                    _Keypad(
                      enabled: !_blocked,
                      onDigit: _onDigit,
                      onBackspace: _onBackspace,
                      onSubmit: _onSubmit,
                    ),
                  if (biometricEnabled) ...[
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _tryBiometric,
                      icon: const Icon(Icons.fingerprint),
                      label: Text(l10n.unlockWithBiometrics),
                    ),
                  ],
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: _signOut,
                    child:
                        Text(pinEnabled ? l10n.forgotPinSignOut : l10n.signOut),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({
    required this.enabled,
    required this.onDigit,
    required this.onBackspace,
    required this.onSubmit,
  });

  final bool enabled;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    Widget key(Widget child, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.all(6),
          child: SizedBox(
            width: 72,
            height: 56,
            child: FilledButton.tonal(
              onPressed: enabled ? onTap : null,
              child: child,
            ),
          ),
        );
    Widget digit(String value) => key(
        Text(value, style: const TextStyle(fontSize: 22)),
        () => onDigit(value));
    // Digits keep their usual layout in every language.
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (final row in const [
            ['1', '2', '3'],
            ['4', '5', '6'],
            ['7', '8', '9'],
          ])
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [for (final value in row) digit(value)],
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              key(const Icon(Icons.backspace_outlined), onBackspace),
              digit('0'),
              key(const Icon(Icons.check), onSubmit),
            ],
          ),
        ],
      ),
    );
  }
}
