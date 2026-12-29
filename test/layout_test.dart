import 'package:calcoeur/features/calculator/presentation/math/math_line.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/calculator_display.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/display_message.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/keypad.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_robot.dart';
import 'support/fakes.dart';

/// Rien ne déborde, du plus petit téléphone à la tablette, quelle que soit la
/// taille de texte choisie. Un débordement lève une exception et fait échouer
/// le test.
void main() {
  /// Aucune ligne de l'affichage n'est coupée en haut ni en bas.
  void expectWholeLines(WidgetTester tester) {
    for (final element in find.byType(CustomPaint).evaluate()) {
      final painter = (element.widget as CustomPaint).painter;
      if (painter is! MathLinePainter) continue;
      final MathLinePainter(:layout, :placement) = painter;
      if (placement.opacity == 0) continue;
      final top = placement.baseline - layout.ascent * placement.scale;
      final bottom = placement.baseline + layout.descent * placement.scale;
      expect(top, greaterThanOrEqualTo(0));
      expect(bottom, lessThanOrEqualTo(element.size!.height));
    }
  }

  /// Le message du bas ne recouvre pas l'expression.
  void expectClearMessage(WidgetTester tester) {
    final display = tester.getTopLeft(find.byType(CalculatorDisplay)).dy;
    final bottom = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((paint) => paint.painter)
        .whereType<MathLinePainter>()
        .map((painter) => painter.placement.baseline)
        .reduce((a, b) => a > b ? a : b);
    final box = tester.renderObject<RenderBox>(
      find.descendant(
        of: find.byType(DisplayMessage),
        matching: find.byType(RichText),
      ),
    );
    final top = box.localToGlobal(Offset(0, box.size.height * 0.2)).dy;
    expect(top, greaterThanOrEqualTo(display + bottom));
  }

  const sizes = {
    'petit et court': Size(320, 480),
    'petit': Size(320, 568),
    'courant': Size(360, 640),
    'grand': Size(411, 923),
    'tablette': Size(800, 1280),
    'tablette couchée': Size(1280, 800),
    'pliable': Size(673, 841),
    'partagé en deux': Size(411, 420),
  };

  for (final MapEntry(key: name, value: size) in sizes.entries) {
    for (final textScale in [1.0, 1.3, 2.0]) {
      testWidgets('écran $name, texte × $textScale', (tester) async {
        final app = AppRobot(tester);
        await app.open(
          size: size,
          textScale: textScale,
          messages: [
            {'text': 'Un secret plutôt long, mais tendre.', 'when': '1402'},
            {'text': 'Je pense à toi, là, maintenant, tout de suite. ' * 4},
          ],
        );

        await app.type('1234567,891*98765432,1+45678-3^(2+1)/7');
        await app.togglePanel();
        expectWholeLines(tester);
        await app.press('Fonctions inverses');
        await app.press('Fonctions hyperboliques');
        await app.press('Argument sinus hyperbolique');
        await app.type('/0=');
        await tester.pumpAndSettle();

        await app.press('Tout effacer');
        await app.type('(12+34)/0=');
        await tester.pumpAndSettle();
        expectWholeLines(tester);
        expectClearMessage(tester);

        await app.press('Tout effacer');
        await app.type('5');
        await app.press('Ajouter à la mémoire');
        await app.type('701*2=');
        await tester.pumpAndSettle();
        expectWholeLines(tester);

        final screen = Offset.zero & size;
        for (final type in [CalculatorDisplay, Keypad]) {
          final area = tester.getRect(find.byType(type));
          expect(screen.expandToInclude(area), screen, reason: '$type');
        }

        await app.press('Historique');
        await app.settle();
        await tester.tap(find.text('Tout effacer'));
        await app.settle();
        await tester.tapAt(const Offset(10, 30));
        await app.settle();
        await app.press('Une surprise');
        await tester.pumpAndSettle();
        expect(find.textContaining('Je pense à toi'), findsOneWidget);
      });
    }
  }

  const layouts = {
    'réduit': compactKeys,
    'd’une touche': [
      ['sqrt'],
    ],
    'inégal': [
      ['sin', 'cos', 'tan', 'deg', 'pi', 'e'],
      ['ln'],
    ],
  };

  for (final MapEntry(key: layout, value: keys) in layouts.entries) {
    for (final MapEntry(key: name, value: size) in sizes.entries) {
      testWidgets('volet $layout, écran $name', (tester) async {
        for (final textScale in [1.0, 2.0]) {
          final app = AppRobot(tester);
          await app.open(
            size: size,
            textScale: textScale,
            calculator: {'keys': keys},
          );
          await app.type('1234567,891*98765432');
          final closed = tester.getSize(find.byType(Keypad)).height;
          await app.togglePanel();
          expectWholeLines(tester);
          final open = tester.getSize(find.byType(Keypad)).height;
          expect(open, lessThanOrEqualTo(closed));
          final screen = Offset.zero & size;
          for (final type in [CalculatorDisplay, Keypad]) {
            final area = tester.getRect(find.byType(type));
            expect(screen.expandToInclude(area), screen, reason: '$type');
          }
        }
      });
    }
  }

  testWidgets('une expression longue rapetisse puis défile, sans à-coup', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    final scroll = find.descendant(
      of: find.byType(CalculatorDisplay),
      matching: find.byType(Scrollable),
    );
    double hiddenWidth() =>
        tester.state<ScrollableState>(scroll).position.maxScrollExtent;
    double scale() => tester
        .widgetList<CustomPaint>(
          find.descendant(of: scroll, matching: find.byType(CustomPaint)),
        )
        .map((paint) => paint.painter)
        .whereType<MathLinePainter>()
        .single
        .placement
        .scale;

    await app.type('123456');
    await tester.pumpAndSettle();
    final full = scale();
    expect(hiddenWidth(), 0);

    var previous = full;
    for (final key in ('+123456' * 5).split('')) {
      await tester.tap(app.key(key));
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(scale() / previous, inInclusiveRange(0.95, 1.0001));
        previous = scale();
      }
    }
    expect(scale() / full, inInclusiveRange(0.5, 0.6));
    expect(hiddenWidth(), greaterThan(0));
  });

  testWidgets('un appui ramène à l’écran le curseur qu’on a fait défiler', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('123456${'+123456' * 6}');
    double caret() => tester.getCenter(find.byType(BlinkingCaret)).dx;
    expect(caret(), lessThan(411));

    final line = tester.getCenter(find.byType(BlinkingCaret)).dy;
    await tester.dragFrom(Offset(100, line), const Offset(250, 0));
    await tester.pumpAndSettle();
    expect(caret(), greaterThan(411));
    await app.type('7');
    expect(caret(), lessThan(411));
  });

  testWidgets('l’historique reste au-dessus de la barre de navigation', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('2+3=');
    await app.press('Historique');
    await tester.pumpAndSettle();
    final line = tester.getRect(find.bySemanticsLabel(RegExp('Réutiliser')));
    final bottomInset = tester.view.padding.bottom;
    expect(line.bottom, lessThanOrEqualTo(923 - bottomInset));
  });

  testWidgets('les touches et l’affichage ne se chevauchent pas', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open(size: const Size(320, 568), textScale: 1.3);
    await app.togglePanel();
    final display = tester.getRect(find.byType(CalculatorDisplay));
    expect(display.height, greaterThan(60));
    expect(
      display.bottom,
      lessThanOrEqualTo(tester.getRect(app.key('Vider la mémoire')).top),
    );
    expect(
      tester.getRect(app.key('Racine carrée')).bottom,
      lessThanOrEqualTo(tester.getRect(app.key('Effacer')).top),
    );
  });
}
