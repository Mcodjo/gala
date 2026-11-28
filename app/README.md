# Application Codly (Flutter)

Application mobile Android et iOS, avec Riverpod pour l'état.

## Statut

Vérifié avec Flutter 3.50.1 :
- `flutter analyze` : aucune erreur ni avertissement (seulement l'information de dépréciation de `material.dart` au profit de `material_ui`, sans effet pour l'instant).
- `flutter test` : 7 tests d'interface qui passent (onboarding, écrans verrouillés).
- `flutter build web` : compile.
- Parcours complet vérifié dans un navigateur contre le vrai backend : onboarding, inscription, profil, premier parcours, une partie de HTML, résultat, profil.

Pas encore vérifié : compilation Android et iOS (SDK Android et Xcode absents), test sur un vrai téléphone. Les dossiers `android/` et `ios/` ne sont pas générés. Depuis ce dossier :

```sh
flutter create . --org app.codly --project-name codly
flutter pub get
flutter run --dart-define=API_BASE=http://10.0.2.2:8000/api
```

`10.0.2.2` est l'adresse de ta machine vue depuis l'émulateur Android. Sur iOS ou un vrai téléphone, utilise l'adresse de ton serveur. Lance l'API avec `php artisan serve --host=0.0.0.0` dans `backend/` (voir le README racine).

## Écrans (maquettes dans Calque)

| Fichier | Écran |
|---|---|
| `lib/screens/onboarding_screen.dart` | Bienvenue, 3 slides, création du profil (avatar et pseudo), premier parcours |
| `lib/screens/auth_screen.dart` | Connexion et inscription |
| `lib/screens/home_shell.dart` | Navigation Jouer / Parcours / Classement / Profil |
| `lib/screens/parcours_screen.dart` | Accueil (étoiles, progression, langages verrouillés), carte des niveaux, récit |
| `lib/screens/game_screen.dart` | Question, chrono, indice, correction (« Pourquoi ? », « Bien joué ») |
| `lib/screens/result_screen.dart` | Résultat d'un niveau, défi final réussi (badge, rang) ou perdu |
| `lib/screens/classement_screen.dart` | Classement par période et par langage |
| `lib/screens/profil_screen.dart` | Profil, badges, modification du pseudo et de l'avatar, export, déconnexion, suppression |

Les fenêtres « Comment ça marche » et « Du nouveau » sont dans `lib/widgets/modals.dart`. Pas encore fait : cache hors ligne.

## Identité

Couleurs et composants (`ChunkyCard`, `ChunkyButton`, `StarIcon`) dans `lib/theme.dart`. Police Montserrat embarquée dans `assets/fonts/` (licence OFL).
