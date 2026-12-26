import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../../core/theme/velvet.dart';
import '../../domain/node.dart';
import '../../domain/number_text.dart';
import '../../domain/token.dart';
import 'math_mark.dart';
import 'math_pen.dart';
import 'math_symbols.dart';

/// Compose un arbre d'expression : fractions de corps, exposants et radicaux.
final class MathComposer {
  const MathComposer(this._pen);

  static const _operatorGap = 0.17;
  static const _thousandsGap = 0.17;
  static const _indexScale = 0.46;

  final MathPen _pen;

  Extent compose(Node node, Level level) {
    switch (node) {
      case MissingNode():
        _pen.placeholder(node.start, level);
        return level.digits;

      case NumberNode(:final source):
        return _number(node.start, source, level);

      case ValueNode():
        return _value(node, level);

      case ConstantNode(:final constant):
        _pen.token(node.start, MathSymbols.constant(constant), level);
        return level.digits;

      case NegationNode(:final operand):
        _pen.token(node.start, '−', level, Velvet.lilac);
        return level.digits | compose(operand, level);

      case BinaryNode():
        return _binary(node, level);

      case PowerNode(:final base, :final exponent):
        final below = _base(base, level);
        final raised = _scriptAbove(below, level);
        _pen
          ..x += 0.03 * level.size
          ..stops.add(CaretStop(_pen.x, raised));
        return below | compose(exponent, raised);

      case ExponentialNode(:final base, :final exponent):
        final raised = _scriptAbove(level.digits, level);
        _pen
          ..token(node.start, base, level)
          ..x += 0.03 * level.size
          ..stops.last = CaretStop(_pen.x, raised);
        return level.digits | compose(exponent, raised);

      case PostfixNode():
        return _postfix(node, level);

      case RootNode():
        return _root(node, level);

      case CallNode(function: MathFunction.abs, :final argument, :final closed):
        return _enclosed(node, argument, ('|', '|'), level, closed: closed);

      case CallNode():
        return _call(node, level);

      case GroupNode(:final content, :final opened, :final closed):
        return _enclosed(
          node,
          content,
          ('(', ')'),
          level,
          opened: opened,
          closed: closed,
        );
    }
  }

  /// Compose un nombre calculé, avec un vrai exposant en notation scientifique.
  Extent result(NumberText number, Level level, [Color color = Velvet.ink]) {
    if (number.isNegative) _pen.write('−', level, color);
    final integer = number.integer;
    for (var i = 0; i < integer.length; i++) {
      if (i > 0 && (integer.length - i) % 3 == 0) {
        _pen.x += _thousandsGap * level.size;
      }
      _pen.write(integer[i], level, color);
    }
    if (number.fraction.isNotEmpty) {
      _pen.write(',', level, color);
      _writeEach(number.fraction, level, color);
    }
    final exponent = number.exponent;
    if (exponent == null) return level.digits;

    _timesTen(level, color);
    final raised = level.script();
    _writeEach('$exponent'.replaceFirst('-', '−'), raised, color);
    return level.digits | raised.digits;
  }

  void _writeEach(String signs, Level level, Color color) {
    for (final sign in signs.split('')) {
      _pen.write(sign, level, color);
    }
  }

  /// Écrit « ×10 » serré, pour qu'un nombre se lise d'un bloc.
  void _timesTen(Level level, Color color) => _pen
    ..x -= 0.02 * level.size
    ..write('×', level, color)
    ..x -= 0.02 * level.size
    ..write('10', level, color);

  /// Écrit un nombre saisi : les milliers sont séparés, la saisie intacte.
  Extent _number(int start, String source, Level level) {
    final end = source.indexOf(RegExp('[.e]'));
    final integerLength = end < 0 ? source.length : end;
    var current = level;
    for (var i = 0; i < source.length; i++) {
      final index = start + i;
      if (i > 0 && i < integerLength && (integerLength - i) % 3 == 0) {
        _pen.x += _thousandsGap * level.size;
      }
      switch (source[i]) {
        case 'e':
          final left = _pen.x;
          _timesTen(level, _pen.colorAt(index));
          current = level.script();
          _pen.stopsAround(index, left, current);
          if (i == source.length - 1) _pen.box(current);
        case '.':
          _pen.token(index, ',', current);
        case '-':
          _pen.token(index, '−', current);
        case final digit:
          _pen.token(index, digit, current);
      }
    }
    return level.digits | current.digits;
  }

  /// Compose un nombre repris, entre parenthèses discrètes s'il est négatif et
  /// que quelque chose le précède.
  Extent _value(ValueNode node, Level level) {
    final text = NumberText.of(node.value);
    final isEnclosed = text.isNegative && node.start > 0;
    final left = _pen.x;
    if (isEnclosed) _pen.ghost('(', level);
    final extent = result(text, level, _pen.colorAt(node.start));
    if (isEnclosed) _pen.ghost(')', level);
    _pen.stopsAround(node.start, left, level);
    return isEnclosed ? extent | level.brackets : extent;
  }

  Extent _binary(BinaryNode node, Level level) {
    final left = switch (node.operator) {
      Operator.combinations ||
      Operator.permutations => _whole(node.left, level),
      _ => compose(node.left, level),
    };
    final gap = (level.baseline == 0 ? _operatorGap : 0.06) * level.size;
    if (!node.implicit) {
      final index = node.left.end;
      _pen.x += gap;
      final start = _pen.x;
      final color = _pen.colorAt(index, Velvet.lilac);
      _pen
        ..write(MathSymbols.operation(node), level, color)
        ..x += gap
        ..stopsAround(index, start, level);
    } else if (node.right.startsWithNumber) {
      _pen
        ..x += gap
        ..ghost('×', level)
        ..x += gap;
    } else {
      _pen.x += 0.04 * level.size;
    }
    return left | compose(node.right, level);
  }

