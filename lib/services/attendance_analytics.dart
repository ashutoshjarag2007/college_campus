import 'dart:math' as math;

import 'package:college_campus/models/attendance.dart';

/// Attendance percentage level.
enum AttendanceLevel { good, warning, critical, none }

/// Prediction result for one scope.
class AttendancePrediction {
  final int present;
  final int total;
  final double percent;
  final double required;

  /// Consecutive upcoming lectures the student must attend to reach
  /// the required percentage (0 when already at/above it).
  final int lecturesNeeded;

  /// How many lectures can still be missed before dropping below the
  /// required percentage (null when impossible to compute).
  final int? maxMissable;

  const AttendancePrediction({
    required this.present,
    required this.total,
    required this.percent,
    required this.required,
    required this.lecturesNeeded,
    required this.maxMissable,
  });
}

/// Pure calculation helpers for low-attendance alerts and the
/// attendance prediction feature. Thresholds:
///   >= 75% good, 65–74% warning, < 65% critical.
class AttendanceAnalytics {
  AttendanceAnalytics._();

  static const requiredPercent = 75.0;
  static const warningPercent = 65.0;

  static AttendanceLevel levelFor(double pct, {int total = -1}) {
    if (total == 0) return AttendanceLevel.none;
    if (pct >= requiredPercent) return AttendanceLevel.good;
    if (pct >= warningPercent) return AttendanceLevel.warning;
    return AttendanceLevel.critical;
  }

  /// Per-subject stats from a student's records.
  static Map<String, AttendanceStats> subjectStats(
      List<AttendanceRecord> records) {
    final map = <String, List<String>>{};
    for (final r in records) {
      map.putIfAbsent(r.subject, () => []).add(r.status);
    }
    return {
      for (final e in map.entries) e.key: AttendanceStats.of(e.value)
    };
  }

  /// Subjects whose attendance is below [threshold].
  static List<MapEntry<String, AttendanceStats>> belowThreshold(
    Map<String, AttendanceStats> stats, {
    double threshold = requiredPercent,
  }) =>
      stats.entries
          .where((e) => e.value.total > 0 && e.value.percentage < threshold)
          .toList()
        ..sort((a, b) => a.value.percentage.compareTo(b.value.percentage));

  /// N = ceil((R*T - 100*P) / (100 - R))  — lectures to attend.
  /// Max misses M = floor((100*P - R*T) / R) — lectures that can be missed.
  static AttendancePrediction predict({
    required int present,
    required int total,
    double required = requiredPercent,
  }) {
    if (total <= 0) {
      return AttendancePrediction(
          present: present,
          total: total,
          percent: 0,
          required: required,
          lecturesNeeded: 0,
          maxMissable: null);
    }
    final pct = (present / total) * 100;
    if (pct >= required) {
      // (P) / (T + m) >= R/100  →  m <= (100P - R*T) / R
      final maxMiss = ((present * 100 - required * total) / required)
          .floor();
      return AttendancePrediction(
        present: present,
        total: total,
        percent: pct,
        required: required,
        lecturesNeeded: 0,
        maxMissable: math.max(0, maxMiss),
      );
    }
    final needed =
        ((required * total - 100 * present) / (100 - required)).ceil();
    return AttendancePrediction(
      present: present,
      total: total,
      percent: pct,
      required: required,
      lecturesNeeded: math.max(0, needed),
      maxMissable: 0,
    );
  }
}
