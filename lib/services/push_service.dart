import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart'
    show debugPrint, defaultTargetPlatform;

/// Registers the device's FCM token on the signed-in user's profile
/// (`users/{uid}.fcmTokens`) and keeps it fresh on refresh.
/// Actual notification *sending* requires Cloud Functions (server-side);
/// this service covers client-side registration and token hygiene.
class PushService {
  PushService._();
  static final PushService instance = PushService._();

  FirebaseMessaging get _messaging => FirebaseMessaging.instance;

  Future<void> init() async {
    try {
      await _messaging.requestPermission();
      _messaging.onTokenRefresh.listen(_saveToken);
      FirebaseMessaging.onMessage.listen((message) {
        debugPrint('FCM foreground: ${message.notification?.title}');
      });
    } catch (e) {
      debugPrint('PushService init failed: $e');
    }
  }

  /// Call after sign-in / session restore.
  Future<void> registerForUser(String uid) async {
    try {
      final token = await _messaging.getToken();
      if (token != null && token.isNotEmpty) {
        await _saveToken(token, uid: uid);
      }
    } catch (e) {
      debugPrint('FCM token registration failed: $e');
    }
  }

  Future<void> _saveToken(String token, {String? uid}) async {
    final userUid = uid ?? FirebaseAuth.instance.currentUser?.uid;
    if (userUid == null) return;
    try {
      await FirebaseFirestore.instance.collection('users').doc(userUid)
          .update({
        'fcmTokens': FieldValue.arrayUnion([token]),
        'fcmPlatform': defaultTargetPlatform.name,
      });
    } catch (_) {}
  }
}
