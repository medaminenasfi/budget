// Authentication: password storage, sign-up / login rules, and the real app
// start-up → sign-in → lock flows on an isolated in-memory database.
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smart_budget_manager/data/local/database.dart';
import 'package:smart_budget_manager/data/repositories/auth_repository.dart';
import 'package:smart_budget_manager/data/repositories/settings_repository.dart';
import 'package:smart_budget_manager/logic/budget_providers.dart';
import 'package:smart_budget_manager/main.dart';
import 'package:smart_budget_manager/presentation/screens/auth/auth_screens.dart';
import 'package:smart_budget_manager/presentation/screens/auth/lock_screen.dart';
import 'package:smart_budget_manager/presentation/shell/main_shell.dart';

import 'support/test_app.dart';

const _email = 'yasmine.test@example.com';
const _password = 'secret123';

Future<int> _addPasswordUser(AppDatabase db, {String? hash}) {
  return db.into(db.userProfiles).insert(UserProfilesCompanion.insert(
        name: 'Yasmine Ben Ali',
        email: _email,
        passwordHash: Value(hash ?? PasswordHasher.hash(_password)),
        createdAt: DateTime(2026, 1, 1),
      ));
}

/// A settings repository whose profile lookup fails, to simulate a broken
/// database at start-up.
class _BrokenSettings extends SettingsRepository {
  _BrokenSettings(super.db);

  @override
  Future<UserProfile?> getProfile() async => throw StateError('disk I/O');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('password hashing', () {
    test('salted PBKDF2: verifies, rejects wrong input, salts differ', () {
      final a = PasswordHasher.hash(_password);
      final b = PasswordHasher.hash(_password);
      expect(a, startsWith('pbkdf2\$'));
      expect(a, isNot(b)); // random salt
      expect(PasswordHasher.verify(_password, a), isTrue);
      expect(PasswordHasher.verify('Secret123', a), isFalse);
      expect(PasswordHasher.verify(_password, 'pbkdf2\$x\$y'), isFalse);
    });

    test('old unsalted SHA-256 hashes still verify and need an upgrade', () {
      final legacy = PasswordHasher.legacySha256(_password);
      expect(PasswordHasher.verify(_password, legacy), isTrue);
      expect(PasswordHasher.verify('nope', legacy), isFalse);
      expect(PasswordHasher.needsUpgrade(legacy), isTrue);
      expect(PasswordHasher.needsUpgrade(PasswordHasher.hash('x')), isFalse);
    });

    test('email validation', () {
      expect(isValidEmail('a@b.tn'), isTrue);
      expect(isValidEmail('  Name.Last@Mail.COM '), isTrue);
      for (final bad in ['', 'a@', '@b.com', 'a@b', 'a b@c.com', 'abc']) {
        expect(isValidEmail(bad), isFalse, reason: bad);
      }
    });
  });

