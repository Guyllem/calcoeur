import 'package:flutter/services.dart';

import '../../../core/personalization/personal_json.dart';
import '../domain/calculator_setup.dart';

/// Lit `calculator.json`. Illisible, il laisse l'app telle qu'elle est sans
/// personnalisation.
Future<CalculatorSetup> loadCalculatorSetup(AssetBundle bundle) async {
  final json = await loadPersonalJson<Map<String, Object?>>(
    bundle,
    'calculator',
  );
  return CalculatorSetup.fromJson(json ?? const {});
}
