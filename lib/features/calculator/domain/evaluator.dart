import '../../../core/numbers/calc_error.dart';
import '../../../core/numbers/decimal.dart';
import 'angle_unit.dart';
import 'decimal_functions.dart' as math;
import 'node.dart';
import 'token.dart';

/// L'issue d'un calcul.
sealed class Outcome {
  const Outcome();
}

/// Le calcul a abouti à [value].
final class Success extends Outcome {
  const Success(this.value);

  final Decimal value;
}

/// Le calcul bute sur [error], dans les éléments de [start] à [end] exclu.
final class Failure extends Outcome {
  const Failure(this.error, this.start, this.end);

  final CalcError error;
  final int start;
  final int end;
}

/// Calcule la valeur d'un arbre d'expression.
final class Evaluator {
  Evaluator(this.angleUnit);

  final AngleUnit angleUnit;

  /// Le nœud le plus précis sur lequel le calcul a buté.
  Node? _culprit;

  Outcome run(Node expression) {
    _culprit = null;
    try {
      return Success(_value(expression));
    } on CalcError catch (error) {
      final culprit = _culprit ?? expression;
      return Failure(error, culprit.start, culprit.end);
    }
  }

  Decimal _value(Node node) {
    try {
      return _compute(node);
    } on CalcError {
      _culprit ??= node;
      rethrow;
    }
  }

  Decimal _compute(Node node) => switch (node) {
    MissingNode() => throw CalcError.incomplete,
    NumberNode(:final source) =>
      Decimal.tryParse(source) ?? (throw CalcError.incomplete),
    ValueNode(:final value) => value,
    ConstantNode(:final constant) => switch (constant) {
      Constant.pi => Decimal.pi,
      Constant.e => Decimal.e,
    },
    NegationNode(:final operand) => -_value(operand),
    BinaryNode() => _binary(node),
    PowerNode(:final base, :final exponent) => math.pow(
      _value(base),
      _value(exponent),
    ),
    ExponentialNode(base: 'e', :final exponent) => math.exp(_value(exponent)),
    ExponentialNode(:final base, :final exponent) => math.pow(
      Decimal.tryParse(base)!,
      _value(exponent),
    ),
    PostfixNode(:final postfix, :final operand) => _postfix(
      postfix,
      _value(operand),
    ),
    RootNode(:final index?, :final radicand) => _root(index, radicand),
    RootNode(cubic: true, :final radicand) => math.cbrt(_value(radicand)),
    RootNode(:final radicand) => math.sqrt(_value(radicand)),
    CallNode(:final function, :final argument) => _call(
      function,
      _value(argument),
    ),
    GroupNode(:final content) => _value(content),
  };

  Decimal _binary(BinaryNode node) {
    final left = _value(node.left);
    final right = _value(node.right);
    return switch (node.operator) {
      Operator.plus when _isPercentage(node.right) => left + left * right,
      Operator.minus when _isPercentage(node.right) => left - left * right,
      Operator.plus => left + right,
      Operator.minus => left - right,
      Operator.times => left * right,
      Operator.divide => left / right,
      Operator.combinations => math.combinations(left, right),
      Operator.permutations => math.permutations(left, right),
      Operator.power || Operator.nthRoot => throw node.misplacedOperator,
    };
  }

  /// « 200 + 10% » ajoute dix pour cent de 200, comme sur un ticket de caisse.
  bool _isPercentage(Node node) =>
      node is PostfixNode && node.postfix == Postfix.percent;

  Decimal _postfix(Postfix postfix, Decimal value) => switch (postfix) {
    Postfix.square => value * value,
    Postfix.inverse => Decimal.one / value,
    Postfix.factorial => math.factorial(value),
    Postfix.percent => value * Decimal(BigInt.one, -2),
  };

  Decimal _root(Node index, Node radicand) {
    final degree = _value(index);
    return math.root(_value(radicand), degree);
  }

  Decimal _call(MathFunction function, Decimal x) => switch (function) {
    MathFunction.sin => math.sin(x, angleUnit),
    MathFunction.cos => math.cos(x, angleUnit),
    MathFunction.tan => math.tan(x, angleUnit),
    MathFunction.asin => math.asin(x, angleUnit),
    MathFunction.acos => math.acos(x, angleUnit),
    MathFunction.atan => math.atan(x, angleUnit),
    MathFunction.sinh => math.sinh(x),
    MathFunction.cosh => math.cosh(x),
    MathFunction.tanh => math.tanh(x),
    MathFunction.asinh => math.asinh(x),
    MathFunction.acosh => math.acosh(x),
    MathFunction.atanh => math.atanh(x),
    MathFunction.ln => math.ln(x),
    MathFunction.log => math.log10(x),
    MathFunction.abs => x.abs(),
  };
}
