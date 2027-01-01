import 'package:calcoeur/core/theme/velvet.dart';
import 'package:calcoeur/core/widgets/velvet_key.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_robot.dart';
import 'surprises/support.dart';

void main() {
  BoxDecoration decoration(WidgetTester tester, String label) {
    final key = find.byWidgetPredicate(
      (widget) => widget is VelvetKey && widget.semanticLabel == label,
    );
    final box = find.descendant(
      of: key,
      matching: find.byType(AnimatedContainer),
    );
    return tester.widget<AnimatedContainer>(box).decoration! as BoxDecoration;
  }

  testWidgets('par défaut, le velours n’a aucun contour', (tester) async {
    await AppRobot(tester).open();
    for (final (label, color) in [
      ('7', Velvet.plum),
      ('Pour cent', Velvet.dusk),
      ('Une surprise', Velvet.rosewood),
    ]) {
      expect(decoration(tester, label).border, isNull, reason: label);
      expect(decoration(tester, label).color, color, reason: label);
    }
  });

  testWidgets('le liseré entoure chaque touche, sans lueur', (tester) async {
    final app = AppRobot(tester);
    await app.open(calculator: {'style': 'outline'});
    await app.togglePanel();
    for (final (label, color, edge) in [
      ('7', Velvet.plumDeep, Velvet.edge),
      ('Pour cent', Velvet.duskDeep, Velvet.edge),
      ('Sinus', Velvet.duskDeep, Velvet.edge),
      ('Plus', Velvet.iris, Velvet.edge),
      ('Égal', Velvet.violet, Velvet.edge),
      ('Fonctions scientifiques', Velvet.lilac, Velvet.edge),
      ('Une surprise', Velvet.rosewood, Velvet.roseEdge),
    ]) {
      final BoxDecoration(color: fill, :border, :boxShadow) = decoration(
        tester,
        label,
      );
      expect(fill, color, reason: label);
      expect(border, Border.all(color: edge, width: 1.5), reason: label);
      expect(boxShadow, isNull, reason: label);
    }
  });

  testWidgets('le liseré fin est plus mince et plus doux', (tester) async {
    final app = AppRobot(tester);
    await app.open(calculator: {'style': 'hairline'});
    await app.togglePanel();
    for (final (label, color, edge) in [
      ('7', Velvet.plumDeep, Velvet.edge),
      ('Sinus', Velvet.duskDeep, Velvet.edge),
      ('Égal', Velvet.violet, Velvet.edge),
      ('Une surprise', Velvet.rosewood, Velvet.roseEdge),
    ]) {
      final BoxDecoration(color: fill, :border) = decoration(tester, label);
      expect(fill, color, reason: label);
      expect(
        border,
        Border.all(color: edge.withValues(alpha: 0.6)),
        reason: label,
      );
    }
  });

  for (final style in ['outline', 'hairline']) {
    testWidgets('le mini-jeu garde ses touches en $style', (tester) async {
      final app = AppRobot(tester);
      await app.open(calculator: {'style': style}, game: gameJson());
      await app.press('Une surprise');
      await tester.pumpAndSettle();
      expect(decoration(tester, 'Oui').border, isNull);
      expect(decoration(tester, 'Oui').color, Velvet.rose);
    });
  }
}
