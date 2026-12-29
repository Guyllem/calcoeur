import 'package:flutter/widgets.dart';

import '../theme/key_style.dart';

/// Donne leur style à toutes les touches de [child].
class KeyStyleScope extends InheritedWidget {
  const KeyStyleScope({super.key, required this.style, required super.child});

  final KeyStyle style;

  /// Le style des touches à cet endroit, ou celui par défaut.
  static KeyStyle of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<KeyStyleScope>()?.style ??
      KeyStyle.velvet;

  @override
  bool updateShouldNotify(KeyStyleScope oldWidget) => oldWidget.style != style;
}
