import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/theme/velvet.dart';
import '../../../core/widgets/heart.dart';
import '../domain/surprise.dart';
import 'surprise_controller.dart';
import 'surprise_key.dart';
import 'surprise_scene.dart';

/// Le message que cache un résultat, glissé en haut de l'écran.
///
/// Il ne couvre jamais le calcul ; le toucher l'ouvre en grand.
class SecretNote extends StatelessWidget {
  const SecretNote(this.message, {super.key, required this.controller});

  final MessageSurprise? message;
  final SurpriseController controller;

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Duration(
      milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 420,
    ),
    reverseDuration: const Duration(milliseconds: 140),
    switchInCurve: Curves.easeOutCubic,
    transitionBuilder: (child, animation) => FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, -0.6),
          end: Offset.zero,
        ).animate(animation),
        child: child,
      ),
    ),
    child: switch (message) {
      null => const SizedBox.shrink(),
      final message => _Note(
        message,
        key: ValueKey(message.id),
        controller: controller,
      ),
    },
  );
}

class _Note extends StatefulWidget {
  const _Note(this.message, {super.key, required this.controller});

  final MessageSurprise message;
  final SurpriseController controller;

  @override
  State<_Note> createState() => _NoteState();
}

class _NoteState extends State<_Note> {
  final _heart = GlobalKey();

  @override
  void initState() {
    super.initState();
    unawaited(HapticFeedback.mediumImpact());
  }

  void _open() => unawaited(
    openSurprise(
      context,
      widget.message,
      origin: globalRectOf(_heart),
      replace: widget.controller.replace,
    ),
  );

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    liveRegion: true,
    label: 'Message secret : ${widget.message.text}',
    excludeSemantics: true,
    onTap: _open,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _open,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: DecoratedBox(
          decoration: const ShapeDecoration(
            shape: StadiumBorder(),
            color: Velvet.rosewood,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                HeartIcon(key: _heart, size: 15),
                Flexible(
                  child: Text(
                    widget.message.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textScaler: MediaQuery.textScalerOf(context)
                        .clamp(maxScaleFactor: 1.3),
                    style: Velvet.text(15, weight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
