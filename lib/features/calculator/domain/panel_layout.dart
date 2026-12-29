/// Une touche du volet scientifique, nommée par [id] dans `calculator.json`.
///
/// `android/buildSrc` vérifie les mêmes noms à la construction.
enum PanelKey {
  memoryClear('MC'),
  memoryRecall('MR'),
  memoryAdd('M+'),
  memorySubtract('M-'),
  answer('Ans'),
  exponent('x10n'),
  factorial('n!'),
  combinations('nCr'),
  permutations('nPr'),
  absolute('|x|'),
  inverse('1/x'),
  e('e'),
  ln('ln'),
  log('log'),
  square('x2'),
  nthRoot('nroot'),
  cubeRoot('cbrt'),
  pi('pi'),
  inverseFunctions('inv'),
  hyperbolicFunctions('hyp'),
  sin('sin'),
  cos('cos'),
  tan('tan'),
  squareRoot('sqrt'),
  angleUnit('deg');

  const PanelKey(this.id);

  final String id;
}

/// Les touches du volet scientifique, rangée par rangée, de haut en bas.
final class PanelLayout {
  const PanelLayout(this.rows);

  /// Le volet complet, celui de l'app sans personnalisation : les fonctions les
  /// plus courantes en bas, près des chiffres, et la mémoire en haut, près de
  /// l'affichage.
  static const standard = PanelLayout([
    [
      PanelKey.memoryClear,
      PanelKey.memoryRecall,
      PanelKey.memoryAdd,
      PanelKey.memorySubtract,
      PanelKey.answer,
      PanelKey.exponent,
    ],
    [
      PanelKey.factorial,
      PanelKey.combinations,
      PanelKey.permutations,
      PanelKey.absolute,
      PanelKey.inverse,
      PanelKey.e,
    ],
    [
      PanelKey.ln,
      PanelKey.log,
      PanelKey.square,
      PanelKey.nthRoot,
      PanelKey.cubeRoot,
      PanelKey.pi,
    ],
    [
      PanelKey.inverseFunctions,
      PanelKey.hyperbolicFunctions,
      PanelKey.sin,
      PanelKey.cos,
      PanelKey.tan,
      PanelKey.squareRoot,
    ],
  ]);

  static const _maxRows = 4;
  static const _maxKeys = 6;
  static final _keysById = {for (final key in PanelKey.values) key.id: key};

  final List<List<PanelKey>> rows;

  /// Lit les rangées de `calculator.json`, ou rend `null` si l'une d'elles est
  /// inutilisable : une grille à trous serait pire que la grille complète.
  static PanelLayout? fromJson(Object? json) {
    if (json is! List || json.isEmpty || json.length > _maxRows) return null;
    final used = <PanelKey>{};
    final rows = <List<PanelKey>>[];
    for (final row in json) {
      if (row is! List || row.isEmpty || row.length > _maxKeys) return null;
      final keys = <PanelKey>[];
      for (final id in row) {
        final key = id is String ? _keysById[id.trim()] : null;
        if (key == null || !used.add(key)) return null;
        keys.add(key);
      }
      rows.add(keys);
    }
    return PanelLayout(rows);
  }

  bool has(PanelKey key) => rows.any((row) => row.contains(key));

  /// Vrai si le volet peut remplir, lire ou vider la mémoire.
  bool get hasMemory => const [
    PanelKey.memoryClear,
    PanelKey.memoryRecall,
    PanelKey.memoryAdd,
    PanelKey.memorySubtract,
  ].any(has);

  /// Vrai si le volet calcule sur des angles sans permettre d'en changer l'unité.
  bool get needsAngleButton =>
      !has(PanelKey.angleUnit) &&
      const [PanelKey.sin, PanelKey.cos, PanelKey.tan].any(has);
}
