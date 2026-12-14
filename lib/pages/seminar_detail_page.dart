
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/seminar.dart';
import '../providers/seminar_provider.dart';
import '../widgets/seminar_colors.dart';
import '../utils/format.dart';
import '../widgets/seminar_widgets.dart';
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
        body: const Center(
          child: Text('Seminar tidak ditemukan.'),
        ),
      );
    }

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

                  if (seminar.reviewCount > 0)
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

                  if (seminar.reviewCount > 0)
                    const SizedBox(height: 16),

                  _OrganizerCard(seminar: seminar),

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

                  if (seminar.agenda.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const SectionTitle('Agenda'),
                    const SizedBox(height: 12),
                    for (final item in seminar.agenda)
                      _AgendaRow(item: item),
                  ],

                  const SizedBox(height: 24),

                  // BAGIAN MATERI SEMINAR
                 _MaterialsSection(
                    seminarId: seminar.dbId,
                    seminarTitle: seminar.title,
                    isChecking: provider.checkingRegistration,
                    isConfirmed: provider.myRegistration?.isConfirmed(
                    isFree: seminar.isFree,
                    ) ??
                  false,
            ),

                  const SizedBox(height: 8),

                  Center(
                    child: TextButton.icon(
                      onPressed: () => _confirmReport(context),
                      icon: const Icon(
                        Icons.flag_outlined,
                        size: 18,
                      ),
                      label: const Text('Laporkan acara ini'),
                      style: TextButton.styleFrom(
                        foregroundColor: cs.error,
                      ),
                    ),
                  ),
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
            padding: pagePadding(
              context,
              top: 12,
              bottom: 12,
            ),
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

                FilledButton(
                  onPressed: seminar.isFull
                      ? null
                      : () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) =>
                                  const RegistrationPage(),
                            ),
                          ),
                  child: Text(
                    seminar.isFull
                        ? 'Kuota Penuh'
                        : 'Daftar Sekarang',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmReport(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Laporkan acara ini?'),
        content: const Text(
          'Laporan akan dikirim ke admin untuk ditinjau. '
          'Gunakan jika acara dinilai tidak sesuai.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Laporkan'),
          ),
        ],
      ),
    );

    if (ok == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Laporan terkirim. Terima kasih.'),
        ),
      );
    }
  }
}

// ======================================================
// BAGIAN MATERI SEMINAR
// ======================================================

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
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text('Memeriksa akses materi...'),
                  ),
                ],
              ),
            ),
          )
        else if (isConfirmed && seminarId != null)
          Card.outlined(
            child: ListTile(
              leading: Icon(
                Icons.menu_book_rounded,
                color: cs.primary,
              ),
              title: const Text(
                'Materi pembelajaran',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text(
                'Buka materi yang disediakan penyelenggara.',
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios,
                size: 16,
              ),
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
                  Icon(
                    Icons.lock_outline,
                    color: Colors.blueGrey,
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Materi belum dapat diakses. '
                      'Pastikan pendaftaran dan pembayaran '
                      'kamu sudah terverifikasi.',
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

// ======================================================
// ORGANIZER CARD
// ======================================================

class _OrganizerCard extends StatefulWidget {
  final Seminar seminar;

  const _OrganizerCard({
    required this.seminar,
  });

  @override
  State<_OrganizerCard> createState() => _OrganizerCardState();
}

class _OrganizerCardState extends State<_OrganizerCard> {
  bool _following = false;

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
                borderRadius: SeminarShape.radius(
                  SeminarShape.medium,
                ),
              ),
              child: Text(
                widget.seminar.organizerInitials,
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
                    widget.seminar.organizer,
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),

            FilledButton.tonal(
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 48),
              ),
              onPressed: () {
                setState(() {
                  _following = !_following;
                });
              },
              child: Text(
                _following ? 'Diikuti' : 'Ikuti',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ======================================================
// INFO GRID
// ======================================================

class _InfoGrid extends StatelessWidget {
  final Seminar seminar;

  const _InfoGrid({
    required this.seminar,
  });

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
              SizedBox(
                width: width,
                child: tile,
              ),
          ],
        );
      },
    );
  }
}

// ======================================================
// INFO TILE
// ======================================================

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
                borderRadius: SeminarShape.radius(
                  SeminarShape.medium,
                ),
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

// ======================================================
// AGENDA ROW
// ======================================================

class _AgendaRow extends StatelessWidget {
  final AgendaItem item;

  const _AgendaRow({
    required this.item,
  });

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
              ],
            ),
          ),
        ],
      ),
    );
  }
}
