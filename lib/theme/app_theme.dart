import 'package:flutter/material.dart';

class AppTheme {
  // ── Core palette ──────────────────────────────────────────────
  static const Color bgDeep    = Color(0xFF020205);
  static const Color bgBase    = Color(0xFF040408);
  static const Color bgSurface = Color(0xFF07070F);

  // Glass layers
  static const Color glass0    = Color(0x06FFFFFF); // near-invisible
  static const Color glass1    = Color(0x0BFFFFFF);
  static const Color glass2    = Color(0x12FFFFFF);
  static const Color glass3    = Color(0x1AFFFFFF);
  static const Color glassWhite = Color(0x0FFFFFFF);

  // Borders
  static const Color glassBorder    = Color(0x18FFFFFF);
  static const Color glassBorderMid = Color(0x22FFFFFF);
  static const Color glassBorderHi  = Color(0x33FFFFFF);

  // ── Accent colors — cold, technological ──────────────────────
  // Primary: electric cyan
  static const Color cyan        = Color(0xFF00D4FF);
  static const Color cyanDim     = Color(0xFF0099BB);
  static const Color cyanGlow    = Color(0x3300D4FF);
  static const Color cyanFaint   = Color(0x1100D4FF);

  // Secondary: cold blue
  static const Color blue        = Color(0xFF0066FF);
  static const Color blueDim     = Color(0xFF004DC4);
  static const Color blueGlow    = Color(0x330066FF);

  // Accent: ice white / silver
  static const Color silver      = Color(0xFFB8C8D8);
  static const Color silverDim   = Color(0xFF6A7A8A);

  // Danger/alert
  static const Color red         = Color(0xFFFF3366);
  static const Color redGlow     = Color(0x33FF3366);

  // Success
  static const Color green       = Color(0xFF00FF88);
  static const Color greenDim    = Color(0xFF00CC66);

  // Legacy aliases (so existing screens compile)
  static const Color purple      = Color(0xFF0066FF);
  static const Color purpleLight = Color(0xFF00D4FF);
  static const Color pink        = Color(0xFF0099BB);
  static const Color teal        = Color(0xFF00FF88);
  static const Color orbPurple   = Color(0xFF001A4D);
  static const Color orbPink     = Color(0xFF001433);
  static const Color orbCyan     = Color(0xFF002233);

  // ── Text ─────────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFFE8F4FF);
  static const Color textSecondary = Color(0x99B8C8D8);
  static const Color textTertiary  = Color(0x556688AA);
  static const Color textHint      = Color(0x334466AA);

  // ── Character gradient (kept for compat) ─────────────────────
  static const List<Color> characterGradient = [
    Color(0xFF00D4FF),
    Color(0xFF0066FF),
    Color(0xFF001A4D),
    Color(0xFF00D4FF),
  ];

  // ── Gradients ─────────────────────────────────────────────────
  /// Primary action gradient — electric cyan → cold blue
  static LinearGradient get brandGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [cyan, blue],
  );

  /// Subtle HUD border shimmer
  static LinearGradient get hudBorderGradient => const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      Color(0x44FFFFFF),
      Color(0x08FFFFFF),
      Color(0x2200D4FF),
    ],
    stops: [0.0, 0.5, 1.0],
  );

  /// Character gradient (compat)
  static LinearGradient get characterGrad => const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [cyan, blue],
  );

  // ── Theme ─────────────────────────────────────────────────────
  static ThemeData get darkTheme {
    return ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: bgBase,
      colorScheme: const ColorScheme.dark(
        primary: cyan,
        secondary: blue,
        surface: bgSurface,
      ),
      fontFamily: 'monospace',
      useMaterial3: true,
    );
  }
}