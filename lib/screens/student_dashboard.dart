import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/screens/student/student_shell.dart';

/// Student entry point — hosts the tabbed attendance dashboard
/// (bottom nav on mobile, sidebar on desktop/web).
class StudentDashboard extends StatelessWidget {
  final AppUser user;
  const StudentDashboard({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return StudentShell(user: user);
  }
}
