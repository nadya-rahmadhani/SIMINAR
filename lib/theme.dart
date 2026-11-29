import "package:flutter/material.dart";

class MaterialTheme {
  final TextTheme textTheme;

  const MaterialTheme(this.textTheme);

  static ColorScheme lightScheme() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xff004ac6),
      surfaceTint: Color(0xff0053db),
      onPrimary: Color(0xffffffff),
      primaryContainer: Color(0xff2563eb),
      onPrimaryContainer: Color(0xffeeefff),
      secondary: Color(0xff000615),
      onSecondary: Color(0xffffffff),
      secondaryContainer: Color(0xff0b1f3a),
      onSecondaryContainer: Color(0xff7587a7),
      tertiary: Color(0xff006b5f),
      onTertiary: Color(0xffffffff),
      tertiaryContainer: Color(0xff14b8a6),
      onTertiaryContainer: Color(0xff00423b),
      error: Color(0xffb61722),
      onError: Color(0xffffffff),
      errorContainer: Color(0xffda3437),
      onErrorContainer: Color(0xfffffbff),
      surface: Color(0xfffbf9fa),
      onSurface: Color(0xff1b1b1d),
      onSurfaceVariant: Color(0xff434655),
      outline: Color(0xff737686),
      outlineVariant: Color(0xffc3c6d7),
      shadow: Color(0xff000000),
      scrim: Color(0xff000000),
      inverseSurface: Color(0xff303032),
      inversePrimary: Color(0xffb4c5ff),
      primaryFixed: Color(0xffdbe1ff),
      onPrimaryFixed: Color(0xff00174b),
      primaryFixedDim: Color(0xffb4c5ff),
      onPrimaryFixedVariant: Color(0xff003ea8),
      secondaryFixed: Color(0xffd6e3ff),
      onSecondaryFixed: Color(0xff071c36),
      secondaryFixedDim: Color(0xffb5c7ea),
      onSecondaryFixedVariant: Color(0xff364764),
      tertiaryFixed: Color(0xff71f8e4),
      onTertiaryFixed: Color(0xff00201c),
      tertiaryFixedDim: Color(0xff4fdbc8),
      onTertiaryFixedVariant: Color(0xff005048),
      surfaceDim: Color(0xffdbd9db),
      surfaceBright: Color(0xfffbf9fa),
      surfaceContainerLowest: Color(0xffffffff),
      surfaceContainerLow: Color(0xfff5f3f5),
      surfaceContainer: Color(0xffefedef),
      surfaceContainerHigh: Color(0xffeae7e9),
      surfaceContainerHighest: Color(0xffe4e2e4),
    );
  }

  ThemeData light() {
    return theme(lightScheme());
  }

  static ColorScheme lightMediumContrastScheme() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xff002f84),
      surfaceTint: Color(0xff0053db),
      onPrimary: Color(0xffffffff),
      primaryContainer: Color(0xff2563eb),
      onPrimaryContainer: Color(0xffffffff),
      secondary: Color(0xff000615),
      onSecondary: Color(0xffffffff),
      secondaryContainer: Color(0xff0b1f3a),
      onSecondaryContainer: Color(0xff99abcc),
      tertiary: Color(0xff003e37),
      onTertiary: Color(0xffffffff),
      tertiaryContainer: Color(0xff007b6e),
      onTertiaryContainer: Color(0xffffffff),
      error: Color(0xff73000d),
      onError: Color(0xffffffff),
      errorContainer: Color(0xffcf2c30),
      onErrorContainer: Color(0xffffffff),
      surface: Color(0xfffbf9fa),
      onSurface: Color(0xff101113),
      onSurfaceVariant: Color(0xff323643),
      outline: Color(0xff4e5261),
      outlineVariant: Color(0xff696c7c),
      shadow: Color(0xff000000),
      scrim: Color(0xff000000),
      inverseSurface: Color(0xff303032),
      inversePrimary: Color(0xffb4c5ff),
      primaryFixed: Color(0xff2563eb),
      onPrimaryFixed: Color(0xffffffff),
      primaryFixedDim: Color(0xff004ac6),
      onPrimaryFixedVariant: Color(0xffffffff),
      secondaryFixed: Color(0xff5c6e8d),
      onSecondaryFixed: Color(0xffffffff),
      secondaryFixedDim: Color(0xff445573),
      onSecondaryFixedVariant: Color(0xffffffff),
      tertiaryFixed: Color(0xff007b6e),
      onTertiaryFixed: Color(0xffffffff),
      tertiaryFixedDim: Color(0xff006056),
      onTertiaryFixedVariant: Color(0xffffffff),
      surfaceDim: Color(0xffc7c6c8),
      surfaceBright: Color(0xfffbf9fa),
      surfaceContainerLowest: Color(0xffffffff),
      surfaceContainerLow: Color(0xfff5f3f5),
      surfaceContainer: Color(0xffeae7e9),
      surfaceContainerHigh: Color(0xffdedcde),
      surfaceContainerHighest: Color(0xffd3d1d3),
    );
  }

  ThemeData lightMediumContrast() {
    return theme(lightMediumContrastScheme());
  }

  static ColorScheme lightHighContrastScheme() {
    return const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xff00266e),
      surfaceTint: Color(0xff0053db),
      onPrimary: Color(0xffffffff),
      primaryContainer: Color(0xff0040ad),
      onPrimaryContainer: Color(0xffffffff),
      secondary: Color(0xff000615),
      onSecondary: Color(0xffffffff),
      secondaryContainer: Color(0xff0b1f3a),
      onSecondaryContainer: Color(0xffc2d5f8),
      tertiary: Color(0xff00332d),
      onTertiary: Color(0xffffffff),
      tertiaryContainer: Color(0xff00534a),
      onTertiaryContainer: Color(0xffffffff),
      error: Color(0xff600009),
      onError: Color(0xffffffff),
      errorContainer: Color(0xff970014),
      onErrorContainer: Color(0xffffffff),
      surface: Color(0xfffbf9fa),
      onSurface: Color(0xff000000),
      onSurfaceVariant: Color(0xff000000),
      outline: Color(0xff282c39),
      outlineVariant: Color(0xff454957),
      shadow: Color(0xff000000),
      scrim: Color(0xff000000),
      inverseSurface: Color(0xff303032),
      inversePrimary: Color(0xffb4c5ff),
      primaryFixed: Color(0xff0040ad),
      onPrimaryFixed: Color(0xffffffff),
      primaryFixedDim: Color(0xff002c7c),
      onPrimaryFixedVariant: Color(0xffffffff),
      secondaryFixed: Color(0xff384a67),
      onSecondaryFixed: Color(0xffffffff),
      secondaryFixedDim: Color(0xff21334f),
      onSecondaryFixedVariant: Color(0xffffffff),
      tertiaryFixed: Color(0xff00534a),
      onTertiaryFixed: Color(0xffffffff),
      tertiaryFixedDim: Color(0xff003a33),
      onTertiaryFixedVariant: Color(0xffffffff),
      surfaceDim: Color(0xffbab8ba),
      surfaceBright: Color(0xfffbf9fa),
      surfaceContainerLowest: Color(0xffffffff),
      surfaceContainerLow: Color(0xfff2f0f2),
      surfaceContainer: Color(0xffe4e2e4),
      surfaceContainerHigh: Color(0xffd6d4d6),
      surfaceContainerHighest: Color(0xffc7c6c8),
    );
  }

  ThemeData lightHighContrast() {
    return theme(lightHighContrastScheme());
  }

  static ColorScheme darkScheme() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xffb4c5ff),
      surfaceTint: Color(0xffb4c5ff),
      onPrimary: Color(0xff002a78),
      primaryContainer: Color(0xff2563eb),
      onPrimaryContainer: Color(0xffeeefff),
      secondary: Color(0xffb5c7ea),
      onSecondary: Color(0xff1f314d),
      secondaryContainer: Color(0xff0b1f3a),
      onSecondaryContainer: Color(0xff7587a7),
      tertiary: Color(0xff4fdbc8),
      onTertiary: Color(0xff003731),
      tertiaryContainer: Color(0xff14b8a6),
      onTertiaryContainer: Color(0xff00423b),
      error: Color(0xffffb3ad),
      onError: Color(0xff68000a),
      errorContainer: Color(0xffff5451),
      onErrorContainer: Color(0xff410004),
      surface: Color(0xff131315),
      onSurface: Color(0xffe4e2e4),
      onSurfaceVariant: Color(0xffc3c6d7),
      outline: Color(0xff8d90a0),
      outlineVariant: Color(0xff434655),
      shadow: Color(0xff000000),
      scrim: Color(0xff000000),
      inverseSurface: Color(0xffe4e2e4),
      inversePrimary: Color(0xff0053db),
      primaryFixed: Color(0xffdbe1ff),
      onPrimaryFixed: Color(0xff00174b),
      primaryFixedDim: Color(0xffb4c5ff),
      onPrimaryFixedVariant: Color(0xff003ea8),
      secondaryFixed: Color(0xffd6e3ff),
      onSecondaryFixed: Color(0xff071c36),
      secondaryFixedDim: Color(0xffb5c7ea),
      onSecondaryFixedVariant: Color(0xff364764),
      tertiaryFixed: Color(0xff71f8e4),
      onTertiaryFixed: Color(0xff00201c),
      tertiaryFixedDim: Color(0xff4fdbc8),
      onTertiaryFixedVariant: Color(0xff005048),
      surfaceDim: Color(0xff131315),
      surfaceBright: Color(0xff39393b),
      surfaceContainerLowest: Color(0xff0d0e10),
      surfaceContainerLow: Color(0xff1b1b1d),
      surfaceContainer: Color(0xff1f2021),
      surfaceContainerHigh: Color(0xff292a2b),
      surfaceContainerHighest: Color(0xff343536),
    );
  }

  ThemeData dark() {
    return theme(darkScheme());
  }

  static ColorScheme darkMediumContrastScheme() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xffd2dbff),
      surfaceTint: Color(0xffb4c5ff),
      onPrimary: Color(0xff002061),
      primaryContainer: Color(0xff618bff),
      onPrimaryContainer: Color(0xff000000),
      secondary: Color(0xffccddff),
      onSecondary: Color(0xff132641),
      secondaryContainer: Color(0xff7f91b2),
      onSecondaryContainer: Color(0xff000000),
      tertiary: Color(0xff6af2de),
      onTertiary: Color(0xff002b26),
      tertiaryContainer: Color(0xff14b8a6),
      onTertiaryContainer: Color(0xff001e1a),
      error: Color(0xffffd2ce),
      onError: Color(0xff540007),
      errorContainer: Color(0xffff5451),
      onErrorContainer: Color(0xff000000),
      surface: Color(0xff131315),
      onSurface: Color(0xffffffff),
      onSurfaceVariant: Color(0xffd9dbed),
      outline: Color(0xffaeb1c2),
      outlineVariant: Color(0xff8c90a0),
      shadow: Color(0xff000000),
      scrim: Color(0xff000000),
      inverseSurface: Color(0xffe4e2e4),
      inversePrimary: Color(0xff003faa),
      primaryFixed: Color(0xffdbe1ff),
      onPrimaryFixed: Color(0xff000e35),
      primaryFixedDim: Color(0xffb4c5ff),
      onPrimaryFixedVariant: Color(0xff002f84),
      secondaryFixed: Color(0xffd6e3ff),
      onSecondaryFixed: Color(0xff00112a),
      secondaryFixedDim: Color(0xffb5c7ea),
      onSecondaryFixedVariant: Color(0xff253753),
      tertiaryFixed: Color(0xff71f8e4),
      onTertiaryFixed: Color(0xff001511),
      tertiaryFixedDim: Color(0xff4fdbc8),
      onTertiaryFixedVariant: Color(0xff003e37),
      surfaceDim: Color(0xff131315),
      surfaceBright: Color(0xff444446),
      surfaceContainerLowest: Color(0xff070709),
      surfaceContainerLow: Color(0xff1d1d1f),
      surfaceContainer: Color(0xff272829),
      surfaceContainerHigh: Color(0xff323234),
      surfaceContainerHighest: Color(0xff3d3d3f),
    );
  }

  ThemeData darkMediumContrast() {
    return theme(darkMediumContrastScheme());
  }

  static ColorScheme darkHighContrastScheme() {
    return const ColorScheme(
      brightness: Brightness.dark,
      primary: Color(0xffedefff),
      surfaceTint: Color(0xffb4c5ff),
      onPrimary: Color(0xff000000),
      primaryContainer: Color(0xffaec1ff),
      onPrimaryContainer: Color(0xff000928),
      secondary: Color(0xffebf0ff),
      onSecondary: Color(0xff000000),
      secondaryContainer: Color(0xffb1c3e6),
      onSecondaryContainer: Color(0xff000b1f),
      tertiary: Color(0xffaffff1),
      onTertiary: Color(0xff000000),
      tertiaryContainer: Color(0xff4ad7c4),
      onTertiaryContainer: Color(0xff000e0b),
      error: Color(0xffffecea),
      onError: Color(0xff000000),
      errorContainer: Color(0xffffaea8),
      onErrorContainer: Color(0xff220001),
      surface: Color(0xff131315),
      onSurface: Color(0xffffffff),
      onSurfaceVariant: Color(0xffffffff),
      outline: Color(0xffedefff),
      outlineVariant: Color(0xffbfc2d3),
      shadow: Color(0xff000000),
      scrim: Color(0xff000000),
      inverseSurface: Color(0xffe4e2e4),
      inversePrimary: Color(0xff003faa),
      primaryFixed: Color(0xffdbe1ff),
      onPrimaryFixed: Color(0xff000000),
      primaryFixedDim: Color(0xffb4c5ff),
      onPrimaryFixedVariant: Color(0xff000e35),
      secondaryFixed: Color(0xffd6e3ff),
      onSecondaryFixed: Color(0xff000000),
      secondaryFixedDim: Color(0xffb5c7ea),
      onSecondaryFixedVariant: Color(0xff00112a),
      tertiaryFixed: Color(0xff71f8e4),
      onTertiaryFixed: Color(0xff000000),
      tertiaryFixedDim: Color(0xff4fdbc8),
      onTertiaryFixedVariant: Color(0xff001511),
      surfaceDim: Color(0xff131315),
      surfaceBright: Color(0xff505052),
      surfaceContainerLowest: Color(0xff000000),
      surfaceContainerLow: Color(0xff1f2021),
      surfaceContainer: Color(0xff303032),
      surfaceContainerHigh: Color(0xff3b3b3d),
      surfaceContainerHighest: Color(0xff464748),
    );
  }

  ThemeData darkHighContrast() {
    return theme(darkHighContrastScheme());
  }


  ThemeData theme(ColorScheme colorScheme) => ThemeData(
     useMaterial3: true,
     brightness: colorScheme.brightness,
     colorScheme: colorScheme,
     textTheme: textTheme.apply(
       bodyColor: colorScheme.onSurface,
       displayColor: colorScheme.onSurface,
     ),
     scaffoldBackgroundColor: colorScheme.background,
     canvasColor: colorScheme.surface,
  );


  List<ExtendedColor> get extendedColors => [
  ];
}

class ExtendedColor {
  final Color seed, value;
  final ColorFamily light;
  final ColorFamily lightHighContrast;
  final ColorFamily lightMediumContrast;
  final ColorFamily dark;
  final ColorFamily darkHighContrast;
  final ColorFamily darkMediumContrast;

  const ExtendedColor({
    required this.seed,
    required this.value,
    required this.light,
    required this.lightHighContrast,
    required this.lightMediumContrast,
    required this.dark,
    required this.darkHighContrast,
    required this.darkMediumContrast,
  });
}

class ColorFamily {
  const ColorFamily({
    required this.color,
    required this.onColor,
    required this.colorContainer,
    required this.onColorContainer,
  });

  final Color color;
  final Color onColor;
  final Color colorContainer;
  final Color onColorContainer;
}
