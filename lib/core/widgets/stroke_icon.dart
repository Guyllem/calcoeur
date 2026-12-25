import 'package:flutter/widgets.dart';

import '../theme/velvet.dart';

/// Les icônes de l'app, tracées dans un carré de 24 × 24.
enum StrokeGlyph { backspace, history, close, play, pause }

/// Une icône au trait, de la même épaisseur que la police.
class StrokeIcon extends StatelessWidget {
  const StrokeIcon(
    this.glyph, {
    super.key,
    this.size = 24,
    this.color = Velvet.ink,
  });

  final StrokeGlyph glyph;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _GlyphPainter(glyph, color),
  );
}

class _GlyphPainter extends CustomPainter {
  const _GlyphPainter(this.glyph, this.color);

  final StrokeGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.scale(size.width / 24);
    switch (glyph) {
      case StrokeGlyph.backspace:
        canvas
          ..drawPath(_backspace, stroke)
          ..drawLine(const Offset(12, 9.4), const Offset(17.2, 14.6), stroke)
          ..drawLine(const Offset(17.2, 9.4), const Offset(12, 14.6), stroke);
      case StrokeGlyph.history:
        canvas
          ..drawPath(_history, stroke)
          ..drawPath(_clockHands, stroke);
      case StrokeGlyph.close:
        canvas
          ..drawLine(const Offset(6, 6), const Offset(18, 18), stroke)
          ..drawLine(const Offset(18, 6), const Offset(6, 18), stroke);
      case StrokeGlyph.play:
        canvas.drawPath(
          _play,
          stroke
            ..style = PaintingStyle.fill
            ..strokeWidth = 0,
        );
      case StrokeGlyph.pause:
        stroke.strokeWidth = 3.4;
        canvas
          ..drawLine(const Offset(8.6, 6.8), const Offset(8.6, 17.2), stroke)
          ..drawLine(const Offset(15.4, 6.8), const Offset(15.4, 17.2), stroke);
    }
  }

  @override
  bool shouldRepaint(_GlyphPainter oldDelegate) =>
      oldDelegate.glyph != glyph || oldDelegate.color != color;

  static final _backspace = Path()
    ..moveTo(8.9, 5)
    ..lineTo(19.2, 5)
    ..arcToPoint(const Offset(22, 7.8), radius: const Radius.circular(2.8))
    ..lineTo(22, 16.2)
    ..arcToPoint(const Offset(19.2, 19), radius: const Radius.circular(2.8))
    ..lineTo(8.9, 19)
    ..cubicTo(8, 19, 7.3, 18.6, 6.7, 17.9)
    ..lineTo(2.6, 13.2)
    ..cubicTo(2, 12.5, 2, 11.5, 2.6, 10.8)
    ..lineTo(6.7, 6.1)
    ..cubicTo(7.3, 5.4, 8, 5, 8.9, 5)
    ..close();

  static final _history = Path()
    ..moveTo(3.6, 5.2)
    ..lineTo(3.6, 9.4)
    ..lineTo(7.8, 9.4)
    ..moveTo(4, 9.2)
    ..arcToPoint(
      const Offset(3.5, 13),
      radius: const Radius.circular(8.6),
      largeArc: true,
    );

  static final _clockHands = Path()
    ..moveTo(12, 7.6)
    ..lineTo(12, 12.2)
    ..lineTo(15.2, 14);

  static final _play = Path()
    ..moveTo(8, 6.4)
    ..cubicTo(8, 5.1, 9.4, 4.3, 10.5, 5)
    ..lineTo(19.2, 10.6)
    ..cubicTo(20.2, 11.3, 20.2, 12.7, 19.2, 13.4)
    ..lineTo(10.5, 19)
    ..cubicTo(9.4, 19.7, 8, 18.9, 8, 17.6)
    ..close();
}
