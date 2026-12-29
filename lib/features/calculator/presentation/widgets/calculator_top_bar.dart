import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../../core/theme/velvet.dart';
import '../../../../core/widgets/stroke_icon.dart';
import '../../domain/angle_unit.dart';
import '../../domain/expression_speech.dart';
import '../../domain/number_text.dart';
import '../../domain/panel_layout.dart';
import '../calculator_controller.dart';

/// La barre du haut : unité d'angle, mémoire et historique.
///
/// L'unité d'angle n'est là que pendant qu'on s'en sert, volet scientifique
/// ouvert, et seulement si le volet n'a pas sa propre touche.
///
/// [note] occupe la place libre au centre : c'est là qu'arrivent les messages
/// secrets, sans rien cacher du calcul.
class CalculatorTopBar extends StatelessWidget {
  const CalculatorTopBar({
    super.key,
    required this.controller,
    required this.panel,
    required this.panelOpenness,
    required this.onOpenHistory,
    required this.note,
  });

  static const height = 48.0;

  final CalculatorController controller;
  final PanelLayout panel;

  /// L'ouverture du volet scientifique, de 0 à 1.
  final Animation<double> panelOpenness;

  final VoidCallback onOpenHistory;
  final Widget note;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: Row(
      children: [
        const SizedBox(width: 12),
        if (panel.needsAngleButton)
          _WhileOpen(panelOpenness, child: _AngleToggle(controller)),
        if (panel.hasMemory) _MemoryIndicator(controller),
        Expanded(child: Center(child: note)),
        _BarButton(
          semanticLabel: 'Historique',
          onPressed: onOpenHistory,
          child: const StrokeIcon(StrokeGlyph.history, color: Velvet.mist),
        ),
        const SizedBox(width: 12),
      ],
    ),
  );
}

/// Fait place à [child] à mesure que le volet s'ouvre. Volet fermé, il n'est pas
/// construit.
class _WhileOpen extends StatelessWidget {
  const _WhileOpen(this.openness, {required this.child});

  final Animation<double> openness;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: openness,
    builder: (context, child) => openness.isDismissed
        ? const SizedBox.shrink()
        : SizeTransition(
            axis: Axis.horizontal,
            sizeFactor: openness,
            alignment: Alignment.centerLeft,
            child: FadeTransition(opacity: openness, child: child),
          ),
    child: child,
  );
}

class _BarButton extends StatelessWidget {
  const _BarButton({
    required this.semanticLabel,
    required this.onPressed,
    required this.child,
  });

  final String semanticLabel;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semanticLabel,
    excludeSemantics: true,
    onTap: onPressed,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () {
        unawaited(HapticFeedback.lightImpact());
        onPressed();
      },
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
        child: Center(widthFactor: 1, child: child),
      ),
    ),
  );
}

/// Un mot de la barre, qui suit la taille de texte du téléphone.
class _BarText extends StatelessWidget {
  const _BarText(this.text, {required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    text,
    maxLines: 1,
    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
    style: Velvet.text(15, color: color, weight: FontWeight.w600),
  );
}

class _AngleToggle extends StatelessWidget {
  const _AngleToggle(this.controller);

  final CalculatorController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller.angleUnit,
    builder: (context, unit, _) {
      final isDegrees = unit == AngleUnit.degrees;
      return _BarButton(
        semanticLabel: speakAngleSwitch(unit),
        onPressed: controller.toggleAngleUnit,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
          decoration: ShapeDecoration(
            shape: const StadiumBorder(),
            color: isDegrees ? Velvet.dusk : Velvet.iris,
          ),
          child: _BarText(
            unit.symbol,
            color: isDegrees ? Velvet.mist : Velvet.lilac,
          ),
        ),
      );
    },
  );
}

class _MemoryIndicator extends StatelessWidget {
  const _MemoryIndicator(this.controller);

  final CalculatorController controller;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller.memory,
    builder: (context, memory, _) {
      if (memory == null) return const SizedBox.shrink();
      return Semantics(
        label: 'En mémoire : ${speakResult(NumberText.of(memory))}',
        excludeSemantics: true,
        child: const Padding(
          padding: EdgeInsets.only(left: 10),
          child: _BarText('M', color: Velvet.lilac),
        ),
      );
    },
  );
}
