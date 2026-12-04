# GUIDE D'UTILISATION — FOOTBALL MANAGER ULTIMATE (Phase 1)

## Menu principal

- **Nouvelle carrière** : créez votre manager (nom, nationalité, âge, diplômes, expérience), choisissez la difficulté (Débutant / Normal / Expert — elle change réellement budgets et objectifs du board), le pays, le club de départ et la graine du monde (une même graine rejoue exactement le même monde).
- **Continuer** : reprend la sauvegarde automatique.
- **Charger une sauvegarde** : liste des emplacements, chargement ou suppression.
- **Statistiques générales** : état du monde (joueurs, clubs, meilleur joueur, club le plus riche).
- **Trophées** : palmarès des saisons simulées (champions et meilleurs buteurs).
- **Paramètres** : plein écran (les réglages 3D viendront avec la Phase 4).
- **Exporter la base (JSON)** : exporte tout le monde dans un fichier JSON lisible.
- **État du projet** : rappel honnête de ce qui est fait et de ce qui ne l'est pas.

## Hub de gestion

Barre supérieure : club, date, saison, confiance du board.

- **Accueil** : prochain match, 5 derniers résultats, extrait du classement, objectif du board, indisponibles, finances, actualités.
- **Effectif** : liste complète triable (note, âge, valeur, poste). Cliquez deux fois sur un joueur pour sa fiche : 32 attributs, contrat, saison, carrière, historique saison par saison.
- **Classement** : tableaux complets des 4 championnats.
- **Calendrier** : vos 26 journées avec résultats.
- **Finances** : trésorerie, budget transferts, masse salariale, stade, dernières écritures.
- **Staff** : manager, DS, entraîneurs (leur niveau influence le développement des jeunes), médecin, kiné, analystes, recruteurs.

Bouton **Simuler la journée** : joue une journée entière dans les 4 championnats (tous les clubs évoluent même si vous ne les regardez pas), met à jour classements, statistiques, finances, blessures et sauvegarde automatiquement. Le détail de votre match s'affiche (chronologie, stats, xG, meilleures notes).

## Règles du sport simulé

- Compos automatiques : 11 titulaires + 7 banc, un seul gardien, blessés et suspendus non sélectionnables, 3 remplacements (minutes 60/68/76 ou sur blessure).
- Cartons : 3 suspensions automatiques (cumul 5, 8, 11 jaunes), rouge = 2 matchs.
- Fin de saison : champion, meilleur buteur, montées/descentes (2↔2), progression/déclin des joueurs (dépend de l'âge, du temps de jeu et des entraîneurs — jamais garantie), retraites, arrivée de jeunes formés, reconduction ou expiration des contrats, nouveaux calendriers.
- Une carrière peut durer des décennies : les générations se renouvellent.

## Sauvegardes

- Auto à chaque journée + à la création de carrière.
- Manuelle : bouton *Sauvegarder* (emplacement nommé club + saison).
- Intégrité vérifiée à chaque écriture et lecture (SHA-256) ; si un fichier est corrompu, la copie `.bak` est restaurée automatiquement.
- Les fichiers sont dans le dossier utilisateur Godot : `user://saves/` (sur Windows : `%APPDATA%/Godot/app_userdata/Football Manager Ultimate/saves/`).
