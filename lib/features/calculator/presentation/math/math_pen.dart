import 'package:flutter/widgets.dart';

import '../../../../core/theme/velvet.dart';
import '../../domain/evaluator.dart';
import 'math_mark.dart';
import 'math_symbols.dart';

/// Une place possible pour le curseur.
@immutable
final class CaretStop {
  const CaretStop(this.x, this.level);

  final double x;
  final Level level;

  @override
  bool operator ==(Object other) =>
      other is CaretStop && other.x == x && other.level == level;

  @override
  int get hashCode => Object.hash(x, level);
}

/// Le niveau où l'on écrit : un corps de texte, sur une ligne de base.
@immutable
final class Level {
  const Level(this.size, this.baseline);

  static const _scriptScale = 0.6;
  static const _digitHeight = 0.714;
  static const _digitDepth = 0.02;
  static const _parenthesisDepth = 0.186;

  final double size;

  /// L'ordonnée de la ligne de base, négative dans un exposant.
  final double baseline;

  /// Le niveau d'un exposant, remonté de [rise] fois le corps.
  Level script([double rise = 0.4]) =>
      Level(size * _scriptScale, baseline - rise * size);

  /// La place que prennent des chiffres à ce niveau.
  Extent get digits =>
      Extent(_digitHeight * size - baseline, _digitDepth * size + baseline);

  /// La place que prennent des parenthèses à ce niveau.
  Extent get brackets =>
      Extent(digits.ascent, _parenthesisDepth * size + baseline);

  @override
  bool operator ==(Object other) =>
      other is Level && other.size == size && other.baseline == baseline;

  @override
  int get hashCode => Object.hash(size, baseline);
}

/// Ce que mesure une écriture au-dessus et au-dessous de l'origine.
@immutable
final class Extent {
  const Extent(this.ascent, this.descent);

  final double ascent;
  final double descent;

  /// La place qu'il faut pour contenir aussi [other].
  Extent operator |(Extent other) => Extent(
    ascent > other.ascent ? ascent : other.ascent,
    descent > other.descent ? descent : other.descent,
  );
}

/// Pose des signes de gauche à droite et note les places du curseur.
///
/// Les distances sont des fractions du corps, relevées sur la police.
final class MathPen {
  MathPen([this._failure]);

  /// Les éléments à faire ressortir.
  final Failure? _failure;

  final List<MathMark> marks = [];
  final List<CaretStop> stops = [];

  /// L'abscisse où s'écrira le prochain signe.
  double x = 0;

  /// La couleur de l'élément [index], teintée s'il est en cause.
  Color colorAt(int index, [Color color = Velvet.ink]) {
    final failure = _failure;
    if (failure == null) return color;
    final isFaulty = index >= failure.start && index < failure.end;
    return isFaulty ? Velvet.peach : color;
  }

  /// Écrit un signe et avance.
  void write(String text, Level level, Color color) {
    final painter = MathSymbols.text(text, level.size, color);
    marks.add(TextMark(painter, x, level.baseline));
    x += painter.width;
  }

  /// Écrit un signe que la personne n'a pas saisi, donc discret.
  void ghost(String text, Level level) =>
      write(text, level, Velvet.mist.withValues(alpha: 0.55));

  /// Écrit l'élément [index].
  void token(int index, String text, Level level, [Color color = Velvet.ink]) {
    final left = x;
    write(text, level, colorAt(index, color));
    stopsAround(index, left, level);
  }

  /// Note les places du curseur autour de l'élément [index], qui commence en
  /// [left] et finit ici.
  void stopsAround(int index, double left, Level level) {
    if (stops.length == index) stops.add(CaretStop(left, level));
    stops.add(CaretStop(x, level));
  }

  /// Montre la place de l'opérande attendu devant l'élément [index].
  void placeholder(int index, Level level) {
    final stop = CaretStop(x, level);
    stops.length == index ? stops.add(stop) : stops[index] = stop;
    final isFaulty = _failure?.start == index && _failure?.end == index;
    box(level, isFaulty: isFaulty);
  }

  /// Dessine une case vide, de la taille d'un chiffre.
  void box(Level level, {bool isFaulty = false}) {
    final Level(:size, :baseline) = level;
    final rect = Rect.fromLTWH(
      x + 0.04 * size,
      baseline - 0.66 * size,
      0.46 * size,
      0.66 * size,
    );
    final color = isFaulty
        ? Velvet.peach.withValues(alpha: 0.5)
        : Velvet.lilac.withValues(alpha: 0.2);
    marks.add(
      PathMark(
        Path()..addRRect(
          RRect.fromRectAndRadius(rect, Radius.circular(0.1 * size)),
        ),
        color,
      ),
    );
    x = rect.right + 0.04 * size;
  }
}
