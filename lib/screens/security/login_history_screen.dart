import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:college_campus/services/session_service.dart';
import 'package:college_campus/screens/student/widgets.dart'
    show AppColors;

/// Login activity / session history for the signed-in user.
/// Shows date, time, device, platform, status and session duration,
/// latest first, with search and month filter.
class LoginHistoryScreen extends StatefulWidget {
  final String userName;
  const LoginHistoryScreen({super.key, required this.userName});

  @override
  State<LoginHistoryScreen> createState() => _LoginHistoryScreenState();
}

class _LoginHistoryScreenState extends State<LoginHistoryScreen> {
  final _search = TextEditingController();
  String _month = ''; // 'yyyy-MM' or '' = all
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  bool _matches(Map<String, dynamic> d) {
    if (_month.isNotEmpty) {
      final login = (d['loginAt'] as Timestamp?)?.toDate();
      if (login == null) return false;
      final key =
          '${login.year.toString().padLeft(4, '0')}-${login.month.toString().padLeft(2, '0')}';
      if (key != _month) return false;
    }
    if (_query.isEmpty) return true;
    final q = _query.toLowerCase();
    return '${d['deviceName'] ?? ''} ${d['platform'] ?? ''}'
        .toLowerCase()
        .contains(q);
  }

  String _monthKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final uid = _uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Login History')),
      body: uid == null
          ? const Center(child: Text('Not signed in.'))
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: TextField(
                    controller: _search,
                    decoration: InputDecoration(
                      hintText: 'Search device / platform',
                      prefixIcon: const Icon(Icons.search),
                      isDense: true,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    onChanged: (v) =>
                        setState(() => _query = v.trim()),
                  ),
                ),
                _monthFilter(),
                const Divider(height: 1),
                Expanded(
                  child: StreamBuilder<QuerySnapshot>(
                    stream: SessionService.sessionsStream(uid),
                    builder: (context, snap) {
                      if (snap.connectionState ==
                          ConnectionState.waiting) {
                        return const Center(
                            child: CircularProgressIndicator());
                      }
                      if (!snap.hasData || snap.data!.docs.isEmpty) {
                        return const Center(
                            child: Text('No login activity yet.'));
                      }
                      final docs = snap.data!.docs
                          .where((d) => _matches(
                              d.data() as Map<String, dynamic>))
                          .toList();
                      if (docs.isEmpty) {
                        return const Center(
                            child: Text('No matching sessions.'));
                      }
                      return ListView.separated(
                        itemCount: docs.length,
                        separatorBuilder: (_, _) =>
                            const Divider(height: 1, indent: 72),
                        itemBuilder: (context, i) {
                          final d = docs[i].data()
                              as Map<String, dynamic>;
                          final id = docs[i].id;
                          return _sessionTile(d, id);
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _monthFilter() {
    // Derive available months lazily from a one-shot fetch is overkill;
    // offer the last 12 months.
    final now = DateTime.now();
    final months = <String>[];
    for (var i = 0; i < 12; i++) {
      final d = DateTime(now.year, now.month - i, 1);
      months.add(_monthKey(d));
    }
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: const Text('All'),
              selected: _month.isEmpty,
              onSelected: (_) => setState(() => _month = ''),
            ),
          ),
          for (final m in months)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(m),
                selected: _month == m,
                onSelected: (_) => setState(() => _month = m),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sessionTile(Map<String, dynamic> d, String docId) {
    final login = (d['loginAt'] as Timestamp?)?.toDate();
    final logout = (d['logoutAt'] as Timestamp?)?.toDate();
    final revoked = d['revoked'] == true;
    final isCurrent =
        SessionService.instance.deviceId == d['deviceId'];
    Duration? duration;
    if (login != null && logout != null) {
      duration = logout.difference(login);
    }
    final fmt = DateFormat('dd MMM yyyy, hh:mm a');
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: revoked
            ? Colors.red.withValues(alpha: 0.1)
            : AppColors.primary.withValues(alpha: 0.1),
        child: Icon(
          revoked ? Icons.block : Icons.devices,
          color: revoked ? Colors.red : AppColors.primary,
        ),
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              '${d['deviceName'] ?? 'Unknown device'}'
              '${isCurrent ? '  •  This device' : ''}',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          _statusChip(revoked, logout != null),
        ],
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('${d['platform'] ?? '-'}  •  ${d['browserInfo'] ?? ''}'
              .trim()),
          Text('Login: ${login != null ? fmt.format(login) : '-'}'),
          if (logout != null)
            Text('Logout: ${fmt.format(logout)}'),
          if (duration != null)
            Text('Duration: ${_fmtDuration(duration)}'),
        ],
      ),
      isThreeLine: true,
    );
  }

  Widget _statusChip(bool revoked, bool hasLogout) {
    final (label, color) = revoked
        ? ('Terminated', Colors.red)
        : hasLogout
            ? ('Logged out', Colors.grey)
            : ('Active', AppColors.success);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label,
          style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: color)),
    );
  }

  String _fmtDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    if (h > 0) return '${h}h ${m}m';
    return '${m}m ${d.inSeconds % 60}s';
  }
}
