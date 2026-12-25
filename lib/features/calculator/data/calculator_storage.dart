import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/numbers/calc_error.dart';
import '../../../core/numbers/decimal.dart';
import '../../../core/storage/device_storage.dart';
import '../domain/angle_unit.dart';
import '../domain/calculation.dart';

/// Ce que la calculatrice retrouve au lancement.
typedef SavedCalculator = ({
  AngleUnit? angleUnit,
  Decimal? memory,
  List<Calculation> history,
});

/// Retient l'unité d'angle, la mémoire et l'historique d'un lancement à l'autre.
///
/// Une valeur illisible est ignorée : elle ne doit jamais gêner le lancement.
final class CalculatorStorage {
  CalculatorStorage([SharedPreferencesAsync? preferences])
    : _storage = DeviceStorage(preferences);

  static const _angleUnitKey = 'calculator.angleUnit';
  static const _memoryKey = 'calculator.memory';
  static const _historyKey = 'calculator.history';

  final DeviceStorage _storage;

  Future<SavedCalculator> load() async {
    final (unit, memory, history) = await (
      _storage.readText(_angleUnitKey),
      _storage.readText(_memoryKey),
      _storage.readTexts(_historyKey),
    ).wait;
    return (
      angleUnit: AngleUnit.values.asNameMap()[unit],
      memory: memory == null ? null : _readDecimal(memory),
      history: [
        for (final source in history ?? const <String>[])
          ?Calculation.decode(source),
      ],
    );
  }

  Future<void> saveAngleUnit(AngleUnit unit) =>
      _storage.writeText(_angleUnitKey, unit.name);

  Future<void> saveMemory(Decimal? memory) =>
      _storage.writeText(_memoryKey, memory?.toString());

  Future<void> saveHistory(List<Calculation> history) => _storage.writeTexts(
    _historyKey,
    [for (final calculation in history) calculation.encode()],
  );

  Decimal? _readDecimal(String source) {
    try {
      return Decimal.tryParse(source);
    } on CalcError {
      return null;
    }
  }
}
