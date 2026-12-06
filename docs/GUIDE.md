# GUIDE D'UTILISATION — FOOTBALL MANAGER ULTIMATE (Phases 1 à 5 + finalisation)

## Menu principal

- **Nouvelle carrière** : créez votre manager (nom, nationalité, âge, diplômes, expérience), choisissez la difficulté (Débutant / Normal / Expert — elle change réellement budgets et objectifs du board), le pays, le club de départ et la graine du monde (une même graine rejoue exactement le même monde).
- **Continuer** : reprend la sauvegarde automatique.
- **Charger une sauvegarde** : liste des emplacements, chargement ou suppression.
- **Statistiques générales** : état du monde (joueurs, clubs, meilleur joueur, club le plus riche).
- **Trophées** : palmarès des saisons simulées (champions et meilleurs buteurs).
- **Paramètres** : réglages réels et persistants — plein écran, limite de FPS (30/60/120/illimité), taille d'interface (85/100/125 %) et ombres de la vue 3D.
- **Dernières sauvegardes** : les 5 carrières les plus récentes (club, saison, semaine) affichées directement au menu.

## Trois carrières

- **Carrière manager** : gestion sportive complète (tactiques, mercato, entraînements, staff) — le mode décrit dans ce guide.
- **Carrière président** : vous rachetez un club avec une fortune au choix (20 / 100 / 400 M€). Vous gérez l'administratif et le financier depuis le panneau **Présidence** : injection de fonds (budget transferts ou trésorerie), retrait de dividendes, agrandissement du stade (+3 000 places par tranche), investissements dans les installations (boostent entraînement et centre de formation), licenciement et nomination du manager (3 candidats générés), objectifs. La gestion sportive est déléguée à un manager IA : les tactiques ne sont pas modifiables depuis ce rôle (indiqué à l'écran).
- **Carrière joueur** : créez votre personnage (nom, nationalité, poste, 16-21 ans) dans le club de votre choix. La sélection est automatique et identique à celle de tous les clubs — aucune faveur : gagnez votre place par votre niveau. Le panneau **Ma carrière** montre vos stats (saison, carrière, caps), votre contrat et les offres reçues quand votre contrat arrive à échéance (prolongation ou transfert — accepter change réellement de club).

## Tournoi international

En fin de saison, les 5 sélections nationales (23 joueurs chacune, dont 3 gardiens) s'affrontent avec le même moteur de match que les clubs. Le vainqueur entre au palmarès, les caps et buts internationaux s'accumulent sur les joueurs, et l'événement apparaît dans les actualités et le récapitulatif de saison.
- **Exporter la base (JSON)** : exporte tout le monde dans un fichier JSON lisible.
- **État du projet** : rappel honnête de ce qui est fait et de ce qui ne l'est pas.

## Hub de gestion

Barre supérieure : club, date, saison, confiance du board.

