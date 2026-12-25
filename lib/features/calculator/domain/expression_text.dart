import 'node.dart';
import 'number_text.dart';
import 'token.dart';

const _operators = <Operator, String>{
  Operator.plus: ' + ',
  Operator.minus: ' − ',
  Operator.times: ' × ',
  Operator.divide: ' ÷ ',
  Operator.combinations: ' C ',
  Operator.permutations: ' P ',
};

const _functions = <MathFunction, String>{
  MathFunction.sin: 'sin',
  MathFunction.cos: 'cos',
  MathFunction.tan: 'tan',
  MathFunction.asin: 'sin⁻¹',
  MathFunction.acos: 'cos⁻¹',
  MathFunction.atan: 'tan⁻¹',
  MathFunction.sinh: 'sinh',
  MathFunction.cosh: 'cosh',
  MathFunction.tanh: 'tanh',
  MathFunction.asinh: 'sinh⁻¹',
  MathFunction.acosh: 'cosh⁻¹',
  MathFunction.atanh: 'tanh⁻¹',
  MathFunction.ln: 'ln',
  MathFunction.log: 'log',
  MathFunction.abs: 'abs',
};

const _postfixes = <Postfix, String>{
  Postfix.square: '²',
  Postfix.inverse: '⁻¹',
  Postfix.factorial: '!',
  Postfix.percent: '%',
};

/// Écrit une expression sur une ligne, pour la copier. [readText] la relit.
String writeText(Node node) => _write(node).trim();

String _write(Node node) => switch (node) {
  MissingNode() => '',
  NumberNode(:final source) =>
    source.replaceAll('.', ',').replaceAll('e', 'E').replaceAll('-', '−'),
  ValueNode(:final value) when value.isNegative =>
    '(${NumberText.of(value).plain.replaceAll('-', '−')})',
  ValueNode(:final value) => NumberText.of(value).plain.replaceFirst('-', '−'),
  ConstantNode(:final constant) => constant == Constant.pi ? 'π' : 'e',
  NegationNode(:final operand) => '−${_write(operand)}',
  BinaryNode(implicit: true, :final left, :final right) => [
    _write(left),
    if (right.startsWithNumber) ' × ',
    _write(right),
  ].join(),
  BinaryNode(:final operator, :final left, :final right) =>
    '${_write(left)}${_operators[operator]}${_write(right)}',
  PowerNode(:final base, :final exponent) =>
    '${_write(base)}^${_write(exponent)}',
  ExponentialNode(:final prefix, :final exponent) =>
    '${prefix == Prefix.powerOfTen ? '10' : 'e'}^${_write(exponent)}',
  PostfixNode(:final postfix, operand: final PostfixNode operand)
      when _isRaised(postfix) && _isRaised(operand.postfix) =>
    '(${_write(operand)})${_postfixes[postfix]}',
  PostfixNode(:final postfix, :final operand) =>
    '${_write(operand)}${_postfixes[postfix]}',
  RootNode(:final index?, :final radicand) =>
    '${_write(index)}ⁿ√${_write(radicand)}',
  RootNode(:final cubic, :final radicand) =>
    '${cubic ? '∛' : '√'}${_write(radicand)}',
  CallNode(:final function, :final argument) =>
    '${_functions[function]}(${_write(argument)})',
  GroupNode(:final content) => '(${_write(content)})',
};

/// Vrai pour un élément écrit en exposant. Deux à la suite, « 5²² », se liraient
/// comme un seul.
bool _isRaised(Postfix postfix) =>
    postfix == Postfix.square || postfix == Postfix.inverse;

/// Les écritures reconnues au collage. Les plus longues sont essayées d'abord.
final List<(String, List<Token>)> _spellings = [
  for (final MapEntry(key: function, value: name) in _functions.entries)
    ('$name(', [function]),
  for (final (name, circular, hyperbolic) in const [
    ('sin', MathFunction.asin, MathFunction.asinh),
    ('cos', MathFunction.acos, MathFunction.acosh),
    ('tan', MathFunction.atan, MathFunction.atanh),
  ]) ...[
    ('arc$name(', [circular]),
    ('a$name(', [circular]),
    for (final prefix in ['arg', 'arc', 'ar', 'a'])
      ('$prefix${name}h(', [hyperbolic]),
  ],
  ('exp(', [Prefix.exponential, Punctuation.open]),
  ('sqrt', [Prefix.squareRoot]),
  ('√', [Prefix.squareRoot]),
  ('∛', [Prefix.cubeRoot]),
  ('ⁿ√', [Operator.nthRoot]),
  ('pi', [Constant.pi]),
  ('π', [Constant.pi]),
  ('e', [Constant.e]),
  ('!', [Postfix.factorial]),
  ('%', [Postfix.percent]),
  ('c', [Operator.combinations]),
  ('p', [Operator.permutations]),
  for (final symbol in ['**', '^']) (symbol, [Operator.power]),
  for (final symbol in ['×', '*', '·', '⋅', 'x']) (symbol, [Operator.times]),
  for (final symbol in ['÷', '/', '∕', ':']) (symbol, [Operator.divide]),
  for (final symbol in ['−', '-', '–', '\u2011']) (symbol, [Operator.minus]),
  ('+', [Operator.plus]),
  for (final symbol in ['(', '[']) (symbol, [Punctuation.open]),
  for (final symbol in [')', ']']) (symbol, [Punctuation.close]),
]..sort((a, b) => b.$1.length.compareTo(a.$1.length));

