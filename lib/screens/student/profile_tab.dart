import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/services/auth_service.dart';
import 'package:college_campus/screens/student/widgets.dart';

/// Student profile: view details, edit permitted fields
/// (name, mobile). Attendance records are never editable here.
class ProfileTab extends StatefulWidget {
  final AppUser user;
  const ProfileTab({super.key, required this.user});

  @override
  State<ProfileTab> createState() => _ProfileTabState();
}

class _ProfileTabState extends State<ProfileTab> {
  late AppUser _user = widget.user;
  bool _saving = false;

  String get _academicYear {
    final now = DateTime.now();
    final start = now.month >= 6 ? now.year : now.year - 1;
    return '$start-${(start + 1) % 100}';
  }

  Future<void> _editProfile() async {
    final nameCtrl = TextEditingController(text: _user.name);
    final mobileCtrl = TextEditingController(text: _user.mobile ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Full Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: mobileCtrl,
              decoration: const InputDecoration(
                labelText: 'Mobile Number',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.phone,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    setState(() => _saving = true);
    try {
      await AuthService.updateProfile(
        uid: _user.uid,
        name: nameCtrl.text.trim().isEmpty ? null : nameCtrl.text,
        mobile: mobileCtrl.text.trim(),
      );
      // Refresh local copy so the UI reflects saved values.
      final fresh = await AuthService.getCurrentAppUser();
      if (fresh != null && mounted) {
        setState(() => _user = fresh);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        FadeSlideIn(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: AppColors.primary
                        .withValues(alpha: 0.1),
                    child: Text(
                      _user.name.isNotEmpty
                          ? _user.name[0].toUpperCase()
                          : '?',
                      style: const TextStyle(
                          fontSize: 34,
                          color: AppColors.primary,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(_user.name,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.success.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _user.status.name.toUpperCase(),
                      style: const TextStyle(
                          color: AppColors.success,
                          fontSize: 11,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: _saving ? null : _editProfile,
                      icon: _saving
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2))
                          : const Icon(Icons.edit_outlined),
                      label: const Text('Edit Name / Mobile'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          delay: const Duration(milliseconds: 100),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                children: [
                  _row(context, Icons.email_outlined, 'Email',
                      _user.email),
                  _row(context, Icons.phone_outlined, 'Mobile',
                      _user.mobile?.isNotEmpty == true
                          ? _user.mobile!
                          : 'Not set'),
                  _row(context, Icons.badge_outlined, 'Roll Number',
                      _user.rollNo ?? '-'),
                  _row(context, Icons.domain_outlined, 'Department',
                      _user.department),
                  _row(context, Icons.class_outlined, 'Year',
                      _user.year ?? '-'),
                  _row(context, Icons.groups_outlined, 'Division',
                      _user.division ?? '-'),
                  _row(context, Icons.calendar_month_outlined,
                      'Academic Year', _academicYear),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        FadeSlideIn(
          delay: const Duration(milliseconds: 180),
          child: Card(
            color: Colors.blue.shade50,
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.lock_outline,
                      color: AppColors.primary, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Attendance records are marked by your teachers '
                      'and cannot be edited here. Use Requests to '
                      'correct mistakes.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _row(
      BuildContext context, IconData icon, String label, String value) {
    return ListTile(
      dense: true,
      leading: Icon(icon, size: 20, color: Colors.grey.shade600),
      title: Text(label,
          style: Theme.of(context)
              .textTheme
              .bodySmall
              ?.copyWith(color: Colors.grey.shade600)),
      subtitle: Text(value,
          style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }
}
