import 'package:flutter/widgets.dart';

import '../../../../core/numbers/calc_error.dart';
import '../../../../core/theme/velvet.dart';

/// Ce que dit l'affichage pour chaque erreur.
extension CalcErrorMessage on CalcError {
  String get message => switch (this) {
    CalcError.divisionByZero => 'Division par zéro',
    CalcError.outOfDomain => 'Hors du domaine',
    CalcError.tooLarge => 'Nombre trop grand',
    CalcError.incomplete => 'Expression incomplète',
  };
}

/// Un message bref, à la place du résultat en direct. Il rapetisse plutôt que de
/// recouvrir la saisie.
class DisplayMessage extends StatelessWidget {
  const DisplayMessage(this.text, {super.key, this.isError = false});

  final String text;
  final bool isError;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    key: ValueKey(text),
    tween: Tween<double>(begin: 0, end: 1),
    duration: const Duration(milliseconds: 180),
    builder: (context, opacity, child) =>
        Opacity(opacity: opacity, child: child),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.bottomRight,
      child: Text(
        text,
        maxLines: 1,
        textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3),
        style: Velvet.text(18, color: isError ? Velvet.peach : Velvet.mist),
      ),
    ),
  );
}
