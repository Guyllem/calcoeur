import '../../../core/numbers/calc_error.dart';
import '../../../core/numbers/decimal.dart';
import 'angle_unit.dart';
import 'decimal_series.dart';

/// Décimales gardées pour ramener un angle dans le premier huitième de tour.
const int _angleDecimals = 200;
const int _maxAngleMagnitude = 79;
const int _noiseDigits = 90;

final BigInt _halfTurnInRadians = BigInt.parse(
  '31415926535897932384626433832795028841971693993751058209749445923078164062'
  '86208998628034825342117067982148086513282306647093844609550582231725359408'
  '12848111745028410270193852110555964462294895493038196',
);
final BigInt _halfTurnInDegrees =
    BigInt.from(180) * BigInt.from(10).pow(_angleDecimals);

/// Au-delà, une puissance entière passe par l'exponentielle, plus précise que
/// de longues élévations successives.
final Decimal _maxRepeatedExponent = Decimal.fromInt(10000);

/// Retire les derniers chiffres, touchés par les arrondis intermédiaires : les
/// résultats exacts, comme sin(30°) ou log(1000), le redeviennent.
Decimal _settle(Decimal x) => x.round(94);

/// Reconnaît un entier derrière un bruit d'arrondi, comme dans `1 ÷ 3 × 9`.
Decimal _snap(Decimal x) {
  if (x.isInteger) return x;
  final rounded = x.round(_noiseDigits);
  return rounded.isInteger ? rounded : x;
}

Decimal sqrt(Decimal x) {
  if (x.isNegative) throw CalcError.outOfDomain;
  return _settle(rawSqrt(x));
}

Decimal cbrt(Decimal x) => root(x, Decimal.fromInt(3));

/// Racine de [x] d'indice [index] ; un indice impair accepte un [x] négatif.
Decimal root(Decimal x, Decimal index) {
  final degree = _snap(index);
  if (degree.isZero || x.isNegative && !_isOdd(degree)) {
    throw CalcError.outOfDomain;
  }
  if (x.isZero) return pow(x, degree);
  final result = _settle(rawExp(rawLn(x.abs()) / degree));
  return x.isNegative ? -result : result;
}

Decimal pow(Decimal base, Decimal exponent) {
  final power = _snap(exponent);
  if (power.isZero) return Decimal.one;
  if (base.isZero) {
    return power.isNegative ? throw CalcError.divisionByZero : base;
  }
  if (base.isNegative && !power.isInteger) throw CalcError.outOfDomain;
  if (power.isInteger && power.abs() <= _maxRepeatedExponent) {
    final factor = power.isNegative ? Decimal.one / base : base;
    return _repeatedProduct(factor, power.toBigInt().toInt().abs());
  }
  final result = _settle(rawExp(rawLn(base.abs()) * power));
  return base.isNegative && _isOdd(power) ? -result : result;
}

Decimal _repeatedProduct(Decimal base, int count) {
  if (count == 1) return base;
  final half = _repeatedProduct(base, count ~/ 2);
  return count.isEven ? half * half : half * half * base;
}

bool _isOdd(Decimal x) => x.exponent == 0 && x.mantissa.isOdd;

Decimal exp(Decimal x) => _settle(rawExp(x));

Decimal ln(Decimal x) => _settle(_ln(x));

Decimal log10(Decimal x) => _settle(_ln(x) / rawLn(Decimal.ten));

Decimal _ln(Decimal x) => x.sign > 0 ? rawLn(x) : throw CalcError.outOfDomain;

Decimal sin(Decimal x, AngleUnit unit) {
  final (:quarters, :rest) = _reduceAngle(x, unit);
  return _settle(_sine(quarters, rest));
}

Decimal cos(Decimal x, AngleUnit unit) {
  final (:quarters, :rest) = _reduceAngle(x, unit);
  return _settle(_sine(quarters + 1, rest));
}

Decimal tan(Decimal x, AngleUnit unit) {
  final (:quarters, :rest) = _reduceAngle(x, unit);
  final cosine = _sine(quarters + 1, rest);
  if (cosine.isZero) throw CalcError.outOfDomain;
  return _settle(_sine(quarters, rest) / cosine);
}

/// Décompose un angle en quarts de tour (modulo 4) et un reste en radians d'au
/// plus un huitième de tour.
///
/// Un reste infime devant l'angle vient de l'arrondi de π : il devient zéro,
/// pour que sin(π) vaille 0.
({int quarters, Decimal rest}) _reduceAngle(Decimal x, AngleUnit unit) {
  if (x.magnitude > _maxAngleMagnitude) throw CalcError.tooLarge;
  final inDegrees = unit == AngleUnit.degrees;
  final halfTurn = inDegrees ? _halfTurnInDegrees : _halfTurnInRadians;
  final angle = toFixed(x, _angleDecimals);
  final eighths = angle * BigInt.from(4) ~/ halfTurn;
  final quarters = (eighths + BigInt.from(x.sign)) ~/ BigInt.two;

  var rest = x;
  if (quarters != BigInt.zero) {
    final excess = angle - quarters * halfTurn ~/ BigInt.two;
    rest = Decimal(excess, -_angleDecimals);
    if (rest.magnitude < x.magnitude - _noiseDigits) rest = Decimal.zero;
  }
  return (
    quarters: (quarters % BigInt.from(4)).toInt(),
    rest: inDegrees ? rest * Decimal.pi / Decimal.fromInt(180) : rest,
  );
}

