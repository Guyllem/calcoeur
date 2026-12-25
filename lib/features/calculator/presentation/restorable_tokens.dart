import 'package:flutter/widgets.dart';

import '../domain/token.dart';

/// La saisie, qu'Android garde s'il doit fermer l'app en arrière-plan.
class RestorableTokens extends RestorableValue<List<Token>> {
  @override
  List<Token> createDefaultValue() => const [];

  @override
  void didUpdateValue(List<Token>? oldValue) => notifyListeners();

  @override
  List<Token> fromPrimitives(Object? data) => [
    for (final id in data! as List<Object?>) ?decodeToken(id! as String),
  ];

  @override
  Object toPrimitives() => [for (final token in value) encodeToken(token)];
}
