import 'package:flutter/widgets.dart';

import '../domain/surprise.dart';

/// Une photo ou un gif, toujours entier, décodé à la taille affichée.
class PictureView extends StatefulWidget {
  const PictureView(this.picture, {super.key, required this.onBroken});

  final PictureSurprise picture;

  /// Appelé si l'image ne peut pas être lue.
  final VoidCallback onBroken;

  @override
  State<PictureView> createState() => _PictureViewState();
}

class _PictureViewState extends State<PictureView> {
  static const _radius = BorderRadius.all(Radius.circular(22));
  static const _padding = EdgeInsets.fromLTRB(18, 60, 18, 32);

  ImageProvider? _provider;

  @override
  void didUpdateWidget(PictureView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.picture.asset != widget.picture.asset) _release();
  }

  /// Rend la mémoire de l'image : elles sont vues une seule fois par tour.
  void _release() {
    _provider?.evict();
    _provider = null;
  }

  @override
  void dispose() {
    _release();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final area = _padding.deflateSize(constraints.biggest);
      final pixels = area * MediaQuery.devicePixelRatioOf(context);
      final provider = _provider ??= ResizeImage(
        AssetImage(widget.picture.asset),
        width: pixels.width.round(),
        height: pixels.height.round(),
        policy: ResizeImagePolicy.fit,
      );
      return Padding(
        padding: _padding,
        child: Center(
          child: Image(
            image: provider,
            semanticLabel: widget.picture.animated ? 'Un gif' : 'Une photo',
            frameBuilder: (context, child, frame, isImmediate) =>
                AnimatedOpacity(
                  opacity: frame == null ? 0 : 1,
                  duration: Duration(milliseconds: isImmediate ? 0 : 260),
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      borderRadius: _radius,
                      boxShadow: [
                        BoxShadow(
                          color: Color(0x73100810),
                          offset: Offset(0, 18),
                          blurRadius: 40,
                        ),
                      ],
                    ),
                    child: ClipRRect(borderRadius: _radius, child: child),
                  ),
                ),
            errorBuilder: (context, _, _) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) widget.onBroken();
              });
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    },
  );
}
