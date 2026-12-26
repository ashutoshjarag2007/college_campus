import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:shared_preferences/shared_preferences.dart';

import 'browser_info.dart';

/// Manages per-device session records in the `user_sessions`
/// collection. Each login creates a doc keyed by a locally stored
/// device id; "logout all devices" marks OTHER sessions revoked,
/// which those clients detect and enforce locally.
class SessionService {
  SessionService._();
  static final SessionService instance = SessionService._();

  static const _col = 'user_sessions';
  static const _kDeviceId = 'device_id';

  String? _deviceId;
  String? _sessionDocId;

  String get deviceId => _deviceId ?? '';

  /// Stable per-install device identifier.
  Future<String> ensureDeviceId() async {
    if (_deviceId != null) return _deviceId!;
    final p = await SharedPreferences.getInstance();
    var id = p.getString(_kDeviceId);
    if (id == null) {
      final r = Random.secure();
      id = List.generate(
              16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0'))
          .join();
      await p.setString(_kDeviceId, id);
    }
    _deviceId = id;
    return id;
  }

  String get platform {
    if (kIsWeb) {
      final ua = browserUserAgent;
      if (ua.contains('Android')) return 'Android Web';
      if (ua.contains('iPhone') || ua.contains('iPad')) {
        return 'iOS Web';
      }
      if (ua.contains('Windows')) return 'Windows Web';
      if (ua.contains('Mac')) return 'macOS Web';
      return 'Web';
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'android',
      TargetPlatform.iOS => 'ios',
      TargetPlatform.windows => 'windows',
      TargetPlatform.macOS => 'macos',
      TargetPlatform.linux => 'linux',
      _ => 'unknown',
    };
  }

  String get deviceName {
    if (kIsWeb) {
      final ua = browserUserAgent;
      for (final name in ['Edg', 'Chrome', 'Firefox', 'Safari']) {
        if (ua.contains(name)) return 'Web - $name';
      }
      return 'Web Browser';
    }
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => 'Android device',
      TargetPlatform.iOS => 'iOS device',
      TargetPlatform.windows => 'Windows PC',
      TargetPlatform.macOS => 'Mac',
      TargetPlatform.linux => 'Linux device',
      _ => 'unknown device',
    };
  }

  String get browserInfo {
    if (!kIsWeb) return '';
    final ua = browserUserAgent;
    return ua.length > 120 ? '${ua.substring(0, 120)}…' : ua;
  }

  /// Creates a session doc for [userUid]. Returns the doc id.
  Future<String> startSession(String userUid) async {
    final deviceId = await ensureDeviceId();
    // Close any stale open session for this device first.
    final existing = await FirebaseFirestore.instance
        .collection(_col)
        .where('userUid', isEqualTo: userUid)
        .where('deviceId', isEqualTo: deviceId)
        .where('logoutAt', isNull: true)
        .limit(1)
        .get();
    for (final d in existing.docs) {
      await d.reference.update({'logoutAt': FieldValue.serverTimestamp()});
    }
    final ref = await FirebaseFirestore.instance.collection(_col).add({
      'userUid': userUid,
      'deviceId': deviceId,
      'deviceName': deviceName,
      'platform': platform,
      'browserInfo': browserInfo,
      'loginAt': FieldValue.serverTimestamp(),
      'lastSeen': FieldValue.serverTimestamp(),
      'logoutAt': null,
      'revoked': false,
      'terminatedAt': null,
    });
    _sessionDocId = ref.id;
    return ref.id;
  }

  /// Marks the current session logged out (best effort).
  Future<void> endSession() async {
    final id = _sessionDocId;
    if (id == null) return;
    try {
      await FirebaseFirestore.instance
          .collection(_col)
          .doc(id)
          .update({
        'logoutAt': FieldValue.serverTimestamp(),
        'lastSeen': FieldValue.serverTimestamp(),
      });
    } catch (_) {}
    _sessionDocId = null;
  }

  /// Marks all OTHER sessions of [userUid] as revoked/terminated.
  /// Returns number of sessions terminated.
  Future<int> terminateOtherSessions(String userUid) async {
    final deviceId = await ensureDeviceId();
    final snap = await FirebaseFirestore.instance
        .collection(_col)
        .where('userUid', isEqualTo: userUid)
        .where('deviceId', isNotEqualTo: deviceId)
        .get();
    final now = FieldValue.serverTimestamp();
    final batch = FirebaseFirestore.instance.batch();
    var count = 0;
    for (final d in snap.docs) {
      final data = d.data();
      if (data['revoked'] == true) continue;
      batch.update(d.reference, {
        'revoked': true,
        'terminatedAt': now,
        'logoutAt': now,
      });
      count++;
    }
    if (count > 0) await batch.commit();
    return count;
  }

  /// Checks whether the current device's session has been revoked.
  /// Returns true if access should be denied.
  Future<bool> isCurrentSessionRevoked(String userUid) async {
    final id = _sessionDocId;
    if (id == null) return false; // no tracked session → don't block
    try {
      final doc = await FirebaseFirestore.instance
          .collection(_col)
          .doc(id)
          .get();
      if (!doc.exists) return false;
      return doc.data()?['revoked'] == true;
    } catch (_) {
      return false;
    }
  }

  /// All sessions for a user (login history / security screen).
  static Stream<QuerySnapshot> sessionsStream(String userUid) =>
      FirebaseFirestore.instance
          .collection(_col)
          .where('userUid', isEqualTo: userUid)
          .orderBy('loginAt', descending: true)
          .snapshots();

  /// Simple device summary for UI (no secrets).
  static String describe(Map<String, dynamic> d) {
    return '${d['deviceName'] ?? 'Unknown'} (${d['platform'] ?? '-'})';
  }
}

