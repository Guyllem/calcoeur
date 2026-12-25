import 'node.dart';
import 'number_text.dart';
import 'token.dart';

const _operators = <Operator, String>{
  Operator.plus: ' plus ',
  Operator.minus: ' moins ',
  Operator.times: ' fois ',
  Operator.divide: ' divisé par ',
};

const _functions = <MathFunction, String>{
  MathFunction.sin: 'sinus',
  MathFunction.cos: 'cosinus',
  MathFunction.tan: 'tangente',
  MathFunction.asin: 'arc sinus',
  MathFunction.acos: 'arc cosinus',
  MathFunction.atan: 'arc tangente',
  MathFunction.sinh: 'sinus hyperbolique',
  MathFunction.cosh: 'cosinus hyperbolique',
  MathFunction.tanh: 'tangente hyperbolique',
  MathFunction.asinh: 'argument sinus hyperbolique',
  MathFunction.acosh: 'argument cosinus hyperbolique',
  MathFunction.atanh: 'argument tangente hyperbolique',
  MathFunction.ln: 'logarithme népérien',
  MathFunction.log: 'logarithme décimal',
  MathFunction.abs: 'valeur absolue',
};

/// Dit une fonction, pour le lecteur d'écran.
String speakFunction(MathFunction function) => _functions[function]!;

/// Dit un résultat, pour le lecteur d'écran.
String speakResult(NumberText number) => _speakNumber(number.plain);

/// Dit une expression en toutes lettres, pour le lecteur d'écran.
///
/// Les parenthèses sont dites là où la personne les a saisies : c'est ce qui
/// distingue sin(30) + 1 de sin(30 + 1).
String speakExpression(Node node) =>
    _speak(node).trim().replaceAll(RegExp(r'\s*\n\s*'), ', ');

/// Entourées de sauts de ligne, qui deviennent des virgules : une pause.
const _opening = '\nouvrez la parenthèse\n';
const _closing = '\nfermez la parenthèse\n';

String _speakNumber(String plain) => plain
    .replaceFirst(RegExp('^-'), 'moins ')
    .replaceAll('E-', 'E moins ')
    .replaceAll(RegExp('E ?'), ' fois 10 puissance ');

String _speak(Node node) => switch (node) {
  MissingNode() => '',
  NumberNode(:final source) => _speakNumber(
    '${source.startsWith('.') ? '0' : ''}$source'
        .replaceAll('.', ',')
        .replaceAll('e', 'E'),
  ),
  ValueNode(:final value) => speakResult(NumberText.of(value)),
  ConstantNode(:final constant) => constant == Constant.pi ? 'pi' : 'e',
  NegationNode(:final operand) => 'moins ${_speak(operand)}',
  BinaryNode(
    operator: Operator.combinations,
    left: final total,
    right: final chosen,
  ) =>
    'combinaisons de ${_speak(chosen)} parmi ${_speak(total)}',
  BinaryNode(
    operator: Operator.permutations,
    left: final total,
    right: final chosen,
  ) =>
    'arrangements de ${_speak(chosen)} parmi ${_speak(total)}',
  BinaryNode(:final operator, :final left, :final right) =>
    '${_speak(left)}${_operators[operator]}${_speak(right)}',
  PowerNode(:final base, :final exponent) =>
    '${_speak(base)} puissance ${_speak(exponent)}',
  ExponentialNode(:final prefix, :final exponent) =>
    '${prefix == Prefix.powerOfTen ? '10' : 'e'} puissance ${_speak(exponent)}',
  PostfixNode(:final postfix, :final operand) => switch (postfix) {
    Postfix.square => '${_speak(operand)} au carré',
    Postfix.inverse => '${_speak(operand)} puissance moins 1',
    Postfix.factorial => 'factorielle de ${_speak(operand)}',
    Postfix.percent => '${_speak(operand)} pour cent',
  },
  RootNode(:final index?, :final radicand) =>
    'racine d’indice ${_speak(index)} de ${_speak(radicand)}',
  RootNode(:final cubic, :final radicand) =>
    'racine ${cubic ? 'cubique' : 'carrée'} de ${_speak(radicand)}',
  CallNode(:final function, :final argument, :final closed) =>
    '${speakFunction(function)} de ${_speak(argument)}${closed ? _closing : ''}',
  GroupNode(:final content, :final opened, :final closed) =>
    '${opened ? _opening : ''}${_speak(content)}${closed ? _closing : ''}',
};
