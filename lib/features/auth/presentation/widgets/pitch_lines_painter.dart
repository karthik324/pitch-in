import 'package:flutter/widgets.dart';

/// Faint pitch markings behind the sign-in hero. Drawn on the mockup's
/// 390×520 grid and scaled to the screen width.
class PitchLinesPainter extends CustomPainter {
  const PitchLinesPainter(this.color);

  final Color color;

  static const designSize = Size(390, 520);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / designSize.width);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    // Outer touchline, running off the top edge.
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(24, -40, 342, 520),
        const Radius.circular(8),
      ),
      stroke,
    );
    canvas.drawLine(const Offset(24, 220), const Offset(366, 220), stroke);
    canvas.drawCircle(const Offset(195, 220), 64, stroke);
    canvas.drawCircle(const Offset(195, 220), 4, Paint()..color = color);
    // Penalty boxes.
    canvas.drawRect(const Rect.fromLTWH(110, -40, 170, 90), stroke);
    canvas.drawRect(const Rect.fromLTWH(110, 390, 170, 90), stroke);
  }

  @override
  bool shouldRepaint(PitchLinesPainter old) => old.color != color;
}
