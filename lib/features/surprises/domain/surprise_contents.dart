import '../../calculator/domain/calc_error.dart';
import '../../calculator/domain/decimal.dart';
import 'game.dart';
import 'surprise.dart';

/// Contenus de l'app, où les messages secrets restent à l'écart du tirage.
final class SurpriseContents {
  SurpriseContents({
    Iterable<MessageSurprise> messages = const [],
    Iterable<PictureSurprise> pictures = const [],
    Game? game,
  }) : drawable = List.unmodifiable([
         ...messages.where((message) => message.when == null),
         ...pictures,
         if (game != null) GameSurprise(game),
       ]),
       secrets = List.unmodifiable(
         messages.where((message) => message.when != null),
       );

  /// Surprises que la touche cœur peut tirer.
  final List<Surprise> drawable;

  /// Messages révélés par le résultat d'un calcul.
  final List<MessageSurprise> secrets;

  /// Premier message secret associé à [result], ou `null`.
  MessageSurprise? secretFor(Decimal result) {
    try {
      final rounded = result.round(MessageSurprise.comparedDigits);
      return secrets.where((secret) => secret.when == rounded).firstOrNull;
    } on CalcError {
      return null;
    }
  }
}
