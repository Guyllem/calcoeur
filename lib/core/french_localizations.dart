import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Les rares textes que Flutter ajoute de lui-même, en français.
///
/// Déclarer le français compte surtout pour TalkBack, qui choisit sa voix selon
/// la langue de l'app.
final class FrenchLocalizations extends DefaultMaterialLocalizations {
  const FrenchLocalizations();

  static const locale = Locale('fr');
  static const List<LocalizationsDelegate<Object>> delegates = [
    _FrenchDelegate<MaterialLocalizations>(FrenchLocalizations()),
    _FrenchDelegate<CupertinoLocalizations>(DefaultCupertinoLocalizations()),
  ];

  @override
  String get backButtonTooltip => 'Retour';

  @override
  String get bottomSheetLabel => 'Fenêtre';

  @override
  String get closeButtonTooltip => 'Fermer';

  @override
  String get dialogLabel => 'Fenêtre';

  @override
  String get modalBarrierDismissLabel => 'Fermer';

  @override
  String get moreButtonTooltip => 'Plus';

  @override
  String get scrimLabel => 'Fermer';

  @override
  String scrimOnTapHint(String modalRouteContentName) => 'Fermer';
}

class _FrenchDelegate<T extends Object> extends LocalizationsDelegate<T> {
  const _FrenchDelegate(this._strings);

  final T _strings;

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == FrenchLocalizations.locale.languageCode;

  @override
  Future<T> load(Locale locale) => SynchronousFuture(_strings);

  @override
  bool shouldReload(_FrenchDelegate<T> old) => false;
}
