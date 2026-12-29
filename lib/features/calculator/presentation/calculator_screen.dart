import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/velvet.dart';
import '../domain/panel_layout.dart';
import 'calculator_controller.dart';
import 'widgets/calculator_display.dart';
import 'widgets/calculator_top_bar.dart';
import 'widgets/edge_drag_area.dart';
import 'widgets/keypad.dart';
import 'widgets/scientific_panel.dart';

/// L'écran unique de l'app : l'affichage, le volet scientifique, le clavier.
class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.controller,
    required this.panel,
    required this.heart,
    required this.note,
    required this.onOpenHistory,
  });

  final CalculatorController controller;

  /// Les touches du volet scientifique.
  final PanelLayout panel;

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
      statusBarColor: Velvet.clear,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Velvet.clear,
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
    final proportions = _Proportions(height, widget.panel.rows.length);
    return Column(
      children: [
        CalculatorTopBar(
          controller: widget.controller,
          panel: widget.panel,
          panelOpenness: _openness,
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
            child: ScientificPanel(
              controller: widget.controller,
              layout: widget.panel,
            ),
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

/// La part de chaque zone, pour une hauteur d'écran et un nombre de rangées du
/// volet donnés.
///
/// Le clavier et le volet se partagent la place selon des rangées de référence :
/// une rangée du volet vaut 0,8 rangée du clavier. Volet ouvert, l'affichage cède
/// de sa place tant qu'une touche du volet n'atteint pas 48 points de haut.
final class _Proportions {
  _Proportions(this._height, this._panelRows);

  final double _height;
  final int _panelRows;

  /// Une rangée du clavier quand le volet est fermé.
  late final double _closedRow = math.min(
    (_height - _bar) * 0.66 / _keypadRows,
    84,
  );

  /// Une rangée du clavier quand le volet est ouvert. Elle ne grandit jamais,
  /// même si le volet est petit.
  late final double _openRow = [
    (_height - _bar - _displayBeside) / _rows,
    66.0,
    _closedRow,
  ].reduce(math.min);

  /// Toutes les rangées, volet compris, en rangées du clavier.
  double get _rows => _keypadRows + _panelRows * _panelShare;

  /// La hauteur de l'affichage quand le volet est ouvert.
  double get _displayBeside {
    final wanted = _height * 0.17;
    final left = _height - _bar - _rows * 48 / _panelShare;
    return left.clamp(math.min(wanted, _shortestDisplay), wanted);
  }

  static const _shortestDisplay = 94.0;

  /// L'espace entre l'affichage et les touches.
  static const gap = 12.0;

  static const _bar = CalculatorTopBar.height + gap;
  static const _keypadRows = 6;
  static const _panelShare = 0.8;

  double get panel => _openRow * _panelRows * _panelShare + 4;

  double keypadAt(double openness) =>
      _keypadRows * (_closedRow + (_openRow - _closedRow) * openness);
}
