import 'package:flutter/widgets.dart';

import '../../../../core/theme/velvet.dart';
import '../../../../core/widgets/velvet_key.dart';
import '../../domain/expression_speech.dart';
import '../../domain/panel_layout.dart';
import '../../domain/token.dart';
import '../calculator_controller.dart';
import '../math/math_symbols.dart';
import 'key_label.dart';
import 'keypad.dart';

/// Le clavier scientifique, dont [layout] choisit les touches.
class ScientificPanel extends StatefulWidget {
  const ScientificPanel({
    super.key,
    required this.controller,
    required this.layout,
  });

  final CalculatorController controller;
  final PanelLayout layout;

  @override
  State<ScientificPanel> createState() => _ScientificPanelState();
}

class _ScientificPanelState extends State<ScientificPanel> {
  static const _radius = 16.0;
  static const _margin = EdgeInsets.all(3);
  static const _size = 18.0;
  static const _radicalSize = 22.0;

  bool _isInverse = false;
  bool _isHyperbolic = false;

  CalculatorController get _controller => widget.controller;

  Widget _key(
    Widget label,
    String semanticLabel,
    VoidCallback onPressed, {
    bool enabled = true,
  }) => VelvetKey(
    label: label,
    tone: KeyTone.function,
    semanticLabel: semanticLabel,
    onPressed: onPressed,
    onCancel: _controller.cancelPress,
    enabled: enabled,
    radius: _radius,
    margin: _margin,
  );

  Widget _token(Token token, String label, {String? superscript}) => _key(
    KeyLabel(label, superscript: superscript, size: _size),
    speakToken(token),
    () => _controller.press(token),
  );

  Widget _radical(Token token, {String? index}) => _key(
    RadicalLabel(index: index, size: _radicalSize),
    speakToken(token),
    () => _controller.press(token),
  );

  Widget _function(MathFunction function) {
    final (name, isInverse) = MathSymbols.function(function);
    return _token(function, name, superscript: isInverse ? '−1' : null);
  }

  Widget _toggle(
    String label,
    String semanticLabel,
    bool isOn,
    VoidCallback onPressed,
  ) => VelvetKey(
    label: KeyLabel(
      label,
      size: _size,
      color: isOn ? Velvet.night : Velvet.lilac,
    ),
    tone: isOn ? KeyTone.active : KeyTone.function,
    semanticLabel: semanticLabel,
    toggled: isOn,
    onPressed: onPressed,
    onCancel: onPressed,
    radius: _radius,
    margin: _margin,
  );

  /// Une touche qui n'agit que si [value] existe : mémoire ou dernier résultat.
  Widget _whenAvailable(
    ValueNotifier<Object?> value,
    String label,
    String semanticLabel,
    VoidCallback onPressed,
  ) => ValueListenableBuilder(
    valueListenable: value,
    builder: (context, available, _) => _key(
      KeyLabel(label, size: _size),
      semanticLabel,
      onPressed,
      enabled: available != null,
    ),
  );

  /// La variante d'une fonction d'angle que choisissent « inv » et « hyp ».
  Widget _trigonometric(
    MathFunction circular,
    MathFunction inverse,
    MathFunction hyperbolic,
    MathFunction both,
  ) => _function(switch ((_isInverse, _isHyperbolic)) {
    (false, false) => circular,
    (true, false) => inverse,
    (false, true) => hyperbolic,
    (true, true) => both,
  });

  /// L'unité d'angle. La touche agit au relâchement, car changer d'unité ne se
  /// défait pas comme un appui.
  Widget _angleUnit() => ValueListenableBuilder(
    valueListenable: _controller.angleUnit,
    builder: (context, unit, _) => VelvetKey(
      label: KeyLabel(unit.symbol, size: _size, color: Velvet.lilac),
      tone: KeyTone.function,
      semanticLabel: speakAngleSwitch(unit),
      onPressed: _controller.toggleAngleUnit,
      actsOnRelease: true,
      radius: _radius,
      margin: _margin,
    ),
  );

  Widget _panelKey(PanelKey key) => switch (key) {
    PanelKey.memoryClear => _whenAvailable(
      _controller.memory,
      'MC',
      'Vider la mémoire',
      _controller.clearMemory,
    ),
    PanelKey.memoryRecall => _whenAvailable(
      _controller.memory,
      'MR',
      'Rappeler la mémoire',
      _controller.recallMemory,
    ),
    PanelKey.memoryAdd => _key(
      const KeyLabel('M+', size: _size),
      'Ajouter à la mémoire',
      _controller.addToMemory,
    ),
    PanelKey.memorySubtract => _key(
      const KeyLabel('M−', size: _size),
      'Retirer de la mémoire',
      _controller.subtractFromMemory,
    ),
    PanelKey.answer => _whenAvailable(
      _controller.lastAnswer,
      'Ans',
      'Dernier résultat',
      _controller.insertAnswer,
    ),
    PanelKey.exponent => _token(Punctuation.exponent, '×10', superscript: 'n'),
    PanelKey.factorial => _token(Postfix.factorial, 'n!'),
    PanelKey.combinations => _token(Operator.combinations, 'nCr'),
    PanelKey.permutations => _token(Operator.permutations, 'nPr'),
    PanelKey.absolute => _token(MathFunction.abs, '|x|'),
    PanelKey.inverse => _token(Postfix.inverse, '1/x'),
    PanelKey.e => _token(Constant.e, 'e'),
    PanelKey.ln =>
      _isInverse
          ? _token(Prefix.exponential, 'e', superscript: 'x')
          : _function(MathFunction.ln),
    PanelKey.log =>
      _isInverse
          ? _token(Prefix.powerOfTen, '10', superscript: 'x')
          : _function(MathFunction.log),
    PanelKey.square => _token(Postfix.square, 'x', superscript: '2'),
    PanelKey.nthRoot => _radical(Operator.nthRoot, index: 'n'),
    PanelKey.cubeRoot => _radical(Prefix.cubeRoot, index: '3'),
    PanelKey.pi => _token(Constant.pi, 'π'),
    PanelKey.inverseFunctions => _toggle(
      'inv',
      'Fonctions inverses',
      _isInverse,
      () => setState(() => _isInverse = !_isInverse),
    ),
    PanelKey.hyperbolicFunctions => _toggle(
      'hyp',
      'Fonctions hyperboliques',
      _isHyperbolic,
      () => setState(() => _isHyperbolic = !_isHyperbolic),
    ),
    PanelKey.sin => _trigonometric(
      MathFunction.sin,
      MathFunction.asin,
      MathFunction.sinh,
      MathFunction.asinh,
    ),
    PanelKey.cos => _trigonometric(
      MathFunction.cos,
      MathFunction.acos,
      MathFunction.cosh,
      MathFunction.acosh,
    ),
    PanelKey.tan => _trigonometric(
      MathFunction.tan,
      MathFunction.atan,
      MathFunction.tanh,
      MathFunction.atanh,
    ),
    PanelKey.squareRoot => _radical(Prefix.squareRoot),
    PanelKey.angleUnit => _angleUnit(),
  };

  @override
  Widget build(BuildContext context) => KeyGrid([
    for (final row in widget.layout.rows)
      [for (final key in row) _panelKey(key)],
  ]);
}
