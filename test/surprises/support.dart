import 'package:calcoeur/features/surprises/domain/game.dart';
import 'package:calcoeur/features/surprises/domain/surprise.dart';

export '../support/fakes.dart';

/// Message sans son ni secret.
MessageSurprise message(String text) => MessageSurprise(text: text);

/// Mini-jeu valide de deux étapes.
Map<String, Object?> gameJson({Object? enabled = true, List<Object?>? steps}) =>
    {
      'enabled': enabled,
      'steps':
          steps ??
          [
            {
              'id': 'debut',
              'question': 'On y va ?',
              'options': [
                {'label': 'Oui', 'next': 'fin'},
                {'label': 'Non', 'next': 'debut'},
              ],
            },
            {'id': 'fin', 'text': 'Parti !', 'autoCloseSeconds': 5},
          ],
    };

/// Étapes à partir desquelles aucune suite de choix ne mène à la fin.
Iterable<GameStep> deadEnds(Game game) => game.steps.where((step) {
  final visited = {step};
  final queue = [step];
  while (queue.isNotEmpty) {
    final current = queue.removeLast();
    if (current.isFinal) return false;
    queue.addAll(
      current.options.map(game.stepAfter).where((next) => visited.add(next)),
    );
  }
  return true;
});
