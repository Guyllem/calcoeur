import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/theme/velvet.dart';

/// Un texte centré dont aucun mot n'est coupé : si le plus long dépasse la
/// largeur de l'écran, tout le texte se fait plus petit.
class WholeWordsText extends StatelessWidget {
  const WholeWordsText(
    this.text, {
    super.key,
    required this.size,
    required this.weight,
    required this.maxScale,
    this.color = Velvet.ink,
    this.height,
  });

  /// En dessous, mieux vaut couper un mot démesuré que ne plus pouvoir lire.
  static const _smallest = 14.0;

  final String text;
  final double size;
  final FontWeight weight;
  final Color color;
  final double? height;

  /// La limite à l'agrandissement du texte demandé au téléphone.
  final double maxScale;

  @override
  Widget build(BuildContext context) {
    final style = DefaultTextStyle.of(context).style.merge(
      Velvet.text(
        MediaQuery.textScalerOf(context)
            .clamp(maxScaleFactor: maxScale)
            .scale(size),
        weight: weight,
        color: color,
        height: height,
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        text,
        textAlign: TextAlign.center,
        textScaler: TextScaler.noScaling,
        style: _fit(style, constraints.maxWidth),
      ),
    );
  }

  TextStyle _fit(TextStyle style, double width) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    final longestWord = painter.minIntrinsicWidth;
    painter.dispose();
    if (longestWord <= width) return style;
    final fitted = (style.fontSize! * width / longestWord).floorToDouble();
    return style.copyWith(fontSize: math.max(_smallest, fitted));
  }
}
