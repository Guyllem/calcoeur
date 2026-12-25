import 'package:flutter/material.dart';

import '../../../../core/theme/velvet.dart';
import '../../../../core/widgets/touch_shield.dart';

/// Le menu d'un appui long sur l'affichage : copier et coller. Toucher ailleurs
/// le referme, et une touche du clavier agit quand même.
class ClipboardMenu extends StatelessWidget {
  const ClipboardMenu({
    super.key,
    required this.anchor,
    required this.onCopy,
    required this.onPaste,
  });

  /// L'écart entre le doigt et le menu, qui s'ouvre au-dessus s'il a la place.
  static const _distance = Offset(0, 14);
  static const _margin = 8.0;

  /// Le point touché.
  final Offset anchor;

  /// Copie, ou `null` s'il n'y a rien à copier.
  final VoidCallback? onCopy;
  final VoidCallback onPaste;

  @override
  Widget build(BuildContext context) {
    final position = anchor - const Offset(_margin, 0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: _margin),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(
          anchorAbove: position - _distance,
          anchorBelow: position + _distance,
        ),
        child: TapRegion(
          onTapOutside: (_) => ContextMenuController.removeAny(),
          consumeOutsideTaps: true,
          child: Material(
            color: Velvet.plum,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (onCopy case final onCopy?)
                  _MenuButton('Copier', onPressed: onCopy),
                _MenuButton('Coller', onPressed: onPaste),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuButton extends StatelessWidget {
  const _MenuButton(this.label, {required this.onPressed});

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () {
      TouchShield.raise(context);
      onPressed();
    },
    child: SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Center(
          child: Text(label, style: Velvet.text(16, weight: FontWeight.w600)),
        ),
      ),
    ),
  );
}
