import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/velvet.dart';
import '../../../core/widgets/stroke_icon.dart';
import '../domain/surprise.dart';
import 'game_view.dart';
import 'heart_iris.dart';
import 'message_view.dart';
import 'picture_view.dart';

/// Ouvre [surprise] à partir du cœur affiché en [origin].
///
/// [replace] échange une image illisible contre une autre surprise.
Future<void> openSurprise(
  BuildContext context,
  Surprise surprise, {
  required Rect origin,
  required Future<Surprise?> Function(Surprise broken) replace,
}) {
  final isStill = MediaQuery.disableAnimationsOf(context);
  unawaited(_beat());
  return Navigator.of(context).push(
    PageRouteBuilder<void>(
      transitionDuration: Duration(milliseconds: isStill ? 180 : 780),
      reverseTransitionDuration: Duration(milliseconds: isStill ? 140 : 460),
      pageBuilder: (context, _, _) =>
          _SurpriseScene(surprise: surprise, replace: replace),
      transitionsBuilder: (context, animation, _, child) => isStill
          ? FadeTransition(
              opacity: animation,
              child: HeartIris(
                animation: kAlwaysCompleteAnimation,
                origin: origin,
                child: child,
              ),
            )
          : HeartIris(animation: animation, origin: origin, child: child),
    ),
  );
}

/// Deux petits coups, comme un battement de cœur.
Future<void> _beat() async {
  await HapticFeedback.lightImpact();
  await Future<void>.delayed(const Duration(milliseconds: 150));
  await HapticFeedback.mediumImpact();
}

class _SurpriseScene extends StatefulWidget {
  const _SurpriseScene({required this.surprise, required this.replace});

  final Surprise surprise;
  final Future<Surprise?> Function(Surprise broken) replace;

  @override
  State<_SurpriseScene> createState() => _SurpriseSceneState();
}

class _SurpriseSceneState extends State<_SurpriseScene> {
  late Surprise _surprise = widget.surprise;

  void _close() {
    final route = ModalRoute.of(context);
    if (route != null && route.isCurrent) Navigator.of(context).pop();
  }

  Future<void> _replace() async {
    final surprise = await widget.replace(_surprise);
    if (!mounted) return;
    surprise == null ? _close() : setState(() => _surprise = surprise);
  }

  @override
  Widget build(BuildContext context) {
    final surprise = _surprise;
    final content = switch (surprise) {
      MessageSurprise() => MessageView(surprise),
      PictureSurprise() => PictureView(surprise, onBroken: _replace),
      GameSurprise(:final game) => GameView(game, onDone: _close),
    };
    return Material(
      type: MaterialType.transparency,
      child: surprise is GameSurprise
          ? SafeArea(child: content)
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: _close,
              child: SafeArea(
                child: Stack(
                  children: [
                    Positioned.fill(child: content),
                    Positioned(
                      top: 0,
                      right: 8,
                      child: IconButton(
                        onPressed: _close,
                        tooltip: 'Refermer',
                        icon: const StrokeIcon(
                          StrokeGlyph.close,
                          color: Velvet.mist,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
