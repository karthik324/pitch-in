import 'package:flutter/widgets.dart';

/// The Pitch In football: the outline ball from the designs (24×24 grid,
/// 2 px round stroke, Lucide style). Lucide has no football icon.
class FootballIcon extends StatelessWidget {
  const FootballIcon({
    super.key,
    this.size = 24,
    this.color,
    this.semanticLabel,
  });

  final double size;

  /// Defaults to the ambient [IconTheme] colour.
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final paint = CustomPaint(
      size: Size.square(size),
      painter: _FootballPainter(color ?? IconTheme.of(context).color!),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: paint)
        : Semantics(label: semanticLabel, image: true, child: paint);
  }
}

class _FootballPainter extends CustomPainter {
  _FootballPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawCircle(const Offset(12, 12), 10, stroke);
    final pentagon = Path()
      ..moveTo(12, 7)
      ..lineTo(16, 10)
      ..lineTo(14.5, 15)
      ..lineTo(9.5, 15)
      ..lineTo(8, 10)
      ..close();
    canvas.drawPath(pentagon, stroke);
    for (final (a, b) in const [
      (Offset(12, 7), Offset(12, 2)),
      (Offset(16, 10), Offset(21, 8.5)),
      (Offset(14.5, 15), Offset(17.5, 19)),
      (Offset(9.5, 15), Offset(6.5, 19)),
      (Offset(8, 10), Offset(3, 8.5)),
    ]) {
      canvas.drawLine(a, b, stroke);
    }
  }

  @override
  bool shouldRepaint(_FootballPainter old) => old.color != color;
}
