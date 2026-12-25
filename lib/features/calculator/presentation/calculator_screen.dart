import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/velvet.dart';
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
    final display = CalculatorDisplay(controller: widget.controller);
    final keypad = RepaintBoundary(
      child: Keypad(
        controller: widget.controller,
        isPanelOpen: _isPanelOpen,
        onTogglePanel: _togglePanel,
        heart: widget.heart,
      ),
    );
    final panel = ScientificPanel(controller: widget.controller);
    return Column(
      children: [
        CalculatorTopBar(
          controller: widget.controller,
          onOpenHistory: widget.onOpenHistory,
          note: widget.note,
        ),
        Expanded(child: display),
        const SizedBox(height: 12),
        AnimatedBuilder(
          animation: _panel,
          child: panel,
          builder: (context, panel) {
            final progress = Curves.easeOutCubic.transform(_panel.value);
            if (progress == 0) return const SizedBox.shrink();
            return ClipRect(
              child: SizedBox(
                height: proportions.panel * progress,
                child: OverflowBox(
                  alignment: Alignment.topCenter,
                  minHeight: proportions.panel,
                  maxHeight: proportions.panel,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(9, 0, 9, 4),
                    child: Opacity(opacity: progress, child: panel),
                  ),
                ),
              ),
            );
          },
        ),
        AnimatedBuilder(
          animation: _panel,
          child: keypad,
          builder: (context, keypad) => SizedBox(
            height: proportions.keypadAt(
              Curves.easeOutCubic.transform(_panel.value),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
              child: keypad,
            ),
          ),
        ),
      ],
    );
  }
}

/// La part de chaque zone, pour une hauteur d'écran donnée.
///
/// Le clavier et le volet se partagent la place selon des rangées de référence :
/// une rangée du volet vaut 0,8 rangée du clavier.
final class _Proportions {
  _Proportions(double height)
    : _closedRow = math.min((height - _bar) * 0.66 / _keypadRows, 84),
      _openRow = math.min(
        (height * 0.83 - _bar) / (_keypadRows + _panelRows * _panelShare),
        66,
      );

  static const _bar = CalculatorTopBar.height + 12;
  static const _keypadRows = 6;
  static const _panelRows = 4;
  static const _panelShare = 0.8;

  final double _closedRow;
  final double _openRow;

  double get panel => _openRow * _panelRows * _panelShare + 4;

  double keypadAt(double openness) =>
      _keypadRows * (_closedRow + (_openRow - _closedRow) * openness);
}
