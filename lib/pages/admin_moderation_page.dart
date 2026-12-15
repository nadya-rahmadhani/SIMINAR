import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Isi menu "Moderasi". Letakkan file ini di folder pages.
class AdminModerationPage extends StatefulWidget {
  const AdminModerationPage({super.key});

  @override
  State<AdminModerationPage> createState() => _AdminModerationPageState();
}

class _AdminModerationPageState extends State<AdminModerationPage> {
  SupabaseClient get _client => Supabase.instance.client;

  late Future<List<Map<String, dynamic>>> _organizers;
  late Future<List<Map<String, dynamic>>> _reports;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _organizers = _fetchOrganizers();
    _reports = _fetchReports();
  }

  Future<List<Map<String, dynamic>>> _fetchOrganizers() async {
    return await _client
        .from('organizer_profiles')
        .select('organizer_id, organization_name, organization_description, '
            'verification_document, users(full_name, email)')
        .eq('verification_status', 'pending')
        .order('created_at');
  }

  Future<List<Map<String, dynamic>>> _fetchReports() async {
    return await _client
        .from('reports')
        .select('report_id, report_reason, report_description, '
            'seminars(title), users!reports_user_id_fkey(full_name)')
        .inFilter('report_status', ['pending', 'reviewed'])
        .order('reported_at');
  }

  Future<void> _reload() async {
    final organizers = _fetchOrganizers();
    final reports = _fetchReports();
    setState(() {
      _organizers = organizers;
      _reports = reports;
    });
    try {
      await Future.wait([organizers, reports]);
    } catch (_) {
      // Error ditampilkan oleh FutureBuilder.
    }
  }

  /// Mengembalikan null jika dibatalkan.
  Future<String?> _askText(String title) async {
    var text = '';
    return showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(
          autofocus: true,
          maxLines: 3,
          onChanged: (value) => text = value,
          decoration: const InputDecoration(hintText: 'Wajib diisi'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () {
              if (text.trim().isNotEmpty) {
                Navigator.pop(dialogContext, text.trim());
              }
            },
            child: const Text('Kirim'),
          ),
        ],
      ),
    );
  }

  Future<void> _run(String function, Map<String, dynamic> params) async {
    if (_busy || !mounted) return;
    setState(() => _busy = true);
    var message = 'Berhasil disimpan.';
    try {
      await _client.rpc(function, params: params);
    } on PostgrestException catch (e) {
      message = e.message;
    } catch (_) {
      message = 'Terjadi kesalahan. Periksa koneksi internet.';
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
    await _reload();
  }

  Future<void> _approve(int id) => _run('admin_review_organizer', {
        'p_organizer_id': id,
        'p_approve': true,
      });

  Future<void> _reject(int id) async {
    final reason = await _askText('Alasan penolakan');
    if (reason == null) return;
    await _run('admin_review_organizer', {
      'p_organizer_id': id,
      'p_approve': false,
      'p_reason': reason,
    });
  }

  Future<void> _reviewReport(int id, String status) async {
    final notes = await _askText('Catatan Admin');
    if (notes == null) return;
    await _run('admin_review_report', {
      'p_report_id': id,
      'p_status': status,
      'p_notes': notes,
    });
  }

  Widget _list(
    Future<List<Map<String, dynamic>>> future,
    String emptyText,
    Widget Function(Map<String, dynamic>) itemBuilder,
  ) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snapshot.data ?? [];
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (snapshot.hasError)
                Text('Gagal memuat: ${snapshot.error}')
              else if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 100),
                  child: Text(emptyText, textAlign: TextAlign.center),
                )
              else
                ...items.map(itemBuilder),
            ],
          );
        },
      ),
    );
  }

  Widget _card({
    required String title,
    required List<String> lines,
    required String rejectLabel,
    required String acceptLabel,
    required VoidCallback onReject,
    required VoidCallback onAccept,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            for (final line in lines) SelectableText(line),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton(
                  onPressed: _busy ? null : onReject,
                  child: Text(rejectLabel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _busy ? null : onAccept,
                  child: Text(acceptLabel),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _organizerCard(Map<String, dynamic> item) {
    final user = item['users'] as Map<String, dynamic>?;
    final id = item['organizer_id'] as int;
    return _card(
      title: item['organization_name'] as String,
      lines: [
        'Pemohon: ${user?['full_name'] ?? '-'} (${user?['email'] ?? '-'})',
        'Deskripsi: ${item['organization_description'] ?? '-'}',
        'Dokumen: ${item['verification_document'] ?? 'belum ada'}',
      ],
      rejectLabel: 'Tolak',
      acceptLabel: 'Setujui',
      onReject: () => _reject(id),
      onAccept: () => _approve(id),
    );
  }

  Widget _reportCard(Map<String, dynamic> item) {
    final user = item['users'] as Map<String, dynamic>?;
    final seminar = item['seminars'] as Map<String, dynamic>?;
    final id = item['report_id'] as int;
    return _card(
      title: seminar?['title'] as String? ?? 'Seminar tidak tersedia',
      lines: [
        'Pelapor: ${user?['full_name'] ?? '-'}',
        'Alasan: ${item['report_reason']}',
        'Detail: ${item['report_description'] ?? '-'}',
      ],
      rejectLabel: 'Tolak laporan',
      acceptLabel: 'Selesaikan',
      onReject: () => _reviewReport(id, 'rejected'),
      onAccept: () => _reviewReport(id, 'resolved'),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: ColoredBox(
        color: const Color(0xFFF5F7FA),
        child: Column(
          children: [
            const Material(
              color: Colors.white,
              child: TabBar(
                tabs: [Tab(text: 'Penyelenggara'), Tab(text: 'Laporan')],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  _list(_organizers, 'Tidak ada pengajuan menunggu.',
                      _organizerCard),
                  _list(_reports, 'Tidak ada laporan menunggu.', _reportCard),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}