import 'package:flutter/widgets.dart';

import '../../../core/theme/velvet.dart';

/// Le cœur de l'app, tracé à la main. C'est la même forme que l'icône.
abstract final class Heart {
  /// Le centre du plus grand cercle que contient le cœur.
  static const center = Offset(46.5, 58);

  /// Le rayon de ce cercle, dans un cœur haut de 100.
  static const innerRadius = 30.0;

  /// Le contour, dans un carré de 100 × 100.
  static final Path outline = Path()
    ..moveTo(47.82, 27.45)
    ..cubicTo(53.45, 17.29, 60.20, -6.24, 77.35, 1.55)
    ..cubicTo(83.83, 4.50, 92.71, 12.88, 93.75, 20.44)
    ..cubicTo(94.95, 29.23, 85.11, 48.54, 81.42, 57.08)
    ..cubicTo(79.65, 61.21, 78.53, 65.46, 76.24, 69.36)
    ..cubicTo(71.51, 77.42, 53.54, 100.17, 43.99, 100)
    ..cubicTo(41.81, 99.96, 39.94, 98.98, 38.28, 97.63)
    ..cubicTo(34.02, 94.16, 20.08, 74.78, 17.58, 69.46)
    ..cubicTo(15.32, 64.65, 13.88, 58.40, 12.31, 53.22)
    ..cubicTo(8.12, 39.31, 1.52, 19.77, 11.01, 7.29)
    ..cubicTo(12.99, 4.68, 15.31, 2.39, 18.51, 1.40)
    ..cubicTo(31.47, -2.64, 42.27, 18.11, 47.82, 27.45)
    ..close();

  /// Le contour à la hauteur [height], avec [center] posé sur [position].
  static Path at(Offset position, double height) {
    final scale = height / 100;
    final origin = position - center * scale;
    final transform = Matrix4.identity()
      ..translateByDouble(origin.dx, origin.dy, 0, 1)
      ..scaleByDouble(scale, scale, 1, 1);
    return outline.transform(transform.storage);
  }
}

/// Un cœur plein, haut de [size].
class HeartIcon extends StatelessWidget {
  const HeartIcon({super.key, required this.size, this.color = Velvet.rose});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _HeartPainter(color));
}

class _HeartPainter extends CustomPainter {
  const _HeartPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..scale(size.width / 100)
      ..drawPath(Heart.outline, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_HeartPainter oldDelegate) => oldDelegate.color != color;
}
