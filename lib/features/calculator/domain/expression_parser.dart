import 'node.dart';
import 'token.dart';

/// Transforme une expression en arbre, sans jamais échouer.
///
/// Un opérande absent devient un [MissingNode]. Une parenthèse restée ouverte est
/// fermée à la fin, une fermante de trop est ouverte au début.
///
/// Du moins prioritaire au plus prioritaire : `+ −`, puis `× ÷` et la
/// multiplication implicite, le signe moins, les combinaisons, les puissances et
/// racines, enfin les éléments placés après l'opérande.
Node parseExpression(List<Token> tokens) => _Parser(tokens).parse();

final class _Parser {
  _Parser(this._tokens);

  final List<Token> _tokens;
  int _index = 0;

  /// Ce qu'une fermante de trop vient d'embrasser, à reprendre comme opérande.
  Node? _embraced;

  Token? get _next => _index < _tokens.length ? _tokens[_index] : null;

  bool _accept(Token token) {
    if (_next != token) return false;
    _index++;
    return true;
  }

  Node parse() {
    var node = _sum();
    while (_accept(Punctuation.close)) {
      _embraced = GroupNode(0, _index, node, opened: false);
      node = _sum();
    }
    assert(_index == _tokens.length, 'Un élément échappe à l’analyse.');
    return node;
  }

  Node _sum() {
    var left = _product();
    while (true) {
      switch (_next) {
        case final Operator operator
            when operator == Operator.plus || operator == Operator.minus:
          _index++;
          left = _binary(operator, left, _product());
        default:
          return left;
      }
    }
  }

  Node _product() {
    var left = _signed();
    while (true) {
      switch (_next) {
        case final Operator operator
            when operator == Operator.times || operator == Operator.divide:
          _index++;
          left = _binary(operator, left, _signed());
        case final Token token when token.startsOperand:
          left = _binary(Operator.times, left, _choice(), implicit: true);
        default:
          return left;
      }
    }
  }

  Node _signed() {
    final start = _index;
    if (_embraced != null || !_accept(Operator.minus)) return _choice();
    final operand = _signed();
    return NegationNode(start, operand.end, operand);
  }

  Node _choice() {
    var left = _power();
    while (true) {
      switch (_next) {
        case final Operator operator
            when operator == Operator.combinations ||
                operator == Operator.permutations:
          _index++;
          left = _binary(operator, left, _power());
        default:
          return left;
      }
    }
  }

  Node _power() {
    final base = _postfix();
    if (!_accept(Operator.power)) return base;
    final exponent = _signedPower();
    return PowerNode(base.start, exponent.end, base, exponent);
  }

  /// Un exposant ou un radicande : il peut porter un signe moins.
  Node _signedPower() {
    final start = _index;
    if (!_accept(Operator.minus)) return _power();
    final operand = _signedPower();
    return NegationNode(start, operand.end, operand);
  }

  Node _postfix() {
    var node = _primary();
    while (true) {
      switch (_next) {
        case final Postfix postfix:
          node = PostfixNode(node.start, ++_index, postfix, node);
        case Operator.nthRoot:
          _index++;
          final radicand = _signedPower();
          node = RootNode(node.start, radicand.end, radicand, index: node);
        default:
          return node;
      }
    }
  }

  Node _primary() {
    if (_embraced case final group?) {
      _embraced = null;
      return group;
    }
    final start = _index;
    switch (_next) {
      case DigitToken() || Punctuation.comma || Punctuation.exponent:
        return _number();
      case ValueToken(:final value):
        return ValueNode(start, ++_index, value);
      case final Constant constant:
        return ConstantNode(start, ++_index, constant);
      case final Prefix prefix:
        _index++;
        final operand = _signedPower();
        return switch (prefix) {
          Prefix.squareRoot => RootNode(start, operand.end, operand),
          Prefix.cubeRoot => RootNode(start, operand.end, operand, cubic: true),
          Prefix.exponential || Prefix.powerOfTen => ExponentialNode(
            start,
            operand.end,
            prefix,
            operand,
          ),
        };
      case Punctuation.open:
        _index++;
        final content = _sum();
        final closed = _accept(Punctuation.close);
        return GroupNode(start, _index, content, closed: closed);
      case final MathFunction function:
        _index++;
        final argument = _sum();
        final closed = _accept(Punctuation.close);
        return CallNode(start, _index, function, argument, closed: closed);
      case Operator() || Postfix() || Punctuation.close || null:
        return MissingNode(start);
    }
  }

  /// Un nombre, écrit en notation machine.
  ///
  /// Effacer un opérateur peut en souder deux, avec deux virgules ou deux
  /// exposants : tout est gardé, et le calcul le dira incomplet.
  Node _number() {
    final start = _index;
    final source = StringBuffer();
    while (true) {
      final token = _next;
      if (token is DigitToken) {
        source.write(token.digit);
      } else if (token == Punctuation.comma) {
        source.write('.');
      } else if (token == Punctuation.exponent) {
        source.write('e');
      } else if (token == Operator.minus &&
          _index > start &&
          _tokens[_index - 1] == Punctuation.exponent) {
        source.write('-');
      } else {
        return NumberNode(start, _index, source.toString());
      }
      _index++;
    }
  }

  Node _binary(
    Operator operator,
    Node left,
    Node right, {
    bool implicit = false,
  }) => BinaryNode(
    left.start,
    right.end,
    operator,
    left,
    right,
    implicit: implicit,
  );
}
