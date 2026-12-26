import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:calcoeur/app.dart';
import 'package:calcoeur/features/calculator/data/calculator_storage.dart';
import 'package:calcoeur/features/calculator/presentation/widgets/keypad.dart';
import 'package:calcoeur/features/surprises/data/surprise_repository.dart';
import 'package:calcoeur/features/surprises/presentation/heart_iris.dart';
import 'package:calcoeur/features/surprises/presentation/picture_view.dart';
import 'package:calcoeur/features/surprises/presentation/secret_note.dart';
import 'package:calcoeur/features/surprises/presentation/surprise_key.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/app_robot.dart';
import 'support/fake_audio.dart';
import 'support/fakes.dart';

/// Les parcours des surprises, de la touche cœur à la fermeture.
void main() {
  Future<void> openSurprise(AppRobot app) async {
    await app.press('Une surprise');
    await app.tester.pumpAndSettle();
  }

  testWidgets('rien ne se répète, même en relançant l’app à chaque fois', (
    tester,
  ) async {
    const texts = ['Un', 'Deux', 'Trois', 'Quatre', 'Cinq'];
    final app = AppRobot(tester);
    for (var round = 1; round <= 2; round++) {
      final drawn = <String>{};
      for (var i = 0; i < texts.length; i++) {
        await app.open(
          messages: [
            for (final text in texts) {'text': text},
          ],
        );
        await openSurprise(app);
        drawn.addAll(texts.where((text) => tester.any(find.text(text))));
      }
      expect(drawn, texts.toSet(), reason: 'tour $round');
    }
  });

  testWidgets('la calculatrice s’affiche avant de lire les contenus', (
    tester,
  ) async {
    final bundle = FakeAssetBundle({'$root/messages.json': '[]'});
    List<String>? readBefore;
    tester.binding.addPostFrameCallback((_) => readBefore = [...bundle.reads]);
    await tester.pumpWidget(
      CalcoeurApp(
        storage: CalculatorStorage(FakePreferences()),
        surprises: SurpriseRepository(
          bundle: bundle,
          preferences: FakePreferences(),
        ),
      ),
    );
    expect(find.byType(Keypad), findsOneWidget);
    expect(readBefore, isEmpty);
    await tester.pump(const Duration(seconds: 1));
    expect(bundle.reads, isNotEmpty);
    await tester.pumpAndSettle();
  });

  group('message', () {
    testWidgets('s’ouvre depuis le cœur et se referme au doigt', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(
        messages: [
          {'text': 'Coucou'},
        ],
      );
      await app.type('12');
      await openSurprise(app);
      expect(find.text('Coucou'), findsOneWidget);

      await tester.tapAt(const Offset(200, 700));
      await tester.pumpAndSettle();
      expect(find.byType(HeartIris), findsNothing);
      expect(app.display.$1, '12');
    });

    testWidgets('se referme avec la croix et avec le retour du téléphone', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(
        messages: [
          {'text': 'Coucou'},
        ],
      );
      await openSurprise(app);
      await tester.tap(find.bySemanticsLabel('Refermer'));
      await tester.pumpAndSettle();
      expect(find.text('Coucou'), findsNothing);

      await openSurprise(app);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Coucou'), findsNothing);
    });

    testWidgets('des appuis répétés n’ouvrent qu’une surprise', (tester) async {
      final app = AppRobot(tester);
      await app.open(
        messages: [
          {'text': 'Un'},
          {'text': 'Deux'},
        ],
      );
      final heart = tester.getCenter(app.key('Une surprise'));
      await tester.tapAt(heart);
      await tester.tapAt(heart);
      await tester.pumpAndSettle();
      expect(find.byType(HeartIris), findsOneWidget);
    });

    testWidgets('un double appui sur le cœur ne la referme pas aussitôt', (
      tester,
    ) async {
      for (final isStill in [false, true]) {
        for (final delay in [80, 300, 590]) {
          final app = AppRobot(tester);
          await app.open(
            messages: [
              {'text': 'Coucou'},
            ],
            isStill: isStill,
          );
          final heart = tester.getCenter(app.key('Une surprise'));
          await tester.tapAt(heart);
          await tester.pump();
          await tester.pump(Duration(milliseconds: delay));
          await tester.tapAt(heart);
          await tester.pumpAndSettle();
          expect(
            find.text('Coucou'),
            findsOneWidget,
            reason: '$delay ms, sans animation $isStill',
          );
        }
      }
    });

    testWidgets('très long, il défile au lieu de déborder', (tester) async {
      final app = AppRobot(tester);
      await app.open(
        messages: [
          {'text': 'Je pense à toi. ' * 80},
        ],
        size: const Size(320, 568),
        textScale: 1.3,
      );
      await openSurprise(app);
      final text = find.textContaining('Je pense à toi.');
      expect(tester.getTopLeft(text).dy, greaterThan(0));
      expect(tester.getBottomLeft(text).dy, greaterThan(568));

      await tester.dragFrom(const Offset(160, 400), const Offset(0, -9000));
      await tester.pumpAndSettle();
      expect(tester.getBottomLeft(text).dy, lessThan(568));
    });
  });

  group('appui long sur le cœur', () {
    const texts = ['Un', 'Deux', 'Trois', 'Quatre'];

    Future<String> read(AppRobot app) async {
      final text = texts.singleWhere(
        (text) => find.text(text).evaluate().isNotEmpty,
      );
      await app.tester.tap(find.bySemanticsLabel('Refermer'));
      await app.tester.pumpAndSettle();
      return text;
    }

    Future<void> holdHeart(AppRobot app) async {
      await app.tester.longPress(app.key('Une surprise'));
      await app.tester.pumpAndSettle();
    }

    testWidgets('rouvre la dernière surprise, sans rien décompter', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(
        messages: [
          for (final text in texts) {'text': text},
        ],
      );
      final drawn = <String>[];
      for (var i = 0; i < texts.length; i++) {
        await openSurprise(app);
        drawn.add(await read(app));
        await holdHeart(app);
        expect(await read(app), drawn.last);
      }
      expect(drawn.toSet(), texts.toSet());
    });

    testWidgets('en tire une si aucune n’a été vue', (tester) async {
      final app = AppRobot(tester);
      await app.open(
        messages: [
          {'text': 'Un'},
        ],
      );
      await holdHeart(app);
      expect(await read(app), 'Un');
    });
  });

  group('fermeture', () {
    const messages = [
      {'text': 'Un'},
      {'text': 'Deux'},
      {'text': 'Bien trouvé', 'when': '6'},
    ];

    /// Vrai si le cœur est à sa place dans [owner].
    bool isHome(WidgetTester tester, Type owner) => tester
        .widget<Visibility>(
          find.descendant(
            of: find.byType(owner, skipOffstage: false),
            matching: find.byType(Visibility, skipOffstage: false),
            skipOffstage: false,
          ),
        )
        .visible;

    for (final (name, owner, open) in [
      ('la touche', SurpriseKey, 'Une surprise'),
      ('le message secret', SecretNote, 'Message secret : Bien trouvé'),
    ]) {
      testWidgets('le cœur ne retrouve $name qu’à la fin', (tester) async {
        final app = AppRobot(tester);
        await app.open(messages: messages);
        await app.type('2*3=');
        await tester.pumpAndSettle();
        expect(isHome(tester, owner), isTrue);

        await app.press(open);
        await tester.pumpAndSettle();
        expect(isHome(tester, owner), isFalse);

        await tester.tap(find.bySemanticsLabel('Refermer'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(isHome(tester, owner), isFalse);

        await tester.pumpAndSettle();
        expect(isHome(tester, owner), isTrue);
      });
    }

    testWidgets('le cœur revient sans à-coup', (tester) async {
      final app = AppRobot(tester);
      await app.open(messages: messages);
      await openSurprise(app);
      await tester.tap(find.bySemanticsLabel('Refermer'));
      await tester.pump();

      // Le premier tracé est l'écran entier, le cœur suit.
      await tester.pump(const Duration(milliseconds: 16));
      final centers = <double>[];
      while (find.byType(HeartIris).evaluate().isNotEmpty) {
        final clip = tester.widget<ClipPath>(
          find
              .descendant(
                of: find.byType(HeartIris),
                matching: find.byType(ClipPath),
              )
              .first,
        );
        final path = clip.clipper!.getClip(const Size(411, 923));
        centers.add(path.getBounds().center.dy);
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(centers, hasLength(greaterThan(20)));
      final travel = centers.last - centers.first;
      for (var i = 1; i < centers.length; i++) {
        expect((centers[i] - centers[i - 1]).abs() / travel, lessThan(0.1));
      }
    });

    for (final isStill in [false, true]) {
      final motion = isStill ? 'sans animation' : 'avec animation';
      testWidgets('un double appui pour fermer n’écrit rien, $motion', (
        tester,
      ) async {
        for (final delay in [40, 150, 280]) {
          final app = AppRobot(tester);
          await app.open(messages: messages, isStill: isStill);
          final key = tester.getCenter(app.key('7'));
          await openSurprise(app);
          await tester.pump(const Duration(milliseconds: 600));
          await tester.tapAt(key);
          await tester.pump();
          await tester.pump(Duration(milliseconds: delay));
          await tester.tapAt(key);
          await tester.pumpAndSettle();
          expect(find.byType(HeartIris), findsNothing, reason: '$delay ms');
          expect(app.display.$1, 'Rien de saisi', reason: '$delay ms');

          await tester.pump(const Duration(milliseconds: 300));
          await app.type('7');
          expect(app.display.$1, '7', reason: '$delay ms');
        }
      });
    }

    testWidgets('un appui pendant la fermeture ouvre la suivante', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(messages: messages);
      await openSurprise(app);
      await tester.tap(find.bySemanticsLabel('Refermer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 380));
      await openSurprise(app);
      expect(find.byType(HeartIris), findsOneWidget);
    });
  });

  testWidgets('le cœur bat deux fois à l’ouverture', (tester) async {
    Future<int> beats({required bool isStill}) async {
      await AppRobot(tester).open(isStill: isStill, settle: false);
      final scale = find.descendant(
        of: find.byType(SurpriseKey),
        matching: find.byType(ScaleTransition),
      );
      var count = 0;
      var previous = 1.0;
      var isRising = false;
      for (var i = 0; i < 150; i++) {
        await tester.pump(const Duration(milliseconds: 20));
        final value = tester.widget<ScaleTransition>(scale).scale.value;
        if (value < previous && isRising) count++;
        isRising = value > previous || value == previous && isRising;
        previous = value;
      }
      expect(previous, 1);
      return count;
    }

    expect(await beats(isStill: false), 2);
    expect(await beats(isStill: true), 0);
  });

  group('son', () {
    const withSound = [
      {'text': 'Écoute', 'audio': 'air.mp3'},
    ];

    Future<(AppRobot, FakeAudio)> openSound(
      WidgetTester tester, {
      bool isStill = false,
    }) async {
      final audio = FakeAudio();
      final app = AppRobot(tester);
      await app.open(
        messages: withSound,
        media: {'audio/air.mp3': Uint8List(8)},
        isStill: isStill,
      );
      await openSurprise(app);
      await tester.pump(const Duration(milliseconds: 600));
      return (app, audio);
    }

    Future<void> tapSound(WidgetTester tester, String label) async {
      await tester.tap(find.bySemanticsLabel(label));
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 20));
      }
    }

    testWidgets('se lance, se met en pause et reprend', (tester) async {
      final (_, audio) = await openSound(tester);
      await tapSound(tester, 'Écouter');
      expect(audio.isPlaying, isTrue);
      expect(
        audio.focus,
        AndroidAudioFocus.gainTransient,
        reason: 'la musique d’une autre app reprendra ensuite',
      );
      await tapSound(tester, 'Mettre en pause');
      expect(audio.isPlaying, isFalse);
      await tapSound(tester, 'Écouter');
      expect(audio.isPlaying, isTrue);
      expect(audio.loaded, 1);
    });

    testWidgets('repart du début une fois terminé', (tester) async {
      final (_, audio) = await openSound(tester);
      await tapSound(tester, 'Écouter');
      audio.complete();
      await tester.pumpAndSettle();
      await tapSound(tester, 'Écouter');
      expect(audio.isPlaying, isTrue);
    });

    testWidgets('un second appui pendant le chargement le retient', (
      tester,
    ) async {
      final (_, audio) = await openSound(tester);
      await tester.tap(find.bySemanticsLabel('Écouter'));
      await tester.pump();
      await tapSound(tester, 'Mettre en pause');
      await tester.pumpAndSettle();
      expect(audio.isPlaying, isFalse);
    });

    testWidgets('s’arrête quand le message se referme', (tester) async {
      final (_, audio) = await openSound(tester);
      await tapSound(tester, 'Écouter');
      await tester.tap(find.bySemanticsLabel('Refermer'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));
      expect(audio.isPlaying, isFalse, reason: 'dès le début de la fermeture');
      await tester.pumpAndSettle();
      expect(audio.isPlaying, isFalse);
    });

    testWidgets('s’arrête en arrière-plan et reprend à la demande', (
      tester,
    ) async {
      final (app, audio) = await openSound(tester);
      await app.leave();
      await app.comeBack();
      await tapSound(tester, 'Écouter');
      expect(audio.isPlaying, isTrue, reason: 'première écoute au retour');

      await app.leave();
      expect(audio.isPlaying, isFalse);
      expect(audio.hasFocus, isFalse, reason: 'les autres apps reprennent');
      await app.comeBack();
      expect(audio.isPlaying, isFalse, reason: 'rien ne repart tout seul');
      await tapSound(tester, 'Écouter');
      expect(audio.isPlaying, isTrue);
      await tapSound(tester, 'Mettre en pause');

      await app.leave();
      expect(audio.hasFocus, isFalse, reason: 'même déjà en pause');
      await app.comeBack();
    });

    testWidgets('garde l’écran allumé tant qu’il se joue', (tester) async {
      for (final isStill in [false, true]) {
        final (app, audio) = await openSound(tester, isStill: isStill);
        expect(app.isKeptAwake, isFalse);
        await tapSound(tester, 'Écouter');
        expect(app.isKeptAwake, isTrue);
        await tapSound(tester, 'Mettre en pause');
        expect(app.isKeptAwake, isFalse, reason: 'en pause');

        await tapSound(tester, 'Écouter');
        audio.complete();
        await tester.pumpAndSettle();
        expect(app.isKeptAwake, isFalse, reason: 'à la fin');

        await tapSound(tester, 'Écouter');
        expect(app.isKeptAwake, isTrue);
        await app.leave();
        expect(app.isKeptAwake, isFalse, reason: 'en arrière-plan');
        await app.comeBack();

        await tapSound(tester, 'Écouter');
        await tester.tap(find.bySemanticsLabel('Refermer'));
        await tester.pumpAndSettle();
        expect(app.isKeptAwake, isFalse, reason: 'message refermé');
      }
    });

    testWidgets('se met en pause si une autre app prend le son', (
      tester,
    ) async {
      final (app, audio) = await openSound(tester);
      Future<void> listen(Duration duration) async {
        final end = tester.binding.clock.fromNowBy(duration);
        while (tester.binding.clock.now().isBefore(end)) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await tapSound(tester, 'Écouter');
      await listen(const Duration(seconds: 12));
      expect(audio.isPlaying, isTrue);
      expect(app.isKeptAwake, isTrue);

      audio.interrupt();
      await listen(const Duration(seconds: 5));
      expect(app.isKeptAwake, isFalse);
      await tapSound(tester, 'Écouter');
      expect(audio.isPlaying, isTrue);
      await listen(const Duration(seconds: 12));
      expect(app.isKeptAwake, isTrue);
    });

    testWidgets('illisible, il le dit et le message reste', (tester) async {
      final (app, audio) = await openSound(tester);
      audio.isBroken = true;
      await tapSound(tester, 'Écouter');
      expect(find.text('Le son n’a pas voulu se lancer.'), findsOneWidget);
      expect(find.text('Écoute'), findsOneWidget);
      expect(app.isKeptAwake, isFalse);
    });
  });

  group('photo', () {
    testWidgets('est montrée entière, verticale ou horizontale', (
      tester,
    ) async {
      for (final (width, height) in [(900, 1600), (1600, 900), (40, 40)]) {
        final app = AppRobot(tester);
        await app.open(
          media: {'images/photo.png': await app.picture(width, height)},
        );
        await openSurprise(app);
        await app.waitForPictures();

        final photo = tester.getRect(find.byType(RawImage));
        final screen = tester.getRect(find.byType(PictureView));
        expect(photo.width / photo.height, closeTo(width / height, 0.02));
        expect(screen.expandToInclude(photo), screen);
      }
    });

    testWidgets('est décodée à la taille affichée', (tester) async {
      imageCache.clear();
      final app = AppRobot(tester);
      await app.open(
        media: {'images/photo.png': await app.picture(3000, 2000)},
      );
      await openSurprise(app);
      await app.waitForPictures();
      final image = tester.widget<RawImage>(find.byType(RawImage)).image!;
      expect(image.width, lessThanOrEqualTo(411));

      await tester.tap(find.bySemanticsLabel('Refermer'));
      await tester.pumpAndSettle();
      expect(imageCache.currentSize, 0, reason: 'la mémoire est rendue');
    });

    testWidgets('illisible, elle laisse sa place à une autre surprise', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(
        messages: [
          {'text': 'Me voilà'},
        ],
        media: {
          for (var i = 0; i < 4; i++) 'images/$i.jpg': Uint8List.fromList([1]),
        },
      );
      await openSurprise(app);
      await app.waitForPictures();
      expect(find.text('Me voilà'), findsOneWidget);
    });

    testWidgets('illisible, elle n’écarte pas les photos valides', (
      tester,
    ) async {
      final app = AppRobot(tester);
      final valid = {
        for (var i = 1; i <= 3; i++) 'images/$i.png': await app.picture(i, 9),
      };
      await app.open(
        messages: [
          {'text': 'Un mot'},
        ],
        media: {
          ...valid,
          for (var i = 4; i < 10; i++) 'images/$i.jpg': Uint8List.fromList([1]),
        },
      );
      final widths = <int>{};
      for (var i = 0; i <= valid.length; i++) {
        await openSurprise(app);
        await app.waitForPictures();
        await tester.pumpAndSettle();
        for (final image in tester.widgetList<RawImage>(
          find.byType(RawImage),
        )) {
          widths.add(image.image!.width);
        }
        await tester.tap(find.bySemanticsLabel('Refermer'));
        await tester.pumpAndSettle();
      }
      expect(widths, {1, 2, 3});
    });

    testWidgets('si rien n’est lisible, la surprise se referme', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(
        media: {
          for (var i = 0; i < 3; i++) 'images/$i.jpg': Uint8List.fromList([1]),
        },
      );
      await openSurprise(app);
      await app.waitForPictures();
      await tester.pumpAndSettle();
      expect(find.byType(HeartIris), findsNothing);
      await app.type('7');
      expect(app.display.$1, '7');
    });
  });

  group('jeu', () {
    const game = {
      'enabled': true,
      'steps': [
        {
          'id': 'debut',
          'question': 'On y va ?',
          'options': [
            {'label': 'Oui', 'next': 'fin'},
            {'label': 'Non', 'next': 'insiste'},
            {'label': 'Peut-être', 'next': 'fin'},
          ],
        },
        {
          'id': 'insiste',
          'question': 'Vraiment ?',
          'options': [
            {'label': 'Bon, oui', 'next': 'fin'},
          ],
        },
        {'id': 'fin', 'text': 'En route !', 'autoCloseSeconds': 5},
      ],
    };

    testWidgets('suit les réponses, puis se referme tout seul', (tester) async {
      final app = AppRobot(tester);
      await app.open(game: game);
      await openSurprise(app);
      await tester.tapAt(const Offset(200, 860));
      await tester.pumpAndSettle();
      expect(find.text('On y va ?'), findsOneWidget, reason: 'à côté');

      await tester.tap(find.text('Non'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Vraiment ?'), findsOneWidget);
      await tester.tap(find.text('Bon, oui'));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('En route !'), findsOneWidget);

      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      expect(find.byType(HeartIris), findsNothing);
    });

    testWidgets('le cœur se vide au rythme du temps qui reste', (tester) async {
      final heart = find.byWidgetPredicate(
        (widget) => widget is Align && widget.heightFactor != null,
      );
      for (final isStill in [false, true]) {
        final app = AppRobot(tester);
        await app.open(game: game, isStill: isStill);
        await openSurprise(app);
        await tester.pump(const Duration(milliseconds: 600));
        await tester.tap(find.text('Oui'));
        await tester.pump();
        for (final (seconds, left) in [(1, 0.8), (3, 0.2)]) {
          await tester.pump(Duration(seconds: seconds));
          final shown = tester.widget<Align>(heart).heightFactor;
          expect(shown, closeTo(left, 0.02), reason: 'sans animation $isStill');
        }
        await tester.pump(const Duration(milliseconds: 1100));
        await tester.pumpAndSettle();
        expect(find.byType(HeartIris), findsNothing);
      }
    });

    testWidgets('la fin attend le retour de qui a quitté l’app', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(game: game);
      await openSurprise(app);
      await tester.tap(find.text('Oui'));
      await tester.pump(const Duration(seconds: 2));

      await app.leave();
      await tester.pump(const Duration(minutes: 1));
      await app.comeBack();
      await tester.pump(const Duration(milliseconds: 2500));
      expect(find.text('En route !'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect(find.byType(HeartIris), findsNothing);
    });

    testWidgets('un double appui ne répond qu’à une question', (tester) async {
      for (final isStill in [false, true]) {
        final app = AppRobot(tester);
        await app.open(game: game, isStill: isStill);
        await openSurprise(app);
        await tester.pump(const Duration(milliseconds: 400));
        final no = tester.getCenter(find.text('Non'));
        await tester.tapAt(no);
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 40));
          for (final answer in ['Bon, oui', 'Non']) {
            if (tester.any(find.text(answer))) {
              await tester.tapAt(tester.getCenter(find.text(answer).last));
            }
          }
        }
        await tester.pumpAndSettle();
        expect(find.text('Vraiment ?'), findsOneWidget);
      }
    });

    testWidgets('un double appui laisse lire la fin', (tester) async {
      for (final delay in [60, 150, 250, 340]) {
        final app = AppRobot(tester);
        await app.open(game: game);
        await openSurprise(app);
        final yes = tester.getCenter(find.text('Oui'));
        await tester.tapAt(yes);
        await tester.pump(Duration(milliseconds: delay));
        await tester.tapAt(yes);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('En route !'), findsOneWidget, reason: '$delay ms');

        await tester.tapAt(yes);
        await tester.pumpAndSettle();
        expect(find.byType(HeartIris), findsNothing, reason: '$delay ms');
        await tester.pump(const Duration(seconds: 6));
      }
    });

    testWidgets('fermé avant la fin, il ne referme rien d’autre ensuite', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(game: game);
      await openSurprise(app);
      await tester.tap(find.text('Oui'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tapAt(const Offset(200, 860));
      await tester.pumpAndSettle();
      await app.press('Historique');
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('Historique'), findsOneWidget);
    });

    testWidgets('fermé juste avant la fin, il laisse ouverte la suivante', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(game: game);
      await openSurprise(app);
      await tester.tap(find.text('Oui'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 4570));
      await tester.tapAt(const Offset(200, 860));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 380));
      await app.press('Une surprise');
      await tester.pumpAndSettle(const Duration(milliseconds: 16));
      expect(find.text('On y va ?'), findsOneWidget);
    });
  });

  group('jeu, sur un petit écran', () {
    const answers = [
      'Oui',
      'Seulement si tu m’emmènes voir la mer, et qu’on mange une glace',
      'Non',
      'Plus tard',
    ];
    final game = {
      'enabled': true,
      'steps': [
        {
          'id': 'debut',
          'question': 'Une question un peu longue, pour voir. ' * 4,
          'options': [
            for (final label in answers) {'label': label, 'next': 'fin'},
          ],
        },
        {'id': 'fin', 'text': 'Fin'},
      ],
    };

    Future<void> openGame(WidgetTester tester) async {
      final app = AppRobot(tester);
      await app.open(game: game, size: const Size(360, 640), textScale: 1.3);
      await openSurprise(app);
      await tester.pump(const Duration(milliseconds: 400));
    }

    testWidgets('faire défiler depuis une réponse ne la choisit pas', (
      tester,
    ) async {
      await openGame(tester);
      final answer = find.text(answers.first);
      await tester.ensureVisible(answer);
      await tester.pumpAndSettle();
      for (final distance in [25.0, 45.0]) {
        await tester.drag(answer, Offset(0, distance));
        await tester.pumpAndSettle();
        expect(find.text('Fin'), findsNothing, reason: '$distance');
      }
      await tester.ensureVisible(answer);
      await tester.pumpAndSettle();
      await tester.tap(answer);
      await tester.pumpAndSettle();
      expect(find.text('Fin'), findsOneWidget);
    });

    testWidgets('une longue réponse garde sa taille de texte', (tester) async {
      await openGame(tester);
      final boxes = [
        for (final label in answers)
          tester.renderObject<RenderBox>(find.text(label)),
      ];
      for (final box in boxes) {
        final drawn =
            box.localToGlobal(box.size.bottomRight(Offset.zero)) -
            box.localToGlobal(Offset.zero);
        expect(drawn.dy, moreOrLessEquals(box.size.height));
      }
    });
  });

  group('message secret', () {
    const secret = [
      {'text': 'Bien trouvé', 'when': '1402'},
      {'text': 'Bonjour'},
    ];

    testWidgets('apparaît avec son résultat, sans cacher le calcul', (
      tester,
    ) async {
      final app = AppRobot(tester);
      await app.open(messages: secret);
      await app.type('701*2');
      expect(find.text('Bien trouvé'), findsNothing);
      await app.type('=');
      await tester.pumpAndSettle();
      expect(find.text('Bien trouvé'), findsOneWidget);
      expect(app.display.$2, 'égale 1402');

      await app.type('5');
      await tester.pumpAndSettle();
      expect(find.text('Bien trouvé'), findsNothing);
    });

    testWidgets('apparaît même si ses contenus arrivent après le résultat', (
      tester,
    ) async {
      final app = AppRobot(tester, reading: const Duration(seconds: 3));
      await app.open(messages: secret);
      await app.type('701*2=');
      await app.settle();
      expect(find.text('Bien trouvé'), findsNothing);

      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(seconds: 1));
      }
      expect(find.text('Bien trouvé'), findsOneWidget);
    });

    testWidgets('s’ouvre en grand au doigt', (tester) async {
      final app = AppRobot(tester);
      await app.open(messages: secret);
      await app.type('1401+1=');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bien trouvé'));
      await tester.pumpAndSettle();
      expect(find.byType(HeartIris), findsOneWidget);
    });

    testWidgets('ne sort jamais au tirage', (tester) async {
      final app = AppRobot(tester);
      await app.open(messages: secret);
      for (var i = 0; i < 6; i++) {
        await openSurprise(app);
        expect(find.text('Bonjour'), findsOneWidget);
        await tester.tap(find.bySemanticsLabel('Refermer'));
        await tester.pumpAndSettle();
      }
    });
  });

  testWidgets('la croix referme, même après un appui prolongé', (tester) async {
    final app = AppRobot(tester);
    await app.open(
      messages: [
        {'text': 'Coucou'},
      ],
    );
    for (final press in [tester.tap, tester.longPress]) {
      await openSurprise(app);
      await tester.pump(const Duration(milliseconds: 600));
      await press(find.bySemanticsLabel('Refermer'));
      await tester.pumpAndSettle();
      expect(find.text('Coucou'), findsNothing);
      expect(find.text('Refermer'), findsNothing);
    }
  });

  testWidgets('sans animations, la surprise est là tout de suite', (
    tester,
  ) async {
    final app = AppRobot(tester);
    await app.open(
      messages: [
        {'text': 'Coucou'},
      ],
      isStill: true,
    );
    await app.press('Une surprise');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('Coucou'), findsOneWidget);
    final iris = tester.widget<HeartIris>(find.byType(HeartIris));
    expect(iris.animation.isCompleted, isTrue);
    await tester.pumpAndSettle(const Duration(seconds: 1));
  });
}
