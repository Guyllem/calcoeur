/// Unité des angles pour les fonctions trigonométriques.
enum AngleUnit {
  degrees('Deg'),
  radians('Rad');

  const AngleUnit(this.symbol);

  /// Ce qui s'écrit sur la touche ou le bouton qui en change.
  final String symbol;
}
