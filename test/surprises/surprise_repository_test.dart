import 'dart:convert';

import 'package:calcoeur/features/calculator/domain/decimal.dart';
import 'package:calcoeur/features/surprises/data/surprise_repository.dart';
import 'package:calcoeur/features/surprises/domain/surprise.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  const messages = '$root/messages.json';
  const game = '$root/game.json';
  final examples = <String, Object>{
    '$root/messages.example.json': '[{"text": "exemple"}]',
    '$root/game.example.json': jsonEncode(gameJson()),
  };

  Future<List<Surprise>> load(Map<String, Object> files) async {
    final bundle = FakeAssetBundle({...examples, ...files});
    return (await SurpriseRepository(bundle: bundle).loadContents()).drawable;
  }

  Iterable<String> ids(List<Surprise> surprises) =>
      surprises.map((surprise) => surprise.id);

  test('sans fichier personnel, sert les exemples', () async {
    final bundle = FakeAssetBundle(examples);
    final contents = await SurpriseRepository(bundle: bundle).loadContents();

    expect(ids(contents.drawable), ['message:exemple', 'jeu']);
    expect(bundle.reads, hasLength(3), reason: '${bundle.reads}');
  });

  test('les fichiers personnels remplacent les exemples', () async {
    final bundle = FakeAssetBundle({
      ...examples,
      messages: '[{"text": "perso"}]',
      game: '{"enabled": false}',
    });
    final contents = await SurpriseRepository(bundle: bundle).loadContents();

    expect(ids(contents.drawable), ['message:perso']);
    expect(bundle.reads, hasLength(3), reason: '${bundle.reads}');
  });

  test('un fichier invalide est remplacé par son exemple', () async {
    final notUtf8 = Uint8List.fromList(latin1.encode('[{"text": "été"}]'));
    for (final broken in <Object>['', '[{"text": ', '{}', 'null', notUtf8]) {
      expect(ids(await load({messages: broken})), [
        'message:exemple',
        'jeu',
      ], reason: '$broken');
    }
    for (final broken in <Object>['', '{"steps": ', '[]', notUtf8]) {
      expect(ids(await load({game: broken})), [
        'message:exemple',
        'jeu',
      ], reason: '$broken');
    }
  });

  test('une entrée défectueuse n’emporte pas les autres', () async {
    final surprises = await load({
      messages: '[{"text": "a"}, {"texte": "b"}, 3, {"text": "c"}]',
      game: '{"steps": []}',
    });
    expect(ids(surprises), ['message:a', 'message:c']);
  });

  test('accepte un fichier enregistré avec une marque d’ordre', () async {
    final surprises = await load({messages: '\uFEFF[{"text": "perso"}]'});
    expect(ids(surprises), ['message:perso', 'jeu']);
  });

  test('retrouve un son malgré la façon d’écrire les accents', () async {
    Future<String?> find(String name, {required String among}) async {
      final surprises = await load({
        messages: '[{"text": "a", "audio": "$name"}]',
        game: '{"enabled": false}',
        '$root/audio/$among': '',
      });
      return (surprises.single as MessageSurprise).audio;
    }

    for (final (name, file) in [
      ('Noël.mp3', 'Noël.mp3'),
      ('Noël.mp3', 'NOËL.MP3'),
      ('Noël.mp3', 'Noe\u0308l.mp3'),
      ('Noe\u0308l.mp3', 'Noël.mp3'),
      ('Dvořák.mp3', 'Dvor\u030ca\u0301k.mp3'),
      ('Nguyễn.mp3', 'Nguye\u0302\u0303n.mp3'),
    ]) {
      expect(await find(name, among: file), '$root/audio/$file');
    }
    expect(await find('Песня.mp3', among: 'Город.mp3'), isNull);
  });

  test('préfère le nom exact à un nom qui lui ressemble', () async {
    final surprises = await load({
      messages: '[{"text": "a", "audio": "Été.mp3"}]',
      game: '{"enabled": false}',
      '$root/audio/Été.MP3': '',
      '$root/audio/Été.mp3': '',
      '$root/audio/été.mp3': '',
    });
    final message = surprises.single as MessageSurprise;
    expect(message.audio, '$root/audio/Été.mp3');
  });

  test('associe les sons et les images trouvés dans les assets', () async {
    final surprises = await load({
      messages:
          '[{"text": "a", "audio": "Été (live) 1.MP3"},'
          ' {"text": "b", "audio": "absent.mp3"}]',
      game: '{"enabled": false}',
      '$root/audio/Été (live) 1.mp3': '',
      '$root/images/À la mer (2).jpg': '',
      '$root/images/.gitkeep': '',
      '$root/gifs/danse.gif': '',
    });

    final [first, second, ...pictures] = surprises;
    expect((first as MessageSurprise).audio, '$root/audio/Été (live) 1.mp3');
    expect((second as MessageSurprise).audio, isNull);
    expect(ids(pictures), [
      'image:$root/gifs/danse.gif',
      'image:$root/images/À la mer (2).jpg',
    ]);
  });

  test('met les messages secrets à part', () async {
    final bundle = FakeAssetBundle({
      ...examples,
      messages:
          '[{"text": "chut", "when": "1 402"}, {"text": "?", "when": "x"}]',
      game: '{"enabled": false}',
    });
    final contents = await SurpriseRepository(bundle: bundle).loadContents();

    expect(contents.drawable, isEmpty);
    expect(contents.secretFor(Decimal.tryParse('1402')!)?.text, 'chut');
  });

  test('sans manifeste lisible, ne contient rien et ne lève rien', () async {
    final bundle = FakeAssetBundle(examples, withManifest: false);
    final contents = await SurpriseRepository(bundle: bundle).loadContents();

    expect(contents.drawable, isEmpty);
    expect(contents.secrets, isEmpty);
  });

  group('surprises déjà vues', () {
    test('se retrouvent dans l’ordre', () async {
      final repository = SurpriseRepository(preferences: FakePreferences());
      expect(await repository.loadSeen(), isEmpty);

      await repository.saveSeen(['message:b', 'jeu', 'message:a']);
      expect(await repository.loadSeen(), ['message:b', 'jeu', 'message:a']);
    });

    test('un stockage en panne ne lève rien', () async {
      final repository = SurpriseRepository(
        preferences: FakePreferences(broken: true),
      );
      await repository.saveSeen(['jeu']);
      expect(await repository.loadSeen(), isEmpty);
    });
  });
}
