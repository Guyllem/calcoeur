/// Emplacements des contenus personnalisables dans les assets.
abstract final class PersonalizationPaths {
  static const _root = 'assets/personalization';

  static const audio = '$_root/audio/';
  static const gifs = '$_root/gifs/';
  static const images = '$_root/images/';

  /// Fichier de contenu personnel, par exemple `messages` pour `messages.json`.
  static String personal(String name) => '$_root/$name.json';

  /// Exemple suivi par git, qui sert de contenu par défaut.
  static String example(String name) => '$_root/$name.example.json';
}
