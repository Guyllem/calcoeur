import '../../../core/numbers/decimal.dart';

/// Un élément d'expression : ce qu'ajoute un appui sur une touche.
sealed class Token {
  const Token();
}

/// Un chiffre.
final class DigitToken extends Token {
  const DigitToken(this.digit) : assert(digit >= 0 && digit <= 9);

  final int digit;

  @override
  bool operator ==(Object other) => other is DigitToken && other.digit == digit;

  @override
  int get hashCode => digit.hashCode;
}

/// Un nombre déjà calculé, repris avec toute sa précision.
///
/// C'est ce qu'insèrent « Ans », la mémoire, et un opérateur pressé après « = ».
final class ValueToken extends Token {
  const ValueToken(this.value);

  final Decimal value;

  @override
  bool operator ==(Object other) => other is ValueToken && other.value == value;

  @override
  int get hashCode => value.hashCode;
}

/// Les opérateurs placés entre deux opérandes.
///
/// Pour [nthRoot], l'opérande de gauche est l'indice de la racine.
enum Operator implements Token {
  plus,
  minus,
  times,
  divide,
  power,
  combinations,
  permutations,
  nthRoot,
}

/// Les fonctions, qui ouvrent toujours une parenthèse.
enum MathFunction implements Token {
  sin,
  cos,
  tan,
  asin,
  acos,
  atan,
  sinh,
  cosh,
  tanh,
  asinh,
  acosh,
  atanh,
  ln,
  log,
  abs,
}

/// Vrai pour les fonctions dont le résultat dépend de l'unité d'angle.
bool isAngleFunction(Token token) => switch (token) {
  MathFunction.sin || MathFunction.cos || MathFunction.tan => true,
  MathFunction.asin || MathFunction.acos || MathFunction.atan => true,
  _ => false,
};

/// Les éléments qui s'appliquent à l'opérande qui les suit, sans parenthèse.
enum Prefix implements Token { squareRoot, cubeRoot, exponential, powerOfTen }

/// Les éléments qui s'appliquent à l'opérande qui les précède.
enum Postfix implements Token { square, inverse, factorial, percent }

/// Les constantes.
enum Constant implements Token { pi, e }

/// Ce qui structure l'écriture : virgule, « ×10 puissance » et parenthèses.
enum Punctuation implements Token { comma, exponent, open, close }

/// La place que peut prendre un élément dans une expression.
extension TokenRole on Token {
  /// Vrai si un opérande peut commencer par cet élément.
  bool get startsOperand => switch (this) {
    DigitToken() || ValueToken() || Constant() => true,
    MathFunction() || Prefix() => true,
    Punctuation.comma || Punctuation.exponent || Punctuation.open => true,
    Operator() || Postfix() || Punctuation() => false,
  };

  /// Vrai si un opérande peut se terminer par cet élément.
  bool get endsOperand => switch (this) {
    DigitToken() || ValueToken() || Constant() || Postfix() => true,
    Punctuation.comma || Punctuation.close => true,
    Operator() || MathFunction() || Prefix() || Punctuation() => false,
  };
}

const _valuePrefix = 'value:';

final Map<String, Token> _tokensById = {
  for (var digit = 0; digit <= 9; digit++) '$digit': DigitToken(digit),
  for (final symbols in <List<Enum>>[
    Operator.values,
    MathFunction.values,
    Prefix.values,
    Postfix.values,
    Constant.values,
    Punctuation.values,
  ])
    for (final symbol in symbols) symbol.name: symbol as Token,
};

/// Écrit un élément sous une forme courte et stable, pour l'enregistrer.
String encodeToken(Token token) => switch (token) {
  DigitToken(:final digit) => '$digit',
  ValueToken(:final value) => '$_valuePrefix$value',
  final Enum symbol => symbol.name,
};

/// Relit un élément écrit par [encodeToken], ou `null` s'il est inconnu.
Token? decodeToken(String source) {
  if (!source.startsWith(_valuePrefix)) return _tokensById[source];
  final value = Decimal.tryParse(source.substring(_valuePrefix.length));
  return value == null ? null : ValueToken(value);
}
