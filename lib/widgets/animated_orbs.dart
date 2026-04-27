import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class AnimatedOrbs extends StatefulWidget {
  const AnimatedOrbs({super.key});

  @override
  State<AnimatedOrbs> createState() => _AnimatedOrbsState();
}

class _AnimatedOrbsState extends State<AnimatedOrbs>
    with TickerProviderStateMixin {
  late AnimationController _c1, _c2, _c3;

  @override
  void initState() {
    super.initState();
    _c1 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 7),
    )..repeat(reverse: true);
    _c2 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat(reverse: true);
    _c3 = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 11),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c1.dispose();
    _c2.dispose();
    _c3.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return IgnorePointer(
      child: SizedBox.expand(
        child: AnimatedBuilder(
          animation: Listenable.merge([_c1, _c2, _c3]),
          builder: (_, __) {
            return CustomPaint(
              painter: _OrbsPainter(
                t1: _c1.value,
                t2: _c2.value,
                t3: _c3.value,
                size: size,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OrbsPainter extends CustomPainter {
  final double t1, t2, t3;
  final Size size;
  _OrbsPainter({
    required this.t1,
    required this.t2,
    required this.t3,
    required this.size,
  });

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final w = canvasSize.width;
    final h = canvasSize.height;

    void drawOrb(Offset center, double radius, Color color) {
      final paint = Paint()
        ..color = color.withOpacity(0.28)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 70);
      canvas.drawCircle(center, radius, paint);
    }

    // Orb 1 — top left, purple
    drawOrb(
      Offset(
        -50 + 80 * t1,
        -60 + 120 * t1,
      ),
      w * 0.55,
      AppTheme.orbPurple,
    );

    // Orb 2 — top right, pink
    drawOrb(
      Offset(
        w + 40 - 100 * t2,
        -40 + 100 * t2,
      ),
      w * 0.45,
      AppTheme.orbPink,
    );

    // Orb 3 — bottom center, cyan
    drawOrb(
      Offset(
        w * 0.5 - 60 + 120 * t3,
        h * 0.75 + 40 * (t3 - 0.5),
      ),
      w * 0.5,
      AppTheme.orbCyan,
    );
  }

  @override
  bool shouldRepaint(_OrbsPainter old) =>
      old.t1 != t1 || old.t2 != t2 || old.t3 != t3;
}
