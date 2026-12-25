import 'dart:math';

import 'package:calcoeur/features/surprises/domain/surprise.dart';
import 'package:calcoeur/features/surprises/domain/surprise_deck.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  List<MessageSurprise> messages(int count) => [
    for (var i = 0; i < count; i++) message('$i'),
  ];
  List<String> draw(SurpriseDeck deck, int count) => [
    for (var i = 0; i < count; i++) deck.draw()!.id,
  ];

  test('ne donne rien quand il n’y a rien à tirer', () {
    expect(SurpriseDeck([]).draw(), isNull);
    expect(SurpriseDeck([], seen: ['message:x']).draw(), isNull);
  });

  test('passe tout une fois par tour, sans doublon à la jonction', () {
    for (var seed = 0; seed < 50; seed++) {
      final deck = SurpriseDeck(messages(5), random: Random(seed));
      final drawn = draw(deck, 15);

      for (var round = 0; round < 3; round++) {
        expect(drawn.skip(round * 5).take(5).toSet(), hasLength(5));
      }
      expect(drawn[5], isNot(drawn[4]));
      expect(drawn[10], isNot(drawn[9]));
    }
  });

  test('reprend le tour en cours après chaque redémarrage', () {
    for (var seed = 0; seed < 50; seed++) {
      var seen = <String>[];
      final drawn = <String>[];
      for (var launch = 0; launch < 10; launch++) {
        final deck = SurpriseDeck(
          messages(5),
          seen: seen,
          random: Random(seed * 100 + launch),
        );
        drawn.addAll(draw(deck, 1));
        seen = deck.seen;
      }
      expect(drawn.take(5).toSet(), hasLength(5));
      expect(drawn.skip(5).toSet(), hasLength(5));
      expect(drawn[5], isNot(drawn[4]));
    }
  });

  test('une surprise seule revient à chaque tirage', () {
    final deck = SurpriseDeck(messages(1));
    expect(draw(deck, 3), ['message:0', 'message:0', 'message:0']);
  });

  test('oublie les contenus retirés', () {
    final deck = SurpriseDeck(
      messages(3),
      seen: ['message:0', 'image:retirée.png', 'message:1'],
    );
    expect(deck.seen, ['message:0', 'message:1']);
    expect(draw(deck, 1), ['message:2']);
  });

  test('un nouveau contenu entre dans le tour en cours', () {
    final deck = SurpriseDeck(
      [...messages(3), message('nouveau')],
      seen: ['message:0', 'message:1', 'message:2'],
    );
    expect(draw(deck, 1), ['message:nouveau']);
  });

  test('compte une seule fois un contenu en double', () {
    final deck = SurpriseDeck([...messages(2), ...messages(2)]);
    expect(draw(deck, 2).toSet(), hasLength(2));
    expect(deck.seen, hasLength(2));
  });

  test('une surprise écartée ne revient plus', () {
    final surprises = messages(3);
    final deck = SurpriseDeck(surprises)..discard(surprises[1]);
    final drawn = draw(deck, 6);

    expect(drawn, isNot(contains('message:1')));
    expect(drawn.take(2).toSet(), hasLength(2));
    expect(deck.seen, isNot(contains('message:1')));
  });

  test('ne donne plus rien quand tout a été écarté', () {
    final surprises = messages(2);
    final deck = SurpriseDeck(surprises)..draw();
    surprises.forEach(deck.discard);

    expect(deck.draw(), isNull);
    expect(deck.seen, isEmpty);
  });

  test('se souvient de la dernière surprise, même après un redémarrage', () {
    final deck = SurpriseDeck(messages(3));
    expect(deck.last, isNull);
    for (var i = 0; i < 7; i++) {
      final drawn = deck.draw();
      expect(deck.last, drawn);
      expect(SurpriseDeck(messages(3), seen: deck.seen).last?.id, drawn!.id);
    }
  });

  test('tire réellement au hasard', () {
    final first = {
      for (var seed = 0; seed < 50; seed++)
        SurpriseDeck(messages(4), random: Random(seed)).draw()!.id,
    };
    expect(first, hasLength(4));
  });
}
