import 'package:flutter/material.dart';

import '../../services/organizer_seminar_service.dart';
import '../../services/organizer_dashboard_service.dart';
import 'buat_seminar_page.dart';
import 'peserta_page.dart';
import 'verifikasi_pembayaran_page.dart';
import 'materi_seminar_page.dart';
import 'sertificate_seminar_page.dart';
import 'review_list_page.dart';

class KelolaSeminarHomePage extends StatefulWidget {
  const KelolaSeminarHomePage({super.key});

  @override
  State<KelolaSeminarHomePage> createState() => _KelolaSeminarHomePageState();
}

class _KelolaSeminarHomePageState extends State<KelolaSeminarHomePage> {
  final OrganizerSeminarService _service = OrganizerSeminarService();
  final OrganizerDashboardService _dashboardService = OrganizerDashboardService();
  OrganizerDashboardStats? _dashboardStats;
  bool _isStatsLoading = true;
  String? _statsError;
  int _loadVersion = 0;

  List<Map<String, dynamic>> _seminars = [];

  bool _isLoading = true;
  String? _errorMessage;

  // =====================================================
  // INITIALIZATION
  // =====================================================

  @override
  void initState() {
    super.initState();
    _loadSeminars();
  }

  Future<void> _loadSeminars() async {
    if (!mounted) return;

    final version = ++_loadVersion;
    setState(() {
      _isLoading = true;
      _isStatsLoading = true;
      _errorMessage = null;
      _statsError = null;
      _dashboardStats = null;
    });

    try {
      final data = await _service.getMySeminars();

      if (!mounted || version != _loadVersion) return;

      setState(() {
        _seminars = data;
        _isLoading = false;
      });

      try {
        final stats = await _dashboardService.getStats(data);
        if (!mounted || version != _loadVersion) return;
        setState(() {
          _dashboardStats = stats;
          _isStatsLoading = false;
        });
      } catch (error) {
        if (!mounted || version != _loadVersion) return;
        debugPrint('Gagal memuat statistik organizer: $error');
        setState(() {
          _statsError = 'Statistik belum dapat dimuat. Tarik untuk menyegarkan.';
          _isStatsLoading = false;
        });
      }
    } catch (error) {
      if (!mounted || version != _loadVersion) return;

      setState(() {
        _errorMessage = error.toString();
        _isLoading = false;
        _isStatsLoading = false;
      });
    }
  }

  // =====================================================
  // CREATE SEMINAR
  // =====================================================

  Future<void> _openCreateSeminar() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(builder: (_) => const BuatSeminarPage()),
    );

    if (!mounted) return;

    if (result == true) {
      await _loadSeminars();
    }
  }

  Future<void> _openEditSeminar(Map<String, dynamic> seminar) async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => BuatSeminarPage(seminar: seminar),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      await _loadSeminars();
    }
  }

  Future<void> _confirmDeleteSeminar(
    BuildContext sheetContext,
    Map<String, dynamic> seminar,
  ) async {
    final confirmed = await showDialog<bool>(
      context: sheetContext,
      builder: (dialogContext) {
        final dialogColors = Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          backgroundColor: dialogColors.surface,
          title: const Text('Hapus Seminar?'),
          content: Text(
            'Apakah kamu yakin ingin menghapus '
            '"${seminar['title'] ?? 'seminar ini'}"?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              style: TextButton.styleFrom(foregroundColor: dialogColors.error),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    if (sheetContext.mounted) {
      Navigator.pop(sheetContext);
    }

    try {
      final rawId = seminar['seminar_id'];
      final seminarId = rawId is num
          ? rawId.toInt()
          : int.tryParse(rawId?.toString() ?? '');

      if (seminarId == null) {
        throw Exception('ID seminar tidak valid.');
      }

      final permanentlyDeleted = await _service.deleteSeminar(seminarId);

      await _loadSeminars();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            permanentlyDeleted
                ? 'Seminar berhasil dihapus.'
                : 'Seminar memiliki pendaftaran atau materi, '
                      'sehingga statusnya diubah menjadi Dibatalkan.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menghapus seminar: $error'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // =====================================================
  // QUICK ACCESS ACTIONS
  // =====================================================

  void _showComingSoon(String feature) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Fitur $feature sedang dalam tahap integrasi.'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // NAVIGASI VERIFIKASI PEMBAYARAN
  Future<void> _openVerification() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const VerifikasiPembayaranPage()),
    );
    if (!mounted) return;
    await _loadSeminars();
  }

  // NAVIGASI PESERTA
  Future<void> _openParticipants() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const PesertaPage()),
    );

    if (!mounted) return;

    await _loadSeminars();
  }

 void _openMaterials() {
  Navigator.push<void>(
    context,
    MaterialPageRoute<void>(
      builder: (_) => const KelolaMateriPage(),
    ),
  );
}

  // NAVIGASI SERTIFIKAT
  void _openCertificates() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => const KelolaSertifikatPage()),
    );
  }

  
 // NAVIGASI ULASAN
