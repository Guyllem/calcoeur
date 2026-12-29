import 'dart:convert';

import 'package:calcoeur/core/theme/key_style.dart';
import 'package:calcoeur/core/widgets/key_style_scope.dart';
import 'package:calcoeur/core/widgets/velvet_key.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/scientific_panel.dart';
import 'package:calcoeur/main.dart' as app;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('l’app se lance avec le style et les touches choisis', (
    tester,
  ) async {
    const channel = 'flutter/assets';
    final messenger = tester.binding.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMessageHandler(channel, null));
    messenger.setMockMessageHandler(channel, (message) async {
      final path = utf8.decode(Uint8List.sublistView(message!));
      if (Uri.decodeFull(path) != '$root/calculator.json') return null;
      const setup = {'style': 'outline', 'keys': compactKeys};
      return ByteData.sublistView(utf8.encode(jsonEncode(setup)));
    });

    await app.main();
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));

    final key = find.byType(VelvetKey).first;
    expect(KeyStyleScope.of(tester.element(key)), KeyStyle.outline);
    await tester.tap(find.bySemanticsLabel('Fonctions scientifiques'));
    await tester.pumpAndSettle();
    final keys = find.descendant(
      of: find.byType(ScientificPanel),
      matching: find.byType(VelvetKey),
    );
    expect(keys, findsNWidgets(15));
  });
}
