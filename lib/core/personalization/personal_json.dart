import 'dart:convert';

import 'package:flutter/services.dart';

import 'personalization_paths.dart';

/// Contenu du fichier personnel [name] ou, s'il est absent ou invalide, de son
/// exemple. Rend `null` si aucun des deux n'est lisible, sans jamais lever
/// d'exception.
///
/// Seuls les fichiers de [among] sont lus, ou les deux si elle est `null`.
Future<T?> loadPersonalJson<T extends Object>(
  AssetBundle bundle,
  String name, {
  Set<String>? among,
}) async {
  for (final path in [
    PersonalizationPaths.personal(name),
    PersonalizationPaths.example(name),
  ]) {
    if (among != null && !among.contains(path)) continue;
    try {
      final json = jsonDecode(await bundle.loadString(path, cache: false));
      if (json is T) return json;
    } catch (_) {
      continue;
    }
  }
  return null;
}
