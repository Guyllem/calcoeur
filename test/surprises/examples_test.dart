import 'dart:convert';
import 'dart:io';

import 'package:calcoeur/features/calculator/domain/decimal.dart';
import 'package:calcoeur/features/surprises/domain/game.dart';
import 'package:calcoeur/features/surprises/domain/surprise.dart';
import 'package:calcoeur/features/surprises/domain/surprise_contents.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  Object? read(String name) =>
      jsonDecode(File('$root/$name.example.json').readAsStringSync());

  test('app.example.json décrit l’app par défaut', () {
    expect(read('app'), {
      'name': 'Calcœur',
      'applicationId': 'io.github.guyllem.calcoeur',
    });
  });

  group('messages.example.json', () {
    final entries = read('messages') as List<Object?>;
    final messages = [
      for (final entry in entries)
        ?MessageSurprise.fromJson(entry, findAudio: (_) => null),
    ];

    test('est exploité en entier, sans doublon', () {
      expect(messages, hasLength(entries.length));
      expect({
        for (final message in messages) message.id,
      }, hasLength(entries.length));
      for (final entry in entries.cast<Map<String, Object?>>()) {
        expect({'text', 'when'}, containsAll(entry.keys));
      }
    });

    test('offre assez de messages et quelques secrets', () {
      final contents = SurpriseContents(messages: messages);
      expect(contents.drawable, hasLength(greaterThanOrEqualTo(30)));
      expect(contents.secrets, hasLength(5));

      for (final result in ['1402', '42', '3.14159265358979323846']) {
        expect(contents.secretFor(Decimal.tryParse(result)!), isNotNull);
      }
    });

    test('respecte la typographie française', () {
      final faults = RegExp('[\'"]|\\.\\.\\.|[^\u00A0][?!:;»]|«[^\u00A0]');
      for (final message in messages) {
        expect(message.text, isNot(contains(faults)));
      }
    });
  });

  test('game.example.json suit le déroulé prévu jusqu’à la fin', () {
    final game = Game.fromJson(read('game') as Map<String, Object?>)!;
    expect(deadEnds(game), isEmpty);

    var step = game.start;
    final choices = <int>[];
    while (!step.isFinal) {
      choices.add(step.options.length);
      expect(game.stepAfter(step.options.first).isFinal, isTrue);
      step = game.stepAfter(step.options.last);
    }
    expect(choices, [2, 2, 2, 1]);
    expect(choices.length + 1, game.steps.length);
    expect(step.autoClose, const Duration(seconds: 5));
  });
}
