import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/widgets/velvet_key.dart';
import 'surprise_controller.dart';
import 'surprise_opener.dart';

/// La touche cœur : son cœur quitte la touche pour ouvrir une surprise, puis y
/// revient. Un appui long rouvre la dernière.
class SurpriseKey extends StatefulWidget {
  const SurpriseKey(this.controller, {super.key});

  final SurpriseController controller;

  @override
  State<SurpriseKey> createState() => _SurpriseKeyState();
}

class _SurpriseKeyState extends State<SurpriseKey> with SurpriseOpener {
  @override
  SurpriseController get surprises => widget.controller;

  bool _openAgain() {
    unawaited(HapticFeedback.vibrate());
    unawaited(open(surprises.recall));
    return false;
  }

  @override
  Widget build(BuildContext context) => VelvetKey(
    tone: KeyTone.heart,
    semanticLabel: 'Une surprise',
    actsOnRelease: true,
    onPressed: () => open(surprises.draw),
    onHold: _openAgain,
    holdHint: 'revoir la dernière',
    label: Padding(
      padding: const EdgeInsets.all(4),
      child: _BeatingHeart(child: heart(31)),
    ),
  );
}

/// Fait battre [child] deux fois, peu après l'ouverture de l'app.
class _BeatingHeart extends StatefulWidget {
  const _BeatingHeart({required this.child});

  final Widget child;

  @override
  State<_BeatingHeart> createState() => _BeatingHeartState();
}

class _BeatingHeartState extends State<_BeatingHeart>
    with SingleTickerProviderStateMixin {
  static const _delay = Duration(milliseconds: 700);
  static final _beats = TweenSequence([
    for (final (peak, rise, fall) in const [
      (1.18, 14.0, 26.0),
      (1.1, 14.0, 46.0),
    ]) ...[
      TweenSequenceItem(
        tween: Tween<double>(
          begin: 1,
          end: peak,
        ).chain(CurveTween(curve: Curves.easeOut)),
        weight: rise,
      ),
      TweenSequenceItem(
        tween: Tween<double>(
          begin: peak,
          end: 1,
        ).chain(CurveTween(curve: Curves.easeInOut)),
        weight: fall,
      ),
    ],
  ]);

  late final _animation = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );
  late final Timer _start;

  @override
  void initState() {
    super.initState();
    _start = Timer(_delay, () {
      if (!MediaQuery.disableAnimationsOf(context)) _animation.forward();
    });
  }

  @override
  void dispose() {
    _start.cancel();
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ScaleTransition(scale: _beats.animate(_animation), child: widget.child);
}
