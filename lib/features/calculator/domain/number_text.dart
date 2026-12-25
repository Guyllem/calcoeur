import '../../../core/numbers/decimal.dart';

/// L'écriture d'un nombre pour l'affichage.
///
/// Au plus [maxDigits] chiffres significatifs, puis notation scientifique pour
/// les nombres très grands ou très petits.
final class NumberText {
  const NumberText._(
    this.isNegative,
    this.integer,
    this.fraction, [
    this.exponent,
  ]);

  factory NumberText.of(Decimal value) {
    final rounded = value.round(maxDigits);
    final digits = rounded.mantissa.abs().toString();
    final magnitude = rounded.magnitude;
    if (magnitude >= maxDigits || magnitude < _smallestMagnitude) {
      return NumberText._(
        value.isNegative,
        digits[0],
        digits.substring(1),
        magnitude,
      );
    }
    final integerLength = magnitude + 1;
    if (integerLength <= 0) {
      return NumberText._(value.isNegative, '0', '0' * -integerLength + digits);
    }
    if (integerLength >= digits.length) {
      return NumberText._(
        value.isNegative,
        digits.padRight(integerLength, '0'),
        '',
      );
    }
    return NumberText._(
      value.isNegative,
      digits.substring(0, integerLength),
      digits.substring(integerLength),
    );
  }

  static const maxDigits = 12;
  static const _smallestMagnitude = -6;

  final bool isNegative;
  final String integer;
  final String fraction;

  /// La puissance de dix en notation scientifique, sinon `null`.
  final int? exponent;

  bool get isScientific => exponent != null;

  /// Écriture sur une ligne, relisible par un tableur : `-1234,5`, `1,5E20`.
  String get plain => [
    if (isNegative) '-',
    integer,
    if (fraction.isNotEmpty) ',$fraction',
    if (isScientific) 'E$exponent',
  ].join();
}
