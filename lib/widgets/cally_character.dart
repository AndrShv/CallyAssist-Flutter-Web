import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../theme/app_theme.dart';


class CallyCharacter extends StatefulWidget {
  final double size;
  const CallyCharacter({super.key, required this.size});

  @override
  State<CallyCharacter> createState() => _CallyCharacterState();
}

class _CallyCharacterState extends State<CallyCharacter>
    with TickerProviderStateMixin {
  late AnimationController _rotate1;
  late AnimationController _rotate2;
  late AnimationController _rotate3;
  late AnimationController _pulse;
  late AnimationController _blink;

  @override
  void initState() {
    super.initState();
    _rotate1 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )..repeat();

    _rotate2 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat(reverse: false);

    _rotate3 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 14),
    )..repeat(reverse: true);

    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _blink = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _rotate1.dispose();
    _rotate2.dispose();
    _rotate3.dispose();
    _pulse.dispose();
    _blink.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _rotate1, _rotate2, _rotate3, _pulse, _blink,
        ]),
        builder: (_, __) => CustomPaint(
          painter: _JarvisOrbPainter(
            r1: _rotate1.value * 2 * math.pi,
            r2: _rotate2.value * 2 * math.pi,
            r3: _rotate3.value * 2 * math.pi,
            pulse: _pulse.value,
            blink: _blink.value,
          ),
          size: Size(s, s),
        ),
      ),
    );
  }
}

class _JarvisOrbPainter extends CustomPainter {
  final double r1, r2, r3, pulse, blink;

  _JarvisOrbPainter({
    required this.r1,
    required this.r2,
    required this.r3,
    required this.pulse,
    required this.blink,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final center = Offset(cx, cy);
    final maxR = size.width / 2;

    // ── 1. Outer ambient glow ─────────────────────────────────
    canvas.drawCircle(
      center,
      maxR * 0.9,
      Paint()
        ..color = const Color(0xFF00D4FF).withOpacity(0.04 + 0.02 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 30),
    );

    // ── 2. Rotating orbit rings ───────────────────────────────
    _drawOrbitRing(canvas, center, maxR * 0.82, r1, const Color(0xFF00D4FF), 0.35);
    _drawOrbitRing(canvas, center, maxR * 0.68, -r2 * 0.7, const Color(0xFF0066FF), 0.25);
    _drawOrbitRing(canvas, center, maxR * 0.54, r3 * 1.2, const Color(0xFF00D4FF), 0.2);

    // ── 3. Outer ring (static, fine) ─────────────────────────
    canvas.drawCircle(
      center, maxR * 0.82,
      Paint()
        ..color = const Color(0xFF00D4FF).withOpacity(0.12)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.5,
    );

    // ── 4. Core sphere ────────────────────────────────────────
    // Background fill
    canvas.drawCircle(
      center, maxR * 0.36,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF003355),
            const Color(0xFF001122),
            const Color(0xFF000811),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: maxR * 0.36)),
    );

    // Core glow ring
    canvas.drawCircle(
      center, maxR * 0.36,
      Paint()
        ..color = const Color(0xFF00D4FF).withOpacity(0.25 + 0.1 * pulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // Core inner glow
    canvas.drawCircle(
      center, maxR * 0.22,
      Paint()
        ..color = const Color(0xFF00D4FF).withOpacity(0.08 + 0.06 * pulse)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    // Core center point
    canvas.drawCircle(
      center, maxR * 0.06,
      Paint()
        ..color = const Color(0xFF00EEFF).withOpacity(0.7 + 0.3 * blink),
    );

    // ── 5. HUD arc segments ───────────────────────────────────
    _drawArcSegments(canvas, center, maxR * 0.44, r1, const Color(0xFF00D4FF));

    // ── 6. Dot indicators on outer ring ──────────────────────
    for (int i = 0; i < 8; i++) {
      final angle = r1 + (i / 8) * 2 * math.pi;
      final dx = cx + maxR * 0.82 * math.cos(angle);
      final dy = cy + maxR * 0.82 * math.sin(angle);
      final dotOpacity = i % 3 == 0
          ? 0.7 + 0.3 * blink
          : 0.25;
      canvas.drawCircle(
        Offset(dx, dy), i % 3 == 0 ? 2.0 : 1.0,
        Paint()..color = const Color(0xFF00D4FF).withOpacity(dotOpacity),
      );
    }

    // ── 7. HUD labels (tiny lines mimicking data) ─────────────
    _drawHudLines(canvas, center, maxR, r2);
  }

  void _drawOrbitRing(
      Canvas canvas, Offset center, double r, double angle,
      Color color, double opacity,
      ) {
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);

    final path = Path()
      ..addOval(Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 0.45));

    canvas.drawPath(
      path,
      Paint()
        ..color = color.withOpacity(opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    canvas.restore();
  }

  void _drawArcSegments(
      Canvas canvas, Offset center, double r, double startAngle, Color color,
      ) {
    final paint = Paint()
      ..color = color.withOpacity(0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    // 4 arc segments with gaps
    for (int i = 0; i < 4; i++) {
      final start = startAngle + (i / 4) * 2 * math.pi;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: r),
        start,
        math.pi / 6, // arc length
        false,
        paint,
      );
    }
  }

  void _drawHudLines(Canvas canvas, Offset center, double maxR, double angle) {
    final paint = Paint()
      ..color = const Color(0xFF00D4FF).withOpacity(0.15)
      ..strokeWidth = 0.5;

    // Small radial tick marks at fixed positions
    for (int i = 0; i < 12; i++) {
      final a = (i / 12) * 2 * math.pi;
      final inner = maxR * 0.86;
      final outer = maxR * 0.92;
      canvas.drawLine(
        Offset(center.dx + inner * math.cos(a), center.dy + inner * math.sin(a)),
        Offset(center.dx + outer * math.cos(a), center.dy + outer * math.sin(a)),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_JarvisOrbPainter old) => true;
}