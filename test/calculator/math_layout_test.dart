import 'package:calcoeur/core/numbers/calc_error.dart';
import 'package:calcoeur/core/numbers/decimal.dart';
import 'package:calcoeur/features/calculator/domain/evaluator.dart';
import 'package:calcoeur/features/calculator/domain/expression_parser.dart';
import 'package:calcoeur/features/calculator/domain/expression_text.dart';
import 'package:calcoeur/features/calculator/domain/number_text.dart';
import 'package:calcoeur/features/calculator/domain/token.dart';
import 'package:calcoeur/features/calculator/presentation/math/math_composer.dart';
import 'package:calcoeur/features/calculator/presentation/math/math_layout.dart';
import 'package:calcoeur/features/calculator/presentation/math/math_mark.dart';
import 'package:calcoeur/features/calculator/presentation/math/math_pen.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MathLayout layoutOf(List<Token> tokens, {Failure? failure}) =>
      MathLayout.expression(parseExpression(tokens), failure: failure);

  MathLayout layout(String text) => layoutOf(readText(text)!);

  group('Curseur', () {
    const samples = {
      'nombres': '1234567,89 + 5',
      'puissances imbriquées': '2^3^2 + 1',
      'racines': '√16 + ∛8 × 5ⁿ√32',
      'fonctions': 'sin⁻¹(0,5) + ln(2) − abs(3)',
      'suffixes': '5! + 3² × 4⁻¹ + 50%',
      'exponentielles': 'e^2 + 10^3',
      'notation scientifique': '6,02E23 × 1,5E-7',
      'produit implicite': '2(3+4)(5)π',
    };

    for (final MapEntry(key: name, value: text) in samples.entries) {
      test('a une place autour de chaque élément : $name', () {
        final tokens = readText(text)!;
        final layout = layoutOf(tokens);

        for (var i = 0; i < tokens.length; i++) {
          expect(
            layout.stopAt(i + 1).x,
            greaterThanOrEqualTo(layout.stopAt(i).x),
            reason: 'place ${i + 1} de « $text »',
          );
        }
        expect(layout.stopAt(tokens.length).x, lessThanOrEqualTo(layout.width));
        expect(
          layout.indexAt(1e6),
          tokens.length,
          reason: 'dernière place de « $text »',
        );
      });
    }

    test('se pose à la place la plus proche de l’appui', () {
      final sum = layout('12 + 34');
      for (var i = 0; i <= 5; i++) {
        expect(sum.indexAt(sum.stopAt(i).x + 1), i);
      }
      expect(sum.indexAt(-50), 0);
    });

    test('monte et rapetisse dans un exposant, puis redescend', () {
      final power = layout('2^3 + 1');

      expect(power.stopAt(1).level.baseline, 0);
      expect(power.stopAt(3).level.baseline, isNegative);
      expect(power.stopAt(3).level.size, lessThan(MathLayout.fontSize));
      expect(power.stopAt(5).level.baseline, 0);
      expect(power.stopAt(5).level.size, MathLayout.fontSize);
    });
  });

  group('Écriture', () {
    test('sépare les milliers', () {
      final digit = layout('5').width;
      expect(layout('123').width, closeTo(3 * digit, 0.01));
      expect(layout('1234').width, greaterThan(4 * digit));
    });

    test('garde la même largeur quel que soit le chiffre', () {
      expect(layout('111').width, layout('888').width);
    });

    test('montre la place d’un opérande attendu', () {
      final open = layoutOf([const DigitToken(5), Operator.plus]);
      expect(open.width, greaterThan(open.stopAt(2).x));
    });

    test(
      'entoure un nombre dont la suite ne semblerait prendre que la fin',
      () {
        final minusFive = ValueToken(Decimal.fromInt(-5));
        const two = DigitToken(2);
        double width(List<Token> tokens) => layoutOf(tokens).width;

        expect(width([minusFive, Postfix.factorial]), layout('(-5)!').width);
        expect(
          width([minusFive, Operator.combinations, two]),
          layout('(-5) C 2').width,
        );
        expect(layout('2E5!').width, layout('(2E5)!').width);
        expect(width([minusFive, Postfix.percent]), layout('(-5)%').width);
        expect(width([minusFive, Operator.times, two]), layout('-5×2').width);
      },
    );

    test('montre plus discrètement une parenthèse que personne n’a tapée', () {
      Color? lastColor(String text) {
        final pen = MathPen();
        MathComposer(pen)
            .compose(parseExpression(readText(text)!), const Level(56, 0));
        return (pen.marks.last as TextMark).painter.text!.style!.color;
      }

      expect(lastColor('(2+3'), isNot(lastColor('(2+3)')));
      expect(lastColor('sin(30'), isNot(lastColor('sin(30)')));
    });

    test('couvre d’une barre plus haute ce qui est sous la racine', () {
      expect(layout('√2^3').ascent, greaterThan(layout('2^3').ascent));
    });

    test('ne bouge pas quand une erreur ressort', () {
      final tokens = readText('5 + tan(90) − 2')!;
      final faulty = layoutOf(
        tokens,
        failure: const Failure(CalcError.outOfDomain, 2, 6),
      );
      expect(faulty.width, layoutOf(tokens).width);
    });

    test('élève l’exposant d’un résultat scientifique', () {
      MathLayout number(String text) =>
          MathLayout.number(NumberText.of(Decimal.tryParse(text)!));

      expect(number('1.5e20').ascent, greaterThan(number('1.5').ascent));
    });
  });
}
