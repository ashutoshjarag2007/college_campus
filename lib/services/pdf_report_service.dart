import 'dart:typed_data';

import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Generates a personal attendance PDF report for a student.
/// Pure client-side generation from their own Firestore records.
class PdfReportService {
  PdfReportService._();

  static const _collegeName =
      "Dr. D.Y. Patil Pratishthan's College of Engineering\n"
      'Salokhenagar, Kolhapur';

  static Future<Uint8List> studentReport({
    required AppUser user,
    required List<AttendanceRecord> records,
    String? dateFrom,
    String? dateTo,
  }) async {
    final stats = AttendanceStats.of(records.map((r) => r.status));
    final bySubject = <String, List<AttendanceRecord>>{};
    for (final r in records) {
      bySubject.putIfAbsent(r.subject, () => []).add(r);
    }
    final now = DateTime.now();

    pw.Widget header() => pw.Column(
          children: [
            pw.Text(_collegeName,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(
                    fontSize: 13, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 4),
            pw.Text('ATTENDANCE REPORT',
                style: pw.TextStyle(
                    fontSize: 16,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColor.fromInt(0xFF2563EB))),
            pw.SizedBox(height: 10),
            pw.Divider(thickness: 1.5),
            pw.SizedBox(height: 6),
          ],
        );

    pw.Widget studentBox() => pw.Container(
          width: double.infinity,
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey400),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Student: ${user.name}    Roll: ${user.rollNo ?? '-'}',
                  style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 3),
              pw.Text(
                  'Department: ${user.department}    Year: ${user.year ?? '-'}'
                  '    Division: ${user.division ?? '-'}'),
              pw.Text(
                  'Academic Year: ${_academicYear(now)}    '
                  'Period: ${dateFrom ?? 'All'} to ${dateTo ?? 'All'}'),
            ],
          ),
        );

    pw.Widget summaryBox() => pw.Container(
          margin: const pw.EdgeInsets.only(top: 10),
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: PdfColor.fromInt(0xFFEEF2FF),
            borderRadius: pw.BorderRadius.circular(6),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _sum('Total', '${stats.total}'),
              _sum('Present', '${stats.present + stats.late}'),
              _sum('Absent', '${stats.absent}'),
              _sum('Late', '${stats.late}'),
              _sum('Overall %',
                  '${stats.percentage.toStringAsFixed(1)}%'),
            ],
          ),
        );

    final doc = pw.Document();
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        header: (ctx) => ctx.pageNumber == 1
            ? pw.SizedBox()
            : pw.Align(
                alignment: pw.Alignment.centerRight,
                child: pw.Text('Page ${ctx.pageNumber}',
                    style: const pw.TextStyle(fontSize: 9))),
        footer: (ctx) => pw.Align(
          alignment: pw.Alignment.center,
          child: pw.Text(
            'Generated on ${now.day.toString().padLeft(2, '0')}-'
            '${now.month.toString().padLeft(2, '0')}-${now.year}  -  '
            'College Connect',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey),
          ),
        ),
        build: (ctx) => [
          header(),
          studentBox(),
          summaryBox(),
          pw.SizedBox(height: 14),
          pw.Text('Subject-wise Report',
              style:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Subject', 'Lectures', 'Present', 'Absent', 'Late', '%'
            ],
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold, fontSize: 9),
            data: bySubject.entries.map((e) {
              final s = AttendanceStats.of(
                  e.value.map((r) => r.status));
              return [
                e.key,
                '${s.total}',
                '${s.present}',
                '${s.absent}',
                '${s.late}',
                '${s.percentage.toStringAsFixed(1)}%',
              ];
            }).toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text('Date-wise History (latest 60)',
              style:
                  pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Date', 'Subject', 'Teacher', 'Status'],
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold, fontSize: 9),
            data: records.take(60).map((r) {
              return [
                r.date,
                r.subject,
                r.teacherName,
                r.status.toUpperCase(),
              ];
            }).toList(),
          ),
        ],
      ),
    );
    return doc.save();
  }

  static pw.Widget _sum(String label, String value) => pw.Column(
        children: [
          pw.Text(value,
              style: pw.TextStyle(
                  fontSize: 13, fontWeight: pw.FontWeight.bold)),
          pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
        ],
      );

  static String _academicYear(DateTime now) {
    final start = now.month >= 6 ? now.year : now.year - 1;
    return '$start-${(start + 1) % 100}';
  }
}
