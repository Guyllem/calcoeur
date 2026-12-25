/// Emplacements des contenus personnalisables dans les assets.
abstract final class PersonalizationPaths {
  static const _root = 'assets/personalization';

  static const audio = '$_root/audio/';
  static const gifs = '$_root/gifs/';
  static const images = '$_root/images/';

  static const _accented = 'àáâãäåçèéêëìíîïñòóôõöùúûüýÿ';
  static const _plain = 'aaaaaaceeeeiiiinooooouuuuyy';
  static final _accent = RegExp('[\u0300-\u036f]');

  /// Un nom de son sans majuscules ni accents, pour le comparer à un autre : un
  /// Mac n'écrit pas les accents comme un clavier.
  static String comparable(String name) => [
    for (final letter in name.toLowerCase().replaceAll(_accent, '').split(''))
      _accented.contains(letter) ? _plain[_accented.indexOf(letter)] : letter,
  ].join();

  /// Fichier de contenu personnel, par exemple `messages` pour `messages.json`.
  static String personal(String name) => '$_root/$name.json';

  /// Exemple suivi par git, qui sert de contenu par défaut.
  static String example(String name) => '$_root/$name.example.json';
}
