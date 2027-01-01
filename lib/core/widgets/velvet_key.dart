import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/key_style.dart';
import '../theme/velvet.dart';
import 'key_style_scope.dart';

/// La place d'une touche dans la hiérarchie du clavier.
enum KeyTone {
  digit(Velvet.plum, outlined: Velvet.plumDeep, edge: Velvet.edge),
  function(Velvet.dusk, outlined: Velvet.duskDeep, edge: Velvet.edge),
  operator(Velvet.iris, edge: Velvet.edge),
  equals(Velvet.violet, edge: Velvet.edge),
  heart(Velvet.rosewood, edge: Velvet.roseEdge),
  active(Velvet.lilac, edge: Velvet.edge),
  answer(Velvet.mauve),
  firstAnswer(Velvet.rose);

  const KeyTone(this._color, {Color? outlined, this._edge})
    : _outlined = outlined ?? _color;

  final Color _color;
  final Color _outlined;
  final Color? _edge;

  Color colorIn(KeyStyle style) => switch (style) {
    KeyStyle.velvet => _color,
    KeyStyle.outline || KeyStyle.hairline => _outlined,
  };

  /// Le liseré de la touche, ou `null` si elle n'en a pas dans ce style.
  Border? borderIn(KeyStyle style) => switch ((style, _edge)) {
    (KeyStyle.velvet, _) || (_, null) => null,
    (KeyStyle.outline, final edge?) => Border.all(color: edge, width: 1.5),
    (KeyStyle.hairline, final edge?) => Border.all(
      color: edge.withValues(alpha: 0.6),
    ),
  };
}

/// Une touche mate, qui agit dès que le doigt se pose.
///
/// Agir au contact garde le bon ordre quand deux pouces se chevauchent, et
/// compte deux doigts qui se relaient sur la même touche. Si le système reprend
/// le geste (retour, accueil, capture), [onCancel] défait l'appui. Une touche qui
/// ouvre autre chose attend plutôt le relâchement ([actsOnRelease]).
class VelvetKey extends StatefulWidget {
  const VelvetKey({
    super.key,
    required this.label,
    required this.tone,
    required this.semanticLabel,
    required this.onPressed,
    this.onCancel,
    this.onHold,
    this.holdHint,
    this.enabled = true,
    this.actsOnRelease = false,
    this.toggled,
    this.radius = 24,
    this.margin = const EdgeInsets.all(4),
  });

  final Widget label;
  final KeyTone tone;
  final String semanticLabel;
  final VoidCallback onPressed;
  final VoidCallback? onCancel;

  /// Appelé en continu pendant un appui long, tant qu'il rend `true`.
  final bool Function()? onHold;

  /// Ce que fait un appui long, dit par TalkBack.
  final String? holdHint;

  final bool enabled;
  final bool actsOnRelease;

  /// L'état d'une touche à bascule, ou `null` pour une touche simple.
  final bool? toggled;

  final double radius;

  /// L'espace autour de la touche. Il répond aussi au doigt : un appui entre
  /// deux touches n'est jamais perdu.
  final EdgeInsets margin;

  @override
  State<VelvetKey> createState() => _VelvetKeyState();
}

class _VelvetKeyState extends State<VelvetKey> {
  static const _holdDelay = Duration(milliseconds: 380);
  static const _holdInterval = Duration(milliseconds: 55);

  /// Les doigts posés sur la touche.
  final _fingers = <int>{};
  Offset _start = Offset.zero;
  Timer? _hold;

  void _press() {
    unawaited(HapticFeedback.lightImpact());
    widget.onPressed();
  }

  void _down(PointerDownEvent event) {
    if (!widget.enabled || widget.actsOnRelease && _fingers.isNotEmpty) return;
    setState(() => _fingers.add(event.pointer));
    _start = event.position;
    if (!widget.actsOnRelease) _press();
    if (widget.onHold == null) return;
    _hold?.cancel();
    _hold = Timer(
      widget.actsOnRelease ? kLongPressTimeout : _holdDelay,
      _repeat,
    );
  }

  void _repeat() {
    // L'appui long a servi : le relâchement ne compte plus.
    if (widget.actsOnRelease) setState(_fingers.clear);
    if (!widget.onHold!()) return;
    unawaited(HapticFeedback.selectionClick());
    _hold = Timer(_holdInterval, _repeat);
  }

  /// Un doigt qui glisse fait défiler la page : il n'appuie plus.
  void _move(PointerMoveEvent event) {
    if (!widget.actsOnRelease) return;
    if ((event.position - _start).distance > kTouchSlop) _lift(event);
  }

  void _release(PointerUpEvent event) {
    if (_lift(event) && widget.actsOnRelease) _press();
  }

  /// Ouvrir une page annule aussi les doigts encore posés : ces appuis-là
  /// étaient voulus.
  void _cancel(PointerCancelEvent event) {
    if (!_lift(event)) return;
    if (ModalRoute.isCurrentOf(context) ?? true) widget.onCancel?.call();
  }

  /// Oublie un doigt, ou rend `false` s'il n'était pas posé ici. La touche a pu
  /// disparaître dessous.
  bool _lift(PointerEvent event) {
    if (!mounted || !_fingers.contains(event.pointer)) return false;
    setState(() => _fingers.remove(event.pointer));
    if (_fingers.isEmpty) _hold?.cancel();
    return true;
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPressed = _fingers.isNotEmpty;
    final style = KeyStyleScope.of(context);
    final color = widget.tone.colorIn(style);
    return Semantics(
      button: true,
      enabled: widget.enabled,
      toggled: widget.toggled,
      label: widget.semanticLabel,
      onTap: widget.enabled ? _press : null,
      onLongPress: widget.holdHint == null ? null : widget.onHold,
      onLongPressHint: widget.holdHint,
      excludeSemantics: true,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: _down,
        onPointerMove: _move,
        onPointerUp: _release,
        onPointerCancel: _cancel,
        child: AnimatedContainer(
          duration: Duration(milliseconds: isPressed ? 40 : 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          margin: widget.margin,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: isPressed ? Color.lerp(color, Velvet.ink, 0.16) : color,
            border: widget.tone.borderIn(style),
            borderRadius: BorderRadius.circular(
              isPressed ? widget.radius * 0.6 : widget.radius,
            ),
          ),
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 160),
            opacity: widget.enabled ? 1 : 0.38,
            child: FittedBox(fit: BoxFit.scaleDown, child: widget.label),
          ),
        ),
      ),
    );
  }
}
