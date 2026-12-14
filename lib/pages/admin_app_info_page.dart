import 'package:flutter/material.dart';

class AdminAppInfoPage extends StatelessWidget {
  const AdminAppInfoPage({super.key});

  Widget _infoCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: const Color(0xFF2459E8)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0B1F3A),
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    color: Colors.blueGrey,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Informasi aplikasi'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF0B1F3A),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF0B1F3A), Color(0xFF2459E8)],
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.event_available, color: Colors.white, size: 34),
                SizedBox(height: 12),
                Text(
                  'SIMINAR',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Sistem Informasi Manajemen Seminar',
                  style: TextStyle(color: Color(0xFFDCE7FF)),
                ),
                SizedBox(height: 12),
                Text(
                  'Versi aplikasi 0.1.0+1',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _infoCard(
            icon: Icons.admin_panel_settings_outlined,
            title: 'Pengelolaan akses',
            description:
                'Hak akses ditentukan berdasarkan kolom role pada tabel users. '
                'Akun dengan role admin diarahkan ke halaman Admin, sedangkan '
                'akun user diarahkan ke halaman pengguna.',
          ),
          _infoCard(
            icon: Icons.cloud_outlined,
            title: 'Penyimpanan data',
            description:
                'Data akun dan fitur SIMINAR terhubung dengan layanan Supabase.',
          ),
          _infoCard(
            icon: Icons.security_outlined,
            title: 'Keamanan akun',
            description:
                'Pengguna hanya dapat memperbarui informasi profil miliknya. '
                'Pengelolaan hak akses Admin dilakukan oleh pengelola sistem.',
          ),
        ],
      ),
    );
  }
}