/// Un symbole monétaire en guise de virgule : « 12€50 ».
final _currencyComma = RegExp(r'(?<=\d)[€$£](?=\d{2}(?!\d))');
final _currency = RegExp(r'(?<!\d)[€$£]|[€$£](?!\d)');
final _space = RegExp(r'\s');
final _numberRun = RegExp('[\\d.,$_groupSigns]*\\d[\\d.,$_groupSigns]*');
final _groupSign = RegExp('(?<=\\d)[$_groupSigns](?=\\d{3}(?!\\d))');
final _exponent = RegExp(r'e([+\-−]?)(\d+)');
final _superscript = RegExp('(⁻?)([$_raisedDigits]+)');

/// Ce qui sépare les milliers : apostrophes et espaces, jamais un saut de ligne
/// ni une tabulation, qui séparent deux nombres.
const _groupSigns = "'’ \u00a0\u2009\u202f";
const _raisedDigits = '⁰¹²³⁴⁵⁶⁷⁸⁹';

/// Lit un calcul écrit à la main ou copié d'une autre application.
///
/// Le point et la virgule sont acceptés, les séparateurs de milliers aussi.
/// Rend `null` si le texte n'est pas un calcul.
List<Token>? readText(String text) {
  final source = text
      .toLowerCase()
      .replaceAll(_currencyComma, ',')
      .replaceAll(_currency, '')
      .split('=')
      .map((part) => part.trim())
      .firstWhere((part) => part.isNotEmpty, orElse: () => '');
  final tokens = <Token>[];
  var index = 0;
  while (index < source.length) {
    if (_space.matchAsPrefix(source, index) != null) {
      index++;
      continue;
    }
    if (_numberRun.matchAsPrefix(source, index) case final run?) {
      final number = _readNumber(run[0]!.trim());
      final followsNumber =
          tokens.lastOrNull is DigitToken ||
          tokens.lastOrNull == Punctuation.comma;
      if (number == null || followsNumber) return null;
      tokens.addAll(number);
      index = run.end;
      if (_exponent.matchAsPrefix(source, index) case final exponent?) {
        tokens.addAll([
          Punctuation.exponent,
          if (exponent[1] == '-' || exponent[1] == '−') Operator.minus,
          ..._digits(exponent[2]!),
        ]);
        index = exponent.end;
      }
      continue;
    }
    if (_superscript.matchAsPrefix(source, index) case final raised?) {
      tokens.addAll(_readSuperscript(raised));
      index = raised.end;
      continue;
    }
    final spelling = _spellings
        .where((spelling) => source.startsWith(spelling.$1, index))
        .firstOrNull;
    if (spelling == null) return null;
    tokens.addAll(spelling.$2);
    index += spelling.$1.length;
  }
  final isCalculation = tokens.any(
    (token) =>
        token is DigitToken || token is MathFunction || token is Constant,
  );
  return isCalculation ? tokens : null;
}

/// Lit d'un bloc les chiffres en exposant : « 10²³ » est 10 puissance 23.
List<Token> _readSuperscript(Match raised) => switch (raised[0]) {
  '²' => const [Postfix.square],
  '⁻¹' => const [Postfix.inverse],
  _ => [
    Operator.power,
    if (raised[1]!.isNotEmpty) Operator.minus,
    for (final digit in raised[2]!.split(''))
      DigitToken(_raisedDigits.indexOf(digit)),
  ],
};

/// Lit un nombre, en devinant quel signe sépare les décimales.
///
/// Un signe unique est une décimale. S'il y en a plusieurs, le dernier d'une
/// autre sorte est la décimale et les autres séparent les milliers.
List<Token>? _readNumber(String text) {
  final number = text.replaceAll(_groupSign, '');
  final separators = number.replaceAll(RegExp(r'\d'), '');
  if (separators.isEmpty) return _digits(number);

  final last = separators[separators.length - 1];
  final isDecimal = last.allMatches(separators).length == 1;
  if (separators.length > 1) {
    final group = RegExp.escape(separators[0]);
    final decimals = isDecimal ? '${RegExp.escape(last)}\\d*' : '';
    final grouped = RegExp('^\\d{1,3}($group\\d{3})+$decimals\$');
    if (!grouped.hasMatch(number)) return null;
  } else if (last != ',' && last != '.') {
    return null;
  }
  if (!isDecimal) return _digits(number.replaceAll(last, ''));

  final position = number.lastIndexOf(last);
  return [
    ..._digits(number.substring(0, position).replaceAll(separators[0], '')),
    Punctuation.comma,
    ..._digits(number.substring(position + 1)),
  ];
}

List<Token> _digits(String digits) => [
  for (final digit in digits.split(''))
    if (digit.isNotEmpty) DigitToken(int.parse(digit)),
];
