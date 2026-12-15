import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminDashboardPage extends StatefulWidget {
  /// Dipanggil saat kartu diketuk. Isinya nomor tab di drawer
  /// (0 Dashboard, 1 Pengguna, 2 Acara, 3 Moderasi, 4 Profil).
  final void Function(int index)? onNavigate;

  const AdminDashboardPage({super.key, this.onNavigate});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  SupabaseClient get _client => Supabase.instance.client;
  late Future<Map<String, int>> _stats;

  @override
  void initState() {
    super.initState();
    _stats = _fetch();
  }

  Future<Map<String, int>> _fetch() async {
    final results = await Future.wait([
      _client.from('users').select('role'),
      _client.from('seminars').select('status'),
      _client.from('reports').select('report_status'),
      _client.from('organizer_profiles').select('verification_status'),
    ]);

    final users = results[0] as List;
    final seminars = results[1] as List;
    final reports = results[2] as List;
    final organizers = results[3] as List;

    return {
      'users': users.where((e) => e['role'] != 'admin').length,
      'seminars': seminars.length,
      'organizers':
          organizers.where((e) => e['verification_status'] == 'pending').length,
      'reports': reports
          .where((e) =>
              e['report_status'] == 'pending' ||
              e['report_status'] == 'reviewed')
          .length,
    };
  }

  Future<void> _reload() async {
    final next = _fetch();
    setState(() => _stats = next);
    try {
      await next;
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  Widget _statCard({
    required IconData icon,
    required String label,
    required int value,
    required Color color,
    required int targetIndex,
  }) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: widget.onNavigate == null
            ? null
            : () => widget.onNavigate!(targetIndex),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: color),
                  ),
                  const Icon(Icons.chevron_right,
                      size: 20, color: Color(0xFF94A3B8)),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$value',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0B1F3A),
                    ),
                  ),
                  Text(label, style: const TextStyle(color: Colors.blueGrey)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xFFF5F7FA),
      child: RefreshIndicator(
        onRefresh: _reload,
        child: FutureBuilder<Map<String, int>>(
          future: _stats,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(24),
                children: [
                  const SizedBox(height: 80),
                  const Icon(Icons.error_outline, size: 42, color: Colors.red),
                  const SizedBox(height: 12),
                  Text(
                    'Gagal memuat: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ],
              );
            }

            final s = snapshot.data!;
            return ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  'Ringkasan Platform',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0B1F3A),
                  ),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.15,
                  children: [
                    _statCard(
                      icon: Icons.people_outline,
                      label: 'Pengguna',
                      value: s['users'] ?? 0,
                      color: const Color(0xFF2459E8),
                      targetIndex: 1,
                    ),
                    _statCard(
                      icon: Icons.event_outlined,
                      label: 'Acara',
                      value: s['seminars'] ?? 0,
                      color: const Color(0xFF0E9F6E),
                      targetIndex: 2,
                    ),
                    _statCard(
                      icon: Icons.how_to_reg_outlined,
                      label: 'Penyelenggara menunggu',
                      value: s['organizers'] ?? 0,
                      color: const Color(0xFFF59E0B),
                      targetIndex: 3,
                    ),
                    _statCard(
                      icon: Icons.flag_outlined,
                      label: 'Laporan menunggu',
                      value: s['reports'] ?? 0,
                      color: const Color(0xFFE11D48),
                      targetIndex: 3,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  'Ketuk kartu untuk membuka menu terkait.',
                  style: TextStyle(color: Colors.blueGrey, fontSize: 12),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}