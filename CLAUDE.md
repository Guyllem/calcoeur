# Calcœur

Calculatrice scientifique Android (Flutter) que l'on personnalise pour l'offrir.

## Commandes

- Flutter est fixé par FVM (`.fvmrc`) : `fvm flutter …` (dans Git Bash : `fvm.bat flutter …`).
- `fvm dart format lib test` · `fvm flutter analyze` · `fvm flutter test` · `fvm flutter build apk --release`

## Architecture

- **Feature-first** dans `lib/features/`, chaque feature découpée en `domain/` (Dart pur), `data/` et `presentation/`.
- État : `ChangeNotifier` et `ValueNotifier` de Flutter, sans librairie.
- Une expression est une liste de `Token`. Un seul analyseur la transforme en arbre, qui sert au calcul et à l'affichage.

## Conventions

- Commentaires en docstrings uniquement, en français. Identifiants en anglais.
- `.withValues(alpha:)`, jamais `.withOpacity()`.
- Toute couleur vient de `Velvet`, tout symbole vient de la police Nunito ou de `core/widgets/`.

## Contenus personnels

- Tout se passe dans `assets/personalization/`. Les fichiers personnels sont ignorés par git, leurs
  équivalents `*.example.json` sont suivis et servent de contenu par défaut.
- **Aucune donnée personnelle dans un fichier suivi** : ni photo, ni message, ni prénom, y compris dans
  les tests, les captures et les messages de commit.

## Git

- Branches : `main`, `develop`, `feature/<nom>`.
- Commits en français : `type (scope) : message` (`feature`, `fix`, `docs`, `config`, `test`, `refactor`).
- Les fichiers de `docs/superpowers/` ne sont jamais commités.
