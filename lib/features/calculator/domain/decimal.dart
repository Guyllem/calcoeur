import 'dart:math' as math;

import 'calc_error.dart';

/// Nombre décimal immuable, conservé avec [precision] chiffres significatifs.
///
/// Il vaut `mantissa × 10^exponent`. La forme est normalisée, sans zéro à la
/// fin de la mantisse : deux nombres égaux ont toujours la même écriture.
final class Decimal implements Comparable<Decimal> {
  const Decimal._(this.mantissa, this.exponent, this.magnitude);

  /// Construit `mantissa × 10^exponent`, arrondi à [precision] chiffres.
  ///
  /// Lance [CalcError.tooLarge] à partir de 10^309 ; un nombre plus petit que
  /// 10^-9999 devient zéro.
  factory Decimal(BigInt mantissa, [int exponent = 0]) =>
      Decimal._rounded(mantissa, exponent, precision);

  factory Decimal._rounded(BigInt mantissa, int exponent, int digits) {
    if (mantissa == BigInt.zero) return zero;
    final excess = _digitCount(mantissa) - digits;
    if (excess > 0) {
      final half = _powerOfTen(excess) ~/ BigInt.two;
      final shifted = mantissa.isNegative ? mantissa - half : mantissa + half;
      mantissa = shifted ~/ _powerOfTen(excess);
      exponent += excess;
    }
    if (mantissa.isEven) {
      for (var zeros = 64; zeros > 0; zeros ~/= 2) {
        if (mantissa.remainder(_powerOfTen(zeros)) == BigInt.zero) {
          mantissa ~/= _powerOfTen(zeros);
          exponent += zeros;
        }
      }
    }
    final magnitude = exponent + _digitCount(mantissa) - 1;
    if (magnitude > _maxMagnitude) throw CalcError.tooLarge;
    if (magnitude < _minMagnitude) return zero;
    return Decimal._(mantissa, exponent, magnitude);
  }

  factory Decimal.fromInt(int value) => Decimal(BigInt.from(value));

  /// Lit une notation machine comme `-12.5e3`, `.5` ou `5.`.
  ///
  /// Rend `null` si l'écriture est invalide ; les limites de grandeur sont
  /// celles du constructeur. Les chiffres au-delà du double de [precision] sont
  /// ignorés, pour qu'un collage démesuré reste instantané.
  static Decimal? tryParse(String source) {
    final match = _notation.firstMatch(source);
    if (match == null) return null;
    final [whole, ...fraction] = match[2]!.split('.');
    final decimals = fraction.join();
    final digits = '$whole$decimals'.replaceFirst(_leadingZeros, '');
    final kept = math.min(digits.length, 2 * precision);
    final exponent = BigInt.parse(match[3] ?? '0').toInt();
    return Decimal(
      BigInt.parse('${match[1]}0${digits.substring(0, kept)}'),
      exponent.clamp(-_exponentLimit, _exponentLimit) +
          digits.length -
          kept -
          decimals.length,
    );
  }

  /// Nombre de chiffres significatifs conservés.
  static const int precision = 100;

  static const int _maxMagnitude = 308;
  static const int _minMagnitude = -9999;
  static const int _cancellationDigits = 90;
  static const int _exponentLimit = 1000000000;

  static final RegExp _notation = RegExp(
    r'^(-?)([0-9]+\.?[0-9]*|\.[0-9]+)(?:[eE]([+-]?[0-9]+))?$',
  );
  static final RegExp _leadingZeros = RegExp('^0+');

  static const double _digitsPerBit = 0.30102999566398120;
  static final List<BigInt> _powersOfTen = [
    for (var i = 0; i <= 3 * precision; i++) BigInt.from(10).pow(i),
  ];

  static final Decimal zero = Decimal._(BigInt.zero, 0, 0);
  static final Decimal one = Decimal.fromInt(1);
  static final Decimal two = Decimal.fromInt(2);
  static final Decimal ten = Decimal.fromInt(10);
  static final Decimal pi = tryParse(
    '3.14159265358979323846264338327950288419716939937510'
    '58209749445923078164062862089986280348253421170679821480865',
  )!;
  static final Decimal e = tryParse(
    '2.71828182845904523536028747135266249775724709369995'
    '95749669676277240766303535475945713821785251664274274663919',
  )!;

  final BigInt mantissa;
  final int exponent;

  /// Rang du premier chiffre : 0 pour 5, 3 pour 1234, -2 pour 0,01.
  final int magnitude;

  int get sign => mantissa.sign;
  bool get isZero => mantissa == BigInt.zero;
  bool get isNegative => mantissa.isNegative;
  bool get isInteger => exponent >= 0;

