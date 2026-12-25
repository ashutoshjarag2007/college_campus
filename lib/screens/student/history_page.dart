import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_service.dart';
import 'package:college_campus/screens/student/widgets.dart';

/// Date-wise attendance history with month/status/search filters.
class HistoryPage extends StatefulWidget {
  final AppUser user;
  final String? subject;
  const HistoryPage({super.key, required this.user, this.subject});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  String? _month; // 'yyyy-MM' or null = all
  String _statusFilter = 'all'; // all | present | absent | late
  String _sort = 'newest'; // newest | oldest | subject
  final _searchCtrl = TextEditingController();

  Color _statusColor(String s) => s == 'present'
      ? AppColors.success
      : s == 'absent'
          ? AppColors.absent
          : AppColors.pending;

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<AttendanceRecord> _filtered(List<AttendanceRecord> all) {
    var list = all.where((r) {
      if (widget.subject != null && r.subject != widget.subject) {
        return false;
      }
      if (_month != null && !r.date.startsWith(_month!)) return false;
      if (_statusFilter != 'all' && r.status != _statusFilter) {
        return false;
      }
      final q = _searchCtrl.text.trim().toLowerCase();
      if (q.isNotEmpty &&
          !r.subject.toLowerCase().contains(q) &&
          !r.teacherName.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case 'oldest':
        list.sort((a, b) => a.date.compareTo(b.date));
      case 'subject':
        list.sort((a, b) => a.subject.compareTo(b.subject));
      default:
        list.sort((a, b) => b.date.compareTo(a.date));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(widget.subject ?? 'Attendance History'),
      ),
      body: StreamBuilder(
        stream:
            AttendanceService.recordsStream(studentUid: widget.user.uid),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }
          if (!snap.hasData) {
            return ListView(
              padding: const EdgeInsets.all(16),
              children: const [
                ShimmerBox(height: 90),
                SizedBox(height: 12),
                ShimmerBox(height: 64),
                SizedBox(height: 12),
                ShimmerBox(height: 64),
                SizedBox(height: 12),
                ShimmerBox(height: 64),
              ],
            );
          }
          final all = snap.data!.docs
              .map(AttendanceRecord.fromDoc)
              .toList();
          final months = all
              .map((r) => r.date.length >= 7
                  ? r.date.substring(0, 7)
                  : r.date)
              .toSet()
              .toList()
            ..sort((a, b) => b.compareTo(a));
          final list = _filtered(all);

          return Column(
            children: [
              // Filters
              Container(
                color: Colors.white,
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _month,
                            decoration: const InputDecoration(
                              labelText: 'Month',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            items: [
                              const DropdownMenuItem(
                                  value: null, child: Text('All')),
                              ...months.map((m) => DropdownMenuItem(
                                  value: m, child: Text(m))),
                            ],
                            onChanged: (v) =>
                                setState(() => _month = v),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _sort,
                            decoration: const InputDecoration(
                              labelText: 'Sort',
                              isDense: true,
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: 'newest', child: Text('Newest')),
                              DropdownMenuItem(
                                  value: 'oldest', child: Text('Oldest')),
                              DropdownMenuItem(
                                  value: 'subject',
                                  child: Text('Subject')),
                            ],
                            onChanged: (v) =>
                                setState(() => _sort = v!),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final f in [
                            ('all', 'All'),
                            ('present', 'Present'),
                            ('absent', 'Absent'),
                            ('late', 'Late'),
                          ])
                            Padding(
                              padding:
                                  const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text(f.$2),
                                selected: _statusFilter == f.$1,
                                onSelected: (_) => setState(
                                    () => _statusFilter = f.$1),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Search subject or teacher',
                        prefixIcon: Icon(Icons.search, size: 20),
                        isDense: true,
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: list.isEmpty
                    ? Center(
                        child: Text('No records found.',
                            style: TextStyle(
                                color: Colors.grey.shade600)))
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: list.length,
                        itemBuilder: (context, i) {
                          final r = list[i];
                          final color = _statusColor(r.status);
                          return FadeSlideIn(
                            delay: Duration(
                                milliseconds: (i * 40).clamp(0, 400)),
                            child: Card(
                              margin:
                                  const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: color
                                        .withValues(alpha: 0.12),
                                    borderRadius:
                                        BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    r.status == 'present'
                                        ? Icons.check
                                        : r.status == 'absent'
                                            ? Icons.close
                                            : Icons.schedule,
                                    color: color,
                                    size: 20,
                                  ),
                                ),
                                title: Text(r.subject,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                                subtitle: Text(
                                    '${r.date}  •  ${r.teacherName}'),
                                trailing: Container(
                                  padding:
                                      const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4),
                                  decoration: BoxDecoration(
                                    color: color
                                        .withValues(alpha: 0.12),
                                    borderRadius:
                                        BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    r.status.toUpperCase(),
                                    style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: color),
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
