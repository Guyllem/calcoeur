import 'package:flutter/material.dart';

import '../../../../core/theme/velvet.dart';
import '../../../../core/widgets/touch_shield.dart';
import '../../domain/angle_unit.dart';
import '../../domain/calculation.dart';
import '../../domain/expression_speech.dart';
import '../../domain/number_text.dart';
import '../calculator_controller.dart';
import '../math/math_layout.dart';
import '../math/math_line.dart';

/// Ouvre l'historique par-dessus la calculatrice.
Future<void> showHistory(
  BuildContext context,
  CalculatorController controller,
) async {
  final closed = showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Velvet.panel,
    barrierLabel: 'Fermer l’historique',
    constraints: const BoxConstraints(maxWidth: 480),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    builder: (context) => _HistorySheet(controller),
  );
  TouchShield.raise(context);
  await closed;
  if (context.mounted) TouchShield.raise(context);
}

class _HistorySheet extends StatelessWidget {
  const _HistorySheet(this.controller);

  static const _maxHeightShare = 0.72;
  static const _headerHeight = 48.0;

  /// Au-delà de ce nombre de lignes, la feuille prend toute sa hauteur.
  static const _shortLength = 7;

  final CalculatorController controller;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxHeight: MediaQuery.sizeOf(context).height * _maxHeightShare,
    ),
    child: ValueListenableBuilder(
      valueListenable: controller.history,
      builder: (context, history, _) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 20, 12, 8),
            child: OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(
                  height: _headerHeight,
                  child: Center(
                    widthFactor: 1,
                    child: Text(
                      'Historique',
                      style: Velvet.text(20, weight: FontWeight.w700),
                    ),
                  ),
                ),
                if (history.isNotEmpty)
                  _SheetButton(
                    'Tout effacer',
                    onPressed: controller.clearHistory,
                  ),
              ],
            ),
          ),
          Flexible(
            child: history.isEmpty
                ? _EmptyHistory(
                    onRestore: controller.canRestoreHistory
                        ? controller.restoreHistory
                        : null,
                  )
                : ListView.builder(
                    reverse: true,
                    shrinkWrap: history.length <= _shortLength,
                    padding: EdgeInsets.only(
                      bottom: MediaQuery.paddingOf(context).bottom + 16,
                    ),
                    itemCount: history.length,
                    itemBuilder: (context, index) => _HistoryLine(
                      history[index],
                      onTap: () {
                        controller.reuse(history[index]);
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
          ),
        ],
      ),
    ),
  );
}

class _SheetButton extends StatelessWidget {
  const _SheetButton(this.label, {required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () {
      TouchShield.raise(context);
      onPressed();
    },
    style: TextButton.styleFrom(
      foregroundColor: Velvet.lilac,
      minimumSize: const Size(48, 48),
      textStyle: Velvet.text(16, weight: FontWeight.w600),
    ),
    child: Text(label),
  );
}

class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory({this.onRestore});

  final VoidCallback? onRestore;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(32, 24, 32, 56),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          Text(
            onRestore == null
                ? 'Tes calculs se rangeront ici.'
                : 'Historique effacé.',
            textAlign: TextAlign.center,
            style: Velvet.text(17, color: Velvet.mist),
          ),
          if (onRestore != null) _SheetButton('Annuler', onPressed: onRestore!),
        ],
      ),
    ),
  );
}

/// Un calcul de l'historique : l'expression, et son résultat dessous.
class _HistoryLine extends StatelessWidget {
  _HistoryLine(this.calculation, {required this.onTap});

  static const _margin = 24.0;

  final Calculation calculation;
  final VoidCallback onTap;

  late final _number = NumberText.of(calculation.result);
  late final _expression = MathLayout.expression(calculation.expression);
  late final _result = MathLayout.number(_number);

  bool get _isInRadians =>
      calculation.usesAngles && calculation.angleUnit == AngleUnit.radians;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4);
    return Semantics(
      button: true,
      onTap: onTap,
      label:
          '${speakExpression(calculation.expression)}, '
          'égale ${speakResult(_number)}'
          '${_isInRadians ? ', en radians' : ''}. Réutiliser',
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        splashColor: Velvet.dusk,
        highlightColor: Velvet.dusk,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 6,
            children: [
              Row(
                children: [
                  if (_isInRadians)
                    Padding(
                      padding: const EdgeInsets.only(left: _margin),
                      child: Text(
                        'rad',
                        style: Velvet.text(13, color: Velvet.mist),
                      ),
                    ),
                  Expanded(
                    child: _MathText(
                      _expression,
                      fontSize: size.scale(18),
                      opacity: 0.66,
                    ),
                  ),
                ],
              ),
              _MathText(_result, fontSize: size.scale(27)),
            ],
          ),
        ),
      ),
    );
  }
}

/// Une écriture mathématique en une ligne, qui défile si elle est trop longue.
class _MathText extends StatelessWidget {
  const _MathText(this.layout, {required this.fontSize, this.opacity = 1});

  final MathLayout layout;
  final double fontSize;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    final scale = fontSize / MathLayout.fontSize;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      reverse: true,
      padding: const EdgeInsets.symmetric(horizontal: _HistoryLine._margin),
      child: CustomPaint(
        size: Size(
          layout.width * scale,
          (layout.ascent + layout.descent) * scale,
        ),
        painter: MathLinePainter(
          layout,
          LinePlacement(
            scale: scale,
            baseline: layout.ascent * scale,
            opacity: opacity,
          ),
        ),
      ),
    );
  }
}
