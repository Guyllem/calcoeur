import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../math/math_layout.dart';
import '../math/math_line.dart';

/// La place des trois lignes de l'affichage, selon la taille disponible.
@immutable
final class DisplayMetrics {
  DisplayMetrics(this.size)
    : _main = (size.height * 0.24).clamp(32.0, 56.0),
      _small = (size.height * 0.11).clamp(18.0, 26.0);

  /// La marge de chaque côté des lignes.
  static const margin = 24.0;

  /// En dessous de cette part du corps normal, une expression défile.
  static const _smallestShare = 0.56;
  static const _faded = 0.62;

  final Size size;
  final double _main;
  final double _small;

  double get _width => size.width - 2 * margin;
  double get _previewBaseline => size.height - 0.42 * _small;
  double get _mainBaseline => _previewBaseline - 1.2 * _small - 0.26 * _main;
  double get _solvedBaseline => _mainBaseline - 1.12 * _main - 0.3 * _small;

  double _scaleOf(double fontSize) => fontSize / MathLayout.fontSize;

  /// La saisie : elle rapetisse peu à peu en s'allongeant, puis elle défile.
  LinePlacement typed(MathLayout layout) {
    final full = _scaleOf(_main);
    final fitting = math.max(_width / layout.width, full * _smallestShare);
    final tallest = (_mainBaseline - 4) / layout.ascent;
    return LinePlacement(
      scale: [full, fitting, tallest].reduce(math.min),
      baseline: _mainBaseline,
    );
  }

  /// L'expression, une fois résolue.
  LinePlacement solved(MathLayout layout) => LinePlacement(
    scale: _scaleOf(_small),
    baseline: _solvedBaseline,
    opacity: _faded,
  );

  /// Le résultat en direct.
  LinePlacement preview(MathLayout layout) => LinePlacement(
    scale: math.min(_scaleOf(_small), _width / layout.width),
    baseline: _previewBaseline,
    opacity: _faded,
  );

  /// Le résultat, une fois « = » pressé.
  LinePlacement result(MathLayout layout) => LinePlacement(
    scale: math.min(_scaleOf(_main), _width / layout.width),
    baseline: _mainBaseline,
  );

  /// L'abscisse à l'écran du point [x] de [layout], aligné à droite, quand la
  /// ligne a défilé de [scrolled].
  double toScreen(
    MathLayout layout,
    double x,
    LinePlacement placement,
    double scrolled,
  ) => size.width + scrolled - margin - (layout.width - x) * placement.scale;
}
