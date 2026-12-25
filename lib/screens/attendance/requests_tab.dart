import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_service.dart';

/// Teacher view of student attendance requests with
/// Pending / Approved / Rejected filters and accept/reject
/// actions including an optional remark.
class AttendanceRequestsTab extends StatefulWidget {
  final AppUser teacher;
  const AttendanceRequestsTab({super.key, required this.teacher});

  @override
  State<AttendanceRequestsTab> createState() =>
      _AttendanceRequestsTabState();
}

class _AttendanceRequestsTabState extends State<AttendanceRequestsTab> {
  String _filter = 'pending';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: SegmentedButton<String>(
            segments: const [
              ButtonSegment(value: 'pending', label: Text('Pending')),
              ButtonSegment(value: 'approved', label: Text('Approved')),
              ButtonSegment(value: 'rejected', label: Text('Rejected')),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
        ),
        Expanded(
          child: StreamBuilder(
            stream: AttendanceService.teacherRequestsStream(widget.teacher),
            builder: (context, snap) {
              if (snap.hasError) {
                return Center(child: Text('Error: ${snap.error}'));
              }
              if (!snap.hasData) {
                return const Center(child: CircularProgressIndicator());
              }
              final requests = snap.data!.docs
                  .map(AttendanceRequest.fromDoc)
                  .where((r) => r.status == _filter)
                  .toList()
                ..sort((a, b) => (b.createdAt ?? DateTime(0))
                    .compareTo(a.createdAt ?? DateTime(0)));

              if (requests.isEmpty) {
                return Center(
                    child: Text('No $_filter requests.'));
              }
              return ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: requests.length,
                itemBuilder: (context, i) =>
                    _requestCard(requests[i]),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _requestCard(AttendanceRequest r) {
    final pending = r.status == 'pending';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(r.studentName,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold)),
                ),
                Chip(
                  label: Text(r.status),
                  backgroundColor: pending
                      ? Colors.orange.shade100
                      : r.status == 'approved'
                          ? Colors.green.shade100
                          : Colors.red.shade100,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Roll: ${r.rollNo.isEmpty ? '-' : r.rollNo}  |  '
              '${r.year} - Division ${r.division}  |  ${r.date}'
              '${r.subject != null ? '  |  ${r.subject}' : ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            Text('Reason: ${r.reason}'),
            if (r.teacherRemark != null && r.teacherRemark!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('Remark: ${r.teacherRemark}',
                    style: Theme.of(context).textTheme.bodySmall),
              ),
            if (pending)
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () =>
                        _respond(r, approved: false),
                    icon: const Icon(Icons.cancel,
                        color: Colors.red, size: 18),
                    label: const Text('Reject'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: () => _respond(r, approved: true),
                    icon: const Icon(Icons.check, size: 18),
                    label: const Text('Accept'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _respond(AttendanceRequest r,
      {required bool approved}) async {
    final remarkCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approved ? 'Accept Request' : 'Reject Request'),
        content: TextField(
          controller: remarkCtrl,
          decoration: const InputDecoration(
            labelText: 'Remark (optional)',
            border: OutlineInputBorder(),
          ),
          maxLines: 2,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(approved ? 'Accept' : 'Reject'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await AttendanceService.setRequestStatus(
        request: r,
        status: approved ? 'approved' : 'rejected',
        teacher: widget.teacher,
        remark: remarkCtrl.text.trim().isEmpty
            ? null
            : remarkCtrl.text.trim(),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    }
  }
}
