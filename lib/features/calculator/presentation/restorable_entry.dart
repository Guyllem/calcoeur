import 'package:flutter/widgets.dart';

import '../../../core/numbers/decimal.dart';
import '../domain/entry.dart';
import '../domain/token.dart';

/// La saisie, qu'Android garde s'il doit fermer l'app en arrière-plan.
class RestorableEntry extends RestorableValue<Entry> {
  @override
  Entry createDefaultValue() => const Entry.empty();

  @override
  void didUpdateValue(Entry? oldValue) => notifyListeners();

  @override
  Entry fromPrimitives(Object? data) {
    final [result as String, ...ids] = data! as List<Object?>;
    final entry = const Entry.empty().insertAll([
      for (final id in ids) ?decodeToken(id! as String),
    ]);
    final value = Decimal.tryParse(result);
    return value == null ? entry : entry.answer(value);
  }

  @override
  Object toPrimitives() => [
    '${value.result ?? ''}',
    for (final token in value.tokens) encodeToken(token),
  ];
}
