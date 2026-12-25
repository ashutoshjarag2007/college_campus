import 'dart:js_interop';
import 'dart:typed_data';

import 'package:excel/excel.dart' hide Border;
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart' as pw;
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:web/web.dart' as web;
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_service.dart';
import 'package:college_campus/services/auth_service.dart';

/// Division-wise attendance report: filter by department, year,
/// division and date range; shows totals, per-student percentages,
/// subject-wise breakdown and daily/weekly/monthly trends.
/// Exports PDF / Excel via the share sheet.
class AttendanceReportsScreen extends StatefulWidget {
  /// The teacher viewing the report; null for admin (resolved lazily).
  final AppUser? actor;
  final bool adminMode;

  const AttendanceReportsScreen({
    super.key,
    this.actor,
    this.adminMode = false,
  });

  @override
  State<AttendanceReportsScreen> createState() =>
      _AttendanceReportsScreenState();
}

class _AttendanceReportsScreenState
    extends State<AttendanceReportsScreen> {
  static const _departments = ['CSE', 'DS', 'Civil', 'Electrical'];
  static const _years = ['FE', 'SE', 'TE', 'BE'];
  static const _divisions = ['A', 'B', 'C'];

  String _department = 'CSE';
  String _year = 'FE';
  String _division = 'A';
  String _period = 'daily'; // daily | weekly | monthly
  DateTime _from = DateTime.now().subtract(const Duration(days: 30));
  DateTime _to = DateTime.now();

  /// Teachers are scoped to their own department/year/division(s);
  /// adminMode sees everything.
  bool get _scoped =>
      !widget.adminMode && widget.actor != null;

  List<String> get _divisionOptions {
    if (!_scoped) return _divisions;
    final t = widget.actor!;
    if (t.isClassTeacher) {
      return [t.division ?? '-'];
    }
    return t.divisions.isEmpty ? ['-'] : t.divisions;
  }

  List<AttendanceRecord>? _records;
  bool _loading = false;
  String? _error;

  String _fmt(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  Future<void> _pick(bool isFrom) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: isFrom ? _from : _to,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => isFrom ? _from = picked : _to = picked);
    }
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final snap = await AttendanceService.recordsQuery(
        department: _department,
        year: _year,
        division: _division,
        dateFrom: _fmt(_from),
        dateTo: _fmt(_to),
      ).get();
      _records = snap.docs.map(AttendanceRecord.fromDoc).toList();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ---------- Aggregation ----------

  Map<String, List<AttendanceRecord>> get _byStudent {
    final m = <String, List<AttendanceRecord>>{};
    for (final r in _records ?? []) {
      m.putIfAbsent(r.studentUid, () => []).add(r);
    }
    return m;
  }

  Map<String, AttendanceStats> get _subjectStats {
    final m = <String, List<String>>{};
    for (final r in _records ?? []) {
      m.putIfAbsent(r.subject, () => []).add(r.status);
    }
    return {
      for (final e in m.entries) e.key: AttendanceStats.of(e.value)
    };
  }

  /// Groups records into day / ISO-week / month buckets.
  Map<String, List<AttendanceRecord>> get _periodGroups {
    final m = <String, List<AttendanceRecord>>{};
    for (final r in _records ?? []) {
      final parts = r.date.split('-');
      if (parts.length != 3) continue;
      final d = DateTime(int.parse(parts[0]), int.parse(parts[1]),
          int.parse(parts[2]));
      String key;
      if (_period == 'daily') {
        key = r.date;
      } else if (_period == 'monthly') {
        key = '${parts[0]}-${parts[1]}';
      } else {
        // ISO week: year-week number
        final week = ((d.difference(DateTime(d.year, 1, 1)).inDays) / 7)
            .floor();
        key = '${parts[0]}-W${week.toString().padLeft(2, '0')}';
      }
      m.putIfAbsent(key, () => []).add(r);
    }
    final sorted = m.keys.toList()..sort();
    return {for (final k in sorted) k: m[k]!};
  }

  Color _pctColor(double pct) =>
      pct >= 75 ? Colors.green : pct >= 65 ? Colors.orange : Colors.red;

  // ---------- Export ----------

  Future<AppUser?> _actor() async =>
      widget.actor ?? await AuthService.getCurrentAppUser();

  Future<void> _saveReportSummary() async {
    final actor = await _actor();
    if (actor == null) return;
    final stats = AttendanceStats.of(
        (_records ?? []).map((r) => r.status));
    await AttendanceService.saveReport(
      department: _department,
      year: _year,
      division: _division,
      dateFrom: _fmt(_from),
      dateTo: _fmt(_to),
      generatedByUid: actor.uid,
      generatedByName: actor.name,
      totalStudents: _byStudent.length,
      totalSessions: (_records ?? [])
          .map((r) => '${r.date}|${r.subject}')
          .toSet()
          .length,
      percentage: stats.percentage,
    );
  }

  Future<Uint8List> _pdfBytes() async {
    final doc = pw.Document();
    final stats = AttendanceStats.of((_records ?? []).map((r) => r.status));
    doc.addPage(
      pw.MultiPage(
        pageFormat: pw.PdfPageFormat.a4,
        build: (ctx) => [
          pw.Header(
            level: 0,
            child: pw.Text(
                'Attendance Report - $_department $_year Div $_division'),
          ),
          pw.Text('Period: ${_fmt(_from)} to ${_fmt(_to)}'),
          pw.SizedBox(height: 8),
          pw.Text(
              'Students: ${_byStudent.length} | Records: ${_records!.length} | '
              'Attendance: ${stats.percentage.toStringAsFixed(1)}%'),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Roll', 'Name', 'Present', 'Absent', 'Late', '%'
            ],
            data: _byStudent.values.map((recs) {
              final s = AttendanceStats.of(recs.map((r) => r.status));
              final first = recs.first;
              return [
                first.rollNo,
                first.studentName,
                '${s.present}',
                '${s.absent}',
                '${s.late}',
                '${s.percentage.toStringAsFixed(1)}%',
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text('Subject-wise',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.TableHelper.fromTextArray(
            headers: const ['Subject', 'Total', 'Present', 'Absent', '%'],
            data: _subjectStats.entries.map((e) {
              final s = e.value;
              return [
                e.key,
                '${s.total}',
                '${s.present}',
                '${s.absent}',
                '${s.percentage.toStringAsFixed(1)}%',
              ];
            }).toList(),
          ),
        ],
      ),
    );
    return doc.save();
  }

  Uint8List _excelBytes() {
    final excel = Excel.createExcel();
    final sheet = excel['Attendance'];

    sheet.appendRow([
      TextCellValue('Roll'),
      TextCellValue('Name'),
      TextCellValue('Present'),
      TextCellValue('Absent'),
      TextCellValue('Late'),
      TextCellValue('Attendance %'),
    ]);
    for (final recs in _byStudent.values) {
      final s = AttendanceStats.of(recs.map((r) => r.status));
      sheet.appendRow([
        TextCellValue(recs.first.rollNo),
        TextCellValue(recs.first.studentName),
        IntCellValue(s.present),
        IntCellValue(s.absent),
        IntCellValue(s.late),
        DoubleCellValue(double.parse(s.percentage.toStringAsFixed(1))),
      ]);
    }

    final subj = excel['Subjects'];
    subj.appendRow([
      TextCellValue('Subject'),
      TextCellValue('Total'),
      TextCellValue('Present'),
      TextCellValue('Absent'),
      TextCellValue('Attendance %'),
    ]);
    for (final e in _subjectStats.entries) {
      final s = e.value;
      subj.appendRow([
        TextCellValue(e.key),
        IntCellValue(s.total),
        IntCellValue(s.present),
        IntCellValue(s.absent),
        DoubleCellValue(double.parse(s.percentage.toStringAsFixed(1))),
      ]);
    }
    excel.delete('Sheet1');
    return Uint8List.fromList(excel.encode()!);
  }

  /// Triggers a browser file download (web only).
  void _downloadWeb(Uint8List bytes, String fileName, String mime) {
    final blob = web.Blob([bytes.toJS].toJS);
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName
      ..style.display = 'none';
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(url);
  }

  Future<void> _export(String kind) async {
    try {
      final bytes = kind == 'pdf' ? await _pdfBytes() : _excelBytes();
      final name =
          'attendance_${_department}_${_year}_${_division}_$_period';
      final ext = kind == 'pdf' ? 'pdf' : 'xlsx';
      final mime = kind == 'pdf'
          ? 'application/pdf'
          : 'application/vnd.openxmlformats-officedocument.'
              'spreadsheetml.sheet';
      if (kIsWeb) {
        // Trigger the download FIRST — Chrome's transient user
        // activation can expire during slow async work, which would
        // silently block the download. Save the report summary after.
        _downloadWeb(bytes, '$name.$ext', mime);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text('Downloading $name.$ext …')));
        }
        // ignore: unawaited_futures
        _saveReportSummary().catchError((_) {});
        return;
      }
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(bytes, name: '$name.$ext', mimeType: mime),
          ],
          subject: 'Attendance Report $_department $_year Div $_division',
        ),
      );
      // ignore: unawaited_futures
      _saveReportSummary().catchError((_) {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Export failed: $e')));
      }
    }
  }

  // ---------- UI ----------

  @override
  void initState() {
    super.initState();
    if (_scoped) {
      final t = widget.actor!;
      _department = t.department;
      _year = t.year ?? _year;
      _division = _divisionOptions.first;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance Reports')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _filters(),
          const SizedBox(height: 12),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red))
          else if (_records == null)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                  child: Text('Select filters and tap Load Report.')),
            )
          else if (_records!.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: Text('No attendance records found.')),
            )
          else
            ..._reportBody(),
        ],
      ),
    );
  }

  Widget _filters() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          children: [
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                if (!_scoped) ...[
                  _dd('Department', _departments, _department,
                      (v) => setState(() => _department = v)),
                  _dd('Year', _years, _year,
                      (v) => setState(() => _year = v)),
                ] else ...[
                  InputChip(
                    label: Text('$_department | $_year'),
                  ),
                ],
                _dd('Division', _divisionOptions, _division,
                    (v) => setState(() => _division = v)),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pick(true),
                    icon: const Icon(Icons.date_range, size: 18),
                    label: Text('From: ${_fmt(_from)}'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _pick(false),
                    icon: const Icon(Icons.date_range, size: 18),
                    label: Text('To: ${_fmt(_to)}'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'daily', label: Text('Daily')),
                ButtonSegment(value: 'weekly', label: Text('Weekly')),
                ButtonSegment(value: 'monthly', label: Text('Monthly')),
              ],
              selected: {_period},
              onSelectionChanged: (s) => setState(() => _period = s.first),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _loading ? null : _load,
                    icon: const Icon(Icons.summarize),
                    label: const Text('Load Report'),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Export PDF',
                  icon: const Icon(Icons.picture_as_pdf),
                  onPressed:
                      _records == null || _records!.isEmpty
                          ? null
                          : () => _export('pdf'),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  tooltip: 'Export Excel',
                  icon: const Icon(Icons.table_view),
                  onPressed:
                      _records == null || _records!.isEmpty
                          ? null
                          : () => _export('xlsx'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dd(String label, List<String> items, String value,
          void Function(String) onChanged) =>
      SizedBox(
        width: 160,
        child: DropdownButtonFormField<String>(
          initialValue: value,
          decoration: InputDecoration(
              labelText: label, border: const OutlineInputBorder()),
          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),
          onChanged: (v) => onChanged(v!),
        ),
      );

  List<Widget> _reportBody() {
    final stats = AttendanceStats.of(_records!.map((r) => r.status));
    final students = _byStudent.entries.toList()
      ..sort((a, b) {
        final pa = AttendanceStats.of(a.value.map((r) => r.status))
            .percentage;
        final pb = AttendanceStats.of(b.value.map((r) => r.status))
            .percentage;
        return pa.compareTo(pb); // lowest first — highlights risk
      });
    final below75 = students.where((e) {
      final s = AttendanceStats.of(e.value.map((r) => r.status));
      return s.percentage < 75;
    }).length;

    return [
      // Summary cards
      Row(
        children: [
          _summary('Students', '${_byStudent.length}', Colors.indigo),
          _summary('Present', '${stats.present + stats.late}',
              Colors.green),
          _summary('Absent', '${stats.absent}', Colors.red),
          _summary('Avg %',
              '${stats.percentage.toStringAsFixed(1)}%', Colors.blue),
        ],
      ),
      if (below75 > 0)
        Card(
          color: Colors.red.shade50,
          child: ListTile(
            leading: const Icon(Icons.warning_amber, color: Colors.red),
            title: Text('$below75 student(s) below 75% attendance'),
          ),
        ),
      const SizedBox(height: 12),

      // Trend chart
      _trendCard(),
      const SizedBox(height: 12),

      // Per-student table
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Student-wise Attendance',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ...students.map((e) {
                final s = AttendanceStats.of(
                    e.value.map((r) => r.status));
                final pct = s.percentage;
                final color = _pctColor(pct);
                final name = e.value.first.studentName;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    radius: 16,
                    backgroundColor: color.withValues(alpha: 0.15),
                    child: Text(
                      pct.toStringAsFixed(0),
                      style: TextStyle(
                          fontSize: 11, color: color),
                    ),
                  ),
                  title: Text(name),
                  subtitle: Text(
                      'Roll ${e.value.first.rollNo} | '
                      'P:${s.present} A:${s.absent} L:${s.late} '
                      'of ${s.total}'),
                  trailing: pct < 75
                      ? const Icon(Icons.flag, color: Colors.red, size: 18)
                      : null,
                );
              }),
            ],
          ),
        ),
      ),
      const SizedBox(height: 12),

      // Subject-wise
      Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Subject-wise Attendance',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              ..._subjectStats.entries.map((e) {
                final s = e.value;
                return ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(e.key),
                  subtitle: Text(
                      'P:${s.present} A:${s.absent} L:${s.late} '
                      'of ${s.total} sessions'),
                  trailing: Text(
                    '${s.percentage.toStringAsFixed(1)}%',
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _pctColor(s.percentage)),
                  ),
                );
              }),
            ],
          ),
        ),
      ),
    ];
  }

  Widget _summary(String label, String value, Color color) {
    return Expanded(
      child: Card(
        color: color.withValues(alpha: 0.08),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color)),
              Text(label, style: const TextStyle(fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _trendCard() {
    final groups = _periodGroups;
    if (groups.isEmpty) return const SizedBox.shrink();
    final spots = groups.entries.map((e) {
      final s = AttendanceStats.of(e.value.map((r) => r.status));
      return FlSpot(
          groups.keys.toList().indexOf(e.key).toDouble(),
          double.parse(s.percentage.toStringAsFixed(1)));
    }).toList();
    final labels = groups.keys.toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$_period-wise Attendance %',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            SizedBox(
              height: 180,
              child: LineChart(
                LineChartData(
                  minY: 0,
                  maxY: 100,
                  gridData: const FlGridData(show: true),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(
                        sideTitles:
                            SideTitles(showTitles: true, reservedSize: 36)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: labels.length > 10
                            ? (labels.length / 6).ceilToDouble()
                            : 1,
                        getTitlesWidget: (v, _) {
                          final i = v.toInt();
                          if (i < 0 || i >= labels.length) {
                            return const SizedBox.shrink();
                          }
                          final l = labels[i];
                          return Padding(
                            padding:
                                const EdgeInsets.only(top: 4),
                            child: Text(
                              l.length > 8
                                  ? l.substring(l.length - 8)
                                  : l,
                              style: const TextStyle(fontSize: 9),
                            ),
                          );
                        },
                      ),
                    ),
                    topTitles:
                        const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles:
                        const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  borderData: FlBorderData(show: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true,
                      color: Colors.indigo,
                      barWidth: 2,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Colors.indigo.withValues(alpha: 0.1),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
