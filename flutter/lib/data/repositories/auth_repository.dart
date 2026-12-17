import 'dart:convert';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:local_auth/local_auth.dart';

import '../local/database.dart';
import '../../core/google_config.dart';
import 'settings_repository.dart';

const int kMinPasswordLength = 6;

final _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Whether [email] looks like a usable address (name@domain.tld).
bool isValidEmail(String email) => _emailPattern.hasMatch(email.trim());

String normalizeEmail(String email) => email.trim().toLowerCase();

/// Password hashing: PBKDF2-HMAC-SHA256 with a random salt, stored as
/// `pbkdf2$<iterations>$<salt>$<hash>`. Older accounts stored a bare SHA-256
/// hex digest; those still verify and are upgraded on the next sign-in.
class PasswordHasher {
  static const iterations = 20000;

  static String hash(String password, {String? salt, int? rounds}) {
    final useSalt = salt ?? _newSalt();
    final useRounds = rounds ?? iterations;
    final digest =
        _pbkdf2(utf8.encode(password), utf8.encode(useSalt), useRounds);
    return 'pbkdf2\$$useRounds\$$useSalt\$${base64Url.encode(digest)}';
  }

  static bool verify(String password, String stored) {
    if (stored.startsWith('pbkdf2\$')) {
      final parts = stored.split('\$');
      if (parts.length != 4) return false;
      final rounds = int.tryParse(parts[1]);
      if (rounds == null || rounds <= 0) return false;
      return _equal(hash(password, salt: parts[2], rounds: rounds), stored);
    }
    return _equal(legacySha256(password), stored);
  }

  /// [hash] off the UI thread (a background isolate where available).
  static Future<String> hashAsync(String password) =>
      compute(_hashEntry, password);

  /// [verify] off the UI thread.
  static Future<bool> verifyAsync(String password, String stored) =>
      compute(_verifyEntry, [password, stored]);

  static String _hashEntry(String password) => hash(password);

  static bool _verifyEntry(List<String> args) => verify(args[0], args[1]);

  /// True when [stored] uses the old unsalted format.
  static bool needsUpgrade(String stored) => !stored.startsWith('pbkdf2\$');

  static String legacySha256(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  static String _newSalt() {
    final random = Random.secure();
    return base64Url
        .encode(List<int>.generate(16, (_) => random.nextInt(256)))
        .replaceAll('=', '');
  }

  // Single-block PBKDF2 (32-byte output = one SHA-256 block).
  static List<int> _pbkdf2(List<int> password, List<int> salt, int rounds) {
    final hmac = Hmac(sha256, password);
    var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
    final out = List<int>.from(u);
    for (var i = 1; i < rounds; i++) {
      u = hmac.convert(u).bytes;
      for (var k = 0; k < out.length; k++) {
        out[k] ^= u[k];
      }
    }
    return out;
  }

  static bool _equal(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }
}

enum SignUpError { invalidName, invalidEmail, passwordTooShort, emailTaken }

enum LoginError { wrongCredentials, googleAccount }

/// Either the signed-in profile or the reason it failed.
class AuthResult<E> {
  const AuthResult.success(UserProfile this.profile) : error = null;
  const AuthResult.failure(E this.error) : profile = null;

  final UserProfile? profile;
  final E? error;

  bool get isSuccess => profile != null;
}

/// Handles local email/password authentication against the SQLite UserProfiles table.
class LocalAuthRepository {
  LocalAuthRepository(this._db, this._settings);

  final AppDatabase _db;
  final SettingsRepository _settings;

  Future<UserProfile?> _byEmail(String email) async {
    final rows = await (_db.select(_db.userProfiles)
          ..where((p) => p.email.equals(normalizeEmail(email)))
          ..limit(1))
        .get();
    return rows.isEmpty ? null : rows.first;
  }

  Future<bool> emailExists(String email) async =>
      (await _byEmail(email)) != null;

  /// Creates an account and starts its session.
  Future<AuthResult<SignUpError>> signUp({
    required String name,
    required String email,
    required String password,
    required String region,
    required String currency,
  }) async {
    if (name.trim().isEmpty) {
      return const AuthResult.failure(SignUpError.invalidName);
    }
    if (!isValidEmail(email)) {
      return const AuthResult.failure(SignUpError.invalidEmail);
    }
    if (password.length < kMinPasswordLength) {
      return const AuthResult.failure(SignUpError.passwordTooShort);
    }
    if (await emailExists(email)) {
      return const AuthResult.failure(SignUpError.emailTaken);
    }

    final id = await _db.into(_db.userProfiles).insert(
          UserProfilesCompanion.insert(
            name: name.trim(),
            email: normalizeEmail(email),
            passwordHash: Value(await PasswordHasher.hashAsync(password)),
            region: Value(region),
            createdAt: DateTime.now(),
          ),
        );

    await _settings.setCurrency(currency);
    await _settings.saveSession(id);
    await _settings.setOnboardingDone();

    return AuthResult.success((await _settings.getProfileById(id))!);
  }

