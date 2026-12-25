/// Texte non vide lu dans un JSON, sans les espaces autour, ou `null`.
String? readText(Object? json) {
  if (json is! String) return null;
  final text = json.trim();
  return text.isEmpty ? null : text;
}
