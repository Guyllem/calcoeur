/// Raison pour laquelle un calcul n'a pas de résultat, lancée telle quelle.
enum CalcError implements Exception {
  /// Division par zéro.
  divisionByZero,

  /// Fonction appelée hors de son domaine de définition.
  outOfDomain,

  /// Résultat trop grand pour être représenté.
  tooLarge,

  /// Expression inachevée.
  incomplete,
}