  /// Logs in with email + password and starts the session.
  Future<AuthResult<LoginError>> login({
    required String email,
    required String password,
  }) async {
    final profile = await _byEmail(email);
    if (profile == null) {
      return const AuthResult.failure(LoginError.wrongCredentials);
    }
    final stored = profile.passwordHash;
    if (stored == null) {
      return AuthResult.failure(profile.isGoogleAccount
          ? LoginError.googleAccount
          : LoginError.wrongCredentials);
    }
    if (!await PasswordHasher.verifyAsync(password, stored)) {
      return const AuthResult.failure(LoginError.wrongCredentials);
    }
    if (PasswordHasher.needsUpgrade(stored)) {
      await (_db.update(_db.userProfiles)
            ..where((p) => p.id.equals(profile.id)))
          .write(UserProfilesCompanion(
              passwordHash: Value(await PasswordHasher.hashAsync(password))));
    }
    await _settings.saveSession(profile.id);
    await _settings.setOnboardingDone();
    return AuthResult.success(profile);
  }

  /// Signs out the current user.
  Future<void> logout() async {
    await _settings.clearSession();
  }

  /// Checks for an existing valid session.
  Future<UserProfile?> restoreSession() async {
    return _settings.getProfile();
  }

  /// Changes the password. Returns null on success, otherwise the reason.
  Future<ChangePasswordError?> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < kMinPasswordLength) {
      return ChangePasswordError.tooShort;
    }
    final rows = await (_db.select(_db.userProfiles)
          ..where((p) => p.id.equals(userId))
          ..limit(1))
        .get();
    if (rows.isEmpty) return ChangePasswordError.notFound;
    final profile = rows.first;
    if (profile.passwordHash == null) {
      return ChangePasswordError.googleAccount;
    }
    if (!await PasswordHasher.verifyAsync(
        currentPassword, profile.passwordHash!)) {
      return ChangePasswordError.wrongCurrent;
    }
    await (_db.update(_db.userProfiles)..where((p) => p.id.equals(userId)))
        .write(UserProfilesCompanion(
      passwordHash: Value(await PasswordHasher.hashAsync(newPassword)),
    ));
    return null;
  }
}

enum ChangePasswordError { tooShort, notFound, googleAccount, wrongCurrent }

/// Wraps google_sign_in. Returns a [UserProfile]-compatible map.
///
/// The direct Google Sign-In flow uses a Web OAuth client ID as its server
/// client ID on Android. It is supplied with `--dart-define`, never from a
/// checked-in file. Firebase configuration is not required for this flow.
class GoogleAuthRepository {
  GoogleAuthRepository(this._db, this._settings);

  final AppDatabase _db;
  final SettingsRepository _settings;

  static String get _clientId {
    return kGoogleWebClientId;
  }

  /// The web build needs a client ID; Android and iOS find their OAuth
  /// client from the package name / bundle id and signing key.
  static bool get isConfigured => !kIsWeb || _clientId.isNotEmpty;

