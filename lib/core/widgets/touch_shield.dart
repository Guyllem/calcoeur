import 'dart:async';

import 'package:flutter/widgets.dart';

/// Rend l'écran sourd un court instant : le second appui d'un double appui
/// n'atteint pas ce que le premier vient de découvrir.
class TouchShield extends StatefulWidget {
  const TouchShield._(this._timer);

  static void raise(
    BuildContext context, {
    Duration duration = const Duration(milliseconds: 300),
  }) {
    late final OverlayEntry shield;
    final timer = Timer(
      duration,
      () => shield
        ..remove()
        ..dispose(),
    );
    shield = OverlayEntry(builder: (context) => TouchShield._(timer));
    Overlay.of(context).insert(shield);
  }

  /// Ce qui lèvera le voile.
  final Timer _timer;

  @override
  State<TouchShield> createState() => _TouchShieldState();
}

class _TouchShieldState extends State<TouchShield> {
  @override
  void dispose() {
    widget._timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      const AbsorbPointer(child: SizedBox.expand());
}
