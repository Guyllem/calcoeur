import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/theme/velvet.dart';
import '../../../core/widgets/stroke_icon.dart';
import '../domain/surprise.dart';
import 'game_view.dart';
import 'heart_iris.dart';
import 'message_view.dart';
import 'picture_view.dart';

/// La page de [surprise], découverte à travers le cœur affiché en [origin].
///
/// [replace] échange une image illisible contre une autre surprise.
PageRoute<void> surpriseRoute(
  BuildContext context,
  Surprise surprise, {
  required Rect origin,
  required Future<Surprise?> Function(Surprise broken) replace,
}) {
  final isStill = MediaQuery.disableAnimationsOf(context);
  return PageRouteBuilder(
    transitionDuration: Duration(milliseconds: isStill ? 0 : 780),
    reverseTransitionDuration: Duration(milliseconds: isStill ? 0 : 460),
    pageBuilder: (context, _, _) =>
        _SurpriseScene(surprise: surprise, replace: replace),
    transitionsBuilder: (context, animation, _, child) =>
        HeartIris(animation: animation, origin: origin, child: child),
  );
}

class _SurpriseScene extends StatefulWidget {
  const _SurpriseScene({required this.surprise, required this.replace});

  final Surprise surprise;
  final Future<Surprise?> Function(Surprise broken) replace;

  @override
  State<_SurpriseScene> createState() => _SurpriseSceneState();
}

class _SurpriseSceneState extends State<_SurpriseScene> {
  /// Le temps de découvrir la surprise : d'ici là, le second appui d'un double
  /// appui sur le cœur ne la referme pas.
  static const _arrival = Duration(milliseconds: 600);

  late Surprise _surprise = widget.surprise;
  Timer? _arriving;

  @override
  void initState() {
    super.initState();
    _arriving = Timer(_arrival, () => _arriving = null);
  }

  @override
  void dispose() {
    _arriving?.cancel();
    super.dispose();
  }

  void _close() {
    final route = ModalRoute.of(context);
    if (route == null || !route.isCurrent) return;
    final navigator = Navigator.of(context)..pop();
    _TouchShield.raise(navigator.overlay!);
  }

  void _closeOnTap() {
    if (_arriving == null) _close();
  }

  Future<void> _replace() async {
    final surprise = await widget.replace(_surprise);
    if (!mounted) return;
    surprise == null ? _close() : setState(() => _surprise = surprise);
  }

  /// Place [child] dans l'ordre de lecture de TalkBack : la surprise d'abord.
  Widget _reading(double order, Widget child) => Semantics(
    container: true,
    explicitChildNodes: true,
    sortKey: OrdinalSortKey(order),
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final surprise = _surprise;
    final content = switch (surprise) {
      MessageSurprise() => MessageView(surprise),
      PictureSurprise() => PictureView(
        surprise,
        key: ValueKey(surprise.id),
        onBroken: _replace,
      ),
      GameSurprise(:final game) => GameView(game, onDone: _close),
    };
    return Material(
      type: MaterialType.transparency,
      child: surprise is GameSurprise
          ? SafeArea(child: content)
          : GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: _closeOnTap,
              child: SafeArea(
                child: Stack(
                  children: [
                    Positioned.fill(child: _reading(0, content)),
                    Positioned(
                      top: 0,
                      right: 8,
                      child: _reading(
                        1,
                        IconButton(
                          onPressed: _close,
                          tooltip: 'Refermer',
                          icon: const StrokeIcon(
                            StrokeGlyph.close,
                            color: Velvet.mist,
                          ),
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

/// Rend l'écran sourd un court instant, animations ou pas : le second appui d'un
/// double appui pour refermer n'atteint pas la calculatrice.
class _TouchShield extends StatefulWidget {
  const _TouchShield({required this.onEnd});

  static const _duration = Duration(milliseconds: 300);

  static void raise(OverlayState overlay) {
    late final OverlayEntry shield;
    shield = OverlayEntry(
      builder: (context) => _TouchShield(
        onEnd: () => shield
          ..remove()
          ..dispose(),
      ),
    );
    overlay.insert(shield);
  }

  final VoidCallback onEnd;

  @override
  State<_TouchShield> createState() => _TouchShieldState();
}

class _TouchShieldState extends State<_TouchShield> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(_TouchShield._duration, widget.onEnd);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      const AbsorbPointer(child: SizedBox.expand());
}
