import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_service.dart';
import 'package:college_campus/screens/student/widgets.dart';

/// Attendance correction requests: submit + track status
/// (pending/approved/rejected) with teacher remarks.
class RequestsTab extends StatelessWidget {
  final AppUser user;
  const RequestsTab({super.key, required this.user});

  Color _statusColor(String s) => s == 'approved'
      ? AppColors.success
      : s == 'rejected'
          ? AppColors.absent
          : AppColors.pending;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      // Need subjects for the dropdown — derive from attendance records.
      stream: AttendanceService.recordsStream(studentUid: user.uid),
      builder: (context, recSnap) {
        final subjects = recSnap.hasData
            ? (recSnap.data!.docs
                    .map(AttendanceRecord.fromDoc)
                    .map((r) => r.subject)
                    .toSet()
                    .toList()
                  ..sort())
            : <String>[];

        return StreamBuilder(
          stream: AttendanceService.studentRequestsStream(user.uid),
          builder: (context, snap) {
            final requests = snap.hasData
                ? (snap.data!.docs
                        .map(AttendanceRequest.fromDoc)
                        .toList()
                      ..sort((a, b) =>
                          (b.createdAt ?? DateTime(0))
                              .compareTo(a.createdAt ?? DateTime(0))))
                : <AttendanceRequest>[];

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                FadeSlideIn(
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text('Attendance Correction Request',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium),
                          const SizedBox(height: 6),
                          Text(
                            'If your attendance was marked incorrectly, '
                            'submit a request. A teacher will review it — '
                            'records cannot be edited directly.',
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall,
                          ),
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: subjects.isEmpty
                                  ? null
                                  : () => _requestDialog(
                                      context, subjects),
                              icon: const Icon(Icons.add),
                              label: const Text('New Request'),
                            ),
                          ),
                          if (subjects.isEmpty && recSnap.hasData)
                            Padding(
                              padding:
                                  const EdgeInsets.only(top: 8),
                              child: Text(
                                'No subjects found yet — attendance '
                                'records appear after teachers mark them.',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Request History',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                if (!snap.hasData)
                  const Center(child: CircularProgressIndicator())
                else if (requests.isEmpty)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Center(
                        child: Text('No requests submitted yet.',
                            style: TextStyle(
                                color: Colors.grey.shade600)),
                      ),
                    ),
                  )
                else
                  ...requests.asMap().entries.map((e) {
                    final i = e.key;
                    final r = e.value;
                    final color = _statusColor(r.status);
                    return FadeSlideIn(
                      delay: Duration(
                          milliseconds: (i * 60).clamp(0, 400)),
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${r.date}'
                                      '${r.subject != null ? '  •  ${r.subject}' : ''}'
                                      '${r.lectureNo != null ? '  •  Lecture ${r.lectureNo}' : ''}',
                                      style: const TextStyle(
                                          fontWeight:
                                              FontWeight.bold),
                                    ),
                                  ),
                                  Container(
                                    padding:
                                        const EdgeInsets.symmetric(
                                            horizontal: 10,
                                            vertical: 4),
                                    decoration: BoxDecoration(
                                      color: color.withValues(
                                          alpha: 0.12),
                                      borderRadius:
                                          BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      r.status.toUpperCase(),
                                      style: TextStyle(
                                          fontSize: 11,
                                          fontWeight:
                                              FontWeight.bold,
                                          color: color),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text('Reason: ${r.reason}'),
                              if (r.teacherRemark != null &&
                                  r.teacherRemark!.isNotEmpty)
                                Padding(
                                  padding:
                                      const EdgeInsets.only(top: 6),
                                  child: Text(
                                    'Teacher remark: ${r.teacherRemark}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                            color:
                                                Colors.grey.shade700),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                const SizedBox(height: 24),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _requestDialog(
      BuildContext context, List<String> subjects) async {
    String? subject = subjects.isNotEmpty ? subjects.first : null;
    final lectureCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();
    DateTime date = DateTime.now();
    String fmt(DateTime d) =>
        '${d.year}-${d.month.toString().padLeft(2, '0')}-'
        '${d.day.toString().padLeft(2, '0')}';

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Correction Request'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: subject,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    border: OutlineInputBorder(),
                  ),
                  items: subjects
                      .map((s) =>
                          DropdownMenuItem(value: s, child: Text(s)))
                      .toList(),
                  onChanged: (v) => setD(() => subject = v),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () async {
                    final p = await showDatePicker(
                      context: ctx,
                      initialDate: date,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (p != null) setD(() => date = p);
                  },
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text('Date: ${fmt(date)}'),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: lectureCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Lecture number (optional)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: reasonCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Reason',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Submit'),
            ),
          ],
        ),
      ),
    );
    if (ok != true || reasonCtrl.text.trim().isEmpty) return;
    try {
      await AttendanceService.submitRequest(
        student: user,
        date: fmt(date),
        reason: reasonCtrl.text.trim(),
        subject: subject,
        lectureNo: lectureCtrl.text.trim().isEmpty
            ? null
            : lectureCtrl.text.trim(),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}
