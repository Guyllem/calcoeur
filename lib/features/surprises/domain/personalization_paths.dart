/// Emplacements des contenus personnalisables dans les assets.
abstract final class PersonalizationPaths {
  static const _root = 'assets/personalization';

  static const audio = '$_root/audio/';
  static const gifs = '$_root/gifs/';
  static const images = '$_root/images/';

  /// Une lettre accentuée, écrite d'un bloc ou suivie de ses accents.
  static final _accented = RegExp(
    r'\P{M}\p{M}+|[\u00C0-\u024F\u1E00-\u1EFF]',
    unicode: true,
  );

  /// Un nom de son sans majuscules et avec ses accents neutralisés, pour le
  /// comparer à un autre : un Mac n'écrit pas les accents comme un clavier.
  static String comparable(String name) =>
      name.replaceAll(_accented, '?').toLowerCase();

  /// Fichier de contenu personnel, par exemple `messages` pour `messages.json`.
  static String personal(String name) => '$_root/$name.json';

  /// Exemple suivi par git, qui sert de contenu par défaut.
  static String example(String name) => '$_root/$name.example.json';
}
