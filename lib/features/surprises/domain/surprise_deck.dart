import 'dart:math';

import 'surprise.dart';

/// Tire les surprises au hasard, sans répétition tant que tout n'est pas passé.
final class SurpriseDeck {
  /// Reprend un tour en cours : [seen] vient de [SurpriseDeck.seen].
  SurpriseDeck(
    Iterable<Surprise> surprises, {
    Iterable<String> seen = const [],
    Random? random,
  }) : _surprises = {for (final surprise in surprises) surprise.id: surprise},
       _random = random ?? Random() {
    _seen.addAll(seen.where(_surprises.containsKey));
  }

  final Map<String, Surprise> _surprises;
  final Random _random;
  final Set<String> _seen = {};

  /// Identifiants déjà vus pendant ce tour, du plus ancien au plus récent.
  List<String> get seen => List.unmodifiable(_seen);

  /// La dernière surprise tirée, ou `null` avant le premier tirage.
  Surprise? get last => _surprises[_seen.lastOrNull];

  /// Tire une surprise et la marque comme vue, ou `null` s'il n'y en a aucune.
  Surprise? draw() {
    var candidates = _unseen;
    if (candidates.isEmpty) {
      final last = _seen.lastOrNull;
      _seen.clear();
      candidates = _unseen;
      if (candidates.length > 1) candidates.remove(last);
    }
    if (candidates.isEmpty) return null;
    final id = candidates[_random.nextInt(candidates.length)];
    _seen.add(id);
    return _surprises[id];
  }

  /// Retire du tirage une surprise impossible à montrer.
  void discard(Surprise surprise) {
    _surprises.remove(surprise.id);
    _seen.remove(surprise.id);
  }

  List<String> get _unseen => [
    for (final id in _surprises.keys)
      if (!_seen.contains(id)) id,
  ];
}
