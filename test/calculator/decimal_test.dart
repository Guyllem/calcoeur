import 'package:calcoeur/features/calculator/domain/calc_error.dart';
import 'package:calcoeur/features/calculator/domain/decimal.dart';
import 'package:flutter_test/flutter_test.dart';

Decimal d(String source) => Decimal.tryParse(source)!;

void main() {
  group('lecture et écriture', () {
    test('accepte la notation machine', () {
      expect(d('-12.5e3'), Decimal.fromInt(-12500));
      expect(d('.5'), Decimal(BigInt.from(5), -1));
      expect(d('5.'), Decimal.fromInt(5));
      expect(d('1E+2'), Decimal.fromInt(100));
      expect(d('007.10'), Decimal(BigInt.from(71), -1));
      expect(d('-0.000'), Decimal.zero);
    });

    test('rend null pour une écriture invalide', () {
      for (final source in [
        '',
        '.',
        '-',
        'e5',
        '1e',
        '1e+',
        '1,5',
        '1.2.3',
        ' 1',
        '--1',
        '0x10',
        'NaN',
        '١',
      ]) {
        expect(Decimal.tryParse(source), isNull, reason: '« $source »');
      }
    });

    test('écrit une forme lisible', () {
      const forms = {
        '0': '0',
        '-1250e-2': '-12.5',
        '12e3': '12000',
        '5e-1': '0.5',
        '-123e-6': '-0.000123',
        '1e20': '100000000000000000000',
        '1e21': '1e21',
        '-1234e30': '-1.234e33',
        '1e-7': '1e-7',
      };
      forms.forEach((source, form) => expect(d(source).toString(), form));
    });

    test('se relit à l\'identique', () {
      for (final value in [
        Decimal.zero,
        Decimal.pi,
        -Decimal.e,
        Decimal.one / Decimal.fromInt(7),
        d('-1.5e-9999'),
        d('9.99e308'),
        d('${'123456789' * 11}e-50'),
      ]) {
        expect(Decimal.tryParse(value.toString()), value);
      }
    });

    test('un exposant démesuré ne déborde pas', () {
      expect(
        () => Decimal.tryParse('1e99999999999999999999'),
        throwsA(CalcError.tooLarge),
      );
      expect(d('1e-99999999999999999999'), Decimal.zero);
      expect(d('0e99999999999999999999'), Decimal.zero);
    });
  });

  group('forme normale', () {
    test('retire les zéros de fin', () {
      final value = Decimal(BigInt.from(120000), -2);
      expect(value.mantissa, BigInt.from(12));
      expect(value.exponent, 2);
      expect(value, Decimal.fromInt(1200));
      expect(value.hashCode, Decimal.fromInt(1200).hashCode);
      expect(Decimal(BigInt.zero, 50).exponent, 0);
    });

    test('garde 100 chiffres significatifs, au plus proche', () {
      expect(d('0.${'4' * 100}5'), d('0.${'4' * 99}5'));
      expect(d('9' * 101), d('1e101'));
      expect(d('-${'9' * 101}'), d('-1e101'));
      expect(d('1${'0' * 99}4'), d('1e100'));
    });

    test('décrit le nombre', () {
      expect(d('5').magnitude, 0);
      expect(d('-1234').magnitude, 3);
      expect(d('0.01').magnitude, -2);
      expect(Decimal.zero.magnitude, 0);
      expect(d('-3').sign, -1);
      expect(d('-3').isNegative, isTrue);
      expect(Decimal.zero.isZero, isTrue);
      expect(d('1200').isInteger, isTrue);
      expect(d('12.5').isInteger, isFalse);
    });
  });

  group('opérations', () {
    test('sont exactes sur les décimaux', () {
      expect(d('0.1') + d('0.2'), d('0.3'));
      expect(d('1000000') - d('999999.9'), d('0.1'));
      expect(d('1.1') * d('-1.1'), d('-1.21'));
      expect(d('1') / d('8'), d('0.125'));
      expect(-d('5'), d('-5'));
      expect(d('-5').abs(), d('5'));
    });

    test('arrondissent le quotient au dernier chiffre', () {
      expect(d('1') / d('3'), d('0.${'3' * 100}'));
      expect(d('-2') / d('3'), d('-0.${'6' * 99}7'));
      expect(d('2e-200') / d('3e-200'), d('0.${'6' * 99}7'));
    });

    test('ne laissent pas de bruit après une annulation', () {
      final third = Decimal.one / Decimal.fromInt(3);
      expect(third * Decimal.fromInt(3) - Decimal.one, Decimal.zero);
      expect(Decimal.one - third - third - third, Decimal.zero);
      expect(d('1.${'0' * 88}1') - Decimal.one, d('1e-89'));
      expect(d('1.${'0' * 90}1') - Decimal.one, Decimal.zero);
    });

    test('additionnent des nombres très éloignés sans délai', () {
      final clock = Stopwatch()..start();
      expect(d('9e308') + d('1e-9999'), d('9e308'));
      expect(d('1e-9999') - d('9e308'), d('-9e308'));
      expect(d('1e99') + d('1'), d('1${'0' * 98}1'));
      expect(clock.elapsedMilliseconds, lessThan(50));
    });

    test('division par zéro', () {
      expect(
        () => Decimal.one / Decimal.zero,
        throwsA(CalcError.divisionByZero),
      );
      expect(
        () => Decimal.zero / Decimal.zero,
        throwsA(CalcError.divisionByZero),
      );
      expect(
        () => Decimal.one.remainder(Decimal.zero),
        throwsA(CalcError.divisionByZero),
      );
    });

    test('reste exact, du signe du dividende', () {
      expect(d('7').remainder(d('3')), d('1'));
      expect(d('-7').remainder(d('3')), d('-1'));
      expect(d('7').remainder(d('-3')), d('1'));
      expect(d('5.5').remainder(d('0.2')), d('0.1'));
      expect(d('0.2').remainder(d('5')), d('0.2'));
      expect(d('1e300').remainder(d('7')), d('1'));
      expect(d('1e300').remainder(d('7e-9000')), d('1e-9000'));
      expect(d('1e-9000').remainder(d('7e300')), d('1e-9000'));
    });
  });

  group('limites', () {
    test('trop grand à partir de 10^309', () {
      expect(d('9.99e308').magnitude, 308);
      expect(() => d('1e309'), throwsA(CalcError.tooLarge));
      expect(() => d('-1e200') * d('1e109'), throwsA(CalcError.tooLarge));
      expect(() => d('9e308') + d('1e308'), throwsA(CalcError.tooLarge));
    });

    test('trop petit devient zéro', () {
      expect(d('1e-9999').isZero, isFalse);
      expect(d('9e-10000'), Decimal.zero);
      expect(d('1e-6000') * d('1e-6000'), Decimal.zero);
    });

    test('un texte démesuré ne fige pas', () {
      final clock = Stopwatch()..start();
      expect(d('0.${'3' * 100000}'), Decimal.one / Decimal.fromInt(3));
      expect(d('0.${'0' * 5000}${'7' * 100000}').magnitude, -5001);
      expect(() => d('7' * 1000000), throwsA(CalcError.tooLarge));
      expect(clock.elapsedMilliseconds, lessThan(200));
    });
  });

  group('arrondis et conversions', () {
    test('round arrondit au plus proche, moitié loin de zéro', () {
      expect(d('1234.5').round(4), d('1235'));
      expect(d('-1234.5').round(4), d('-1235'));
      expect(d('1234.5').round(2), d('1200'));
      expect(d('0.0999').round(2), d('0.1'));
      expect(d('5').round(12), d('5'));
      expect(Decimal.zero.round(3), Decimal.zero);
    });

    test('truncate et toBigInt coupent vers zéro', () {
      expect(d('-2.9').truncate(), d('-2'));
      expect(d('0.9').truncate(), Decimal.zero);
      expect(d('1e-9000').truncate(), Decimal.zero);
      expect(d('12e5').truncate(), d('12e5'));
      expect(d('-2.9').toBigInt(), BigInt.from(-2));
      expect(d('12e5').toBigInt(), BigInt.from(1200000));
    });

    test('toDouble rend le double le plus proche', () {
      expect(d('0.1').toDouble(), 0.1);
      expect(d('-1.5e300').toDouble(), -1.5e300);
      expect(d('1e-9000').toDouble(), 0);
    });
  });

  test('comparaisons', () {
    final sorted = [
      '-1e300',
      '-2',
      '-1.99',
      '0',
      '1e-9999',
      '0.3',
      '1',
      '1.${'0' * 98}1',
      '20',
      '1e300',
    ].map(d);
    expect(sorted.toList().reversed.toList()..sort(), sorted.toList());
    expect(d('2') < d('10'), isTrue);
    expect(d('2') <= d('2.0'), isTrue);
    expect(d('-2') > d('-10'), isTrue);
    expect(d('2') >= d('2.1'), isFalse);
  });

  test('constantes', () {
    expect(
      Decimal.pi.toString(),
      startsWith('3.14159265358979323846264338327950288419716939937510'),
    );
    expect(
      Decimal.e.toString(),
      startsWith('2.71828182845904523536028747135266249775724709369995'),
    );
    expect(Decimal.one + Decimal.two, Decimal.fromInt(3));
    expect(Decimal.ten, Decimal.fromInt(10));
  });
}
