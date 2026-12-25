import 'package:calcoeur/features/surprises/domain/game.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  Map<String, Object?> end({Object? autoClose = 5}) => {
    'id': 'fin',
    'text': 'Fin',
    'autoCloseSeconds': autoClose,
  };
  Map<String, Object?> ask(String id, List<String> nexts) => {
    'id': id,
    'question': '$id ?',
    'options': [
      for (final next in nexts) {'label': 'vers $next', 'next': next},
    ],
  };

  test('déroule le jeu de la première étape à la fin', () {
    final game = Game.fromJson(
      gameJson(
        steps: [
          ask('debut', ['fin', 'relance']),
          ask('relance', ['fin', 'dernier']),
          ask('dernier', ['fin']),
          end(),
        ],
      ),
    )!;

    expect(game.start.id, 'debut');
    expect(game.start.text, 'debut ?');
    expect(game.start.isFinal, isFalse);

    final second = game.stepAfter(game.start.options.last);
    final last = game.stepAfter(second.options.last);
    expect(last.options, hasLength(1));

    final finish = game.stepAfter(last.options.single);
    expect(finish.isFinal, isTrue);
    expect(finish.text, 'Fin');
    expect(finish.autoClose, const Duration(seconds: 5));
  });

  test('une étape finale sans délai lisible attend un geste', () {
    for (final delay in [null, 0, -2, 'cinq', true, double.infinity]) {
      final game = Game.fromJson(gameJson(steps: [end(autoClose: delay)]))!;
      expect(game.start.autoClose, isNull, reason: '$delay');
    }
  });

  test('"enabled": false désactive le jeu, son absence non', () {
    expect(Game.fromJson(gameJson(enabled: false)), isNull);
    expect(Game.fromJson(gameJson()..remove('enabled')), isNotNull);
  });

  group('un jeu incohérent est ignoré', () {
    final cases = <String, Map<String, Object?>>{
      'aucune clé': {},
      'étapes qui ne sont pas une liste': {'steps': 'debut'},
      'aucune étape': gameJson(steps: []),
      'étape inexistante': gameJson(
        steps: [
          ask('debut', ['ailleurs']),
          end(),
        ],
      ),
      'identifiants en double': gameJson(steps: [end(), end()]),
      'étape qui n’est pas un objet': gameJson(steps: [end(), 'fin']),
      'étape sans identifiant': gameJson(
        steps: [
          end(),
          {'text': 'Perdu'},
        ],
      ),
      'étape sans texte': gameJson(
        steps: [
          end(),
          {'id': 'vide', 'text': '  '},
        ],
      ),
      'choix sans libellé': gameJson(
        steps: [
          {
            'id': 'debut',
            'question': 'Alors ?',
            'options': [
              {'next': 'fin'},
            ],
          },
          end(),
        ],
      ),
      'choix qui ne sont pas une liste': gameJson(
        steps: [
          {'id': 'debut', 'question': 'Alors ?', 'options': 'fin'},
          end(),
        ],
      ),
      'étapes qui tournent en rond sans fin': gameJson(
        steps: [
          ask('debut', ['fin', 'piege']),
          ask('piege', ['piege']),
          end(),
        ],
      ),
    };
    for (final MapEntry(key: name, value: json) in cases.entries) {
      test(name, () => expect(Game.fromJson(json), isNull));
    }
  });
}
