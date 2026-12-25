import 'package:flutter/widgets.dart';

import '../../../core/widgets/heart.dart';
import '../../../core/widgets/velvet_key.dart';
import 'surprise_controller.dart';
import 'surprise_scene.dart';

/// La touche cœur : son cœur quitte la touche pour ouvrir une surprise, puis y
/// revient.
class SurpriseKey extends StatefulWidget {
  const SurpriseKey(this.controller, {super.key});

  final SurpriseController controller;

  @override
  State<SurpriseKey> createState() => _SurpriseKeyState();
}

class _SurpriseKeyState extends State<SurpriseKey> {
  final _heart = GlobalKey();
  bool _isAway = false;

  Future<void> _open() async {
    if (_isAway) return;
    setState(() => _isAway = true);
    final surprise = await widget.controller.draw();
    if (mounted && surprise != null) {
      await openSurprise(
        context,
        surprise,
        origin: globalRectOf(_heart),
        replace: widget.controller.replace,
      );
    }
    if (mounted) setState(() => _isAway = false);
  }

  @override
  Widget build(BuildContext context) => VelvetKey(
    tone: KeyTone.heart,
    semanticLabel: 'Une surprise',
    actsOnRelease: true,
    onPressed: _open,
    label: Padding(
      padding: const EdgeInsets.all(4),
      child: Visibility.maintain(
        visible: !_isAway,
        child: HeartIcon(key: _heart, size: 31),
      ),
    ),
  );
}

/// La place à l'écran du widget qui porte [key].
Rect globalRectOf(GlobalKey key) {
  final box = key.currentContext!.findRenderObject()! as RenderBox;
  return Rect.fromPoints(
    box.localToGlobal(Offset.zero),
    box.localToGlobal(box.size.bottomRight(Offset.zero)),
  );
}
