# ÉTAT DU PROJET — HONNÊTE ET DÉTAILLÉ

Conformément au cahier des charges (règles absolues §2 : « indiquer clairement son état »), voici l'état réel de chaque fonctionnalité.

**Suite de validation actuelle : 133 tests automatiques, tous verts.** Test d'endurance : 3 saisons complètes (42 semaines, 150 clubs) sans erreur.

## PHASE 1 — FONDATIONS : ✅ TERMINÉE ET TESTÉE

| Fonctionnalité | État | Détails |
|---|---|---|
| Architecture modulaire | ✅ Fait | 13 modules indépendants, interfaces explicites, état central sérialisable |
| Base de données joueurs | ✅ Fait | 32 attributs /100 (physiques, techniques, mentaux, gardien), note générale pondérée par poste, potentiel, valeur, salaire, contrat, historique |
| Base de données clubs | ✅ Fait | **Base européenne : 5 pays × (D1 20 + D2 10) = 150 clubs**, stades, finances, staff (11 rôles) |
| Joueurs fictifs cohérents | ✅ Fait | Profils par poste, gardiens réellement différents, noms fictifs (JSON) |
| Championnats | ✅ Fait | 5 pays (Angleterre, Espagne, Allemagne, Italie, France) × 2 divisions, calendrier aller-retour automatique |
| Classements | ✅ Fait | Points, V/N/D, buts, différence — calculés depuis les résultats (testé) |
| Montées / descentes | ✅ Fait | 2↔2 entre D1 et D2 à chaque fin de saison |
| Simulation de match (cœur) | ✅ Fait | Minute par minute, occasions, xG, buts, passes, duels, tacles, arrêts, cartons, blessures, remplacements, notes |
| Coché des exigences §24 | ✅ Fait | 43 tests automatiques, tous verts |
| Sauvegardes | ✅ Fait | Multiples emplacements, auto, checksum SHA-256, écriture atomique, secours .bak, versionnement — **attention : les sauvegardes antérieures au monde européen ne sont plus compatibles, relancez une carrière** |
| Carrière manager | ✅ Fait (base) | Nom, nationalité, âge, diplômes, expérience, difficulté (effets réels testés), club, objectif du board, confiance |
| Interface | ✅ Fait (base) | Menu, création de carrière, hub : accueil / effectif / classement / calendrier / finances / staff, fiches joueurs, tous les boutons fonctionnels |
| Finances | ✅ Fait (base) | Billetterie, droits TV, sponsors, salaires, trésorerie, historique d'écritures |
| Développement des joueurs | ✅ Fait | Progression selon âge/temps de jeu/encadrement — jamais garantie, retraites, génération de jeunes annuelle |
| Monde vivant (sportif) | ✅ Fait (base) | Tous les clubs jouent, évoluent, se développent sur des décennies (test d'endurance 3 saisons) |
| Statistiques individuelles | ✅ Fait | Matchs, minutes, buts, passes dé., tirs, passes, duels, interceptions, tacles, arrêts, cartons, note — saison + carrière + historique par saison |
| Statistiques collectives | ✅ Fait | Possession, tirs, cadrés, xG, passes, corners, fautes, distance parcourue |

## BASE DE DONNÉES EUROPÉENNE : ✅ FAITE

- 5 grands championnats : Angleterre, Espagne, Allemagne, Italie, France — chacun avec une D1 (20 clubs) et une D2 (10 clubs) : **10 ligues, 150 clubs, ~3 600 joueurs**.
- Chaque club est identifié par sa **vraie ville** (London, Madrid, München, Milano, Paris…) avec un **nom de club original et fictif** (Thameside FC, Madrid Castizo, München Isar, Milano Naviglio, Paris Panthéon…).
- **Politique de licence assumée** : la piste « vrais noms de clubs avec 1 caractère modifié » a été écartée — c'est un contournement délibéré de marques déposées, juridiquement risqué et sans valeur ajoutée. La pratique standard de l'industrie est retenue : villes réelles, noms de clubs et de joueurs inventés.
- `data/clubs_europe.json` (liste des clubs) et `data/names.json` (noms, villes, préfixes de stades par pays) sont modifiables pour étendre la base — l'import JSON est prévu par l'architecture.

## BASE DE DONNÉES RÉELLE : 🟡 LOTS 1-8 FAITS + ENRICHISSEMENT (mission en cours, périmètre arrêté : France L1→L3, D1 étrangère)

- Travail parallèle dans `FOOTBALL_MANAGER_ULTIMATE_DATABASE/` (archive ZIP incluse, générateurs `db_build/`) : vraies données factuelles avec statut par information — VERIFIED (source URL + date de consultation), ESTIMATED (attributs de jeu, note, potentiel, valeur, salaire — jamais présentés comme officiels), UNKNOWN (aucune invention).
- **Lots 1-8 + enrichissement (consultés le 2026-12-06)** : 5 pays (Angleterre, France, Espagne, Italie, Allemagne), 7 compétitions (Premier League, EFL Championship, Ligue 1, Ligue 2, La Liga, Serie A, Bundesliga), **138 clubs vérifiés**, **2 779 joueurs** avec **90 effectifs complets** (18/20 PL, 19/20 La Liga, 13/20 Serie A, 16/18 Bundesliga, 12/18 Ligue 1, 1/18 Ligue 2 + 9 clubs complétés par les bases FC 27 via FIFA Index + prêteurs récupérés). 1 178 contrats, 24 prêts, 8 agents libres, 16 staff. **Aucune nationalité inconnue** (46 corrections ciblées Wikidata/Wikipedia avec contrôle par date de naissance). **Enrichissement des fiches** : Wikidata (SPARQL + API ciblée avec contrôle de la date de naissance), infobox Wikipedia, FC 27 via FIFA Index (notes globales et potentiels VERIFIÉS, échelle 1-99 — différente du DLS 27 plafonné à 86). **21 183 VERIFIED / 59 191 ESTIMATED / 14 252 UNKNOWN. 0 erreur, 0 doublon** (garde anti-homonymes Wikidata par écart d'âge).
- **Non terminé** : effectifs de ~50 clubs (pages sources sans tableau — dont Leeds United et Manchester United ; 13 pages FIFA Index bloquées : Manchester United, Red Star, Nancy, Rodez, Lecce, Torino, Boulogne, Levante, Frosinone, SC Paderborn, Clermont, Dijon, Montpellier), Championship (24 clubs vérifiés), National (D3 : page absente), League One, 48 autres pays, sélections — suivi dans `validation/missing_data.json`, sources dans `sources.json` (Wikipedia/Wikidata CC ; Transfermarkt/FBref écartés pour leurs conditions d'utilisation ; notes FC 27 via FIFA Index).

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

## PHASE 3 — SIMULATION AVANCÉE : ✅ TERMINÉE ET TESTÉE

| Fonctionnalité | État | Détails |
|---|---|---|
| Moteur de match incrémental | ✅ Fait | `start()` → `advance(minute)` → `finalize()` : le même cœur sportif alimente la simulation instantanée, le match en direct et la vue 3D. Un match dirigé sans intervention produit exactement le même résultat que sa simulation (testé, exigence §14). |
| Match en direct | ✅ Fait | Coup d'envoi, pause, vitesses x1/x3/x8, « passer à la fin » ; mentalité, pressing, jeu direct et bloc modifiables **à chaud** (impactent le reste du match uniquement — testé). |
| Coupes nationales | ✅ Fait | 5 coupes (une par pays), 16 clubs chacune (les 12 meilleurs de D1 + 4 de D2 selon la réputation), tirage au sort à chaque tour, match unique, tirs au but en cas de nul, primes (2,5 M / 1 M) et trophées. |
| Calendrier à 42 semaines | ✅ Fait | 38 journées de championnat + 4 semaines de coupe (semaines 8, 16, 24, 32, sans championnat) ; fin de saison quand championnats ET coupes sont terminés (testé). |
| Temps forts | ✅ Fait | Le popup de résultat est filtré sur les temps forts (buts, cartons rouges, blessures, actions de votre club) avec bascule « chronologie complète » ; le journal du match en direct est filtré de la même façon. |
| Reprise après fermeture | ✅ Fait | Un match en direct en attente dans une sauvegarde est relancé automatiquement au retour au hub (testé) — impossible de perdre ou de doubler la journée différée. |
| Journée différée cohérente | ✅ Fait | Quand votre match est dirigé en direct, tous les autres matchs de la journée sont joués, la semaine n'avance qu'après validation de votre résultat (testé). |

### Non implémenté en Phase 3 (indiqué honnêtement)

- ❌ Phases de groupes, barrages, compétitions internationales de clubs, compétitions de jeunes. (Le tournoi international de sélections nationales est fait — voir Phase 5.)
- ❌ Confrontations directes dans les critères de classement (aujourd'hui : points, différence, buts).
- ❌ Remplacements et consignes individuelles par joueur pendant un match en direct.

## PHASE 4 — MOTEUR 3D : 🟡 DÉMARRÉE (base fonctionnelle et testée)

| Fonctionnalité | État | Détails |
|---|---|---|
| Vue 3D du match | ✅ Fait (base) | Terrain 3D (Godot 4), buts, 22 joueurs positionnés selon la formation réelle de chaque équipe, ballon, caméra TV, éclairage + environnement, HUD (score, minute, événement en cours). Accessible depuis l'écran de match en direct (bouton « Vue 3D »). |
| Synchronisation moteur / vue | ✅ Fait | La vue 3D affiche l'état réel du MatchEngine minute par minute (score, possession du ballon, événements) — exigence §14 : la présentation ne peut pas produire un résultat différent de la simulation. |
| Interface de match | ✅ Fait | Score, chronomètre, journal des temps forts, consignes à chaud. |

### Simplifications assumées (progression prévue, exigence §2)

- Les joueurs sont des capsules positionnées par poste avec un mouvement d'ambiance : **pas encore de déplacement individuel piloté par IA** (appels, marquages, pressing visibles à l'écran).
- ❌ Pas d'animations (course, passe, tir, tacle, célébration), pas de public, bancs, arbitres, filets, panneau de score 3D.
- ❌ Une seule caméra (TV) ; les caméras tactique, rapprochée et dynamique restent à construire.
- ❌ Ballon physique indépendant (trajectoires, rebonds, collisions) : le ballon suit la possession calculée par le moteur.
- ❌ Gardien avec IA dédiée visible en 3D.

## PHASE 5 — CARRIÈRES AVANCÉES : ✅ TERMINÉE ET TESTÉE

| Fonctionnalité | État | Détails |
|---|---|---|
| Carrière président | ✅ Fait | Rachat d'un club avec fortune au choix (20 / 100 / 400 M), injection de fonds (budget transferts ou trésorerie), retrait de dividendes (plancher 0,5 M), agrandissement du stade (+3 000 places / 4 M, plafond 90 000), investissement installations (niveaux 1-5, +6 % de croissance d'entraînement et boost du centre de formation par niveau), licenciement du manager (indemnité réelle), 3 candidats générés à nommer (coût réel), objectifs. La gestion sportive est **déléguée** à un manager IA (ajustements tactiques hebdomadaires selon son niveau) — pas de consignes tactiques possibles depuis ce rôle, indiqué clairement à l'écran. |
| Carrière joueur | ✅ Fait | Personnage personnalisé (nom, nationalité, poste parmi 10, âge 16-21) intégré à l'effectif du club choisi avec un niveau cohérent (moyenne de l'effectif − 6). La sélection est **automatique et identique à tous les clubs** (aucune faveur) : titulaire, banc ou tribune selon votre niveau réel. Statistiques saison + carrière suivies. Sélections nationales : caps et buts internationaux comptés. Contrats : à échéance, le club propose une prolongation et d'autres clubs peuvent s'intéresser (frais réels via le marché) — accepter change de club réellement. |
| Équipes nationales | ✅ Fait | 5 sélections (Angleterre, Espagne, Allemagne, Italie, France) de 23 joueurs (3 gardiens) reconstituées chaque saison depuis les effectifs des clubs. Tournoi international en fin de saison, disputé avec **le même moteur de match** que les clubs (exigence §14) : le championnat n'est pas perturbé (testé), palmarès (titres) et actualités, caps et buts internationaux sur les joueurs. |
| Monde évolutif | ✅ Fait | Toutes les saisons régénèrent sélections et coupes, appliquent montées/descentes, développement, retraites, jeunes, mercato IA — la carrière dure des décennies (test d'endurance 3 saisons). |

### Non implémenté en Phase 5 (indiqué honnêtement)

- ❌ Pas de convocations amicales ni de calendrier international séparé : le tournoi a lieu une fois par saison (fin).
- ❌ Pas d'IA d'entraîneurs/manager évolutive détaillée (les managers nommés ont un niveau fixe qui pilote la fréquence des ajustements tactiques IA).
- ❌ Pas de vente du club par le président (le rachat initial, les investissements et le staff sont couverts).
- ❌ En carrière joueur : pas de prêts, pas de négociation salariale libre (les offres sont générées), pas de choix de convocations.

## PHASE 6 — FINALISATION : 🟡 BASE EN PLACE

| Fonctionnalité | État | Détails |
|---|---|---|
| Réglages réels | ✅ Fait | Plein écran, limite de FPS (30/60/120/illimité), taille d'interface (85/100/125 % appliqués réellement à la police du thème), ombres de la vue 3D — persistés dans `user://settings.json` et rechargés au démarrage. |
| Menu principal enrichi | ✅ Fait | 3 boutons de carrière (manager, président, joueur) + liste des 5 dernières sauvegardes avec club, saison et semaine de progression. |
| Tests | ✅ Fait | 133 tests automatiques verts, endurance 3 saisons OK, calibration contrôlée. |
| Export presets Windows et Android | ✅ Fait | `export_presets.cfg` fourni, à compiler avec les export templates Godot 4.3 (aucun binaire compilé n'est distribué dans le dépôt). |

### Non implémenté en Phase 6 (indiqué honnêtement)

- ❌ Synchronisation PC/Android des sauvegardes (l'architecture JSON + versionnement la permet, la mécanique de conflit reste à écrire).
- ❌ Optimisation Android spécifique (tests sur appareil réel à faire).
- ❌ Binaires compilés (Windows/Android) non distribués : à exporter depuis Godot avec les export templates.

## Calibration sportive constatée

- ≈ 2,84 buts / match sur 675 matchs (monde à 150 clubs) — légèrement au-dessus de la référence (2,5-2,8), acceptable, à affiner lors de la Phase 6.
- Saison complète : 42 semaines (10 championnats + 5 coupes + tournoi international) simulées en ≈ 60 s en headless (3 saisons en ≈ 180 s) avec tous les systèmes hebdomadaires actifs — compatible Android pour la simulation.
