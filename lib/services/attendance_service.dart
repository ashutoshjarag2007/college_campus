import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';

class AttendanceService {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const _col = 'attendance';
  static const _reqCol = 'attendance_requests';
  static const _notifCol = 'notifications';
  static const _reportCol = 'attendance_reports';

  static String _key(String s) =>
      s.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

  /// Deterministic doc id: one attendance record per
  /// (department, year, division, subject, date, student).
  /// Re-saving the same session updates the same doc — no duplicates.
  static String sessionDocId({
    required String department,
    required String year,
    required String division,
    required String subject,
    required String date,
    required String studentUid,
  }) =>
      '${_key(department)}_${_key(year)}_${_key(division)}_'
      '${_key(subject)}_${_key(date)}_$studentUid';

  // ---------- Students ----------

  /// Approved students of a class, ordered by roll number.
  static Future<List<AppUser>> studentsForClass({
    required String department,
    required String year,
    required String division,
  }) async {
    Query<Map<String, dynamic>> q = _db
        .collection('users')
        .where('role', isEqualTo: UserRole.student.name)
        .where('status', isEqualTo: UserStatus.approved.name)
        .where('year', isEqualTo: year)
        .where('division', isEqualTo: division);
    // Legacy user docs have no `department` field; the app was CSE-only
    // before departments were introduced, so CSE queries must not filter
    // on it or those students would be excluded.
    if (department != 'CSE') {
      q = q.where('department', isEqualTo: department);
    }
    final snap = await q.get();
    final users = snap.docs.map(AppUser.fromDoc).toList()
      ..sort((a, b) => (a.rollNo ?? '').compareTo(b.rollNo ?? ''));
    return users;
  }

  // ---------- Attendance records ----------

  /// Loads existing statuses (uid -> status) for one session so the
  /// marking screen can pre-fill previously saved values.
  static Future<Map<String, String>> sessionStatuses({
    required String department,
    required String year,
    required String division,
    required String subject,
    required String date,
  }) async {
    final snap = await _db
        .collection(_col)
        .where('department', isEqualTo: department)
        .where('year', isEqualTo: year)
        .where('division', isEqualTo: division)
        .where('subject', isEqualTo: subject)
        .where('date', isEqualTo: date)
        .get();
    return {
      for (final d in snap.docs)
        (d.data()['studentUid'] as String? ?? ''): d.data()['status'] as String
    };
  }