  /// Somme arrondie. Un résultat infime devant les opérandes n'est que le
  /// résidu d'arrondis précédents (`1 ÷ 3 × 3 − 1`) : il est ramené à zéro.
  Decimal operator +(Decimal other) {
    if (isZero) return other;
    if (other.isZero) return this;
    final (large, small) = magnitude < other.magnitude
        ? (other, this)
        : (this, other);
    if (large.magnitude - small.magnitude > precision + 1) return large;
    final scale = math.min(exponent, other.exponent);
    final sum = Decimal(_mantissaAt(scale) + other._mantissaAt(scale), scale);
    final noise = Decimal._(
      large.mantissa,
      large.exponent - _cancellationDigits,
      large.magnitude - _cancellationDigits,
    );
    return sum.abs() < noise.abs() ? zero : sum;
  }

  Decimal operator -(Decimal other) => this + -other;

  Decimal operator *(Decimal other) =>
      Decimal(mantissa * other.mantissa, exponent + other.exponent);

  Decimal operator /(Decimal other) {
    if (other.isZero) throw CalcError.divisionByZero;
    final shift = precision + 1 + _digitCount(other.mantissa);
    return Decimal(
      mantissa * _powerOfTen(shift) ~/ other.mantissa,
      exponent - other.exponent - shift,
    );
  }

  Decimal operator -() => Decimal._(-mantissa, exponent, magnitude);

  Decimal abs() => isNegative ? -this : this;

  /// Reste exact de la division entière, du signe du dividende.
  Decimal remainder(Decimal other) {
    if (other.isZero) throw CalcError.divisionByZero;
    if (magnitude < other.magnitude) return this;
    final shift = exponent - other.exponent;
    if (shift <= 0) {
      final divisor = other._mantissaAt(exponent);
      return Decimal(mantissa.remainder(divisor), exponent);
    }
    final divisor = other.mantissa.abs();
    final scale = BigInt.from(10).modPow(BigInt.from(shift), divisor);
    return Decimal((mantissa * scale).remainder(divisor), other.exponent);
  }

  /// Arrondi à [digits] chiffres significatifs, moitié loin de zéro.
  Decimal round(int digits) => Decimal._rounded(mantissa, exponent, digits);

  /// Partie entière, coupée vers zéro.
  Decimal truncate() => isInteger ? this : Decimal(toBigInt());

  /// Partie entière, coupée vers zéro.
  BigInt toBigInt() {
    if (magnitude < 0) return BigInt.zero;
    return isInteger ? _mantissaAt(0) : mantissa ~/ _powerOfTen(-exponent);
  }

  /// Double le plus proche, infini au-delà de sa capacité.
  double toDouble() => double.parse(toString());

  BigInt _mantissaAt(int scale) => mantissa * _powerOfTen(exponent - scale);

  static BigInt _powerOfTen(int power) => power < _powersOfTen.length
      ? _powersOfTen[power]
      : BigInt.from(10).pow(power);

  static int _digitCount(BigInt value) {
    final magnitude = value.abs();
    final digits = ((magnitude.bitLength - 1) * _digitsPerBit).floor() + 1;
    return magnitude < _powerOfTen(digits) ? digits : digits + 1;
  }

  @override
  int compareTo(Decimal other) {
    if (sign != other.sign) return sign.compareTo(other.sign);
    if (magnitude != other.magnitude) {
      return sign * magnitude.compareTo(other.magnitude);
    }
    final scale = math.min(exponent, other.exponent);
    return _mantissaAt(scale).compareTo(other._mantissaAt(scale));
  }

  bool operator <(Decimal other) => compareTo(other) < 0;
  bool operator <=(Decimal other) => compareTo(other) <= 0;
  bool operator >(Decimal other) => compareTo(other) > 0;
  bool operator >=(Decimal other) => compareTo(other) >= 0;

  @override
  bool operator ==(Object other) =>
      other is Decimal &&
      exponent == other.exponent &&
      mantissa == other.mantissa;

  @override
  int get hashCode => Object.hash(mantissa, exponent);

  /// Forme canonique, que [tryParse] relit à l'identique.
  @override
  String toString() {
    final sign = isNegative ? '-' : '';
    final digits = mantissa.abs().toString();
    if (magnitude < -6 || magnitude > 20) {
      final decimals = digits.length > 1 ? '.${digits.substring(1)}' : '';
      return '$sign${digits[0]}${decimals}e$magnitude';
    }
    if (isInteger) return '$sign$digits${'0' * exponent}';
    final padded = digits.padLeft(1 - exponent, '0');
    final point = padded.length + exponent;
    return '$sign${padded.substring(0, point)}.${padded.substring(point)}';
  }
}
