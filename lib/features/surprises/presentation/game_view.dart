import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../../core/theme/velvet.dart';
import '../../../core/widgets/touch_shield.dart';
import '../../../core/widgets/velvet_key.dart';
import '../domain/game.dart';
import 'heart.dart';
import 'message_view.dart';
import 'whole_words_text.dart';

/// Le mini-jeu, une étape à la fois. À la fin, il peut se refermer seul.
class GameView extends StatefulWidget {
  const GameView(this.game, {super.key, required this.onDone});

  final Game game;
  final VoidCallback onDone;

  @override
  State<GameView> createState() => _GameViewState();
}

class _GameViewState extends State<GameView> {
  /// Le temps de voir arriver une étape avant de pouvoir y répondre.
  static const _arrival = Duration(milliseconds: 400);

  late GameStep _step = widget.game.start;

  void _answer(GameOption option) {
    TouchShield.raise(context, duration: _arrival);
    setState(() => _step = widget.game.stepAfter(option));
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    excludeFromSemantics: true,
    onTap: _step.isFinal ? widget.onDone : null,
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
          _Countdown(delay, onDone: onDone),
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

/// Un cœur qui se vide en [delay], puis appelle [onDone]. Il attend si l'app
/// passe en arrière-plan.
class _Countdown extends StatefulWidget {
  const _Countdown(this.delay, {required this.onDone});

  final Duration delay;
  final VoidCallback onDone;

  @override
  State<_Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<_Countdown>
    with SingleTickerProviderStateMixin {
  static const _size = 40.0;

  /// Le temps qui reste, exact même quand le téléphone réduit les animations.
  late final _remaining = AnimationController(
    vsync: this,
    duration: widget.delay,
    value: 1,
    animationBehavior: AnimationBehavior.preserve,
  );

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onHide: _remaining.stop, onShow: _run);
    _run();
  }

  void _run() => unawaited(_remaining.reverse().then((_) => widget.onDone()));

  @override
  void dispose() {
    _lifecycle.dispose();
    _remaining.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    alignment: Alignment.bottomCenter,
    children: [
      const HeartIcon(size: _size, color: Velvet.mauve),
      ClipRect(
        child: AnimatedBuilder(
          animation: _remaining,
          builder: (context, heart) => Align(
            alignment: Alignment.bottomCenter,
            heightFactor: _remaining.value,
            child: heart,
          ),
          child: const HeartIcon(size: _size),
        ),
      ),
    ],
  );
}
