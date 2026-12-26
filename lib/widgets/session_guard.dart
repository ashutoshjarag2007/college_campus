import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:college_campus/services/auth_service.dart';
import 'package:college_campus/services/session_service.dart';
import 'package:college_campus/services/settings_service.dart';
import 'package:college_campus/screens/role_selection_screen.dart';
import 'package:college_campus/screens/student/widgets.dart'
    show AppColors;

/// Wraps the authenticated app area. Tracks user inactivity, shows a
/// warning dialog with countdown before auto-logout, pauses while the
/// app is backgrounded, and periodically checks whether this device's
/// session was revoked ("logout all devices").
class SessionGuard extends StatefulWidget {
  final Widget child;
  const SessionGuard({super.key, required this.child});

  @override
  State<SessionGuard> createState() => _SessionGuardState();
}

class _SessionGuardState extends State<SessionGuard>
    with WidgetsBindingObserver {
  Timer? _tick;
  Timer? _revokePoll;
  DateTime _lastActive = DateTime.now();
  bool _warningShown = false;
  bool _handling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick = Timer.periodic(const Duration(seconds: 1), (_) => _check());
    _revokePoll =
        Timer.periodic(const Duration(seconds: 30), (_) => _checkRevoked());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _tick?.cancel();
    _revokePoll?.cancel();
    super.dispose();
  }

  void _poke() => _lastActive = DateTime.now();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      // Freeze: don't count background time as inactivity.
      _lastActive = DateTime.now().add(
          Duration(minutes: SettingsService.instance.timeoutMinutes));
    } else if (state == AppLifecycleState.resumed) {
      _poke();
      _warningShown = false;
    }
  }

  void _check() {
    if (_handling || _warningShown) return;
    if (FirebaseAuth.instance.currentUser == null) return;
    final timeout =
        Duration(minutes: SettingsService.instance.timeoutMinutes);
    final idle = DateTime.now().difference(_lastActive);
    // Warn during the last 60s (or last 20% for short timeouts).
    final warnWindow = timeout.inSeconds > 300
        ? const Duration(seconds: 60)
        : Duration(seconds: (timeout.inSeconds * 0.2).round());
    if (idle >= timeout - warnWindow && idle < timeout) {
      _warningShown = true;
      _showWarning(timeout - idle);
    } else if (idle >= timeout) {
      _forceLogout();
    }
  }

  Future<void> _checkRevoked() async {
    if (_handling || FirebaseAuth.instance.currentUser == null) return;
    final revoked = await SessionService.instance
        .isCurrentSessionRevoked(FirebaseAuth.instance.currentUser!.uid);
    if (revoked && mounted) _forceLogout();
  }

  Future<void> _forceLogout() async {
    if (_handling) return;
    _handling = true;
    _tick?.cancel();
    await SessionService.instance.endSession();
    await AuthService.signOut();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
      (_) => false,
    );
  }

  void _showWarning(Duration remaining) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _SessionWarningDialog(
        initialRemaining: remaining,
        timeout: Duration(
            minutes: SettingsService.instance.timeoutMinutes),
        onContinue: () {
          Navigator.of(ctx).pop();
          _warningShown = false;
          _poke();
        },
        onLogout: () {
          Navigator.of(ctx).pop();
          _forceLogout();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _poke(),
      onPointerMove: (_) => _poke(),
      child: widget.child,
    );
  }
}

class _SessionWarningDialog extends StatefulWidget {
  final Duration initialRemaining;
  final Duration timeout;
  final VoidCallback onContinue;
  final VoidCallback onLogout;

  const _SessionWarningDialog({
    required this.initialRemaining,
    required this.timeout,
    required this.onContinue,
    required this.onLogout,
  });

  @override
  State<_SessionWarningDialog> createState() =>
      _SessionWarningDialogState();
}

class _SessionWarningDialogState extends State<_SessionWarningDialog> {
  late Duration _remaining;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remaining = widget.initialRemaining;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _remaining -= const Duration(seconds: 1));
      if (_remaining <= Duration.zero) widget.onLogout();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final secs = _remaining.inSeconds.clamp(0, 1 << 30);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(Icons.timer_outlined, color: AppColors.primary),
          SizedBox(width: 8),
          Expanded(
            child: Text('Session Expiring Soon!',
                style: TextStyle(fontSize: 18)),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Your session is about to expire due to inactivity. '
            'Would you like to continue?',
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Text(
            '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppColors.primary,
            ),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.spaceEvenly,
      actions: [
        TextButton(
          onPressed: widget.onContinue,
          child: const Text('Continue Session'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.absent),
          onPressed: widget.onLogout,
          child: const Text('Logout'),
        ),
      ],
    );
  }
}
