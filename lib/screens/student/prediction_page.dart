import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_analytics.dart';
import 'package:college_campus/services/attendance_service.dart';
import 'package:college_campus/screens/student/widgets.dart';

/// Attendance prediction: how many upcoming lectures are needed to
/// reach / maintain the required percentage, per subject and overall.
/// Estimates only — based on current records.
class PredictionPage extends StatelessWidget {
  final AppUser user;
  const PredictionPage({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Prediction')),
      body: StreamBuilder(
        stream:
            AttendanceService.recordsStream(studentUid: user.uid),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final records = snap.data!.docs
              .map(AttendanceRecord.fromDoc)
              .toList();
          if (records.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text('No attendance records yet.',
                    style: TextStyle(color: Colors.grey.shade600)),
              ),
            );
          }
          final stats =
              AttendanceStats.of(records.map((r) => r.status));
          final overall = AttendanceAnalytics.predict(
              present: stats.present + stats.late, total: stats.total);
          final bySubject =
              AttendanceAnalytics.subjectStats(records);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _overallCard(context, overall),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text('Subject-wise Estimates',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              for (final e in bySubject.entries)
                _subjectCard(context, e.key, e.value),
              const SizedBox(height: 8),
              Card(
                color: Colors.blue.shade50,
                child: const Padding(
                  padding: EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: AppColors.primary, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Estimates are based on current records only '
                          'and do not predict actual future attendance.',
                          style: TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          );
        },
      ),
    );
  }

  Widget _overallCard(
      BuildContext context, AttendancePrediction p) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text('Overall Attendance',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            CountUpText(
              value: p.percent,
              decimals: 1,
              suffix: '%',
              style: TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.bold,
                color: pctColor(p.percent),
              ),
            ),
            const SizedBox(height: 12),
            _predRow('Lectures attended', '${p.present} / ${p.total}'),
            _predRow('Required attendance',
                '${p.required.toStringAsFixed(0)}%'),
            _predRow(
              p.lecturesNeeded > 0
                  ? 'Lectures needed to reach ${p.required.toStringAsFixed(0)}%'
                  : 'Target maintained',
              p.lecturesNeeded > 0 ? '${p.lecturesNeeded}' : '—',
              highlight: p.lecturesNeeded > 0,
            ),
            _predRow(
              'Lectures you can still miss',
              p.maxMissable == null ? '—' : '${p.maxMissable}',
            ),
          ],
        ),
      ),
    );
  }

  Widget _subjectCard(
      BuildContext context, String subject, AttendanceStats s) {
    final p = AttendanceAnalytics.predict(
        present: s.present + s.late, total: s.total);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(subject,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                      overflow: TextOverflow.ellipsis),
                ),
                Text('${p.percent.toStringAsFixed(0)}%',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: pctColor(p.percent))),
              ],
            ),
            const SizedBox(height: 6),
            AnimatedPercentBar(percent: p.percent, height: 7),
            const SizedBox(height: 8),
            Text(
              p.lecturesNeeded > 0
                  ? 'Attend $p.lecturesNeeded more consecutive '
                      'lecture${p.lecturesNeeded == 1 ? '' : 's'} to reach '
                      '${p.required.toStringAsFixed(0)}%.'
                  : p.maxMissable != null && p.maxMissable! > 0
                      ? 'You can miss up to ${p.maxMissable} more '
                          'lecture${p.maxMissable == 1 ? '' : 's'} '
                          'before dropping below ${p.required.toStringAsFixed(0)}%.'
                      : 'Already below target — attend all upcoming '
                          'lectures to recover.',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ],
        ),
      ),
    );
  }

  Widget _predRow(String label, String value, {bool highlight = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(label,
                style: TextStyle(
                    fontSize: 13, color: Colors.grey.shade700)),
          ),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: highlight
                      ? AppColors.absent
                      : AppColors.primary)),
        ],
      ),
    );
  }
}
