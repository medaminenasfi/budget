import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n.dart';
import '../../../data/models/default_categories.dart';
import '../../../data/repositories/auth_repository.dart';
import '../../../logic/budget_providers.dart';
import '../../widgets/ui_kit.dart';

// ---------------------------------------------------------------------------
// Onboarding — multi-step first-launch flow
// ---------------------------------------------------------------------------

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageController = PageController();
  int _page = 0;

  // Step 1 — account
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscurePassword = true;

  // Step 2 — region & currency
  String _region = kRegions.first;
  String _currency = 'TND';

  String? _error;
  bool _loading = false;

  @override
  void dispose() {
    _pageController.dispose();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  String _signUpMessage(SignUpError error) {
    final l10n = context.l10n;
    switch (error) {
      case SignUpError.invalidName:
        return l10n.enterName;
      case SignUpError.invalidEmail:
        return l10n.enterValidEmail;
      case SignUpError.passwordTooShort:
        return l10n.passwordTooShort;
      case SignUpError.emailTaken:
        return l10n.emailRegistered;
    }
  }

  Future<void> _nextPage() async {
    if (_page == 0) {
      final l10n = context.l10n;
      String? problem;
      if (_nameCtrl.text.trim().isEmpty) {
        problem = l10n.enterName;
      } else if (!isValidEmail(_emailCtrl.text)) {
        problem = l10n.enterValidEmail;
      } else if (_passwordCtrl.text.length < kMinPasswordLength) {
        problem = l10n.passwordTooShort;
      } else if (_passwordCtrl.text != _confirmCtrl.text) {
        problem = l10n.passwordsDontMatch;
      } else {
        try {
          if (await ref
              .read(localAuthRepositoryProvider)
              .emailExists(_emailCtrl.text)) {
            problem = l10n.emailRegistered;
          }
        } catch (_) {
          problem = l10n.authUnexpectedError;
        }
      }
      if (!mounted) return;
      if (problem != null) {
        setState(() => _error = problem);
        return;
      }
      FocusScope.of(context).unfocus();
    }
    setState(() => _error = null);
    _pageController.nextPage(
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeInOut,
    );
    setState(() => _page++);
  }

  Future<void> _finish() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final AuthResult<SignUpError> result;
    try {
      result = await ref.read(localAuthRepositoryProvider).signUp(
            name: _nameCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
            region: _region,
            currency: _currency,
          );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.l10n.authUnexpectedError;
      });
      return;
    }
    if (!mounted) return;
    if (!result.isSuccess) {
      final error = result.error!;
      setState(() {
        _loading = false;
        _error = _signUpMessage(error);
      });
      // Account problems are fixed on the first step.
      if (_page != 0) _goToFirstStep();
      return;
    }
    await completeSignIn(ref, result.profile!);

    // Offer biometric setup
    final biometricAvailable =
        await ref.read(biometricRepositoryProvider).isAvailable();
    if (!mounted) return;
    if (biometricAvailable) {
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(
            builder: (_) => const BiometricSetupScreen(isOnboarding: true)),
      );
    } else {
      _goHome();
    }
  }

  void _goHome() => goHomeAfterSignIn(context);

  void _goToFirstStep() {
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    setState(() => _page = 0);
  }

  Future<void> _googleSignIn() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(googleAuthRepositoryProvider);
      final profile = await repo.signInWithGoogle();
      if (!mounted) return;
      setState(() => _loading = false);
      if (profile == null) {
        setState(() => _error = context.l10n.googleCancelled);
        return;
      }
      await completeSignIn(ref, profile);
      if (!mounted) return;
      _goHome();
    } on GoogleSignInFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.l10n.googleFailed('$e');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight < 80 || constraints.maxWidth < 80) {
            return const SizedBox.expand();
          }
          return SafeArea(
            child: Column(
              children: [
                // Progress indicator
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: Row(
                    children: List.generate(2, (i) {
                      return Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 3),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(2),
                            color: i <= _page
                                ? theme.colorScheme.primary
                                : context.palette.surfaceAlt,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pageController,
                    physics: const NeverScrollableScrollPhysics(),
                    children: [
                      _buildAccountStep(theme),
                      _buildPreferencesStep(theme),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAccountStep(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary,
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(Icons.savings_outlined,
                color: Colors.white, size: 36),
          ),
          const SizedBox(height: 24),
          Text(context.l10n.welcomeTo,
              style: theme.textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800, height: 1.2)),
          const SizedBox(height: 8),
          Text(context.l10n.createAccountToStart,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: subtleTextColor(context))),
          const SizedBox(height: 32),
          _field(
            key: const ValueKey('signup-name'),
            controller: _nameCtrl,
            label: context.l10n.yourName,
            icon: Icons.person_outline,
            capitalization: TextCapitalization.words,
            autofill: AutofillHints.name,
          ),
          const SizedBox(height: 16),
          _field(
            key: const ValueKey('signup-email'),
            controller: _emailCtrl,
            label: context.l10n.emailAddress,
            icon: Icons.email_outlined,
            keyboard: TextInputType.emailAddress,
            autofill: AutofillHints.email,
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('signup-password'),
            controller: _passwordCtrl,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.newPassword],
            decoration: InputDecoration(
              labelText: context.l10n.password,
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: _obscurePassword
                      ? subtleTextColor(context)
                      : theme.colorScheme.primary,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            key: const ValueKey('signup-confirm'),
            controller: _confirmCtrl,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _loading ? null : _nextPage(),
            decoration: InputDecoration(
              labelText: context.l10n.confirmPassword,
              prefixIcon: const Icon(Icons.lock_outline),
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.palette.error.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline,
                      color: context.palette.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(_error!,
                          style: TextStyle(color: context.palette.error))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              key: const ValueKey('signup-continue'),
              onPressed: _loading ? null : _nextPage,
              child: Text(context.l10n.continueLabel,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
          if (GoogleAuthRepository.isConfigured) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(child: Divider()),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(context.l10n.or,
                      style: TextStyle(color: subtleTextColor(context))),
                ),
                const Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: _loading ? null : _googleSignIn,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: context.palette.border),
                  backgroundColor: surfaceCardColor(context),
                ),
                icon: const GoogleGIcon(),
                label: Text(context.l10n.continueWithGoogle,
                    style: const TextStyle(fontWeight: FontWeight.w500)),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Center(
            child: TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
              child: Text(context.l10n.haveAccountSignIn),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreferencesStep(ThemeData theme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 16),
          Text(context.l10n.almostDone,
              style: theme.textTheme.headlineMedium
                  ?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text(context.l10n.regionAndCurrencyPrompt,
              style: theme.textTheme.bodyLarge
                  ?.copyWith(color: subtleTextColor(context))),
          const SizedBox(height: 32),
          // Region
          DropdownButtonFormField<String>(
            initialValue: _region,
            decoration: InputDecoration(
              labelText: context.l10n.regionCountry,
              prefixIcon: const Icon(Icons.public_outlined),
            ),
            items: kRegions
                .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                .toList(),
            onChanged: (v) => setState(() => _region = v ?? _region),
          ),
          const SizedBox(height: 20),
          // Currency
          DropdownButtonFormField<String>(
            initialValue: _currency,
            decoration: InputDecoration(
              labelText: context.l10n.preferredCurrency,
              prefixIcon: const Icon(Icons.attach_money_outlined),
            ),
            items: kSupportedCurrencies
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _currency = v ?? _currency),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: context.palette.error.withAlpha(25),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline,
                      color: context.palette.error, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(_error!,
                          style: TextStyle(color: context.palette.error))),
                ],
              ),
            ),
          ],
          const SizedBox(height: 32),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton(
              key: const ValueKey('signup-create'),
              onPressed: _loading ? null : _finish,
              child: _loading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(context.l10n.createAccount,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
          const SizedBox(height: 16),
          Center(
            child: TextButton.icon(
              onPressed: _loading
                  ? null
                  : () => setState(() {
                        _error = null;
                        _goToFirstStep();
                      }),
              icon: const Icon(Icons.arrow_back, size: 16),
              label: Text(context.l10n.back),
            ),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    Key? key,
    TextInputType keyboard = TextInputType.text,
    TextCapitalization capitalization = TextCapitalization.none,
    String? autofill,
  }) {
    return TextField(
      key: key,
      controller: controller,
      keyboardType: keyboard,
      textCapitalization: capitalization,
      textInputAction: TextInputAction.next,
      autofillHints: autofill == null ? null : [autofill],
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Login Screen
// ---------------------------------------------------------------------------

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (_loading) return;
    final l10n = context.l10n;
    if (_emailCtrl.text.trim().isEmpty || _passwordCtrl.text.isEmpty) {
      setState(() => _error = l10n.fillAllFields);
      return;
    }
    if (!isValidEmail(_emailCtrl.text)) {
      setState(() => _error = l10n.enterValidEmail);
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    FocusScope.of(context).unfocus();
    final AuthResult<LoginError> result;
    try {
      result = await ref.read(localAuthRepositoryProvider).login(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = l10n.authUnexpectedError;
      });
      return;
    }
    if (!mounted) return;
    if (!result.isSuccess) {
      setState(() {
        _loading = false;
        _error = result.error == LoginError.googleAccount
            ? l10n.googleNoPassword
            : l10n.incorrectCredentials;
      });
      return;
    }
    await completeSignIn(ref, result.profile!);
    if (!mounted) return;
    _goHome();
  }

  Future<void> _googleLogin() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final repo = ref.read(googleAuthRepositoryProvider);
      final profile = await repo.signInWithGoogle();
      if (!mounted) return;
      setState(() => _loading = false);
      if (profile == null) {
        setState(() => _error = context.l10n.googleCancelled);
        return;
      }
      await completeSignIn(ref, profile);
      if (!mounted) return;
      _goHome();
    } on GoogleSignInFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e.message;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = context.l10n.googleFailed('$e');
      });
    }
  }

  void _goHome() => goHomeAfterSignIn(context);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxHeight < 80 || constraints.maxWidth < 80) {
            return const SizedBox.expand();
          }
          return SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primary,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: const Icon(Icons.savings_outlined,
                            color: Colors.white, size: 40),
                      ),
                    ),
                    const SizedBox(height: 28),
                    Text(context.l10n.welcomeBack,
                        style: theme.textTheme.headlineMedium
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 6),
                    Text(context.l10n.signInToYourBudget,
                        style: theme.textTheme.bodyLarge
                            ?.copyWith(color: subtleTextColor(context))),
                    const SizedBox(height: 32),
                    TextField(
                      key: const ValueKey('login-email'),
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.email],
                      decoration: InputDecoration(
                        labelText: context.l10n.email,
                        prefixIcon: const Icon(Icons.email_outlined),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      key: const ValueKey('login-password'),
                      controller: _passwordCtrl,
                      obscureText: _obscure,
                      textInputAction: TextInputAction.done,
                      autofillHints: const [AutofillHints.password],
                      decoration: InputDecoration(
                        labelText: context.l10n.password,
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscure
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: _obscure
                                ? subtleTextColor(context)
                                : theme.colorScheme.primary,
                          ),
                          onPressed: () => setState(() => _obscure = !_obscure),
                        ),
                      ),
                      onSubmitted: (_) => _login(),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: context.palette.error.withAlpha(25),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline,
                                color: context.palette.error, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(_error!,
                                    style: TextStyle(
                                        color: context.palette.error))),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        key: const ValueKey('login-submit'),
                        onPressed: _loading ? null : _login,
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2, color: Colors.white))
                            : Text(context.l10n.signIn,
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    if (GoogleAuthRepository.isConfigured) ...[
                      const SizedBox(height: 28),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(context.l10n.or,
                                style:
                                    TextStyle(color: subtleTextColor(context))),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: OutlinedButton.icon(
                          onPressed: _loading ? null : _googleLogin,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: context.palette.border),
                            backgroundColor: surfaceCardColor(context),
                          ),
                          icon: const GoogleGIcon(),
                          label: Text(context.l10n.continueWithGoogle,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w500)),
                        ),
                      ),
                    ],
                    const SizedBox(height: 24),
                    Center(
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                              builder: (_) => const OnboardingScreen()),
                        ),
                        child: Text(context.l10n.noAccountSignUp),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Biometric Setup Screen
