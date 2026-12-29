import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Racine des contenus dans les assets.
const root = 'assets/personalization';

/// Une grille scientifique réduite, comme peut la décrire `calculator.json`.
const compactKeys = [
  ['sin', 'cos', 'tan', 'pi', 'deg'],
  ['ln', 'log', 'e', 'n!', '|x|'],
  ['x2', 'sqrt', 'nroot', '1/x', 'x10n'],
];

/// Bundle en mémoire qui publie son manifeste et compte les lectures.
class FakeAssetBundle extends CachingAssetBundle {
  FakeAssetBundle(
    this.files, {
    this.withManifest = true,
    this.delay = Duration.zero,
  });

  /// Contenu de chaque fichier, texte ou octets.
  final Map<String, Object> files;

  final bool withManifest;

  /// Le temps que prend chaque lecture.
  final Duration delay;

  /// Clés lues, manifeste compris.
  final List<String> reads = [];

  @override
  Future<ByteData> load(String key) async {
    reads.add(key);
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (key == 'AssetManifest.bin' && withManifest) {
      return const StandardMessageCodec().encodeMessage({
        for (final path in files.keys)
          path: [
            {'asset': path},
          ],
      })!;
    }
    return switch (files[key]) {
      final String text => ByteData.sublistView(utf8.encode(text)),
      final Uint8List bytes => ByteData.sublistView(bytes),
      _ => throw FlutterError('Asset absent : $key'),
    };
  }
}

/// Préférences gardées en mémoire, comme sur le téléphone entre deux
/// lancements. Elles échouent sur demande.
class FakePreferences extends Fake implements SharedPreferencesAsync {
  FakePreferences({this.broken = false, this.delay = Duration.zero});

  final bool broken;

  /// Le temps que prend la lecture d'un texte.
  final Duration delay;
  final Map<String, Object> values = {};

  @override
  Future<String?> getString(String key) async {
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    return _read(key) as String?;
  }

  @override
  Future<List<String>?> getStringList(String key) async =>
      _read(key) as List<String>?;

  @override
  Future<void> setString(String key, String value) async => _write(key, value);

  @override
  Future<void> setStringList(String key, List<String> value) async =>
      _write(key, [...value]);

  @override
  Future<void> remove(String key) async => _write(key, null);

  Object? _read(String key) {
    if (broken) throw PlatformException(code: 'stockage illisible');
    return values[key];
  }

  void _write(String key, Object? value) {
    if (broken) throw PlatformException(code: 'stockage plein');
    value == null ? values.remove(key) : values[key] = value;
  }
}
