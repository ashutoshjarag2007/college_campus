import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_service.dart';
import 'package:college_campus/services/pdf_report_service.dart';
import 'package:college_campus/screens/student/widgets.dart';
import 'package:college_campus/utils/file_export.dart';

/// Monthly attendance report: month-wise chart + per-month detail.
class ReportsTab extends StatefulWidget {
  final AppUser user;
  const ReportsTab({super.key, required this.user});

  @override
  State<ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<ReportsTab> {
  String? _selectedMonth; // 'yyyy-MM'
  bool _exporting = false;

  Future<void> _exportPdf(List<AttendanceRecord> records) async {
    setState(() => _exporting = true);
    try {
      final bytes = await PdfReportService.studentReport(
        user: widget.user,
        records: records,
      );
      final name =
          'attendance_${widget.user.rollNo ?? widget.user.uid}_report';
      await shareOrDownload(
          bytes, '$name.pdf', 'application/pdf');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Report ready.')));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: AttendanceService.recordsStream(studentUid: widget.user.uid),
      builder: (context, snap) {
        if (snap.hasError) {
          return Center(child: Text('Error: ${snap.error}'));
        }
        if (!snap.hasData) {
          return ListView(
            padding: const EdgeInsets.all(16),
            children: const [
              ShimmerBox(height: 200),
              SizedBox(height: 12),
              ShimmerBox(height: 120),
            ],
          );
        }
        final records = snap.data!.docs
            .map(AttendanceRecord.fromDoc)
            .toList();

        // Group by month
        final byMonth = <String, List<AttendanceRecord>>{};
        for (final r in records) {
          final key =
              r.date.length >= 7 ? r.date.substring(0, 7) : r.date;
          byMonth.putIfAbsent(key, () => []).add(r);
        }
        final months = byMonth.keys.toList()..sort();
        if (months.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text('No attendance data yet.',
                  style: TextStyle(color: Colors.grey.shade600)),
            ),
          );
        }
        _selectedMonth ??= months.last;

        final monthStats = {
          for (final m in months)
            m: AttendanceStats.of(byMonth[m]!.map((r) => r.status))
        };
        final selected = monthStats[_selectedMonth!]!;
        final selPct = selected.percentage;
        final selColor = pctColor(selPct);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Personal PDF report download
            FadeSlideIn(
              child: Card(
                child: ListTile(
                  leading: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.absent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.picture_as_pdf,
                        color: AppColors.absent),
                  ),
                  title: const Text('Download PDF Report',
                      style:
                          TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text(
                      'Personal attendance report (all records)'),
                  trailing: _exporting
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2))
                      : const Icon(Icons.download),
                  onTap: _exporting ? null : () => _exportPdf(records),
                ),
              ),
            ),
            const SizedBox(height: 12),
            FadeSlideIn(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Monthly Report',
                          style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        initialValue: _selectedMonth,
                        decoration: const InputDecoration(
                          labelText: 'Select Month',
                          border: OutlineInputBorder(),
                        ),
                        items: months
                            .map((m) => DropdownMenuItem(
                                value: m, child: Text(m)))
                            .toList(),
                        onChanged: (v) =>
                            setState(() => _selectedMonth = v),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _monthStat(
                              '${selPct.toStringAsFixed(0)}%',
                              'Attendance',
                              selColor,
                            ),
                          ),
                          Expanded(
                            child: _monthStat(
                              '${selected.present + selected.late}',
                              'Present',
                              AppColors.success,
                            ),
                          ),
                          Expanded(
                            child: _monthStat(
                              '${selected.absent}',
                              'Absent',
                              AppColors.absent,
                            ),
                          ),
                          Expanded(
                            child: _monthStat(
                              '${selected.total}',
                              'Lectures',
                              AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Month-wise bar chart
            FadeSlideIn(
              delay: const Duration(milliseconds: 120),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Month-wise Attendance %',
                          style:
                              Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 180,
                        child: Row(
                          crossAxisAlignment:
                              CrossAxisAlignment.end,
                          children: months.map((m) {
                            final s = monthStats[m]!;
                            final p = s.percentage;
                            final isSel = m == _selectedMonth;
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4),
                                child: Column(
                                  mainAxisAlignment:
                                      MainAxisAlignment.end,
                                  children: [
                                    Text(
                                      p.toStringAsFixed(0),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: isSel
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isSel
                                            ? pctColor(p)
                                            : Colors.grey.shade600,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    TweenAnimationBuilder<double>(
                                      tween: Tween(
                                          begin: 0,
                                          end: (p / 100)
                                              .clamp(0.02, 1.0)),
                                      duration: const Duration(
                                          milliseconds: 900),
                                      curve: Curves.easeOutCubic,
                                      builder: (_, t, _) =>
                                          Container(
                                        height: 120 * t,
                                        decoration: BoxDecoration(
                                          gradient:
                                              LinearGradient(
                                            begin: Alignment.bottomCenter,
                                            end: Alignment.topCenter,
                                            colors: [
                                              pctColor(p)
                                                  .withValues(
                                                      alpha: 0.4),
                                              pctColor(p),
                                            ],
                                          ),
                                          borderRadius:
                                              const BorderRadius
                                                  .vertical(
                                            top: Radius.circular(8),
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      m.substring(5),
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: isSel
                                            ? FontWeight.bold
                                            : FontWeight.normal,
                                        color: isSel
                                            ? pctColor(p)
                                            : Colors.grey.shade700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Legend
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _legend(AppColors.success, '≥75% Good'),
                          _legend(AppColors.pending, '65–74%'),
                          _legend(AppColors.absent, '<65% Low'),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Subject breakdown for selected month
            FadeSlideIn(
              delay: const Duration(milliseconds: 200),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Subjects in $_selectedMonth',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium),
                      const SizedBox(height: 10),
                      ..._subjectRows(byMonth[_selectedMonth!]!),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        );
      },
    );
  }

  List<Widget> _subjectRows(List<AttendanceRecord> recs) {
    final bySubject = <String, List<String>>{};
    for (final r in recs) {
      bySubject.putIfAbsent(r.subject, () => []).add(r.status);
    }
    return bySubject.entries.map((e) {
      final s = AttendanceStats.of(e.value);
      final p = s.percentage;
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Expanded(
              flex: 3,
              child: Text(e.key,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                  overflow: TextOverflow.ellipsis),
            ),
            Expanded(
              flex: 4,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (p / 100).clamp(0, 1),
                  minHeight: 8,
                  backgroundColor: Colors.grey.shade200,
                  valueColor:
                      AlwaysStoppedAnimation(pctColor(p)),
                ),
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: 44,
              child: Text('${p.toStringAsFixed(0)}%',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: pctColor(p))),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _monthStat(String value, String label, Color color) {
    return Column(
      children: [
        Text(value,
            style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color)),
        Text(label,
            style: const TextStyle(fontSize: 11),
            textAlign: TextAlign.center),
      ],
    );
  }

  Widget _legend(Color color, String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration:
                BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 11)),
        ],
      ),
    );
  }
}