  /// Compose la base d'une puissance ou d'une factorielle, entre parenthèses
  /// discrètes si elle porte déjà un exposant : « (2²)³ ».
  Extent _base(Node base, Level level) => switch (base) {
    PowerNode() || ExponentialNode() => _grouped(base, level),
    PostfixNode(:final postfix) when MathSymbols.postfix(postfix).$2 =>
      _grouped(base, level),
    _ => _whole(base, level),
  };

  /// Compose un opérande, entre parenthèses discrètes si c'est un nombre dont la
  /// suite ne semblerait prendre que la fin : « (−5)! », « (2×10³)² ».
  Extent _whole(Node node, Level level) => switch (node) {
    ValueNode(:final value)
        when value.isNegative
            ? node.start == 0
            : NumberText.of(value).isScientific =>
      _grouped(node, level),
    NumberNode(:final source) when source.contains('e') => _grouped(
      node,
      level,
    ),
    _ => compose(node, level),
  };

  Extent _grouped(Node node, Level level) {
    _pen.ghost('(', level);
    final extent = compose(node, level);
    _pen.ghost(')', level);
    return extent | level.brackets;
  }

  /// Le niveau d'un exposant posé sur [below], plus haut si la base est haute.
  Level _scriptAbove(Extent below, Level level) => level.script(
    math.max(0.4, (below.ascent + level.baseline) / level.size - 0.32),
  );

  Extent _postfix(PostfixNode node, Level level) {
    final index = node.end - 1;
    final (sign, isRaised) = MathSymbols.postfix(node.postfix);
    if (!isRaised) {
      final operand = node.postfix == Postfix.factorial
          ? _base(node.operand, level)
          : compose(node.operand, level);
      _pen.token(index, sign, level, Velvet.lilac);
      return operand | level.digits;
    }
    final below = _base(node.operand, level);
    final raised = _scriptAbove(below, level);
    final left = _pen.x;
    _pen
      ..x += 0.03 * level.size
      ..write(sign, raised, _pen.colorAt(index))
      ..stopsAround(index, left, level);
    return below | raised.digits;
  }

  Extent _root(RootNode node, Level level) {
    final Level(:size, :baseline) = level;
    final token = node.index?.end ?? node.start;
    final color = _pen.colorAt(token, Velvet.lilac);
    final start = _pen.x;
    _rootIndex(node, token, color, level);

    // L'indice se loge au-dessus de la première branche du radical.
    if (_pen.x > start) _pen.x = math.max(start, _pen.x - 0.2 * size);
    final left = _pen.x;
    _pen
      ..x += MathSymbols.radicalWidth * size
      ..stopsAround(token, left, level);
    final inside = compose(node.radicand, level);
    _pen.x += 0.05 * size;

    final bar = inside.ascent + 0.15 * size;
    final radical = MathSymbols.radical(
      left: left,
      right: _pen.x,
      top: -bar,
      bottom: math.max(inside.descent, baseline + 0.02 * size),
      size: size,
    );
    _pen
      ..marks.add(
        PathMark(radical, color, strokeWidth: MathSymbols.strokeWidth * size),
      )
      ..x += 0.06 * size;
    return Extent(bar + 0.04 * size, inside.descent);
  }

  /// Compose l'indice d'une racine sur la ligne de base, puis le remonte.
  void _rootIndex(RootNode node, int token, Color color, Level level) {
    final small = Level(level.size * _indexScale, 0);
    final rise = level.baseline - 0.42 * level.size;
    final firstMark = _pen.marks.length;
    if (node.index case final index?) {
      compose(index, small);
    } else if (node.cubic) {
      _pen.write('3', small, color);
    }
    for (var i = firstMark; i < _pen.marks.length; i++) {
      _pen.marks[i] = _pen.marks[i].shifted(rise);
    }
    if (node.index == null) return;
    for (var i = node.start; i <= token; i++) {
      final CaretStop(:x, level: Level(:size, :baseline)) = _pen.stops[i];
      if (size == level.size) continue;
      _pen.stops[i] = CaretStop(x, Level(size, baseline + rise));
    }
  }

  Extent _call(CallNode node, Level level) {
    final color = _pen.colorAt(node.start, Velvet.lilac);
    final (name, isInverse) = MathSymbols.function(node.function);
    final left = _pen.x;
    _pen.write(name, level, color);
    if (isInverse) _pen.write('−1', level.script(), color);
    _pen
      ..write('(', level, color)
      ..stopsAround(node.start, left, level);
    final inside = compose(node.argument, level);
    _close(node, node.closed, ')', level);
    return inside | level.brackets;
  }

  Extent _enclosed(
    Node node,
    Node content,
    (String, String) signs,
    Level level, {
    bool opened = true,
    required bool closed,
  }) {
    opened
        ? _pen.token(node.start, signs.$1, level, Velvet.lilac)
        : _pen.ghost(signs.$1, level);
    final inside = compose(content, level);
    _close(node, closed, signs.$2, level);
    return inside | level.brackets;
  }

  /// Ferme une parenthèse, discrètement si la personne ne l'a pas saisie.
  void _close(Node node, bool isClosed, String sign, Level level) => isClosed
      ? _pen.token(node.end - 1, sign, level, Velvet.lilac)
      : _pen.ghost(sign, level);
}