  static final _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    clientId: kIsWeb && _clientId.isNotEmpty ? _clientId : null,
  );

  /// Initiates Google Sign-In. Returns null if the user cancelled.
  /// Throws [GoogleSignInFailure] when configuration or the Google SDK fails.
  Future<UserProfile?> signInWithGoogle() async {
    if (!isConfigured) {
      throw GoogleSignInFailure(
        'Google Sign-In is not configured. Start the app with '
        '--dart-define=GOOGLE_WEB_CLIENT_ID=your-client-id. '
        'The .env file is not loaded automatically by Flutter.',
      );
    }
    try {
      GoogleSignInAccount? account = _googleSignIn.currentUser;
      account ??= await _googleSignIn.signIn();
      if (account == null) return null;

      final signedIn = account;
      final existing = await (_db.select(_db.userProfiles)
            ..where((p) => p.googleId.equals(signedIn.id))
            ..limit(1))
          .get();

      if (existing.isNotEmpty) {
        await _settings.saveSession(existing.first.id);
        await _settings.setOnboardingDone();
        return existing.first;
      }

      final byEmail = await (_db.select(_db.userProfiles)
            ..where((p) => p.email.equals(normalizeEmail(signedIn.email)))
            ..limit(1))
          .get();

      if (byEmail.isNotEmpty) {
        await (_db.update(_db.userProfiles)
              ..where((p) => p.id.equals(byEmail.first.id)))
            .write(UserProfilesCompanion(
          googleId: Value(signedIn.id),
          isGoogleAccount: const Value(true),
        ));
        await _settings.saveSession(byEmail.first.id);
        await _settings.setOnboardingDone();
        return (await _settings.getProfileById(byEmail.first.id))!;
      }

      final id = await _db.into(_db.userProfiles).insert(
            UserProfilesCompanion.insert(
              name: signedIn.displayName ?? signedIn.email.split('@').first,
              email: normalizeEmail(signedIn.email),
              avatarPath: Value(signedIn.photoUrl),
              isGoogleAccount: const Value(true),
              googleId: Value(signedIn.id),
              createdAt: DateTime.now(),
            ),
          );
      await _settings.saveSession(id);
      await _settings.setOnboardingDone();
      return await _settings.getProfileById(id);
    } catch (e) {
      final text = e.toString().toLowerCase();
      if (text.contains('12501') ||
          text.contains('sign_in_canceled') ||
          text.contains('sign_in_cancelled') ||
          text.contains('canceled')) {
        return null;
      }
      throw GoogleSignInFailure(
        'Google Sign-In failed. Check that a Google account is available '
        'on this device and that the app SHA-1 / package name is registered '
        'in Google Cloud. ($e)',
      );
    }
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
  }
}

class GoogleSignInFailure implements Exception {
  GoogleSignInFailure(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Why an on-device authentication attempt failed. The UI turns this into a
/// localized message.
enum BiometricFailure {
  cancelled,
  unsupported,
  noHardware,
  notEnrolled,
  lockedOut,
  passcodeNotSet,
  unknown,
}

/// The outcome of an on-device authentication attempt.
class BiometricAuthResult {
  const BiometricAuthResult._(this.isAuthenticated, this.failure);

  const BiometricAuthResult.success() : this._(true, null);

  const BiometricAuthResult.failure(BiometricFailure failure)
      : this._(false, failure);

  final bool isAuthenticated;
  final BiometricFailure? failure;
}

/// Wraps local_auth for biometric and Windows Hello authentication.
class BiometricRepository {
  static final _auth = LocalAuthentication();

  Future<bool> isAvailable() async {
    if (kIsWeb) return false;
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final isDeviceSupported = await _auth.isDeviceSupported();
      return canCheck || isDeviceSupported;
    } catch (_) {
      return false;
    }
  }

  Future<List<BiometricType>> availableTypes() async {
    try {
      return await _auth.getAvailableBiometrics();
    } catch (_) {
      return [];
    }
  }

  /// Prompts for a biometric on mobile, or Windows Hello on Windows.
  ///
  /// Windows Hello does not allow apps to select biometrics only, so Windows
  /// may offer a configured PIN as well. Android and Apple platforms require a
  /// biometric here, matching the wording of this app's security setting.
  Future<BiometricAuthResult> authenticate({
    String localizedReason = 'Authenticate to access your budget',
  }) async {
    if (kIsWeb) {
      return const BiometricAuthResult.failure(BiometricFailure.unsupported);
    }
    try {
      final authenticated = await _auth.authenticate(
        localizedReason: localizedReason,
        options: AuthenticationOptions(
          biometricOnly: defaultTargetPlatform != TargetPlatform.windows,
          stickyAuth: true,
          useErrorDialogs: true,
          sensitiveTransaction: false,
        ),
      );
      return authenticated
          ? const BiometricAuthResult.success()
          : const BiometricAuthResult.failure(BiometricFailure.cancelled);
    } on PlatformException catch (error) {
      return BiometricAuthResult.failure(_failureFor(error.code));
    } catch (_) {
      return const BiometricAuthResult.failure(BiometricFailure.unknown);
    }
  }

  BiometricFailure _failureFor(String code) {
    switch (code.toLowerCase()) {
      case 'notavailable':
      case 'nobiometrichardware':
        return BiometricFailure.noHardware;
      case 'notenrolled':
        return BiometricFailure.notEnrolled;
      case 'lockedout':
      case 'permanentlylockedout':
        return BiometricFailure.lockedOut;
      case 'passcodenotset':
        return BiometricFailure.passcodeNotSet;
      default:
        return BiometricFailure.unknown;
    }
  }
}
