import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/seminar_provider.dart';
import 'aktivitas saya/activity_page.dart' show ActivityPage;
import '../widgets/seminar_colors.dart';
import '../utils/format.dart';
import '../widgets/seminar_widgets.dart';

/// Hasil pendaftaran: menunggu verifikasi (berbayar) atau terdaftar (gratis).
class PaymentStatusPage extends StatelessWidget {
  const PaymentStatusPage({super.key});

  /// Kembali ke beranda (route pertama). Jika [openActivity] true, lanjut
  /// membuka halaman Aktivitas.
  void _leave(BuildContext context, {bool openActivity = false}) {
    final navigator = Navigator.of(context);
    navigator.popUntil((route) => route.isFirst);
    if (openActivity) {
      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const ActivityPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SeminarProvider>();
    final seminar = p.selected;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final extras = context.siminar;
    final free = seminar?.isFree ?? false;

    final ringColor = free ? extras.successContainer : extras.warningContainer;
    final ringIconColor = free ? extras.success : extras.onWarningContainer;

    // Cegah kembali ke halaman pembayaran setelah bukti terkirim.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave(context);
      },
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        color: ringColor,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        free ? Icons.check_rounded : Icons.schedule_rounded,
                        size: 48,
                        color: ringIconColor,
                      ),
                    ),
                    const SizedBox(height: 20),
                    StatusChip(
                      free ? 'TERDAFTAR' : 'MENUNGGU VERIFIKASI',
                      tone: free ? StatusTone.success : StatusTone.warning,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      free ? 'Pendaftaran berhasil' : 'Bukti pembayaran terkirim',
                      textAlign: TextAlign.center,
                      style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      free
                          ? 'Kamu sudah terdaftar di seminar ini. Cek email dan menu Aktivitas untuk informasi selanjutnya.'
                          : 'Penyelenggara akan memverifikasi pembayaranmu maksimal 1×24 jam. Kami akan mengirimkan notifikasi setelah selesai.',
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 24),
                    Card.outlined(
      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            _ReceiptRow(
                              label: 'ID Registrasi',
                              child: Text(
                                p.registrationId ?? '-',
                                style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const Divider(height: 24),
                            _ReceiptRow(
                              label: 'Total',
                              child: Text(
                                formatRupiah(p.total, freeLabel: false),
                                style: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                              ),
                            ),
                            const Divider(height: 24),
                            _ReceiptRow(
                              label: 'Status',
                              child: StatusChip(
                                free ? 'Terdaftar' : 'Sudah Bayar',
                                tone: free ? StatusTone.success : StatusTone.warning,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => _leave(context, openActivity: true),
                        child: const Text('Lihat Aktivitas'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => _leave(context),
                      child: const Text('Kembali ke Beranda'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final Widget child;
  const _ReceiptRow({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
        ),
        child,
      ],
    );
  }
}
