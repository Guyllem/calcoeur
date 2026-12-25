import 'package:calcoeur/features/calculator/presentation/math/math_line.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/calculator_display.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/keypad.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/scientific_panel.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_robot.dart';

/// Les parcours de la calculatrice, au doigt et à l'écran.
void main() {
  testWidgets('montre le résultat en direct, puis « = » le confirme', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('12*(3+4)');
    expect(app.display.$2, 'aperçu : 84');

    await app.press('Égal');
    await tester.pumpAndSettle();
    expect(app.display.$2, 'égale 84');
    await app.type('5');
    expect(app.display, ('5', ''));
  });

  testWidgets('le volet scientifique s’ouvre sans perdre la saisie', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('3*');
    await app.togglePanel();
    await app.press('Racine carrée');
    await app.type('16');
    expect(app.display.$2, 'aperçu : 12');

    await app.togglePanel();
    expect(find.byType(ScientificPanel), findsNothing);
    expect(app.display.$2, 'aperçu : 12');
  });

  testWidgets('« inv » et « hyp » changent les fonctions', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.press('Fonctions inverses');
    await tester.pumpAndSettle();
    await app.press('arc sinus');
    await app.type('1)');
    expect(app.display.$2, 'aperçu : 90');
    await app.press('Exponentielle');
    await app.press('Fonctions hyperboliques');
    await tester.pumpAndSettle();
    expect(app.key('argument sinus hyperbolique'), findsOneWidget);
  });

  testWidgets('l’unité d’angle est visible et change le calcul', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.press('sinus');
    await app.type('90');
    expect(app.display.$2, 'aperçu : 1');

    await tester.tap(find.text('Deg'));
    await tester.pumpAndSettle();
    expect(find.text('Rad'), findsOneWidget);
    expect(app.display.$2, isNot('aperçu : 1'));
  });

  testWidgets('une erreur s’explique et laisse la saisie en place', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('5/0=');
    await tester.pumpAndSettle();
    expect(find.text('Division par zéro'), findsOneWidget);
    expect(app.display.$1, contains('5'));

    await app.type('4');
    expect(find.text('Division par zéro'), findsNothing);
    expect(app.display.$2, 'aperçu : 1,25');
  });

  testWidgets('un appui long efface en continu', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('123456789');
    final gesture = await tester.startGesture(
      tester.getCenter(app.key('Effacer')),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(app.display.$1, '12345678');
    await tester.pump(const Duration(seconds: 2));
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await gesture.up();
    expect(app.display.$1, 'Rien de saisi');
  });

  testWidgets('un appui entre deux touches n’est pas perdu', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    final seven = tester.getRect(app.key('7'));
    final eight = tester.getRect(app.key('8'));
    expect(seven.right, moreOrLessEquals(eight.left));
    await tester.tapAt(seven.centerRight - const Offset(1, 0));
    await tester.pump();
    expect(app.display.$1, '7');
  });

  testWidgets('deux pouces qui se chevauchent gardent leur ordre', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    final first = await tester.startGesture(tester.getCenter(app.key('1')));
    final second = await tester.startGesture(
      tester.getCenter(app.key('2')),
      pointer: 2,
    );
    await second.up();
    await first.up();
    await tester.pump();
    expect(app.display.$1, '12');
  });

  testWidgets('un geste du système annule l’appui qu’il reprend', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('12');
    final gesture = await tester.startGesture(
      tester.getCenter(app.key('Plus')),
    );
    await gesture.cancel();
    await tester.pump();
    expect(app.display.$1, '12');
  });

  testWidgets('le curseur se pose au doigt et se fait glisser', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('1+23');
    final display = tester.getRect(find.byType(CalculatorDisplay));
    final line = tester.getRect(find.byType(BlinkingCaret));

    await tester.tapAt(Offset(display.left + 2, line.center.dy));
    await tester.pump(const Duration(milliseconds: 400));
    await app.type('9');
    expect(app.display.$2, 'aperçu : 114');

    final caret = tester.getRect(find.byType(BlinkingCaret));
    await tester.timedDragFrom(
      caret.center,
      Offset(display.right - caret.center.dx, 0),
      const Duration(milliseconds: 300),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await app.type('0');
    expect(app.display.$2, 'aperçu : 321');
  });

  testWidgets('en fin de ligne, le curseur ne touche pas le dernier chiffre', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    for (final keys in ['8', '1+8888888888+8888888888+8888888888']) {
      await app.press('Tout effacer');
      await app.type(keys);
      final caret = tester.getRect(find.byType(BlinkingCaret));
      expect(caret.left, greaterThanOrEqualTo(411 - 24));
      expect(caret.right, lessThan(411 - 16));
    }
  });

  testWidgets('un appui long copie et colle', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('1234,5*2=');
    await tester.pumpAndSettle();
    await tester.longPress(find.byType(CalculatorDisplay));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copier'));
    await tester.pump();
    expect(app.clipboard, '2469');
    expect(find.text('Copié'), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Copié'), findsNothing);

    app.clipboard = '1 000.5 + 1';
    await app.press('Tout effacer');
    await tester.longPress(find.byType(CalculatorDisplay));
    await tester.pumpAndSettle();
    expect(find.text('Copier'), findsNothing);
    await tester.tap(find.text('Coller'));
    await tester.pump();
    expect(app.display.$2, 'aperçu : 1001,5');

    app.clipboard = 'bonjour';
    await tester.longPress(find.byType(CalculatorDisplay));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coller'));
    await tester.pump();
    expect(app.display.$2, 'Ce texte n’est pas un calcul');
    await tester.pump(const Duration(seconds: 2));
    expect(app.display.$2, 'aperçu : 1001,5');
  });

  for (final elsewhere in [
    '7',
    'Fonctions scientifiques',
    'Historique',
    'Une surprise',
    'Angles en degrés. Passer en radians',
  ]) {
    testWidgets('le menu se referme en touchant « $elsewhere »', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(
        messages: [
          {'text': 'Coucou'},
        ],
      );
      await app.type('12+3');
      await tester.longPress(find.byType(CalculatorDisplay));
      await tester.pumpAndSettle();
      expect(find.text('Copier'), findsOneWidget);

      await app.press(elsewhere);
      await tester.pumpAndSettle();
      expect(find.text('Copier'), findsNothing);
    });
  }

  testWidgets('un message bref prend la place du résultat en direct', (
    tester,
  ) async {
    int lines() => tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .where((paint) => paint.painter is MathLinePainter)
        .length;

    final app = AppRobot(tester);
    await app.open();
    await app.type('120+3');
    expect(lines(), 2);

    await tester.longPress(find.byType(CalculatorDisplay));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copier'));
    await tester.pump();
    expect(find.text('Copié'), findsOneWidget);
    expect(lines(), 1);

    await tester.pump(const Duration(seconds: 2));
    expect(lines(), 2);
  });

  testWidgets('l’historique se réutilise, s’efface et se retrouve', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.press('Historique');
    await tester.pumpAndSettle();
    expect(find.text('Tes calculs se rangeront ici.'), findsOneWidget);
    await tester.tapAt(const Offset(200, 60));
    await tester.pumpAndSettle();

    await app.type('2+3=7*8=');
    await app.press('Tout effacer');
    await app.press('Historique');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel(RegExp('2 plus 3.*Réutiliser')));
    await tester.pumpAndSettle();
    expect(app.display, ('2 plus 3', 'aperçu : 5'));

    await app.press('Historique');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tout effacer'));
    await tester.pumpAndSettle();
    expect(find.text('Historique effacé.'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Réutiliser')), findsNWidgets(2));
  });

  testWidgets('un appui ne reconstruit que l’affichage', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.type('12+');

    final rebuilt = <Type>{};
    debugOnRebuildDirtyWidget = (element, _) =>
        rebuilt.add(element.widget.runtimeType);
    await app.type('3');
    await tester.pump(const Duration(milliseconds: 300));
    debugOnRebuildDirtyWidget = null;

    expect(rebuilt, contains(CalculatorDisplay));
    expect(rebuilt, isNot(contains(Keypad)));
    expect(rebuilt, isNot(contains(KeyGrid)));
    expect(rebuilt, isNot(contains(ScientificPanel)));
  });

  testWidgets('sans animations, tout se place d’un coup', (tester) async {
    final app = AppRobot(tester);
    await app.open(isStill: true);
    await app.type('2+3=');
    await app.press('Fonctions scientifiques');
    await tester.pump();
    expect(app.key('Racine carrée').hitTestable(), findsOneWidget);
    expect(app.display.$2, 'égale 5');
  });
}
