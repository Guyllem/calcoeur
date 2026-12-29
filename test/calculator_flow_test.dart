import 'package:calcoeur/features/calculator/presentation/math/math_line.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/calculator_display.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/keypad.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/scientific_panel.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_robot.dart';

/// Les lignes peintes dans l'affichage : l'expression, puis le nombre.
List<MathLinePainter> _lines(WidgetTester tester) => [
  for (final line in tester.widgetList<CustomPaint>(find.byType(CustomPaint)))
    if (line.painter case final MathLinePainter painter) painter,
];

List<LinePlacement> _placements(WidgetTester tester) => [
  for (final line in _lines(tester)) line.placement,
];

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
    await app.press('Arc sinus');
    await app.type('1)');
    expect(app.display.$2, 'aperçu : 90');
    await app.press('Exponentielle');
    await app.press('Fonctions hyperboliques');
    await tester.pumpAndSettle();
    expect(app.key('Argument sinus hyperbolique'), findsOneWidget);
  });

  testWidgets('l’unité d’angle est visible et change le calcul', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.press('Sinus');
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

  testWidgets('un appui long s’arrête au résultat d’où part le calcul', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('2+3=*7');
    final gesture = await tester.startGesture(
      tester.getCenter(app.key('Effacer')),
    );
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 60));
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(app.display, ('2 plus 3', 'égale 5'));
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

  testWidgets('deux doigts qui se relaient sur une touche comptent chacun', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('1');
    final zero = tester.getCenter(app.key('0'));
    final first = await tester.startGesture(zero);
    final second = await tester.startGesture(zero, pointer: 2);
    await first.up();
    await second.up();
    await tester.pump();
    expect(app.display.$1, '100');
  });

  testWidgets('une touche repliée sous le doigt ne gêne rien', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.press('Fonctions scientifiques');
    final gesture = await tester.startGesture(
      tester.getCenter(app.key('Constante e')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(ScientificPanel), findsNothing);
    await gesture.up();
    await tester.pump();
    expect(app.display.$1, 'e');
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

  testWidgets('un geste du système défait aussi « = » et les bascules', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    Future<void> interrupt(String label) async {
      final gesture = await tester.startGesture(
        tester.getCenter(app.key(label)),
      );
      await tester.pump();
      await gesture.cancel();
      await tester.pumpAndSettle();
    }

    await app.type('2+3');
    await interrupt('Égal');
    expect(app.display, ('2 plus 3', 'aperçu : 5'));
    await interrupt('Fonctions scientifiques');
    expect(find.byType(ScientificPanel), findsNothing);

    await app.togglePanel();
    await interrupt('Au carré');
    expect(app.display.$1, '2 plus 3');
    for (final toggle in ['Fonctions inverses', 'Fonctions hyperboliques']) {
      await interrupt(toggle);
      expect(app.key('Sinus'), findsOneWidget, reason: toggle);
    }
  });

  testWidgets('une capture à trois doigts n’écrit rien', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('12');
    final fingers = [
      for (final (index, name) in ['4', '5', '6'].indexed)
        await tester.startGesture(
          tester.getCenter(app.key(name)),
          pointer: index + 1,
        ),
    ];
    await tester.pump();
    expect(app.display.$1, '12456');
    for (final finger in fingers) {
      await finger.cancel();
    }
    await tester.pump();
    expect(app.display.$1, '12');
  });

  testWidgets('ouvrir une page garde l’appui d’un doigt encore posé', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('12');
    await tester.startGesture(tester.getCenter(app.key('5')), pointer: 9);
    await app.press('Historique');
    await tester.pumpAndSettle();
    expect(find.text('Historique'), findsOneWidget);
    await tester.tapAt(const Offset(200, 60));
    await tester.pumpAndSettle();
    expect(app.display.$1, '125');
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

  testWidgets('près du bord, le curseur l’emporte sur le geste retour', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(822, 1846);
    await tester.pumpAndSettle();
    await app.togglePanel();
    final caret = tester.getRect(find.byType(BlinkingCaret));
    final reserved = app.reservedEdges;
    final [top, bottom] = reserved;
    expect(top, lessThan(caret.top * 2));
    expect(bottom, greaterThan(caret.bottom * 2));
    expect(bottom, lessThan(tester.getRect(app.key('7')).top * 2));

    await app.press('Historique');
    await tester.pumpAndSettle();
    expect(app.reservedEdges, [0, 0]);
    await tester.tapAt(const Offset(200, 60));
    await tester.pumpAndSettle();
    expect(app.reservedEdges, reserved);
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
    final display = tester.getRect(find.byType(CalculatorDisplay));
    final result = _lines(tester).last;
    final top =
        display.top +
        result.placement.baseline -
        result.layout.ascent * result.placement.scale;
    await tester.longPressAt(Offset(display.center.dx, display.bottom - 20));
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.text('Copier')).bottom,
      lessThan(top),
      reason: 'au-dessus du résultat copié',
    );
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
    await app.settle();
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

  testWidgets('sans rien à copier ni à coller, il le dit', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    app.clipboard = '';
    await tester.longPress(find.byType(CalculatorDisplay));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coller'));
    await tester.pump();
    expect(app.display.$2, 'Rien à coller');
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('toucher le résultat ne rouvre pas le calcul', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('12+3=');
    await tester.pumpAndSettle();
    final display = tester.getRect(find.byType(CalculatorDisplay));
    final result = _lines(tester).last.placement;
    await tester.tapAt(
      Offset(display.right - 30, display.top + result.baseline - 10),
    );
    await tester.pumpAndSettle();
    expect(app.display, ('12 plus 3', 'égale 15'));
  });

  testWidgets('refermer le menu ne rouvre pas le calcul', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('12+3=');
    await tester.pumpAndSettle();
    final display = find.byType(CalculatorDisplay);
    await tester.longPress(display);
    await tester.pumpAndSettle();
    await tester.tapAt(tester.getTopLeft(display) + const Offset(30, 30));
    await tester.pumpAndSettle();
    expect(find.text('Copier'), findsNothing);
    expect(app.display, ('12 plus 3', 'égale 15'));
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
      await app.togglePanel();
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
    int lines() => _lines(tester).length;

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
    await app.settle();
    expect(find.text('Historique effacé.'), findsOneWidget);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(find.bySemanticsLabel(RegExp('Réutiliser')), findsNWidgets(2));
  });

  testWidgets('l’historique effacé se retrouve même après l’avoir refermé', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('2+3=');
    for (final (between, isRestorable) in [('', true), ('4*5=', false)]) {
      await app.press('Historique');
      await app.settle();
      await tester.tap(find.text('Tout effacer'));
      await app.settle();
      await tester.tapAt(const Offset(200, 60));
      await app.settle();
      await app.type(between);
      await app.press('Historique');
      await app.settle();
      expect(
        find.text('Annuler'),
        isRestorable ? findsOneWidget : findsNothing,
      );
      if (isRestorable) await tester.tap(find.text('Annuler'));
      await app.settle();
      await tester.tapAt(const Offset(200, 60));
      await app.settle();
    }
  });

  group('un double appui n’atteint pas ce qui est dessous', () {
    for (final delay in [60, 150, 280]) {
      Future<void> tapTwice(AppRobot app, Finder target) async {
        final position = app.tester.getCenter(target);
        await app.tester.tapAt(position);
        await app.tester.pump();
        await app.tester.pump(Duration(milliseconds: delay));
        await app.tester.tapAt(position);
        await app.settle();
      }

      Future<AppRobot> open(WidgetTester tester, String keys) async {
        final app = AppRobot(tester);
        await app.open(
          messages: [
            {'text': 'Coucou'},
          ],
        );
        await app.type(keys);
        await app.settle();
        return app;
      }

      testWidgets('en ouvrant l’historique, $delay ms', (tester) async {
        final app = await open(tester, '7*8=');
        await tapTwice(app, app.key('Historique'));
        expect(find.text('Tout effacer'), findsOneWidget);
      });

      testWidgets('en reprenant un calcul, $delay ms', (tester) async {
        final app = await open(tester, '7*8=9+1=2+2=');
        await app.press('Tout effacer');
        for (final line in ['7 fois 8', '9 plus 1', '2 plus 2']) {
          await app.press('Historique');
          await app.settle();
          await tapTwice(
            app,
            find.bySemanticsLabel(RegExp('$line.*Réutiliser')),
          );
          expect(app.display.$1, line);
        }
      });

      testWidgets('en effaçant puis en annulant, $delay ms', (tester) async {
        final app = await open(tester, '7*8=9+1=2+2=');
        await app.press('Tout effacer');
        await app.type('4*7');
        await app.press('Historique');
        await app.settle();
        await tapTwice(app, find.text('Tout effacer'));
        expect(find.text('Historique effacé.'), findsOneWidget);
        await tapTwice(app, find.text('Annuler'));
        expect(find.text('Tout effacer'), findsOneWidget);
        expect(app.display.$1, '4 fois 7');
      });

      testWidgets('en copiant et en collant, $delay ms', (tester) async {
        final app = await open(tester, '12+3=');
        final display = find.byType(CalculatorDisplay);
        await tester.longPress(display);
        await app.settle();
        await tapTwice(app, find.text('Copier'));
        await tester.pump(const Duration(seconds: 2));
        expect(app.display, ('12 plus 3', 'égale 15'));

        await app.press('Tout effacer');
        await app.type('98765');
        await tester.longPress(display);
        await app.settle();
        await tapTwice(app, find.text('Coller'));
        await app.type('4');
        expect(app.display.$1, '98765154');
      });
    }
  });

  testWidgets('effacer un résultat ramène l’expression en douceur', (
    tester,
  ) async {
    double baseline() => tester
        .widgetList<CustomPaint>(
          find.descendant(
            of: find.byType(SingleChildScrollView),
            matching: find.byType(CustomPaint),
          ),
        )
        .map((paint) => paint.painter)
        .whereType<MathLinePainter>()
        .single
        .placement
        .baseline;

    final app = AppRobot(tester);
    await app.open();
    await app.type('12+3');
    await tester.pumpAndSettle();
    final typed = baseline();
    await app.press('Égal');
    await tester.pumpAndSettle();
    final solved = baseline();
    expect(solved, lessThan(typed));

    await app.press('Effacer');
    expect(baseline(), lessThan(typed - (typed - solved) / 2));
    await tester.pumpAndSettle();
    expect(baseline(), typed);
  });

  testWidgets('replier le volet garde le curseur à l’écran', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.type('1+22222+33333+44444+55555+66666+77777+88888+99999');
    final line = tester.getRect(find.byType(BlinkingCaret));
    await tester.dragFrom(Offset(200, line.center.dy), const Offset(900, 0));
    await tester.pumpAndSettle();
    await tester.tapAt(Offset(60, line.center.dy));
    await tester.pumpAndSettle();
    await app.togglePanel();
    final caret = tester.getRect(find.byType(BlinkingCaret));
    expect(caret.left, greaterThanOrEqualTo(0));
    expect(caret.right, lessThanOrEqualTo(411));
  });

  testWidgets(
    'rouvrir un long calcul par son début garde le curseur à l’écran',
    (tester) async {
      final app = AppRobot(tester);
      await app.open();
      await app.type('123456+123456+123456=');
      await app.settle();
      final display = tester.getRect(find.byType(CalculatorDisplay));
      final solved = _placements(tester).first;
      await tester.tapAt(Offset(26, display.top + solved.baseline - 8));
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        final caret = tester.getRect(find.byType(BlinkingCaret));
        expect(caret.left, greaterThanOrEqualTo(0), reason: 'image $i');
        expect(caret.right, lessThanOrEqualTo(411), reason: 'image $i');
      }
      await app.type('9');
      expect(app.display.$1, startsWith('9123456 plus'));
    },
  );

  testWidgets('au retour dans l’app, le curseur est visible aussitôt', (
    tester,
  ) async {
    bool isVisible() => find
        .descendant(
          of: find.byType(BlinkingCaret),
          matching: find.byType(DecoratedBox),
        )
        .evaluate()
        .isNotEmpty;

    final app = AppRobot(tester);
    await app.open();
    while (isVisible()) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await app.leave();
    await app.comeBack();
    expect(isVisible(), isTrue);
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

  testWidgets('la saisie survit si Android ferme l’app en arrière-plan', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('2+3=*7');
    expect(app.display, ('5 fois 7', 'aperçu : 35'));
    await tester.tapAt(
      Offset(2, tester.getCenter(find.byType(BlinkingCaret)).dy),
    );
    await tester.pump();
    await tester.restartAndRestore();
    await app.settle();
    expect(app.display, ('5 fois 7', 'aperçu : 35'));
    await app.type('9');
    expect(app.display.$1, '9 fois 5 fois 7', reason: 'curseur au début');

    await app.press('Tout effacer');
    await tester.restartAndRestore();
    await app.settle();
    expect(app.display.$1, 'Rien de saisi');
  });

  testWidgets('une touche plus rapide que le lancement survit aussi', (
    tester,
  ) async {
    final app = AppRobot(tester, reading: const Duration(seconds: 1));
    await app.open(settle: false);
    await app.type('7');
    await tester.pump(const Duration(seconds: 2));
    await tester.restartAndRestore();
    await tester.pump(const Duration(seconds: 2));
    expect(app.display.$1, '7');
  });

  testWidgets('un résultat revient tel quel si Android a fermé l’app', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.press('Angles en degrés. Passer en radians');
    await app.press('Sinus');
    await app.type('1=');
    await app.togglePanel();
    const answer = ('sinus de 1', 'égale 0,841470984808');
    expect(app.display, answer);
    final placements = _placements(tester);

    await tester.restartAndRestore();
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
      if (app.display == ('Rien de saisi', '')) continue;
      expect(app.display, answer);
      expect(_placements(tester), placements, reason: 'déjà en place');
    }
    expect(app.display, answer);
    await app.type('7');
    expect(app.display.$1, '7');
  });

  testWidgets('reprendre un calcul ne perd pas celui en cours', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    Future<void> reuse() async {
      await app.press('Historique');
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel(RegExp('2 plus 3.*Réutiliser')));
      await app.settle();
      expect(app.display.$1, '2 plus 3');
    }

    await app.type('2+3=');
    await reuse();
    await app.press('Effacer');
    expect(app.display.$1, '2 plus', reason: 'le résultat était déjà retenu');

    await app.press('Tout effacer');
    await app.type('12*34');
    await reuse();
    await app.type('9');
    await app.press('Effacer');
    await app.press('Effacer');
    expect(app.display.$1, '12 fois 34');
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
