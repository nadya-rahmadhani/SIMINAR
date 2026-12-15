import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/seminar.dart';
import '../providers/seminar_provider.dart';
import '../services/registration_service.dart';
import '../widgets/seminar_colors.dart';
import '../utils/format.dart';
import '../widgets/seminar_widgets.dart';
import 'payment_page.dart';
import 'registration_page.dart';
import '../widgets/seminar_layout.dart';
import 'aktivitas saya/material_pages.dart';

class SeminarDetailPage extends StatelessWidget {
  const SeminarDetailPage({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SeminarProvider>();
    final seminar = provider.selected;

    if (seminar == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Seminar')),
        body: const Center(child: Text('Seminar tidak ditemukan.')),
      );
    }

    final userId = Supabase.instance.client.auth.currentUser?.id;
    final isOwner = userId != null && userId == seminar.organizerUserId;

    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = theme.textTheme;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 260,
            backgroundColor: cs.surfaceContainerLowest,
            leading: Padding(
              padding: const EdgeInsets.all(8),
              child: IconButton.filled(
                tooltip: 'Kembali',
                style: IconButton.styleFrom(
                  backgroundColor: cs.surfaceContainerLowest,
                  foregroundColor: cs.onSurface,
                ),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
            ),
            actions: [
              if (!isOwner)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: IconButton.filled(
                    tooltip: 'Opsi lainnya',
                    style: IconButton.styleFrom(
                      backgroundColor: cs.surfaceContainerLowest,
                      foregroundColor: cs.onSurface,
                    ),
                    onPressed: () => _confirmReport(context),
                    icon: const Icon(Icons.more_horiz_rounded),
                  ),
                ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  SeminarImage(url: seminar.imageUrl),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          cs.scrim.withValues(alpha: 0.35),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: pagePadding(context, top: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(seminar.category.toUpperCase()),
                  const SizedBox(height: 12),
                  Text(
                    seminar.title,
                    style: text.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (seminar.reviewCount > 0) ...[
                    Row(
                      children: [
                        Icon(
                          Icons.star_rounded,
                          size: 20,
                          color: context.siminar.warning,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          seminar.rating.toStringAsFixed(1),
                          style: text.labelLarge?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '(${seminar.reviewCount} ulasan)',
                          style: text.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (!isOwner && provider.myRegistration != null) ...[
                    _MyRegistrationBanner(
                      registration: provider.myRegistration!,
                    ),
                    const SizedBox(height: 16),
                  ],
                  _OrganizerCard(seminar: seminar, isOwner: isOwner),
                  const SizedBox(height: 16),
                  _InfoGrid(seminar: seminar),
                  if (seminar.about.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const SectionTitle('Tentang seminar'),
                    const SizedBox(height: 8),
                    Text(
                      seminar.about,
                      style: text.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (seminar.speakers.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const SectionTitle('Pembicara'),
                    const SizedBox(height: 8),
                    for (final speaker in seminar.speakers)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.mic_none_rounded,
                              size: 18,
                              color: cs.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(speaker, style: text.bodyMedium),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (seminar.agenda.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const SectionTitle('Agenda'),
                    const SizedBox(height: 12),
                    for (final item in seminar.agenda)
                      _AgendaRow(item: item),
                  ],
                  const SizedBox(height: 24),
                  if (isOwner)
                    Card.outlined(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        leading: Icon(
                          Icons.info_outline,
                          color: cs.primary,
                        ),
                        title: const Text('Ini adalah seminar Anda'),
                        subtitle: const Text(
                          'Kelola peserta, pembayaran, materi, dan sertifikat '
                          'melalui menu Kelola Seminar.',
                        ),
                      ),
                    )
                  else ...[
                    _MaterialsSection(
                      seminarId: seminar.dbId,
                      seminarTitle: seminar.title,
                      isChecking: provider.checkingRegistration,
                      isConfirmed:
                          provider.myRegistration?.isConfirmed ?? false,
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton.icon(
                        onPressed: () => _confirmReport(context),
                        icon: const Icon(Icons.flag_outlined, size: 18),
                        label: const Text('Laporkan acara ini'),
                        style: TextButton.styleFrom(
                          foregroundColor: cs.error,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: cs.surfaceContainerLowest,
        elevation: 3,
        child: SafeArea(
          child: Padding(
            padding: pagePadding(context, top: 12, bottom: 12),
            child: Row(
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Biaya pendaftaran',
                      style: text.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatRupiah(seminar.price),
                      style: text.titleLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const Spacer(),
                if (isOwner)
                  Text(
                    'Acara Anda',
                    style: text.labelLarge?.copyWith(color: cs.primary),
                  )
                else
                  _ActionButton(provider: provider),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReport(BuildContext context) async {
    final provider = context.read<SeminarProvider>();
    final messenger = ScaffoldMessenger.of(context);
    final result = await showDialog<(String, String)>(
      context: context,
      builder: (_) => const _ReportDialog(),
    );
    if (result == null || !context.mounted) return;

    final error = await provider.reportSelected(
      reason: result.$1,
      description: result.$2,
    );
    if (!context.mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          error ?? 'Laporan terkirim ke admin. Terima kasih.',
        ),
      ),
    );
  }
}

class _MaterialsSection extends StatelessWidget {
  final int? seminarId;
  final String seminarTitle;
  final bool isChecking;
  final bool isConfirmed;

  const _MaterialsSection({
    required this.seminarId,
    required this.seminarTitle,
    required this.isChecking,
    required this.isConfirmed,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionTitle('Materi Seminar'),
        const SizedBox(height: 12),
        if (isChecking)
          const Card.outlined(
            child: Padding(
              padding: EdgeInsets.all(18),
              child: Row(
                children: [
                  SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 12),
                  Expanded(child: Text('Memeriksa akses materi...')),
                ],
              ),
            ),
          )
        else if (isConfirmed && seminarId != null)
          Card.outlined(
            child: ListTile(
              leading: Icon(Icons.menu_book_rounded, color: cs.primary),
              title: const Text(
                'Materi pembelajaran',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Buka materi yang disediakan penyelenggara.',
              ),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => MaterialPages(
                      seminarId: seminarId!,
                      seminarTitle: seminarTitle,
                    ),
                  ),
                );
              },
            ),
          )
        else
          Card.outlined(
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_outline, color: Colors.blueGrey),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Materi belum dapat diakses. Pastikan pendaftaran '
                      'dan pembayaran kamu sudah terverifikasi.',
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  final SeminarProvider provider;

  const _ActionButton({required this.provider});

  @override
  Widget build(BuildContext context) {
    final seminar = provider.selected!;
    final reg = provider.myRegistration;

    void open(Widget page) {
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => page),
      );
    }

    final (String label, VoidCallback? onPressed) = switch (reg) {
      _ when provider.checkingRegistration && reg == null => (
          'Memeriksa…',
          null,
        ),
      MyRegistration(isConfirmed: true) => ('Sudah Terdaftar', null),
      MyRegistration(isWaitingVerification: true) => (
          'Menunggu Verifikasi',
          null,
        ),
      MyRegistration(isRejected: true) => (
          'Unggah Ulang Bukti',
          () => open(const PaymentPage()),
        ),
      MyRegistration() => (
          'Lanjutkan Pembayaran',
          () => open(const PaymentPage()),
        ),
      null when seminar.registrationClosed => ('Pendaftaran Ditutup', null),
      null when seminar.isFull => ('Kuota Penuh', null),
      null => ('Daftar Sekarang', () => open(const RegistrationPage())),
    };

    return FilledButton(onPressed: onPressed, child: Text(label));
  }
}

class _MyRegistrationBanner extends StatelessWidget {
  final MyRegistration registration;

  const _MyRegistrationBanner({required this.registration});

  @override
  Widget build(BuildContext context) {
    final (String title, String body, StatusTone tone) = switch (registration) {
      MyRegistration(isConfirmed: true) => (
          'Kamu sudah terdaftar',
          'Pantau jadwal, materi, dan sertifikat di menu Aktivitas.',
          StatusTone.success,
        ),
      MyRegistration(isWaitingVerification: true) => (
          'Pembayaran menunggu verifikasi',
          'Penyelenggara sedang memeriksa bukti pembayaranmu.',
          StatusTone.warning,
        ),
      MyRegistration(isRejected: true) => (
          'Bukti pembayaran ditolak',
          'Periksa kembali nominal dan bukti transfer, lalu unggah ulang.',
          StatusTone.error,
        ),
      _ => (
          'Pembayaran belum selesai',
          'Unggah bukti pembayaran agar pendaftaranmu diproses.',
          StatusTone.warning,
        ),
    };

    final text = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;

    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StatusChip(title, tone: tone),
            const SizedBox(height: 6),
            Text(
              body,
              style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReportDialog extends StatefulWidget {
  const _ReportDialog();

  @override
  State<_ReportDialog> createState() => _ReportDialogState();
}

class _ReportDialogState extends State<_ReportDialog> {
  static const _reasons = [
    'Informasi acara tidak sesuai',
    'Penipuan atau mencurigakan',
    'Konten tidak pantas',
    'Lainnya',
  ];

  String? _reason;
  final _description = TextEditingController();

  @override
  void dispose() {
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Laporkan acara ini'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Laporan dikirim ke admin untuk ditinjau. Pilih alasannya:',
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final reason in _reasons)
                  ChoiceChip(
                    label: Text(reason),
                    selected: _reason == reason,
                    onSelected: (_) => setState(() => _reason = reason),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              maxLines: 3,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Keterangan (opsional)',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Batal'),
        ),
        FilledButton(
          onPressed: _reason == null
              ? null
              : () => Navigator.pop(
                    context,
                    (_reason!, _description.text),
                  ),
          child: const Text('Kirim Laporan'),
        ),
      ],
    );
  }
}

class _OrganizerCard extends StatelessWidget {
  final Seminar seminar;

  final bool isOwner;

  const _OrganizerCard({required this.seminar, required this.isOwner});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: cs.secondary,
                borderRadius: SeminarShape.radius(SeminarShape.medium),
              ),
              child: Text(
                seminar.organizerInitials,
                style: text.labelLarge?.copyWith(
                  color: cs.onSecondary,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Diselenggarakan oleh',
                    style: text.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    seminar.organizer,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            if (!isOwner)
              FilledButton.tonal(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(64, 48),
                ),
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Fitur ikuti penyelenggara segera hadir.'),
                  ),
                ),
                child: const Text('Ikuti'),
              ),
          ],
        ),
      ),
    );
  }
}

class _InfoGrid extends StatelessWidget {
  final Seminar seminar;

  const _InfoGrid({required this.seminar});

  @override
  Widget build(BuildContext context) {
    final items = [
      _InfoTile(
        icon: Icons.calendar_today_rounded,
        title: formatDateLong(seminar.date),
        subtitle: seminar.timeRange,
      ),
      _InfoTile(
        icon: Icons.location_on_outlined,
        title: seminar.location,
        subtitle: seminar.address,
      ),
      _InfoTile(
        icon: Icons.account_balance_wallet_outlined,
        title: formatRupiah(seminar.price),
        subtitle: seminar.paymentNote,
      ),
      _InfoTile(
        icon: Icons.event_available_outlined,
        title: seminar.registrationClosed
            ? 'Pendaftaran ditutup'
            : 'Batas daftar',
        subtitle:
            '${formatDate(seminar.closesAt)}, ${formatClock(seminar.closesAt)} WIB',
      ),
      if (seminar.hasQuota)
        _InfoTile(
          icon: Icons.groups_2_outlined,
          title: seminar.registered == null
              ? '${seminar.quota} peserta'
              : '${seminar.registered} / ${seminar.quota} peserta',
          subtitle: seminar.registered == null
              ? 'Kuota peserta'
              : (seminar.isFull
                  ? 'Kuota penuh'
                  : '${seminar.remaining} kursi tersisa'),
        ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final width = (constraints.maxWidth - gap) / 2;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in items)
              SizedBox(width: width, child: tile),
          ],
        );
      },
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _InfoTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                borderRadius: SeminarShape.radius(SeminarShape.medium),
              ),
              child: Icon(
                icon,
                size: 20,
                color: cs.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: text.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (subtitle.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: text.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AgendaRow extends StatelessWidget {
  final AgendaItem item;

  const _AgendaRow({required this.item});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: cs.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.time,
                  style: text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  item.title,
                  style: text.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
                if (item.description.isNotEmpty)
                  Text(
                    item.description,
                    style: text.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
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
