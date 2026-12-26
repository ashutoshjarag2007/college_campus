import 'package:flutter/material.dart';
import 'package:college_campus/l10n/app_localizations.dart';
import 'package:college_campus/models/app_user.dart';
import 'package:college_campus/screens/student/home_tab.dart';
import 'package:college_campus/screens/student/my_attendance_tab.dart';
import 'package:college_campus/screens/student/reports_tab.dart';
import 'package:college_campus/screens/student/requests_tab.dart';
import 'package:college_campus/screens/student/profile_tab.dart';
import 'package:college_campus/screens/student/widgets.dart';
import 'package:college_campus/screens/settings_screen.dart';
import 'package:college_campus/widgets/logout_dialog.dart';

/// Student dashboard shell: bottom navigation on phones/tablets,
/// sidebar navigation on wide desktop/web layouts.
class StudentShell extends StatefulWidget {
  final AppUser user;
  const StudentShell({super.key, required this.user});

  @override
  State<StudentShell> createState() => _StudentShellState();
}

class _StudentShellState extends State<StudentShell> {
  int _index = 0;

  List<_Dest> _destinations(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return [
      _Dest(l10n.home, Icons.home_outlined, Icons.home),
      _Dest(l10n.myAttendance, Icons.fact_check_outlined,
          Icons.fact_check),
      _Dest(l10n.reports, Icons.bar_chart_outlined, Icons.bar_chart),
      _Dest(l10n.requests, Icons.assignment_outlined,
          Icons.assignment),
      _Dest(l10n.profile, Icons.person_outline, Icons.person),
    ];
  }

  List<Widget> get _pages => [
        HomeTab(user: widget.user),
        MyAttendanceTab(user: widget.user),
        ReportsTab(user: widget.user),
        RequestsTab(user: widget.user),
        ProfileTab(user: widget.user),
      ];

  Future<void> _logout() =>
      LogoutConfirmationDialog.confirmAndLogout(context);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 900;
    final destinations = _destinations(context);

    final body = IndexedStack(index: _index, children: _pages);

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(AppLocalizations.of(context).appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) =>
                    SettingsScreen(userName: widget.user.name),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: wide
          ? Row(
              children: [
                _Sidebar(
                  destinations: destinations,
                  selected: _index,
                  onSelect: (i) => setState(() => _index = i),
                  user: widget.user,
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : SafeArea(top: false, child: body),
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (i) => setState(() => _index = i),
              destinations: [
                for (final d in destinations)
                  NavigationDestination(
                    icon: Icon(d.icon),
                    selectedIcon: Icon(d.selectedIcon,
                        color: Theme.of(context).colorScheme.primary),
                    label: d.label,
                  ),
              ],
            ),
    );
  }
}

class _Dest {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  const _Dest(this.label, this.icon, this.selectedIcon);
}

class _Sidebar extends StatelessWidget {
  final List<_Dest> destinations;
  final int selected;
  final ValueChanged<int> onSelect;
  final AppUser user;

  const _Sidebar({
    required this.destinations,
    required this.selected,
    required this.onSelect,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 240,
      color: Colors.white,
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            CircleAvatar(
              radius: 30,
              backgroundColor: scheme.primary.withValues(alpha: 0.1),
              child: Text(
                user.name.isNotEmpty
                    ? user.name[0].toUpperCase()
                    : '?',
                style: TextStyle(
                    fontSize: 24,
                    color: scheme.primary,
                    fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                user.name,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
            Text(
              '${user.department} | ${user.year ?? '-'} ${user.division ?? ''}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            const Divider(),
            for (var i = 0; i < destinations.length; i++)
              _SideItem(
                icon: selected == i
                    ? destinations[i].selectedIcon
                    : destinations[i].icon,
                label: destinations[i].label,
                selected: selected == i,
                onTap: () => onSelect(i),
              ),
          ],
        ),
      ),
    );
  }
}

class _SideItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SideItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      child: Material(
        color: selected
            ? scheme.primary.withValues(alpha: 0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Padding(
            padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon,
                    size: 20,
                    color: selected ? scheme.primary : Colors.grey),
                const SizedBox(width: 12),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight:
                        selected ? FontWeight.bold : FontWeight.normal,
                    color: selected ? scheme.primary : Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
