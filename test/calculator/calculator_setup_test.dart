import 'dart:convert';
import 'dart:io';

import 'package:calcoeur/core/theme/key_style.dart';
import 'package:calcoeur/features/calculator/domain/calculator_setup.dart';
import 'package:calcoeur/features/calculator/domain/panel_layout.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  List<List<String>> ids(PanelLayout layout) => [
    for (final row in layout.rows) [for (final key in row) key.id],
  ];

  test('lit le style et les rangées', () {
    final setup = CalculatorSetup.fromJson({
      'style': ' outline ',
      'keys': compactKeys,
    });
    expect(setup.style, KeyStyle.outline);
    expect(ids(setup.panel), compactKeys);
  });

  test('chaque champ est facultatif et indépendant', () {
    for (final json in <Map<String, Object?>>[
      {},
      {'style': 'néon', 'keys': 3},
      {'style': null, 'keys': null},
    ]) {
      final setup = CalculatorSetup.fromJson(json);
      expect(setup.style, KeyStyle.velvet);
      expect(setup.panel, same(PanelLayout.standard));
    }
    final panelOnly = CalculatorSetup.fromJson({
      'style': 4,
      'keys': compactKeys,
    });
    expect(ids(panelOnly.panel), compactKeys);
    final styleOnly = CalculatorSetup.fromJson({
      'style': 'outline',
      'keys': [],
    });
    expect(styleOnly.style, KeyStyle.outline);
  });

  test('refuse une grille inutilisable', () {
    for (final keys in <Object?>[
      [],
      [<Object?>[]],
      ['sin'],
      [
        ['sinus'],
      ],
      [
        ['sin', 3],
      ],
      [
        ['sin'],
        ['sin'],
      ],
      [
        ['e'],
        ['pi'],
        ['ln'],
        ['log'],
        ['sin'],
      ],
      [
        ['e', 'pi', 'ln', 'log', 'sin', 'cos', 'tan'],
      ],
    ]) {
      expect(PanelLayout.fromJson(keys), isNull, reason: '$keys');
    }
  });

  test('sait quels réglages la grille demande en haut', () {
    PanelLayout of(List<String> row) => PanelLayout.fromJson([row])!;
    expect(PanelLayout.standard.hasMemory, isTrue);
    expect(PanelLayout.standard.needsAngleButton, isTrue);
    expect(of(['MR']).hasMemory, isTrue);
    expect(of(['ln']).hasMemory, isFalse);
    expect(of(['Ans']).hasMemory, isFalse);
    expect(of(['cos']).needsAngleButton, isTrue);
    expect(of(['cos', 'deg']).needsAngleButton, isFalse);
    expect(of(['ln']).needsAngleButton, isFalse);
  });

  test('calculator.example.json décrit l’app par défaut', () {
    final source = File('$root/calculator.example.json').readAsStringSync();
    expect(jsonDecode(source), {
      'style': 'velvet',
      'keys': ids(PanelLayout.standard),
    });
    expect(ids(PanelLayout.standard), [
      ['MC', 'MR', 'M+', 'M-', 'Ans', 'x10n'],
      ['n!', 'nCr', 'nPr', '|x|', '1/x', 'e'],
      ['ln', 'log', 'x2', 'nroot', 'cbrt', 'pi'],
      ['inv', 'hyp', 'sin', 'cos', 'tan', 'sqrt'],
    ]);
  });
}
