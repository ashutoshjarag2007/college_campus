import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:college_campus/firebase_options.dart';
import 'package:college_campus/l10n/app_localizations.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/services/auth_service.dart';
import 'package:college_campus/services/biometric_service.dart';
import 'package:college_campus/services/language_service.dart';
import 'package:college_campus/services/push_service.dart';
import 'package:college_campus/services/session_service.dart';
import 'package:college_campus/services/settings_service.dart';
import 'package:college_campus/screens/role_selection_screen.dart';
import 'package:college_campus/screens/student_dashboard.dart';
import 'package:college_campus/screens/teacher_dashboard.dart';
import 'package:college_campus/screens/admin_dashboard.dart';
import 'package:college_campus/screens/pending_approval_screen.dart';
import 'package:college_campus/widgets/role_guard.dart';
import 'package:college_campus/widgets/session_guard.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await SettingsService.instance.load();
  await LanguageService.instance.load();
  // ignore: unawaited_futures
  PushService.instance.init();
  runApp(const CollegeConnectApp());
}

class CollegeConnectApp extends StatelessWidget {
  const CollegeConnectApp({super.key});

  ThemeData _theme(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    return ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFF2563EB),
        brightness: brightness,
      ),
      useMaterial3: true,
      scaffoldBackgroundColor:
          dark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        backgroundColor:
            dark ? const Color(0xFF0F172A) : const Color(0xFF1A3C8F),
        foregroundColor: Colors.white,
      ),
      cardTheme: CardThemeData(
        elevation: dark ? 0 : 1.5,
        color: dark ? const Color(0xFF1E293B) : Colors.white,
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
        fillColor: dark ? const Color(0xFF1E293B) : Colors.white,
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
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
          [SettingsService.instance, LanguageService.instance]),
      builder: (context, _) {
        return MaterialApp(
          title: 'College Connect',
          debugShowCheckedModeBanner: false,
          theme: _theme(Brightness.light),
          darkTheme: _theme(Brightness.dark),
          themeMode: SettingsService.instance.themeMode,
          locale: LanguageService.instance.locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: SessionGuard(child: const _RootGate()),
        );
      },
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
  StreamSubscription<User?>? _authSub;

  @override
  void initState() {
    super.initState();
    _resolve();
    // If the session ends or expires while a dashboard is open
    // (logout, token revocation, password change), drop back to the
    // role/login screen instead of leaving a stale dashboard up.
    _authSub = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (!mounted || user != null) return;
      if (_home is RoleSelectionScreen) return;
      setState(() => _home = const RoleSelectionScreen());
    });
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  Future<void> _resolve() async {
    Widget home = const RoleSelectionScreen();
    try {
      if (FirebaseAuth.instance.currentUser != null) {
        final user = await AuthService.getCurrentAppUser();
        if (user != null) {
          await LanguageService.instance
              .applyUserPreference(user.preferredLanguage);
          if (user.status != UserStatus.approved) {
            home = const PendingApprovalScreen();
          } else {
            // Restored session: open a fresh session record + token.
            try {
              await SessionService.instance.startSession(user.uid);
              // ignore: unawaited_futures
              PushService.instance.registerForUser(user.uid);
            } catch (_) {}
            home = _dashboardFor(user);
            if (SettingsService.instance.biometricEnabled &&
                await BiometricService.instance.isAvailable()) {
              home = _BiometricLock(child: home);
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

  Widget _dashboardFor(AppUser user) {
    final Widget page;
    switch (user.role) {
      case UserRole.admin:
        page = const AdminDashboard();
      case UserRole.teacher:
        page = TeacherDashboard(user: user);
      case UserRole.student:
        page = StudentDashboard(user: user);
    }
    return RoleGuard(expectedRole: user.role, child: page);
  }

  @override
  Widget build(BuildContext context) {
    return _home ??
        const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}

/// Full-screen biometric gate shown on app reopen when the user has
/// enabled biometric app lock. Falls back to password sign-in.
class _BiometricLock extends StatefulWidget {
  final Widget child;
  const _BiometricLock({required this.child});

  @override
  State<_BiometricLock> createState() => _BiometricLockState();
}

class _BiometricLockState extends State<_BiometricLock> {
  bool _unlocked = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _prompt();
  }

  Future<void> _prompt() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final ok = await BiometricService.instance
        .authenticate(reason: 'Unlock College Connect');
    if (!mounted) return;
    setState(() {
      _busy = false;
      _unlocked = ok;
      _error = ok ? null : 'Authentication failed or cancelled.';
    });
  }

  Future<void> _usePassword() async {
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_unlocked) return widget.child;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.fingerprint,
                  size: 88, color: Color(0xFF2563EB)),
              const SizedBox(height: 16),
              Text('Locked',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                _error ??
                    'Authenticate to continue to College Connect.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _busy ? null : _prompt,
                icon: const Icon(Icons.lock_open),
                label: const Text('Unlock'),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: _usePassword,
                child: const Text('Use password instead'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
