import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../widgets/auth_widgets.dart';
import 'activity_page.dart' show ActivityPage;
import 'auth_page.dart';
import 'profile_page.dart';

/// Arahkan ke Beranda sesuai role (menghapus riwayat halaman sebelumnya).
void goToHome(BuildContext context, String role) {
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(
      builder: (_) => role == 'admin' ? const AdminHomePage() : const HomePage(),
    ),
    (route) => false,
  );
}

Future<void> _logout(BuildContext context) async {
  try {
    await AuthService.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
      (route) => false,
    );
  } catch (e) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AuthService.friendlyError(e))),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) => const _HomeShell(isAdmin: false);
}

class AdminHomePage extends StatelessWidget {
  const AdminHomePage({super.key});
  @override
  Widget build(BuildContext context) => const _HomeShell(isAdmin: true);
}

/// Navigasi sementara untuk menghubungkan halaman yang tersedia.
/// Ganti placeholder dengan halaman anggota kelompok saat sudah digabung.
class _HomeShell extends StatefulWidget {
  final bool isAdmin;
  const _HomeShell({required this.isAdmin});
  @override
  State<_HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<_HomeShell> {
  final _scaffold = GlobalKey<ScaffoldState>();
  int _index = 0;
  static const _userLabels = ['Beranda', 'Jelajah', 'Aktivitas', 'Kelola', 'Profil'];
  static const _adminLabels = ['Dashboard', 'Pengguna', 'Acara', 'Moderasi', 'Profil'];
  static const _userIcons = [Icons.home_outlined, Icons.search, Icons.confirmation_number_outlined,
    Icons.grid_view_outlined, Icons.person_outline];
  static const _adminIcons = [Icons.bar_chart, Icons.people_outline, Icons.calendar_today_outlined,
    Icons.verified_user_outlined, Icons.person_outline];

  List<String> get _labels => widget.isAdmin ? _adminLabels : _userLabels;
  List<IconData> get _icons => widget.isAdmin ? _adminIcons : _userIcons;

  void _openMenu() => _scaffold.currentState?.openDrawer();
  void _select(int index) => setState(() => _index = index);

  Widget _page() {
    if (_index == 4) return ProfilePage(isAdmin: widget.isAdmin, onMenu: _openMenu);
    if (!widget.isAdmin && _index == 2) return const ActivityPage();
    final title = _index == 0 ? (widget.isAdmin ? 'Dashboard Admin' : 'Beranda User') : _labels[_index];
    return Scaffold(
      appBar: AppBar(title: Text(title), leading: IconButton(
          onPressed: _openMenu, icon: const Icon(Icons.menu))),
      body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(_index == 0 ? 'Login berhasil: $title' : '$title belum terintegrasi',
            style: const TextStyle(color: textColor, fontSize: 16)),
        if (_index == 0) ...[
          const SizedBox(height: 16),
          ElevatedButton(onPressed: () => _logout(context), child: const Text('Keluar')),
        ],
      ])),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    key: _scaffold,
    drawer: Drawer(child: SafeArea(child: ListView(children: [
      const Padding(padding: EdgeInsets.all(20), child: Text('SIMINAR',
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      for (var i = 0; i < _labels.length; i++)
        ListTile(leading: Icon(_icons[i]), title: Text(_labels[i]), selected: _index == i,
            onTap: () { Navigator.pop(context); _select(i); }),
    ]))),
    body: _page(),
    bottomNavigationBar: BottomNavigationBar(
      currentIndex: _index,
      onTap: _select,
      type: BottomNavigationBarType.fixed,
      backgroundColor: Colors.white,
      selectedItemColor: primaryBlue,
      unselectedItemColor: const Color(0xFF94A3B8),
      selectedFontSize: 11,
      unselectedFontSize: 11,
      items: [for (var i = 0; i < _labels.length; i++)
        BottomNavigationBarItem(icon: Icon(_icons[i]), label: _labels[i])],
    ),
  );
}