import 'package:flutter/widgets.dart';

/// Un signe placé, prêt à peindre.
sealed class MathMark {
  void paint(Canvas canvas);

  /// Le même signe, descendu de [dy].
  MathMark shifted(double dy);
}

/// Un signe de la police, posé sur sa ligne de base.
final class TextMark extends MathMark {
  TextMark(this.painter, this.x, this.baseline);

  final TextPainter painter;
  final double x;
  final double baseline;

  @override
  void paint(Canvas canvas) => painter.paint(
    canvas,
    Offset(
      x,
      baseline -
          painter.computeDistanceToActualBaseline(TextBaseline.alphabetic),
    ),
  );

  @override
  TextMark shifted(double dy) => TextMark(painter, x, baseline + dy);
}

/// Un signe dessiné : radical ou case d'un opérande attendu.
final class PathMark extends MathMark {
  PathMark(this.path, this.color, {this.strokeWidth});

  final Path path;
  final Color color;

  /// L'épaisseur du trait, ou `null` pour une forme pleine.
  final double? strokeWidth;

  @override
  void paint(Canvas canvas) {
    final width = strokeWidth;
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = width == null ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = width ?? 0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  PathMark shifted(double dy) =>
      PathMark(path.shift(Offset(0, dy)), color, strokeWidth: strokeWidth);
}
