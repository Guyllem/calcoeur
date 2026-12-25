# Personnaliser l’app

Tout se passe dans ce dossier. Rien n’est obligatoire : ce que vous ne fournissez
pas est remplacé par le contenu d’exemple.

| À déposer ici | Ce que ça change |
|---|---|
| `app.json` | le nom de l’app et son identité |
| `icon.png` | son icône : une image carrée, 1024 × 1024 pixels de préférence |
| `messages.json` | les petits mots |
| `game.json` | le mini-jeu |
| `images/` | les photos : `.jpg`, `.png`, `.webp`, `.gif`, `.bmp`, `.heic`, `.avif` |
| `gifs/` | les images animées : `.gif`, `.webp` |
| `audio/` | les sons, de préférence en `.mp3` |

Photos et gifs sont trouvés tout seuls : il suffit de les déposer. Une photo
`.heic` (iPhone) demande au moins Android 9 et certains téléphones ne la lisent
pas ; une `.avif` demande Android 12. Dans le doute, convertissez-les en `.jpg`.
Pour un gif, visez moins de 1000 pixels de large : au-delà, il peut saccader.

Pour chaque fichier `.json`, copiez l’exemple, retirez `.example` de son nom, puis
modifiez la copie avec le Bloc-notes ou un éditeur équivalent :
`messages.example.json` devient `messages.json`.

Reconstruisez ensuite l’app : vos contenus y sont embarqués à ce moment-là.

## `app.json`

```json
{ "name": "Pour Camille", "applicationId": "fr.dupont.camille" }
```

- `name` : le nom affiché sous l’icône.
- `applicationId` (facultatif) : l’identité de l’app pour Android. Inventez la vôtre,
  par exemple `fr.votrenom.prenom`, sans accent ni espace. Ne la changez plus une fois
  l’app offerte : ce serait une autre app. Avec deux identités différentes, deux versions
  cohabitent sur le même téléphone.

## `messages.json`

```json
[
  { "text": "Coucou, toi. 👋" },
  { "text": "Notre chanson", "audio": "chanson.mp3" },
  { "text": "Notre date !", "when": "1402" }
]
```

- `text` : le message.
- `audio` (facultatif) : le nom d’un fichier du dossier `audio/`, avec son extension.
- `when` (facultatif) : rend le message secret. Il n’apparaît que si un calcul
  donne ce résultat, jamais avec la touche cœur. Avec une virgule ou des espaces,
  gardez les guillemets : `"3,14"`, `"1 000"`. Un même nombre ne cache qu’un message.

## `game.json`

```json
{
  "enabled": true,
  "steps": [
    {
      "id": "debut",
      "question": "Pizza ce soir ?",
      "options": [
        { "label": "Oui", "next": "fin" },
        { "label": "Non", "next": "insiste" }
      ]
    },
    {
      "id": "insiste",
      "question": "Même avec double fromage ?",
      "options": [{ "label": "Bon, d’accord", "next": "fin" }]
    },
    { "id": "fin", "text": "Je commande !", "autoCloseSeconds": 5 }
  ]
}
```

- Le jeu commence à la première étape. `next` contient l’`id` de l’étape suivante.
- Une étape sans `options` termine le jeu. Elle se ferme seule après
  `autoCloseSeconds` secondes, ou à la main si ce champ est absent.
- Depuis chaque étape, il doit exister un chemin jusqu’à la fin.
- Pour ne pas avoir de jeu : `{ "enabled": false }`.

## Erreurs fréquentes

- **Une virgule en trop ou oubliée.** Il en faut une entre deux éléments, jamais
  après le dernier.
- **Des guillemets dans un texte.** Écrivez `« bonjour »` ou `\"bonjour\"`.
- **Un fichier nommé `messages.json.txt` ou `icon.png.jpg`.** Windows cache la fin des
  noms : dans l’Explorateur, activez Affichage, Afficher, Extensions de noms de fichiers.
- **Un son introuvable.** Le nom dans `audio` doit être celui du fichier, extension
  comprise.

Git ignore tout ce que vous déposez ici : rien ne sera publié. En revanche, vos fichiers
sont embarqués tels quels dans l’app, et une personne curieuse peut les en extraire. N’y
mettez rien de confidentiel.
