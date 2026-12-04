# GUIDE D'UTILISATION — FOOTBALL MANAGER ULTIMATE (Phases 1 et 2)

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
- **Staff** : manager, DS, entraîneurs (leur niveau influence le développement des jeunes et la qualité des séances d'entraînement), médecin, kiné, analystes, recruteurs.
- **Tactiques** : formation (7 disponibles), mentalité, pressing, jeu direct (curseurs 0-100), bloc défensif (bas / moyen / haut) — tout est réellement appliqué par le moteur de match. Composez votre onze poste par poste (les indisponibles sont remplacés automatiquement) et sauvegardez jusqu'à 3 plans tactiques.
- **Entraînement** : séance hebdomadaire (équilibrée, physique, technique, tactique, défensive, offensive, coups de pied arrêtés, récupération, cohésion) et intensité (légère / normale / intense). Effets réels chaque semaine : attributs ciblés (jamais garantis), fatigue, risque de blessure, moral.
- **Mercato** : état de la fenêtre (semaines 1-4 et 14-17, agents libres toute l'année), budget, recherche de joueurs avec filtre par poste, offre avec indemnité et salaire (respect strict du budget et des demandes), prolongations, mise sur la liste de transfert, résiliation (indemnité = 13 semaines de salaire), offres reçues à accepter/refuser, journal des transferts du monde.

Bouton **Simuler la journée** : joue une journée entière dans les 4 championnats (tous les clubs évoluent même si vous ne les regardez pas), met à jour classements, statistiques, finances, blessures et sauvegarde automatiquement. Le détail de votre match s'affiche (chronologie, stats, xG, meilleures notes).

## Règles du sport simulé

- Compos : votre onze manuel si vous en définissez un (sinon automatique), 11 titulaires + 7 banc, un seul gardien, blessés et suspendus non sélectionnables, 3 remplacements (minutes 60/68/76 ou sur blessure).
- Les consignes tactiques influencent réellement le match : mentalité (attaque/défense), pressing (interceptions, tacles, fautes, fatigue), jeu direct (occasions, passes), bloc (qualité des occasions).
- Cartons : 3 suspensions automatiques (cumul 5, 8, 11 jaunes), rouge = 2 matchs.
- Fin de saison : champion, meilleur buteur, montées/descentes (2↔2), progression/déclin des joueurs (dépend de l'âge, du temps de jeu et des entraîneurs — jamais garantie), retraites, arrivée de jeunes formés, reconduction ou expiration des contrats, nouveaux calendriers.
- Une carrière peut durer des décennies : les générations se renouvellent.

## Sauvegardes

- Auto à chaque journée + à la création de carrière.
- Manuelle : bouton *Sauvegarder* (emplacement nommé club + saison).
- Intégrité vérifiée à chaque écriture et lecture (SHA-256) ; si un fichier est corrompu, la copie `.bak` est restaurée automatiquement.
- Les fichiers sont dans le dossier utilisateur Godot : `user://saves/` (sur Windows : `%APPDATA%/Godot/app_userdata/Football Manager Ultimate/saves/`).
