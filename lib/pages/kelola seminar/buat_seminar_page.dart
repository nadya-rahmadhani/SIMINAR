
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// =====================================================
// SCREEN BUAT SEMINAR

class BuatSeminarPage extends StatefulWidget {
  const BuatSeminarPage({super.key});

  @override
  State<BuatSeminarPage> createState() => _BuatSeminarPageState();
}

class _BuatSeminarPageState extends State<BuatSeminarPage> {
  final _formKey = GlobalKey<FormState>();

  // ===================================================
  // TEXT CONTROLLER
  // ===================================================

  final _judulController = TextEditingController();
  final _deskripsiController = TextEditingController();
  final _pembicaraController = TextEditingController();
  final _penyelenggaraController = TextEditingController();
  final _lokasiController = TextEditingController();
  final _kuotaController = TextEditingController();
  final _biayaController = TextEditingController();

  // ===================================================
  // STATE FORM
  // ===================================================

  String _kategori = 'Teknologi';

  bool _isOnline = false;

  DateTime? _tanggal;
  TimeOfDay? _waktu;

  final List<String> _kategoriList = [
    'Teknologi',
    'Bisnis',
    'Desain',
    'Pendidikan',
    'Kesehatan',
    'Lainnya',
  ];

  // ===================================================
  // HAPUS CONTROLLER SAAT HALAMAN DITUTUP
  // ===================================================

  @override
  void dispose() {
    _judulController.dispose();
    _deskripsiController.dispose();
    _pembicaraController.dispose();
    _penyelenggaraController.dispose();
    _lokasiController.dispose();
    _kuotaController.dispose();
    _biayaController.dispose();

    super.dispose();
  }

  // ===================================================
  // SNACKBAR
  // ===================================================

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ===================================================
  // FORMAT TANGGAL
  // ===================================================

  String _formatTanggal(DateTime date) {
    const bulan = [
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

    return '${date.day} ${bulan[date.month - 1]} ${date.year}';
  }

  // ===================================================
  // FORMAT WAKTU
  // ===================================================

  String _formatWaktu(TimeOfDay time) {
    final jam = time.hour.toString().padLeft(2, '0');
    final menit = time.minute.toString().padLeft(2, '0');

    return '$jam.$menit WIB';
  }

  // ===================================================
  // PILIH TANGGAL
  // ===================================================

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();

    final result = await showDatePicker(
      context: context,
      initialDate: _tanggal ?? now,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );

    if (result != null && mounted) {
      setState(() {
        _tanggal = result;
      });
    }
  }

  // ===================================================
  // PILIH WAKTU
  // ===================================================

