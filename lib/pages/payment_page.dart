import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../providers/seminar_provider.dart';
import '../widgets/seminar_colors.dart';
import '../utils/format.dart';
import '../widgets/seminar_widgets.dart';
import 'payment_status_page.dart';
import '../widgets/seminar_layout.dart';

const int _maxProofBytes = 5 * 1024 * 1024;
const String _accountNumber = '1280889102';

class PaymentPage extends StatelessWidget {
  const PaymentPage({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SeminarProvider>();
    final seminar = p.selected;
    if (seminar == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pembayaran')),
        body: const Center(child: Text('Pilih seminar terlebih dahulu.')),
      );
    }

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = theme.textTheme;

    // Batas bayar: sehari sebelum acara, pukul 23.59 WIB.
    final deadline = seminar.date.subtract(const Duration(days: 1));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pembayaran'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: pagePadding(context),
        children: [
          // Total pembayaran
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [cs.secondary, cs.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: SeminarShape.radius(SeminarShape.extraLarge),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Total pembayaran',
                  style: text.bodyMedium?.copyWith(
                    color: cs.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  formatRupiah(p.total, freeLabel: false),
                  style: text.headlineMedium?.copyWith(
                    color: cs.onPrimary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Selesaikan sebelum ${formatDate(deadline)}, 23.59 WIB',
                  style: text.bodySmall?.copyWith(
                    color: cs.onPrimary.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Pilih metode pembayaran'),
          const SizedBox(height: 12),
          Card.outlined(
      margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: SeminarShape.radius(SeminarShape.large),
              side: BorderSide(color: cs.primary, width: 2),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: SeminarShape.radius(SeminarShape.medium),
                ),
                child: Text(
                  'BCA',
                  style: text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.onPrimaryContainer,
                  ),
                ),
              ),
              title: Text(
                'Bank Central Asia',
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Transfer manual'),
              trailing: Icon(Icons.radio_button_checked_rounded, color: cs.primary),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHigh,
              borderRadius: SeminarShape.radius(SeminarShape.large),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nomor rekening',
                        style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '1280 889 102',
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'a.n. PT Siminar Indonesia',
                        style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                FilledButton.tonal(
                  style: FilledButton.styleFrom(minimumSize: const Size(64, 48)),
                  onPressed: () async {
                    await Clipboard.setData(const ClipboardData(text: _accountNumber));
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Nomor rekening disalin')),
                    );
                  },
                  child: const Text('Salin'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card.outlined(
      margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Petunjuk pembayaran',
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  for (final (i, step) in const [
                    'Transfer sesuai total pembayaran.',
                    'Simpan bukti transaksi.',
                    'Unggah bukti untuk diverifikasi penyelenggara.',
                  ].indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${i + 1}. $step',
                        style: text.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const SectionTitle('Unggah bukti pembayaran'),
          const SizedBox(height: 12),
          _UploadZone(
            fileName: p.proofName,
            fileSize: p.proofSize,
            onPick: () => _pickProof(context),
            onClear: p.clearProof,
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: p.proofName == null || p.submitting
                ? null
                : () => _submit(context),
            child: p.submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Kirim Bukti Pembayaran'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickProof(BuildContext context) async {
    final p = context.read<SeminarProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (file == null) return;
    final size = file.lengthSync() ?? await file.length() ?? 0;
    if (size > _maxProofBytes) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Ukuran file maksimal 5 MB.')),
      );
      return;
    }
    p.setProof(file.name, size);
  }

  Future<void> _submit(BuildContext context) async {
    final p = context.read<SeminarProvider>();
    final navigator = Navigator.of(context);
    await p.submitPayment();
    if (!context.mounted) return;
    navigator.pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const PaymentStatusPage()),
    );
  }
}

class _UploadZone extends StatelessWidget {
  final String? fileName;
  final int? fileSize;
  final VoidCallback onPick;
  final VoidCallback onClear;

  const _UploadZone({
    required this.fileName,
    required this.fileSize,
    required this.onPick,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final extras = context.siminar;
    final uploaded = fileName != null;

    return Material(
      color: uploaded ? extras.successContainer : cs.surfaceContainerLowest,
      shape: RoundedRectangleBorder(
        borderRadius: SeminarShape.radius(SeminarShape.large),
        side: BorderSide(
          color: uploaded ? extras.success : cs.outline,
          width: uploaded ? 2 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: SeminarShape.radius(SeminarShape.large),
        onTap: onPick,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: Row(
            children: [
              Icon(
                uploaded ? Icons.task_alt_rounded : Icons.upload_file_rounded,
                size: 32,
                color: uploaded ? extras.success : cs.primary,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      uploaded ? fileName! : 'Ketuk untuk pilih file',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: uploaded ? extras.onSuccessContainer : cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      uploaded
                          ? '${formatFileSize(fileSize ?? 0)} • Siap diunggah'
                          : 'PDF, JPG, PNG • Maksimal 5 MB',
                      style: text.bodySmall?.copyWith(
                        color: uploaded ? extras.onSuccessContainer : cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (uploaded)
                IconButton(
                  tooltip: 'Hapus file',
                  icon: Icon(Icons.close_rounded, color: extras.onSuccessContainer),
                  onPressed: onClear,
                ),
            ],
          ),
        ),
      ),
    );
  }
}
