import 'package:flutter/widgets.dart';

import '../../../core/theme/velvet.dart';
import '../domain/surprise.dart';

/// Une photo ou un gif, toujours entier. Une photo est décodée à la taille
/// affichée ; Flutter décode toujours un gif dans sa taille d'origine.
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
  bool _isBroken = false;

  /// Rend la mémoire de l'image : elle ne reviendra pas de sitôt.
  @override
  void dispose() {
    _provider?.evict();
    super.dispose();
  }

  /// Signale l'échec une seule fois, même si l'image se redessine.
  void _reportBroken() {
    if (_isBroken) return;
    _isBroken = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onBroken();
    });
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
                          color: Velvet.shade,
                          offset: Offset(0, 18),
                          blurRadius: 40,
                        ),
                      ],
                    ),
                    child: ClipRRect(borderRadius: _radius, child: child),
                  ),
                ),
            errorBuilder: (context, _, _) {
              _reportBroken();
              return const SizedBox.shrink();
            },
          ),
        ),
      );
    },
  );
}
