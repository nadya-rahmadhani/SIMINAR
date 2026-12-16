import 'package:flutter/material.dart';

import '../widgets/admin_ui.dart';
import 'admin_complaints_page.dart';
import 'admin_moderation_page.dart';
import 'admin_notifications_page.dart';
import 'admin_profile_page.dart';

class AdminShell extends StatefulWidget {
  final Future<void> Function() onLogout;
  final int initialIndex;

  const AdminShell({super.key, required this.onLogout, this.initialIndex = 0});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  late int _index = widget.initialIndex;

  static const _tabs = [
  (Icons.notifications_none_rounded,
   Icons.notifications_rounded, 'Notifikasi'),
  (Icons.verified_user_outlined,
   Icons.verified_user, 'Moderasi'),
  (Icons.chat_bubble_outline_rounded,
   Icons.chat_bubble_rounded, 'Pengaduan'),
  (Icons.person_outline_rounded,
   Icons.person_rounded, 'Profil'),
];

  void _select(int i) => setState(() => _index = i);

  Widget _page() {
  switch (_index) {
    case 0:
      return AdminNotificationsPage(onNavigate: _select);
    case 1:
      return const AdminModerationPage();
    case 2:
      return const AdminComplaintsPage();
    case 3:
      return AdminProfilePage(onLogout: widget.onLogout);
    default:
      return AdminNotificationsPage(onNavigate: _select);
    }
  }

  Widget _navItem(int i) {
    final (icon, activeIcon, label) = _tabs[i];
    final selected = _index == i;
    final color = selected ? AdminColors.navy : AdminColors.muted;
    return Expanded(
      child: Semantics(
        selected: selected,
        button: true,
        label: label,
        child: InkWell(
          onTap: () => _select(i),
          child: SizedBox(
            height: 72,
            child: Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: selected ? 30 : 0,
                  height: 3,
                  decoration: BoxDecoration(
                    color: AdminColors.navy,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
                const SizedBox(height: 11),
                Icon(selected ? activeIcon : icon, color: color, size: 24),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: adminTheme(Theme.of(context)),
      child: Scaffold(
        backgroundColor: AdminColors.background,
        body: Column(
          children: [
            const AdminHeader(),
            Expanded(
              child: KeyedSubtree(key: ValueKey(_index), child: _page()),
            ),
          ],
        ),
        bottomNavigationBar: Material(
          color: Colors.white,
          child: SafeArea(
            top: false,
            child: Row(
              children: [for (var i = 0; i < _tabs.length; i++) _navItem(i)],
            ),
          ),
        ),
      ),
    );
  }
}
