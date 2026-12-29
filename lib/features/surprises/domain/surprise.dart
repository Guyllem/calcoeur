import '../../../core/numbers/calc_error.dart';
import '../../../core/numbers/decimal.dart';
import '../../../core/personalization/personalization_paths.dart';
import 'game.dart';
import 'json_fields.dart';

/// Ce que la touche cœur peut offrir.
sealed class Surprise {
  const Surprise();

  /// Identifiant stable d'un lancement et d'une version à l'autre.
  String get id;
}

/// Petit mot, avec un son facultatif.
final class MessageSurprise extends Surprise {
  const MessageSurprise({required this.text, this.audio, this.when});

  /// Nombre de chiffres significatifs comparés entre [when] et un résultat.
  static const comparedDigits = 12;

  final String text;

  /// Chemin complet du son dans les assets.
  final String? audio;

  /// Résultat de calcul qui révèle ce message, `null` s'il n'est pas secret.
  final Decimal? when;

  @override
  String get id => ['message', text, ?audio].join(':');

  /// Lit une entrée de `messages.json`, ou `null` si elle est inexploitable.
  ///
  /// [findAudio] donne le chemin d'un son à partir de son nom de fichier. Un
  /// `when` illisible écarte le message, qui sinon sortirait au tirage.
  static MessageSurprise? fromJson(
    Object? json, {
    required String? Function(String name) findAudio,
  }) {
    if (json is! Map<String, Object?>) return null;
    final text = readText(json['text']);
    if (text == null) return null;
    final when = _readNumber(json['when']);
    if (json['when'] != null && when == null) return null;
    final audio = readText(json['audio']);
    return MessageSurprise(
      text: text,
      audio: audio == null ? null : findAudio(audio),
      when: when,
    );
  }

  /// Accepte un nombre ou un texte, à la virgule ou au point.
  static Decimal? _readNumber(Object? json) {
    if (json is! String && json is! num) return null;
    final text = '$json'
        .replaceAll(RegExp(r'\s'), '')
        .replaceAll(',', '.')
        .replaceAll('−', '-');
    try {
      return Decimal.tryParse(text)?.round(comparedDigits);
    } on CalcError {
      return null;
    }
  }
}

/// Photo ou image animée.
final class PictureSurprise extends Surprise {
  const PictureSurprise({required this.asset, required this.animated});

  /// Formats décodés par Flutter ou, à défaut, par Android : HEIC et HEIF à
  /// partir d'Android 9, AVIF à partir d'Android 12.
  static const _imageFormats = {
    'jpg',
    'jpeg',
    'png',
    'webp',
    'gif',
    'bmp',
    'heic',
    'heif',
    'avif',
  };
  static const _animatedFormats = {'gif', 'webp'};

  /// Chemin complet de l'image dans les assets.
  final String asset;

  final bool animated;

  @override
  String get id => 'image:$asset';

  /// Images déposées dans `images/` et `gifs/`, triées par chemin.
  static List<PictureSurprise> among(Iterable<String> assets) =>
      assets.map(_fromAsset).nonNulls.toList()
        ..sort((a, b) => a.asset.compareTo(b.asset));

  static PictureSurprise? _fromAsset(String asset) {
    final name = asset.split('/').last;
    final extension = name.split('.').last.toLowerCase();
    final inGifs = asset.startsWith(PersonalizationPaths.gifs);
    final formats = inGifs
        ? _animatedFormats
        : asset.startsWith(PersonalizationPaths.images)
        ? _imageFormats
        : const <String>{};
    if (name.startsWith('.') || !formats.contains(extension)) return null;
    return PictureSurprise(
      asset: asset,
      animated: inGifs || extension == 'gif',
    );
  }
}

/// Mini-jeu.
final class GameSurprise extends Surprise {
  const GameSurprise(this.game);

  final Game game;

  @override
  String get id => 'jeu';
}
