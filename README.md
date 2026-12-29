<div align="center">

<img src="assets/brand/icon.png" width="112" alt="">

# Calcœur

**Une calculatrice scientifique à offrir.**

<img src="docs/captures/calcul.png" width="24%" alt="Un calcul avec une racine carrée et son résultat">
<img src="docs/captures/scientifique.png" width="24%" alt="Le clavier scientifique ouvert">
<img src="docs/captures/coeur.png" width="24%" alt="Une photo qui se découvre à travers un cœur">
<img src="docs/captures/message.png" width="24%" alt="Un message : Pause. Respire. Prends un biscuit.">

</div>

Calcœur est une vraie calculatrice, faite pour servir tous les jours. Elle a juste
une touche de plus que les autres : un cœur. Il tire au hasard un message, une
photo, un gif ou un mini-jeu, que vous avez préparés pour une seule personne.

Vous déposez vos contenus dans un dossier, vous construisez l’app, vous l’envoyez.
Il n’y a ni compte, ni serveur, ni publicité, et l’app n’a pas accès à Internet :
tout reste dans le téléphone.

## Ce qu’elle sait faire

**Calculer, sans mauvaise surprise**

- Exposants et racines s’écrivent comme sur le papier, le résultat s’affiche au
  fil de la saisie, et le curseur se déplace au doigt pour corriger au milieu.
- Trigonométrie en degrés ou en radians, logarithmes, puissances, racines,
  factorielles, combinaisons, pourcentages, notation scientifique, mémoire et
  historique.
- Les calculs se font en décimal sur 100 chiffres : `0,1 + 0,2` donne `0,3`, et
  `sin(180°)` donne `0`.
- Une erreur n’efface jamais la saisie : elle montre l’endroit qui pose problème.

**Surprendre, avec un peu de tact**

- Rien ne revient avant que toutes les surprises soient passées, même après un
  redémarrage. Un appui long sur le cœur rouvre la dernière.
- Un message peut avoir un son. Une photo est toujours montrée entière.
- Un message peut être secret : il n’apparaît que si un calcul tombe juste sur le
  nombre que vous avez choisi, une date par exemple.

## L’offrir, pas à pas

Aucune connaissance en programmation n’est nécessaire. Comptez une bonne heure la
première fois, surtout en téléchargements, et environ 15 Go libres.

### 1. Installer les outils, une seule fois

Créez d’abord un dossier `outils` : `C:\outils` sous Windows, `outils` dans votre
dossier personnel sous macOS.

