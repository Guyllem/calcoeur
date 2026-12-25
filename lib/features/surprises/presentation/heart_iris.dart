import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../../../core/theme/velvet.dart';
import '../../../core/widgets/heart.dart';

/// Découvre [child] à travers un cœur.
///
/// Le cœur part de [origin], sa place dans l'interface. Il s'épanouit au centre
/// de l'écran, marque un temps, puis s'ouvre jusqu'aux bords. À la fermeture,
/// il revient d'un seul mouvement.
class HeartIris extends StatefulWidget {
  const HeartIris({
    super.key,
    required this.animation,
    required this.origin,
    required this.child,
  });

  final Animation<double> animation;
  final Rect origin;
  final Widget child;

  @override
  State<HeartIris> createState() => _HeartIrisState();
}

class _HeartIrisState extends State<HeartIris> {
  /// La part de l'animation où le cœur s'épanouit, avant de s'ouvrir.
  static const _bloomEnd = 0.52;

  /// À la fermeture, l'écran reste sourd jusque-là : le second appui d'un double
  /// appui n'atteint pas la calculatrice.
  static const _deafUntil = 0.35;

  /// De la place d'origine au centre de l'écran.
  late final _bloom = _curved(
    const Interval(0, _bloomEnd, curve: Curves.easeOutCubic),
    const Interval(0, 0.85, curve: Curves.easeInOutSine),
  );

  /// Du cœur épanoui aux bords de l'écran.
  late final _opening = _curved(
    const Interval(_bloomEnd, 1, curve: Curves.easeInCubic),
    const Interval(0.45, 1, curve: Curves.easeInCubic),
  );

  late final _reveal = _curved(
    const Interval(_bloomEnd, 0.86, curve: Curves.easeOut),
    const Interval(0.5, 0.9),
  );

  late final _settling = _curved(
    const Interval(_bloomEnd, 1, curve: Curves.easeOutCubic),
  );

  CurvedAnimation _curved(Curve curve, [Curve? reverse]) => CurvedAnimation(
    parent: widget.animation,
    curve: curve,
    reverseCurve: reverse,
  );

  @override
  void dispose() {
    for (final animation in [_bloom, _opening, _reveal, _settling]) {
      animation.dispose();
    }
    super.dispose();
  }

  bool get _isDeaf =>
      widget.animation.status == AnimationStatus.reverse &&
      widget.animation.value > _deafUntil;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.animation,
    builder: (context, child) =>
        AbsorbPointer(absorbing: _isDeaf, child: child),
    child: ClipPath(
      clipper: _HeartClipper(_bloom, _opening, widget.origin),
      child: Stack(
        fit: StackFit.expand,
        children: [
          _Backdrop(_bloom),
          FadeTransition(
            opacity: _reveal,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.9, end: 1).animate(_settling),
              child: widget.child,
            ),
          ),
        ],
      ),
    ),
  );
}

/// Le fond des surprises : du rose du cœur au velours lie-de-vin.
class _Backdrop extends StatelessWidget {
  const _Backdrop(this.depth);

  final Animation<double> depth;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: depth,
    builder: (context, _) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.1),
          radius: 1.1,
          colors: [
            Color.lerp(Velvet.rose, Velvet.wine, depth.value)!,
            Color.lerp(Velvet.rose, Velvet.wineEdge, depth.value)!,
          ],
        ),
      ),
    ),
  );
}

class _HeartClipper extends CustomClipper<Path> {
  _HeartClipper(this.bloom, this.opening, this.origin)
    : super(reclip: Listenable.merge([bloom, opening]));

  final Animation<double> bloom;
  final Animation<double> opening;
  final Rect origin;

  @override
  Path getClip(Size size) {
    if (opening.value == 1) return Path()..addRect(Offset.zero & size);

    final center = size.center(Offset.zero);
    final covering = center.distance / Heart.innerRadius * 100;
    final bloomed = size.shortestSide * 0.86;
    final start = origin.topLeft + Heart.center * (origin.height / 100);
    final height = lerpDouble(origin.height, bloomed, bloom.value)!;
    return Heart.at(
      Offset.lerp(start, center, bloom.value)!,
      lerpDouble(height, covering, opening.value)!,
    );
  }

  @override
  bool shouldReclip(_HeartClipper oldClipper) =>
      oldClipper.bloom != bloom ||
      oldClipper.opening != opening ||
      oldClipper.origin != origin;
}
