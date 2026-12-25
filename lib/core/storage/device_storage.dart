import 'package:shared_preferences/shared_preferences.dart';

/// Ce que l'app retient sur le téléphone.
///
/// Un stockage en panne ne gêne jamais l'app : il se comporte comme s'il était
/// vide.
final class DeviceStorage {
  DeviceStorage([this._injected]);

  final SharedPreferencesAsync? _injected;

  late final _preferences = _injected ?? SharedPreferencesAsync();

  Future<String?> readText(String key) =>
      _guard(() => _preferences.getString(key));

  Future<List<String>?> readTexts(String key) =>
      _guard(() => _preferences.getStringList(key));

  /// Retient [value], ou oublie ce qui était retenu si elle est `null`.
  Future<void> writeText(String key, String? value) => _guard(
    () => value == null
        ? _preferences.remove(key)
        : _preferences.setString(key, value),
  );

  Future<void> writeTexts(String key, List<String> values) =>
      _guard(() => _preferences.setStringList(key, values));

  Future<T?> _guard<T>(Future<T?> Function() access) async {
    try {
      return await access();
    } catch (_) {
      return null;
    }
  }
}
