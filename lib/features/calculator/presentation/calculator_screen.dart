import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/velvet.dart';
import '../../../core/widgets/edge_drag_area.dart';
import 'calculator_controller.dart';
import 'widgets/calculator_display.dart';
import 'widgets/calculator_top_bar.dart';
import 'widgets/keypad.dart';
import 'widgets/scientific_panel.dart';

/// L'écran unique de l'app : l'affichage, le volet scientifique, le clavier.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.controller,
    required this.heart,
    required this.note,
    required this.onOpenHistory,
  });

  final CalculatorController controller;
  final Widget heart;
  final Widget note;
  final VoidCallback onOpenHistory;

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen>
    with SingleTickerProviderStateMixin {
  static const _maxWidth = 480.0;

  late final _panel = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
    reverseDuration: const Duration(milliseconds: 220),
  );
  late final _openness = CurvedAnimation(
    parent: _panel,
    curve: Curves.easeOutCubic,
    reverseCurve: Curves.easeInCubic,
  );
  bool _isPanelOpen = false;

  void _togglePanel() {
    setState(() => _isPanelOpen = !_isPanelOpen);
    if (MediaQuery.disableAnimationsOf(context)) {
      _panel.value = _isPanelOpen ? 1 : 0;
    } else {
      _isPanelOpen ? _panel.forward() : _panel.reverse();
    }
  }

  @override
  void dispose() {
    _openness.dispose();
    _panel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion(
    value: const SystemUiOverlayStyle(
      statusBarColor: Color(0x00000000),
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Color(0x00000000),
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarContrastEnforced: false,
    ),
    child: Material(
      color: Velvet.night,
      child: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxWidth),
            child: LayoutBuilder(
              builder: (context, constraints) => _layout(constraints.maxHeight),
            ),
          ),
        ),
      ),
    ),
  );

  Widget _layout(double height) {
    final proportions = _Proportions(height);
    return Column(
      children: [
        CalculatorTopBar(
          controller: widget.controller,
          onOpenHistory: widget.onOpenHistory,
          note: widget.note,
        ),
        Expanded(
          child: EdgeDragArea(
            child: CalculatorDisplay(controller: widget.controller),
          ),
        ),
        const SizedBox(height: _Proportions.gap),
        _Unfold(
          animation: _openness,
          height: proportions.panel,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(9, 0, 9, 4),
            child: ScientificPanel(controller: widget.controller),
          ),
        ),
        AnimatedBuilder(
          animation: _openness,
          builder: (context, keypad) => SizedBox(
            height: proportions.keypadAt(_openness.value),
            child: keypad,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
            child: RepaintBoundary(
              child: Keypad(
                controller: widget.controller,
                isPanelOpen: _isPanelOpen,
                onTogglePanel: _togglePanel,
                heart: widget.heart,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Déplie [child] sur [height]. Replié, il n'est même pas construit.
class _Unfold extends StatelessWidget {
  const _Unfold({
    required this.animation,
    required this.height,
    required this.child,
  });

  final Animation<double> animation;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, child) => animation.isDismissed
        ? const SizedBox.shrink()
        : SizeTransition(
            sizeFactor: animation,
            alignment: Alignment.topCenter,
            child: FadeTransition(opacity: animation, child: child),
          ),
    child: SizedBox(height: height, child: child),
  );
}

/// La part de chaque zone, pour une hauteur d'écran donnée.
///
/// Le clavier et le volet se partagent la place selon des rangées de référence :
/// une rangée du volet vaut 0,8 rangée du clavier. Volet ouvert, l'affichage cède
/// de sa place tant qu'une touche du volet n'atteint pas 48 points de haut.
final class _Proportions {
  _Proportions(double height)
    : _closedRow = math.min((height - _bar) * 0.66 / _keypadRows, 84),
      _openRow = math.min((height - _bar - _displayBeside(height)) / _rows, 66);

  /// La hauteur de l'affichage quand le volet est ouvert.
  static double _displayBeside(double height) {
    final wanted = height * 0.17;
    final left = height - _bar - _rows * 48 / _panelShare;
    return left.clamp(math.min(wanted, _shortestDisplay), wanted);
  }

  static const _shortestDisplay = 94.0;

  /// L'espace entre l'affichage et les touches.
  static const gap = 12.0;

  static const _bar = CalculatorTopBar.height + gap;
  static const _keypadRows = 6;
  static const _panelRows = 4;
  static const _panelShare = 0.8;
  static const _rows = _keypadRows + _panelRows * _panelShare;

  final double _closedRow;
  final double _openRow;

  double get panel => _openRow * _panelRows * _panelShare + 4;

  double keypadAt(double openness) =>
      _keypadRows * (_closedRow + (_openRow - _closedRow) * openness);
}
