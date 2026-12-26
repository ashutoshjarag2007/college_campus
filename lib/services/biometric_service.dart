import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:local_auth/local_auth.dart';

/// Thin wrapper over local_auth for the optional biometric app lock.
/// Only the *preference* is stored locally; no biometric data ever
/// touches Firebase. Falls back gracefully on unsupported devices.
class BiometricService {
  BiometricService._();
  static final BiometricService instance = BiometricService._();

  final _auth = LocalAuthentication();

  /// Biometric app-lock is only offered on Android/iOS builds.
  bool get isPlatformSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<bool> isAvailable() async {
    if (!isPlatformSupported) return false;
    try {
      final canCheck = await _auth.canCheckBiometrics;
      final supported = await _auth.isDeviceSupported();
      return canCheck && supported;
    } catch (_) {
      return false;
    }
  }

  /// Prompts for biometric auth. Returns true on success.
  Future<bool> authenticate({required String reason}) async {
    if (!isPlatformSupported) return false;
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: false, // allows device PIN/pattern fallback
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
