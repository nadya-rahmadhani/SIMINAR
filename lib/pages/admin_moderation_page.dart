import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../services/admin_moderation_service.dart';
import '../widgets/admin_ui.dart';
import '../widgets/seminar_widgets.dart';

class AdminModerationPage extends StatefulWidget {
  const AdminModerationPage({super.key});

  @override
  State<AdminModerationPage> createState() => _AdminModerationPageState();
}

class _AdminModerationPageState extends State<AdminModerationPage> {
  late Future<List<ReportedSeminar>> _reports;
  late Future<List<PendingOrganizer>> _organizers;
  final Set<Object> _busy = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _reports = AdminModerationService.fetchReportedSeminars();
    _organizers = AdminModerationService.fetchPendingOrganizers();
  }

  Future<void> _reload() async {
    setState(_load);
    try {
      await Future.wait([_reports, _organizers]);
    } catch (_) {
    }
  }

  String _errorText(Object e) {
    if (e is PostgrestException) return e.message;
    return 'Terjadi kesalahan. Periksa koneksi internet.';
  }

  Future<void> _act(Object key, Future<String> Function() action) async {
    if (_busy.contains(key)) return;
    setState(() => _busy.add(key));
    String message;
    try {
      message = await action();
    } catch (e) {
      message = _errorText(e);
    }
    if (!mounted) return;
    setState(() => _busy.remove(key));
    showAdminMessage(context, message);
    await _reload();
  }

  Future<void> _keep(ReportedSeminar item) =>
      _act(item.reportIds.first, () async {
        await AdminModerationService.keep(item);
        return 'Postingan "${item.title}" dipertahankan.';
      });

  Future<void> _delete(ReportedSeminar item) async {
    final notes = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus postingan?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '"${item.title}" akan diturunkan dari aplikasi dan '
              '${item.reportIds.length} laporan ditandai selesai.',
            ),
            const SizedBox(height: 12),
            TextField(
              controller: notes,
              maxLines: 2,
              decoration: const InputDecoration(
                hintText: 'Catatan admin (opsional)',
              ),
            ),
          ],
        ),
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
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    final text = notes.text;
    notes.dispose();
    if (ok != true) return;

    await _act(item.reportIds.first, () async {
      final removed = await AdminModerationService.delete(item, notes: text);
      return removed
          ? 'Postingan "${item.title}" dihapus.'
          : 'Laporan selesai, tetapi seminar belum bisa diturunkan. '
                'Periksa kebijakan admin di Supabase.';
    });
  }

  void _showDetail(ReportedSeminar item) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              item.title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${item.reportIds.length} laporan dari pengguna',
              style: const TextStyle(color: AdminColors.muted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < item.reportIds.length; i++)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: AdminInitials(name: item.reporters[i], size: 34),
                title: Text(
                  i < item.reasons.length ? item.reasons[i] : '-',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  'Pelapor: ${item.reporters[i]}'
                  '${i < item.details.length ? '\n${item.details[i]}' : ''}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _reportCard(ReportedSeminar item) {
    final busy = _busy.contains(item.reportIds.first);
    return AdminCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => _showDetail(item),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SeminarImage(url: item.poster, width: 82, height: 94),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AdminColors.navy,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.reportIds.length > 1
                          ? '${item.mainReason} · ${item.reportIds.length} laporan'
                          : item.mainReason,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AdminColors.blue,
                        fontSize: 10.5,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (busy)
                      const SizedBox(
                        height: 34,
                        child: Center(child: LinearProgressIndicator()),
                      )
                    else
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _keep(item),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size.fromHeight(34),
                              ),
                              child: const Text('Keep'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _delete(item),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(34),
                              ),
                              child: const Text('Delete'),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _reviewOrganizer(PendingOrganizer o, bool approve) async {
    String? reason;
    if (!approve) {
      final controller = TextEditingController();
      reason = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Alasan penolakan'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLines: 3,
            decoration: const InputDecoration(hintText: 'Wajib diisi'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(88, 40)),
              onPressed: () {
                final text = controller.text.trim();
                if (text.isNotEmpty) Navigator.pop(dialogContext, text);
              },
              child: const Text('Kirim'),
            ),
          ],
        ),
      );
      controller.dispose();
      if (reason == null) return;
    }
    await _act('org-${o.id}', () async {
      await AdminModerationService.reviewOrganizer(
        o.id,
        approve: approve,
        reason: reason,
      );
      return approve ? '${o.name} disetujui.' : '${o.name} ditolak.';
    });
  }

  Widget _organizerCard(PendingOrganizer o) {
    final busy = _busy.contains('org-${o.id}');
    return AdminCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AdminInitials(name: o.name),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      o.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '${o.applicant} · ${o.email}',
                      style: const TextStyle(
                        color: AdminColors.blue,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            o.description,
            style: const TextStyle(color: AdminColors.muted, fontSize: 12),
          ),
          if (o.document.isNotEmpty) ...[
            const SizedBox(height: 4),
            SelectableText(
              'Dokumen: ${o.document}',
              style: const TextStyle(color: AdminColors.muted, fontSize: 11),
            ),
          ],
          const SizedBox(height: 12),
          if (busy)
            const LinearProgressIndicator()
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _reviewOrganizer(o, false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(36),
                    ),
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: () => _reviewOrganizer(o, true),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(36),
                    ),
                    child: const Text('Setujui'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
    child: Text(
      text,
      style: const TextStyle(
        color: AdminColors.navy,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _reload,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          const AdminPageTitle(
            title: 'Moderasi Postingan',
            subtitle: 'Tinjau dan kelola postingan bermasalah.',
          ),
          FutureBuilder<List<ReportedSeminar>>(
            future: _reports,
            builder: (context, snap) {
              if (snap.connectionState != ConnectionState.done &&
                  !snap.hasData) {
                return const Padding(
                  padding: EdgeInsets.only(top: 60),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (snap.hasError) {
                return AdminEmptyState(
                  icon: Icons.cloud_off_outlined,
                  message: 'Gagal memuat laporan.\n${_errorText(snap.error!)}',
                  onRetry: _reload,
                );
              }
              final items = snap.data ?? [];
              if (items.isEmpty) {
                return const AdminEmptyState(
                  icon: Icons.verified_outlined,
                  message: 'Tidak ada postingan yang dilaporkan.',
                );
              }
              return Column(children: items.map(_reportCard).toList());
            },
          ),
          FutureBuilder<List<PendingOrganizer>>(
            future: _organizers,
            builder: (context, snap) {
              final items = snap.data ?? [];
              if (items.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _sectionLabel('Pengajuan Penyelenggara (${items.length})'),
                  ...items.map(_organizerCard),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
