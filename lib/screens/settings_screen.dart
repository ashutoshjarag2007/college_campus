import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:college_campus/services/biometric_service.dart';
import 'package:college_campus/services/language_service.dart';
import 'package:college_campus/services/session_service.dart';
import 'package:college_campus/services/settings_service.dart';
import 'package:college_campus/screens/security/login_history_screen.dart';
import 'package:college_campus/screens/student/widgets.dart'
    show AppColors;

/// Settings hub: theme, language, session timeout and account security
/// (biometric lock, login history, logout-all-devices).
class SettingsScreen extends StatefulWidget {
  final String userName;
  const SettingsScreen({super.key, required this.userName});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _settings = SettingsService.instance;
  final _language = LanguageService.instance;
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _checkBiometric();
  }

  Future<void> _checkBiometric() async {
    final ok = await BiometricService.instance.isAvailable();
    if (mounted) setState(() => _biometricAvailable = ok);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListenableBuilder(
        listenable: Listenable.merge([_settings, _language]),
        builder: (context, _) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _section('Appearance'),
              _themeTile(),
              const SizedBox(height: 16),
              _section('Language / भाषा / भाषा'),
              _languageTile(),
              const SizedBox(height: 16),
              _section('Session'),
              _timeoutTile(),
              const SizedBox(height: 16),
              _section('Security'),
              _biometricTile(),
              _navTile(
                icon: Icons.history,
                title: 'Login History',
                subtitle: 'View devices & sessions',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          LoginHistoryScreen(userName: widget.userName)),
                ),
              ),
              _navTile(
                icon: Icons.logout,
                title: 'Logout All Devices',
                subtitle: 'Terminate other active sessions',
                color: AppColors.absent,
                onTap: _logoutAllDevices,
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _section(String title) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 8),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: Colors.grey.shade600)),
      );

  Widget _themeTile() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Theme'),
            const SizedBox(height: 12),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                    value: ThemeMode.light,
                    label: Text('Light'),
                    icon: Icon(Icons.light_mode)),
                ButtonSegment(
                    value: ThemeMode.dark,
                    label: Text('Dark'),
                    icon: Icon(Icons.dark_mode)),
                ButtonSegment(
                    value: ThemeMode.system,
                    label: Text('System'),
                    icon: Icon(Icons.settings_suggest)),
              ],
              selected: {_settings.themeMode},
              onSelectionChanged: (s) => _settings.setThemeMode(s.first),
            ),
          ],
        ),
      ),
    );
  }

  Widget _languageTile() {
    return Card(
      child: Column(
        children: [
          for (final code in LanguageService.supportedCodes)
            ListTile(
              leading: Text(LanguageService.languageNames[code]!.$3,
                  style: const TextStyle(fontSize: 22)),
              title: Text(LanguageService.languageNames[code]!.$2),
              subtitle: Text(LanguageService.languageNames[code]!.$1),
              trailing: _language.code == code
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: () => _language.setLanguage(code),
            ),
        ],
      ),
    );
  }

  Widget _timeoutTile() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Session Timeout'),
            const SizedBox(height: 4),
            Text('Auto-logout after inactivity',
                style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final m in SettingsService.timeoutOptions)
                  ChoiceChip(
                    label: Text('$m min'),
                    selected: _settings.timeoutMinutes == m,
                    onSelected: (_) => _settings.setTimeoutMinutes(m),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _biometricTile() {
    return Card(
      child: SwitchListTile(
        secondary: const Icon(Icons.fingerprint),
        title: const Text('Biometric App Lock'),
        subtitle: Text(_biometricAvailable
            ? 'Require fingerprint/face to open the app'
            : 'Not available on this device'),
        value: _settings.biometricEnabled && _biometricAvailable,
        onChanged: !_biometricAvailable
            ? null
            : (v) async {
                if (v) {
                  final ok = await BiometricService.instance
                      .authenticate(reason: 'Enable biometric lock');
                  if (!ok) return;
                }
                await _settings.setBiometricEnabled(v);
              },
      ),
    );
  }

  Widget _navTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Color? color,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: color ?? AppColors.primary),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }

  Future<void> _logoutAllDevices() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Logout All Devices?'),
        content: const Text(
            'This will sign out all other active sessions. This device will stay logged in.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Terminate')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final count =
        await SessionService.instance.terminateOtherSessions(uid);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('$count session(s) terminated.')));
  }
}
