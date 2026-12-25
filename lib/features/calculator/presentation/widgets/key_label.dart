import 'package:flutter/widgets.dart';

import '../../../../core/theme/velvet.dart';
import '../math/math_symbols.dart';

/// La taille d'un libellé, qui suit celle choisie dans les réglages du téléphone.
double _scaled(BuildContext context, double size) =>
    MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3).scale(size);

/// La ligne de base qui centre les chiffres dans une zone haute de [height].
double _centeredBaseline(double height, double size) =>
    height / 2 + 0.355 * size;

void _write(Canvas canvas, TextPainter text, double x, double baseline) =>
    text.paint(
      canvas,
      Offset(
        x,
        baseline -
            text.computeDistanceToActualBaseline(TextBaseline.alphabetic),
      ),
    );

/// Ce qui est écrit sur une touche, exposant compris.
///
/// La police ne connaît pas tous les exposants : ils sont composés, avec les
/// mêmes proportions sur toutes les touches.
class KeyLabel extends StatelessWidget {
  const KeyLabel(
    this.text, {
    super.key,
    this.superscript,
    required this.size,
    this.color = Velvet.ink,
  });

  final String text;
  final String? superscript;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scaled = _scaled(context, size);
    final base = MathSymbols.text(text, scaled, color);
    final script = switch (superscript) {
      null => null,
      final script => MathSymbols.text(script, scaled * 0.62, color),
    };
    return CustomPaint(
      size: Size(base.width + (script?.width ?? 0), scaled * 1.1),
      painter: _LabelPainter(base, script, scaled),
    );
  }
}

class _LabelPainter extends CustomPainter {
  const _LabelPainter(this.base, this.script, this.size);

  final TextPainter base;
  final TextPainter? script;
  final double size;

  @override
  void paint(Canvas canvas, Size area) {
    final baseline = _centeredBaseline(area.height, size);
    _write(canvas, base, 0, baseline);
    if (script case final script?) {
      _write(canvas, script, base.width, baseline - 0.36 * size);
    }
  }

  @override
  bool shouldRepaint(_LabelPainter oldDelegate) =>
      oldDelegate.base != base || oldDelegate.script != script;
}

/// Un radical seul, avec son indice, tracé comme dans les expressions.
class RadicalLabel extends StatelessWidget {
  const RadicalLabel({
    super.key,
    this.index,
    required this.size,
    this.color = Velvet.ink,
  });

  final String? index;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scaled = _scaled(context, size);
    final index = switch (this.index) {
      null => null,
      final index => MathSymbols.text(index, scaled * 0.55, color),
    };
    return CustomPaint(
      size: Size(scaled * 0.98, scaled * 1.1),
      painter: _RadicalPainter(index, scaled, color),
    );
  }
}

class _RadicalPainter extends CustomPainter {
  const _RadicalPainter(this.index, this.size, this.color);

  final TextPainter? index;
  final double size;
  final Color color;

  @override
  void paint(Canvas canvas, Size area) {
    final baseline = _centeredBaseline(area.height, size);
    canvas.drawPath(
      MathSymbols.radical(
        left: 0.08 * size,
        right: 0.92 * size,
        top: baseline - 0.8 * size,
        bottom: baseline + 0.04 * size,
        size: size,
      ),
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = MathSymbols.strokeWidth * size
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    if (index case final index?) {
      _write(
        canvas,
        index,
        0.17 * size - index.width / 2,
        baseline - 0.42 * size,
      );
    }
  }

  @override
  bool shouldRepaint(_RadicalPainter oldDelegate) =>
      oldDelegate.index != index ||
      oldDelegate.size != size ||
      oldDelegate.color != color;
}
