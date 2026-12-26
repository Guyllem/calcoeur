import 'package:flutter/widgets.dart';

import '../../../../core/app_window.dart';

/// Garde pour l'app les glissements qui partent des bords de [child].
///
/// Android y verrait un geste retour : tirer le curseur depuis la fin de la
/// ligne ferait quitter la calculatrice. La bande est réservée tant que rien ne
/// s'ouvre par-dessus.
class EdgeDragArea extends StatefulWidget {
  const EdgeDragArea({super.key, required this.child});

  final Widget child;

  @override
  State<EdgeDragArea> createState() => _EdgeDragAreaState();
}

class _EdgeDragAreaState extends State<EdgeDragArea> {
  /// Le haut et le bas de la bande réservée, en pixels.
  (int, int) _band = (0, 0);

  void _reserve({required bool isCovered}) {
    if (!mounted) return;
    final box = context.findRenderObject()! as RenderBox;
    final area = box.localToGlobal(Offset.zero) & box.size;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final band = isCovered
        ? (0, 0)
        : ((area.top * ratio).round(), (area.bottom * ratio).round());
    if (band == _band) return;
    _band = band;
    AppWindow.reserveEdges(band.$1, band.$2);
  }

  @override
  Widget build(BuildContext context) {
    final isCovered = !(ModalRoute.isCurrentOf(context) ?? true);
    return LayoutBuilder(
      builder: (context, _) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _reserve(isCovered: isCovered),
        );
        return widget.child;
      },
    );
  }
}
