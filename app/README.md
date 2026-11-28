# Application Codly (Flutter)

Application mobile Android et iOS, avec Riverpod pour l'état.

## Statut

Le code est écrit mais **n'a pas été compilé ni exécuté** : le SDK Flutter n'était pas disponible dans l'environnement où il a été rédigé. Attends-toi à corriger quelques erreurs de compilation au premier lancement. Le backend, lui, est testé (`backend/`, 10 tests).

Les dossiers de plateforme (`android/`, `ios/`) ne sont pas encore générés. Depuis ce dossier :

```sh
flutter create . --org app.codly --project-name codly
flutter pub get
flutter run --dart-define=API_BASE=http://10.0.2.2:8000/api
```

`10.0.2.2` est l'adresse de ta machine vue depuis l'émulateur Android. Sur iOS ou un vrai téléphone, utilise l'adresse de ton serveur. Lance l'API avec `php artisan serve --host=0.0.0.0` dans `backend/` (voir le README racine).

## Écrans (maquettes dans Calque)

| Fichier | Écran |
|---|---|
| `lib/screens/auth_screen.dart` | Connexion et inscription |
| `lib/screens/home_shell.dart` | Navigation Jouer / Parcours / Classement / Profil |
| `lib/screens/parcours_screen.dart` | Choix du langage, carte des niveaux, récit |
| `lib/screens/game_screen.dart` | Question, chrono, indice, correction |
| `lib/screens/result_screen.dart` | Résultat : étoiles, score, temps |
| `lib/screens/classement_screen.dart` | Classement semaine, mois, tout temps |
| `lib/screens/profil_screen.dart` | Profil, badges, export, déconnexion, suppression |

Les fenêtres « Comment ça marche » (au premier lancement et via le bouton ?) et « Du nouveau » (quand un parcours apparaît) sont dans `lib/widgets/modals.dart`. Pas encore fait : cache hors ligne.

## Identité

Couleurs et composants (`ChunkyCard`, `ChunkyButton`, `StarIcon`) dans `lib/theme.dart`. Police Montserrat embarquée dans `assets/fonts/` (licence OFL).
