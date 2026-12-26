import 'package:calcoeur/core/numbers/decimal.dart';
import 'package:calcoeur/features/calculator/domain/expression_parser.dart';
import 'package:calcoeur/features/calculator/domain/expression_speech.dart';
import 'package:calcoeur/features/calculator/domain/expression_text.dart';
import 'package:calcoeur/features/calculator/domain/number_text.dart';
import 'package:calcoeur/features/calculator/domain/token.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String speak(String text) =>
      speakExpression(parseExpression(readText(text)!));

  final cases = {
    '12 × (3 + √16)':
        '12 fois, ouvrez la parenthèse, 3 plus racine carrée de 16, '
        'fermez la parenthèse',
    '1234,5 ÷ 2': '1234,5 divisé par 2',
    '-5 − 3': 'moins 5 moins 3',
    '2^3': '2 puissance 3',
    '3²': '3 au carré',
    '4⁻¹': '4 inverse',
    '4^-1': '4 puissance moins 1',
    '5!': '5 factorielle',
    '50%': '50 pour cent',
    '2π': '2 fois pi',
    'sin(30': 'sinus de 30',
    'sin(30)': 'sinus de 30, fermez la parenthèse',
    'sin(30)+1': 'sinus de 30, fermez la parenthèse, plus 1',
    'sin(30+1)': 'sinus de 30 plus 1, fermez la parenthèse',
    'sin(30)²': 'sinus de 30, fermez la parenthèse, au carré',
    'sin⁻¹(1': 'arc sinus de 1',
    '(2+3': 'ouvrez la parenthèse, 2 plus 3',
    '2+3)×4': '2 plus 3, fermez la parenthèse, fois 4',
    '((2))':
        'ouvrez la parenthèse, ouvrez la parenthèse, 2, '
        'fermez la parenthèse, fermez la parenthèse',
    '3+,5': '3 plus 0,5',
    '∛8': 'racine cubique de 8',
    '5ⁿ√32': 'racine d’indice 5 de 32',
    'abs(-5': 'valeur absolue de moins 5',
    '5 C 2': 'combinaisons de 2 parmi 5',
    '5 P 2': 'arrangements de 2 parmi 5',
    '10^3': '10 puissance 3',
    '1,5E-3': '1,5 fois 10 exposant moins 3',
    '3E2²':
        'ouvrez la parenthèse, 3 fois 10 exposant 2, '
        'fermez la parenthèse, au carré',
    '2 +': '2 plus',
  };
  cases.forEach((text, expected) {
    test('$text se dit « $expected »', () => expect(speak(text), expected));
  });

  test('un résultat négatif repris se dit entre parenthèses', () {
    final negative = ValueToken(Decimal.fromInt(-5));
    String speakTokens(List<Token> tokens) =>
        speakExpression(parseExpression(tokens));
    expect(speakTokens([negative, Operator.plus]), 'moins 5 plus');
    expect(
      speakTokens([negative, Postfix.square]),
      'ouvrez la parenthèse, moins 5, fermez la parenthèse, au carré',
    );
  });

  test('chaque élément seul a son nom', () {
    final names = [
      for (var digit = 0; digit <= 9; digit++) speakToken(DigitToken(digit)),
      for (final symbols in <List<Token>>[
        Operator.values,
        MathFunction.values,
        Prefix.values,
        Postfix.values,
        Constant.values,
        Punctuation.values,
      ])
        for (final symbol in symbols) speakToken(symbol),
    ];
    expect(names.toSet(), hasLength(names.length));
    expect(names, everyElement(isNotEmpty));
    expect(speakToken(ValueToken(Decimal.fromInt(-5))), 'moins 5');
  });

  test('un résultat se dit sans espace entre les milliers', () {
    String speakNumber(String source) =>
        speakResult(NumberText.of(Decimal.tryParse(source)!));
    expect(speakNumber('-1234.5'), 'moins 1234,5');
    expect(speakNumber('1.5e20'), '1,5 fois 10 exposant 20');
    expect(speakNumber('1e-7'), '1 fois 10 exposant moins 7');
  });
}
