import 'package:flutter/material.dart';

/// Warna status (berhasil / menunggu) yang tidak ada di ColorScheme hasil
/// Material Theme Builder. Dibuat terpisah supaya `theme.dart` tim tidak diubah.
@immutable
class SeminarColors {
  final Color success;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color warningContainer;
  final Color onWarningContainer;

  const SeminarColors._({
    required this.success,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.warningContainer,
    required this.onWarningContainer,
  });

  static const SeminarColors _light = SeminarColors._(
    success: Color(0xFF0F766E),
    successContainer: Color(0xFFCCFBF1),
    onSuccessContainer: Color(0xFF0F5E55),
    warning: Color(0xFFF59E0B),
    warningContainer: Color(0xFFFEF3C7),
    onWarningContainer: Color(0xFFB45309),
  );

  static const SeminarColors _dark = SeminarColors._(
    success: Color(0xFF5EEAD4),
    successContainer: Color(0xFF0F5E55),
    onSuccessContainer: Color(0xFFCCFBF1),
    warning: Color(0xFFFBBF24),
    warningContainer: Color(0xFF5B3A06),
    onWarningContainer: Color(0xFFFDE68A),
  );

  static SeminarColors of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? _dark : _light;
}

extension SeminarColorsX on BuildContext {
  SeminarColors get siminar => SeminarColors.of(this);
}