  group('local accounts', () {
    late AppDatabase db;
    late LocalAuthRepository auth;
    late Map<String, String> secure;

    setUp(() {
      secure = stubPlugins(secureStorage: {});
      db = AppDatabase(NativeDatabase.memory());
      auth = LocalAuthRepository(db, SettingsRepository(db));
    });
    tearDown(() => db.close());

    Future<AuthResult<SignUpError>> signUp(
            {String name = 'Yasmine',
            String email = _email,
            String password = _password}) =>
        auth.signUp(
            name: name,
            email: email,
            password: password,
            region: 'Tunisia',
            currency: 'TND');

    test('sign-up rejects bad input and duplicate emails', () async {
      expect((await signUp(name: '  ')).error, SignUpError.invalidName);
      expect((await signUp(email: 'yasmine@')).error, SignUpError.invalidEmail);
      expect((await signUp(password: '12345')).error,
          SignUpError.passwordTooShort);
      expect(await db.select(db.userProfiles).get(), isEmpty);

      final ok = await signUp();
      expect(ok.isSuccess, isTrue);
      expect(secure['session_user_id'], '${ok.profile!.id}');
      // Same address in another case / with spaces is still taken.
      expect((await signUp(email: '  YASMINE.test@Example.com ')).error,
          SignUpError.emailTaken);
      expect(await db.select(db.userProfiles).get(), hasLength(1));
    });

    test('login: wrong password, unknown email, then success', () async {
      await signUp();
      await auth.logout();
      expect(secure.containsKey('session_user_id'), isFalse);

      expect((await auth.login(email: _email, password: 'wrong!!')).error,
          LoginError.wrongCredentials);
      expect(
          (await auth.login(email: 'other@example.com', password: _password))
              .error,
          LoginError.wrongCredentials);
      expect(secure.containsKey('session_user_id'), isFalse);

      final ok = await auth.login(
          email: ' Yasmine.Test@example.com', password: _password);
      expect(ok.isSuccess, isTrue);
      expect(secure['session_user_id'], '${ok.profile!.id}');
    });

    test('a Google-only account gets a clear message, not "wrong password"',
        () async {
      await db.into(db.userProfiles).insert(UserProfilesCompanion.insert(
            name: 'G User',
            email: _email,
            isGoogleAccount: const Value(true),
            googleId: const Value('g-1'),
            createdAt: DateTime(2026, 1, 1),
          ));
      expect((await auth.login(email: _email, password: _password)).error,
          LoginError.googleAccount);
    });

    test('old accounts sign in and their hash is upgraded', () async {
      final id = await _addPasswordUser(db,
          hash: PasswordHasher.legacySha256(_password));
      final result = await auth.login(email: _email, password: _password);
      expect(result.isSuccess, isTrue);
      final stored = (await (db.select(db.userProfiles)
                ..where((p) => p.id.equals(id)))
              .getSingle())
          .passwordHash!;
      expect(stored, startsWith('pbkdf2\$'));
      // And the upgraded hash still works.
      await auth.logout();
      expect((await auth.login(email: _email, password: _password)).isSuccess,
          isTrue);
    });

    test('change password checks the current one', () async {
      final id = (await signUp()).profile!.id;
      expect(
          await auth.changePassword(
              userId: id, currentPassword: 'bad', newPassword: 'newpass1'),
          ChangePasswordError.wrongCurrent);
      expect(
          await auth.changePassword(
              userId: id, currentPassword: _password, newPassword: '123'),
          ChangePasswordError.tooShort);
      expect(
          await auth.changePassword(
              userId: id, currentPassword: _password, newPassword: 'newpass1'),
          isNull);
      expect((await auth.login(email: _email, password: _password)).error,
          LoginError.wrongCredentials);
      expect((await auth.login(email: _email, password: 'newpass1')).isSuccess,
          isTrue);
    });
  });

