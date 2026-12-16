import 'dart:math' as math;
import 'package:flutter/material.dart';

import 'auth_page.dart';

class _OnboardingSlide {
  final String tag;
  final String title;
  final String description;
  final IconData centerIcon;

  const _OnboardingSlide({
    required this.tag,
    required this.title,
    required this.description,
    required this.centerIcon,
  });
}

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentIndex = 0;

  static const List<_OnboardingSlide> _slides = [
    _OnboardingSlide(
      tag: 'DISCOVER',
      title: 'Temukan wawasan yang\nmengubah langkahmu',
      description:
          'Jelajahi seminar pilihan, temui pakar, dan buka peluang\nbaru untuk bertumbuh.',
      centerIcon: Icons.search_rounded,
    ),
    _OnboardingSlide(
      tag: 'ORGANIZE',
      title: 'Dari ide menjadi acara yang\nberdampak',
      description:
          'Buat, publikasikan, dan kelola seminarmu sendiri—\nlangsung dari satu akun.',
      centerIcon: Icons.calendar_month_outlined,
    ),
    _OnboardingSlide(
      tag: 'GROW',
      title: 'Bangun koneksi. Ukur\npertumbuhan.',
      description:
          'Pantau performa acara, kelola peserta, dan berkembang\nbersama komunitas.',
      centerIcon: Icons.bar_chart_rounded,
    ),
  ];

  void _goToAuth() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const AuthPage()),
    );
  }

  void _nextSlide() {
    if (_currentIndex < _slides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    } else {
      _goToAuth();
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLastPage = _currentIndex == _slides.length - 1;

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // BAGIAN ATAS: ILUSTRASI GRADASI BIRU + FLOATING BADGES
          Expanded(
            flex: 11,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _slides.length,
              onPageChanged: (index) => setState(() => _currentIndex = index),
              itemBuilder: (context, index) {
                return _buildHeroIllustration(_slides[index]);
              },
            ),
          ),

          // BAGIAN BAWAH: TEKS & TOMBOL NAVIGASI (ANTI-OVERFLOW)
          Expanded(
            flex: 10,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 22, 28, 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: math.max(0, constraints.maxHeight - 38),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          children: [
                            Text(
                              _slides[_currentIndex].tag,
                              style: const TextStyle(
                                color: Color(0xFF004AC6),
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.6,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _slides[_currentIndex].title,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF0F172A),
                                fontSize: 22,
                                fontWeight: FontWeight.w700,
                                height: 1.28,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _slides[_currentIndex].description,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Color(0xFF64748B),
                                fontSize: 12.5,
                                height: 1.5,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Column(
                          children: [
                            // Indikator halaman (Dots)
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: List.generate(_slides.length, (index) {
                                final active = index == _currentIndex;
                                return AnimatedContainer(
                                  duration: const Duration(milliseconds: 220),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  width: active ? 22 : 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    color: active
                                        ? const Color(0xFF004AC6)
                                        : const Color(0xFFCBD5E1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                );
                              }),
                            ),
                            const SizedBox(height: 18),

                            // Tombol Utama (Lanjut > / Mulai Sekarang >)
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: _nextSlide,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF004AC6),
                                  foregroundColor: Colors.white,
                                  elevation: 4,
                                  shadowColor: const Color(0xFF004AC6)
                                      .withValues(alpha: 0.35),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      isLastPage ? 'Mulai Sekarang' : 'Lanjut',
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    const Icon(Icons.chevron_right_rounded,
                                        size: 20),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),

                            // Tombol Lewati
                            TextButton(
                              onPressed: _goToAuth,
                              child: const Text(
                                'Lewati',
                                style: TextStyle(
                                  color: Color(0xFF64748B),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroIllustration(_OnboardingSlide slide) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF061536),
            Color(0xFF0B2562),
            Color(0xFF0A4AD6),
          ],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Lingkaran konsentris luar
            Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.08),
                  width: 1.2,
                ),
              ),
            ),
            // Lingkaran konsentris dalam
            Container(
              width: 175,
              height: 175,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.04),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.10),
                  width: 1.2,
                ),
              ),
            ),

            // Kotak ikon utama di tengah
            Container(
              width: 92,
              height: 92,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF3B82F6),
                    Color(0xFF1D4ED8),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.25),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.28),
                    blurRadius: 24,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Icon(
                slide.centerIcon,
                color: Colors.white,
                size: 40,
              ),
            ),

            // Floating Badge Kiri Atas ("24 Mei")
            Positioned(
              top: 28,
              left: 34,
              child: Transform.rotate(
                angle: -4 * math.pi / 180,
                child: _buildFloatingChip(
                  icon: Icons.calendar_today_rounded,
                  label: '24 Mei',
                ),
              ),
            ),

            // Floating Badge Kanan Bawah ("1.2K+")
            Positioned(
              bottom: 28,
              right: 34,
              child: Transform.rotate(
                angle: 4 * math.pi / 180,
                child: _buildFloatingChip(
                  icon: Icons.people_outline_rounded,
                  label: '1.2K+',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFloatingChip({
    required IconData icon,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: const Color(0xFF004AC6)),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFF0F172A),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}