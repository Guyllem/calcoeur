import '../../../core/theme/key_style.dart';
import 'panel_layout.dart';

/// Ce que `calculator.json` choisit : le style des touches et le contenu du
/// volet scientifique.
final class CalculatorSetup {
  const CalculatorSetup({
    this.style = KeyStyle.velvet,
    this.panel = PanelLayout.standard,
  });

  /// Lit chaque champ à part : l'un, absent ou inutilisable, garde sa valeur par
  /// défaut sans gêner l'autre.
  factory CalculatorSetup.fromJson(Map<String, Object?> json) {
    final style = json['style'];
    return CalculatorSetup(
      style: style is String
          ? KeyStyle.values.asNameMap()[style.trim()] ?? KeyStyle.velvet
          : KeyStyle.velvet,
      panel: PanelLayout.fromJson(json['keys']) ?? PanelLayout.standard,
    );
  }

  final KeyStyle style;
  final PanelLayout panel;
}