  group('app flows', () {
    late AppDatabase db;

    setUp(() => db = AppDatabase(NativeDatabase.memory()));

    Future<void> pumpApp(WidgetTester tester,
        {List<Override> overrides = const []}) async {
      setScreen(tester, const Size(390, 844));
      await tester.runAsync(loadAppFonts);
      await tester.pumpWidget(ProviderScope(
        overrides: [
          demoModeProvider.overrideWith((ref) => false),
          databaseProvider.overrideWith((ref) => db),
          ...overrides,
        ],
        child: const SmartBudgetApp(),
      ));
      await settle(tester);
    }

    Future<void> typeInto(WidgetTester tester, String key, String text) async {
      await tester.enterText(find.byKey(ValueKey(key)), text);
      await tester.pump();
    }

    Future<void> tapKey(WidgetTester tester, String key) async {
      await tester.ensureVisible(find.byKey(ValueKey(key)));
      await tester.tap(find.byKey(ValueKey(key)));
      await settle(tester);
    }

    Future<void> enterPin(WidgetTester tester, String pin) async {
      for (final digit in pin.split('')) {
        await tester.tap(find.descendant(
            of: find.byType(LockScreen), matching: find.text(digit)));
        await settle(tester);
      }
    }

    testWidgets('fresh install: sign up and land on Home, unlocked',
        (tester) async {
      final secure = stubPlugins(secureStorage: {});
      await pumpApp(tester);
      expect(find.byType(OnboardingScreen), findsOneWidget);

      await typeInto(tester, 'signup-name', 'Yasmine');
      await typeInto(tester, 'signup-email', 'not-an-email');
      await typeInto(tester, 'signup-password', _password);
      await typeInto(tester, 'signup-confirm', _password);
      await tapKey(tester, 'signup-continue');
      expect(find.text('Please enter a valid email.'), findsOneWidget);

      await typeInto(tester, 'signup-email', _email);
      await typeInto(tester, 'signup-confirm', 'different');
      await tapKey(tester, 'signup-continue');
      expect(find.text("Passwords don't match."), findsOneWidget);

      await typeInto(tester, 'signup-confirm', _password);
      await tapKey(tester, 'signup-continue');
      expect(find.text('Almost done!'), findsOneWidget);

      await tapKey(tester, 'signup-create');
      // Devices with biometrics are offered biometric unlock first.
      await waitFor(
          tester,
          find.byWidgetPredicate(
              (w) => w is MainShell || w is BiometricSetupScreen));
      if (find.byType(BiometricSetupScreen).evaluate().isNotEmpty) {
        await tester.tap(find.text('Skip for now'));
        await waitFor(tester, find.byType(MainShell));
      }
      expect(find.byType(MainShell), findsOneWidget);
      expect(find.byType(LockScreen), findsNothing);
      expect(find.text('Hello, Yasmine!'), findsOneWidget);
      expect(secure['session_user_id'], isNotNull);
    });

    testWidgets('sign-up stops on step 1 when the email is already used',
        (tester) async {
      stubPlugins(secureStorage: {});
      await tester.runAsync(() => _addPasswordUser(db));
      await pumpApp(tester);
      await typeInto(tester, 'signup-name', 'Someone');
      await typeInto(tester, 'signup-email', _email.toUpperCase());
      await typeInto(tester, 'signup-password', _password);
      await typeInto(tester, 'signup-confirm', _password);
      await tapKey(tester, 'signup-continue');
      expect(find.text('This email is already registered. Please sign in.'),
          findsOneWidget);
      expect(find.text('Almost done!'), findsNothing);
    });

    testWidgets(
        'login with a PIN configured goes straight to Home (no lock right '
        'after entering the password)', (tester) async {
      final secure =
          stubPlugins(secureStorage: {}, prefs: {'onboarding_done': true});
      await tester.runAsync(() async {
        await _addPasswordUser(db);
        await SettingsRepository(db).setPin('2468');
      });
      await pumpApp(tester);
      expect(find.byType(LoginScreen), findsOneWidget);

      await typeInto(tester, 'login-email', _email);
      await typeInto(tester, 'login-password', 'wrong-password');
      await tapKey(tester, 'login-submit');
      await waitFor(tester, find.text('Incorrect email or password.'));
      expect(secure['session_user_id'], isNull);

      await typeInto(tester, 'login-password', _password);
      await tapKey(tester, 'login-submit');
      await waitFor(tester, find.byType(MainShell));
      expect(find.byType(LockScreen), findsNothing);
      expect(secure['session_user_id'], isNotNull);
    });

    testWidgets('cold start with a PIN: wrong PIN, cooldown, correct PIN',
        (tester) async {
      stubPlugins(secureStorage: {}, prefs: {'onboarding_done': true});
      await tester.runAsync(() async {
        final id = await _addPasswordUser(db);
        await SettingsRepository(db).saveSession(id);
        await SettingsRepository(db).setPin('2468');
      });
      await pumpApp(tester);
      expect(find.byType(LockScreen), findsOneWidget);
      expect(find.text('Smart Budget is locked'), findsOneWidget);

      await enterPin(tester, '1111');
      await tester.tap(find.byIcon(Icons.check));
      await settle(tester);
      expect(find.text('Wrong PIN. Try again.'), findsOneWidget);
      expect(find.byType(LockScreen), findsOneWidget);

      await enterPin(tester, '2468');
      expect(find.byType(LockScreen), findsNothing);
      expect(find.byType(MainShell), findsOneWidget);
    });

    testWidgets('five wrong PINs start a cooldown', (tester) async {
      stubPlugins(secureStorage: {}, prefs: {'onboarding_done': true});
      await tester.runAsync(() async {
        final id = await _addPasswordUser(db);
        await SettingsRepository(db).saveSession(id);
        await SettingsRepository(db).setPin('2468');
      });
      await pumpApp(tester);
      for (var i = 0; i < 5; i++) {
        await enterPin(tester, '1111');
        await tester.tap(find.byIcon(Icons.check));
        await settle(tester);
      }
      expect(find.textContaining('Too many attempts'), findsOneWidget);
      // Keys are disabled during the cooldown.
      await enterPin(tester, '2468');
      expect(find.byType(LockScreen), findsOneWidget);
      // Let the 30 s cooldown run out so its timer is cleaned up.
      await tester.pump(const Duration(seconds: 31));
      await tester.pump(const Duration(seconds: 1));
      expect(find.textContaining('Too many attempts'), findsNothing);
    });

    testWidgets(
        'forgot PIN → sign out clears the lock, and signing in again works',
        (tester) async {
      final secure =
          stubPlugins(secureStorage: {}, prefs: {'onboarding_done': true});
      await tester.runAsync(() async {
        final id = await _addPasswordUser(db);
        await SettingsRepository(db).saveSession(id);
        await SettingsRepository(db).setPin('2468');
      });
      await pumpApp(tester);
      await tester.tap(find.text('Forgot PIN? Sign out'));
      await settle(tester);

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(LockScreen), findsNothing);
      expect(secure['session_user_id'], isNull);
      expect(secure['app_pin_hash'], isNull);

      await typeInto(tester, 'login-email', _email);
      await typeInto(tester, 'login-password', _password);
      await tapKey(tester, 'login-submit');
      await waitFor(tester, find.byType(MainShell));
      expect(find.byType(LockScreen), findsNothing);
    });

    testWidgets('Google-only account on the password form', (tester) async {
      stubPlugins(secureStorage: {}, prefs: {'onboarding_done': true});
      await tester.runAsync(() => db.into(db.userProfiles).insert(
          UserProfilesCompanion.insert(
              name: 'G User',
              email: _email,
              isGoogleAccount: const Value(true),
              createdAt: DateTime(2026, 1, 1))));
      await pumpApp(tester);
      await typeInto(tester, 'login-email', _email);
      await typeInto(tester, 'login-password', _password);
      await tapKey(tester, 'login-submit');
      await waitFor(tester,
          find.text('Google accounts sign in with Google, not a password.'));
    });

    testWidgets('a session for a deleted profile is cleared at start-up',
        (tester) async {
      final secure = stubPlugins(
          secureStorage: {'session_user_id': '99'},
          prefs: {'onboarding_done': true});
      await pumpApp(tester);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(secure['session_user_id'], isNull);
    });

    testWidgets('a start-up failure shows sign-in instead of a spinner',
        (tester) async {
      stubPlugins();
      final errors = <FlutterErrorDetails>[];
      final previous = FlutterError.onError;
      FlutterError.onError = errors.add;
      try {
        await pumpApp(tester, overrides: [
          settingsRepositoryProvider.overrideWith((ref) => _BrokenSettings(db)),
        ]);
      } finally {
        FlutterError.onError = previous;
      }
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(errors.single.exception, isA<StateError>());
    });
  });
}
