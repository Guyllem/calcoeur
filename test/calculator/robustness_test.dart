import 'dart:math';

import 'package:calcoeur/features/calculator/domain/angle_unit.dart';
import 'package:calcoeur/features/calculator/domain/decimal.dart';
import 'package:calcoeur/features/calculator/domain/entry.dart';
import 'package:calcoeur/features/calculator/domain/evaluator.dart';
import 'package:calcoeur/features/calculator/domain/expression_parser.dart';
import 'package:calcoeur/features/calculator/domain/expression_speech.dart';
import 'package:calcoeur/features/calculator/domain/expression_text.dart';
import 'package:calcoeur/features/calculator/domain/number_text.dart';
import 'package:calcoeur/features/calculator/domain/token.dart';
import 'package:calcoeur/features/calculator/presentation/math/math_layout.dart';
import 'package:flutter_test/flutter_test.dart';

/// Des milliers de saisies au hasard : rien ne doit lever d'exception, et ce qui
/// s'écrit doit rester fidèle à ce qui se calcule.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final keys = <Token>[
    for (var digit = 0; digit <= 9; digit++) DigitToken(digit),
    ...Operator.values,
    ...MathFunction.values,
    ...Prefix.values,
    ...Postfix.values,
    ...Constant.values,
    ...Punctuation.values,
    ValueToken(Decimal.tryParse('-1.5e20')!),
    ValueToken(Decimal.tryParse('0.25')!),
  ];

  /// Les touches qui composent un nombre, ou en séparent deux.
  const numberKeys = <Token>[
    DigitToken(0),
    DigitToken(7),
    Punctuation.comma,
    Punctuation.exponent,
    Operator.minus,
    Operator.times,
  ];

  /// Appuie au hasard, en déplaçant ou en effaçant souvent.
  Entry typeAtRandom(Random random, List<Token> keys) {
    var entry = const Entry.empty();
    final length = 1 + random.nextInt(18);
    for (var i = 0; i < length; i++) {
      entry = switch (random.nextInt(12)) {
        0 || 1 => entry.erase(),
        2 || 3 => entry.moveCaret(random.nextInt(entry.tokens.length + 1)),
        _ => entry.insert(keys[random.nextInt(keys.length)]),
      };
    }
    return entry;
  }

  for (var seed = 0; seed < 4; seed++) {
    test('tient bon devant 500 saisies au hasard ($seed)', () {
      final random = Random(seed);
      for (var i = 0; i < 500; i++) {
        final entry = typeAtRandom(random, i.isEven ? keys : numberKeys);
        if (entry.isEmpty) continue;
        final node = parseExpression(entry.tokens);
        final outcome = Evaluator(AngleUnit.degrees).run(node);
        final text = writeText(node);
        final layout = MathLayout.expression(
          node,
          failure: outcome is Failure ? outcome : null,
        );

        expect(node.start, 0, reason: text);
        expect(node.end, entry.tokens.length, reason: text);
        expect(speakExpression(node), isNotEmpty, reason: text);
        expect(layout.indexAt(1e6), entry.tokens.length);
        expect(layout.ascent, inInclusiveRange(0, 60 * MathLayout.fontSize));
        if (outcome is Success) {
          MathLayout.number(NumberText.of(outcome.value));
          final copy = readText(text);
          expect(copy, isNotNull, reason: 'relecture de « $text »');
          final again = Evaluator(AngleUnit.degrees)
              .run(parseExpression(copy!));
          expect(
            again,
            isA<Success>().having(
              (success) => NumberText.of(success.value).plain,
              'résultat',
              NumberText.of(outcome.value).plain,
            ),
            reason: 'copie de « $text »',
          );
        }
      }
    });
  }
}
