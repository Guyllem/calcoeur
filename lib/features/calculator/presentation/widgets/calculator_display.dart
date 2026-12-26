import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/velvet.dart';
import '../../domain/entry.dart';
import '../../domain/expression_speech.dart';
import '../../domain/number_text.dart';
import '../calculator_controller.dart';
import '../math/math_layout.dart';
import '../math/math_line.dart';
import 'clipboard_menu.dart';
import 'display_message.dart';
import 'display_metrics.dart';
import 'display_semantics.dart';

/// L'affichage, sur trois lignes : l'expression résolue, la saisie, et le
/// résultat en direct.
///
/// « = » fait monter le tout d'une ligne : le résultat en direct prend la place
/// de la saisie, qui devient l'expression résolue.
class CalculatorDisplay extends StatefulWidget {
  const CalculatorDisplay({super.key, required this.controller});

  final CalculatorController controller;

  @override
  State<CalculatorDisplay> createState() => _CalculatorDisplayState();
}

class _CalculatorDisplayState extends State<CalculatorDisplay>
    with TickerProviderStateMixin {
  static const _noticeDuration = Duration(milliseconds: 1800);

  /// L'air laissé entre le dernier chiffre et le curseur.
  static const _endGap = 1.5;

  /// De la saisie (0) au résultat (1).
  late final _answer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 280),
  );

  /// Du corps d'avant l'appui (0) à celui qui convient à la saisie (1).
  late final _resize = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 130),
    value: 1,
  );
  late final _shake = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 340),
  );
  final _scroll = ScrollController();
  final _menu = ContextMenuController();

  late Entry _entry = _controller.entry;
  late MathLayout _expression;
  MathLayout? _number;
  double _previousScale = 1;
  Size? _size;
  String? _notice;
  Timer? _noticeTimer;

  CalculatorController get _controller => widget.controller;

  DisplayMetrics get _metrics => DisplayMetrics(context.size!);

  @override
  void initState() {
    super.initState();
    _compose();
    _controller.addListener(_update);
    _answer.addListener(_revealCaret);
  }

  @override
  void dispose() {
    _controller.removeListener(_update);
    _menu.remove();
    _noticeTimer?.cancel();
    _scroll.dispose();
    _shake.dispose();
    _resize.dispose();
    _answer.dispose();
    super.dispose();
  }

  void _compose() {
    _expression = _entry.isEmpty
        ? MathLayout.empty()
        : MathLayout.expression(
            _controller.expression,
            failure: _controller.failure,
          );
    final number = _entry.result ?? _controller.preview;
    _number = number == null ? null : MathLayout.number(NumberText.of(number));
  }

  void _update() {
    final previous = _entry;
    _entry = _controller.entry;
    final isSameCalculation =
        !previous.isEmpty && !previous.isAnswered && !_entry.isAnswered;
    if (isSameCalculation) _previousScale = _typed(_metrics).scale;

    ContextMenuController.removeAny();
    setState(() {
      _notice = null;
      _compose();
    });
    _animateFrom(previous, isSameCalculation: isSameCalculation);
    _revealCaret();
  }

  /// Lance les animations qu'appelle le changement. Un nouvel appui les
  /// interrompt : la saisie n'attend jamais.
  void _animateFrom(Entry previous, {required bool isSameCalculation}) {
    final isStill = MediaQuery.disableAnimationsOf(context);
    isSameCalculation && !isStill
        ? _resize.forward(from: 0)
        : _resize.value = 1;

    if (_entry.isAnswered && !previous.isAnswered) {
      final isResumed = previous.isEmpty;
      isResumed || isStill ? _answer.value = 1 : _answer.forward(from: 0);
    } else if (!_entry.isAnswered) {
      final reopens = previous.isAnswered && previous.tokens == _entry.tokens;
      reopens && !isStill ? _answer.reverse() : _answer.value = 0;
    }

    if (_controller.failure == null) return;
    unawaited(HapticFeedback.errorNotification());
    if (!isStill) _shake.forward(from: 0);
  }

  /// La place actuelle de la saisie, changement de corps compris.
  LinePlacement _typed(DisplayMetrics metrics) {
    final target = metrics.typed(_expression);
    return LinePlacement.lerp(
      LinePlacement(scale: _previousScale, baseline: target.baseline),
      target,
      Curves.easeOutCubic.transform(_resize.value),
    );
  }

  /// Fait défiler juste assez pour que le curseur reste visible, une fois la
  /// ligne mise en page.
  void _revealCaret() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients) return;
    const edge = DisplayMetrics.margin;
    final position = _scroll.position;
    final metrics = _metrics;
    final x = metrics.toScreen(
      _expression,
      _expression.stopAt(_entry.caret).x,
      metrics.typed(_expression),
      position.pixels,
    );
    final hidden = x < 2 * edge
        ? 2 * edge - x
        : math.min(0.0, metrics.size.width - edge - x);
    final target = _entry.caret == _entry.tokens.length
        ? 0.0
        : (position.pixels + hidden).clamp(0.0, position.maxScrollExtent);
    if (target != position.pixels) position.jumpTo(target);
  });

  /// Pose le curseur sous le doigt.
  void _placeCaret(Offset position) {
    if (_entry.isEmpty) return;
    final metrics = _metrics;
    final placement = _entry.isAnswered
        ? metrics.solved(_expression)
        : metrics.typed(_expression);
    if (_entry.isAnswered && position.dy > placement.baseline + 12) return;
    final left = metrics.toScreen(_expression, 0, placement, _scroll.offset);
    _controller.moveCaret(
      _expression.indexAt((position.dx - left) / placement.scale),
    );
  }

  void _dragCaret(DragUpdateDetails details) {
    final caret = _entry.caret;
    final box = context.findRenderObject()! as RenderBox;
    _placeCaret(box.globalToLocal(details.globalPosition));
    if (_entry.caret != caret) unawaited(HapticFeedback.selectionClick());
  }

  Future<void> _copy() async {
    ContextMenuController.removeAny();
    await Clipboard.setData(ClipboardData(text: _controller.copy()));
    _notify('Copié');
  }

  Future<void> _paste() async {
    ContextMenuController.removeAny();
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (!mounted) return;
    final text = data?.text?.trim() ?? '';
    if (text.isEmpty) return _notify('Rien à coller');
    if (!_controller.paste(text)) _notify('Ce texte n’est pas un calcul');
  }

  /// Avance ou recule le curseur d'un élément pour TalkBack, et dit où il est.
  void _stepCaret(int step) {
    _controller.moveCaret(_entry.caret + step);
    final Entry(:caret, :tokens) = _entry;
    _notify(switch (caret) {
      0 => 'Curseur au début',
      _ when caret == tokens.length => 'Curseur à la fin',
      _ => 'Curseur après ${speakToken(tokens[caret - 1]).toLowerCase()}',
    });
  }

  void _notify(String message) {
    if (!mounted) return;
    setState(() => _notice = message);
    _noticeTimer?.cancel();
    _noticeTimer = Timer(_noticeDuration, () => setState(() => _notice = null));
  }

  /// Ouvre le menu au-dessus de ce qu'il copie : le résultat ou la saisie.
  void _showMenu(LongPressStartDetails details) {
    unawaited(HapticFeedback.vibrate());
    final (line, placement) = switch (_number) {
      final number? when _entry.isAnswered => (number, _metrics.result(number)),
      _ => (_expression, _metrics.typed(_expression)),
    };
    final top = placement.baseline - line.ascent * placement.scale;
    final box = context.findRenderObject()! as RenderBox;
    final anchor = box.localToGlobal(Offset(details.localPosition.dx, top));
    _menu.show(
      context: context,
      contextMenuBuilder: (context) => ClipboardMenu(
        anchor: anchor,
        onCopy: _entry.isEmpty ? null : _copy,
        onPaste: _paste,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final metrics = DisplayMetrics(constraints.biggest);
      if (_size != metrics.size) {
        _size = metrics.size;
        _revealCaret();
      }
      return Stack(
        fit: StackFit.expand,
        children: [
          ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) => _placeCaret(details.localPosition),
              onLongPressStart: _showMenu,
              child: AnimatedBuilder(
                animation: Listenable.merge([_answer, _resize, _shake]),
                builder: (context, _) => _lines(metrics),
              ),
            ),
          ),
          DisplaySemantics(
            controller: _controller,
            metrics: metrics,
            notice: _notice,
            onCopy: _copy,
            onPaste: _paste,
            onStepCaret: _stepCaret,
          ),
        ],
      );
    },
  );

  Widget _lines(DisplayMetrics metrics) {
    const edge = DisplayMetrics.margin;
    final progress = Curves.easeOutCubic.transform(_answer.value);
    final expression = LinePlacement.lerp(
      _typed(metrics),
      metrics.solved(_expression),
      progress,
    );
    final width = _expression.width * expression.scale + 2 * edge;
    final wobble =
        math.sin(_shake.value * math.pi * 5) * (1 - _shake.value) * 7;
    final message = _notice ?? _controller.failure?.error.message;
    return Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        Positioned.fill(
          child: SingleChildScrollView(
            controller: _scroll,
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Transform.translate(
              offset: Offset(wobble, 0),
              child: SizedBox(
                width: math.max(width, metrics.size.width),
                child: _expressionLine(expression),
              ),
            ),
          ),
        ),
        const _EdgeFade(alignment: Alignment.centerLeft),
        const _EdgeFade(alignment: Alignment.centerRight),
        if (_number case final number?
            when message == null || _entry.isAnswered)
          Positioned.fill(
            left: edge,
            right: edge,
            child: IgnorePointer(
              child: CustomPaint(
                painter: MathLinePainter(
                  number,
                  LinePlacement.lerp(
                    metrics.preview(number),
                    metrics.result(number),
                    progress,
                  ),
                ),
              ),
            ),
          ),
        if (message != null)
          Positioned(
            left: edge,
            right: edge,
            bottom: 0,
            height: metrics.messageHeight,
            child: DisplayMessage(message, isError: _notice == null),
          ),
      ],
    );
  }

  Widget _expressionLine(LinePlacement placement) {
    const edge = DisplayMetrics.margin;
    final stop = _expression.stopAt(_entry.caret);
    final caretSize = stop.level.size * placement.scale;
    final caretBaseline =
        placement.baseline + stop.level.baseline * placement.scale;
    final isAtEnd = _entry.caret == _entry.tokens.length;
    return Stack(
      children: [
        Positioned.fill(
          left: edge,
          right: edge,
          child: RepaintBoundary(
            child: CustomPaint(
              painter: MathLinePainter(_expression, placement),
            ),
          ),
        ),
        if (!_entry.isAnswered)
          Positioned(
            right:
                edge +
                (_expression.width - stop.x) * placement.scale -
                _CaretHandle.reach -
                (isAtEnd
                    ? BlinkingCaret.width + _endGap
                    : BlinkingCaret.width / 2),
            top: caretBaseline - caretSize * 0.84,
            child: _CaretHandle(
              onDrag: _dragCaret,
              child: BlinkingCaret(stop: stop, scale: placement.scale),
            ),
          ),
      ],
    );
  }
}

/// Élargit la prise autour du curseur, pour le faire glisser au doigt.
class _CaretHandle extends StatelessWidget {
  const _CaretHandle({required this.onDrag, required this.child});

  /// La largeur de la prise de chaque côté du curseur.
  static const reach = 22.0;

  final GestureDragUpdateCallback onDrag;
  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    onHorizontalDragUpdate: onDrag,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: reach),
      child: child,
    ),
  );
}

/// Fond le bord d'une expression qui défile dans la marge de l'écran.
class _EdgeFade extends StatelessWidget {
  const _EdgeFade({required this.alignment});

  final Alignment alignment;

  @override
  Widget build(BuildContext context) => Positioned.fill(
    child: IgnorePointer(
      child: Align(
        alignment: alignment,
        child: SizedBox(
          width: DisplayMetrics.margin,
          height: double.infinity,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: alignment,
                end: -alignment,
                colors: [Velvet.night, Velvet.night.withValues(alpha: 0)],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
