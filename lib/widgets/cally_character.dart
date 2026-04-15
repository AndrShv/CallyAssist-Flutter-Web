import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CallyCharacter extends StatelessWidget {
  final double size;
  const CallyCharacter({super.key, required this.size});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size * 1.3),
      painter: _CharacterPainter(),
    );
  }
}

class _CharacterPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w / 2;

    final gradient = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      stops: const [0.0, 0.35, 0.65, 1.0],
      colors: AppTheme.characterGradient,
    );

    Shader makeShader(Rect rect) =>
        gradient.createShader(Rect.fromLTWH(0, 0, w, h));

    final bodyPaint = Paint()..shader = makeShader(Rect.fromLTWH(0, 0, w, h));

    // Shadow under character
    final shadowPaint = Paint()
      ..color = AppTheme.purple.withOpacity(0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.97),
        width: w * 0.5,
        height: h * 0.06,
      ),
      shadowPaint,
    );

    // Body
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, h * 0.75),
        width: w * 0.42,
        height: h * 0.38,
      ),
      bodyPaint,
    );

    // Left arm
    canvas.save();
    canvas.translate(cx - w * 0.23, h * 0.68);
    canvas.rotate(-0.26);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: w * 0.18,
        height: h * 0.28,
      ),
      bodyPaint,
    );
    canvas.restore();

    // Right arm
    canvas.save();
    canvas.translate(cx + w * 0.23, h * 0.66);
    canvas.rotate(0.26);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset.zero,
        width: w * 0.18,
        height: h * 0.28,
      ),
      bodyPaint,
    );
    canvas.restore();

    // Head
    canvas.drawCircle(
      Offset(cx, h * 0.35),
      w * 0.34,
      bodyPaint,
    );

    // Head shine highlight
    final shinePaint = Paint()
      ..color = Colors.white.withOpacity(0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(
      Offset(cx - w * 0.1, h * 0.26),
      w * 0.12,
      shinePaint,
    );

    // Antenna stem
    final antennaPaint = Paint()
      ..shader = makeShader(Rect.fromLTWH(0, 0, w, h))
      ..strokeWidth = w * 0.028
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(
      Offset(cx, h * 0.01),
      Offset(cx, h * 0.13),
      antennaPaint,
    );

    // Antenna ball
    final antBallPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFF0ABFC),
          const Color(0xFF818CF8),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(cx, h * 0.045),
        radius: w * 0.07,
      ));
    canvas.drawCircle(
      Offset(cx, h * 0.04),
      w * 0.07,
      antBallPaint,
    );

    // White eyes
    final eyePaint = Paint()..color = Colors.white.withOpacity(0.92);
    final eyeR = w * 0.085;
    final leftEye = Offset(cx - w * 0.115, h * 0.35);
    final rightEye = Offset(cx + w * 0.115, h * 0.35);
    canvas.drawCircle(leftEye, eyeR, eyePaint);
    canvas.drawCircle(rightEye, eyeR, eyePaint);

    // Pupils
    final pupilPaint = Paint()..color = const Color(0xFF1E0A3C);
    canvas.drawCircle(leftEye.translate(eyeR * 0.12, eyeR * 0.1), eyeR * 0.52, pupilPaint);
    canvas.drawCircle(rightEye.translate(eyeR * 0.12, eyeR * 0.1), eyeR * 0.52, pupilPaint);

    // Pupil shine
    final shineDot = Paint()..color = Colors.white;
    canvas.drawCircle(leftEye.translate(-eyeR * 0.05, -eyeR * 0.1), eyeR * 0.22, shineDot);
    canvas.drawCircle(rightEye.translate(-eyeR * 0.05, -eyeR * 0.1), eyeR * 0.22, shineDot);

    // Smile
    final smilePaint = Paint()
      ..color = Colors.white.withOpacity(0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * 0.028
      ..strokeCap = StrokeCap.round;

    final smilePath = Path();
    smilePath.moveTo(cx - w * 0.11, h * 0.41);
    smilePath.quadraticBezierTo(
      cx,
      h * 0.47,
      cx + w * 0.11,
      h * 0.41,
    );
    canvas.drawPath(smilePath, smilePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
