import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:local_auth/local_auth.dart';

import '../local/database.dart';
import '../../core/google_config.dart';
import 'settings_repository.dart';

/// Hashes a plain-text password with SHA-256.
String _hashPassword(String password) {
  final bytes = utf8.encode(password);
  return sha256.convert(bytes).toString();
}

/// Handles local email/password authentication against the SQLite UserProfiles table.
class LocalAuthRepository {
  LocalAuthRepository(this._db, this._settings);

  final AppDatabase _db;
  final SettingsRepository _settings;

  /// Signs up a new user. Returns null if email is already taken.
  Future<UserProfile?> signUp({
    required String name,
    required String email,
    required String password,
    required String region,
    required String currency,
  }) async {
    final existing = await (_db.select(_db.userProfiles)
          ..where((p) => p.email.equals(email.toLowerCase().trim()))
          ..limit(1))
        .get();
    if (existing.isNotEmpty) return null; // email already exists

    final id = await _db.into(_db.userProfiles).insert(
          UserProfilesCompanion.insert(
            name: name.trim(),
            email: email.toLowerCase().trim(),
            passwordHash: Value(_hashPassword(password)),
            region: Value(region),
            createdAt: DateTime.now(),
          ),
        );

    await _settings.setCurrency(currency);
    await _settings.saveSession(id);
    await _settings.setOnboardingDone();

    return await _settings.getProfileById(id);
  }

  /// Logs in with email + password. Returns null if credentials are wrong.
  Future<UserProfile?> login({
    required String email,
    required String password,
  }) async {
    final rows = await (_db.select(_db.userProfiles)
          ..where((p) => p.email.equals(email.toLowerCase().trim()))
          ..limit(1))
        .get();
    if (rows.isEmpty) return null;
    final profile = rows.first;
    if (profile.passwordHash == null) return null;
    if (profile.passwordHash != _hashPassword(password)) return null;
    await _settings.saveSession(profile.id);
    return profile;
  }

  /// Signs out the current user.
  Future<void> logout() async {
    await _settings.clearSession();
  }

  /// Checks for an existing valid session.
  Future<UserProfile?> restoreSession() async {
    return _settings.getProfile();
  }

  Future<String?> changePassword({
    required int userId,
    required String currentPassword,
    required String newPassword,
  }) async {
    if (newPassword.length < 6) {
      return 'Password must be at least 6 characters.';
    }
    final rows = await (_db.select(_db.userProfiles)
          ..where((p) => p.id.equals(userId))
          ..limit(1))
        .get();
    if (rows.isEmpty) return 'Account not found.';
    final profile = rows.first;
    if (profile.isGoogleAccount || profile.passwordHash == null) {
      return 'Google accounts use Google to sign in. Password cannot be changed here.';
    }
    if (profile.passwordHash != _hashPassword(currentPassword)) {
      return 'Current password is incorrect.';
    }
    await (_db.update(_db.userProfiles)..where((p) => p.id.equals(userId)))
        .write(UserProfilesCompanion(
      passwordHash: Value(_hashPassword(newPassword)),
    ));
    return null;
  }
}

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

  static final _googleSignIn = GoogleSignIn(
    scopes: ['email', 'profile'],
    clientId: _clientId.isEmpty ? null : _clientId,
  );

  /// Initiates Google Sign-In. Returns null if the user cancelled.
  /// Throws [GoogleSignInFailure] when configuration or the Google SDK fails.
  Future<UserProfile?> signInWithGoogle() async {
    if (_clientId.isEmpty) {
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
        return existing.first;
      }

      final byEmail = await (_db.select(_db.userProfiles)
            ..where(
                (p) => p.email.equals(signedIn.email.toLowerCase().trim()))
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
        return byEmail.first;
      }

      final id = await _db.into(_db.userProfiles).insert(
            UserProfilesCompanion.insert(
              name: signedIn.displayName ?? signedIn.email.split('@').first,
              email: signedIn.email.toLowerCase().trim(),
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

/// The outcome of an on-device authentication attempt.
///
/// [message] is safe to display to the user. Keeping it here means callers no
/// longer have to turn every platform error into an indistinguishable `false`.
class BiometricAuthResult {
  const BiometricAuthResult._(this.isAuthenticated, this.message);

  const BiometricAuthResult.success() : this._(true, null);

  const BiometricAuthResult.failure(String message) : this._(false, message);

  final bool isAuthenticated;
  final String? message;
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
  Future<BiometricAuthResult> authenticate() async {
    if (kIsWeb) {
      return const BiometricAuthResult.failure(
        'Device authentication is not supported in a web browser.',
      );
    }
    try {
      final authenticated = await _auth.authenticate(
        localizedReason: 'Authenticate to access your budget',
        options: AuthenticationOptions(
          biometricOnly: defaultTargetPlatform != TargetPlatform.windows,
          stickyAuth: true,
          useErrorDialogs: true,
          sensitiveTransaction: false,
        ),
      );
      return authenticated
          ? const BiometricAuthResult.success()
          : const BiometricAuthResult.failure('Authentication was cancelled.');
    } on PlatformException catch (error) {
      return BiometricAuthResult.failure(_messageFor(error.code));
    } catch (_) {
      return const BiometricAuthResult.failure(
        'Could not start device authentication. Check your device security settings and try again.',
      );
    }
  }

  String _messageFor(String code) {
    switch (code.toLowerCase()) {
      case 'notavailable':
      case 'nobiometrichardware':
        return 'No biometric hardware is available on this device.';
      case 'notenrolled':
        return 'Set up Face ID, fingerprint, or another biometric in your device settings first.';
      case 'lockedout':
      case 'permanentlylockedout':
        return 'Biometric authentication is locked. Unlock it in your device settings, then try again.';
      case 'passcodenotset':
        return 'Set a device passcode before enabling biometric login.';
      default:
        return 'Device authentication could not be completed. Check your device security settings and try again.';
    }
  }
}