// ---------------------------------------------------------------------------

class BiometricSetupScreen extends ConsumerWidget {
  const BiometricSetupScreen({super.key, this.isOnboarding = false});

  final bool isOnboarding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);

    Future<void> enable() async {
      final biometricRepo = ref.read(biometricRepositoryProvider);
      final result = await biometricRepo.authenticate(
          localizedReason: context.l10n.authReason);
      if (result.isAuthenticated) {
        await ref.read(biometricEnabledProvider.notifier).setEnabled(true);
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content:
                  Text(biometricFailureMessage(context.l10n, result.failure))),
        );
        return;
      }
      if (!context.mounted) return;
      goHomeAfterSignIn(context);
    }

    Future<void> skip() async => goHomeAfterSignIn(context);

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withAlpha(26),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.fingerprint,
                    size: 52, color: theme.colorScheme.primary),
              ),
              const SizedBox(height: 32),
              Text(
                context.l10n.enableBiometricLogin,
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                context.l10n.biometricSetupBody,
                style: theme.textTheme.bodyLarge
                    ?.copyWith(color: subtleTextColor(context), height: 1.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 48),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: enable,
                  icon: const Icon(Icons.fingerprint),
                  label: Text(context.l10n.enableBiometrics,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(height: 14),
              TextButton(
                onPressed: skip,
                child: Text(context.l10n.skipForNow,
                    style: TextStyle(color: subtleTextColor(context))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the signed-in app. Goes straight to the shell rather than back
/// through start-up, which would lock the app again right after sign-in.
void goHomeAfterSignIn(BuildContext context) {
  Navigator.of(context).pushNamedAndRemoveUntil('/home', (_) => false);
}

class GoogleGIcon extends StatelessWidget {
  const GoogleGIcon({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(painter: _GoogleGPainter()),
    );
  }
}

class _GoogleGPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.18
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromLTWH(
      size.width * 0.12,
      size.height * 0.12,
      size.width * 0.76,
      size.height * 0.76,
    );

    stroke.color = const Color(0xFF4285F4);
    canvas.drawArc(rect, -0.4, 1.6, false, stroke);
    stroke.color = const Color(0xFF34A853);
    canvas.drawArc(rect, 1.2, 1.3, false, stroke);
    stroke.color = const Color(0xFFFBBC05);
    canvas.drawArc(rect, 2.5, 0.9, false, stroke);
    stroke.color = const Color(0xFFEA4335);
    canvas.drawArc(rect, 3.5, 1.4, false, stroke);

    final bar = Paint()
      ..color = const Color(0xFF4285F4)
      ..strokeWidth = size.width * 0.18
      ..strokeCap = StrokeCap.butt;
    canvas.drawLine(
      Offset(size.width * 0.50, size.height * 0.50),
      Offset(size.width * 0.88, size.height * 0.50),
      bar,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