- **Accueil** : prochain match, 5 derniers résultats, extrait du classement, objectif du board, indisponibles, finances, actualités.
- **Effectif** : liste complète triable (note, âge, valeur, poste). Cliquez deux fois sur un joueur pour sa fiche : 32 attributs, contrat, saison, carrière, historique saison par saison.
- **Classement** : tableaux complets des 10 championnats (5 pays × 2 divisions, 150 clubs).
- **Calendrier** : vos 38 journées avec résultats, plus les 4 tours de coupe nationale (semaines 8, 16, 24 et 32 — pas de championnat ces semaines-là).
- **Finances** : trésorerie, budget transferts, masse salariale, stade, dernières écritures.
- **Staff** : manager, DS, entraîneurs (leur niveau influence le développement des jeunes et la qualité des séances d'entraînement), médecin, kiné, analystes, recruteurs.
- **Tactiques** : formation (7 disponibles), mentalité, pressing, jeu direct (curseurs 0-100), bloc défensif (bas / moyen / haut) — tout est réellement appliqué par le moteur de match. Composez votre onze poste par poste (les indisponibles sont remplacés automatiquement) et sauvegardez jusqu'à 3 plans tactiques.
- **Entraînement** : séance hebdomadaire (équilibrée, physique, technique, tactique, défensive, offensive, coups de pied arrêtés, récupération, cohésion) et intensité (légère / normale / intense). Effets réels chaque semaine : attributs ciblés (jamais garantis), fatigue, risque de blessure, moral.
- **Mercato** : état de la fenêtre (semaines 1-4 et 14-17, agents libres toute l'année), budget, recherche de joueurs avec filtre par poste, offre avec indemnité et salaire (respect strict du budget et des demandes), prolongations, mise sur la liste de transfert, résiliation (indemnité = 13 semaines de salaire), offres reçues à accepter/refuser, journal des transferts du monde.

Bouton **Simuler la journée** : joue une journée entière dans les 10 championnats (tous les clubs évoluent même si vous ne les regardez pas), met à jour classements, statistiques, finances, blessures et sauvegarde automatiquement. Votre match n'est pas joué à l'avance : il bascule sur l'écran **Match en direct** (voir ci-dessous). Les semaines de coupe jouent les 16èmes, 8èmes, quarts et demi-finales (puis la finale) des 5 coupes nationales.

## Match en direct

Votre match se dirige en temps réel :

- **Coup d'envoi / Pause / Passer à la fin**, vitesses x1, x3, x8.
- **Consignes à chaud** : mentalité, pressing, jeu direct et bloc défensif modifiables en cours de match (ils influencent le reste du match uniquement).
- **Journal** : temps forts (buts, cartons rouges, blessures, occasions de votre club).
- **Vue 3D** : basculez vers la présentation 3D du terrain (22 joueurs positionnés par formation, ballon, caméra TV). La vue 3D affiche l'état réel du moteur — elle ne peut pas changer le résultat.
- Quitter l'écran joue automatiquement le match jusqu'à la fin et valide la journée.

Après le coup de sifflet final : résumé complet (chronologie filtrable « temps forts », stats, xG, meilleures notes), puis la semaine avance.

## Coupes nationales

Chaque pays a sa coupe : 16 clubs (les 12 mieux classés de D1 + 4 de D2 selon la réputation), tirage au sort à chaque tour, match unique, **tirs au but** en cas de nul. Vainqueur : 2,5 M€ et un trophée ; finaliste : 1 M€. Une nouvelle édition est tirée à chaque saison.

## Règles du sport simulé

- Compos : votre onze manuel si vous en définissez un (sinon automatique), 11 titulaires + 7 banc, un seul gardien, blessés et suspendus non sélectionnables, 3 remplacements (minutes 60/68/76 ou sur blessure).
- Les consignes tactiques influencent réellement le match : mentalité (attaque/défense), pressing (interceptions, tacles, fautes, fatigue), jeu direct (occasions, passes), bloc (qualité des occasions).
- Cartons : 3 suspensions automatiques (cumul 5, 8, 11 jaunes), rouge = 2 matchs.
- Fin de saison : champions et vainqueurs de coupes, meilleurs buteurs, **tournoi international de sélections**, montées/descentes (2↔2), progression/déclin des joueurs (dépend de l'âge, du temps de jeu, des entraîneurs et des installations — jamais garantie), retraites, arrivée de jeunes formés, reconduction ou expiration des contrats, nouveaux calendriers et nouvelles sélections nationales.
- Une carrière peut durer des décennies : les générations se renouvellent.

## Sauvegardes

- Auto à chaque journée + à la création de carrière.
- Manuelle : bouton *Sauvegarder* (emplacement nommé club + saison).
- Intégrité vérifiée à chaque écriture et lecture (SHA-256) ; si un fichier est corrompu, la copie `.bak` est restaurée automatiquement.
- Si une sauvegarde contient un match en direct en attente, il est **relancé automatiquement** au retour au hub : aucune journée ne peut être perdue ou jouée deux fois.
- Les sauvegardes créées avant l'arrivée du monde européen (anciens pays fictifs) ne sont plus compatibles : relancez une nouvelle carrière.
- Les fichiers sont dans le dossier utilisateur Godot : `user://saves/` (sur Windows : `%APPDATA%/Godot/app_userdata/Football Manager Ultimate/saves/`).
