import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/services/auth_service.dart';
import 'package:college_campus/screens/role_selection_screen.dart';

/// Wraps a role dashboard and re-verifies the Firebase Auth session and
/// the user's Firestore role before rendering it. If the session is
/// missing, expired, or the role does not match, the user is signed out
/// and returned to the login/role screen — dashboards can never render
/// for unauthenticated or wrongly-roled accounts.
class RoleGuard extends StatefulWidget {
  final UserRole expectedRole;
  final Widget child;
  const RoleGuard({
    super.key,
    required this.expectedRole,
    required this.child,
  });

  @override
  State<RoleGuard> createState() => _RoleGuardState();
}

class _RoleGuardState extends State<RoleGuard> {
  bool _allowed = false;

  @override
  void initState() {
    super.initState();
    _verify();
  }

  Future<void> _verify() async {
    bool ok = false;
    try {
      if (FirebaseAuth.instance.currentUser != null) {
        final user = await AuthService.getCurrentAppUser();
        ok = user != null &&
            user.role == widget.expectedRole &&
            user.status == UserStatus.approved;
      }
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    if (ok) {
      setState(() => _allowed = true);
    } else {
      await AuthService.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
        (_) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_allowed) return widget.child;
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