  /// Saves attendance for a whole session in one batch.
  /// [statuses] maps studentUid -> present|absent|late.
  static Future<void> saveSession({
    required AppUser teacher,
    required String department,
    required String year,
    required String division,
    required String subject,
    required String date,
    required Map<String, String> statuses,
    required List<AppUser> students,
  }) async {
    final byUid = {for (final s in students) s.uid: s};
    final batch = _db.batch();
    for (final entry in statuses.entries) {
      final s = byUid[entry.key];
      if (s == null) continue;
      final ref = _db
          .collection(_col)
          .doc(sessionDocId(
            department: department,
            year: year,
            division: division,
            subject: subject,
            date: date,
            studentUid: s.uid,
          ));
      batch.set(ref, {
        'studentUid': s.uid,
        'studentName': s.name,
        'rollNo': s.rollNo ?? '',
        'department': department,
        'year': year,
        'division': division,
        'subject': subject,
        'teacherUid': teacher.uid,
        'teacherName': teacher.name,
        'date': date,
        'status': entry.value,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  /// Sends an in-app notification to each student whose attendance
  /// status changed for a session. Caller passes only students whose
  /// status *changed* to avoid duplicate notifications on re-saves.
  static Future<void> notifySessionStatus({
    required AppUser teacher,
    required String subject,
    required String date,
    required String division,
    required Map<AppUser, String> updates, // student -> new status
  }) async {
    if (updates.isEmpty) return;
    final batch = _db.batch();
    for (final e in updates.entries) {
      final status = e.value;
      final label = status == 'absent'
          ? 'Absent'
          : status == 'late'
              ? 'Late'
              : 'Present';
      batch.set(_db.collection(_notifCol).doc(), {
        'userUid': e.key.uid,
        'title': 'Attendance: $label',
        'body': 'You were marked $label for $subject on $date '
            '(${teacher.name}, Division $division).',
        'type': 'attendance_marked',
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();
  }

  /// Base query builder used by reports and student profile.
  static Query<Map<String, dynamic>> recordsQuery({
    String? department,
    String? year,
    String? division,
    String? subject,
    String? studentUid,
    String? teacherUid,
    String? dateFrom,
    String? dateTo,
  }) {
    Query<Map<String, dynamic>> q = _db.collection(_col);
    if (department != null) q = q.where('department', isEqualTo: department);
    if (year != null) q = q.where('year', isEqualTo: year);
    if (division != null) q = q.where('division', isEqualTo: division);
    if (subject != null) q = q.where('subject', isEqualTo: subject);
    if (studentUid != null) q = q.where('studentUid', isEqualTo: studentUid);
    if (teacherUid != null) q = q.where('teacherUid', isEqualTo: teacherUid);
    if (dateFrom != null) q = q.where('date', isGreaterThanOrEqualTo: dateFrom);
    if (dateTo != null) q = q.where('date', isLessThanOrEqualTo: dateTo);
    return q;
  }

  static Stream<QuerySnapshot> recordsStream({
    String? department,
    String? year,
    String? division,
    String? subject,
    String? studentUid,
    String? teacherUid,
    String? dateFrom,
    String? dateTo,
  }) =>
      recordsQuery(
        department: department,
        year: year,
        division: division,
        subject: subject,
        studentUid: studentUid,
        teacherUid: teacherUid,
        dateFrom: dateFrom,
        dateTo: dateTo,
      ).snapshots();

  /// All attendance for one student (profile screen).
  static Future<List<AttendanceRecord>> studentRecords(String uid) async {
    final snap = await recordsQuery(studentUid: uid).get();
    final list = snap.docs.map(AttendanceRecord.fromDoc).toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return list;
  }

  // ---------- Attendance requests ----------

  static Future<void> submitRequest({
    required AppUser student,
    required String date,
    required String reason,
    String? subject,
    String? lectureNo,
  }) {
    return _db.collection(_reqCol).add({
            'studentUid': student.uid,
            'studentName': student.name,
            'rollNo': student.rollNo ?? '',
            'department': student.department,
            'year': student.year,
            'division': student.division,
            'subject': subject,
            'lectureNo': lectureNo,
            'date': date,
            'reason': reason,
            'status': 'pending',
            'createdAt': FieldValue.serverTimestamp(),
          });
  }

  /// Requests visible to a teacher: their year/division(s).
  static Stream<QuerySnapshot> teacherRequestsStream(AppUser teacher) {
    Query<Map<String, dynamic>> q = _db.collection(_reqCol);
    if (teacher.isClassTeacher) {
      q = q
          .where('year', isEqualTo: teacher.year)
          .where('division', isEqualTo: teacher.division);
    } else {
      final divs = teacher.divisions.isEmpty
          ? const ['-']
          : teacher.divisions;
      q = q.where('year', isEqualTo: teacher.year).where('division',
          whereIn: divs);
    }
    return q.snapshots();
  }

  /// All requests for a student (their own history).
  static Stream<QuerySnapshot> studentRequestsStream(String uid) =>
      _db
          .collection(_reqCol)
          .where('studentUid', isEqualTo: uid)
          .snapshots();

  static Future<void> setRequestStatus({
    required AttendanceRequest request,
    required String status, // approved | rejected
    required AppUser teacher,
    String? remark,
  }) async {
    final batch = _db.batch();
    batch.update(_db.collection(_reqCol).doc(request.id), {
      'status': status,
      'teacherUid': teacher.uid,
      'teacherRemark': remark,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.set(_db.collection(_notifCol).doc(), {
      'userUid': request.studentUid,
      'title': 'Attendance request $status',
      'body': 'Your attendance request for ${request.date} was $status.'
          '${remark != null && remark.isNotEmpty ? ' Remark: $remark' : ''}',
      'type': 'attendance_request',
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
    await batch.commit();
  }

  // ---------- Notifications ----------

  static Stream<QuerySnapshot> notificationsStream(String uid) => _db
      .collection(_notifCol)
      .where('userUid', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots();

  static Future<void> markNotificationRead(String id) =>
      _db.collection(_notifCol).doc(id).update({'read': true});

  // ---------- Reports ----------

  /// Persists a generated report summary for audit/history.
  static Future<void> saveReport({
    required String department,
    required String year,
    required String division,
    required String dateFrom,
    required String dateTo,
    required String generatedByUid,
    required String generatedByName,
    required int totalStudents,
    required int totalSessions,
    required double percentage,
  }) {
    return _db.collection(_reportCol).add({
      'department': department,
      'year': year,
      'division': division,
      'dateFrom': dateFrom,
      'dateTo': dateTo,
      'generatedByUid': generatedByUid,
      'generatedByName': generatedByName,
      'totalStudents': totalStudents,
      'totalSessions': totalSessions,
      'percentage': percentage,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }
}
