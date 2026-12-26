import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/services/auth_service.dart';
import 'package:college_campus/screens/attendance/reports_screen.dart';
import 'package:college_campus/widgets/logout_dialog.dart';
import 'package:college_campus/screens/settings_screen.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Admin Dashboard'),
          bottom: const TabBar(tabs: [
            Tab(text: 'Overview'),
            Tab(text: 'Teacher Requests'),
          ]),
          actions: [
            IconButton(
              icon: const Icon(Icons.summarize_outlined),
              tooltip: 'Attendance Reports',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const AttendanceReportsScreen(adminMode: true),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.settings_outlined),
              tooltip: 'Settings',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const SettingsScreen(userName: 'Admin'),
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () =>
                  LogoutConfirmationDialog.confirmAndLogout(context),
            ),
          ],
        ),
        body: TabBarView(children: [
          const _OverviewTab(),
          _PendingList(role: UserRole.teacher),
        ]),
      ),
    );
  }
}

class _PendingList extends StatelessWidget {
  final UserRole role;
  const _PendingList({required this.role});

  @override
  Widget build(BuildContext context) {
    final query = FirebaseFirestore.instance
        .collection('users')
        .where('role', isEqualTo: role.name)
        .where('status', isEqualTo: UserStatus.pending.name)
        .snapshots();

    return StreamBuilder<QuerySnapshot>(
      stream: query,
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snap.data!.docs;
        if (docs.isEmpty) {
          return Center(
              child: Text('No pending ${role.name} requests.'));
        }
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (context, i) {
            final d = docs[i];
            final u = AppUser.fromDoc(d);
            return Card(
              margin:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              child: ListTile(
                leading: CircleAvatar(
                  child: Icon(
                      role == UserRole.teacher
                          ? Icons.co_present
                          : Icons.person,
                      color: Colors.white),
                ),
                title: Text(u.name),
                subtitle: Text(
                    '${u.email}\n${role == UserRole.teacher ? '${u.teacherType == TeacherType.classTeacher ? 'Class Teacher${u.subject != null ? ' - ${u.subject}' : ''}' : 'Subject Teacher - ${u.subject ?? '-'}'} | ' : ''}'
                    '${u.year ?? '-'} - ${u.divisions.isNotEmpty ? 'Divisions ${u.divisions.join(', ')}' : 'Division ${u.division ?? '-'}'}'
                    '${u.rollNo != null ? ' | Roll: ${u.rollNo}' : ''}'),
                isThreeLine: true,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.check_circle,
                          color: Colors.green),
                      tooltip: 'Approve',
                      onPressed: () => _setStatus(
                          context, d.id, UserStatus.approved),
                    ),
                    IconButton(
                      icon: const Icon(Icons.cancel, color: Colors.red),
                      tooltip: 'Reject',
                      onPressed: () => _setStatus(
                          context, d.id, UserStatus.rejected),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _setStatus(
      BuildContext context, String uid, UserStatus status) async {
    try {
      await AuthService.setStatus(uid, status);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}

/// Live overview: user counts by role and approval status,
/// streamed from the `users` collection.
class _OverviewTab extends StatelessWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        var pendingTeachers = 0, pendingStudents = 0;
        var approvedTeachers = 0, approvedStudents = 0, admins = 0;
        for (final d in snap.data!.docs) {
          final data = d.data() as Map<String, dynamic>;
          final role = data['role'];
          final status = data['status'];
          if (role == UserRole.admin.name) {
            admins++;
          } else if (role == UserRole.teacher.name) {
            if (status == UserStatus.approved.name) {
              approvedTeachers++;
            } else if (status == UserStatus.pending.name) {
              pendingTeachers++;
            }
          } else if (role == UserRole.student.name) {
            if (status == UserStatus.approved.name) {
              approvedStudents++;
            } else if (status == UserStatus.pending.name) {
              pendingStudents++;
            }
          }
        }
        return GridView.count(
          crossAxisCount: MediaQuery.of(context).size.width > 700 ? 3 : 2,
          padding: const EdgeInsets.all(16),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.6,
          children: [
            _stat('Pending Teachers', pendingTeachers, Colors.orange),
            _stat('Pending Students', pendingStudents, Colors.orange),
            _stat('Approved Teachers', approvedTeachers, Colors.blue),
            _stat('Approved Students', approvedStudents, Colors.green),
            _stat('Admins', admins, Colors.red),
            _stat('Total Users', snap.data!.docs.length, Colors.indigo),
          ],
        );
      },
    );
  }

  Widget _stat(String label, int value, Color color) {
    return Builder(
      builder: (context) => Card(
        color: color.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('$value',
                  style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: color)),
              const SizedBox(height: 4),
              Text(label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium),
            ],
          ),
        ),
      ),
    );
  }
}
