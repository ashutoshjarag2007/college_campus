import 'package:flutter/material.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/models/attendance.dart';
import 'package:college_campus/services/attendance_service.dart';
import 'package:college_campus/screens/student/widgets.dart';
import 'package:college_campus/screens/student/history_page.dart';

class HomeTab extends StatelessWidget {
  final AppUser user;
  const HomeTab({super.key, required this.user});

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good Morning';
    if (h < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: AttendanceService.recordsStream(studentUid: user.uid),
      builder: (context, snap) {
        final records = snap.hasData
            ? snap.data!.docs.map(AttendanceRecord.fromDoc).toList()
            : <AttendanceRecord>[];
        final stats = AttendanceStats.of(records.map((r) => r.status));
        final pct = stats.percentage;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header: greeting + profile chip + notification bell
            FadeSlideIn(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_greeting,
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: Colors.grey.shade700)),
                        const SizedBox(height: 2),
                        Text(user.name,
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Text(
                          '${user.department} | ${user.year ?? '-'} - Division ${user.division ?? '-'} | Roll ${user.rollNo ?? '-'}',
                          style: Theme.of(context)
                              .textTheme
                              .bodySmall,
                        ),
                      ],
                    ),
                  ),
                  _NotificationBell(user: user),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Overall attendance card
            FadeSlideIn(
              delay: const Duration(milliseconds: 80),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.secondary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    PercentRing(
                      percent: pct,
                      size: 130,
                      strokeWidth: 11,
                      center: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CountUpText(
                            value: pct,
                            decimals: 0,
                            suffix: '%',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Text('Overall',
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontSize: 11)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(pctLabel(pct),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 14),
                          _miniStat('Lectures', '${stats.total}'),
                          _miniStat('Present',
                              '${stats.present + stats.late}',
                              icon: Icons.check_circle,
                              tint: AppColors.success),
                          _miniStat('Absent', '${stats.absent}',
                              icon: Icons.cancel,
                              tint: AppColors.absent),
                          if (stats.late > 0)
                            _miniStat('Late', '${stats.late}',
                                icon: Icons.schedule,
                                tint: AppColors.accent),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Quick actions
            FadeSlideIn(
              delay: const Duration(milliseconds: 160),
              child: Row(
                children: [
                  Expanded(
                    child: _quickAction(
                      context,
                      icon: Icons.history,
                      label: 'History',
                      color: AppColors.accent,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => HistoryPage(user: user)),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _quickAction(
                      context,
                      icon: Icons.assignment,
                      label: 'Requests',
                      color: AppColors.pending,
                      onTap: () {},
                      badge: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Recent attendance
            FadeSlideIn(
              delay: const Duration(milliseconds: 240),
              child: Text('Recent Attendance',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            const SizedBox(height: 8),
            ...records.take(8).toList().asMap().entries.map((e) {
              final i = e.key;
              final r = e.value;
              return FadeSlideIn(
                delay: Duration(milliseconds: 280 + i * 60),
                child: Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    dense: true,
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: _statusColor(r.status)
                            .withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        r.status == 'present'
                            ? Icons.check
                            : r.status == 'absent'
                                ? Icons.close
                                : Icons.schedule,
                        size: 18,
                        color: _statusColor(r.status),
                      ),
                    ),
                    title: Text(r.subject,
                        style:
                            const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text('${r.date}  •  ${r.teacherName}'),
                    trailing: Text(r.status.toUpperCase(),
                        style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: _statusColor(r.status))),
                  ),
                ),
              );
            }),
            if (records.isEmpty && snap.hasData)
              FadeSlideIn(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No attendance records yet.',
                        style: TextStyle(color: Colors.grey.shade600),
                      ),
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

  Color _statusColor(String s) => s == 'present'
      ? AppColors.success
      : s == 'absent'
          ? AppColors.absent
          : AppColors.pending;

  Widget _miniStat(String label, String value,
      {IconData? icon, Color? tint}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: tint ?? Colors.white70),
            const SizedBox(width: 6),
          ],
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 13)),
          const Spacer(),
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
        ],
      ),
    );
  }

  Widget _quickAction(BuildContext context,
      {required IconData icon,
      required String label,
      required Color color,
      VoidCallback? onTap,
      bool badge = false}) {
    return Pressable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 6),
            Text(label,
                style: const TextStyle(
                    fontWeight: FontWeight.w600, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

/// Notification bell with animated unread badge; opens a dialog
/// listing recent notifications.
class _NotificationBell extends StatelessWidget {
  final AppUser user;
  const _NotificationBell({required this.user});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder(
      stream: AttendanceService.notificationsStream(user.uid),
      builder: (context, snap) {
        final unread = snap.hasData
            ? snap.data!.docs
                .where((d) =>
                    (d.data() as Map?)?['read'] != true)
                .length
            : 0;
        return Badge(
          isLabelVisible: unread > 0,
          label: Text('$unread'),
          backgroundColor: AppColors.absent,
          child: IconButton.filledTonal(
            icon: const Icon(Icons.notifications_outlined),
            tooltip: 'Notifications',
            onPressed: () => _showNotifications(context),
          ),
        );
      },
    );
  }

  void _showNotifications(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.6,
        builder: (ctx, scroll) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Notifications',
                  style: Theme.of(ctx).textTheme.titleLarge),
            ),
            const Divider(height: 1),
            Expanded(
              child: StreamBuilder(
                stream:
                    AttendanceService.notificationsStream(user.uid),
                builder: (context, snap) {
                  if (!snap.hasData) {
                    return const Center(
                        child: CircularProgressIndicator());
                  }
                  final notifs = snap.data!.docs
                      .map(AppNotification.fromDoc)
                      .toList();
                  if (notifs.isEmpty) {
                    return const Center(
                        child: Text('No notifications.'));
                  }
                  return ListView.builder(
                    controller: scroll,
                    itemCount: notifs.length,
                    itemBuilder: (context, i) {
                      final n = notifs[i];
                      return ListTile(
                        leading: Icon(
                          n.read
                              ? Icons.notifications_none
                              : Icons.notifications_active,
                          color: n.read
                              ? Colors.grey
                              : AppColors.primary,
                        ),
                        title: Text(n.title,
                            style: TextStyle(
                                fontWeight: n.read
                                    ? FontWeight.normal
                                    : FontWeight.bold)),
                        subtitle: Text(n.body),
                        onTap: n.read
                            ? null
                            : () => AttendanceService
                                .markNotificationRead(n.id),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
