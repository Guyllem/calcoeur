import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/theme/velvet.dart';
import '../../../core/widgets/heart.dart';
import '../../../core/widgets/velvet_key.dart';
import '../domain/game.dart';
import 'message_view.dart';
import 'whole_words_text.dart';

/// Le mini-jeu, une étape à la fois. Il se referme seul à la fin.
class GameView extends StatefulWidget {
  const GameView(this.game, {super.key, required this.onDone});

  final Game game;
  final VoidCallback onDone;

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  /// Le temps de voir arriver une étape : le second appui d'un double appui ne
  /// compte pas.
  static const _arrival = Duration(milliseconds: 400);

  late GameStep _step = widget.game.start;
  Timer? _arriving;
  Timer? _closing;

  @override
  void initState() {
    super.initState();
    _arrive();
  }

  void _arrive() {
    _arriving = Timer(_arrival, () => _arriving = null);
    if (_step.autoClose case final delay? when _step.isFinal) {
      _closing = Timer(delay, widget.onDone);
    }
  }

  void _answer(GameOption option) {
    if (_arriving != null) return;
    setState(() => _step = widget.game.stepAfter(option));
    _arrive();
  }

  void _finish() {
    if (_arriving == null) widget.onDone();
  }

  @override
  void dispose() {
    _arriving?.cancel();
    _closing?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: _step.isFinal ? _finish : null,
    child: Center(
      child: AnimatedSwitcher(
        duration: Duration(
          milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 340,
        ),
        switchInCurve: const Interval(0.3, 1, curve: Curves.easeOutCubic),
        switchOutCurve: const Interval(0.5, 1),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.05),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        ),
        child: _StepView(
          _step,
          key: ValueKey(_step.id),
          onAnswer: _answer,
          onDone: widget.onDone,
        ),
      ),
    ),
  );
}

class _StepView extends StatelessWidget {
  const _StepView(
    this.step, {
    super.key,
    required this.onAnswer,
    required this.onDone,
  });

  final GameStep step;
  final ValueChanged<GameOption> onAnswer;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
    child: Column(
      spacing: 44,
      children: [
        Semantics(
          liveRegion: true,
          onTap: step.isFinal ? onDone : null,
          onTapHint: step.isFinal ? 'refermer' : null,
          child: SurpriseText(step.text),
        ),
        if (step.options.isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: Column(
              spacing: 14,
              children: [
                for (final option in step.options)
                  _AnswerKey(
                    option,
                    isFirst: option == step.options.first,
                    onAnswer: onAnswer,
                  ),
              ],
            ),
          )
        else if (step.autoClose case final delay?)
          _Countdown(delay),
      ],
    ),
  );
}

class _AnswerKey extends StatelessWidget {
  const _AnswerKey(
    this.option, {
    required this.isFirst,
    required this.onAnswer,
  });

  static const _margin = 20.0;

  final GameOption option;
  final bool isFirst;
  final ValueChanged<GameOption> onAnswer;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: constraints.maxWidth,
        minHeight: 64,
      ),
      child: VelvetKey(
        tone: isFirst ? KeyTone.firstAnswer : KeyTone.answer,
        semanticLabel: option.label,
        actsOnRelease: true,
        radius: 28,
        margin: EdgeInsets.zero,
        onPressed: () => onAnswer(option),
        label: Container(
          width: constraints.maxWidth - 2 * _margin,
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: WholeWordsText(
            option.label,
            size: 20,
            weight: FontWeight.w700,
            color: isFirst ? Velvet.night : Velvet.ink,
            maxScale: 1.3,
          ),
        ),
      ),
    ),
  );
}

/// Un cœur qui se vide pendant le temps qui reste.
class _Countdown extends StatelessWidget {
  const _Countdown(this.delay);

  static const _size = 40.0;

  final Duration delay;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween<double>(begin: 1, end: 0),
    duration: delay,
    builder: (context, remaining, _) => Stack(
      alignment: Alignment.bottomCenter,
      children: [
        const HeartIcon(size: _size, color: Velvet.mauve),
        ClipRect(
          child: Align(
            alignment: Alignment.bottomCenter,
            heightFactor: remaining,
            child: const HeartIcon(size: _size),
          ),
        ),
      ],
    ),
  );
}
