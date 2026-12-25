import 'package:flutter/widgets.dart';

import '../../domain/evaluator.dart';
import '../../domain/node.dart';
import '../../domain/number_text.dart';
import 'math_composer.dart';
import 'math_mark.dart';
import 'math_pen.dart';

/// Une écriture mathématique composée, prête à peindre à n'importe quelle échelle.
///
/// L'origine est à gauche, sur la ligne de base.
final class MathLayout {
  MathLayout._(MathPen pen, this._extent)
    : _marks = pen.marks,
      _stops = pen.stops,
      width = pen.x;

  /// Compose une expression. Les éléments désignés par [failure] ressortent.
  factory MathLayout.expression(Node node, {Failure? failure}) {
    final pen = MathPen(failure);
    return MathLayout._(pen, MathComposer(pen).compose(node, _level));
  }

  /// Compose l'état vide : un zéro discret, que remplacera le premier chiffre.
  factory MathLayout.empty() {
    final pen = MathPen()..ghost('0', _level);
    pen.stops.add(CaretStop(pen.x, _level));
    return MathLayout._(pen, _level.digits);
  }

  /// Compose un résultat.
  factory MathLayout.number(NumberText number) {
    final pen = MathPen();
    return MathLayout._(pen, MathComposer(pen).result(number, _level));
  }

  /// Le corps de composition. L'affichage réduit ensuite l'ensemble.
  static const double fontSize = 56;

  static const _level = Level(fontSize, 0);

  final List<MathMark> _marks;
  final List<CaretStop> _stops;
  final Extent _extent;
  final double width;

  double get ascent => _extent.ascent;
  double get descent => _extent.descent;

  /// La place du curseur devant l'élément [index].
  CaretStop stopAt(int index) => _stops[index.clamp(0, _stops.length - 1)];

  /// L'élément devant lequel poser le curseur pour un appui en [x].
  int indexAt(double x) {
    var best = 0;
    for (final (index, stop) in _stops.indexed) {
      if ((stop.x - x).abs() < (_stops[best].x - x).abs()) best = index;
    }
    return best;
  }

  void paint(Canvas canvas) {
    for (final mark in _marks) {
      mark.paint(canvas);
    }
  }
}
