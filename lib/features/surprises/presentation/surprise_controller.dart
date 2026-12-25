import 'dart:async';

import '../../calculator/domain/decimal.dart';
import '../data/surprise_repository.dart';
import '../domain/surprise.dart';
import '../domain/surprise_contents.dart';
import '../domain/surprise_deck.dart';

/// Tire les surprises et reconnaît les résultats qui cachent un message.
///
/// Les contenus arrivent après le premier affichage : la calculatrice ne les
/// attend jamais.
final class SurpriseController {
  SurpriseController(this._repository);

  final SurpriseRepository _repository;

  late final Future<SurpriseDeck> _deck = _load();
  SurpriseContents? _contents;

  /// Charge les contenus en avance, pour que la première surprise soit prête.
  Future<void> warmUp() => _deck;

  Future<SurpriseDeck> _load() async {
    final (contents, seen) = await (
      _repository.loadContents(),
      _repository.loadSeen(),
    ).wait;
    _contents = contents;
    return SurpriseDeck(contents.drawable, seen: seen);
  }

  /// Tire la surprise suivante, ou `null` s'il n'y en a aucune.
  Future<Surprise?> draw() async {
    final deck = await _deck;
    final surprise = deck.draw();
    unawaited(_repository.saveSeen(deck.seen));
    return surprise;
  }

  /// Reprend la dernière surprise tirée ou, à défaut, en tire une.
  Future<Surprise?> recall() async => (await _deck).last ?? await draw();

  /// Écarte [broken], impossible à montrer, et tire une autre surprise.
  Future<Surprise?> replace(Surprise broken) async {
    (await _deck).discard(broken);
    return draw();
  }

  /// Le message secret que cache [result], s'il y en a un.
  MessageSurprise? secretFor(Decimal? result) =>
      result == null ? null : _contents?.secretFor(result);
}
