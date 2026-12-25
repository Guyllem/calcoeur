import 'dart:convert';
import 'dart:ui' as ui;

import 'package:calcoeur/app.dart';
import 'package:calcoeur/features/calculator/data/calculator_storage.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/calculator_display.dart';
import 'package:calcoeur/features/surprises/data/surprise_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// Ouvre l'app et s'en sert comme une personne : au doigt, touche par touche.
class AppRobot {
  AppRobot(this.tester);

  static const _keys = {
    '+': 'Plus',
    '-': 'Moins',
    '*': 'Fois',
    '/': 'Divisé par',
    '(': 'Ouvrir la parenthèse',
    ')': 'Fermer la parenthèse',
    ',': 'Virgule',
    '%': 'Pour cent',
    '^': 'Puissance',
    '=': 'Égal',
  };

  final WidgetTester tester;
  final preferences = FakePreferences();

  /// Lance l'app sur un écran de [size], avec les contenus donnés.
  Future<void> open({
    List<Object?> messages = const [],
    Object? game = const {'enabled': false},
    Map<String, Uint8List> media = const {},
    Size size = const Size(411, 923),
    double textScale = 1,
    bool isStill = false,
    bool settle = true,
  }) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = size
      ..padding = const FakeViewPadding(top: 24, bottom: 24);
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: isStill,
      );
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final bundle = FakeAssetBundle({
      '$root/messages.json': jsonEncode(messages),
      '$root/game.json': jsonEncode(game),
      for (final MapEntry(key: name, value: bytes) in media.entries)
        '$root/$name': bytes,
    });
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: bundle,
        child: CalcoeurApp(
          key: UniqueKey(),
          storage: CalculatorStorage(preferences),
          surprises: SurpriseRepository(
            bundle: bundle,
            preferences: preferences,
          ),
        ),
      ),
    );
    if (!settle) return;
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Finder key(String name) => find.bySemanticsLabel(_keys[name] ?? name);

  /// Appuie sur les touches de [keys], une par caractère.
  Future<void> type(String keys) async {
    for (final name in keys.split('')) {
      await press(name);
    }
  }

  /// Appuie sur la touche dont le libellé TalkBack est [label].
  Future<void> press(String label) async {
    await tester.tap(key(label));
    await tester.pump(const Duration(milliseconds: 30));
  }

  Future<void> togglePanel() async {
    await press('Fonctions scientifiques');
    await tester.pumpAndSettle();
  }

  /// Ce que TalkBack lit de l'affichage : l'expression, puis le résultat.
  (String, String) get display {
    final data = tester
        .getSemantics(find.byType(CalculatorDisplay))
        .getSemanticsData();
    return (data.label, data.value);
  }

  /// Une image unie de [width] × [height], en PNG.
  Future<Uint8List> picture(int width, int height) async {
    final bytes = await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawPaint(Paint()..color = Colors.teal);
      final image = await recorder.endRecording().toImage(width, height);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return Uint8List.sublistView(data!);
    });
    return bytes!;
  }

  /// Laisse le temps aux images d'être décodées, hors du temps simulé.
  Future<void> waitForPictures() async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 80));
    }
  }
}
