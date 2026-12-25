import 'package:calcoeur/features/calculator/domain/decimal.dart';
import 'package:calcoeur/features/surprises/domain/game.dart';
import 'package:calcoeur/features/surprises/domain/surprise.dart';
import 'package:calcoeur/features/surprises/domain/surprise_contents.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  Decimal number(String text) => Decimal.tryParse(text)!;
  MessageSurprise secret(String text, String when) =>
      MessageSurprise(text: text, when: number(when));

  test('réunit messages, images et jeu, sans les messages secrets', () {
    final contents = SurpriseContents(
      messages: [message('a'), secret('chut', '42')],
      pictures: PictureSurprise.among(['$root/images/a.png']),
      game: Game.fromJson(gameJson()),
    );

    expect(contents.drawable.map((surprise) => surprise.id), [
      'message:a',
      'image:$root/images/a.png',
      'jeu',
    ]);
    expect(contents.secrets.single.text, 'chut');
  });

  test('retrouve le message secret d’un résultat', () {
    final contents = SurpriseContents(
      messages: [secret('fête', '1402'), secret('pi', '3.14159265359')],
    );

    expect(contents.secretFor(number('1402'))?.text, 'fête');
    expect(contents.secretFor(number('1402.00'))?.text, 'fête');
    expect(
      contents.secretFor(number('3.14159265358979323846264338'))?.text,
      'pi',
    );
    expect(contents.secretFor(number('1402.5')), isNull);
    expect(contents.secretFor(number('-1402')), isNull);
  });

  test('compare exactement douze chiffres significatifs', () {
    final contents = SurpriseContents(messages: [secret('un', '1')]);

    expect(contents.secretFor(number('0.9999999999999'))?.text, 'un');
    expect(contents.secretFor(number('1.00000000001')), isNull);
  });

  test('un résultat à la limite des grandeurs ne lève rien', () {
    final contents = SurpriseContents(messages: [secret('un', '1')]);
    expect(contents.secretFor(number('9.9999999999999e308')), isNull);
  });

  test('ses listes ne se modifient pas', () {
    final contents = SurpriseContents(messages: [message('a')]);
    expect(() => contents.drawable.clear(), throwsUnsupportedError);
    expect(() => contents.secrets.clear(), throwsUnsupportedError);
  });
}
