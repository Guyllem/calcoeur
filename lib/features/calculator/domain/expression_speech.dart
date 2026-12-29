import 'angle_unit.dart';
import 'node.dart';
import 'number_text.dart';
import 'token.dart';

/// Nomme un élément seul, pour le lecteur d'écran : sa touche, ou ce que le
/// curseur vient de passer.
String speakToken(Token token) => switch (token) {
  DigitToken(:final digit) => '$digit',
  ValueToken(:final value) => speakResult(NumberText.of(value)),
  Operator.plus => 'Plus',
  Operator.minus => 'Moins',
  Operator.times => 'Fois',
  Operator.divide => 'Divisé par',
  Operator.power => 'Puissance',
  Operator.combinations => 'Combinaisons',
  Operator.permutations => 'Arrangements',
  Operator.nthRoot => 'Racine n-ième',
  MathFunction.sin => 'Sinus',
  MathFunction.cos => 'Cosinus',
  MathFunction.tan => 'Tangente',
  MathFunction.asin => 'Arc sinus',
  MathFunction.acos => 'Arc cosinus',
  MathFunction.atan => 'Arc tangente',
  MathFunction.sinh => 'Sinus hyperbolique',
  MathFunction.cosh => 'Cosinus hyperbolique',
  MathFunction.tanh => 'Tangente hyperbolique',
  MathFunction.asinh => 'Argument sinus hyperbolique',
  MathFunction.acosh => 'Argument cosinus hyperbolique',
  MathFunction.atanh => 'Argument tangente hyperbolique',
  MathFunction.ln => 'Logarithme népérien',
  MathFunction.log => 'Logarithme décimal',
  MathFunction.abs => 'Valeur absolue',
  Prefix.squareRoot => 'Racine carrée',
  Prefix.cubeRoot => 'Racine cubique',
  Prefix.exponential => 'Exponentielle',
  Prefix.powerOfTen => '10 puissance',
  Postfix.square => 'Au carré',
  Postfix.inverse => 'Inverse',
  Postfix.factorial => 'Factorielle',
  Postfix.percent => 'Pour cent',
  Constant.pi => 'Pi',
  Constant.e => 'Constante e',
  Punctuation.comma => 'Virgule',
  Punctuation.exponent => 'Fois 10 exposant',
  Punctuation.open => 'Parenthèse ouvrante',
  Punctuation.close => 'Parenthèse fermante',
};

/// Dit l'unité d'angle et ce que fait sa touche, pour le lecteur d'écran.
String speakAngleSwitch(AngleUnit unit) => switch (unit) {
  AngleUnit.degrees => 'Angles en degrés. Passer en radians',
  AngleUnit.radians => 'Angles en radians. Passer en degrés',
};

/// Dit un résultat, pour le lecteur d'écran.
String speakResult(NumberText number) => _speakNumber(number.plain);

/// Dit une expression en toutes lettres, pour le lecteur d'écran.
///
/// Deux calculs différents ne se disent jamais pareil. Les parenthèses saisies
/// distinguent sin(30) + 1 de sin(30 + 1), et « exposant » plutôt que
/// « puissance » dit que 3×10² ne forme qu'un nombre.
String speakExpression(Node node) =>
    _speak(node).trim().replaceAll(RegExp(r'\s*\n\s*'), ', ');

/// Entourées de sauts de ligne, qui deviennent des virgules : une pause.
const _opening = '\nouvrez la parenthèse\n';
const _closing = '\nfermez la parenthèse\n';

String _speakNumber(String plain) => plain
    .replaceFirst(RegExp('^-'), 'moins ')
    .replaceAll('E-', 'E moins ')
    .replaceAll(RegExp('E ?'), ' fois 10 exposant ');

String _speak(Node node) => switch (node) {
  MissingNode() => '',
  NumberNode(:final source) => _speakNumber(
    '${source.startsWith('.') ? '0' : ''}$source'
        .replaceAll('.', ',')
        .replaceAll('e', 'E'),
  ),
  ValueNode(:final value) => speakResult(NumberText.of(value)),
  ConstantNode(constant: Constant.pi) => 'pi',
  ConstantNode(constant: Constant.e) => 'e',
  NegationNode(:final operand) => 'moins ${_speak(operand)}',
  BinaryNode() => _speakBinary(node),
  PowerNode(:final base, :final exponent) =>
    '${_speakWhole(base)} puissance ${_speak(exponent)}',
  ExponentialNode(:final base, :final exponent) =>
    '$base puissance ${_speak(exponent)}',
  PostfixNode(:final postfix, :final operand) =>
    '${_speakWhole(operand)} ${switch (postfix) {
      Postfix.square => 'au carré',
      Postfix.inverse => 'inverse',
      Postfix.factorial => 'factorielle',
      Postfix.percent => 'pour cent',
    }}',
  RootNode(:final index?, :final radicand) =>
    'racine d’indice ${_speak(index)} de ${_speak(radicand)}',
  RootNode(:final cubic, :final radicand) =>
    'racine ${cubic ? 'cubique' : 'carrée'} de ${_speak(radicand)}',
  CallNode(:final function, :final argument, :final closed) =>
    '${speakToken(function).toLowerCase()} de '
        '${_speak(argument)}${closed ? _closing : ''}',
  GroupNode(:final content, :final opened, :final closed) =>
    '${opened ? _opening : ''}${_speak(content)}${closed ? _closing : ''}',
};

/// Dit un opérande que la suite prend en entier, entre parenthèses s'il le faut.
String _speakWhole(Node node) =>
    node.isCompound ? '$_opening${_speak(node)}$_closing' : _speak(node);

String _speakBinary(BinaryNode node) {
  final left = _speak(node.left);
  final right = _speak(node.right);
  return switch (node.operator) {
    Operator.plus => '$left plus $right',
    Operator.minus => '$left moins $right',
    Operator.times => '$left fois $right',
    Operator.divide => '$left divisé par $right',
    Operator.combinations => 'combinaisons de $right parmi $left',
    Operator.permutations => 'arrangements de $right parmi $left',
    Operator.power || Operator.nthRoot => throw node.misplacedOperator,
  };
}
