import 'package:calcoeur/features/calculator/domain/decimal.dart';
import 'package:calcoeur/features/calculator/domain/number_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String plain(String source) => NumberText.of(Decimal.tryParse(source)!).plain;

  group('notation courante', () {
    final cases = {
      '0': '0',
      '84': '84',
      '-5': '-5',
      '0.3': '0,3',
      '1234567.89': '1234567,89',
      '0.000001': '0,000001',
      '999999999999': '999999999999',
      '0.333333333333333333333': '0,333333333333',
      '66.6666666666666666666': '66,6666666667',
      '1234567890.12345': '1234567890,12',
      '-0.00000123456789012345': '-0,00000123456789012',
    };
    cases.forEach((source, expected) {
      test('$source s’écrit $expected', () => expect(plain(source), expected));
    });
  });

  group('notation scientifique', () {
    final cases = {
      '1000000000000': '1E12',
      '999999999999.9': '1E12',
      '1.5e20': '1,5E20',
      '-1.5e20': '-1,5E20',
      '0.0000001': '1E-7',
      '7.257415615307998967396728211129e306': '7,25741561531E306',
      '9.9999999999999e308': '1E309',
    };
    cases.forEach((source, expected) {
      test('$source s’écrit $expected', () => expect(plain(source), expected));
    });
  });

  test('les parties séparées servent à la mise en page', () {
    final text = NumberText.of(Decimal.tryParse('-1234.5')!);
    expect(text.isNegative, isTrue);
    expect(text.integer, '1234');
    expect(text.fraction, '5');
    expect(text.exponent, isNull);
  });
}
