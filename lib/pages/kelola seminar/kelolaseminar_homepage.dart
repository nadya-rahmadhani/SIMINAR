
import 'package:flutter/material.dart';
import '../../theme.dart';
import 'buat_seminar_page.dart';

// =====================================================
// MAIN SEMENTARA UNTUK MENJALANKAN FITUR KELOLA SEMINAR (supaya tidak bentrok sementara)

void main() {
  final siminarTheme = MaterialTheme(
    ThemeData.light().textTheme,
  );

  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'SIMINAR - Kelola Seminar',
      theme: siminarTheme.light(),
      darkTheme: siminarTheme.dark(),
      themeMode: ThemeMode.system,
      home: const KelolaSeminarHomePage(),
    ),
  );
}

// =====================================================
// SCREEN 1 - DASHBOARD KELOLA SEMINAR
// =====================================================

class KelolaSeminarHomePage extends StatelessWidget {
  const KelolaSeminarHomePage({super.key});

  // Membuka halaman Buat Seminar
  void _bukaBuatSeminar(BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const BuatSeminarPage(),
      ),
    );
  }

  // Sementara untuk fitur yang belum dibuat
  void _comingSoon(BuildContext context, String fitur) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Fitur $fitur belum dibuat'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerLow,

      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                // Header dan statistik
                _buildHeader(context),

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const SizedBox(height: 12),

                      // =================================
                      // TOMBOL BUAT SEMINAR BARU
                      // =================================

                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            _bukaBuatSeminar(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colors.primary,
                            foregroundColor: colors.onPrimary,
                            elevation: 2,
                            shape: RoundedRectangleBorder(
                              borderRadius:
                                  BorderRadius.circular(13),
                            ),
                          ),
                          icon: const Icon(
                            Icons.add,
                            size: 25,
                          ),
                          label: const Text(
                            'Buat Seminar Baru',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(height: 23),

                      // =================================
                      // AKSES CEPAT
                      // =================================

                      _sectionTitle(context, 'Akses cepat'),

                      const SizedBox(height: 12),

                      GridView.count(
                        crossAxisCount: 3,
                        shrinkWrap: true,
                        physics:
                            const NeverScrollableScrollPhysics(),
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.15,
                        children: [
                          _menuCard(
                            context,
                            'Acara saya',
                            Icons.calendar_month_outlined,
                          ),
                          _menuCard(
                            context,
                            'Peserta',
                            Icons.groups_outlined,
                          ),
                          _menuCard(
                            context,
                            'Verifikasi',
                            Icons.credit_card_outlined,
                          ),
                          _menuCard(
                            context,
                            'Materi',
                            Icons.menu_book_outlined,
                          ),
                          _menuCard(
                            context,
                            'Statistik',
                            Icons.bar_chart_rounded,
                          ),
                          _menuCard(
                            context,
                            'Ulasan',
                            Icons.star_border_rounded,
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // =================================
                      // ACARA MENDATANG
                      // =================================

                      Row(
                        children: [
                          Expanded(
                            child: _sectionTitle(
                              context,
                              'Acara mendatang',
                            ),
                          ),

                          TextButton(
                            onPressed: () {
                              _comingSoon(
                                context,
                                'Lihat Semua Acara',
                              );
                            },
                            child: Text(
                              'Lihat semua',
                              style: TextStyle(
                                color: colors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 10),

                      _buildUpcomingEvent(context),

                      const SizedBox(height: 25),

                      // =================================
                      // PENDAFTARAN TERBARU
                      // =================================

                      _sectionTitle(
                        context,
                        'Pendaftaran terbaru',
                      ),

                      const SizedBox(height: 12),

                      _buildRegistrations(context),

                      const SizedBox(height: 25),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),

      // Bottom Navigation
      bottomNavigationBar: _buildBottomNavigation(context),
    );
  }

  // =====================================================
  // HEADER DAN KARTU STATISTIK
  // =====================================================

  Widget _buildHeader(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      height: 248,
      child: Stack(
        children: [
          // Background header
          Container(
            height: 153,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(
              20,
              24,
              20,
              0,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  colors.secondaryContainer,
                  colors.primaryContainer,
                ],
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Workspace Organizer',
                        style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1,
                          color: colors.onPrimaryContainer
                              .withValues(alpha: 0.7),
                        ),
                      ),

                      const SizedBox(height: 7),

                      Text(
                        'Kelola Seminar',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: colors.onPrimaryContainer,
                        ),
                      ),
                    ],
                  ),
                ),

                // Tombol notifikasi
                IconButton(
                  style: IconButton.styleFrom(
                    backgroundColor: colors.onPrimaryContainer
                        .withValues(alpha: 0.13),
                  ),
                  onPressed: () {
                    _comingSoon(context, 'Notifikasi');
                  },
                  icon: Icon(
                    Icons.notifications_none,
                    color: colors.onPrimaryContainer,
                  ),
                ),
              ],
            ),
          ),

          // Statistik di bawah header
          Positioned(
            top: 115,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        context,
                        '12',
                        'Total seminar',
                        Icons.calendar_month_outlined,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: _statCard(
                        context,
                        '1.248',
                        'Pendaftar',
                        Icons.groups_outlined,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 10),

                Row(
                  children: [
                    Expanded(
                      child: _statCard(
                        context,
                        '864',
                        'Peserta hadir',
                        Icons.confirmation_number_outlined,
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: _statCard(
                        context,
                        '18',
                        'Bayar tertunda',
                        Icons.monetization_on_outlined,
                        isPayment: true,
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

  // =====================================================
  // KARTU STATISTIK
  // =====================================================

  Widget _statCard(
    BuildContext context,
    String number,
    String label,
    IconData icon, {
    bool isPayment = false,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 61,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 35,
            width: 35,
            decoration: BoxDecoration(
              color: isPayment
                  ? colors.secondaryFixed
                  : colors.primaryFixed,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              icon,
              size: 19,
              color: isPayment
                  ? colors.onSecondaryFixedVariant
                  : colors.onPrimaryFixedVariant,
            ),
          ),

          const SizedBox(width: 9),

          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  number,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),

                Text(
                  label,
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

  // =====================================================
  // JUDUL SECTION
  // =====================================================

  Widget _sectionTitle(BuildContext context, String title) {
    final colors = Theme.of(context).colorScheme;

    return Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w800,
        color: colors.onSurface,
      ),
    );
  }

  // =====================================================
  // MENU AKSES CEPAT
  // =====================================================

  Widget _menuCard(
    BuildContext context,
    String label,
    IconData icon,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          _comingSoon(context, label);
        },
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 38,
              width: 38,
              decoration: BoxDecoration(
                color: colors.primaryFixed,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                icon,
                size: 21,
                color: colors.onPrimaryFixedVariant,
              ),
            ),

            const SizedBox(height: 7),

            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =====================================================
  // ACARA MENDATANG
  // =====================================================

  Widget _buildUpcomingEvent(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: colors.surfaceContainerLowest,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        borderRadius: BorderRadius.circular(15),
        onTap: () {
          _comingSoon(context, 'Detail Seminar');
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              // Placeholder gambar seminar
              Container(
                width: 76,
                height: 72,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: LinearGradient(
                    colors: [
                      colors.secondaryContainer,
                      colors.primaryContainer,
                    ],
                  ),
                ),
                child: Icon(
                  Icons.co_present_outlined,
                  color: colors.onPrimaryContainer,
                  size: 34,
                ),
              ),

              const SizedBox(width: 11),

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
                        color: colors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'AKTIF',
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                          color: colors.onTertiaryContainer,
                        ),
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      'Future of AI & Human Creativity',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: colors.onSurface,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      '12 Des 2026 • 182 peserta',
                      style: TextStyle(
                        fontSize: 9,
                        color: colors.onSurfaceVariant,
                      ),
                    ),

                    const SizedBox(height: 8),

                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: 0.74,
                        minHeight: 4,
                        backgroundColor:
                            colors.surfaceContainerHighest,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          colors.primary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 7),

              Icon(
                Icons.chevron_right,
                color: colors.onSurface,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // =====================================================
  // PENDAFTARAN TERBARU
  // =====================================================

  Widget _buildRegistrations(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          _registrationRow(
            context,
            'NP',
            'Nadia Putri',
            '1 jam lalu • Future of AI',
            true,
          ),

          Divider(
            height: 1,
            color: colors.outlineVariant,
          ),

          _registrationRow(
            context,
            'RR',
            'Rizky Ramadhan',
            '2 jam lalu • Future of AI',
            false,
          ),

          Divider(
            height: 1,
            color: colors.outlineVariant,
          ),

          _registrationRow(
            context,
            'SW',
            'Sarah Wijaya',
            '3 jam lalu • Future of AI',
            true,
          ),
        ],
      ),
    );
  }

  // =====================================================
  // BARIS PENDAFTARAN
  // =====================================================

  Widget _registrationRow(
    BuildContext context,
    String initials,
    String name,
    String detail,
    bool verified,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 11,
      ),
      child: Row(
        children: [
          Container(
            height: 37,
            width: 37,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primaryFixed,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(
              initials,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: colors.onPrimaryFixedVariant,
              ),
            ),
          ),

          const SizedBox(width: 10),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: colors.onSurface,
                  ),
                ),

                const SizedBox(height: 3),

                Text(
                  detail,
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

          const SizedBox(width: 5),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: verified
                  ? colors.tertiaryContainer
                  : colors.secondaryFixed,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              verified ? 'TERVERIFIKASI' : 'MENUNGGU',
              style: TextStyle(
                fontSize: 8,
                fontWeight: FontWeight.bold,
                color: verified
                    ? colors.onTertiaryContainer
                    : colors.onSecondaryFixedVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =====================================================
  // BOTTOM NAVIGATION
  // =====================================================

  Widget _buildBottomNavigation(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      color: colors.surfaceContainerLowest,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: SizedBox(
              height: 62,
              child: Row(
                children: [
                  _bottomItem(
                    context,
                    'Beranda',
                    Icons.home_outlined,
                  ),
                  _bottomItem(
                    context,
                    'Jelajahi',
                    Icons.search,
                  ),
                  _bottomItem(
                    context,
                    'Aktivitas',
                    Icons.confirmation_number_outlined,
                  ),
                  _bottomItem(
                    context,
                    'Kelola',
                    Icons.grid_view_rounded,
                    selected: true,
                  ),
                  _bottomItem(
                    context,
                    'Profil',
                    Icons.person_outline,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // =====================================================
  // ITEM BOTTOM NAVIGATION
  // =====================================================

  Widget _bottomItem(
    BuildContext context,
    String label,
    IconData icon, {
    bool selected = false,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Expanded(
      child: InkWell(
        onTap: selected
            ? null
            : () => _comingSoon(context, label),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 22,
              color: selected
                  ? colors.primary
                  : colors.onSurfaceVariant,
            ),

            const SizedBox(height: 5),

            Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: selected
                    ? colors.primary
                    : colors.onSurfaceVariant,
                fontWeight: selected
                    ? FontWeight.bold
                    : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
