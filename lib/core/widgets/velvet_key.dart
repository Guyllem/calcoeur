import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../theme/velvet.dart';

/// La place d'une touche dans la hiérarchie du clavier.
enum KeyTone {
  digit(Velvet.plum),
  function(Velvet.dusk),
  operator(Velvet.iris),
  equals(Velvet.violet),
  heart(Velvet.rosewood),
  active(Velvet.lilac),
  answer(Velvet.mauve),
  firstAnswer(Velvet.rose);

  const KeyTone(this.color);

  final Color color;
}

/// Une touche mate, qui agit dès que le doigt se pose.
///
/// Agir au contact garde le bon ordre quand deux pouces se chevauchent. Si le
/// système reprend le geste (retour, accueil), [onCancel] défait l'appui. Une
/// touche qui ouvre autre chose attend plutôt le relâchement
/// ([actsOnRelease]).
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

  int? _pointer;
  Offset _start = Offset.zero;
  Timer? _hold;

  void _press() {
    unawaited(HapticFeedback.lightImpact());
    widget.onPressed();
  }

  void _down(PointerDownEvent event) {
    if (_pointer != null || !widget.enabled) return;
    setState(() => _pointer = event.pointer);
    _start = event.position;
    if (!widget.actsOnRelease) _press();
    if (widget.onHold == null) return;
    _hold = Timer(
      widget.actsOnRelease ? kLongPressTimeout : _holdDelay,
      _repeat,
    );
  }

  void _repeat() {
    // L'appui long a servi : le relâchement ne compte plus.
    if (widget.actsOnRelease) setState(() => _pointer = null);
    if (!widget.onHold!()) return;
    unawaited(HapticFeedback.selectionClick());
    _hold = Timer(_holdInterval, _repeat);
  }

  /// Un doigt qui glisse fait défiler la page : il n'appuie plus.
  void _move(PointerMoveEvent event) {
    if (event.pointer != _pointer || !widget.actsOnRelease) return;
    if ((event.position - _start).distance <= kTouchSlop) return;
    _hold?.cancel();
    setState(() => _pointer = null);
  }

  void _release(PointerEvent event) {
    if (event.pointer != _pointer) return;
    _hold?.cancel();
    setState(() => _pointer = null);
    if (event is PointerCancelEvent) {
      widget.onCancel?.call();
    } else if (widget.actsOnRelease) {
      _press();
    }
  }

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPressed = _pointer != null;
    final color = widget.tone.color;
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
        onPointerCancel: _release,
        child: AnimatedContainer(
          duration: Duration(milliseconds: isPressed ? 40 : 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.center,
          margin: widget.margin,
          padding: const EdgeInsets.symmetric(horizontal: 4),
          decoration: BoxDecoration(
            color: isPressed ? Color.lerp(color, Velvet.ink, 0.16) : color,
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
