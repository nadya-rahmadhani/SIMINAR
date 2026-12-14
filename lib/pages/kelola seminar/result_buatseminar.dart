
import 'package:flutter/material.dart';

import '../explore_page.dart';

// =====================================================
// HALAMAN BERHASIL PUBLIKASI
// =====================================================

class SeminarPublishedPage extends StatelessWidget {
  final String title;
  final String? posterUrl;
  final DateTime startDatetime;
  final String eventInfo;
  final String? warningMessage;

  const SeminarPublishedPage({
    super.key,
    required this.title,
    required this.startDatetime,
    required this.eventInfo,
    this.posterUrl,
    this.warningMessage,
  });

  @override
  Widget build(BuildContext context) {
    return _SeminarResultPage(
      title: title,
      posterUrl: posterUrl,
      startDatetime: startDatetime,
      eventInfo: eventInfo,
      warningMessage: warningMessage,
      isPublished: true,
    );
  }
}

// =====================================================
// HALAMAN BERHASIL SIMPAN DRAFT
// =====================================================

class SeminarDraftPage extends StatelessWidget {
  final String title;
  final String? posterUrl;
  final DateTime startDatetime;
  final String eventInfo;
  final String? warningMessage;
  final WidgetBuilder? createAnotherBuilder;

  const SeminarDraftPage({
    super.key,
    required this.title,
    required this.startDatetime,
    required this.eventInfo,
    this.posterUrl,
    this.warningMessage,
    this.createAnotherBuilder,
  });

  @override
  Widget build(BuildContext context) {
    return _SeminarResultPage(
      title: title,
      posterUrl: posterUrl,
      startDatetime: startDatetime,
      eventInfo: eventInfo,
      warningMessage: warningMessage,
      isPublished: false,
      createAnotherBuilder: createAnotherBuilder,
    );
  }
}

// =====================================================
// KOMPONEN HALAMAN HASIL
// =====================================================

class _SeminarResultPage extends StatelessWidget {
  final String title;
  final String? posterUrl;
  final DateTime startDatetime;
  final String eventInfo;
  final String? warningMessage;
  final bool isPublished;
  final WidgetBuilder? createAnotherBuilder;

  const _SeminarResultPage({
    required this.title,
    required this.startDatetime,
    required this.eventInfo,
    required this.isPublished,
    this.posterUrl,
    this.warningMessage,
    this.createAnotherBuilder,
  });

  String get _formattedDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr',
      'Mei', 'Jun', 'Jul', 'Agu',
      'Sep', 'Okt', 'Nov', 'Des',
    ];

    return '${startDatetime.day} '
        '${months[startDatetime.month - 1]} '
        '${startDatetime.year}';
  }

  void _goToManage(BuildContext context) {
    // Kembali ke dashboard Kelola Seminar.
    // Mengirim true agar dashboard melakukan refresh.
    Navigator.pop(context, true);
  }

  void _goToExplore(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ExplorePage(
          initialSearch: title,
        ),
      ),
    );
  }

  void _createAnother(BuildContext context) {
    if (createAnotherBuilder == null) return;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: createAnotherBuilder!,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final heading = isPublished
        ? 'Seminar dipublikasikan!'
        : 'Draft berhasil disimpan!';

    final description = isPublished
        ? 'Acara kamu langsung tayang di Jelajahi '
            'tanpa menunggu persetujuan admin.'
        : 'Seminar berhasil disimpan sebagai draft. '
            'Kamu bisa melanjutkan pengeditan dan '
            'mempublikasikannya nanti.';

    final status = isPublished ? 'AKTIF' : 'DRAFT';

    return Scaffold(
      backgroundColor: colors.surface,

      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: 430,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 26,
                  vertical: 30,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                   Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: isPublished
                            ? colors.tertiaryContainer
                            : colors.secondaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isPublished
                            ? Icons.check_rounded
                            : Icons.save_outlined,
                        size: 43,
                        color: isPublished
                            ? colors.tertiary
                            : colors.secondary,
                      ),
                    ),

                    const SizedBox(height: 32),

                    // HEADING
                    Text(
                      heading,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w500,
                        color: colors.onSurface,
                      ),
                    ),

                    const SizedBox(height: 10),

                    // DESCRIPTION
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        height: 1.6,
                        color: colors.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 24),

                    // SEMINAR CARD
                    _seminarCard(context, status),

                    // WARNING IF SPEAKER FAILED
                    if (warningMessage != null) ...[
                      const SizedBox(height: 14),

                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: colors.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'Perhatian: Seminar sudah tersimpan, '
                          'tetapi pembicara belum berhasil '
                          'dihubungkan. $warningMessage',
                          style: TextStyle(
                            fontSize: 11,
                            color: colors.onErrorContainer,
                          ),
                        ),
                      ),
                    ],

                    const SizedBox(height: 20),

                    // PRIMARY BUTTON
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton(
                        onPressed: () => _goToManage(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: colors.primary,
                          foregroundColor: colors.onPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: Text(
                          isPublished
                              ? 'Kelola Acara'
                              : 'Kelola Draft',
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // SECONDARY BUTTON
                    if (isPublished)
                      TextButton(
                        onPressed: () => _goToExplore(context),
                        child: Text(
                          'Lihat di Jelajahi',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    else if (createAnotherBuilder != null)
                      TextButton(
                        onPressed: () => _createAnother(context),
                        child: Text(
                          'Buat Seminar Baru',
                          style: TextStyle(
                            color: colors.primary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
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

  // =====================================================
  // SEMINAR CARD
  // =====================================================

  Widget _seminarCard(
    BuildContext context,
    String status,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: colors.outlineVariant.withValues(alpha: 0.5),
        ),
      ),

      child: Row(
        children: [
          // POSTER
          ClipRRect(
            borderRadius: BorderRadius.circular(11),
            child: SizedBox(
              width: 72,
              height: 72,
              child: posterUrl != null &&
                      posterUrl!.isNotEmpty
                  ? Image.network(
                      posterUrl!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) {
                        return _posterPlaceholder(context);
                      },
                    )
                  : _posterPlaceholder(context),
            ),
          ),

          const SizedBox(width: 11),

          // INFORMATION
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isPublished
                        ? colors.secondaryContainer
                        : colors.tertiaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w800,
                      color: isPublished
                          ? colors.onSecondaryContainer
                          : colors.onTertiaryContainer,
                    ),
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  '$_formattedDate • $eventInfo',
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
    );
  }

  Widget _posterPlaceholder(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      color: colors.surfaceContainerHighest,
      child: Icon(
        Icons.image_outlined,
        color: colors.onSurfaceVariant,
        size: 28,
      ),
    );
  }
}
