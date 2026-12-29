import 'dart:convert';
import 'dart:ui' as ui;

import 'package:calcoeur/app.dart';
import 'package:calcoeur/features/calculator/data/calculator_storage.dart';
import 'package:calcoeur/features/calculator/domain/calculator_setup.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/display_semantics.dart';
import 'package:calcoeur/features/surprises/data/surprise_repository.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fakes.dart';

/// Ouvre l'app et s'en sert comme une personne : au doigt, touche par touche.
class AppRobot {
  AppRobot(this.tester, {this.reading = Duration.zero});

  static const _keys = {
    '+': 'Plus',
    '-': 'Moins',
    '*': 'Fois',
    '/': 'Divisé par',
    '(': 'Parenthèse ouvrante',
    ')': 'Parenthèse fermante',
    ',': 'Virgule',
    '%': 'Pour cent',
    '^': 'Puissance',
    '=': 'Égal',
  };

  final WidgetTester tester;

  /// Le temps que met le téléphone à lire chaque chose.
  final Duration reading;

  late final preferences = FakePreferences(delay: reading);

  /// Le presse-papiers du téléphone.
  String? clipboard;

  /// Vrai si l'app empêche l'écran de s'éteindre.
  bool isKeptAwake = false;

  /// Le haut et le bas de la bande où le geste retour est suspendu, en pixels.
  List<Object?> reservedEdges = const [0, 0];

  /// Lance l'app sur un écran de [size], avec les contenus donnés. Android n'a
  /// rien gardé du lancement précédent.
  Future<void> open({
    List<Object?> messages = const [],
    Object? game = const {'enabled': false},
    Map<String, Object?> calculator = const {},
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
    _handle(SystemChannels.platform, (call) {
      if (call.method == 'Clipboard.setData') {
        clipboard = (call.arguments as Map)['text'] as String;
      }
      return call.method == 'Clipboard.getData' ? {'text': clipboard} : null;
    });
    _handle(const MethodChannel('calcoeur/window'), (call) {
      switch (call.method) {
        case 'keepAwake':
          isKeptAwake = call.arguments as bool;
        case 'reserveEdges':
          reservedEdges = call.arguments as List<Object?>;
        default:
          fail('« ${call.method} » est inconnu de MainActivity');
      }
      return null;
    });
    tester.binding.restorationManager.restoreFrom(TestRestorationData.empty);
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    final bundle = FakeAssetBundle({
      '$root/messages.json': jsonEncode(messages),
      '$root/game.json': jsonEncode(game),
      for (final MapEntry(key: name, value: bytes) in media.entries)
        '$root/$name': bytes,
    }, delay: reading);
    await tester.pumpWidget(
      DefaultAssetBundle(
        bundle: bundle,
        child: CalcoeurApp(
          key: UniqueKey(),
          setup: CalculatorSetup.fromJson(calculator),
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

  /// Répond à la place d'Android, le temps du test.
  void _handle(MethodChannel channel, Object? Function(MethodCall call) reply) {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async => reply(call));
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  /// Quitte l'app pour une autre, ou éteint l'écran.
  Future<void> leave() => _become(const [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);

  Future<void> comeBack() => _become(const [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);

  Future<void> _become(List<AppLifecycleState> states) async {
    states.forEach(tester.binding.handleAppLifecycleStateChanged);
    await tester.pump();
  }

  /// Laisse finir les animations, et passer le temps d'un double appui.
  Future<void> settle() async {
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump();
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
    final [expression, ...rest] = _displayParts;
    return (expression.label, rest.firstOrNull?.label ?? '');
  }

  /// Ce que TalkBack propose de faire dans l'affichage.
  List<String> get displayActions => [
    for (final id
        in _displayParts.first.customSemanticsActionIds ?? const <int>[])
      CustomSemanticsAction.getAction(id)!.label!,
  ];

  /// Vrai si TalkBack annonce de lui-même le résultat ou le message affiché.
  bool get isAnnounced => _displayParts.last.flagsCollection.isLiveRegion;

  List<SemanticsData> get _displayParts {
    final parts = find.descendant(
      of: find.byType(DisplaySemantics),
      matching: find.byWidgetPredicate(
        (widget) => widget is Semantics && widget.container,
      ),
    );
    return [
      for (var i = 0; i < parts.evaluate().length; i++)
        tester.getSemantics(parts.at(i)).getSemanticsData(),
    ];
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
