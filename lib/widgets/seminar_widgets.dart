import 'package:flutter/material.dart';

import '../models/seminar.dart';
import 'seminar_colors.dart';
import '../utils/format.dart';
import 'seminar_layout.dart';

enum StatusTone { info, success, warning, error, neutral }

/// Label status kecil (kategori, "Sudah Bayar", dan seterusnya).
class StatusChip extends StatelessWidget {
  final String label;
  final StatusTone tone;

  const StatusChip(this.label, {super.key, this.tone = StatusTone.info});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final extras = context.siminar;

    final (bg, fg) = switch (tone) {
      StatusTone.info => (cs.primaryContainer, cs.onPrimaryContainer),
      StatusTone.success => (extras.successContainer, extras.onSuccessContainer),
      StatusTone.warning => (extras.warningContainer, extras.onWarningContainer),
      StatusTone.error => (cs.errorContainer, cs.onErrorContainer),
      StatusTone.neutral => (cs.surfaceContainerHigh, cs.onSurfaceVariant),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: SeminarShape.radius(SeminarShape.full),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: fg,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

/// Gambar jaringan dengan latar cadangan jika gagal dimuat.
class SeminarImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;

  const SeminarImage({super.key, required this.url, this.width, this.height});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fallback = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [cs.secondary, cs.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Icon(
        Icons.event_rounded,
        color: cs.onPrimary.withValues(alpha: 0.7),
        size: 32,
      ),
    );

    if (url.trim().isEmpty) return fallback;

    return Image.network(
      url,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (context, error, stackTrace) => fallback,
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : fallback,
    );
  }
}

/// Kartu seminar pada daftar Jelajahi.
class SeminarCard extends StatelessWidget {
  final Seminar seminar;
  final VoidCallback onTap;

  const SeminarCard({super.key, required this.seminar, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final text = theme.textTheme;

    return Card.outlined(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: SeminarShape.radius(SeminarShape.medium),
                child: SeminarImage(url: seminar.imageUrl, width: 96, height: 112),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        StatusChip(seminar.category),
                        const Spacer(),
                        Text(
                          formatRupiah(seminar.price),
                          style: text.labelLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: seminar.isFree
                                ? context.siminar.success
                                : cs.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      seminar.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'oleh ${seminar.organizer}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _MetaRow(
                      icon: Icons.calendar_today_rounded,
                      label: formatDate(seminar.date),
                    ),
                    const SizedBox(height: 4),
                    _MetaRow(
                      icon: Icons.location_on_outlined,
                      label: seminar.location,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaRow({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 14, color: cs.onSurfaceVariant),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
          ),
        ),
      ],
    );
  }
}

/// Indikator langkah pendaftaran (0-based [current]).
class StepIndicator extends StatelessWidget {
  final int current;
  final int steps;

  const StepIndicator({super.key, required this.current, this.steps = 3});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;

    final children = <Widget>[];
    for (var i = 0; i < steps; i++) {
      final done = i < current;
      final active = i == current;
      children.add(
        Container(
          width: 32,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: (done || active) ? cs.primary : cs.surfaceContainerHigh,
          ),
          child: done
              ? Icon(Icons.check_rounded, size: 18, color: cs.onPrimary)
              : Text(
                  '${i + 1}',
                  style: text.labelLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: active ? cs.onPrimary : cs.onSurfaceVariant,
                  ),
                ),
        ),
      );
      if (i < steps - 1) {
        children.add(
          Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 8),
              color: i < current ? cs.primary : cs.outlineVariant,
            ),
          ),
        );
      }
    }

    return Semantics(
      label: 'Langkah ${current + 1} dari $steps',
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
        child: Row(children: children),
      ),
    );
  }
}

/// Judul bagian dengan gaya konsisten.
class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
        ),
        ?trailing,
      ],
    );
  }
}

/// Ringkasan seminar kecil (dipakai di halaman Pendaftaran).
class MiniSeminar extends StatelessWidget {
  final Seminar seminar;
  const MiniSeminar({super.key, required this.seminar});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: SeminarShape.radius(SeminarShape.medium),
              child: SeminarImage(url: seminar.imageUrl, width: 72, height: 72),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  StatusChip(seminar.category),
                  const SizedBox(height: 6),
                  Text(
                    seminar.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${formatDate(seminar.date)} • ${seminar.isOnline ? 'Online' : seminar.location}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
