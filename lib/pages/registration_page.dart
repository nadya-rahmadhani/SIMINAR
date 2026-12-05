import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/seminar_provider.dart';
import '../services/registration_service.dart';
import '../utils/format.dart';
import '../widgets/seminar_widgets.dart';
import 'payment_page.dart';
import 'payment_status_page.dart';
import '../widgets/seminar_layout.dart';

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({super.key});

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  late final Future<ParticipantInfo> _participant;

  @override
  void initState() {
    super.initState();

    _participant = context.read<SeminarProvider>().fetchParticipant();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<SeminarProvider>();
    final seminar = p.selected;
    if (seminar == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Pendaftaran')),
        body: const Center(child: Text('Pilih seminar terlebih dahulu.')),
      );
    }

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = theme.textTheme;

    final closedReason = seminar.registrationClosed
        ? 'Pendaftaran seminar ini sudah ditutup.'
        : (seminar.isFull ? 'Kuota peserta sudah penuh.' : null);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pendaftaran'),
        leading: IconButton(
          tooltip: 'Kembali',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: pagePadding(context, top: 0),
        children: [
          const StepIndicator(current: 1),
          MiniSeminar(seminar: seminar),
          const SizedBox(height: 16),
          Card.outlined(
      margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle(
                    'Informasi peserta',
                    trailing: StatusChip('Terisi otomatis', tone: StatusTone.success),
                  ),
                  const SizedBox(height: 16),
                  FutureBuilder<ParticipantInfo>(
                    future: _participant,
                    builder: (context, snap) {
                      if (snap.connectionState != ConnectionState.done) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 24),
                          child: Center(child: CircularProgressIndicator()),
                        );
                      }
                      final info = snap.data ??
                          const ParticipantInfo(name: '-', email: '-', phone: '-');
                      return Column(
                        children: [
                          _ReadOnlyField(
                            label: 'Nama lengkap',
                            value: info.name,
                            icon: Icons.person_outline_rounded,
                          ),
                          const SizedBox(height: 12),
                          _ReadOnlyField(
                            label: 'Email',
                            value: info.email,
                            icon: Icons.mail_outline_rounded,
                          ),
                          const SizedBox(height: 12),
                          _ReadOnlyField(
                            label: 'Nomor telepon',
                            value: info.phone,
                            icon: Icons.phone_outlined,
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card.outlined(
      margin: EdgeInsets.zero,
            color: cs.primaryContainer,
            shape: RoundedRectangleBorder(
              borderRadius: SeminarShape.radius(SeminarShape.large),
              side: BorderSide.none,
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Ringkasan biaya',
                    style: text.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: cs.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _SummaryRow('1 × Tiket seminar', formatRupiah(seminar.price, freeLabel: false)),
                  const SizedBox(height: 6),
                  _SummaryRow('Biaya layanan', formatRupiah(p.serviceFee, freeLabel: false)),
                  Divider(height: 24, color: cs.onPrimaryContainer.withValues(alpha: 0.2)),
                  _SummaryRow(
                    'Total pembayaran',
                    formatRupiah(p.total, freeLabel: false),
                    bold: true,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: p.agreed,
            onChanged: (v) => p.setAgreed(v ?? false),
            title: Text(
              'Saya menyetujui syarat acara dan kebijakan privasi SIMINAR.',
              style: text.bodyMedium,
            ),
          ),
          if (closedReason != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                closedReason,
                style: text.bodyMedium?.copyWith(color: cs.error),
              ),
            ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: p.agreed && !p.submitting && closedReason == null
                ? () => _confirm(context)
                : null,
            child: p.submitting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(seminar.isFree ? 'Konfirmasi Pendaftaran' : 'Konfirmasi & Lanjut Bayar'),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.verified_user_outlined, size: 16, color: cs.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Data pribadimu terlindungi dan bersifat privat',
                  style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirm(BuildContext context) async {
    final p = context.read<SeminarProvider>();
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    if (p.selected?.isFree ?? false) {
      final ok = await p.submitFreeRegistration();
      if (!context.mounted) return;
      if (!ok) {
        messenger.showSnackBar(
          SnackBar(content: Text(p.submitError ?? 'Pendaftaran gagal.')),
        );
        return;
      }
      navigator.pushReplacement(
        MaterialPageRoute<void>(builder: (_) => const PaymentStatusPage()),
      );
    } else {

      navigator.push(
        MaterialPageRoute<void>(builder: (_) => const PaymentPage()),
      );
    }
  }
}

class _ReadOnlyField extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _ReadOnlyField({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: ValueKey('$label-$value'),
      initialValue: value,
      readOnly: true,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _SummaryRow(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final style = (bold ? text.titleMedium : text.bodyMedium)?.copyWith(
      color: cs.onPrimaryContainer,
      fontWeight: bold ? FontWeight.w800 : FontWeight.w500,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style?.copyWith(fontWeight: FontWeight.w800)),
      ],
    );
  }
}
