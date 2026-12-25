import 'package:flutter/widgets.dart';

import '../../../../core/theme/velvet.dart';
import '../../domain/node.dart';
import '../../domain/token.dart';

/// Les signes mathématiques, tous de la même famille.
///
/// Ce que la police dessine vient d'elle. Le radical, qu'elle ne sait pas
/// étirer, est tracé avec l'épaisseur de ses chiffres.
abstract final class MathSymbols {
  /// L'épaisseur des traits de la police, en fraction du corps.
  static const strokeWidth = 0.068;

  /// La largeur du signe radical, avant sa barre.
  static const radicalWidth = 0.52;

  /// Le signe d'une opération.
  static String operation(BinaryNode node) => switch (node.operator) {
    Operator.plus => '+',
    Operator.minus => '−',
    Operator.times => '×',
    Operator.divide => '÷',
    Operator.combinations => 'C',
    Operator.permutations => 'P',
    Operator.power || Operator.nthRoot => throw node.misplacedOperator,
  };

  static String constant(Constant constant) => switch (constant) {
    Constant.pi => 'π',
    Constant.e => 'e',
  };

  /// Ce qui s'écrit après un opérande, et si c'est en exposant.
  static (String, bool) postfix(Postfix postfix) => switch (postfix) {
    Postfix.square => ('2', true),
    Postfix.inverse => ('−1', true),
    Postfix.factorial => ('!', false),
    Postfix.percent => ('%', false),
  };

  /// Le nom d'une fonction, et si « −1 » s'écrit en exposant.
  static (String, bool) function(MathFunction function) => switch (function) {
    MathFunction.sin => ('sin', false),
    MathFunction.cos => ('cos', false),
    MathFunction.tan => ('tan', false),
    MathFunction.asin => ('sin', true),
    MathFunction.acos => ('cos', true),
    MathFunction.atan => ('tan', true),
    MathFunction.sinh => ('sinh', false),
    MathFunction.cosh => ('cosh', false),
    MathFunction.tanh => ('tanh', false),
    MathFunction.asinh => ('sinh', true),
    MathFunction.acosh => ('cosh', true),
    MathFunction.atanh => ('tanh', true),
    MathFunction.ln => ('ln', false),
    MathFunction.log => ('log', false),
    MathFunction.abs => ('abs', false),
  };

  static final _painters = <(String, double, Color), TextPainter>{};

  /// Un signe de la police, composé une seule fois par corps et par couleur.
  static TextPainter text(String text, double size, Color color) =>
      _painters[(text, size, color)] ??= TextPainter(
        text: TextSpan(
          text: text,
          style: Velvet.text(size, color: color),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

  /// Un radical dont le pied est en [bottom] et la barre va jusqu'à [right].
  static Path radical({
    required double left,
    required double right,
    required double top,
    required double bottom,
    required double size,
  }) => Path()
    ..moveTo(left + 0.05 * size, bottom - 0.33 * size)
    ..lineTo(left + 0.14 * size, bottom - 0.39 * size)
    ..lineTo(left + 0.27 * size, bottom)
    ..lineTo(left + 0.44 * size, top)
    ..lineTo(right, top);
}
