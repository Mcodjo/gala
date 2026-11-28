# Codly

*Code. Joue. Progresse.*

Codly est un jeu mobile pour apprendre à coder en jouant. Le joueur suit un parcours par langage (HTML, CSS, JavaScript, PHP, SQL, Python). Chaque notion se joue en quelques questions chronométrées (QCM et code à trous), rapporte de 1 à 3 étoiles et débloque la suivante. Un défi final récompense le parcours par un badge, et un classement hebdomadaire, mensuel et global met les joueurs en compétition.

Codly est le premier jeu d'une gamme de jeux éducatifs tech (Scalup, Hackr, Rushd à venir). Le moteur (questions, sessions, scores, étoiles, classement, profil) est conçu pour être réutilisé.

## État du projet

| Partie | État |
|---|---|
| Identité visuelle (logo Level Rings, charte, icônes) | Faite, dans `branding/` |
| Maquettes | Dans Calque : https://calque.hoddglobal.com/c/8G8zEEuF_r |
| Backend Laravel (API, moteur de jeu, tests) | Fait, 18 tests qui passent |
| Parcours HTML, CSS, JavaScript, PHP, SQL, Python | Faits : 5 niveaux de 24 questions et un défi final chacun, soit 720 questions avec une explication rédigée pour chacune |
| Application Flutter | Écrite dans `app/` : analyse sans erreur, 7 tests, build web et parcours complet vérifiés contre le backend. Android et iOS non compilés |
| Onboarding, profil (avatar, pseudo), fenêtres « Comment ça marche » et « Du nouveau » | Faits dans l'application |
| Cache hors ligne | À faire |

## Contenu et explications

La banque compte 720 questions : 6 langages, 5 niveaux chacun, 24 questions par niveau (QCM et code à trous). Une partie tire 5 questions au hasard dans la banque du niveau et le défi final en tire 10 dans tout le parcours : deux parties successives ne posent pas les mêmes questions.

Les questions sont formulées à partir de cours en ligne (W3Schools, MDN Web Docs, manuel PHP, documentation PostgreSQL, documentation Python). Pour chaque notion, les pages correspondantes ont été lues puis les questions ont été rédigées avec des mots à nous, sans copier les quiz existants.

Chaque question a une explication rédigée spécifiquement : elle dit pourquoi la réponse est la bonne et, quand c'est utile, en quoi les mauvaises réponses se trompent. Elle s'affiche dans l'application après chaque réponse.

Chaque question garde en interne l'adresse de la page dont elle est tirée (champ `source` en base de données). Les sources ne sont jamais renvoyées par l'API ni affichées au joueur.

Une relecture humaine des questions reste nécessaire avant une mise en ligne. Pour ajouter des questions, modifie `backend/database/seeders/data/<langage>.json` (la bonne réponse est toujours le premier choix, le serveur mélange l'ordre) puis `php artisan migrate:fresh --seed`.

## Règles du jeu

- **Parcours** : une liste de niveaux (notions) par langage. Le niveau suivant se débloque dès que le précédent a au moins 1 étoile.
- **Ordre des langages** : HTML, CSS, JavaScript, PHP, SQL, Python. Seul HTML est ouvert au départ. Chaque langage se débloque quand le **défi final** du précédent est réussi (le badge est obtenu) : CSS après HTML, JavaScript après CSS, et ainsi de suite. Un défi final raté ne débloque rien.
- **Questions** : QCM ou trou à remplir, 4 choix, une seule bonne réponse. Ordre des choix mélangé à chaque partie, pas de retour arrière.
- **Chrono** : 20 secondes par question. Au-delà, la réponse est comptée fausse.
- **Points** : bonne réponse = 100 points + jusqu'à 100 points de bonus de vitesse. Un indice (deux mauvais choix éliminés) divise les points de la question par deux.
- **Étoiles** : moins de 60 % de bonnes réponses = 0 étoile (niveau à rejouer). À partir de 60 % : 1 étoile. À partir de 80 % sans indice : 2 étoiles. 100 % sans indice et en moyenne 10 secondes ou moins par question : 3 étoiles. Avec un indice, 1 étoile maximum. Le meilleur résultat est conservé.
- **Défi final** : débloqué quand tous les niveaux ont au moins 1 étoile. 10 questions tirées sur tout le parcours, 3 vies. Une mauvaise réponse coûte une vie, un indice aussi. À zéro vie, le défi est perdu. Réussite = badge du langage.
- **Classement** : le score d'un joueur est la somme, par niveau, de son meilleur score sur la période (semaine, mois, tout temps), global ou par langage. L'e-mail n'est jamais affiché.

## Architecture

```
app/        Application mobile Flutter (Riverpod)
backend/    API Laravel 13 + Sanctum, base SQLite par défaut
branding/   Logo, charte, icônes, guide d'usage
```

Les scores, les étoiles, les vies et le chrono sont calculés uniquement côté serveur. Le serveur ne renvoie jamais la bonne réponse avant que le joueur ait répondu. Le temps retenu pour une réponse n'est jamais inférieur au temps mesuré par le serveur (moins 2 secondes de tolérance réseau), ce qui empêche de tricher sur le chrono.

### API

Toutes les routes, sauf l'inscription et la connexion, demandent un jeton Sanctum (`Authorization: Bearer ...`).

| Méthode | Route | Rôle |
|---|---|---|
| POST | `/api/register` | Inscription (pseudo, e-mail, mot de passe) |
| POST | `/api/login` | Connexion, renvoie un jeton |
| POST | `/api/logout` | Déconnexion |
| GET | `/api/parcours` | Liste des parcours |
| GET | `/api/parcours/{slug}` | Niveaux, étoiles, déblocage |
| POST | `/api/niveaux/{id}/sessions` | Démarre une partie, renvoie les questions |
| POST | `/api/sessions/{id}/reponses` | Envoie `{question_id, choix_id, temps_ms}` |
| POST | `/api/sessions/{id}/indice` | Prend un indice sur la question courante |
| GET | `/api/classement?periode=semaine\|mois\|tout&parcours=html` | Classement et rang du joueur |
| GET | `/api/joueurs/me/progression` | Étoiles, score total, badges, temps moyen |
| GET | `/api/joueurs/me/export` | Export des données du joueur |
| DELETE | `/api/joueurs/me` | Suppression du compte et des données |

## Lancer le backend

```sh
cd backend
composer install
cp .env.example .env && php artisan key:generate
touch database/database.sqlite
php artisan migrate --seed
php artisan serve
php artisan test
```

## Lancer l'application

Voir `app/README.md`.

## Identité visuelle

- Logo : symbole Level Rings (deux anneaux en C autour d'un point, le joueur) et nom « codly » en Montserrat Bold.
- Couleurs : violet `#5B2EFF`, encre `#0F0B2E`, lime `#B8F34A` (réservé au fond sombre), blanc.
- Typographie : Montserrat.
- Fichiers et règles d'usage : `branding/kit/` et `branding/kit/GUIDE.md`.

## Pistes suivantes

- Contenu : relecture humaine des questions, ajouter des niveaux et des questions.
- Questions à réordonner (drag and drop) pour Rushd.
- Cache hors ligne dans l'application, notifications de classement via les files Laravel.
- Recherche d'antériorité de la marque Codly avant tout usage commercial.
