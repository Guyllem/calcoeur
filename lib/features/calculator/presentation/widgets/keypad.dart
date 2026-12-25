import 'package:flutter/widgets.dart';

import '../../../../core/theme/velvet.dart';
import '../../../../core/widgets/stroke_icon.dart';
import '../../../../core/widgets/velvet_key.dart';
import '../../domain/token.dart';
import '../calculator_controller.dart';
import 'key_label.dart';

/// Une grille de touches de même taille, qui occupe toute la place donnée.
class KeyGrid extends StatelessWidget {
  const KeyGrid(this.rows, {super.key});

  final List<List<Widget>> rows;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final row in rows)
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [for (final key in row) Expanded(child: key)],
          ),
        ),
    ],
  );
}

/// Le clavier principal : chiffres, opérateurs, et la touche cœur.
class Keypad extends StatelessWidget {
  const Keypad({
    super.key,
    required this.controller,
    required this.isPanelOpen,
    required this.onTogglePanel,
    required this.heart,
  });

  static const _digitSize = 32.0;
  static const _operatorSize = 36.0;
  static const _functionSize = 23.0;

  final CalculatorController controller;
  final bool isPanelOpen;
  final VoidCallback onTogglePanel;

  /// La touche cœur, fournie par les surprises.
  final Widget heart;

  VelvetKey _key(
    Token token,
    String label,
    String semanticLabel, {
    KeyTone tone = KeyTone.function,
    double size = _functionSize,
    Color color = Velvet.ink,
    String? superscript,
    bool isSign = false,
  }) => VelvetKey(
    label: KeyLabel(
      label,
      superscript: superscript,
      size: size,
      color: color,
      isSign: isSign,
    ),
    tone: tone,
    semanticLabel: semanticLabel,
    onPressed: () => controller.press(token),
    onCancel: controller.cancelPress,
  );

  VelvetKey _digit(int digit) => _key(
    DigitToken(digit),
    '$digit',
    '$digit',
    tone: KeyTone.digit,
    size: _digitSize,
  );

  VelvetKey _operator(Operator operator, String label, String semanticLabel) =>
      _key(
        operator,
        label,
        semanticLabel,
        tone: KeyTone.operator,
        size: _operatorSize,
        color: Velvet.lilac,
        isSign: true,
      );

  @override
  Widget build(BuildContext context) => KeyGrid([
    [
      VelvetKey(
        label: KeyLabel(
          'fx',
          size: _functionSize,
          color: isPanelOpen ? Velvet.night : Velvet.lilac,
        ),
        tone: isPanelOpen ? KeyTone.active : KeyTone.function,
        semanticLabel: 'Fonctions scientifiques',
        toggled: isPanelOpen,
        onPressed: onTogglePanel,
        onCancel: onTogglePanel,
      ),
      _key(Punctuation.open, '(', 'Ouvrir la parenthèse', isSign: true),
      _key(Punctuation.close, ')', 'Fermer la parenthèse', isSign: true),
      VelvetKey(
        label: const StrokeIcon(StrokeGlyph.backspace, size: 27),
        tone: KeyTone.function,
        semanticLabel: 'Effacer',
        onPressed: controller.erase,
        onCancel: controller.cancelPress,
        onHold: () {
          if (!controller.canKeepErasing) return false;
          controller.erase();
          return true;
        },
      ),
    ],
    [
      VelvetKey(
        label: const KeyLabel('AC', size: _functionSize),
        tone: KeyTone.function,
        semanticLabel: 'Tout effacer',
        onPressed: controller.clear,
        onCancel: controller.cancelPress,
      ),
      _key(Postfix.percent, '%', 'Pour cent'),
      _key(Operator.power, 'x', 'Puissance', superscript: 'y'),
      _operator(Operator.divide, '÷', 'Divisé par'),
    ],
    [
      for (final digit in [7, 8, 9]) _digit(digit),
      _operator(Operator.times, '×', 'Fois'),
    ],
    [
      for (final digit in [4, 5, 6]) _digit(digit),
      _operator(Operator.minus, '−', 'Moins'),
    ],
    [
      for (final digit in [1, 2, 3]) _digit(digit),
      _operator(Operator.plus, '+', 'Plus'),
    ],
    [
      _digit(0),
      _key(
        Punctuation.comma,
        ',',
        'Virgule',
        tone: KeyTone.digit,
        size: _digitSize,
      ),
      heart,
      VelvetKey(
        label: const KeyLabel('=', size: _operatorSize, isSign: true),
        tone: KeyTone.equals,
        semanticLabel: 'Égal',
        onPressed: controller.evaluate,
        onCancel: controller.cancelPress,
      ),
    ],
  ]);
}