void _openReviews() {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => const ReviewListPage(),
    ),
  );
}

  // =====================================================
  // DATA HELPERS
  // =====================================================

  DateTime? _getDate(Map<String, dynamic> seminar, String column) {
    final value = seminar[column];

    if (value == null) return null;

    if (value is DateTime) {
      return value.toLocal();
    }

    return DateTime.tryParse(value.toString())?.toLocal();
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'Jadwal belum tersedia';

    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return '${date.day} ${months[date.month - 1]} '
        '${date.year}';
  }

  String _formatUpcomingDate(Map<String, dynamic> seminar) {
    final date = _getDate(seminar, 'start_datetime');

    if (date == null) return 'Jadwal belum tersedia';

    return '${date.day} ${_monthName(date.month)} '
        '${date.year} • ${_eventInfo(seminar)}';
  }

  String _monthName(int month) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];

    return months[month - 1];
  }

  String _eventInfo(Map<String, dynamic> seminar) {
    final type = (seminar['event_type'] ?? '').toString().toLowerCase();

    final location = (seminar['location'] ?? '').toString().trim();

    final platform = (seminar['online_platform'] ?? '').toString().trim();

    if (type == 'online') {
      return platform.isEmpty ? 'Online' : platform;
    }

    if (type == 'hybrid') {
      final values = [
        location,
        platform,
      ].where((value) => value.isNotEmpty).toList();

      return values.isEmpty ? 'Hybrid' : values.join(' • ');
    }

    return location.isEmpty ? 'Offline' : location;
  }

  String _categoryName(Map<String, dynamic> seminar) {
    final category = seminar['categories'];

    if (category is Map) {
      return category['category_name']?.toString() ?? 'Umum';
    }

    if (category is List && category.isNotEmpty) {
      final first = category.first;

      if (first is Map) {
        return first['category_name']?.toString() ?? 'Umum';
      }
    }

    return 'Umum';
  }

  // =====================================================
  // UPCOMING SEMINARS
  // =====================================================

  List<Map<String, dynamic>> get _upcomingSeminars {
    final now = DateTime.now();

    final result = _seminars.where((seminar) {
      final status = (seminar['status'] ?? '').toString().toLowerCase();

      final start = _getDate(seminar, 'start_datetime');
      final end = _getDate(seminar, 'end_datetime');

      if (status == 'published') {
        return start != null && start.isAfter(now);
      }

      if (status == 'ongoing') {
        return end != null && end.isAfter(now);
      }

      return false;
    }).toList();

    result.sort((a, b) {
      final dateA = _getDate(a, 'start_datetime');
      final dateB = _getDate(b, 'start_datetime');

      if (dateA == null) return 1;
      if (dateB == null) return -1;

      return dateA.compareTo(dateB);
    });

    return result;
  }

  // =====================================================
  // OPEN ALL SEMINARS
  // =====================================================

  Future<void> _openMySeminars() async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final colors = Theme.of(sheetContext).colorScheme;

        return SafeArea(
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.72,
            child: Column(
              children: [
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Acara Saya',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
                Expanded(
                  child: _seminars.isEmpty
                      ? const Center(child: Text('Belum ada seminar.'))
                      : ListView.builder(
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          itemCount: _seminars.length,
                          itemBuilder: (context, index) {
                            final seminar = _seminars[index];

                            return Card(
                              color: colors.surface,
                              child: ListTile(
                                title: Text(
                                  seminar['title']?.toString() ?? 'Tanpa judul',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13,
                                  ),
                                ),
                                subtitle: Text(
                                  '${_statusLabel(seminar['status'].toString())}'
                                  ' • ${_formatDate(_getDate(seminar, 'start_datetime'))}',
                                  style: const TextStyle(fontSize: 10),
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  Navigator.pop(sheetContext);
                                  _showSeminarDetail(seminar);
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // SEMINAR DETAIL
  // =====================================================

  void _showSeminarDetail(Map<String, dynamic> seminar) {
    final colors = Theme.of(context).colorScheme;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        final poster = seminar['poster']?.toString();

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 5, 20, 25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (poster != null && poster.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Image.network(
                      poster,
                      height: 170,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),

                const SizedBox(height: 15),

                Text(
                  seminar['title']?.toString() ?? 'Tanpa judul',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 12),

                _detailRow(
                  'Status',
                  _statusLabel(seminar['status']?.toString() ?? ''),
                ),

                _detailRow('Kategori', _categoryName(seminar)),

                _detailRow(
                  'Tanggal',
                  _formatDate(_getDate(seminar, 'start_datetime')),
                ),

                _detailRow('Lokasi', _eventInfo(seminar)),

                _detailRow('Kuota', seminar['quota']?.toString() ?? '-'),

                _detailRow('Biaya', _formatPrice(seminar['price'])),

                const SizedBox(height: 15),

                const Text(
                  'Deskripsi',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                ),

                const SizedBox(height: 7),

                Text(
                  seminar['description']?.toString().isNotEmpty == true
                      ? seminar['description'].toString()
                      : 'Belum ada deskripsi.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: colors.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.pop(sheetContext);
                      await _openEditSeminar(seminar);
                    },
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    label: const Text(
                      'Edit Acara',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      _confirmDeleteSeminar(sheetContext, seminar);
                    },
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text(
                      'Hapus Seminar',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                      side: BorderSide(color: colors.error),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    child: const Text('Tutup'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _detailRow(String label, String value) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 95,
            child: Text(
              label,
              style: TextStyle(fontSize: 11, color: colors.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  String _formatPrice(dynamic value) {
    final price = value is num
        ? value
        : num.tryParse(value?.toString() ?? '') ?? 0;

    if (price == 0) return 'Gratis';

    return 'Rp ${price.toStringAsFixed(0)}';
  }

  String _statusLabel(String status) {
    switch (status.toLowerCase()) {
      case 'published':
        return 'Dipublikasikan';
      case 'draft':
        return 'Draft';
      case 'ongoing':
        return 'Berlangsung';
      case 'completed':
        return 'Selesai';
      case 'cancelled':
        return 'Dibatalkan';
      default:
        return status;
    }
  }

  // =====================================================
  // MAIN BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerLow,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadSeminars,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  _buildHeader(context),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_statsError != null) ...[
                          Text(
                            _statsError!,
                            style: TextStyle(
                              fontSize: 11,
                              color: colors.error,
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        _buildCreateButton(context),

                        const SizedBox(height: 24),

                        _buildQuickAccess(context),

                        const SizedBox(height: 27),

                        _buildUpcomingSection(context),

                        const SizedBox(height: 26),

                        _buildRecentRegistrations(context),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // HEADER + STATISTICS
  // =====================================================

  Widget _buildHeader(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 234,
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            height: 132,
            padding: const EdgeInsets.fromLTRB(24, 20, 20, 0),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.secondary, colors.primary],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Workspace Organizer',
                        style: TextStyle(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          color: colors.onPrimary,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Kelola Seminar',
                        style: TextStyle(
                          fontSize: 23,
                          fontWeight: FontWeight.w700,
                          color: colors.onPrimary,
                        ),
                      ),
                    ],
                  ),
                ),

                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: colors.onPrimary.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: IconButton(
                    tooltip: 'Notifikasi',
                    onPressed: () => _showComingSoon('Notifikasi'),
                    icon: Icon(
                      Icons.notifications_none_rounded,
                      color: colors.onPrimary,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // STATISTICS CARDS
          Positioned(
            top: 105,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        context,
                        value: _isLoading || _errorMessage != null
                            ? '—'
                            : _seminars.length.toString(),
                        label: 'Total seminar',
                        icon: Icons.calendar_month_outlined,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _statCard(
                        context,
                        value: _isStatsLoading
                            ? '—'
                            : (_dashboardStats?.registrants.toString() ?? '—'),
                        label: 'Pendaftar',
                        icon: Icons.people_outline,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 9),

                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        context,
                        value: _isStatsLoading
                            ? '—'
                            : (_dashboardStats?.attendees.toString() ?? '—'),
                        label: 'Peserta hadir',
                        icon: Icons.confirmation_num_outlined,
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: _statCard(
                        context,
                        value: _isStatsLoading
                            ? '—'
                            : (_dashboardStats?.pendingPayments.toString() ?? '—'),
                        label: 'Bayar tertunda',
                        icon: Icons.monetization_on_outlined,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCard(
    BuildContext context, {
    required String value,
    required String label,
    required IconData icon,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 57,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: colors.primary),
          ),

          const SizedBox(width: 8),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 8, color: colors.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // CREATE SEMINAR BUTTON
  // =====================================================

  Widget _buildCreateButton(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        onPressed: _openCreateSeminar,
        icon: const Icon(Icons.add_rounded, size: 22),
        label: const Text(
          'Buat Seminar Baru',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // QUICK ACCESS - SIX MENUS
  // =====================================================

  Widget _buildQuickAccess(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Akses cepat',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),

        const SizedBox(height: 13),

        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 1.15,
          children: [
            _quickAccessTile(
              context,
              icon: Icons.calendar_month_outlined,
              title: 'Acara saya',
              onTap: _openMySeminars,
            ),

            _quickAccessTile(
              context,
              icon: Icons.people_outline,
              title: 'Peserta',
              onTap: _openParticipants,
            ),

            _quickAccessTile(
              context,
              icon: Icons.account_balance_wallet_outlined,
              title: 'Verifikasi',
              onTap: _openVerification,
            ),

            _quickAccessTile(
              context,
              icon: Icons.workspace_premium_outlined,
              title: 'Sertifikat',
              onTap: _openCertificates,
            ),

            _quickAccessTile(
              context,
              icon: Icons.menu_book_outlined,
              title: 'Materi',
              onTap: _openMaterials,
            ),

            _quickAccessTile(
              context,
              icon: Icons.star_outline_rounded,
              title: 'Ulasan',
              onTap: _openReviews,
            ),
          ],
        ),
      ],
    );
  }

  Widget _quickAccessTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 37,
                height: 37,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: colors.primary, size: 20),
              ),

              const SizedBox(height: 8),

              Text(
                title,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // UPCOMING EVENTS
  // =====================================================

  Widget _buildUpcomingSection(BuildContext context) {
    final upcoming = _upcomingSeminars;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Acara mendatang',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),

            TextButton(
              onPressed: _openMySeminars,
              child: const Text(
                'Lihat semua',
                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),

        const SizedBox(height: 7),

        if (_isLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_errorMessage != null)
          _buildErrorCard(context)
        else if (upcoming.isEmpty)
          _buildEmptyUpcoming(context)
        else
          ...upcoming
              .take(3)
              .map(
                (seminar) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _upcomingCard(context, seminar),
                ),
              ),
      ],
    );
  }

  Widget _upcomingCard(BuildContext context, Map<String, dynamic> seminar) {
    final colors = Theme.of(context).colorScheme;

    final poster = seminar['poster']?.toString();

    final title = seminar['title']?.toString() ?? 'Tanpa judul';

    final status = seminar['status']?.toString() ?? '';

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: () => _showSeminarDetail(seminar),
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(11),
                child: SizedBox(
                  width: 68,
                  height: 73,
                  child: poster != null && poster.isNotEmpty
                      ? Image.network(
                          poster,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) =>
                              _posterPlaceholder(context),
                        )
                      : _posterPlaceholder(context),
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _activeBadge(context, status),

                    const SizedBox(height: 6),

                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 7),

                    Text(
                      _formatUpcomingDate(seminar),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 8,
                        color: colors.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Kuota ${seminar['quota'] ?? '-'} peserta',
                      style: TextStyle(
                        fontSize: 8,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 5),

              Icon(
                Icons.chevron_right_rounded,
                color: colors.onSurface,
                size: 24,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _activeBadge(BuildContext context, String status) {
    final colors = Theme.of(context).colorScheme;

    final isOngoing = status.toLowerCase() == 'ongoing';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isOngoing ? 'BERLANGSUNG' : 'AKTIF',
        style: TextStyle(
          fontSize: 7,
          fontWeight: FontWeight.w800,
          color: colors.onTertiaryContainer,
        ),
      ),
    );
  }

  Widget _posterPlaceholder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      color: colors.surfaceContainerHighest,
      child: Icon(
        Icons.image_outlined,
        color: colors.onSurfaceVariant,
        size: 27,
      ),
    );
  }

  Widget _buildEmptyUpcoming(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            Icons.event_available_outlined,
            size: 32,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 9),
          const Text(
            'Belum ada acara mendatang',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 5),
          Text(
            'Seminar yang sudah dipublikasikan akan muncul di sini.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 9, color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(Icons.cloud_off_outlined, color: colors.error, size: 30),
          const SizedBox(height: 8),
          const Text(
            'Gagal memuat seminar',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _loadSeminars,
            icon: const Icon(Icons.refresh),
            label: const Text('Coba lagi'),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // RECENT REGISTRATIONS
  // =====================================================

  Widget _buildRecentRegistrations(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pendaftaran terbaru',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),

        const SizedBox(height: 12),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.45),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(Icons.people_outline, color: colors.primary),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Informasi pendaftaran',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Data peserta akan ditampilkan di sini '
                      'setelah integrasi akses pendaftaran selesai.',
                      style: TextStyle(
                        fontSize: 9,
                        height: 1.4,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
