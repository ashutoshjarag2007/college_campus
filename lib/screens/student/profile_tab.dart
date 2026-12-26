import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/services/auth_service.dart';
import 'package:college_campus/services/profile_photo_service.dart';
import 'package:college_campus/screens/settings_screen.dart';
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

  bool _uploadingPhoto = false;

  Future<void> _changePhoto() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Update Profile Photo',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
            if (!kIsWeb)
              ListTile(
                leading: const Icon(Icons.photo_camera_outlined),
                title: const Text('Take Photo'),
                onTap: () => Navigator.pop(ctx, 'camera'),
              ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose From Gallery'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline,
                  color: Colors.red),
              title: const Text('Remove Current Photo',
                  style: TextStyle(color: Colors.red)),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(ctx),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;

    if (choice == 'remove') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Remove Photo?'),
          content: const Text(
              'Your profile photo will be removed.'),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Remove')),
          ],
        ),
      );
      if (ok != true) return;
      setState(() => _uploadingPhoto = true);
      try {
        await ProfilePhotoService.instance.deleteRemote(_user.uid);
        await AuthService.updateOwnFields(
            _user.uid, {'photoUrl': FieldValue.delete()});
        _toast('Photo removed.');
      } catch (e) {
        _toast('Failed: $e');
      } finally {
        if (mounted) setState(() => _uploadingPhoto = false);
      }
      return;
    }

    // Pick → compress → upload with progress.
    setState(() => _uploadingPhoto = true);
    try {
      final raw = await ProfilePhotoService.instance
          .pickImage(camera: choice == 'camera');
      if (raw == null) return; // user cancelled picker
      final compressed = ProfilePhotoService.instance.compress(raw);
      if (compressed == null) {
        _toast('Could not read that image. Try JPG/PNG.');
        return;
      }
      if (!mounted) return;
      // ignore: use_build_context_synchronously
      final url = await _uploadWithProgress(compressed);
      if (url == null) return;
      await AuthService.updateOwnFields(
          _user.uid, {'photoUrl': url});
      _toast('Profile photo updated.');
    } catch (e) {
      _toast('Upload failed: $e');
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  /// Shows a progress dialog while uploading; returns the URL or null.
  Future<String?> _uploadWithProgress(Uint8List bytes) async {
    String? result;
    Object? error;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 12),
            Text('Uploading photo…'),
          ],
        ),
      ),
    );
    try {
      result = await ProfilePhotoService.instance
          .upload(uid: _user.uid, bytes: bytes);
    } catch (e) {
      error = e;
    }
    if (mounted) Navigator.of(context).pop();
    if (error != null) throw error;
    return result;
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(msg)));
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
                  // Avatar with live photoUrl + camera badge
                  StreamBuilder<DocumentSnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(_user.uid)
                        .snapshots(),
                    builder: (context, snap) {
                      String? photoUrl;
                      if (snap.hasData) {
                        final d = snap.data!.data();
                        if (d is Map) {
                          photoUrl = d['photoUrl'] as String?;
                        }
                      } else {
                        photoUrl = _user.photoUrl;
                      }
                      final hasPhoto =
                          photoUrl != null && photoUrl.isNotEmpty;
                      return Stack(
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundColor: AppColors.primary
                                .withValues(alpha: 0.1),
                            backgroundImage: hasPhoto
                                ? NetworkImage(photoUrl)
                                : null,
                            child: !hasPhoto
                                ? Text(
                                    _user.name.isNotEmpty
                                        ? _user.name[0].toUpperCase()
                                        : '?',
                                    style: const TextStyle(
                                        fontSize: 34,
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold),
                                  )
                                : null,
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: _uploadingPhoto
                                ? const SizedBox(
                                    width: 30,
                                    height: 30,
                                    child: CircularProgressIndicator(
                                        strokeWidth: 2))
                                : GestureDetector(
                                    onTap: _changePhoto,
                                    child: Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: AppColors.primary,
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                            color: Colors.white,
                                            width: 2),
                                      ),
                                      child: const Icon(
                                          Icons.camera_alt,
                                          size: 15,
                                          color: Colors.white),
                                    ),
                                  ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _uploadingPhoto ? null : _changePhoto,
                    icon: const Icon(Icons.photo_camera_outlined,
                        size: 18),
                    label: const Text('Change Profile Photo'),
                  ),
                  const SizedBox(height: 4),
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
        const SizedBox(height: 16),
        FadeSlideIn(
          delay: const Duration(milliseconds: 220),
          child: Card(
            child: ListTile(
              leading: const Icon(Icons.settings_outlined,
                  color: AppColors.primary),
              title: const Text('Settings'),
              subtitle: const Text(
                  'Theme, language, session & security'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      SettingsScreen(userName: _user.name),
                ),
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
