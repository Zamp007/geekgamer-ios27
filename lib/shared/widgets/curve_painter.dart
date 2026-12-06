import 'package:flutter/material.dart';
import '../../core/models/mapping_models.dart';
import '../../core/theme/app_theme.dart';

/// Interactive Cubic Bezier response curve painter reconstructed from
/// `package:widget/widget/curve/MyPainter2.dart` & `package:gamepad/canvas/baz.dart`.
class ResponseCurvePainter extends CustomPainter {
  final RockerCurveConfig curve;

  const ResponseCurvePainter({required this.curve});

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = AppTheme.borderSubtle
      ..strokeWidth = 1;

    // 4x4 calibration grid
    for (var i = 0; i <= 4; i++) {
      final dx = size.width * i / 4;
      final dy = size.height * i / 4;
      canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
      canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
    }

    // Deadzone shaded band
    final dzWidth = size.width * (curve.innerDeadzone / 100.0);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, dzWidth, size.height),
      Paint()..color = AppTheme.accentAmber.withValues(alpha: 0.14),
    );

    // Linear reference diagonal
    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, 0),
      Paint()
        ..color = Colors.white24
        ..strokeWidth = 1,
    );

    // Cubic Bezier stick response curve
    final p0 = Offset(dzWidth, size.height);
    final p1 = Offset(
      size.width * curve.curvePoint1X,
      size.height * (1.0 - curve.curvePoint1Y),
    );
    final p2 = Offset(
      size.width * curve.curvePoint2X,
      size.height * (1.0 - curve.curvePoint2Y),
    );
    final p3 = Offset(size.width * (curve.outerDeadzone / 100.0), 0);

    final path = Path()
      ..moveTo(0, size.height)
      ..lineTo(p0.dx, p0.dy)
      ..cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, p3.dx, p3.dy)
      ..lineTo(size.width, 0);

    canvas.drawPath(
      path,
      Paint()
        ..color = AppTheme.accentCyan
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );

    // Control handle dots
    final dotPaint = Paint()..color = AppTheme.accentBlue;
    canvas.drawCircle(p1, 6, dotPaint);
    canvas.drawCircle(p2, 6, dotPaint);
    canvas.drawCircle(p1, 3, Paint()..color = Colors.white);
    canvas.drawCircle(p2, 3, Paint()..color = Colors.white);
  }

  @override
  bool shouldRepaint(covariant ResponseCurvePainter oldDelegate) =>
      oldDelegate.curve != curve;
}

/// Crosshair test painter reconstructed from
/// `package:gameped_direct/ui/key_test/cross_line_painter.dart`.
class CrossLinePainter extends CustomPainter {
  final Offset point;
  final Color color;

  const CrossLinePainter({
    required this.point,
    this.color = AppTheme.accentCyan,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: 0.7)
      ..strokeWidth = 1.2;

    canvas.drawLine(Offset(point.dx, 0), Offset(point.dx, size.height), p);
    canvas.drawLine(Offset(0, point.dy), Offset(size.width, point.dy), p);
    canvas.drawCircle(
      point,
      14,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawCircle(point, 3.5, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant CrossLinePainter oldDelegate) =>
      oldDelegate.point != point || oldDelegate.color != color;
}
