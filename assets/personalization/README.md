# Personnalisation

Déposez ici votre contenu, puis relancez `flutter run` / rebuild.

- **images/** : vos photos (`.jpg`, `.png`). Tirées au hasard par le bouton cœur.
- **gifs/** : vos gifs animés (`.gif`).
- **audio/** : vos sons (`.mp3`), référencés depuis `messages.json`.
- **messages.json** : copiez `messages.example.json` et éditez la liste. Un
  message peut avoir un `audio` optionnel (nom de fichier dans `audio/`).
- **game.json** : copiez `game.example.json` pour personnaliser le mini-jeu
  (mettez `"enabled": false` pour le désactiver).

Ces fichiers personnels sont ignorés par git (voir `.gitignore`).
