import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../widgets/admin_ui.dart';
import 'admin_app_info_page.dart';

class AdminProfilePage extends StatefulWidget {
  final Future<void> Function() onLogout;

  const AdminProfilePage({super.key, required this.onLogout});

  @override
  State<AdminProfilePage> createState() => _AdminProfilePageState();
}

class _AdminProfilePageState extends State<AdminProfilePage> {
  late Future<String> _name;

  @override
  void initState() {
    super.initState();
    _name = _fetchName();
  }

  Future<String> _fetchName() async {
    final client = Supabase.instance.client;
    final user = client.auth.currentUser;
    final fallback = (user?.userMetadata?['full_name'] as String?) ?? 'Admin';
    if (user == null) return fallback;
    try {
      final row = await client
          .from('users')
          .select('full_name')
          .eq('user_id', user.id)
          .maybeSingle();
      final name = row?['full_name']?.toString() ?? '';
      return name.isEmpty ? fallback : name;
    } catch (_) {
      return fallback;
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Yakin ingin keluar dari akun Admin?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AdminColors.danger,
              minimumSize: const Size(88, 40),
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await widget.onLogout();
  }

  Widget _menu({
    required Widget leading,
    required String title,
    required VoidCallback onTap,
    Color color = AdminColors.navy,
  }) {
    return AdminCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              SizedBox(width: 40, height: 40, child: Center(child: leading)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: Color(0xFFCBD3E0)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final email = Supabase.instance.client.auth.currentUser?.email ?? '-';

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
      children: [
        const AdminPageTitle(
          title: 'Profil Admin',
          subtitle: 'Informasi akun admin.',
        ),
        AdminCard(
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          child: Column(
            children: [
              Container(
                width: 76,
                height: 76,
                decoration: const BoxDecoration(
                  color: AdminColors.avatar,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_outline_rounded,
                  size: 40,
                  color: AdminColors.navy,
                ),
              ),
              const SizedBox(height: 16),
              FutureBuilder<String>(
                future: _name,
                builder: (context, snap) => Text(
                  snap.data ?? ' ',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AdminColors.navy, fontSize: 20, fontWeight: FontWeight.w600,),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                email,
                style: const TextStyle(color: AdminColors.muted, fontSize: 13),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: AdminColors.avatar,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Admin',
                  style: TextStyle(
                    color: AdminColors.navy,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        _menu(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AdminColors.avatar,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.info_outline,
              size: 20,
              color: AdminColors.navy,
            ),
          ),
          title: 'Informasi Aplikasi',
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const AdminAppInfoPage()),
          ),
        ),
        _menu(
          leading: const Icon(Icons.logout_rounded, color: AdminColors.danger),
          title: 'Keluar',
          color: AdminColors.danger,
          onTap: _logout,
        ),
      ],
    );
  }
}
