import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../theme/app_theme.dart';

class AnimatedOrbs extends StatefulWidget {
  const AnimatedOrbs({super.key});

  @override
  State<AnimatedOrbs> createState() => _AnimatedOrbsState();
}

class _AnimatedOrbsState extends State<AnimatedOrbs>
    with TickerProviderStateMixin {
  late AnimationController _ambient1;
  late AnimationController _ambient2;
  late AnimationController _ambient3;
  late AnimationController _scan;
  late AnimationController _pulse;

  @override
  void initState() {
    super.initState();

    _ambient1 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat(reverse: true);

    _ambient2 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 19),
    )..repeat(reverse: true);

    _ambient3 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 23),
    )..repeat(reverse: true);

    _scan = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ambient1.dispose();
    _ambient2.dispose();
    _ambient3.dispose();
    _scan.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: SizedBox.expand(
        child: AnimatedBuilder(
          animation: Listenable.merge([
            _ambient1, _ambient2, _ambient3, _scan, _pulse,
          ]),
          builder: (_, __) => CustomPaint(
            painter: _HudPainter(
              t1: _ambient1.value,
              t2: _ambient2.value,
              t3: _ambient3.value,
              scan: _scan.value,
              pulse: _pulse.value,
            ),
          ),
        ),
      ),
    );
  }
}

class _HudPainter extends CustomPainter {
  final double t1, t2, t3, scan, pulse;

  _HudPainter({
    required this.t1,
    required this.t2,
    required this.t3,
    required this.scan,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // ── 1. Deep ambient glows (very subtle, cold) ─────────────
    void drawGlow(Offset c, double r, Color color, double opacity) {
      canvas.drawCircle(
        c, r,
        Paint()
          ..color = color.withOpacity(opacity)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 90),
      );
    }

    // Top-left cold blue glow
    drawGlow(
      Offset(-60 + 80 * t1, -80 + 100 * t1),
      w * 0.7,
      const Color(0xFF001A4D),
      0.8,
    );

    // Bottom-right cyan accent glow
    drawGlow(
      Offset(w + 20 - 60 * t2, h * 0.6 + 60 * (t2 - 0.5)),
      w * 0.55,
      const Color(0xFF002233),
      0.9,
    );

    // Center subtle glow
    drawGlow(
      Offset(w * 0.5 + 40 * (t3 - 0.5), h * 0.45 + 30 * (t3 - 0.5)),
      w * 0.45,
      const Color(0xFF001133),
      0.6,
    );

    // ── 2. Micro HUD grid ────────────────────────────────────
    final gridPaint = Paint()
      ..color = const Color(0xFF00D4FF).withOpacity(0.025)
      ..strokeWidth = 0.5;

    const gridSpacing = 40.0;
    // Vertical lines
    for (double x = 0; x < w; x += gridSpacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    // Horizontal lines
    for (double y = 0; y < h; y += gridSpacing) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    // ── 3. Slow scan line ────────────────────────────────────
    // Ease-in-out feel using sine
    final scanY = h * scan;
    final scanOpacity = 0.12 * math.sin(scan * math.pi).clamp(0.0, 1.0);

    if (scanOpacity > 0.01) {
      final scanPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Colors.transparent,
            const Color(0xFF00D4FF).withOpacity(scanOpacity),
            Colors.transparent,
          ],
        ).createShader(Rect.fromLTWH(0, scanY - 1, w, 2));

      canvas.drawRect(
        Rect.fromLTWH(0, scanY - 1, w, 2),
        scanPaint,
      );

      // Soft glow below scan line
      canvas.drawRect(
        Rect.fromLTWH(0, scanY, w, 30),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF00D4FF).withOpacity(scanOpacity * 0.3),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, scanY, w, 30)),
      );
    }

    // ── 4. Corner HUD brackets ───────────────────────────────
    final cornerOpacity = 0.18 + 0.08 * pulse;
    final cornerPaint = Paint()
      ..color = const Color(0xFF00D4FF).withOpacity(cornerOpacity)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    const cLen = 18.0; // corner bracket length
    const cOff = 0.0;  // offset from edge

    // Top-left
    canvas.drawLine(Offset(cOff, cOff), Offset(cOff + cLen, cOff), cornerPaint);
    canvas.drawLine(Offset(cOff, cOff), Offset(cOff, cOff + cLen), cornerPaint);

    // Top-right
    canvas.drawLine(Offset(w - cOff, cOff), Offset(w - cOff - cLen, cOff), cornerPaint);
    canvas.drawLine(Offset(w - cOff, cOff), Offset(w - cOff, cOff + cLen), cornerPaint);

    // Bottom-left
    canvas.drawLine(Offset(cOff, h - cOff), Offset(cOff + cLen, h - cOff), cornerPaint);
    canvas.drawLine(Offset(cOff, h - cOff), Offset(cOff, h - cOff - cLen), cornerPaint);

    // Bottom-right
    canvas.drawLine(Offset(w - cOff, h - cOff), Offset(w - cOff - cLen, h - cOff), cornerPaint);
    canvas.drawLine(Offset(w - cOff, h - cOff), Offset(w - cOff, h - cOff - cLen), cornerPaint);
  }

  @override
  bool shouldRepaint(_HudPainter old) =>
      old.t1 != t1 || old.t2 != t2 || old.t3 != t3 ||
          old.scan != scan || old.pulse != pulse;
}