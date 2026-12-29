import 'package:flutter/painting.dart';

/// Les couleurs de l'app : un velours sombre, du noir aubergine au violet.
///
/// Les tons de touches sont proches les uns des autres. La hiérarchie se lit à
/// la fois par le ton de la touche et par la couleur de ce qui est écrit dessus.
abstract final class Velvet {
  /// Le fond, identique à celui de l'écran de lancement Android.
  static const night = Color(0xFF150D19);

  /// Les surfaces posées sur le fond : historique, menus.
  static const panel = Color(0xFF1C1322);

  /// Les touches de fonction.
  static const dusk = Color(0xFF261B2D);

  /// Les touches de chiffres.
  static const plum = Color(0xFF32253A);

  /// Les mêmes, un peu plus sombres pour faire ressortir leur liseré.
  static const duskDeep = Color(0xFF21172A);
  static const plumDeep = Color(0xFF2B1F35);

  /// Le liseré des touches, et celui de la touche cœur.
  static const edge = Color(0xFF8350C8);
  static const roseEdge = Color(0xFFC0607C);

  /// Les touches d'opérateurs.
  static const iris = Color(0xFF402E55);

  /// La touche « = ».
  static const violet = Color(0xFF794CB8);

  /// La touche cœur.
  static const rosewood = Color(0xFF41232F);

  /// Le fond des surprises, du centre vers les bords.
  static const wine = Color(0xFF4A2737);
  static const wineEdge = Color(0xFF22121D);

  /// L'ombre portée d'une photo.
  static const shade = Color(0x73100810);

  /// Les réponses du mini-jeu.
  static const mauve = Color(0xFF6A4052);

  /// Le texte principal.
  static const ink = Color(0xFFF3EEF6);

  /// Le texte secondaire.
  static const mist = Color(0xFFB1A3BA);

  /// Les opérateurs et ce qui est actif.
  static const lilac = Color(0xFFD3B6EF);

  /// Le cœur.
  static const rose = Color(0xFFD994A3);

  /// Les erreurs.
  static const peach = Color(0xFFEDAD90);

  /// Les barres du système, qui laissent voir le fond.
  static const clear = Color(0x00000000);

  static const fontFamily = 'Nunito';

  /// Un texte de l'interface.
  static TextStyle text(
    double size, {
    Color color = ink,
    FontWeight weight = FontWeight.w500,
    double? height,
  }) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}
