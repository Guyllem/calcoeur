import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/personalization/personal_json.dart';
import '../../../core/personalization/personalization_paths.dart';
import '../../../core/storage/device_storage.dart';
import '../domain/game.dart';
import '../domain/surprise.dart';
import '../domain/surprise_contents.dart';

/// Charge les contenus embarqués et retient les surprises déjà vues.
///
/// Aucune méthode ne lève d'exception : un contenu ou un stockage défectueux ne
/// doit jamais gêner la calculatrice.
final class SurpriseRepository {
  SurpriseRepository({AssetBundle? bundle, SharedPreferencesAsync? preferences})
    : _bundle = bundle ?? rootBundle,
      _storage = DeviceStorage(preferences);

  static const _seenKey = 'surprises.seen';

  final AssetBundle _bundle;
  final DeviceStorage _storage;

  /// Lit les messages, les images et le jeu, exemples compris.
  Future<SurpriseContents> loadContents() async {
    final assets = await _listAssets();
    final (messages, game) = await (
      loadPersonalJson<List<Object?>>(_bundle, 'messages', among: assets),
      loadPersonalJson<Map<String, Object?>>(_bundle, 'game', among: assets),
    ).wait;
    final sounds = {
      for (final asset in assets)
        if (asset.startsWith(PersonalizationPaths.audio))
          PersonalizationPaths.comparable(asset): asset,
    };
    String? findAudio(String name) {
      final path = '${PersonalizationPaths.audio}$name';
      return assets.contains(path)
          ? path
          : sounds[PersonalizationPaths.comparable(path)];
    }

    return SurpriseContents(
      messages: [
        for (final json in messages ?? const <Object?>[])
          ?MessageSurprise.fromJson(json, findAudio: findAudio),
      ],
      pictures: PictureSurprise.among(assets),
      game: game == null ? null : Game.fromJson(game),
    );
  }

  /// Identifiants déjà vus, du plus ancien au plus récent.
  Future<List<String>> loadSeen() async =>
      await _storage.readTexts(_seenKey) ?? const [];

  Future<void> saveSeen(List<String> ids) => _storage.writeTexts(_seenKey, ids);

  Future<Set<String>> _listAssets() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(_bundle);
      return manifest.listAssets().toSet();
    } catch (_) {
      return const {};
    }
  }
}
