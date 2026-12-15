import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/organizer_material_service.dart';

class KelolaSertifikatPage extends StatefulWidget {
  const KelolaSertifikatPage({super.key});

  @override
  State<KelolaSertifikatPage> createState() => _KelolaSertifikatPageState();
}

class _KelolaSertifikatPageState extends State<KelolaSertifikatPage> {
  final _service = OrganizerMaterialService();
  List<Map<String, dynamic>> _seminars = [];
  List<Map<String, dynamic>> _certificates = [];
  int? _selectedSeminarId;
  bool _loadingSeminars = true;
  bool _loadingCertificates = false;
  String? _seminarError;
  String? _certificateError;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _loadSeminars();
  }

  int? _toInt(dynamic value) => int.tryParse(value.toString());

  Future<void> _loadSeminars() async {
    setState(() { _loadingSeminars = true; _seminarError = null; });
    try {
      final seminars = (await _service.getMySeminars())
          .where((row) => _toInt(row['seminar_id']) != null).toList();
      if (!mounted) return;
      final previous = _selectedSeminarId;
      final selected = seminars.any((row) => _toInt(row['seminar_id']) == previous)
          ? previous : seminars.isEmpty ? null : _toInt(seminars.first['seminar_id']);
      setState(() {
        _seminars = seminars;
        _selectedSeminarId = selected;
        _certificates = [];
        _loadingSeminars = false;
        _loadingCertificates = selected != null;
      });
      if (selected != null) await _loadCertificates(selected);
    } catch (error) {
      if (!mounted) return;
      setState(() { _seminarError = error.toString(); _loadingSeminars = false; });
    }
  }

  Future<void> _loadCertificates(int seminarId) async {
    final request = ++_requestId;
    setState(() { _loadingCertificates = true; _certificateError = null; });
    try {
      final data = await _service.getIssuedCertificates(seminarId);
      if (!mounted || request != _requestId || _selectedSeminarId != seminarId) return;
      setState(() { _certificates = data; _loadingCertificates = false; });
    } catch (error) {
      if (!mounted || request != _requestId || _selectedSeminarId != seminarId) return;
      setState(() { _certificateError = error.toString(); _loadingCertificates = false; });
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  String _formatDate(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');

    if (date == null) return 'Tanggal tidak tersedia';

    final local = date.toLocal();

    return '${local.day.toString().padLeft(2, '0')}/'
        '${local.month.toString().padLeft(2, '0')}/'
        '${local.year}';
  }

  Future<void> _openCertificate(Map<String, dynamic> certificate) async {
    try {
      final signedUrl = await _service.getCertificateSignedUrl(certificate);

      final success = await launchUrl(
        Uri.parse(signedUrl),
        mode: LaunchMode.externalApplication,
      );

      if (!success) {
        _showMessage('Tidak dapat membuka sertifikat.');
      }
    } catch (error) {
      _showMessage('Gagal membuka sertifikat: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: AppBar(
        title: const Text('Sertifikat', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: colors.surface,
        foregroundColor: colors.onSurface,
        elevation: 0,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    final colors = Theme.of(context).colorScheme;
    if (_loadingSeminars) return const Center(child: CircularProgressIndicator());
    if (_seminarError != null) return _buildError(_seminarError!, _loadSeminars);
    if (_seminars.isEmpty) return _buildEmpty(Icons.event_busy_outlined,
        'Belum Ada Seminar', 'Sertifikat akan tampil untuk seminar milikmu.');
    final seminarId = _selectedSeminarId!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Pilih acara', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              DropdownButtonFormField<int>(
                initialValue: seminarId,
                isExpanded: true,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: colors.surfaceContainerHighest.withValues(alpha: 0.35),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                ),
                items: _seminars.map((row) => DropdownMenuItem<int>(
                  value: _toInt(row['seminar_id'])!,
                  child: Text(row['title']?.toString() ?? 'Tanpa Judul', overflow: TextOverflow.ellipsis),
                )).toList(),
                onChanged: (id) {
                  if (id == null || id == _selectedSeminarId) return;
                  setState(() { _selectedSeminarId = id; _certificates = []; });
                  _loadCertificates(id);
                },
              ),
              const SizedBox(height: 12),
              Text('Daftar sertifikat peserta yang sudah diterbitkan.',
                  style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12)),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
          child: Row(children: [
            Expanded(child: Text('Daftar Sertifikat (${_certificates.length})',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
            IconButton(tooltip: 'Muat ulang',
                onPressed: _loadingCertificates ? null : () => _loadCertificates(seminarId),
                icon: const Icon(Icons.refresh)),
          ]),
        ),
        Expanded(
          child: _loadingCertificates ? const Center(child: CircularProgressIndicator())
              : _certificateError != null ? _buildError(_certificateError!, () => _loadCertificates(seminarId))
              : RefreshIndicator(
                  onRefresh: () => _loadCertificates(seminarId),
                  child: _certificates.isEmpty
                      ? ListView(physics: const AlwaysScrollableScrollPhysics(), children: [
                          SizedBox(height: 280, child: _buildEmpty(Icons.workspace_premium_outlined,
                              'Belum Ada Sertifikat', 'Sertifikat akan muncul setelah peserta melakukan generate sertifikat.')),
                        ])
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: _certificates.length,
                          itemBuilder: (_, index) => _buildCertificateCard(_certificates[index]),
                        ),
                ),
        ),
      ],
    );
  }

  Widget _buildCertificateCard(Map<String, dynamic> certificate) {
    final colors = Theme.of(context).colorScheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 1,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.5)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            CircleAvatar(backgroundColor: colors.primaryContainer,
                child: Icon(Icons.workspace_premium_outlined, color: colors.onPrimaryContainer)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(certificate['participant_name']?.toString() ?? '-',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 4),
              Text(certificate['participant_email']?.toString() ?? '-',
                  style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
            ])),
          ]),
          const SizedBox(height: 14),
          Text('Nomor: ${certificate['certificate_number'] ?? '-'}',
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
          const SizedBox(height: 4),
          Text('Diterbitkan: ${_formatDate(certificate['issued_at'])}',
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant)),
          const SizedBox(height: 12),
          Align(alignment: Alignment.centerRight, child: OutlinedButton.icon(
            onPressed: () => _openCertificate(certificate),
            icon: const Icon(Icons.visibility_outlined, size: 18),
            label: const Text('Lihat Sertifikat'),
          )),
        ]),
      ),
    );
  }

  // =====================================================
  // EMPTY STATE
  // =====================================================

  Widget _buildEmpty(IconData icon, String title, String description) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 58, color: colors.primary),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // ERROR STATE
  // =====================================================

  Widget _buildError(String message, VoidCallback onRetry) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, color: colors.error, size: 44),
            const SizedBox(height: 12),
            const Text(
              'Terjadi Kesalahan',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