1. **Git.** Sous Windows, installez [Git](https://git-scm.com/downloads/win) en
   gardant les choix proposés. Sous macOS, ouvrez le Terminal et tapez
   `xcode-select --install`.
2. **Android Studio.** Installez-le depuis
   [son site](https://developer.android.com/studio), ouvrez-le et laissez-le
   terminer sa configuration. Sur l’écran d’accueil, choisissez ensuite
   **More Actions › SDK Manager**, puis l’onglet **SDK Tools**. Cochez
   **Android SDK Command-line Tools** et validez avec **Apply**.
3. **Flutter 3.47.2**, la version avec laquelle l’app est testée. Téléchargez-la
   pour
   [Windows](https://storage.googleapis.com/flutter_infra_release/releases/stable/windows/flutter_windows_3.47.2-stable.zip),
   [Mac à puce Apple](https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_arm64_3.47.2-stable.zip)
   ou
   [Mac Intel](https://storage.googleapis.com/flutter_infra_release/releases/stable/macos/flutter_macos_3.47.2-stable.zip),
   puis décompressez l’archive dans `outils`. Vous obtenez un dossier `flutter`.

### 2. Télécharger Calcœur

En haut de cette page, cliquez sur **Code › Download ZIP** et ouvrez l’archive. Elle
contient un dossier `calcoeur-main` : placez-le dans `outils`, à côté de `flutter`, et
renommez-le `calcoeur`.

### 3. Construire l’app une première fois

**Sous Windows**, ouvrez PowerShell depuis le menu Démarrer, puis tapez ces lignes une
par une :

```powershell
$env:Path = "C:\outils\flutter\bin;$env:Path"
cd C:\outils\calcoeur
flutter doctor --android-licenses
flutter build apk --release
```

**Sous macOS**, ouvrez le Terminal et tapez celles-ci :

```sh
export PATH="$HOME/outils/flutter/bin:$PATH"
cd ~/outils/calcoeur
flutter doctor --android-licenses
flutter build apk --release
```

Les deux premières lignes sont à retaper dans chaque nouvelle fenêtre. La troisième
affiche les conditions d’utilisation d’Android : répondez `y` à chaque question. La
dernière construit l’app. Elle prend plusieurs minutes la première fois, puis annonce :

```
√ Built build\app\outputs\flutter-apk\app-release.apk
```

Ce fichier `app-release.apk`, c’est l’app. Elle contient pour l’instant les messages
d’exemple. En cas de souci, `flutter doctor` dit ce qui manque : seule la ligne
**Android toolchain** compte ici.

### 4. Y mettre vos contenus

Tout se passe dans le dossier [`assets/personalization`](assets/personalization), et
rien n’est obligatoire.

| À déposer | Ce que ça change |
|---|---|
| `app.json` | le nom de l’app et son identité |
| `icon.png` | son icône ; une simple photo carrée convient |
| `calculator.json` | le style des touches et les fonctions du clavier scientifique |
| `messages.json` | les messages, leurs sons, ceux qui restent secrets |
| `game.json` | le mini-jeu |
| `images/`, `gifs/`, `audio/` | les photos, les gifs et les sons |

Pour les photos et les gifs, il suffit de les déposer. Pour chaque fichier `.json`,
copiez l’exemple, retirez `.example` de son nom et modifiez la copie avec le Bloc-notes
ou TextEdit. Voici `app.json` :

```json
{ "name": "Pour Camille", "applicationId": "fr.dupont.camille" }
```

`applicationId` est l’identité de l’app pour Android ; personne ne la voit. Inventez la
vôtre, en trois mots sans accent ni espace, avant d’offrir l’app : en changer plus tard
créerait une deuxième app à côté de la première.

Et `messages.json` :

```json
[
  { "text": "Coucou, toi. 👋" },
  { "text": "Notre chanson", "audio": "chanson.mp3" },
  { "text": "Le plus beau jour de l’année.", "when": "1402" }
]
```

Le dernier message est secret : il apparaît quand un calcul donne `1402`. Le
[guide du dossier](assets/personalization/README.md) détaille chaque fichier, dont
celui du mini-jeu.

Relancez ensuite `flutter build apk --release`. S’il y a une virgule en trop ou un son
introuvable, la construction s’arrête et vous dit quoi corriger, dans quel fichier et
à quelle ligne.

### 5. L’envoyer et l’installer

Envoyez `app-release.apk` par un lien Google Drive, par câble, ou en tant que document
dans Signal ou WhatsApp. Gmail refuse les fichiers `.apk`.

Sur le téléphone, il suffit d’ouvrir le fichier. Android demande d’autoriser
l’installation depuis cette source, puis Play Protect peut proposer d’analyser l’app :
c’est normal pour une app qui ne vient pas du Play Store. Il faut Android 7 ou plus
récent.

Sur un Samsung récent, le **Bloqueur automatique** refuse d’abord l’installation.
Désactivez-le dans **Paramètres › Sécurité et confidentialité**, installez l’app, puis
réactivez-le.

> [!NOTE]
> À partir de 2027, Google vérifiera dans le monde entier qui distribue les apps
> Android. Un compte
> [« distribution limitée »](https://developer.android.com/developer-verification/guides/limited-distribution),
> gratuit et sans pièce d’identité, suffira pour une app offerte à ses proches. Vous y
> enregistrerez son `applicationId`, d’où l’intérêt d’en avoir un à vous, et votre clé de
> signature. Le téléphone de la personne devra aussi donner son accord.

## À savoir avant de l’offrir

- **Vos contenus peuvent être extraits.** Messages, photos et sons sont embarqués tels
  quels dans le fichier `.apk`. Quiconque le possède peut les en sortir : n’y mettez
  rien de confidentiel et ne publiez pas ce fichier.
- **Vos contenus ne partent pas sur GitHub.** Git ignore tout ce que vous déposez dans
  `assets/personalization`. Seuls les exemples y sont suivis.
- **Gardez la même clé.** Android n’accepte une mise à jour que si elle est signée avec
  la même clé que l’app installée. Si vous comptez ajouter des surprises plus tard,
  créez la vôtre maintenant.

### Créer sa clé de signature

Sans clé à vous, l’app est signée avec une clé de test propre à votre ordinateur. Tant
que vous construisez depuis ce même ordinateur, les mises à jour fonctionnent. S’il
change, il faudra désinstaller l’app, et perdre son historique, pour installer la
nouvelle version.

Pour l’éviter, créez une clé une fois pour toutes. La commande vous demande de choisir un
mot de passe d’au moins 6 caractères. Sous Windows :

```powershell
& "C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe" -genkeypair -dname "CN=Calcoeur" -keystore C:\outils\calcoeur.jks -alias calcoeur -keyalg RSA -keysize 4096 -validity 20000
```

Sous macOS :

```sh
"/Applications/Android Studio.app/Contents/jbr/Contents/Home/bin/keytool" -genkeypair -dname "CN=Calcoeur" -keystore ~/outils/calcoeur.jks -alias calcoeur -keyalg RSA -keysize 4096 -validity 20000
```

Créez ensuite le fichier `android/key.properties`, que Git ignore. Sous macOS, `storeFile`
ressemble à `/Users/camille/outils/calcoeur.jks`.

```properties
storeFile=C:/outils/calcoeur.jks
storePassword=votre mot de passe
keyAlias=calcoeur
keyPassword=votre mot de passe
```

Chaque construction dit quelle clé a signé l’app : vérifiez que c’est bien la vôtre.

Conservez une copie de `calcoeur.jks` et du mot de passe en lieu sûr : personne ne
pourra vous les redonner.

## Pour les développeurs

Flutter est fixé à la version 3.47.2 par [FVM](https://fvm.app) (`.fvmrc`). L’app est
uniquement destinée à Android.

```sh
fvm flutter run
fvm flutter test
fvm flutter analyze
fvm dart format lib test
```

### Architecture

```
lib/
├── app.dart                 assemble les deux fonctionnalités
├── core/                    couleurs, touches, icônes, nombres, stockage, fenêtre,
│                            lecture des contenus personnels
└── features/
    ├── calculator/
    │   ├── domain/          saisie, analyseur, calcul, écriture, grille de
    │   │                    touches : du Dart pur
    │   ├── data/            mémoire, unité d’angle, historique, saisie en
    │   │                    cours, style et touches choisis
    │   └── presentation/    contrôleur, écriture mathématique, écran
    └── surprises/
        ├── domain/          messages, images, jeu et tirage : du Dart pur
        ├── data/            lecture des contenus, surprises déjà vues
        └── presentation/    ouverture en cœur, message, photo, son, jeu
android/buildSrc/            nom, icône et vérification des contenus
```

Quelques choix qui expliquent le reste :

- **Une expression est une liste d’éléments typés**, jamais une chaîne de caractères.
  Un seul analyseur la transforme en arbre, qui sert à calculer, à dessiner les
  exposants, à copier le calcul et à le lire avec TalkBack. Il accepte une expression
  inachevée : c’est ce qui permet de la dessiner pendant la saisie.
- **Les nombres sont des décimaux de 100 chiffres**, écrits pour l’occasion. En virgule
  flottante, `1 000 000 − 999 999,9` laisse apparaître `0,0999999999767`.
- **La saisie est immuable.** Chaque appui crée un état relié au précédent, donc un
  effacement annule exactement un appui.
- **L’état tient dans `ChangeNotifier` et `ValueNotifier`.** Un appui ne reconstruit que
  l’affichage, et un test le vérifie.
- **La calculatrice n’attend jamais les surprises.** Messages, photos et
  jeu se chargent après la première image, et les photos sont décodées à la taille de
  l’écran. Seul `calculator.json` est lu avant, pour que les touches ne changent pas sous
  les yeux.
- **Le nom et l’icône sont générés par Gradle** depuis `assets/personalization`, sans
  toucher aux fichiers suivis par Git.

### Tests

Les règles de calcul, la saisie, l’écriture des nombres et le tirage ont leurs tests
unitaires. Les parcours complets sont joués au doigt dans des tests de widgets, du plus
petit téléphone à la tablette, avec le texte agrandi jusqu’à deux fois. Une épreuve tape
des milliers d’expressions au hasard et vérifie que chaque calcul copié se relit à
l’identique.

Les tests du générateur de nom et d’icône se lancent à part, avec le Java d’Android
Studio. Dans PowerShell :

```powershell
$env:JAVA_HOME = "C:\Program Files\Android\Android Studio\jbr"
fvm flutter build apk --config-only   # crée gradlew s’il n’existe pas encore
android\gradlew -p android/buildSrc test
```

## Licences

Le code est sous licence [MIT](LICENSE). La police [Nunito](assets/fonts/Nunito.ttf) est
sous [SIL Open Font License](assets/fonts/Nunito-OFL.txt).
