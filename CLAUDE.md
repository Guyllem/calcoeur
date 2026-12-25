# Calcœur

Calculatrice scientifique Android (Flutter) que l'on personnalise pour l'offrir.

## Commandes

- Flutter est fixé par FVM (`.fvmrc`) : `fvm flutter …` (dans Git Bash : `fvm.bat flutter …`).
- `fvm dart format lib test` · `fvm flutter analyze` · `fvm flutter test` · `fvm flutter build apk --release`
- Tests de `android/buildSrc` : `android/gradlew -p android/buildSrc test`, avec `JAVA_HOME` sur le dossier `jbr`
  d'Android Studio (`fvm flutter build apk --config-only` crée `gradlew`).

## Architecture

- **Feature-first** dans `lib/features/`, chaque feature découpée en `domain/` (Dart pur), `data/` et `presentation/`.
  `lib/core/` porte ce que les deux partagent : couleurs, touches, icônes, stockage.
- État : `ChangeNotifier` et `ValueNotifier` de Flutter, sans librairie. Un appui ne reconstruit que l'affichage.
- Une expression est une `List<Token>`, saisie par `Entry` (immuable). `parseExpression` en fait un arbre `Node`,
  qui sert au calcul (`Evaluator`), au dessin (`MathLayout`), à la copie (`writeText`) et à TalkBack
  (`speakExpression`). Un nouvel élément se déclare dans `Token`, puis l'analyseur Dart signale les `switch` à compléter.
- Les nombres sont des `Decimal` de 100 chiffres. On arrondit à 12 chiffres à l'affichage, jamais avant.
- `android/buildSrc` génère le nom et l'icône depuis `assets/personalization` et vérifie les contenus. Ses règles
  suivent celles de `lib/features/surprises/domain` : les modifier ensemble.

## Conventions

- Commentaires en docstrings uniquement, en français. Identifiants en anglais.
- `.withValues(alpha:)`, jamais `.withOpacity()`.
- Toute couleur vient de `Velvet`, tout symbole vient de la police Nunito ou de `core/widgets/`.
- L'app tutoie la personne qui la reçoit, sans la genrer. La documentation vouvoie celle qui la prépare.

## Contenus personnels

- Tout se passe dans `assets/personalization/`. Les fichiers personnels sont ignorés par git, leurs
  équivalents `*.example.json` sont suivis et servent de contenu par défaut.
- **Aucune donnée personnelle dans un fichier suivi** : ni photo, ni message, ni prénom, y compris dans
  les tests, les captures et les messages de commit.

## Git

- Branches : `main`, `develop`, `feature/<nom>`.
- Commits en français : `type (scope) : message` (`feature`, `fix`, `docs`, `config`, `test`, `refactor`).
- Les fichiers de `docs/superpowers/` ne sont jamais commités.
