import 'dart:convert';

import 'package:calcoeur/core/theme/key_style.dart';
import 'package:calcoeur/features/calculator/data/calculator_setup_loader.dart';
import 'package:calcoeur/features/calculator/domain/calculator_setup.dart';
import 'package:calcoeur/features/calculator/domain/panel_layout.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  const personal = '$root/calculator.json';
  const example = '$root/calculator.example.json';

  Future<CalculatorSetup> load(Map<String, Object> files) =>
      loadCalculatorSetup(FakeAssetBundle(files));

  test('le fichier personnel l’emporte sur l’exemple', () async {
    final setup = await load({
      personal: '{"style": "outline"}',
      example: '{"style": "velvet"}',
    });
    expect(setup.style, KeyStyle.outline);
  });

  test('sans fichier personnel, sert l’exemple', () async {
    final setup = await load({example: '{"style": "outline"}'});
    expect(setup.style, KeyStyle.outline);
  });

  test('un fichier illisible n’empêche pas l’app de s’ouvrir', () async {
    final notUtf8 = Uint8List.fromList(latin1.encode('{"style": "été"}'));
    for (final files in <Map<String, Object>>[
      {},
      {personal: ''},
      {personal: '[]'},
      {personal: '{"style": '},
      {personal: notUtf8},
    ]) {
      final setup = await load(files);
      expect(setup.style, KeyStyle.velvet, reason: '$files');
      expect(setup.panel, same(PanelLayout.standard), reason: '$files');
    }
  });
}