/// Sinus de [quarters] quarts de tour plus [rest] radians.
Decimal _sine(int quarters, Decimal rest) {
  final square = -rest * rest;
  final value = quarters.isEven
      ? rest * factorialSeries(square, (n) => 2 * n * (2 * n + 1))
      : factorialSeries(square, (n) => (2 * n - 1) * 2 * n);
  return quarters % 4 < 2 ? value : -value;
}

Decimal asin(Decimal x, AngleUnit unit) {
  final sine = _snap(x);
  final cosine = _complement(sine);
  if (cosine.isZero) return _fromRadians(sine * Decimal.pi / Decimal.two, unit);
  return _fromRadians(rawAtan(sine / cosine), unit);
}

Decimal acos(Decimal x, AngleUnit unit) {
  final cosine = _snap(x);
  final sine = _complement(cosine);
  if (cosine == -Decimal.one) return _fromRadians(Decimal.pi, unit);
  final halfAngle = rawAtan(sine / (Decimal.one + cosine));
  return _fromRadians(Decimal.two * halfAngle, unit);
}

Decimal atan(Decimal x, AngleUnit unit) => _fromRadians(rawAtan(x), unit);

/// √(1 − x²), en facteurs pour rester précis près de 1.
Decimal _complement(Decimal x) {
  if (x.abs() > Decimal.one) throw CalcError.outOfDomain;
  return rawSqrt((Decimal.one - x) * (Decimal.one + x));
}

Decimal _fromRadians(Decimal angle, AngleUnit unit) => _settle(
  unit == AngleUnit.radians ? angle : angle * Decimal.fromInt(180) / Decimal.pi,
);

Decimal sinh(Decimal x) => _settle(_sinh(x));

Decimal cosh(Decimal x) => _settle(_cosh(x));

/// Au-delà de 150, l'écart à 1 dépasse la précision conservée.
Decimal tanh(Decimal x) => x.abs() > Decimal.fromInt(150)
    ? Decimal.fromInt(x.sign)
    : _settle(_sinh(x) / _cosh(x));

/// Près de zéro, la série évite de soustraire deux exponentielles voisines.
Decimal _sinh(Decimal x) => x.abs() < Decimal.one
    ? x * factorialSeries(x * x, (n) => 2 * n * (2 * n + 1))
    : _halfExp(x) - _halfExp(-x);

Decimal _cosh(Decimal x) => _halfExp(x) + _halfExp(-x);

/// eˣ ÷ 2, sans dépasser la limite quand seul eˣ la dépasse.
Decimal _halfExp(Decimal x) {
  final root = rawExp(x / Decimal.two);
  return root / Decimal.two * root;
}

Decimal asinh(Decimal x) {
  if (x.abs() < Decimal.one) {
    return _settle(_atanh(x / rawSqrt(Decimal.one + x * x)));
  }
  final result = _settle(_lnOfSum(x.abs(), Decimal.one));
  return x.isNegative ? -result : result;
}

Decimal acosh(Decimal x) {
  final cosine = _snap(x);
  if (cosine < Decimal.one) throw CalcError.outOfDomain;
  if (cosine > Decimal.two) return _settle(_lnOfSum(cosine, -Decimal.one));
  final ratio = (cosine - Decimal.one) / (cosine + Decimal.one);
  return _settle(Decimal.two * _atanh(rawSqrt(ratio)));
}

/// ln(x + √(x² + [offset])), sans calculer x², qui pourrait être trop grand.
Decimal _lnOfSum(Decimal x, Decimal offset) =>
    rawLn(x) + rawLn(Decimal.one + rawSqrt(Decimal.one + offset / x / x));

Decimal atanh(Decimal x) {
  final tangent = _snap(x);
  if (tangent.abs() >= Decimal.one) throw CalcError.outOfDomain;
  return _settle(_atanh(tangent));
}

Decimal _atanh(Decimal x) => x.magnitude < -1
    ? x * inverseSeries(x * x)
    : rawLn((Decimal.one + x) / (Decimal.one - x)) / Decimal.two;

Decimal factorial(Decimal n) => permutations(n, n);

/// Nombre de façons de choisir [k] éléments parmi [n], sans ordre.
Decimal combinations(Decimal n, Decimal k) {
  final total = _toCount(n);
  var chosen = _toCount(k);
  if (chosen > total) return Decimal.zero;
  if (chosen > total - chosen) chosen = total - chosen;
  var result = BigInt.one;
  for (var i = BigInt.one; i <= chosen; i += BigInt.one) {
    result = _checkSize(result * (total - chosen + i) ~/ i);
  }
  return Decimal(result);
}

/// Nombre de façons d'aligner [k] éléments pris parmi [n].
Decimal permutations(Decimal n, Decimal k) {
  final total = _toCount(n);
  final chosen = _toCount(k);
  if (chosen > total) return Decimal.zero;
  var result = BigInt.one;
  for (var i = BigInt.zero; i < chosen; i += BigInt.one) {
    result = _checkSize(result * (total - i));
  }
  return Decimal(result);
}

BigInt _toCount(Decimal x) {
  final count = _snap(x);
  if (count.isNegative || !count.isInteger) throw CalcError.outOfDomain;
  return count.toBigInt();
}

final BigInt _limit = BigInt.from(10).pow(309);

/// Interrompt un dénombrement dès qu'il dépasse la limite : il ne fait ensuite
/// que croître.
BigInt _checkSize(BigInt value) =>
    value < _limit ? value : throw CalcError.tooLarge;
