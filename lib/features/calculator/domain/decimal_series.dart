/// Noyaux de calcul des fonctions décimales, réservés à `decimal_functions`.
///
/// Les séries se calculent en virgule fixe, sur des entiers à [_guard]
/// décimales : une vingtaine de plus que la précision des [Decimal].
library;

import 'dart:math' as math;

import '../../../core/numbers/calc_error.dart';
import '../../../core/numbers/decimal.dart';

const int _guard = 120;
final BigInt _unit = BigInt.from(10).pow(_guard);
final BigInt _ln10 = BigInt.parse(
  '2302585092994045684017991454684364207601101488628772976033327900967572609'
  '677352480235997205089598298341967784042286248633',
);

/// Partie entière de [x] × 10^[decimals].
BigInt toFixed(Decimal x, [int decimals = _guard]) =>
    Decimal(x.mantissa, x.exponent + decimals).toBigInt();

/// Somme des tⁿ ÷ (d(1) × … × d(n)), où d est [divisor], pour [t] modéré.
///
/// Selon le diviseur, elle donne l'exponentielle, le sinus ou le cosinus.
Decimal factorialSeries(Decimal t, int Function(int n) divisor) =>
    Decimal(_factorialSeries(toFixed(t), divisor), -_guard);

BigInt _factorialSeries(BigInt t, int Function(int n) divisor) {
  var term = _unit;
  var sum = _unit;
  for (var n = 1; term != BigInt.zero; n++) {
    term = term * t ~/ (_unit * BigInt.from(divisor(n)));
    sum += term;
  }
  return sum;
}

/// Somme des tⁿ ÷ (2n + 1), pour [t] petit : atanh(x) = x × S(x²) et
/// atan(x) = x × S(−x²).
Decimal inverseSeries(Decimal t) {
  final ratio = toFixed(t);
  var power = _unit;
  var sum = _unit;
  for (var n = 1; power != BigInt.zero; n++) {
    power = power * ratio ~/ _unit;
    sum += power ~/ BigInt.from(2 * n + 1);
  }
  return Decimal(sum, -_guard);
}

/// eˣ : on isole la puissance de dix, puis on développe le reste en série.
Decimal rawExp(Decimal x) {
  if (x.magnitude > 5) {
    return x.isNegative ? Decimal.zero : throw CalcError.tooLarge;
  }
  final fixed = toFixed(x);
  final rest = _factorialSeries(fixed.remainder(_ln10), (n) => n);
  return Decimal(rest, (fixed ~/ _ln10).toInt() - _guard);
}

/// ln(x) pour [x] strictement positif.
///
/// Près de 1, la série suffit et garde toute la précision relative. Ailleurs,
/// elle corrige l'estimation obtenue en `double`.
Decimal rawLn(Decimal x) {
  Decimal nearOne(Decimal x) {
    final ratio = (x - Decimal.one) / (x + Decimal.one);
    return Decimal.two * ratio * inverseSeries(ratio * ratio);
  }

  if (x.magnitude.abs() <= 1 && math.log(x.toDouble()).abs() < 0.1) {
    return nearOne(x);
  }
  final leading = Decimal(x.mantissa, x.exponent - x.magnitude);
  final estimate = _fromDouble(math.log(leading.toDouble()));
  return Decimal.fromInt(x.magnitude) * Decimal(_ln10, -_guard) +
      estimate +
      nearOne(leading * rawExp(-estimate));
}

/// √x pour [x] positif, par la méthode de Newton en partant du `double`.
Decimal rawSqrt(Decimal x) {
  if (x.isZero) return x;
  final shift = x.magnitude ~/ 2;
  final leading = Decimal(x.mantissa, x.exponent - 2 * shift);
  var root = _fromDouble(math.sqrt(leading.toDouble()));
  for (var digits = 15; digits < Decimal.precision; digits *= 2) {
    root = (root + leading / root) / Decimal.two;
  }
  return Decimal(root.mantissa, root.exponent + shift);
}

/// atan(x) en radians, ramené près de zéro par quatre bissections de l'angle.
Decimal rawAtan(Decimal x) {
  if (x.abs() > Decimal.one) {
    final quarterTurn = Decimal.pi / Decimal.two;
    return (x.isNegative ? -quarterTurn : quarterTurn) -
        rawAtan(Decimal.one / x);
  }
  var ratio = x;
  for (var i = 0; i < 4; i++) {
    ratio /= Decimal.one + rawSqrt(Decimal.one + ratio * ratio);
  }
  return Decimal.fromInt(16) * ratio * inverseSeries(-ratio * ratio);
}

Decimal _fromDouble(double value) => Decimal.tryParse(value.toString())!;
