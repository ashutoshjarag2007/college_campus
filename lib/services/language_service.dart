import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// App-wide language preference (en / mr / hi).
/// Persisted locally for instant startup and mirrored to the user's
/// Firestore doc (`preferredLanguage`) for cross-device restore.
class LanguageService extends ChangeNotifier {
  LanguageService._();
  static final LanguageService instance = LanguageService._();

  static const _kPref = 'pref_language';

  static const supportedCodes = ['en', 'mr', 'hi'];

  static const languageNames = {
    'en': ('English', 'English', '🇬🇧'),
    'mr': ('मराठी', 'Marathi', '🇮🇳'),
    'hi': ('हिन्दी', 'Hindi', '🇮🇳'),
  };

  Locale _locale = const Locale('en');
  Locale get locale => _locale;
  String get code => _locale.languageCode;

  static Locale localeFromCode(String? c) => switch (c) {
        'mr' => const Locale('mr'),
        'hi' => const Locale('hi'),
        _ => const Locale('en'),
      };

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _locale = localeFromCode(p.getString(_kPref));
    notifyListeners();
  }

  /// Changes language instantly; also persists to the signed-in user's
  /// Firestore profile when available (best effort).
  Future<void> setLanguage(String code) async {
    if (!supportedCodes.contains(code)) return;
    _locale = localeFromCode(code);
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPref, code);
    notifyListeners();
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      try {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .update({'preferredLanguage': code});
      } catch (_) {}
    }
  }

  /// Applies the language stored on the user's Firestore profile.
  /// Call after sign-in / session restore.
  Future<void> applyUserPreference(String? preferredLanguage) async {
    if (preferredLanguage == null ||
        !supportedCodes.contains(preferredLanguage)) {
      return;
    }
    final p = await SharedPreferences.getInstance();
    if (p.getString(_kPref) == preferredLanguage) return;
    await setLanguage(preferredLanguage);
  }
}
