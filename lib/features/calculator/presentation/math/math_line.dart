import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../../../../core/theme/velvet.dart';
import 'math_layout.dart';
import 'math_pen.dart';

/// La place d'une ligne dans l'affichage : son échelle, sa hauteur, sa force.
@immutable
final class LinePlacement {
  const LinePlacement({
    required this.scale,
    required this.baseline,
    this.opacity = 1,
  });

  factory LinePlacement.lerp(LinePlacement a, LinePlacement b, double t) =>
      LinePlacement(
        scale: lerpDouble(a.scale, b.scale, t)!,
        baseline: lerpDouble(a.baseline, b.baseline, t)!,
        opacity: lerpDouble(a.opacity, b.opacity, t)!,
      );

  final double scale;
  final double baseline;
  final double opacity;

  @override
  bool operator ==(Object other) =>
      other is LinePlacement &&
      other.scale == scale &&
      other.baseline == baseline &&
      other.opacity == opacity;

  @override
  int get hashCode => Object.hash(scale, baseline, opacity);
}

/// Peint une écriture mathématique alignée à droite.
class MathLinePainter extends CustomPainter {
  const MathLinePainter(this.layout, this.placement);

  final MathLayout layout;
  final LinePlacement placement;

  @override
  void paint(Canvas canvas, Size size) {
    final isFaded = placement.opacity < 1;
    if (isFaded) {
      final color = const Color(0xFFFFFFFF)
          .withValues(alpha: placement.opacity);
      canvas.saveLayer(Offset.zero & size, Paint()..color = color);
    }
    canvas
      ..save()
      ..translate(
        size.width - layout.width * placement.scale,
        placement.baseline,
      )
      ..scale(placement.scale);
    layout.paint(canvas);
    canvas.restore();
    if (isFaded) canvas.restore();
  }

  @override
  bool shouldRepaint(MathLinePainter oldDelegate) =>
      oldDelegate.layout != layout || oldDelegate.placement != placement;
}

/// Le curseur, qui clignote tant que rien n'est saisi.
class BlinkingCaret extends StatefulWidget {
  const BlinkingCaret({super.key, required this.stop, required this.scale});

  static const width = 2.5;

  final CaretStop stop;
  final double scale;

  @override
  State<BlinkingCaret> createState() => _BlinkingCaretState();
}

class _BlinkingCaretState extends State<BlinkingCaret> {
  static const _period = Duration(milliseconds: 530);

  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onShow: () => setState(_restart),
      onHide: _stop,
    );
    _restart();
  }

  @override
  void didUpdateWidget(BlinkingCaret oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stop != widget.stop) _restart();
  }

  void _restart() {
    _stop();
    _isVisible = true;
    _timer = Timer.periodic(_period, (_) {
      if (MediaQuery.disableAnimationsOf(context)) return;
      setState(() => _isVisible = !_isVisible);
    });
  }

  void _stop() => _timer?.cancel();

  @override
  void dispose() {
    _stop();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: BlinkingCaret.width,
    height: widget.stop.level.size * widget.scale * 0.98,
    child: _isVisible
        ? const DecoratedBox(
            decoration: BoxDecoration(
              color: Velvet.lilac,
              borderRadius: BorderRadius.all(Radius.circular(2)),
            ),
          )
        : null,
  );
}
