import 'package:flutter/material.dart';

class AppTheme {
  // Core colors
  static const Color bgDeep = Color(0xFF080810);
  static const Color bgBase = Color(0xFF0A0A0F);
  static const Color bgSurface = Color(0xFF0D0D1A);
  static const Color glassWhite = Color(0x0FFFFFFF);
  static const Color glassBorder = Color(0x1AFFFFFF);
  static const Color glassBorderMid = Color(0x26FFFFFF);

  // Brand gradient colors
  static const Color purple = Color(0xFF7C3AED);
  static const Color purpleLight = Color(0xFFA78BFA);
  static const Color pink = Color(0xFFEC4899);
  static const Color cyan = Color(0xFF38BDF8);
  static const Color teal = Color(0xFF34D399);

  // Text
  static const Color textPrimary = Color(0xFFFFFFFF);
  static const Color textSecondary = Color(0x99FFFFFF);
  static const Color textTertiary = Color(0x4DFFFFFF);
  static const Color textHint = Color(0x33FFFFFF);

  // Character gradient
  static const List<Color> characterGradient = [
    Color(0xFFC4B5FD),
    Color(0xFFA855F7),
    Color(0xFFEC4899),
    Color(0xFF38BDF8),
  ];

  // Orb colors (blurred ambient)
  static const Color orbPurple = Color(0xFF4F46E5);
  static const Color orbPink = Color(0xFFEC4899);
  static const Color orbCyan = Color(0xFF06B6D4);

  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgBase,
      colorScheme: const ColorScheme.dark(
        primary: purple,
        secondary: pink,
        surface: bgSurface,
      ),
      fontFamily: '.SF Pro Display',
      useMaterial3: true,
    );
  }

  static LinearGradient get brandGradient => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [purple, pink],
      );

  static LinearGradient get characterGrad => const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        stops: [0.0, 0.35, 0.65, 1.0],
        colors: characterGradient,
      );
}
