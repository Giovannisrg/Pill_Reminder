import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Cute smiling pill mascot that automatically adapts to the active [AppPalette]
/// (or uses custom colors when previewing themes in the Theme Picker).
class KawaiiPillMascot extends StatelessWidget {
  const KawaiiPillMascot({
    super.key,
    this.size = 64,
    this.palette,
    this.topColor,
    this.bottomColor,
    this.faceColor,
  });

  final double size;
  final AppPalette? palette;
  final Color? topColor;
  final Color? bottomColor;
  final Color? faceColor;

  @override
  Widget build(BuildContext context) {
    final p = palette ?? AppPalette.of(context);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _KawaiiPillPainter(
          topColor: topColor ?? p.pillTop,
          bottomColor: bottomColor ?? p.pillBot,
          faceColor: faceColor ?? p.pillFace,
        ),
      ),
    );
  }
}

class _KawaiiPillPainter extends CustomPainter {
  const _KawaiiPillPainter({
    required this.topColor,
    required this.bottomColor,
    required this.faceColor,
  });

  final Color topColor;
  final Color bottomColor;
  final Color faceColor;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 96;
    final sy = size.height / 96;

    final capsuleRect = Rect.fromLTWH(20 * sx, 14 * sy, 56 * sx, 68 * sy);
    final capsuleRRect = RRect.fromRectAndRadius(
      capsuleRect,
      Radius.circular(28 * sx),
    );

    canvas.save();
    canvas.clipRRect(capsuleRRect);

    // Top half
    canvas.drawRect(
      Rect.fromLTWH(20 * sx, 14 * sy, 56 * sx, 34 * sy),
      Paint()..color = topColor,
    );
    // Bottom half
    canvas.drawRect(
      Rect.fromLTWH(20 * sx, 48 * sy, 56 * sx, 34 * sy),
      Paint()..color = bottomColor,
    );

    // Glossy highlight
    canvas.save();
    canvas.translate(34 * sx, 28 * sy);
    canvas.rotate(-18 * math.pi / 180);
    canvas.drawOval(
      Rect.fromCenter(center: Offset.zero, width: 10 * sx, height: 18 * sy),
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
    canvas.restore();

    canvas.restore();

    // Eyes
    final eyePaint = Paint()..color = faceColor;
    canvas.drawCircle(Offset(38 * sx, 41 * sy), 3.5 * sx, eyePaint);
    canvas.drawCircle(Offset(58 * sx, 41 * sy), 3.5 * sx, eyePaint);

    // Eye sparkles
    final sparklePaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(36.8 * sx, 39.8 * sy), 1.2 * sx, sparklePaint);
    canvas.drawCircle(Offset(56.8 * sx, 39.8 * sy), 1.2 * sx, sparklePaint);

    // Rosy cheeks
    final cheekPaint = Paint()
      ..color = const Color(0xFFFDA4AF).withValues(alpha: 0.78);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(32 * sx, 46 * sy),
        width: 8 * sx,
        height: 4.4 * sy,
      ),
      cheekPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(64 * sx, 46 * sy),
        width: 8 * sx,
        height: 4.4 * sy,
      ),
      cheekPaint,
    );

    // Smile
    final smilePaint = Paint()
      ..color = faceColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * sx
      ..strokeCap = StrokeCap.round;

    final smilePath = Path()
      ..moveTo(43 * sx, 45.5 * sy)
      ..quadraticBezierTo(48 * sx, 49.5 * sy, 53 * sx, 45.5 * sy);
    canvas.drawPath(smilePath, smilePaint);
  }

  @override
  bool shouldRepaint(covariant _KawaiiPillPainter oldDelegate) {
    return oldDelegate.topColor != topColor ||
        oldDelegate.bottomColor != bottomColor ||
        oldDelegate.faceColor != faceColor;
  }
}
