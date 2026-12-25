import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:college_campus/firebase_options.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/services/auth_service.dart';
import 'package:college_campus/screens/role_selection_screen.dart';
import 'package:college_campus/screens/student_dashboard.dart';
import 'package:college_campus/screens/teacher_dashboard.dart';
import 'package:college_campus/screens/admin_dashboard.dart';
import 'package:college_campus/screens/pending_approval_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const CollegeConnectApp());
}

class CollegeConnectApp extends StatelessWidget {
  const CollegeConnectApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'College Connect',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1A3C8F),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
        appBarTheme: const AppBarTheme(
          centerTitle: true,
          elevation: 0,
          backgroundColor: Color(0xFF1A3C8F),
          foregroundColor: Colors.white,
        ),
        cardTheme: CardThemeData(
          elevation: 1.5,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          margin: EdgeInsets.zero,
        ),
        inputDecorationTheme: InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        snackBarTheme: const SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
        ),
      ),
      home: const _RootGate(),
    );
  }
}

/// Routes to the right screen on app start: restores an existing
/// session, sends pending/rejected users to the status screen, and
/// falls back to role selection when signed out.
class _RootGate extends StatefulWidget {
  const _RootGate();

  @override
  State<_RootGate> createState() => _RootGateState();
}

class _RootGateState extends State<_RootGate> {
  Widget? _home;

  @override
  void initState() {
    super.initState();
    _resolve();
  }

  Future<void> _resolve() async {
    Widget home = const RoleSelectionScreen();
    try {
      if (FirebaseAuth.instance.currentUser != null) {
        final user = await AuthService.getCurrentAppUser();
        if (user != null) {
          if (user.status != UserStatus.approved) {
            home = const PendingApprovalScreen();
          } else {
            switch (user.role) {
              case UserRole.admin:
                home = const AdminDashboard();
              case UserRole.teacher:
                home = TeacherDashboard(user: user);
              case UserRole.student:
                home = StudentDashboard(user: user);
            }
          }
        } else {
          // Signed in but profile missing — sign out for a clean state.
          await AuthService.signOut();
        }
      }
    } catch (_) {
      // Fall through to role selection on any error.
    }
    if (mounted) setState(() => _home = home);
  }

  @override
  Widget build(BuildContext context) {
    return _home ??
        const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
