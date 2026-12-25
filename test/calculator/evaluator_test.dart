import 'package:calcoeur/features/calculator/domain/angle_unit.dart';
import 'package:calcoeur/features/calculator/domain/calc_error.dart';
import 'package:calcoeur/features/calculator/domain/entry.dart';
import 'package:calcoeur/features/calculator/domain/evaluator.dart';
import 'package:calcoeur/features/calculator/domain/expression_parser.dart';
import 'package:calcoeur/features/calculator/domain/expression_text.dart';
import 'package:calcoeur/features/calculator/domain/number_text.dart';
import 'package:calcoeur/features/calculator/domain/token.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Outcome run(String text, {AngleUnit unit = AngleUnit.degrees}) =>
      Evaluator(unit).run(parseExpression(readText(text)!));

  void gives(String text, String expected, {AngleUnit? unit}) {
    test('$text = $expected', () {
      final outcome = run(text, unit: unit ?? AngleUnit.degrees);
      expect(outcome, isA<Success>(), reason: '$outcome');
      expect(NumberText.of((outcome as Success).value).plain, expected);
    });
  }

  void fails(String text, CalcError error, {AngleUnit? unit}) {
    test('$text : ${error.name}', () {
      final outcome = run(text, unit: unit ?? AngleUnit.degrees);
      expect(outcome, isA<Failure>());
      expect((outcome as Failure).error, error);
    });
  }

  group('priorités', () {
    gives('2 + 3 × 4', '14');
    gives('8 − 3 − 2', '3');
    gives('8 ÷ 4 ÷ 2', '1');
    gives('-2^2', '-4');
    gives('(-2)^2', '4');
    gives('-2²', '-4');
    gives('2^3^2', '512');
    gives('2^-1', '0,5');
    gives('2 × -3', '-6');
    gives('√16 + 9', '13');
    gives('√(16 + 9)', '5');
    gives('√3²', '3');
    gives('√4!', '4,89897948557');
    gives('2^3!', '64');
    gives('-3!', '-6');
    gives('e^2^3', '2980,95798704');
  });

  group('multiplication implicite', () {
    gives('2π', '6,28318530718');
    gives('2(3+4)', '14');
    gives('(2)(3)', '6');
    gives('(2)3', '6');
    gives('6÷2(1+2)', '9');
    gives('1÷2π', '1,57079632679');
    gives('2√9', '6');
    gives('2sin(30)', '1');
    gives('2π^2', '19,7392088022');
    gives('3!2', '12');
  });

  group('parenthèses fermées automatiquement', () {
    gives('(2+3', '5');
    gives('2×(3+(4', '14');
    gives('sin(90', '1');
    gives('√(9+7', '4');
  });

  group('parenthèses ouvertes automatiquement', () {
    gives('2+3)×4', '20');
    gives('2)−3', '-1');
    gives('2)^2', '4');
    gives('1+2)×3)×2', '18');
  });

  group('pourcentages', () {
    gives('200 + 10%', '220');
    gives('200 − 10%', '180');
    gives('200 × 10%', '20');
    gives('200 ÷ 10%', '2000');
    gives('50%', '0,5');
    gives('100 + 50 + 10%', '165');
    gives('200 + 2×10%', '200,2');
    gives('200 + (10%)', '200,1');
    gives('200 + 10% + 5%', '231');
  });

  group('trigonométrie', () {
    gives('sin(180)', '0');
    gives('cos(90)', '0');
    gives('sin(30)', '0,5');
    gives('sin⁻¹(1)', '90');
    gives('tan⁻¹(1)', '45');
    gives('sin(π)', '0', unit: AngleUnit.radians);
    gives('cos(π)', '-1', unit: AngleUnit.radians);
    gives('sinh(1)', '1,17520119364');
    gives('cosh⁻¹(1)', '0');
    fails('tan(90)', CalcError.outOfDomain);
    fails('tan(π÷2)', CalcError.outOfDomain, unit: AngleUnit.radians);
    fails('sin⁻¹(2)', CalcError.outOfDomain);
    fails('cosh⁻¹(0)', CalcError.outOfDomain);
    fails('tanh⁻¹(1)', CalcError.outOfDomain);
  });

  group('puissances, racines et logarithmes', () {
    gives('1,5^2,5', '2,75567596063');
    gives('∛-8', '-2');
    gives('5ⁿ√32', '2');
    gives('3ⁿ√-8', '-2');
    gives('4⁻¹', '0,25');
    gives('ln(e)', '1');
    gives('log(1000)', '3');
    gives('10^3', '1000');
    gives('e^0', '1');
    gives('0^0', '1');
    gives('abs(-5)', '5');
    fails('√-1', CalcError.outOfDomain);
    fails('2ⁿ√-4', CalcError.outOfDomain);
    fails('ln(0)', CalcError.outOfDomain);
    fails('log(-1)', CalcError.outOfDomain);
    fails('0⁻¹', CalcError.divisionByZero);
  });

  group('factorielles et dénombrement', () {
    gives('0!', '1');
    gives('5!', '120');
    gives('170!', '7,25741561531E306');
    gives('5 C 2', '10');
    gives('5 P 2', '20');
    gives('2 × 5 C 2', '20');
    fails('171!', CalcError.tooLarge);
    fails('2,5!', CalcError.outOfDomain);
    fails('(-3)!', CalcError.outOfDomain);
  });

  group('exactitude', () {
    gives('0,1 + 0,2', '0,3');
    gives('0,1 + 0,2 − 0,3', '0');
    gives('1000000 − 999999,9', '0,1');
    gives('1÷3×3', '1');
    gives('1÷3×3 − 1', '0');
    gives('√2×√2 − 2', '0');
    gives('0,0000001', '1E-7');
    gives('1,5E3', '1500');
    gives('1,5E-3', '0,0015');
    gives('1÷2E3', '0,0005');
  });

  group('erreurs', () {
    fails('5÷0', CalcError.divisionByZero);
    fails('10^400', CalcError.tooLarge);
    fails('5 +', CalcError.incomplete);
    fails('sin(', CalcError.incomplete);
    fails('2^', CalcError.incomplete);
    fails('2√', CalcError.incomplete);
    fails('2(', CalcError.incomplete);

    test('un exposant de dix sans chiffre est incomplet', () {
      final node = parseExpression([
        const DigitToken(2),
        Punctuation.exponent,
        Operator.minus,
      ]);
      final outcome = Evaluator(AngleUnit.degrees).run(node) as Failure;
      expect(outcome.error, CalcError.incomplete);
    });

    for (final (text, operator, welded) in const [
      ('2E3×4E5', 3, '2E34E5'),
      ('1,5×2,5', 3, '1,52,5'),
      ('2E3×4,5', 3, '2E34,5'),
      ('2E−3×4E−5', 4, '2E−34E−5'),
    ]) {
      test('sans son opérateur, $text attend une correction', () {
        final entry = const Entry.empty()
            .insertAll(readText(text)!)
            .moveCaret(operator + 1)
            .erase();
        final node = parseExpression(entry.tokens);
        final outcome = Evaluator(AngleUnit.degrees).run(node) as Failure;
        expect(outcome.error, CalcError.incomplete);
        expect((outcome.start, outcome.end), (0, entry.tokens.length));
        expect(writeText(node), welded);
      });
    }

    test('un exposant de dix sans nombre devant est incomplet', () {
      const tokens = <Token>[Constant.pi, Punctuation.exponent, DigitToken(5)];
      final outcome =
          Evaluator(AngleUnit.degrees).run(parseExpression(tokens)) as Failure;
      expect(outcome.error, CalcError.incomplete);
      expect((outcome.start, outcome.end), (1, 3));
    });

    test('désigne la partie fautive', () {
      final outcome = run('5 + tan(90) + 1') as Failure;
      expect((outcome.start, outcome.end), (2, 6));
    });

    test('désigne la place de l’opérande manquant', () {
      final outcome = run('2 × ') as Failure;
      expect((outcome.start, outcome.end), (2, 2));
    });
  });
}
