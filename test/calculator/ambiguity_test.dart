import 'package:calcoeur/core/numbers/decimal.dart';
import 'package:calcoeur/features/calculator/domain/angle_unit.dart';
import 'package:calcoeur/features/calculator/domain/entry.dart';
import 'package:calcoeur/features/calculator/domain/evaluator.dart';
import 'package:calcoeur/features/calculator/domain/expression_parser.dart';
import 'package:calcoeur/features/calculator/domain/expression_speech.dart';
import 'package:calcoeur/features/calculator/domain/expression_text.dart';
import 'package:calcoeur/features/calculator/domain/node.dart';
import 'package:calcoeur/features/calculator/domain/number_text.dart';
import 'package:calcoeur/features/calculator/domain/token.dart';
import 'package:calcoeur/features/calculator/presentation/math/math_composer.dart';
import 'package:calcoeur/features/calculator/presentation/math/math_mark.dart';
import 'package:calcoeur/features/calculator/presentation/math/math_pen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final negative = ValueToken(Decimal.fromInt(-5));
  final large = ValueToken(Decimal.tryParse('2e15')!);

  /// Essaie toutes les suites de [length] touches de [keys], et rend les calculs
  /// dont la [form] est la même alors que le résultat diffère.
  List<String> confusions(
    String Function(Node node) form,
    List<Token> keys, {
    required int length,
  }) {
    final results = <String, Map<String, String>>{};
    void explore(Entry entry, int remaining) {
      if (remaining == 0) return;
      for (final key in keys) {
        final next = entry.insert(key);
        if (identical(next, entry)) continue;
        final node = parseExpression(next.tokens);
        if (Evaluator(AngleUnit.degrees).run(node) case Success(:final value)) {
          (results[form(node)] ??= {})[NumberText.of(value)
              .plain] ??= writeText(
            node,
          );
        }
        explore(next, remaining - 1);
      }
    }

    explore(const Entry.empty(), length);
    return [
      for (final MapEntry(key: form, value: texts) in results.entries)
        if (texts.length > 1) '$form : ${texts.values.join(' ou ')}',
    ];
  }

  /// Ce que l'œil distingue : les signes, leur taille et leur hauteur.
  String draw(Node node) {
    final pen = MathPen();
    MathComposer(pen).compose(node, const Level(56, 0));
    return [
      for (final mark in pen.marks)
        switch (mark) {
          TextMark(:final painter, :final baseline) =>
            '${painter.plainText} ${painter.text!.style!.fontSize!.round()} '
                '${baseline.round()}',
          PathMark(:final path) => '${path.getBounds()}',
        },
    ].join('|');
  }

  test('deux calculs différents ne se disent jamais pareil', () {
    final found = confusions(speakExpression, length: 4, [
      const DigitToken(3),
      const DigitToken(2),
      Operator.minus,
      Operator.times,
      Operator.divide,
      Operator.power,
      Operator.combinations,
      Prefix.squareRoot,
      Prefix.powerOfTen,
      Postfix.square,
      Postfix.factorial,
      Postfix.percent,
      Punctuation.exponent,
      Constant.pi,
      negative,
      large,
    ]);
    expect(found, isEmpty);
  });

  test('deux calculs différents ne se dessinent jamais pareil', () {
    final found = confusions(draw, length: 4, [
      const DigitToken(5),
      const DigitToken(2),
      Operator.minus,
      Operator.power,
      Operator.combinations,
      Prefix.squareRoot,
      Prefix.powerOfTen,
      Postfix.square,
      Postfix.factorial,
      Postfix.percent,
      Punctuation.exponent,
      negative,
      large,
    ]);
    expect(found, isEmpty);
  });
}
