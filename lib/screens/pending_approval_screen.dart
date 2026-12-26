import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:college_campus/l10n/app_localizations.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/screens/student_dashboard.dart';
import 'package:college_campus/screens/teacher_dashboard.dart';
import 'package:college_campus/screens/admin_dashboard.dart';
import 'package:college_campus/widgets/logout_dialog.dart';
import 'package:college_campus/widgets/role_guard.dart';

/// Shown after login/registration while the account is not yet approved.
/// Listens to the user's Firestore doc in realtime: auto-opens the
/// dashboard once approved, or shows a rejection message.
class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});

  @override
  State<PendingApprovalScreen> createState() =>
      _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  bool _navigated = false;

  void _openDashboard(AppUser user) {
    final Widget page;
    switch (user.role) {
      case UserRole.admin:
        page = const AdminDashboard();
      case UserRole.teacher:
        page = TeacherDashboard(user: user);
      case UserRole.student:
        page = StudentDashboard(user: user);
    }
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
          builder: (_) =>
              RoleGuard(expectedRole: user.role, child: page)),
      (_) => false,
    );
  }

  Future<void> _logout() =>
      LogoutConfirmationDialog.confirmAndLogout(context);

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      return Scaffold(
        appBar: AppBar(title: Text(AppLocalizations.of(context).accountStatus)),
        body: Center(child: Text(AppLocalizations.of(context).notSignedIn)),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context).accountStatus)),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .snapshots(),
            builder: (context, snap) {
              if (snap.hasError) {
                return Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text('Error: ${snap.error}',
                      textAlign: TextAlign.center),
                );
              }
              if (!snap.hasData || !snap.data!.exists) {
                return const CircularProgressIndicator();
              }

              final user = AppUser.fromDoc(snap.data!);

              if (user.status == UserStatus.approved && !_navigated) {
                _navigated = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) _openDashboard(user);
                });
                return const CircularProgressIndicator();
              }

              final rejected = user.status == UserStatus.rejected;
              final l10n = AppLocalizations.of(context);
              final roleName = switch (user.role) {
                UserRole.admin => l10n.admin,
                UserRole.teacher => l10n.teacher,
                UserRole.student => l10n.student,
              };
              return Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      rejected
                          ? Icons.cancel_outlined
                          : Icons.hourglass_top_outlined,
                      size: 72,
                      color: rejected ? Colors.red : Colors.indigo,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      rejected
                          ? l10n.registrationRejected
                          : l10n.awaitingApproval,
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rejected
                          ? l10n.rejectedContactAdmin(roleName)
                          : l10n.awaitingApprovalMsg(roleName),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    FilledButton.tonalIcon(
                      onPressed: _logout,
                      icon: const Icon(Icons.logout),
                      label: Text(l10n.backToLogin),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
