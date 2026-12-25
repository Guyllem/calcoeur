import 'package:calcoeur/features/surprises/domain/surprise.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  List<String> found(List<String> assets) => [
    for (final picture in PictureSurprise.among(assets)) picture.asset,
  ];

  test('retient les formats affichables, quelle que soit la casse', () {
    final assets = [
      for (final extension in [
        'JPG',
        'avif',
        'bmp',
        'gif',
        'heic',
        'heif',
        'jpeg',
        'png',
        'webp',
      ])
        '$root/images/photo.$extension',
    ];
    expect(found(assets), unorderedEquals(assets));
    expect(found(['$root/gifs/a.GIF', '$root/gifs/b.webp']), hasLength(2));
  });

  test('ignore les fichiers cachés, les autres formats et dossiers', () {
    expect(
      found([
        '$root/images/.gitkeep',
        '$root/images/._photo.jpg',
        '$root/images/notes.txt',
        '$root/images/sans-extension',
        '$root/images/film.mp4',
        '$root/gifs/.gitkeep',
        '$root/gifs/photo.jpg',
        '$root/audio/pochette.jpg',
        '$root/icon.png',
        'assets/brand/icon.png',
      ]),
      isEmpty,
    );
  });

  test('distingue les images animées', () {
    bool animated(String asset) =>
        PictureSurprise.among([asset]).single.animated;

    expect(animated('$root/images/photo.webp'), isFalse);
    expect(animated('$root/images/danse.gif'), isTrue);
    expect(animated('$root/gifs/danse.webp'), isTrue);
  });

  test('garde un ordre stable et les noms tels quels', () {
    const assets = [
      '$root/gifs/a.gif',
      '$root/images/Été à la mer (2).jpg',
      '$root/images/a.png',
      '$root/images/B.png',
    ];
    final sorted = found(assets);
    expect(sorted, unorderedEquals(assets));
    expect(found(assets.reversed.toList()), sorted);
  });

  test('son identifiant dépend de son chemin', () {
    final picture = PictureSurprise.among(['$root/images/a.png']).single;
    expect(picture.id, 'image:$root/images/a.png');
  });
}
