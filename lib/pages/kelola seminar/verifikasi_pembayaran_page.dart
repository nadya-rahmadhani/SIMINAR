
import 'package:flutter/material.dart';

import '../../services/organizer_payment_service.dart';

class VerifikasiPembayaranPage extends StatefulWidget {
  const VerifikasiPembayaranPage({super.key});

  @override
  State<VerifikasiPembayaranPage> createState() =>
      _VerifikasiPembayaranPageState();
}

class _VerifikasiPembayaranPageState
    extends State<VerifikasiPembayaranPage> {
  final OrganizerPaymentService _service =
      OrganizerPaymentService();

  List<Map<String, dynamic>> _payments = [];

  bool _isLoading = true;
  String? _errorMessage;
  int? _processingPaymentId;

  @override
  void initState() {
    super.initState();
    _loadPayments();
  }

  // =====================================================
  // 1. LOAD DATA PEMBAYARAN
  // =====================================================

  Future<void> _loadPayments() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await _service.getPendingPayments();

      if (!mounted) return;

      setState(() {
        _payments = result;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _errorMessage =
            OrganizerPaymentService.friendlyError(e);
        _isLoading = false;
      });
    }
  }

  // =====================================================
  // 2. HELPER
  // =====================================================

  int? _toInt(dynamic value) {
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '');
  }

  String _formatRupiah(dynamic value) {
    final amount = value is num
        ? value
        : num.tryParse(value?.toString() ?? '') ?? 0;

    final raw = amount.toStringAsFixed(0);

    final formatted = raw.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp$formatted';
  }

  String _formatDate(dynamic value) {
    if (value == null) return '-';

    final date = DateTime.tryParse(value.toString())?.toLocal();

    if (date == null) return '-';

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

    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _methodLabel(dynamic value) {
    final method = value?.toString() ?? '';

    switch (method) {
      case 'transfer_bca':
        return 'Transfer Bank BCA';
      default:
        return method.isEmpty
            ? 'Transfer'
            : method.replaceAll('_', ' ');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  // =====================================================
  // 3. SETUJUI PEMBAYARAN
  // =====================================================

  Future<void> _approvePayment(
    Map<String, dynamic> payment,
  ) async {
    final paymentId = _toInt(payment['payment_id']);

    if (paymentId == null) {
      _showMessage('ID pembayaran tidak valid.');
      return;
    }

    final colors = Theme.of(context).colorScheme;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          icon: Icon(
            Icons.verified_outlined,
            color: colors.primary,
            size: 35,
          ),
          title: const Text('Setujui Pembayaran?'),
          content: Text(
            'Pastikan bukti pembayaran ${payment['participant_name']} '
            'sudah sesuai sebelum menyetujui.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Ya, Setujui'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _processingPaymentId = paymentId;
    });

    try {
      await _service.approvePayment(paymentId);

      if (!mounted) return;

      _showMessage(
        'Pembayaran berhasil disetujui.',
      );

      await _loadPayments();
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        OrganizerPaymentService.friendlyError(e),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingPaymentId = null;
        });
      }
    }
  }

  // =====================================================
  // 4. TOLAK PEMBAYARAN
  // =====================================================

  Future<void> _rejectPayment(
    Map<String, dynamic> payment,
  ) async {
    final paymentId = _toInt(payment['payment_id']);

    if (paymentId == null) {
      _showMessage('ID pembayaran tidak valid.');
      return;
    }

    final controller = TextEditingController();

    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;

        return AlertDialog(
          icon: Icon(
            Icons.info_outline,
            color: colors.error,
            size: 35,
          ),
          title: const Text('Tolak Pembayaran'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Berikan alasan penolakan agar peserta '
                'dapat memperbaiki bukti pembayaran.',
                style: TextStyle(fontSize: 12),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: controller,
                maxLines: 3,
                maxLength: 300,
                decoration: InputDecoration(
                  hintText: 'Contoh: Bukti transfer tidak jelas.',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignLabelWithHint: true,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colors.error,
                foregroundColor: colors.onError,
              ),
              onPressed: () {
                final text = controller.text.trim();

                if (text.isEmpty) {
                  ScaffoldMessenger.of(dialogContext)
                      .showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Alasan penolakan wajib diisi.',
                      ),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, text);
              },
              child: const Text('Tolak Pembayaran'),
            ),
          ],
        );
      },
    );

    controller.dispose();

    if (reason == null || !mounted) return;

    setState(() {
      _processingPaymentId = paymentId;
    });

    try {
      await _service.rejectPayment(
        paymentId: paymentId,
        reason: reason,
      );

      if (!mounted) return;

      _showMessage(
        'Pembayaran berhasil ditolak. Peserta dapat mengunggah ulang bukti.',
      );

      await _loadPayments();
    } catch (e) {
      if (!mounted) return;

      _showMessage(
        OrganizerPaymentService.friendlyError(e),
      );
    } finally {
      if (mounted) {
        setState(() {
          _processingPaymentId = null;
        });
      }
    }
  }

  // =====================================================
  // 5. PREVIEW BUKTI PEMBAYARAN
  // =====================================================

  void _showProof(String url) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        final colors = Theme.of(dialogContext).colorScheme;

        return Dialog(
          backgroundColor: colors.surface,
          insetPadding: const EdgeInsets.all(15),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 650,
              maxHeight: 650,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Bukti Pembayaran',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () =>
                            Navigator.pop(dialogContext),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: InteractiveViewer(
                    child: Image.network(
                      url,
                      fit: BoxFit.contain,
                      width: double.infinity,
                      errorBuilder: (context, error, stackTrace) {
                        return const Padding(
                          padding: EdgeInsets.all(30),
                          child: Text(
                            'Gagal menampilkan bukti pembayaran.',
                          ),
                        );
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        );
      },
    );
  }

  // =====================================================
  // 6. BUILD
  // =====================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerLow,
      appBar: AppBar(
        backgroundColor: colors.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Verifikasi Pembayaran',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _isLoading ? null : _loadPayments,
            icon: const Icon(Icons.refresh),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 650,
            ),
            child: _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return _buildError(context);
    }

    return RefreshIndicator(
      onRefresh: _loadPayments,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
        children: [
          _buildHeader(context),

          const SizedBox(height: 22),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Daftar Pembayaran',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
              Text(
                '${_payments.length} pembayaran',
                style: TextStyle(
                  fontSize: 10,
                  color: Theme.of(context)
                      .colorScheme
                      .onSurfaceVariant,
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          if (_payments.isEmpty)
            _buildEmptyState(context)
          else
            ..._payments.map(
              (payment) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildPaymentCard(context, payment),
              ),
            ),
        ],
      ),
    );
  }

  // =====================================================
  // 7. HEADER
  // =====================================================

  Widget _buildHeader(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(17),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: colors.surface.withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.receipt_long_outlined,
              color: colors.onPrimaryContainer,
              size: 25,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pembayaran Menunggu',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: colors.onPrimaryContainer,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Periksa bukti transfer peserta sebelum menyetujui pembayaran.',
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.4,
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 13,
              vertical: 9,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${_payments.length}',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: colors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // 8. KARTU PEMBAYARAN
  // =====================================================

  Widget _buildPaymentCard(
    BuildContext context,
    Map<String, dynamic> payment,
  ) {
    final colors = Theme.of(context).colorScheme;

    final paymentId = _toInt(payment['payment_id']);

    final isProcessing =
        paymentId != null &&
        _processingPaymentId == paymentId;

    final name =
        payment['participant_name']?.toString() ?? '-';

    final email =
        payment['participant_email']?.toString() ?? '-';

    final phone =
        payment['participant_phone']?.toString() ?? '-';

    final seminar =
        payment['seminar_title']?.toString() ?? '-';

    final proofUrl =
        payment['proof_url']?.toString();

    final proofError =
        payment['proof_error']?.toString();

    final initials = name.trim().isEmpty
        ? '?'
        : name.trim().substring(0, 1).toUpperCase();

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.55),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // INFORMASI PESERTA
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: colors.primaryContainer,
                child: Text(
                  initials,
                  style: TextStyle(
                    color: colors.onPrimaryContainer,
                    fontWeight: FontWeight.w800,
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
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      email,
                      style: TextStyle(
                        fontSize: 9,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colors.tertiaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Menunggu',
                  style: TextStyle(
                    color: colors.onTertiaryContainer,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          // INFORMASI KONTAK
          _detailRow(
            context,
            Icons.phone_outlined,
            phone,
          ),

          const SizedBox(height: 8),

          _detailRow(
            context,
            Icons.confirmation_number_outlined,
            'Registrasi #${payment['registration_id'] ?? '-'}',
          ),

          const SizedBox(height: 8),

          _detailRow(
            context,
            Icons.calendar_today_outlined,
            'Daftar: ${_formatDate(payment['registration_date'])}',
          ),

          const SizedBox(height: 15),

          Divider(
            color: colors.outlineVariant.withValues(alpha: 0.5),
          ),

          const SizedBox(height: 9),

          // INFORMASI SEMINAR
          Text(
            'INFORMASI SEMINAR',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: colors.primary,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            seminar,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _smallInfo(
                context,
                'Nominal',
                _formatRupiah(payment['amount']),
              ),
              _smallInfo(
                context,
                'Metode',
                _methodLabel(payment['payment_method']),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // BUKTI TRANSFER
          Text(
            'BUKTI PEMBAYARAN',
            style: TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: colors.primary,
            ),
          ),

          const SizedBox(height: 9),

          if (proofUrl != null && proofUrl.isNotEmpty)
            InkWell(
              onTap: () => _showProof(proofUrl),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                height: 175,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: Image.network(
                  proofUrl,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) {
                    return _proofUnavailable(
                      context,
                      'Gagal menampilkan bukti pembayaran.',
                    );
                  },
                ),
              ),
            )
          else
            _proofUnavailable(
              context,
              proofError ?? 'Bukti pembayaran tidak tersedia.',
            ),

          if (proofUrl != null && proofUrl.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(
                  Icons.zoom_in,
                  size: 13,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: 5),
                Text(
                  'Ketuk gambar untuk memperbesar',
                  style: TextStyle(
                    fontSize: 9,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 17),

          // TOMBOL AKSI
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: isProcessing || paymentId == null
                      ? null
                      : () => _rejectPayment(payment),
                  icon: const Icon(
                    Icons.close_rounded,
                    size: 16,
                  ),
                  label: const Text(
                    'Tolak',
                    style: TextStyle(fontSize: 10),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colors.error,
                    side: BorderSide(
                      color: colors.error.withValues(alpha: 0.6),
                    ),
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 9),

              Expanded(
                child: FilledButton.icon(
                  onPressed: isProcessing ||
                          paymentId == null ||
                          proofUrl == null
                      ? null
                      : () => _approvePayment(payment),
                  icon: isProcessing
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(
                          Icons.check_circle_outline,
                          size: 16,
                        ),
                  label: Text(
                    isProcessing ? 'Memproses...' : 'Setujui',
                    style: const TextStyle(fontSize: 10),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: colors.primary,
                    foregroundColor: colors.onPrimary,
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(11),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // =====================================================
  // 9. KOMPONEN INFORMASI
  // =====================================================

  Widget _detailRow(
    BuildContext context,
    IconData icon,
    String value,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: colors.onSurfaceVariant,
        ),
        const SizedBox(width: 8),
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

  Widget _smallInfo(
    BuildContext context,
    String label,
    String value,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9,
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _proofUnavailable(
    BuildContext context,
    String message,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 130,
      width: double.infinity,
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.image_not_supported_outlined,
            size: 30,
            color: colors.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // 10. EMPTY STATE
  // =====================================================

  Widget _buildEmptyState(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 20,
        vertical: 35,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.outlineVariant,
        ),
      ),
      child: Column(
        children: [
          Icon(
            Icons.task_alt,
            size: 45,
            color: colors.primary,
          ),
          const SizedBox(height: 13),
          const Text(
            'Tidak Ada Pembayaran Menunggu',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'Semua pembayaran sudah diproses atau belum ada peserta yang mengirim bukti transfer.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 10,
              height: 1.5,
              color: colors.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // 11. ERROR STATE
  // =====================================================

  Widget _buildError(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.cloud_off_outlined,
              size: 42,
              color: colors.error,
            ),
            const SizedBox(height: 12),
            const Text(
              'Gagal Memuat Pembayaran',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _errorMessage ?? 'Terjadi kesalahan.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 15),
            FilledButton.icon(
              onPressed: _loadPayments,
              icon: const Icon(Icons.refresh),
              label: const Text('Coba Lagi'),
            ),
          ],
        ),
      ),
    );
  }
}
