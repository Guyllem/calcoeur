import 'dart:convert';

import '../../../core/numbers/calc_error.dart';
import '../../../core/numbers/decimal.dart';
import 'angle_unit.dart';
import 'expression_parser.dart';
import 'node.dart';
import 'token.dart';

/// Un calcul terminé, tel que l'historique le garde.
final class Calculation {
  Calculation(this.tokens, this.result, this.angleUnit);

  /// Relit un calcul écrit par [encode], ou `null` s'il est illisible.
  static Calculation? decode(String source) {
    try {
      if (jsonDecode(source) case {
        'tokens': final List<Object?> ids,
        'result': final String result,
        'angleUnit': final String unit,
      }) {
        return Calculation(
          [for (final id in ids) decodeToken(id! as String)!],
          Decimal.tryParse(result)!,
          AngleUnit.values.byName(unit),
        );
      }
    } on FormatException {
      return null;
    } on CalcError {
      return null;
    } on ArgumentError {
      return null;
    } on TypeError {
      return null;
    }
    return null;
  }

  final List<Token> tokens;
  final Decimal result;
  final AngleUnit angleUnit;

  late final Node expression = parseExpression(tokens);

  /// Vrai si le résultat dépend de l'unité d'angle.
  bool get usesAngles => tokens.any(isAngleFunction);

  String encode() => jsonEncode({
    'tokens': [for (final token in tokens) encodeToken(token)],
    'result': '$result',
    'angleUnit': angleUnit.name,
  });
}
