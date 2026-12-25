import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../../../core/widgets/heart.dart';
import '../domain/surprise.dart';
import 'surprise_controller.dart';
import 'surprise_scene.dart';

/// Un cœur d'où s'ouvrent les surprises. Il quitte sa place, et ne la retrouve
/// qu'une fois la surprise refermée.
mixin SurpriseOpener<T extends StatefulWidget> on State<T> {
  final _heart = GlobalKey();
  bool _isOpen = false;

  /// Les surprises ouvertes, ou qui se referment encore.
  int _visits = 0;

  SurpriseController get surprises;

  /// Le cœur à poser dans l'interface, haut de [size].
  Widget heart(double size) => Visibility.maintain(
    visible: _visits == 0,
    child: HeartIcon(key: _heart, size: size),
  );

  /// Ouvre la surprise que rend [pick], si aucune n'est déjà ouverte.
  Future<void> open(Future<Surprise?> Function() pick) async {
    if (_isOpen) return;
    _isOpen = true;
    setState(() => _visits++);
    final surprise = await pick();
    if (!mounted) return;
    final route = surprise == null
        ? null
        : surpriseRoute(
            context,
            surprise,
            origin: _origin,
            replace: surprises.replace,
          );
    if (route != null) {
      unawaited(_beat());
      await Navigator.of(context).push(route);
    }
    _isOpen = false;
    await route?.completed;
    if (mounted) setState(() => _visits--);
  }

  /// La place du cœur à l'écran.
  Rect get _origin {
    final box = _heart.currentContext!.findRenderObject()! as RenderBox;
    return Rect.fromPoints(
      box.localToGlobal(Offset.zero),
      box.localToGlobal(box.size.bottomRight(Offset.zero)),
    );
  }
}

/// Deux petits coups, comme un battement de cœur.
Future<void> _beat() async {
  await HapticFeedback.lightImpact();
  await Future<void>.delayed(const Duration(milliseconds: 150));
  await HapticFeedback.mediumImpact();
}
