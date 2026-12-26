import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide preferences: theme mode, session timeout, biometric lock.
/// Persisted locally via shared_preferences.
class SettingsService extends ChangeNotifier {
  SettingsService._();
  static final SettingsService instance = SettingsService._();

  static const _kTheme = 'pref_theme_mode'; // system|light|dark
  static const _kTimeout = 'pref_session_timeout_min';
  static const _kBiometric = 'pref_biometric_enabled';

  ThemeMode _themeMode = ThemeMode.system;
  int _timeoutMinutes = 15;
  bool _biometricEnabled = false;
  bool _loaded = false;

  ThemeMode get themeMode => _themeMode;
  int get timeoutMinutes => _timeoutMinutes;
  bool get biometricEnabled => _biometricEnabled;
  bool get loaded => _loaded;

  static const timeoutOptions = [5, 15, 30, 60];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _themeMode = switch (p.getString(_kTheme)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _timeoutMinutes = p.getInt(_kTimeout) ?? 15;
    _biometricEnabled = p.getBool(_kBiometric) ?? false;
    _loaded = true;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    final p = await SharedPreferences.getInstance();
    await p.setString(
        _kTheme,
        mode == ThemeMode.light
            ? 'light'
            : mode == ThemeMode.dark
                ? 'dark'
                : 'system');
    notifyListeners();
  }

  Future<void> setTimeoutMinutes(int minutes) async {
    _timeoutMinutes = minutes;
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kTimeout, minutes);
    notifyListeners();
  }

  Future<void> setBiometricEnabled(bool enabled) async {
    _biometricEnabled = enabled;
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kBiometric, enabled);
    notifyListeners();
  }
}
