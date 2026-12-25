import 'package:calcoeur/features/calculator/domain/decimal.dart';
import 'package:calcoeur/features/calculator/domain/expression_parser.dart';
import 'package:calcoeur/features/calculator/domain/expression_text.dart';
import 'package:calcoeur/features/calculator/domain/token.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Lit un texte puis le réécrit sous sa forme soignée.
  String? tidy(String text) {
    final tokens = readText(text);
    return tokens == null ? null : writeText(parseExpression(tokens));
  }

  group('lecture d’un texte collé', () {
    final accepted = {
      '1.5': '1,5',
      '1,5': '1,5',
      '1 234,56': '1234,56',
      '1\u202f234\u202f567': '1234567',
      '1.234,56': '1234,56',
      '1,234.56': '1234,56',
      '1,234,567': '1234567',
      '1.234.567': '1234567',
      '1’234.5': '1234,5',
      '12,50 €': '12,50',
      '12€50': '12,50',
      '3 × 1€99': '3 × 1,99',
      '3€ + 2€50': '3 + 2,50',
      r'$3.99': '3,99',
      ' 2+2 ': '2 + 2',
      '2 + 3 = 5': '2 + 3',
      '3*4/2': '3 × 4 ÷ 2',
      '3x4': '3 × 4',
      '6:2': '6 ÷ 2',
      '5 - 3': '5 − 3',
      '5\u20113': '5 − 3',
      '-5': '−5',
      '2 * -3': '2 × −3',
      '2**3': '2^3',
      '[2+3]*4': '(2 + 3) × 4',
      '1.5e-7': '1,5E−7',
      '6.02E+23': '6,02E23',
      'sqrt(16)': '√(16)',
      'pi': 'π',
      'SIN(30)': 'sin(30)',
      'arcsin(1)': 'sin⁻¹(1)',
      'e': 'e',
      'exp(2)': 'e^(2)',
      '3²': '3²',
      '3³': '3^3',
      '6,022×10²³': '6,022 × 10^23',
      '10⁻¹²': '10^−12',
      '10⁹': '10^9',
      '4⁻¹': '4⁻¹',
      '5!': '5!',
      '50 %': '50%',
    };
    accepted.forEach((text, expected) {
      test('« $text » donne « $expected »', () => expect(tidy(text), expected));
    });

    for (final text in [
      '',
      '   ',
      'bonjour',
      '12 34',
      '1250\n300',
      '12\t500',
      '2³4',
      '5€100',
      '1,2.3,4',
      'sin 30',
    ]) {
      test('« $text » est refusé', () => expect(readText(text), isNull));
    }
  });

  group('écriture', () {
    test('ce qui est écrit se relit à l’identique', () {
      const texts = [
        '12 × (3 + √16)',
        'sinh⁻¹(2) − ln(3)',
        '∛8 + 5ⁿ√32',
        '2^(3 + 1)',
        '5 C 2 + 5 P 2',
        'abs(−5)',
        'e^2 × 4⁻¹',
        '1,5E−3',
      ];
      for (final text in texts) {
        expect(tidy(text), text);
      }
    });

    test('les parenthèses ouvertes sont refermées', () {
      expect(tidy('2×(3+4'), '2 × (3 + 4)');
      expect(tidy('sin(90'), 'sin(90)');
    });

    test('deux exposants à la suite ne se confondent pas avec un seul', () {
      const five = DigitToken(5);
      String write(List<Token> tokens) => writeText(parseExpression(tokens));
      expect(write([five, Postfix.square, Postfix.square]), '(5²)²');
      expect(write([five, Postfix.square, Postfix.inverse]), '(5²)⁻¹');
      expect(write([five, Postfix.factorial, Postfix.square]), '5!²');
    });

    test('une multiplication implicite reste lisible devant un nombre', () {
      final tokens = [
        const DigitToken(2),
        Prefix.powerOfTen,
        const DigitToken(3),
      ];
      expect(writeText(parseExpression(tokens)), '2 × 10^3');
      expect(tidy('2π'), '2π');
      expect(tidy('2(3+4)'), '2(3 + 4)');
    });

    test('un nombre négatif repris est mis entre parenthèses', () {
      final minusFive = ValueToken(Decimal.fromInt(-5));
      expect(
        writeText(
          parseExpression([const DigitToken(3), Operator.minus, minusFive]),
        ),
        '3 − (−5)',
      );
      expect(writeText(parseExpression([minusFive, Postfix.square])), '(−5)²');
    });
  });
}
