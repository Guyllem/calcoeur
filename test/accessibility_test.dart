import 'package:calcoeur/core/theme/velvet.dart';
import 'package:calcoeur/core/widgets/velvet_key.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_robot.dart';
import 'support/fakes.dart';

void main() {
  testWidgets('chaque touche a un nom et une taille confortable', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final app = AppRobot(tester);
    await app.open(size: const Size(360, 760));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));

    await app.togglePanel();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    final labels = [
      for (final key in tester.widgetList<VelvetKey>(find.byType(VelvetKey)))
        key.semanticLabel,
    ];
    expect(labels, hasLength(24 + 24));
    expect(labels.toSet(), hasLength(labels.length));
    handle.dispose();
  });

  testWidgets('un volet réduit garde des touches confortables', (tester) async {
    final handle = tester.ensureSemantics();
    final app = AppRobot(tester);
    await app.open(
      size: const Size(360, 760),
      calculator: {'keys': compactKeys},
    );
    await app.togglePanel();
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    final labels = {
      for (final key in tester.widgetList<VelvetKey>(find.byType(VelvetKey)))
        key.semanticLabel,
    };
    expect(labels, hasLength(24 + 15));
    handle.dispose();
  });

  testWidgets('TalkBack peut calculer', (tester) async {
    final handle = tester.ensureSemantics();
    final app = AppRobot(tester);
    await app.open();
    for (final label in ['2', 'Fois', '3', 'Égal']) {
      tester.semantics.tap(find.semantics.byLabel(label));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(app.display, ('2 fois 3', 'égale 6'));
    handle.dispose();
  });

  testWidgets('TalkBack corrige au milieu', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('1,2*3');
    Future<void> act(String label) async {
      tester.semantics.customAction(
        find.semantics.byLabel(app.display.$1),
        CustomSemanticsAction(label: label),
      );
      await tester.pump();
    }

    await act('Curseur à gauche');
    expect(app.display.$2, 'Curseur après fois');
    expect(app.isAnnounced, isTrue);
    await app.type('4');
    expect(app.display.$1, '1,2 fois 43');

    await act('Curseur à droite');
    expect(app.display.$2, 'Curseur à la fin');
    for (final name in ['4', 'fois', '2', 'virgule', '1']) {
      await act('Curseur à gauche');
      expect(app.display.$2, 'Curseur après $name');
    }
    for (var i = 0; i < 2; i++) {
      await act('Curseur à gauche');
      expect(app.display.$2, 'Curseur au début');
    }
    await tester.pump(const Duration(seconds: 2));
  });

  testWidgets('TalkBack reprend un calcul de l’historique', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('2+3=');
    await app.press('Tout effacer');
    await app.press('Historique');
    await tester.pumpAndSettle();
    tester.semantics.tap(
      find.semantics.byLabel(RegExp('2 plus 3.*Réutiliser')),
    );
    await tester.pumpAndSettle();
    expect(app.display.$1, '2 plus 3');
  });

  testWidgets('l’historique dit en français ce qu’il est et ses radians', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    await app.togglePanel();
    await app.press('Angles en degrés. Passer en radians');
    await app.press('Cosinus');
    await app.type('0)=');
    await app.press('Historique');
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Fenêtre'), findsOneWidget);
    expect(
      tester.getSemantics(find.bySemanticsLabel('Fermer l’historique')),
      isSemantics(onTapHint: 'Fermer'),
    );
    expect(
      find.bySemanticsLabel(RegExp('égale 1, en radians. Réutiliser')),
      findsOneWidget,
    );
    expect(find.text('rad'), findsOneWidget);
  });

  testWidgets('TalkBack ne propose de copier que s’il y a de quoi', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open();
    expect(app.displayActions, ['Coller']);
    await app.type('5');
    expect(app.displayActions, contains('Copier'));
  });

  testWidgets('TalkBack lit le calcul et annonce le résultat', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('2*3');
    expect(app.display, ('2 fois 3', 'aperçu : 6'));
    expect(app.isAnnounced, isFalse);

    await app.type('=');
    expect(app.display, ('2 fois 3', 'égale 6'));
    expect(app.isAnnounced, isTrue);
  });

  testWidgets('TalkBack annonce les erreurs et la copie', (tester) async {
    final app = AppRobot(tester);
    await app.open();
    await app.type('2/0=');
    expect(app.display, ('2 divisé par 0', 'Division par zéro'));
    expect(app.isAnnounced, isTrue);

    await app.type('5');
    expect(app.display, ('2 divisé par 5', 'aperçu : 0,4'));
    expect(app.isAnnounced, isFalse);
    tester.semantics.customAction(
      find.semantics.byLabel('2 divisé par 5'),
      const CustomSemanticsAction(label: 'Copier'),
    );
    await tester.pumpAndSettle();
    expect(app.display.$2, 'Copié');
    expect(app.isAnnounced, isTrue);
    await tester.pump(const Duration(seconds: 2));
  });

  group('dans une surprise, TalkBack', () {
    List<String> reading(WidgetTester tester) => [
      for (final node in tester.semantics.simulatedAccessibilityTraversal())
        node.label.isEmpty ? node.tooltip : node.label,
    ];

    testWidgets('lit d’abord le message', (tester) async {
      final app = AppRobot(tester);
      await app.open(
        messages: [
          {'text': 'Coucou'},
        ],
      );
      await app.press('Une surprise');
      await tester.pumpAndSettle();
      expect(reading(tester), ['Coucou', 'Refermer']);
    });

    testWidgets('décrit d’abord la photo', (tester) async {
      final app = AppRobot(tester);
      await app.open(media: {'images/a.png': await app.picture(4, 3)});
      await app.press('Une surprise');
      await app.waitForPictures();
      await tester.pumpAndSettle();
      expect(reading(tester), ['Une photo', 'Refermer']);
    });

    testWidgets('sait comment refermer la fin du jeu', (tester) async {
      final app = AppRobot(tester);
      await app.open(
        game: {
          'enabled': true,
          'steps': [
            {'id': 'fin', 'text': 'Fin'},
          ],
        },
      );
      await app.press('Une surprise');
      await tester.pumpAndSettle();
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      expect(reading(tester), ['Fin']);
      expect(
        tester.getSemantics(find.text('Fin')),
        isSemantics(label: 'Fin', hasTapAction: true, onTapHint: 'refermer'),
      );
      tester.semantics.tap(find.semantics.byLabel('Fin'));
      await tester.pumpAndSettle();
      expect(find.text('Fin'), findsNothing);
    });
  });

  testWidgets('un message secret se touche sans viser', (tester) async {
    final app = AppRobot(tester);
    await app.open(
      messages: [
        {'text': 'Chut', 'when': '6'},
      ],
    );
    await app.type('2*3=');
    await tester.pumpAndSettle();
    expect(find.text('Chut'), findsOneWidget);
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
  });

  testWidgets('la langue annoncée est le français', (tester) async {
    await AppRobot(tester).open();
    final context = tester.element(find.byType(VelvetKey).first);
    expect(Localizations.localeOf(context), const Locale('fr'));
  });

  group('contrastes', () {
    double luminance(Color color) => color.computeLuminance();
    double contrast(Color a, Color b) {
      final (low, high) = luminance(a) < luminance(b) ? (a, b) : (b, a);
      return (luminance(high) + 0.05) / (luminance(low) + 0.05);
    }

    final pairs = {
      'chiffre sur touche': (Velvet.ink, Velvet.plum),
      'fonction sur touche': (Velvet.ink, Velvet.dusk),
      'chiffre sur touche à liseré': (Velvet.ink, Velvet.plumDeep),
      'fonction sur touche à liseré': (Velvet.ink, Velvet.duskDeep),
      'opérateur sur touche': (Velvet.lilac, Velvet.iris),
      '« = » sur violet': (Velvet.ink, Velvet.violet),
      'bascule éteinte': (Velvet.lilac, Velvet.dusk),
      'bascule éteinte à liseré': (Velvet.lilac, Velvet.duskDeep),
      'bascule allumée': (Velvet.night, Velvet.lilac),
      'cœur sur sa touche': (Velvet.rose, Velvet.rosewood),
      'texte secondaire': (Velvet.mist, Velvet.night),
      'erreur': (Velvet.peach, Velvet.night),
      'message secret': (Velvet.ink, Velvet.rosewood),
      'surprise': (Velvet.ink, Velvet.wine),
      'première réponse': (Velvet.night, Velvet.rose),
      'autre réponse': (Velvet.ink, Velvet.mauve),
      'historique': (Velvet.lilac, Velvet.panel),
      'ligne atténuée': (
        Color.lerp(Velvet.night, Velvet.lilac, 0.62)!,
        Velvet.night,
      ),
      'historique atténué': (
        Color.lerp(Velvet.panel, Velvet.lilac, 0.66)!,
        Velvet.panel,
      ),
    };
    for (final MapEntry(key: name, value: (front, back)) in pairs.entries) {
      test(name, () => expect(contrast(front, back), greaterThan(4.5)));
    }
  });
}
