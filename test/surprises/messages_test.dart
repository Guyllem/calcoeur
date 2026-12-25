import 'package:calcoeur/features/calculator/domain/decimal.dart';
import 'package:calcoeur/features/surprises/domain/surprise.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  MessageSurprise? parse(Object? json, {String? Function(String)? audio}) =>
      MessageSurprise.fromJson(json, findAudio: audio ?? (_) => null);

  test('lit un message simple, sans les espaces autour', () {
    final message = parse({'text': ' Coucou \n'})!;
    expect(message.text, 'Coucou');
    expect(message.audio, isNull);
    expect(message.when, isNull);
    expect(message.id, 'message:Coucou');
  });

  test('le même texte avec un autre son est une autre surprise', () {
    String find(String name) => 'sons/$name';
    final ids = {
      for (final audio in [null, 'a.mp3', 'b.mp3'])
        parse({'text': 'Écoute', 'audio': audio}, audio: find)!.id,
    };
    expect(ids, hasLength(3));
  });

  test('ignore une entrée sans texte exploitable', () {
    for (final json in <Object?>[
      null,
      'Coucou',
      42,
      <Object?>[],
      <String, Object?>{},
      {'text': null},
      {'text': 12},
      {'text': '   '},
    ]) {
      expect(parse(json), isNull, reason: '$json');
    }
  });

  test('garde le message quand le son manque ou est illisible', () {
    String? find(String name) => name == 'été.mp3' ? 'sons/été.mp3' : null;

    expect(
      parse({'text': 'a', 'audio': 'été.mp3'}, audio: find)!.audio,
      'sons/été.mp3',
    );
    for (final audio in ['absent.mp3', '', 3, null]) {
      final message = parse({'text': 'a', 'audio': audio}, audio: find);
      expect(message, isNotNull, reason: '$audio');
      expect(message!.audio, isNull, reason: '$audio');
    }
  });

  test('accepte les écritures courantes d’un nombre dans when', () {
    final expected = {
      '1402': '1402',
      1402: '1402',
      1402.0: '1402',
      '3,14': '3.14',
      '3.14': '3.14',
      3.14: '3.14',
      '1 000': '1000',
      '1\u00A0000': '1000',
      '1\u202F000,5': '1000.5',
      ' 42 ': '42',
      '-5': '-5',
      '\u22125': '-5',
      '3,14159265358979': '3.14159265359',
    };
    for (final MapEntry(key: raw, value: number) in expected.entries) {
      expect(
        parse({'text': 'a', 'when': raw})!.when,
        Decimal.tryParse(number),
        reason: '$raw',
      );
    }
  });

  test('ignore le message entier quand when est illisible', () {
    for (final raw in <Object>[
      '',
      'demain',
      '1e400',
      '1,2,3',
      '√2',
      true,
      <int>[],
    ]) {
      expect(parse({'text': 'a', 'when': raw}), isNull, reason: '$raw');
    }
  });

  test('un when nul équivaut à son absence', () {
    expect(parse({'text': 'a', 'when': null})!.when, isNull);
  });
}
