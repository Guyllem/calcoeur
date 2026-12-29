import 'package:calcoeur/core/widgets/velvet_key.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/calculator_display.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/scientific_panel.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_robot.dart';
import 'support/fakes.dart';

/// Le volet scientifique et la barre du haut suivent `calculator.json`.
void main() {
  const toRadians = 'Angles en degrés. Passer en radians';
  const toDegrees = 'Angles en radians. Passer en degrés';

  testWidgets('la grille suit calculator.json', (tester) async {
    final app = AppRobot(tester);
    await app.open(calculator: {'keys': compactKeys});
    await app.togglePanel();
    final keys = find.descendant(
      of: find.byType(ScientificPanel),
      matching: find.byType(VelvetKey),
    );
    expect(
      [for (final key in tester.widgetList<VelvetKey>(keys)) key.semanticLabel],
      [
        ...['Sinus', 'Cosinus', 'Tangente', 'Pi', toRadians],
        ...['Logarithme népérien', 'Logarithme décimal', 'Constante e'],
        ...['Factorielle', 'Valeur absolue'],
        ...['Au carré', 'Racine carrée', 'Racine n-ième', 'Inverse'],
        'Fois 10 exposant',
      ],
    );
    await app.type('2');
    await app.press('Fois 10 exposant');
    await app.type('3+1');
    expect(app.display.$2, 'aperçu : 2001');
  });

  testWidgets('la touche Deg change l’unité, sauf geste du système', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open(calculator: {'keys': compactKeys});
    await app.togglePanel();
    await app.press('Sinus');
    await app.type('90');
    final gesture = await tester.startGesture(
      tester.getCenter(app.key(toRadians)),
    );
    await gesture.cancel();
    await tester.pumpAndSettle();
    expect(app.display.$2, 'aperçu : 1');

    await app.press(toRadians);
    expect(app.key(toDegrees), findsOneWidget);
    expect(app.display.$2, isNot('aperçu : 1'));
  });

  testWidgets('le bouton Deg du haut ne se montre que volet ouvert', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    expect(app.key(toRadians), findsNothing);
    await app.togglePanel();
    expect(app.key(toRadians), findsOneWidget);
    await app.togglePanel();
    expect(app.key(toRadians), findsNothing);
  });

  testWidgets('le bouton Deg pousse la barre sans à-coup', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.type('5');
    await app.press('Ajouter à la mémoire');
    await app.togglePanel();
    double left() => tester.getTopLeft(find.text('M')).dx;

    final closed = left();
    for (var toggle = 0; toggle < 2; toggle++) {
      await tester.tap(app.key('Fonctions scientifiques'));
      var previous = left();
      for (var i = 0; i < 25; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect((left() - previous).abs(), lessThan(12));
        previous = left();
      }
      await tester.pumpAndSettle();
      expect(left(), toggle == 0 ? greaterThan(closed + 40) : closed);
    }
  });

  testWidgets('sans fonction d’angle, aucun bouton Deg', (tester) async {
    final app = AppRobot(tester);
    await app.open(
      calculator: {
        'keys': [
          ['ln', 'log'],
        ],
      },
    );
    await app.togglePanel();
    expect(app.key(toRadians), findsNothing);
  });

  testWidgets('une unité et une mémoire d’avant restent cohérentes', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.press(toRadians);
    await app.type('5');
    await app.press('Ajouter à la mémoire');
    expect(find.text('M'), findsOneWidget);

    await app.open(calculator: {'keys': compactKeys});
    expect(find.text('M'), findsNothing);
    await app.togglePanel();
    expect(app.key(toDegrees), findsOneWidget);
  });

  testWidgets('moins de rangées laissent plus de place', (tester) async {
    final app = AppRobot(tester);
    Future<(double, double)> measure(
      Size size,
      Map<String, Object?> calculator,
    ) async {
      await app.open(size: size, calculator: calculator);
      await app.togglePanel();
      return (
        tester.getSize(find.byType(CalculatorDisplay)).height,
        tester.getSize(app.key('Racine carrée')).height,
      );
    }

    const compact = {'keys': compactKeys};
    const tall = Size(411, 923);
    final (tallDisplay, _) = await measure(tall, compact);
    expect(tallDisplay, greaterThan((await measure(tall, {})).$1));
    const short = Size(320, 568);
    final (_, shortKey) = await measure(short, compact);
    expect(shortKey, greaterThan((await measure(short, {})).$2));
  });
}
