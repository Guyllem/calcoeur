import 'package:flutter/widgets.dart';

import '../../../../core/theme/velvet.dart';
import '../../../../core/widgets/velvet_key.dart';
import '../../domain/expression_speech.dart';
import '../../domain/token.dart';
import '../calculator_controller.dart';
import '../math/math_symbols.dart';
import 'key_label.dart';
import 'keypad.dart';

/// Le clavier scientifique : les fonctions les plus courantes en bas, près des
/// chiffres, et la mémoire en haut, près de l'affichage.
class ScientificPanel extends StatefulWidget {
  const ScientificPanel({super.key, required this.controller});

  final CalculatorController controller;

  @override
  State<ScientificPanel> createState() => _ScientificPanelState();
}

class _ScientificPanelState extends State<ScientificPanel> {
  static const _radius = 16.0;
  static const _margin = EdgeInsets.all(3);
  static const _size = 18.0;
  static const _radicalSize = 22.0;

  static const _trigonometry = [
    (
      MathFunction.sin,
      MathFunction.asin,
      MathFunction.sinh,
      MathFunction.asinh,
    ),
    (
      MathFunction.cos,
      MathFunction.acos,
      MathFunction.cosh,
      MathFunction.acosh,
    ),
    (
      MathFunction.tan,
      MathFunction.atan,
      MathFunction.tanh,
      MathFunction.atanh,
    ),
  ];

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

  Widget _token(
    Token token,
    String label,
    String semanticLabel, {
    String? superscript,
  }) => _key(
    KeyLabel(label, superscript: superscript, size: _size),
    semanticLabel,
    () => _controller.press(token),
  );

  Widget _radical(Token token, String semanticLabel, {String? index}) => _key(
    RadicalLabel(index: index, size: _radicalSize),
    semanticLabel,
    () => _controller.press(token),
  );

  Widget _function(MathFunction function) {
    final (name, isInverse) = MathSymbols.functions[function]!;
    return _token(
      function,
      name,
      speakFunction(function),
      superscript: isInverse ? '−1' : null,
    );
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

  @override
  Widget build(BuildContext context) => KeyGrid([
    [
      _whenAvailable(
        _controller.memory,
        'MC',
        'Vider la mémoire',
        _controller.clearMemory,
      ),
      _whenAvailable(
        _controller.memory,
        'MR',
        'Rappeler la mémoire',
        _controller.recallMemory,
      ),
      _key(
        const KeyLabel('M+', size: _size),
        'Ajouter à la mémoire',
        _controller.addToMemory,
      ),
      _key(
        const KeyLabel('M−', size: _size),
        'Retirer de la mémoire',
        _controller.subtractFromMemory,
      ),
      _whenAvailable(
        _controller.lastAnswer,
        'Ans',
        'Dernier résultat',
        _controller.insertAnswer,
      ),
      _token(Punctuation.exponent, 'EXP', 'Fois 10 puissance'),
    ],
    [
      _token(Postfix.factorial, 'n!', 'Factorielle'),
      _token(Operator.combinations, 'nCr', 'Combinaisons'),
      _token(Operator.permutations, 'nPr', 'Arrangements'),
      _token(MathFunction.abs, '|x|', 'Valeur absolue'),
      _token(Postfix.inverse, '1/x', 'Inverse'),
      _token(Constant.e, 'e', 'Constante e'),
    ],
    [
      _isInverse
          ? _token(Prefix.exponential, 'e', 'Exponentielle', superscript: 'x')
          : _function(MathFunction.ln),
      _isInverse
          ? _token(Prefix.powerOfTen, '10', '10 puissance', superscript: 'x')
          : _function(MathFunction.log),
      _token(Postfix.square, 'x', 'Au carré', superscript: '2'),
      _radical(Operator.nthRoot, 'Racine n-ième', index: 'n'),
      _radical(Prefix.cubeRoot, 'Racine cubique', index: '3'),
      _token(Constant.pi, 'π', 'Pi'),
    ],
    [
      _toggle(
        'inv',
        'Fonctions inverses',
        _isInverse,
        () => setState(() => _isInverse = !_isInverse),
      ),
      _toggle(
        'hyp',
        'Fonctions hyperboliques',
        _isHyperbolic,
        () => setState(() => _isHyperbolic = !_isHyperbolic),
      ),
      for (final (circular, inverse, hyperbolic, both) in _trigonometry)
        _function(switch ((_isInverse, _isHyperbolic)) {
          (false, false) => circular,
          (true, false) => inverse,
          (false, true) => hyperbolic,
          (true, true) => both,
        }),
      _radical(Prefix.squareRoot, 'Racine carrée'),
    ],
  ]);
}
