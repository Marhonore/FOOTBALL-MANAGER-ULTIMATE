# ÉTAT DU PROJET — HONNÊTE ET DÉTAILLÉ

Conformément au cahier des charges (règles absolues §2 : « indiquer clairement son état »), voici l'état réel de chaque fonctionnalité.

## PHASE 1 — FONDATIONS : ✅ TERMINÉE ET TESTÉE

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

## PHASE 2 — MANAGEMENT : ✅ TERMINÉE ET TESTÉE (77/77 tests)

| Fonctionnalité | État | Détails |
|---|---|---|
| Éditeur tactique | ✅ Fait | 7 formations (4-3-3, 4-2-3-1, 4-4-2, 3-5-2, 3-4-3, 5-3-2, 4-1-4-1), mentalité / pressing / jeu direct (curseurs 0-100), bloc bas/moyen/haut — tous appliqués réellement par le moteur de match (testé) |
| Onze manuel | ✅ Fait | Composition poste par poste avec validation : blessés, doublons et postes invalides remplacés automatiquement (testé) |
| Plans tactiques | ✅ Fait | 3 emplacements sauvegardés, persistés dans les sauvegardes (testé) |
| Mercato | ✅ Fait | Achats / ventes / agents libres, fenêtres (semaines 1-4 et 14-17), respect strict du budget de transfert et des demandes vendeur/joueur, plafond d'effectif (26), minimum vendeur (16), journal complet des transferts (testé) |
| Prolongation / résiliation | ✅ Fait | Prolongation 1-5 ans avec salaire négocié, résiliation avec indemnité de 13 semaines de salaire (testé) |
| Marché IA | ✅ Fait | Les clubs IA recrutent et vendent chaque semaine selon leurs besoins et budgets ; offres entrantes sur les joueurs listés (expirent sous ~3 semaines) (testé) |
| Entraînements | ✅ Fait | 9 séances (équilibré, physique, technique, tactique, défensive, offensive, coups de pied arrêtés, récupération, cohésion) × 3 intensités — effets réels : attributs ciblés (jamais garantis, plafonnés au potentiel), fatigue, risque de blessure, moral, modulés par le niveau des entraîneurs (testé) |
| IA tactique | ✅ Fait | Les clubs IA ajustent mentalité, pressing et formation occasionnellement |
| Interface | ✅ Fait | 3 nouveaux écrans branchés sur les systèmes : Tactiques, Entraînement, Mercato (recherche, offre, prolongation, liste, résiliation, offres reçues, journal) |

### Non implémenté en Phase 2 (indiqué honnêtement)

- ❌ Prêts avec option d'achat, précontrats, clauses, primes, commissions d'agents — le marché couvre achats définitifs, ventes, agents libres, prolongations, résiliations.
- ❌ Réseau de recrutement international avec recruteurs spécialisés.
- ❌ Rôles et missions individuels par joueur (au-delà du poste dans la formation).
- ❌ Consignes collectives supplémentaires (largeur, rythme, relance, couloirs, contre-attaque).
- ❌ Réserve / jeunes en compétition, équipe féminine.
- ❌ Licenciement / démission du manager (alertes board seulement).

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

- ≈ 2,5 buts / match sur 280 matchs.
- Meilleur buteur ≈ 10 buts en 10 journées (≈ 25-30 buts/saison).
- 2184 matchs simulés en ≈ 38 s en headless avec tous les systèmes Phase 2 hebdomadaires actifs — compatible Android pour la simulation.
