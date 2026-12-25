// ignore_for_file: avoid_print
// Creates the first Admin account for College Connect.
// Run:  dart run tool/create_admin.dart admin@college.edu YourPassword123 "Admin Name"
//
// Uses Firebase Auth + Firestore REST APIs, so no Flutter/plugin needed.
//
// IMPORTANT: firestore.rules only allow a signed-in user to create their own
// `users/{uid}` doc with role student/teacher and status pending. Writing an
// admin doc is denied by the rules, so you must first temporarily allow it:
//   1. In firestore.rules, change the `allow create` line to also permit
//      role == 'admin' (e.g. add `|| request.resource.data.role == 'admin'`
//      to the role check).
//   2. firebase deploy --only firestore:rules
//   3. Run this script.
//   4. Revert firestore.rules and redeploy.
// Alternatively create the `users/{uid}` doc manually in the Firebase
// console after step "Created auth account" below.

import 'dart:convert';
import 'dart:io';

const apiKey = 'AIzaSyAlKMHjSAGThqXBdARKUxkB8n4dmLoVKi0'; // web apiKey
const projectId = 'college-campus-b9041';

Future<Map<String, dynamic>> _post(
    String url, Map<String, dynamic> body,
    {String? bearerToken}) async {
  final client = HttpClient();
  try {
    final req = await client.postUrl(Uri.parse(url));
    req.headers.contentType = ContentType.json;
    if (bearerToken != null) {
      req.headers.set('Authorization', 'Bearer $bearerToken');
    }
    req.write(jsonEncode(body));
    final res = await req.close();
    final text = await res.transform(utf8.decoder).join();
    final json = jsonDecode(text) as Map<String, dynamic>;
    if (res.statusCode >= 400) {
      throw Exception('HTTP ${res.statusCode}: $text');
    }
    return json;
  } finally {
    client.close();
  }
}

Future<void> main(List<String> args) async {
  if (args.length < 3) {
    stderr.writeln(
        'Usage: dart run tool/create_admin.dart <email> <password> <name>');
    exit(1);
  }
  final email = args[0];
  final password = args[1];
  final name = args[2];

  String idToken;
  String uid;

  // Try sign up first; if the account already exists, sign in instead.
  try {
    final res = await _post(
      'https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=$apiKey',
      {'email': email, 'password': password, 'returnSecureToken': true},
    );
    idToken = res['idToken'];
    uid = res['localId'];
    print('Created auth account: $uid');
  } catch (e) {
    if (!e.toString().contains('EMAIL_EXISTS')) rethrow;
    final res = await _post(
      'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=$apiKey',
      {'email': email, 'password': password, 'returnSecureToken': true},
    );
    idToken = res['idToken'];
    uid = res['localId'];
    print('Signed in existing auth account: $uid');
  }

  try {
    await _post(
      'https://firestore.googleapis.com/v1/projects/$projectId/databases/(default)/documents/users?documentId=$uid',
      {
        'fields': {
          'role': {'stringValue': 'admin'},
          'status': {'stringValue': 'approved'},
          'email': {'stringValue': email},
          'name': {'stringValue': name},
          'createdAt': {
            'timestampValue': DateTime.now().toUtc().toIso8601String()
          },
        }
      },
      bearerToken: idToken,
    );
  } on Exception catch (e) {
    stderr.writeln('Failed to write admin profile to Firestore: $e');
    stderr.writeln(
        'Auth account exists (uid: $uid). Either relax firestore.rules '
        'temporarily (see header comment) and re-run, or create the '
        '`users/$uid` doc manually in the Firebase console with '
        'role=admin, status=approved, email=$email, name=$name.');
    exit(1);
  }

  print('Admin user created/updated in Firestore.');
  print('Login with email: $email');
}
