import 'package:flutter/material.dart';
import 'package:college_campus/l10n/app_localizations.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/services/auth_service.dart';
import 'package:college_campus/screens/register_screen.dart';
import 'package:college_campus/screens/student_dashboard.dart';
import 'package:college_campus/screens/teacher_dashboard.dart';
import 'package:college_campus/screens/admin_dashboard.dart';
import 'package:college_campus/screens/pending_approval_screen.dart';
import 'package:college_campus/screens/role_selection_screen.dart'
    show kCollegeName;
import 'package:college_campus/widgets/role_guard.dart';

class LoginScreen extends StatefulWidget {
  final UserRole role;
  const LoginScreen({super.key, required this.role});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  String _roleName(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (widget.role) {
      UserRole.admin => l10n.admin,
      UserRole.teacher => l10n.teacher,
      UserRole.student => l10n.student,
    };
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final user = await AuthService.signIn(_emailCtrl.text, _passCtrl.text);
      if (!mounted) return;
      if (user.role != widget.role) {
        await AuthService.signOut();
        if (!mounted) return;
        _toast(AppLocalizations.of(context)
            .notRegisteredAs(_roleName(context).toLowerCase()));
        return;
      }
      if (user.status != UserStatus.approved) {
        // Stay signed in and wait on a realtime status screen — the
        // dashboard opens automatically once an admin approves.
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const PendingApprovalScreen()),
          (_) => false,
        );
        return;
      }
      _openDashboard(user);
    } catch (e) {
      if (!mounted) return;
      _toast(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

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

  void _toast(String msg) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canRegister = widget.role != UserRole.admin;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.roleLogin(_roleName(context)))),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 8),
                  Center(
                    child: Column(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: Theme.of(context)
                                .colorScheme
                                .primary
                                .withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.school,
                              size: 34,
                              color: Theme.of(context).colorScheme.primary),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          kCollegeName,
                          textAlign: TextAlign.center,
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall
                              ?.copyWith(
                                color: Colors.grey.shade700,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: l10n.email,
                      prefixIcon: const Icon(Icons.email_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? l10n.enterEmail : null,
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _passCtrl,
                    obscureText: _obscure,
                    decoration: InputDecoration(
                      labelText: l10n.password,
                      prefixIcon: const Icon(Icons.lock_outline),
                      border: const OutlineInputBorder(),
                      suffixIcon: IconButton(
                        icon: Icon(_obscure
                            ? Icons.visibility_off
                            : Icons.visibility),
                        onPressed: () =>
                            setState(() => _obscure = !_obscure),
                      ),
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? l10n.enterPassword : null,
                  ),
                  const SizedBox(height: 24),
                  FilledButton(
                    onPressed: _loading ? null : _login,
                    child: _loading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(l10n.login),
                  ),
                  if (canRegister) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                RegisterScreen(role: widget.role)),
                      ),
                      child: Text(l10n.newUserRegister(
                          _roleName(context).toLowerCase())),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
