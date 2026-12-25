import 'json_fields.dart';

/// Réponse proposée par une étape du mini-jeu.
final class GameOption {
  const GameOption({required this.label, required this.next});

  final String label;

  /// Identifiant de l'étape à laquelle mène cette réponse.
  final String next;

  static GameOption? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final label = readText(json['label']);
    final next = readText(json['next']);
    if (label == null || next == null) return null;
    return GameOption(label: label, next: next);
  }
}

/// Étape du mini-jeu : une question et ses réponses, ou le mot de la fin.
final class GameStep {
  const GameStep({
    required this.id,
    required this.text,
    this.options = const [],
    this.autoClose,
  });

  final String id;
  final String text;
  final List<GameOption> options;

  /// Délai avant la fermeture automatique, `null` s'il faut fermer à la main.
  final Duration? autoClose;

  /// Vrai quand l'étape n'attend plus de réponse.
  bool get isFinal => options.isEmpty;

  static GameStep? _fromJson(Object? json) {
    if (json is! Map<String, Object?>) return null;
    final id = readText(json['id']);
    final text = readText(json['question']) ?? readText(json['text']);
    final options = _readAll(json['options'] ?? const [], GameOption._fromJson);
    if (id == null || text == null || options == null) return null;
    final seconds = json['autoCloseSeconds'];
    return GameStep(
      id: id,
      text: text,
      options: options,
      autoClose: seconds is num && seconds > 0 && seconds.isFinite
          ? Duration(milliseconds: (seconds * 1000).round())
          : null,
    );
  }
}

/// Mini-jeu à étapes, dont chaque chemin peut atteindre la fin.
final class Game {
  Game._(this.steps) : _byId = {for (final step in steps) step.id: step};

  /// Lit le contenu de `game.json`.
  ///
  /// Renvoie `null` si le jeu est désactivé ou incohérent : une seule étape
  /// défectueuse suffirait à bloquer la partie.
  static Game? fromJson(Map<String, Object?> json) {
    if (json['enabled'] == false) return null;
    final steps = _readAll(json['steps'], GameStep._fromJson);
    if (steps == null || steps.isEmpty) return null;
    final game = Game._(steps);
    return game._isPlayable ? game : null;
  }

  final List<GameStep> steps;
  final Map<String, GameStep> _byId;

  GameStep get start => steps.first;

  /// Étape à laquelle mène [option], prise parmi celles de ce jeu.
  GameStep stepAfter(GameOption option) => _byId[option.next]!;

  bool get _isPlayable {
    if (_byId.length != steps.length) return false;
    for (final step in steps) {
      if (step.options.any((option) => !_byId.containsKey(option.next))) {
        return false;
      }
    }
    return _everyStepCanFinish;
  }

  /// Remonte depuis les étapes finales : une étape jamais atteinte est un piège.
  bool get _everyStepCanFinish {
    final finishing = <String>{};
    var before = -1;
    while (finishing.length > before) {
      before = finishing.length;
      for (final step in steps) {
        if (step.isFinal ||
            step.options.any((option) => finishing.contains(option.next))) {
          finishing.add(step.id);
        }
      }
    }
    return finishing.length == steps.length;
  }
}

/// Lit une liste entière, ou `null` si elle ou l'un de ses éléments est invalide.
List<T>? _readAll<T extends Object>(Object? json, T? Function(Object?) read) {
  if (json is! List<Object?>) return null;
  final items = json.map(read).nonNulls.toList(growable: false);
  return items.length == json.length ? List.unmodifiable(items) : null;
}
