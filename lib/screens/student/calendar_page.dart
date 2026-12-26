import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_service.dart';
import 'package:college_campus/screens/student/widgets.dart';

/// Interactive monthly attendance calendar. Days with records are
/// color-coded; dates without records are shown as neutral (not
/// assumed absent).
class CalendarPage extends StatefulWidget {
  final AppUser user;
  const CalendarPage({super.key, required this.user});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String? _subjectFilter;

  String _key(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final from = _key(DateTime(_month.year, _month.month, 1));
    final to = _key(DateTime(_month.year, _month.month + 1, 0));
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Calendar')),
      body: StreamBuilder(
        stream: AttendanceService.recordsStream(
          studentUid: widget.user.uid,
          dateFrom: from,
          dateTo: to,
        ),
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          var records = snap.data!.docs
              .map(AttendanceRecord.fromDoc)
              .toList();
          final subjects = records.map((r) => r.subject).toSet().toList()
            ..sort();
          if (_subjectFilter != null) {
            records = records
                .where((r) => r.subject == _subjectFilter)
                .toList();
          }
          final byDate = <String, List<AttendanceRecord>>{};
          for (final r in records) {
            byDate.putIfAbsent(r.date, () => []).add(r);
          }
          final stats =
              AttendanceStats.of(records.map((r) => r.status));

          return Column(
            children: [
              _monthHeader(),
              if (subjects.length > 1) _subjectFilterRow(subjects),
              _summaryBar(stats),
              const Divider(height: 1),
              Expanded(
                child: _calendarGrid(byDate),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _monthHeader() {
    final name =
        '${_month.year}-${_month.month.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => setState(() =>
                _month = DateTime(_month.year, _month.month - 1)),
          ),
          Expanded(
            child: Text(name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => setState(() =>
                _month = DateTime(_month.year, _month.month + 1)),
          ),
        ],
      ),
    );
  }

  Widget _subjectFilterRow(List<String> subjects) {
    return SizedBox(
      height: 48,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All'),
              selected: _subjectFilter == null,
              onSelected: (_) => setState(() => _subjectFilter = null),
            ),
          ),
          for (final s in subjects)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(s,
                    style: const TextStyle(fontSize: 12)),
                selected: _subjectFilter == s,
                onSelected: (_) =>
                    setState(() => _subjectFilter = s),
              ),
            ),
        ],
      ),
    );
  }

  Widget _summaryBar(AttendanceStats stats) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _mini('Present', '${stats.present + stats.late}',
              AppColors.success),
          _mini('Absent', '${stats.absent}', AppColors.absent),
          _mini('Late', '${stats.late}', AppColors.accent),
          _mini('Lectures', '${stats.total}', AppColors.primary),
        ],
      ),
    );
  }

  Widget _mini(String label, String value, Color color) => Column(
        children: [
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: color)),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      );

  Widget _calendarGrid(Map<String, List<AttendanceRecord>> byDate) {
    final today = DateTime.now();
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth =
        DateTime(_month.year, _month.month + 1, 0).day;
    final startWeekday = first.weekday % 7; // Sunday = 0
    final cells = <Widget>[];

    for (var i = 0; i < startWeekday; i++) {
      cells.add(const SizedBox());
    }
    for (var d = 1; d <= daysInMonth; d++) {
      final date = DateTime(_month.year, _month.month, d);
      final key = _key(date);
      final recs = byDate[key];
      final isFuture = date.isAfter(DateTime(today.year, today.month,
          today.day));
      cells.add(_dayCell(date, recs, isFuture));
    }

    return GridView.count(
      crossAxisCount: 7,
      childAspectRatio: 0.85,
      children: [
        for (final w in ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
          Center(
            child: Text(w,
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey.shade600)),
          ),
        ...cells,
      ],
    );
  }

  Widget _dayCell(
      DateTime date, List<AttendanceRecord>? recs, bool isFuture) {
    final isToday = _key(date) ==
        _key(DateTime(DateTime.now().year, DateTime.now().month,
            DateTime.now().day));
    Color? bg;
    Color fg = Colors.black87;
    if (recs != null && recs.isNotEmpty) {
      // Worst status wins for the cell color.
      if (recs.any((r) => r.status == 'absent')) {
        bg = AppColors.absent.withValues(alpha: 0.15);
        fg = AppColors.absent;
      } else if (recs.any((r) => r.status == 'late')) {
        bg = AppColors.accent.withValues(alpha: 0.15);
        fg = const Color(0xFFB45309);
      } else {
        bg = AppColors.success.withValues(alpha: 0.15);
        fg = AppColors.success;
      }
    }
    return Padding(
      padding: const EdgeInsets.all(3),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: (recs == null || recs.isEmpty || isFuture)
            ? null
            : () => _showDayDetails(date, recs),
        child: Container(
          decoration: BoxDecoration(
            color: isFuture ? Colors.grey.shade100 : bg,
            borderRadius: BorderRadius.circular(10),
            border: isToday
                ? Border.all(color: AppColors.primary, width: 1.5)
                : null,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('${date.day}',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isFuture ? Colors.grey : fg)),
              if (recs != null && recs.isNotEmpty)
                Text('${recs.length}',
                    style: TextStyle(fontSize: 9, color: fg)),
            ],
          ),
        ),
      ),
    );
  }

  void _showDayDetails(DateTime date, List<AttendanceRecord> recs) {
    final fmt =
        '${date.day.toString().padLeft(2, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-${date.year}';
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Attendance — $fmt',
                  style: Theme.of(ctx).textTheme.titleMedium),
            ),
            const Divider(height: 1),
            for (final r in recs)
              ListTile(
                leading: Icon(
                  r.status == 'present'
                      ? Icons.check_circle
                      : r.status == 'absent'
                          ? Icons.cancel
                          : Icons.schedule,
                  color: r.status == 'present'
                      ? AppColors.success
                      : r.status == 'absent'
                          ? AppColors.absent
                          : AppColors.accent,
                ),
                title: Text(r.subject,
                    style:
                        const TextStyle(fontWeight: FontWeight.w600)),
                subtitle:
                    Text('${r.teacherName}  •  Lecture ${r.date}'),
                trailing: Text(r.status.toUpperCase(),
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: _statusColor(r.status))),
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String s) => s == 'present'
      ? AppColors.success
      : s == 'absent'
          ? AppColors.absent
          : AppColors.accent;
}
