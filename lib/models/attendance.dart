import 'package:cloud_firestore/cloud_firestore.dart';

/// One student's attendance for one class session (subject + date).
/// Doc id is deterministic so re-saving the same session updates
/// instead of duplicating: see AttendanceService.sessionDocId.
class AttendanceRecord {
  final String id;
  final String studentUid;
  final String studentName;
  final String rollNo;
  final String department;
  final String year;
  final String division;
  final String subject;
  final String teacherUid;
  final String teacherName;
  final String date; // 'yyyy-MM-dd'
  final String status; // present | absent | late

  const AttendanceRecord({
    required this.id,
    required this.studentUid,
    required this.studentName,
    required this.rollNo,
    required this.department,
    required this.year,
    required this.division,
    required this.subject,
    required this.teacherUid,
    required this.teacherName,
    required this.date,
    required this.status,
  });

  factory AttendanceRecord.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return AttendanceRecord(
      id: doc.id,
      studentUid: d['studentUid'] ?? '',
      studentName: d['studentName'] ?? '',
      rollNo: d['rollNo'] ?? '',
      department: d['department'] ?? 'CSE',
      year: d['year'] ?? '',
      division: d['division'] ?? '',
      subject: d['subject'] ?? '',
      teacherUid: d['teacherUid'] ?? '',
      teacherName: d['teacherName'] ?? '',
      date: d['date'] ?? '',
      status: d['status'] ?? 'present',
    );
  }
}

/// A student request related to attendance (leave / regularization).
class AttendanceRequest {
  final String id;
  final String studentUid;
  final String studentName;
  final String rollNo;
  final String department;
  final String year;
  final String division;
  final String? subject;
  final String? lectureNo;
  final String date; // 'yyyy-MM-dd'
  final String reason;
  final String status; // pending | approved | rejected
  final String? teacherUid;
  final String? teacherRemark;
  final DateTime? createdAt;

  const AttendanceRequest({
    required this.id,
    required this.studentUid,
    required this.studentName,
    required this.rollNo,
    required this.department,
    required this.year,
    required this.division,
    this.subject,
    this.lectureNo,
    required this.date,
    required this.reason,
    required this.status,
    this.teacherUid,
    this.teacherRemark,
    this.createdAt,
  });

  factory AttendanceRequest.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return AttendanceRequest(
      id: doc.id,
      studentUid: d['studentUid'] ?? '',
      studentName: d['studentName'] ?? '',
      rollNo: d['rollNo'] ?? '',
      department: d['department'] ?? 'CSE',
      year: d['year'] ?? '',
      division: d['division'] ?? '',
      subject: d['subject'],
      lectureNo: d['lectureNo'],
      date: d['date'] ?? '',
      reason: d['reason'] ?? '',
      status: d['status'] ?? 'pending',
      teacherUid: d['teacherUid'],
      teacherRemark: d['teacherRemark'],
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// In-app notification shown to students (e.g. request accepted/rejected).
class AppNotification {
  final String id;
  final String userUid;
  final String title;
  final String body;
  final String type;
  final bool read;
  final DateTime? createdAt;

  const AppNotification({
    required this.id,
    required this.userUid,
    required this.title,
    required this.body,
    required this.type,
    required this.read,
    this.createdAt,
  });

  factory AppNotification.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>? ?? {};
    return AppNotification(
      id: doc.id,
      userUid: d['userUid'] ?? '',
      title: d['title'] ?? '',
      body: d['body'] ?? '',
      type: d['type'] ?? '',
      read: d['read'] ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

/// Aggregated attendance stats for one scope (student or division).
class AttendanceStats {
  final int total;
  final int present;
  final int absent;
  final int late;

  const AttendanceStats({
    required this.total,
    required this.present,
    required this.absent,
    required this.late,
  });

  /// Late counts toward "present" for the percentage, per college norm.
  double get percentage =>
      total == 0 ? 0 : ((present + late) / total) * 100;

  static AttendanceStats of(Iterable<String> statuses) {
    var p = 0, a = 0, l = 0;
    for (final s in statuses) {
      if (s == 'present') {
        p++;
      } else if (s == 'absent') {
        a++;
      } else {
        l++;
      }
    }
    return AttendanceStats(total: p + a + l, present: p, absent: a, late: l);
  }
}
