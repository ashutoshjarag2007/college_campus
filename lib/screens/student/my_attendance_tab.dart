import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_service.dart';
import 'package:college_campus/screens/student/widgets.dart';
import 'package:college_campus/screens/student/history_page.dart';

/// Subject-wise attendance cards; tap opens filtered history.
class MyAttendanceTab extends StatelessWidget {
  final AppUser user;
  const MyAttendanceTab({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: AttendanceService.recordsStream(studentUid: user.uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }
        if (!snap.hasData) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: List.generate(
              4,
              (_) => const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: ShimmerBox(height: 130),
              ),
            ),
          );
        }
        final records = snap.data!.docs
            .map(AttendanceRecord.fromDoc)
            .toList();

        // Group by subject
        final bySubject = <String, List<AttendanceRecord>>{};
        for (final r in records) {
          bySubject.putIfAbsent(r.subject, () => []).add(r);
        }
        final subjects = bySubject.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key));

        if (subjects.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'No attendance records yet.\nOnce your teachers mark '
                'attendance, subject-wise reports appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text('Subject-wise Attendance',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            ...subjects.asMap().entries.map((e) {
              final i = e.key;
              final entry = e.value;
              final recs = entry.value;
              final stats =
                  AttendanceStats.of(recs.map((r) => r.status));
              final pct = stats.percentage;
              final color = pctColor(pct);
              // Most recent teacher for this subject
              final sorted = [...recs]
                ..sort((a, b) => b.date.compareTo(a.date));
              final teacher = sorted.first.teacherName;

              return FadeSlideIn(
                delay: Duration(
                    milliseconds: (i * 70).clamp(0, 500)),
                child: Pressable(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => HistoryPage(
                          user: user, subject: entry.key),
                    ),
                  ),
                  child: Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      color.withValues(alpha: 0.2),
                                      color.withValues(alpha: 0.05),
                                    ],
                                  ),
                                  borderRadius:
                                      BorderRadius.circular(14),
                                ),
                                child: Icon(
                                  Icons.menu_book_outlined,
                                  color: color,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(entry.key,
                                        style: const TextStyle(
                                            fontWeight:
                                                FontWeight.bold,
                                            fontSize: 16)),
                                    Text(teacher,
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodySmall),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: color
                                      .withValues(alpha: 0.12),
                                  borderRadius:
                                      BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${pct.toStringAsFixed(0)}%',
                                  style: TextStyle(
                                      color: color,
                                      fontWeight:
                                          FontWeight.bold),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          AnimatedPercentBar(percent: pct),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              _count('Lectures', stats.total),
                              _count('Present',
                                  stats.present + stats.late,
                                  color: AppColors.success),
                              _count('Absent', stats.absent,
                                  color: AppColors.absent),
                              if (stats.late > 0)
                                _count('Late', stats.late,
                                    color: AppColors.pending),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 12),
            Center(
              child: Text('Tap a subject for detailed history',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: Colors.grey.shade600)),
            ),
          ],
        );
      },
    );
  }

  Widget _count(String label, int value, {Color? color}) {
    return Expanded(
      child: Column(
        children: [
          Text('$value',
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: color)),
          Text(label,
              style: const TextStyle(fontSize: 11),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
