import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_service.dart';

/// Teacher attendance marking: pick subject + date, mark each student
/// Present/Absent/Late, save to Firestore. Re-saving the same
/// class+subject+date updates existing records (no duplicates).
class AttendanceTab extends StatefulWidget {
  final AppUser teacher;
  const AttendanceTab({super.key, required this.teacher});

  @override
  State<AttendanceTab> createState() => _AttendanceTabState();
}

class _AttendanceTabState extends State<AttendanceTab> {
  final _subjectCtrl = TextEditingController();
  final _searchCtrl = TextEditingController();
  DateTime _date = DateTime.now();
  String _division = '';
  List<AppUser> _students = [];
  final Map<String, String> _status = {};
  Map<String, String> _existing = {};
  bool _loading = false;
  bool _saving = false;
  bool _loaded = false;
  String? _error;

  bool get _isClassTeacher => widget.teacher.isClassTeacher;

  List<String> get _divisions => _isClassTeacher
      ? [widget.teacher.division ?? '-']
      : (widget.teacher.divisions.isEmpty
          ? ['-']
          : widget.teacher.divisions);

  String get _subject => _isClassTeacher
      ? _subjectCtrl.text.trim()
      : (widget.teacher.subject ?? '');

  String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  void initState() {
    super.initState();
    _division = _divisions.first;
    if (!_isClassTeacher) {
      _subjectCtrl.text = widget.teacher.subject ?? '';
    }
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _load() async {
    if (_subject.isEmpty) {
      setState(() => _error = 'Enter a subject first.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final dept = widget.teacher.department;
      final year = widget.teacher.year ?? '';
      final students = await AttendanceService.studentsForClass(
        department: dept,
        year: year,
        division: _division,
      );
      final existing = await AttendanceService.sessionStatuses(
        department: dept,
        year: year,
        division: _division,
        subject: _subject,
        date: _fmt(_date),
      );
      setState(() {
        _students = students;
        _existing = Map.of(existing);
        _status
          ..clear()
          ..addEntries(students.map(
              (s) => MapEntry(s.uid, existing[s.uid] ?? 'present')));
        _loaded = true;
      });
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await AttendanceService.saveSession(
        teacher: widget.teacher,
        department: widget.teacher.department,
        year: widget.teacher.year ?? '',
        division: _division,
        subject: _subject,
        date: _fmt(_date),
        statuses: _status,
        students: _students,
      );
      // Notify students whose status changed (esp. newly absent).
      final changed = <AppUser, String>{};
      for (final s in _students) {
        final now = _status[s.uid];
        if (now != null &&
            now != 'present' &&
            now != _existing[s.uid]) {
          changed[s] = now;
        }
      }
      // ignore: unawaited_futures
      AttendanceService.notifySessionStatus(
        teacher: widget.teacher,
        subject: _subject,
        date: _fmt(_date),
        division: _division,
        updates: changed,
      ).catchError((_) {});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Attendance saved.')));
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

  AttendanceStats get _stats => AttendanceStats.of(_status.values);

  List<AppUser> get _visibleStudents {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _students;
    return _students
        .where((s) =>
            s.name.toLowerCase().contains(q) ||
            (s.rollNo ?? '').toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Scope info
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                Chip(
                    avatar: const Icon(Icons.domain, size: 16),
                    label: Text(widget.teacher.department)),
                Chip(
                    avatar: const Icon(Icons.class_outlined, size: 16),
                    label: Text(
                        '${widget.teacher.year ?? '-'} - $_division')),
                Chip(
                    avatar: const Icon(Icons.badge_outlined, size: 16),
                    label: Text(_isClassTeacher
                        ? 'Class Teacher'
                        : 'Subject: ${widget.teacher.subject ?? '-'}')),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Selectors
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                if (!_isClassTeacher && _divisions.length > 1)
                  DropdownButtonFormField<String>(
                    initialValue: _division,
                    decoration: const InputDecoration(
                        labelText: 'Division',
                        border: OutlineInputBorder()),
                    items: _divisions
                        .map((d) => DropdownMenuItem(
                            value: d, child: Text('Division $d')))
                        .toList(),
                    onChanged: (v) {
                      setState(() {
                        _division = v!;
                        _loaded = false;
                        _students = [];
                      });
                    },
                  ),
                if (!_isClassTeacher && _divisions.length > 1)
                  const SizedBox(height: 12),
                TextField(
                  controller: _subjectCtrl,
                  enabled: _isClassTeacher,
                  decoration: const InputDecoration(
                    labelText: 'Subject',
                    hintText: 'e.g. Mathematics, Operating Systems',
                    prefixIcon: Icon(Icons.menu_book_outlined),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() => _loaded = false),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _pickDate,
                  icon: const Icon(Icons.calendar_today, size: 18),
                  label: Text('Date: ${_fmt(_date)}'),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _load,
                    icon: _loading
                        ? const SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                                strokeWidth: 2))
                        : const Icon(Icons.download_done),
                    label: Text(_loaded ? 'Reload Students' : 'Load Students'),
                  ),
                ),
              ],
            ),
          ),
        ),

        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(_error!,
                style: const TextStyle(color: Colors.red)),
          ),

        if (_loaded) ...[
          const SizedBox(height: 12),
          // Stats
          Row(
            children: [
              _statChip('Total', _stats.total, Colors.grey),
              _statChip('Present', _stats.present, Colors.green),
              _statChip('Absent', _stats.absent, Colors.red),
              _statChip('Late', _stats.late, Colors.orange),
            ],
          ),
          const SizedBox(height: 12),

          // Search + bulk actions
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Search by name or roll no',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                tooltip: 'Mark all present',
                icon: const Icon(Icons.done_all),
                onPressed: () => setState(() {
                  for (final s in _students) {
                    _status[s.uid] = 'present';
                  }
                }),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (_visibleStudents.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No students found.')),
            )
          else
            ..._visibleStudents.map(_studentTile),

          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: _saving ? null : _save,
              icon: _saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.save),
              label: Text(_loaded &&
                      _students.isNotEmpty &&
                      _students.any((s) => _status.containsKey(s.uid))
                  ? 'Save / Update Attendance'
                  : 'Save Attendance'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _statChip(String label, int value, Color color) {
    return Expanded(
      child: Card(
        color: color.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              Text('$value',
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: color)),
              Text(label,
                  style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _studentTile(AppUser s) {
    final current = _status[s.uid] ?? 'present';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text('Roll: ${s.rollNo ?? '-'}',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                    value: 'present',
                    label: Text('P'),
                    icon: Icon(Icons.check, size: 16)),
                ButtonSegment(
                    value: 'absent',
                    label: Text('A'),
                    icon: Icon(Icons.close, size: 16)),
                ButtonSegment(
                    value: 'late',
                    label: Text('L'),
                    icon: Icon(Icons.schedule, size: 16)),
              ],
              selected: {current},
              onSelectionChanged: (sel) =>
                  setState(() => _status[s.uid] = sel.first),
            ),
          ],
        ),
      ),
    );
  }
}
