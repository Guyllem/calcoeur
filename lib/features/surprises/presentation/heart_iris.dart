import 'dart:ui' show lerpDouble;

import 'package:flutter/widgets.dart';

import '../../../core/theme/velvet.dart';
import '../../../core/widgets/heart.dart';

/// Découvre [child] à travers un cœur.
///
/// Le cœur part de [origin], celui de la touche. Il s'épanouit au centre de
/// l'écran, marque un temps, puis s'ouvre jusqu'aux bords.
class HeartIris extends StatelessWidget {
  const HeartIris({
    super.key,
    required this.animation,
    required this.origin,
    required this.child,
  });

  /// La part de l'animation où le cœur s'épanouit, avant de s'ouvrir.
  static const _bloomEnd = 0.52;

  final Animation<double> animation;
  final Rect origin;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: _HeartClipper(animation, origin),
    child: Stack(
      fit: StackFit.expand,
      children: [
        _Backdrop(animation),
        FadeTransition(
          opacity: CurvedAnimation(
            parent: animation,
            curve: const Interval(_bloomEnd, 0.86, curve: Curves.easeOut),
          ),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.9, end: 1).animate(
              CurvedAnimation(
                parent: animation,
                curve: const Interval(_bloomEnd, 1, curve: Curves.easeOutCubic),
              ),
            ),
            child: child,
          ),
        ),
      ],
    ),
  );
}

/// Le fond des surprises : du rose de la touche au velours lie-de-vin.
class _Backdrop extends StatelessWidget {
  const _Backdrop(this.animation);

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: animation,
    builder: (context, _) {
      final depth = Curves.easeOut.transform(
        (animation.value / HeartIris._bloomEnd).clamp(0, 1),
      );
      return DecoratedBox(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: const Alignment(0, -0.1),
            radius: 1.1,
            colors: [
              Color.lerp(Velvet.rose, Velvet.wine, depth)!,
              Color.lerp(Velvet.rose, Velvet.wineEdge, depth)!,
            ],
          ),
        ),
      );
    },
  );
}

class _HeartClipper extends CustomClipper<Path> {
  _HeartClipper(this.animation, this.origin) : super(reclip: animation);

  final Animation<double> animation;
  final Rect origin;

  @override
  Path getClip(Size size) {
    const bloomEnd = HeartIris._bloomEnd;
    final progress = animation.value;
    if (progress == 1) return Path()..addRect(Offset.zero & size);

    final bloom = Curves.easeOutCubic.transform(
      (progress / bloomEnd).clamp(0, 1),
    );
    final opening = Curves.easeInCubic.transform(
      ((progress - bloomEnd) / (1 - bloomEnd)).clamp(0, 1),
    );
    final center = size.center(Offset.zero);
    final covering = center.distance / Heart.innerRadius * 100;
    final bloomed = size.shortestSide * 0.86;
    final start = origin.topLeft + Heart.center * (origin.height / 100);
    return Heart.at(
      Offset.lerp(start, center, bloom)!,
      lerpDouble(lerpDouble(origin.height, bloomed, bloom), covering, opening)!,
    );
  }

  @override
  bool shouldReclip(_HeartClipper oldClipper) =>
      oldClipper.animation != animation || oldClipper.origin != origin;
}
