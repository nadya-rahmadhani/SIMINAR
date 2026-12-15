
import 'package:flutter/material.dart';

import '../../services/organizer_peserta_service.dart';

class DetailPesertaPage extends StatefulWidget {
  final Map<String, dynamic> seminar;

  const DetailPesertaPage({
    super.key,
    required this.seminar,
  });

  @override
  State<DetailPesertaPage> createState() => _DetailPesertaPageState();
}

class _DetailPesertaPageState extends State<DetailPesertaPage> {
  final OrganizerPesertaService _service = OrganizerPesertaService();
  final TextEditingController _searchController = TextEditingController();

  List<Map<String, dynamic>> _participants = [];

  final Set<int> _savingAttendance = <int>{};

  bool _isLoading = true;
  String? _errorMessage;

  String _selectedFilter = 'Semua';

  @override
  void initState() {
    super.initState();
    _loadParticipants();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int get _total => _participants.length;

  int get _verified => _participants
      .where(OrganizerPesertaService.isVerified)
      .length;

  int get _present => _participants
      .where(OrganizerPesertaService.isPresent)
      .length;

  Future<void> _loadParticipants() async {
    if (!mounted || _savingAttendance.isNotEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final rawId = widget.seminar['seminar_id'];
      final seminarId = rawId is num
          ? rawId.toInt()
          : int.tryParse(rawId?.toString() ?? '');

      if (seminarId == null) {
        throw Exception('ID seminar tidak valid.');
      }

      final result = await _service.getParticipants(seminarId);

      if (!mounted) return;

      setState(() {
        _participants = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _updateAttendance(
    Map<String, dynamic> participant,
    String status,
  ) async {
    final registrationId = int.tryParse(
      participant['registration_id'].toString(),
    );
    final seminarId = int.tryParse(widget.seminar['seminar_id'].toString());
    if (registrationId == null || seminarId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ID pendaftaran tidak valid.')),
      );
      return;
    }
    if (_savingAttendance.contains(registrationId)) return;

    setState(() => _savingAttendance.add(registrationId));
    try {
      final saved = await _service.updateAttendance(
        registrationId: registrationId,
        seminarId: seminarId,
        attendanceStatus: status,
      );
      if (!mounted) return;
      setState(() {
        _participants = _participants.map((row) {
          if (row['registration_id'].toString() == registrationId.toString()) {
            return {...row, 'attendance_status': saved};
          }
          return row;
        }).toList();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(saved == 'attended'
              ? 'Kehadiran disimpan: Hadir.'
              : 'Kehadiran disimpan: Alfa.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan kehadiran: $e')),
      );
    } finally {
      if (mounted) {
        setState(() => _savingAttendance.remove(registrationId));
      }
    }
  }

  List<Map<String, dynamic>> get _filteredParticipants {
    final keyword = _searchController.text.trim().toLowerCase();

    return _participants.where((participant) {
      final name =
          participant['participant_name']?.toString().toLowerCase() ?? '';

      final email =
          participant['participant_email']?.toString().toLowerCase() ?? '';

      final matchesSearch =
          keyword.isEmpty || name.contains(keyword) || email.contains(keyword);

      bool matchesFilter = true;

      if (_selectedFilter == 'Terverifikasi') {
        matchesFilter = OrganizerPesertaService.isVerified(participant);
      } else if (_selectedFilter == 'Hadir') {
        matchesFilter = OrganizerPesertaService.isPresent(participant);
      }

      return matchesSearch && matchesFilter;
    }).toList();
  }

  DateTime? _date(dynamic value) {
    if (value == null) return null;
    return DateTime.tryParse(value.toString())?.toLocal();
  }

  String _formatDate(dynamic value) {
    final date = _date(value);

    if (date == null) return '-';

    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'Mei', 'Jun', 'Jul', 'Agu',
      'Sep', 'Okt', 'Nov', 'Des',
    ];

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerLow,
      appBar: AppBar(
        title: const Text(
          'Daftar Peserta',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        backgroundColor: colors.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.cloud_off_outlined,
                size: 40,
                color: colors.error,
              ),
              const SizedBox(height: 12),
              const Text(
                'Gagal memuat peserta',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10,
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: _loadParticipants,
                icon: const Icon(Icons.refresh),
                label: const Text('Coba lagi'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadParticipants,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 15, 20, 30),
        children: [
          _buildSeminarInfo(context),

          const SizedBox(height: 18),

          _buildStatistics(context),

          const SizedBox(height: 22),

          const Text(
            'Daftar Peserta',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 12),

          _buildSearch(context),

          const SizedBox(height: 13),

          _buildFilters(context),

          const SizedBox(height: 15),

          if (_filteredParticipants.isEmpty)
            _emptyParticipants(context)
          else
            ..._filteredParticipants.map(
              (participant) => Padding(
                padding: const EdgeInsets.only(bottom: 11),
                child: _participantCard(context, participant),
              ),
            ),
        ],
      ),
    );
  }

  // =====================================================
  // INFORMASI SEMINAR
  // =====================================================

  Widget _buildSeminarInfo(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final title =
        widget.seminar['title']?.toString() ?? 'Tanpa judul';

    final poster =
        widget.seminar['poster']?.toString() ?? '';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 75,
              height: 85,
              child: poster.isNotEmpty
                  ? Image.network(
                      poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) =>
                          _posterPlaceholder(context),
                    )
                  : _posterPlaceholder(context),
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'INFORMASI ACARA',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1,
                    fontWeight: FontWeight.w800,
                    color: colors.primary,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  title,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 8),

                Row(
                  children: [
                    Icon(
                      Icons.calendar_today_outlined,
                      size: 12,
                      color: colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      _formatDate(widget.seminar['start_datetime']),
                      style: TextStyle(
                        fontSize: 9,
                        color: colors.onSurfaceVariant,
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

  Widget _posterPlaceholder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      color: colors.surfaceContainerHighest,
      child: Icon(
        Icons.image_outlined,
        color: colors.onSurfaceVariant,
      ),
    );
  }

  // =====================================================
  // STATISTIK
  // =====================================================

  Widget _buildStatistics(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _statCard(
            context,
            value: _total,
            label: 'Semua',
            icon: Icons.people_outline,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _statCard(
            context,
            value: _verified,
            label: 'Terverifikasi',
            icon: Icons.verified_outlined,
            color: Theme.of(context).colorScheme.tertiary,
          ),
        ),

        const SizedBox(width: 8),

        Expanded(
          child: _statCard(
            context,
            value: _present,
            label: 'Hadir',
            icon: Icons.how_to_reg_outlined,
            color: Theme.of(context).colorScheme.secondary,
          ),
        ),
      ],
    );
  }

  Widget _statCard(
    BuildContext context, {
    required int value,
    required String label,
    required IconData icon,
    required Color color,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        vertical: 13,
        horizontal: 7,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 19),
          const SizedBox(height: 7),
          Text(
            value.toString(),
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // SEARCH
  // =====================================================

  Widget _buildSearch(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return TextField(
      controller: _searchController,
      onChanged: (_) => setState(() {}),
      decoration: InputDecoration(
        hintText: 'Cari nama atau email peserta...',
        prefixIcon: const Icon(Icons.search),
        filled: true,
        fillColor: colors.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(
            color: colors.outlineVariant.withValues(alpha: 0.4),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(13),
          borderSide: BorderSide(color: colors.primary),
        ),
      ),
    );
  }

  // =====================================================
  // FILTER PESERTA
  // =====================================================

  Widget _buildFilters(BuildContext context) {
    return Wrap(
      spacing: 7,
      runSpacing: 7,
      children: [
        _filterChip(
          context,
          'Semua',
          _total,
        ),
        _filterChip(
          context,
          'Terverifikasi',
          _verified,
        ),
        _filterChip(
          context,
          'Hadir',
          _present,
        ),
      ],
    );
  }

  Widget _filterChip(
    BuildContext context,
    String label,
    int count,
  ) {
    final colors = Theme.of(context).colorScheme;
    final selected = _selectedFilter == label;

    return ChoiceChip(
      label: Text('$label ($count)'),
      selected: selected,
      onSelected: (_) {
        setState(() {
          _selectedFilter = label;
        });
      },
      selectedColor: colors.primaryContainer,
      backgroundColor: colors.surface,
      side: BorderSide(
        color: selected
            ? colors.primary
            : colors.outlineVariant,
      ),
      labelStyle: TextStyle(
        fontSize: 9,
        fontWeight: FontWeight.w700,
        color: selected
            ? colors.onPrimaryContainer
            : colors.onSurfaceVariant,
      ),
      showCheckmark: false,
    );
  }

  // =====================================================
  // KARTU PESERTA
  // =====================================================

  Widget _participantCard(
    BuildContext context,
    Map<String, dynamic> participant,
  ) {
    final colors = Theme.of(context).colorScheme;

    final name =
        participant['participant_name']?.toString() ?? '-';

    final email =
        participant['participant_email']?.toString() ?? '-';

    final phone =
        participant['participant_phone']?.toString() ?? '-';

    final verified =
        OrganizerPesertaService.isVerified(participant);

    final present =
        OrganizerPesertaService.isPresent(participant);

    final paymentLabel =
        OrganizerPesertaService.paymentLabel(participant);

    final attendanceLabel =
        OrganizerPesertaService.attendanceLabel(participant);
    final absent = participant['attendance_status'] == 'absent';
    final registrationId = int.tryParse(
      participant['registration_id'].toString(),
    );
    final saving = _savingAttendance.contains(registrationId);
    final canEdit = registrationId != null &&
        participant['registration_status'] == 'registered' && !saving;

    final firstLetter =
        name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();

    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: colors.primaryContainer,
                child: Text(
                  firstLetter,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 9,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          _infoRow(
            context,
            Icons.phone_outlined,
            phone,
          ),

          const SizedBox(height: 10),

          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: [
              _statusBadge(
                context,
                paymentLabel,
                verified
                    ? colors.tertiaryContainer
                    : OrganizerPesertaService.isPending(participant)
                        ? colors.primaryContainer
                        : colors.errorContainer,
                verified
                    ? colors.onTertiaryContainer
                    : OrganizerPesertaService.isPending(participant)
                        ? colors.onPrimaryContainer
                        : colors.onErrorContainer,
              ),

              _statusBadge(
                context,
                attendanceLabel,
                present
                    ? colors.tertiaryContainer
                    : absent
                        ? colors.errorContainer
                        : colors.surfaceContainerHighest,
                present
                    ? colors.onTertiaryContainer
                    : absent
                        ? colors.onErrorContainer
                        : colors.onSurfaceVariant,
              ),
            ],
          ),

          const SizedBox(height: 9),

          Text(
            'Tanggal daftar: ${_formatDate(participant['registration_date'])}',
            style: TextStyle(
              fontSize: 8,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 10),
          Divider(color: colors.outlineVariant),
          const SizedBox(height: 4),
          const Text(
            'Status Kehadiran',
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: canEdit && !present
                      ? () => _updateAttendance(participant, 'attended')
                      : null,
                  icon: const Icon(Icons.check_circle_outline, size: 16),
                  label: const Text('Hadir'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.tertiary,
                    disabledForegroundColor: present
                        ? colors.onTertiaryContainer
                        : colors.onSurfaceVariant,
                    disabledBackgroundColor: present
                        ? colors.tertiaryContainer
                        : null,
                    side: BorderSide(color: colors.tertiary),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: canEdit && !absent
                      ? () => _updateAttendance(participant, 'absent')
                      : null,
                  icon: const Icon(Icons.cancel_outlined, size: 16),
                  label: const Text('Alfa'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.error,
                    disabledForegroundColor: absent
                        ? colors.onErrorContainer
                        : colors.onSurfaceVariant,
                    disabledBackgroundColor: absent
                        ? colors.errorContainer
                        : null,
                    side: BorderSide(color: colors.error),
                  ),
                ),
              ),
            ],
          ),
          if (saving) const LinearProgressIndicator(),
        ],
      ),
    );
  }

  Widget _infoRow(
    BuildContext context,
    IconData icon,
    String value,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          icon,
          size: 13,
          color: colors.onSurfaceVariant,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 9,
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Widget _statusBadge(
    BuildContext context,
    String label,
    Color background,
    Color foreground,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 8,
          fontWeight: FontWeight.w700,
          color: foreground,
        ),
      ),
    );
  }

  Widget _emptyParticipants(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(
            Icons.people_outline,
            size: 38,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          const Text(
            'Peserta tidak ditemukan',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            'Belum ada peserta pada klasifikasi ini.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 9,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
