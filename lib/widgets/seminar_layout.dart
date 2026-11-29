import 'package:flutter/material.dart';

/// Lebar maksimum konten halaman Jelajah Seminar (dp). Di layar lebar
/// (tablet/web) konten dipusatkan agar baris teks tetap nyaman dibaca.
const double kContentMaxWidth = 640;

/// Token radius sudut (skala bentuk Material 3).
class SeminarShape {
  SeminarShape._();

  static const double small = 8;
  static const double medium = 12;
  static const double large = 16;
  static const double extraLarge = 20;
  static const double full = 999;

  static BorderRadius radius(double value) => BorderRadius.circular(value);
}

/// Padding halaman yang otomatis menambah sisi kiri/kanan di layar lebar
/// sehingga isi tetap berada dalam [kContentMaxWidth].
EdgeInsets pagePadding(
  BuildContext context, {
  double horizontal = 20,
  double top = 16,
  double bottom = 24,
}) {
  final width = MediaQuery.sizeOf(context).width;
  final extra = ((width - kContentMaxWidth) / 2).clamp(0.0, double.infinity);
  final h = horizontal + extra;
  return EdgeInsets.fromLTRB(h, top, h, bottom);
}

/// Membatasi lebar [child] dan memusatkannya (untuk bilah bawah dsb).
class CenteredContent extends StatelessWidget {
  const CenteredContent({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: kContentMaxWidth),
          child: child,
        ),
      );
}
