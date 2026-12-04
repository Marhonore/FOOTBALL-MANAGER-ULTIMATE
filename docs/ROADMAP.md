# ÉTAT DU PROJET — HONNÊTE ET DÉTAILLÉ

Conformément au cahier des charges (règles absolues §2 : « indiquer clairement son état »), voici l'état réel de chaque fonctionnalité.

## PHASE 1 — FONDATIONS : ✅ TERMINÉE ET TESTÉE (43/43 tests)

| Fonctionnalité | État | Détails |
|---|---|---|
| Architecture modulaire | ✅ Fait | 13 modules indépendants, interfaces explicites, état central sérialisable |
| Base de données joueurs | ✅ Fait | 32 attributs /100 (physiques, techniques, mentaux, gardien), note générale pondérée par poste, potentiel, valeur, salaire, contrat, historique |
| Base de données clubs | ✅ Fait | 56 clubs fictifs, stades, finances, staff (11 rôles) |
| Joueurs fictifs cohérents | ✅ Fait | Profils par poste, gardiens réellement différents, noms fictifs (JSON) |
| Championnats | ✅ Fait | 2 pays × 2 divisions × 14 clubs, calendrier aller-retour automatique |
| Classements | ✅ Fait | Points, V/N/D, buts, différence — calculés depuis les résultats (testé) |
| Montées / descentes | ✅ Fait | 2↔2 entre D1 et D2 à chaque fin de saison |
| Simulation de match (cœur) | ✅ Fait | Minute par minute, occasions, xG, buts, passes, duels, tacles, arrêts, cartons, blessures, remplacements, notes |
| Coché des exigences §24 | ✅ Fait | 43 tests automatiques, tous verts |
| Sauvegardes | ✅ Fait | Multiples emplacements, auto, checksum SHA-256, écriture atomique, secours .bak, versionnement |
| Carrière manager | ✅ Fait (base) | Nom, nationalité, âge, diplômes, expérience, difficulté (effets réels testés), club, objectif du board, confiance |
| Interface | ✅ Fait (base) | Menu, création de carrière, hub : accueil / effectif / classement / calendrier / finances / staff, fiches joueurs, tous les boutons fonctionnels |
| Finances | ✅ Fait (base) | Billetterie, droits TV, sponsors, salaires, trésorerie, historique d'écritures |
| Développement des joueurs | ✅ Fait | Progression selon âge/temps de jeu/encadrement — jamais garantie, retraites, génération de jeunes annuelle |
| Monde vivant (sportif) | ✅ Fait (base) | Tous les clubs jouent, évoluent, se développent sur des décennies (test d'endurance 3 saisons) |
| Statistiques individuelles | ✅ Fait | Matchs, minutes, buts, passes dé., tirs, passes, duels, interceptions, tacles, arrêts, cartons, note — saison + carrière + historique par saison |
| Statistiques collectives | ✅ Fait | Possession, tirs, cadrés, xG, passes, corners, fautes, distance parcourue |

## PHASE 2 — MANAGEMENT : ⬜ NON COMMENCÉE (prochaine étape)

- ❌ Éditeur tactique (formations, rôles, consignes, plans multiples) — aujourd'hui la compo est choisie automatiquement (4-3-3 fixe) selon notes, fatigue et disponibilités.
- ❌ Mercato (achats, ventes, prêts, agents, négociations) — seuls agents libres / fins de contrat / départs existent via le développement.
- ❌ Calendrier d'entraînement par séances.
- ❌ Licenciement / démission du manager (alertes board seulement).
- ❌ Réserve / jeunes en compétition, équipe féminine.
- ❌ Réseau de recrutement.

## PHASE 3 — SIMULATION AVANCÉE : ⬜ NON COMMENCÉE

- ❌ Coupes, phases de groupes, barrages, compétitions internationales, jeunes.
- ❌ Confrontations directes dans les critères de classement (aujourd'hui : points, différence, buts).
- ❌ Contrôle du match en direct (tactique, mentalité, consignes).
- ❌ Simulation instantanée / rapide / temps forts commentés (le cœur unique existe déjà, les présentations restent à construire).

## PHASE 4 — MOTEUR 3D : ⬜ NON COMMENCÉ

- ❌ Terrain, 22 joueurs 3D animés, ballon physique, gardien IA dédiée, caméras, interface de match.
- Le cahier des charges §13 est intégralement concerné. Aucune animation n'existe aujourd'hui ; le menu indique clairement cet état.

## PHASE 5 — CARRIÈRES AVANCÉES : ⬜ NON COMMENCÉE

- ❌ Carrière président (achat/vente de club, investissements, nomination du manager).
- ❌ Carrière joueur.
- ❌ Équipes nationales et convocations.

## PHASE 6 — FINALISATION : ⬜ NON COMMENCÉE

- ✅ Export presets Windows et Android fournis (à compiler avec les export templates Godot 4.3).
- ❌ Synchronisation PC/Android des sauvegardes (l'architecture JSON + versionnement la permet, la mécanique de conflit reste à écrire).
- ❌ Réglages graphiques avancés (arriveront avec le moteur 3D).
- ❌ Optimisation Android spécifique.

## Calibration sportive constatée

- ≈ 2,6 buts / match sur 280 matchs.
- Meilleur buteur ≈ 6 buts en 9 journées (≈ 17-20 buts/saison).
- 2184 matchs simulés en ≈ 30 s en headless (≈ 13 ms/match) — compatible Android pour la simulation.