  Future<void> _pilihWaktu() async {
    final result = await showTimePicker(
      context: context,
      initialTime: _waktu ?? TimeOfDay.now(),
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            alwaysUse24HourFormat: true,
          ),
          child: child!,
        );
      },
    );

    if (result != null && mounted) {
      setState(() {
        _waktu = result;
      });
    }
  }

  // ===================================================
  // SIMPAN DRAFT - BELUM KE SUPABASE
  // ===================================================

  void _simpanDraft() {
    _showMessage(
      'Mode frontend: draft belum tersimpan ke Supabase.',
    );
  }

  // ===================================================
  // PUBLIKASIKAN - VALIDASI FORM
  // ===================================================

  void _publikasikan() {
    // Cek semua input wajib
    if (!_formKey.currentState!.validate()) {
      _showMessage(
        'Lengkapi data seminar terlebih dahulu.',
      );
      return;
    }

    // Cek tanggal dan waktu
    if (_tanggal == null || _waktu == null) {
      _showMessage(
        'Pilih tanggal dan waktu seminar.',
      );
      return;
    }

    // Cek apakah jadwal sudah lewat
    final jadwal = DateTime(
      _tanggal!.year,
      _tanggal!.month,
      _tanggal!.day,
      _waktu!.hour,
      _waktu!.minute,
    );

    if (jadwal.isBefore(DateTime.now())) {
      _showMessage(
        'Jadwal seminar tidak boleh di masa lalu.',
      );
      return;
    }

    // Simulasi publikasi
    // Belum menyimpan ke tabel seminars
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final colors =
            Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          title: Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                color: colors.primary,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Form sudah lengkap',
                ),
              ),
            ],
          ),

          content: Text(
            'Seminar "${_judulController.text.trim()}" '
            'sudah lolos validasi form.\n\n'
            'Ini masih tahap frontend. '
            'Seminar belum dipublikasikan '
            'atau disimpan ke Supabase.',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Mengerti'),
            ),
          ],
        );
      },
    );
  }

  // ===================================================
  // BUILD HALAMAN
  // ===================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerLow,

      // =================================================
      // APP BAR
      // =================================================

      appBar: AppBar(
        backgroundColor: colors.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),

        title: Text(
          'Buat Seminar',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: colors.onSurface,
          ),
        ),

        actions: [
          TextButton(
            onPressed: _simpanDraft,
            child: Text(
              'Simpan Draft',
              style: TextStyle(
                color: colors.primary,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),

      // =================================================
      // FORM SATU HALAMAN SCROLL
      // =================================================

      body: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 430,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                20,
                20,
                20,
                32,
              ),
              child: Form(
                key: _formKey,

                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    // =================================
                    // UPLOAD BANNER
                    // =================================

                    _bannerUpload(context),

                    const SizedBox(height: 24),

                    // =================================
                    // JUDUL ACARA
                    // =================================

                    _inputField(
                      context,
                      label: 'Judul acara',
                      hint: 'Masukkan judul seminar',
                      controller: _judulController,
                      requiredField: true,
                    ),

                    const SizedBox(height: 19),

                    // =================================
                    // KATEGORI
                    // =================================

                    _label(context, 'Kategori'),

                    const SizedBox(height: 9),

                    DropdownButtonFormField<String>(
                      initialValue: _kategori,
                      isExpanded: true,
                      decoration: _inputDecoration(context),

                      items: _kategoriList.map((kategori) {
                        return DropdownMenuItem<String>(
                          value: kategori,
                          child: Text(kategori),
                        );
                      }).toList(),

                      onChanged: (value) {
                        if (value != null) {
                          setState(() {
                            _kategori = value;
                          });
                        }
                      },
                    ),

                    const SizedBox(height: 19),

                    // =================================
                    // DESKRIPSI
                    // =================================

                    _inputField(
                      context,
                      label: 'Deskripsi',
                      hint:
                          'Ceritakan manfaat dan detail acaramu...',
                      controller: _deskripsiController,
                      maxLines: 4,
                      requiredField: true,
                    ),

                    const SizedBox(height: 19),

                    // =================================
                    // PEMBICARA
                    // =================================

                    _inputField(
                      context,
                      label: 'Pembicara',
                      hint: 'Nama pembicara',
                      controller: _pembicaraController,
                      requiredField: true,
                    ),

                    const SizedBox(height: 19),

                    // =================================
                    // PENYELENGGARA
                    // =================================

                    _inputField(
                      context,
                      label: 'Penyelenggara',
                      hint: 'Nama penyelenggara seminar',
                      controller: _penyelenggaraController,
                      requiredField: true,
                    ),

                    const SizedBox(height: 19),

                    // =================================
                    // TANGGAL DAN WAKTU
                    // =================================

                    Row(
                      children: [
                        Expanded(
                          child: _dateTimeField(
                            context,
                            label: 'Tanggal',
                            text: _tanggal == null
                                ? 'Pilih tanggal'
                                : _formatTanggal(_tanggal!),
                            icon:
                                Icons.calendar_month_outlined,
                            onTap: _pilihTanggal,
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: _dateTimeField(
                            context,
                            label: 'Waktu',
                            text: _waktu == null
                                ? 'Pilih waktu'
                                : _formatWaktu(_waktu!),
                            icon:
                                Icons.access_time_outlined,
                            onTap: _pilihWaktu,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 19),

                    // =================================
                    // OFFLINE / ONLINE
                    // =================================

                    _modeSelector(context),

                    const SizedBox(height: 19),

                    // =================================
                    // LOKASI / TAUTAN MEETING
                    // =================================

                    _inputField(
                      context,
                      label: _isOnline
                          ? 'Tautan meeting'
                          : 'Lokasi',
                      hint: _isOnline
                          ? 'Masukkan link Zoom atau Google Meet'
                          : 'Nama venue dan alamat',
                      controller: _lokasiController,
                      prefixIcon: _isOnline
                          ? Icons.link
                          : Icons.location_on_outlined,
                      requiredField: true,
                    ),

                    const SizedBox(height: 19),

                    // =================================
                    // KUOTA DAN BIAYA REGISTRASI
                    // =================================

                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _inputField(
                            context,
                            label: 'Kuota peserta',
                            hint: '250',
                            controller: _kuotaController,
                            keyboardType:
                                TextInputType.number,
                            requiredField: true,
                            positiveInteger: true,
                            digitsOnly: true,
                          ),
                        ),

                        const SizedBox(width: 10),

                        Expanded(
                          child: _inputField(
                            context,
                            label: 'Biaya registrasi',
                            hint: 'Rp 0',
                            controller: _biayaController,
                            keyboardType:
                                TextInputType.number,
                            digitsOnly: true,
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),

                    // =================================
                    // INFORMASI PUBLIKASI
                    // =================================

                    _publicationInfo(context),

                    const SizedBox(height: 22),

                    // =================================
                    // TOMBOL PUBLIKASIKAN
                    // =================================

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _publikasikan,

                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                        ),

                        child: const Text(
                          'Publikasikan Acara',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 10),

                    // =================================
                    // TOMBOL SIMPAN DRAFT
                    // =================================

                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton(
                        onPressed: _simpanDraft,

                        style: OutlinedButton.styleFrom(
                          backgroundColor:
                              colors.surfaceContainerLowest,
                          foregroundColor: colors.primary,
                          side: BorderSide(
                            color: colors.primary.withValues(
                              alpha: 0.25,
                            ),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(14),
                          ),
                        ),

                        child: const Text(
                          'Simpan sebagai Draft',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ===================================================
  // UPLOAD BANNER
  // ===================================================

  Widget _bannerUpload(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CustomPaint(
      foregroundPainter: _DashedBorderPainter(
        color: colors.primary.withValues(alpha: 0.45),
      ),
      child: Material(
        color: colors.primaryContainer.withValues(
          alpha: 0.12,
        ),
        borderRadius: BorderRadius.circular(16),

        child: InkWell(
          borderRadius: BorderRadius.circular(16),

          onTap: () {
            _showMessage(
              'Upload banner belum dihubungkan ke Storage.',
            );
          },

          child: SizedBox(
            width: double.infinity,
            height: 145,

            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.file_upload_outlined,
                  size: 30,
                  color: colors.primary,
                ),

                const SizedBox(height: 8),

                Text(
                  'Unggah banner acara',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: colors.primary,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  'JPG/PNG • Rasio 16:9 • Maks. 5 MB',
                  style: TextStyle(
                    fontSize: 10,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ===================================================
  // LABEL INPUT
  // ===================================================

  Widget _label(
    BuildContext context,
    String text,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: colors.onSurface,
      ),
    );
  }

  // ===================================================
  // STYLE INPUT
  // ===================================================

  InputDecoration _inputDecoration(
    BuildContext context, {
    String? hint,
    IconData? prefixIcon,
  }) {
    final colors = Theme.of(context).colorScheme;

    return InputDecoration(
      hintText: hint,

      prefixIcon: prefixIcon == null
          ? null
          : Icon(
              prefixIcon,
              color: colors.onSurfaceVariant,
              size: 19,
            ),

      hintStyle: TextStyle(
        fontSize: 13,
        color: colors.onSurfaceVariant.withValues(
          alpha: 0.65,
        ),
      ),

      filled: true,
      fillColor: colors.surfaceContainerLowest,

      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 17,
      ),

      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: colors.outlineVariant,
        ),
      ),

      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: colors.primary,
          width: 1.5,
        ),
      ),

      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: colors.error,
        ),
      ),

      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: colors.error,
          width: 1.5,
        ),
      ),
    );
  }

  // ===================================================
  // TEXT INPUT FIELD
  // ===================================================

  Widget _inputField(
    BuildContext context, {
    required String label,
    required String hint,
    required TextEditingController controller,
    int maxLines = 1,
    TextInputType? keyboardType,
    IconData? prefixIcon,
    bool requiredField = false,
    bool positiveInteger = false,
    bool digitsOnly = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context, label),

        const SizedBox(height: 9),

        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,

          inputFormatters: digitsOnly
              ? [FilteringTextInputFormatter.digitsOnly]
              : null,

          decoration: _inputDecoration(
            context,
            hint: hint,
            prefixIcon: prefixIcon,
          ),

          validator: (value) {
            final input = value?.trim() ?? '';

            // Validasi wajib isi
            if (requiredField && input.isEmpty) {
              return '$label wajib diisi';
            }

            // Kuota harus angka > 0
            if (positiveInteger &&
                (int.tryParse(input) ?? 0) <= 0) {
              return 'Masukkan angka lebih dari 0';
            }

            // Biaya tidak boleh negatif
            if (label == 'Biaya registrasi' &&
                input.isNotEmpty &&
                (int.tryParse(input) ?? -1) < 0) {
              return 'Masukkan angka minimal 0';
            }

            return null;
          },
        ),
      ],
    );
  }

  // ===================================================
  // TANGGAL DAN WAKTU
  // ===================================================

  Widget _dateTimeField(
    BuildContext context, {
    required String label,
    required String text,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _label(context, label),

        const SizedBox(height: 9),

        Material(
          color: colors.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(14),

          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(14),

            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
              ),

              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: colors.outlineVariant,
                ),
              ),

              child: Row(
                children: [
                  Icon(
                    icon,
                    size: 18,
                    color: colors.onSurfaceVariant,
                  ),

                  const SizedBox(width: 9),

                  Expanded(
                    child: Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===================================================
  // PILIHAN OFFLINE DAN ONLINE
  // ===================================================

  Widget _modeSelector(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 48,
      padding: const EdgeInsets.all(4),

      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(14),
      ),

      child: Row(
        children: [
          _modeButton(
            context,
            'Offline',
            false,
          ),

          _modeButton(
            context,
            'Online',
            true,
          ),
        ],
      ),
    );
  }

  Widget _modeButton(
    BuildContext context,
    String label,
    bool online,
  ) {
    final colors = Theme.of(context).colorScheme;

    final selected = _isOnline == online;

    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(11),

        onTap: () {
          setState(() {
            // Hapus lokasi jika jenis seminar berubah
            if (_isOnline != online) {
              _lokasiController.clear();
            }

            _isOnline = online;
          });
        },

        child: Container(
          alignment: Alignment.center,

          decoration: BoxDecoration(
            color: selected
                ? colors.surfaceContainerLowest
                : Colors.transparent,

            borderRadius: BorderRadius.circular(11),
          ),

          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: selected
                  ? colors.primary
                  : colors.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }

  // ===================================================
  // INFORMASI PUBLIKASI
  // ===================================================

  Widget _publicationInfo(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),

      decoration: BoxDecoration(
        color: colors.primaryContainer.withValues(
          alpha: 0.18,
        ),
        borderRadius: BorderRadius.circular(15),
      ),

      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.auto_awesome_outlined,
            size: 23,
            color: colors.primary,
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Publikasi instan',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: colors.primary,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  'Acaramu akan langsung muncul di Jelajahi. '
                  'Tidak perlu verifikasi organizer '
                  'atau persetujuan admin.',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.5,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================
// BORDER PUTUS-PUTUS UNTUK UPLOAD BANNER
// Tanpa package tambahan.
// =====================================================

class _DashedBorderPainter extends CustomPainter {
  final Color color;

  const _DashedBorderPainter({
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          const Radius.circular(16),
        ),
      );

    for (final metric in path.computeMetrics()) {
      double distance = 0;

      while (distance < metric.length) {
        final end = (distance + 6 < metric.length)
            ? distance + 6
            : metric.length;

        canvas.drawPath(
          metric.extractPath(distance, end),
          paint,
        );

        distance += 11;
      }
    }
  }

  @override
  bool shouldRepaint(
    covariant _DashedBorderPainter oldDelegate,
  ) {
    return oldDelegate.color != color;
  }
}
