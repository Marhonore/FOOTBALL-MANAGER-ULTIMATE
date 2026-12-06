# FOOTBALL MANAGER ULTIMATE

Jeu de management footballistique pour **PC (Windows) et Android**, construit avec **Godot 4.3**.

**État actuel : PHASES 1 à 5 terminées, PHASE 6 finalisation de base en place.** Le jeu est jouable en **trois carrières** — manager, président, joueur — sur un **monde européen de 150 clubs** (Angleterre, Espagne, Allemagne, Italie, France — D1 + D2), championnats avec montées/descentes, **5 coupes nationales**, **tournoi international de sélections**, tactiques, entraînements, mercato, simulation de matchs complète, **match en direct avec consignes à chaud et vue 3D**, statistiques, finances, présidence (stade, installations, staff), développement des joueurs, réglages réels (plein écran, FPS, interface, ombres 3D), sauvegardes vérifiées. Voir [docs/ROADMAP.md](docs/ROADMAP.md) pour l'état exact de chaque fonctionnalité du cahier des charges — aucune fonctionnalité n'est présentée comme terminée si elle ne l'est pas.

## Lancer le jeu

1. Installer [Godot 4.3](https://godotengine.org/download) (version standard, pas .NET nécessaire).
2. Ouvrir le projet : lancer Godot → *Import* → sélectionner `project.godot`.
3. Cliquer sur **Play** (F5).

En ligne de commande :

```bash
godot --path . 
```

## Lancer les tests de validation

```bash
godot --headless --import                     # première fois / après un pull
godot --headless -s tests/run_validation.gd   # 133 tests de validation
godot --headless -s tests/soak_probe.gd       # endurance : 3 saisons complètes
godot --headless -s tests/quality_probe.gd    # calibration sportive
```

Résultat attendu : `RÉSULTAT : 133 réussis, 0 échoués` et `SOAK: OK`.

## Exporter les versions Windows et Android

- **Windows** : dans Godot → *Project → Export* → ajouter la préconfiguration **Windows Desktop** (fournie dans `export_presets.cfg`) → installer les export templates 4.3 → *Export Project*. Vous obtenez un `.exe` autonome.
- **Android** : suivre la [documentation Godot](https://docs.godotengine.org/fr/4.3/tutorials/export/exporting_for_android.html) (Android SDK, keystore de débogage), puis exporter avec la préconfiguration **Android** fournie. Le projet utilise déjà le renderer *Mobile* et une interface tactile (émulation tactile activée, disposition adaptative).

## Architecture

Modules indépendants, interfaces explicites, aucun autoload global :

| Module (cahier des charges) | Implémentation |
|---|---|
| DatabaseManager | `src/generation/*` + `data/names.json`, `data/clubs_europe.json` (import/export JSON) |
| PlayerManager | `src/managers/player_manager.gd`, `src/data/player.gd` |
| ClubManager | `src/managers/board_manager.gd`, `src/managers/finance_manager.gd`, `src/data/club.gd` |
| CompetitionManager | `src/managers/competition_manager.gd`, `src/data/league.gd` |
| MatchEngine / MatchAI | `src/managers/match_engine.gd` (API incrémentale : start / advance / finalize), `src/managers/lineup_manager.gd` |
| CupManager | `src/managers/cup_manager.gd` (5 coupes nationales, tirages, tirs au but) |
| TransferManager | `src/managers/transfer_manager.gd` (fenêtres, budgets, IA, journal) |
| TrainingManager | `src/managers/training_manager.gd` (+ `development_manager.gd`) |
| TacticsManager | `src/managers/tactics_manager.gd` (formations, consignes, plans, onze manuel) |
| CareerManager | `src/managers/career_manager.gd` |
| NationalManager | `src/managers/national_manager.gd` (sélections, tournoi international, caps) |
| PlayerCareerManager | `src/managers/player_career_manager.gd` (carrière joueur, contrats) |
| PresidentManager | `src/managers/president_manager.gd` (fortune, stade, installations, staff) |
| SettingsManager | `src/managers/settings_manager.gd` (réglages persistants réels) |
| SaveManager | `src/managers/save_manager.gd` |
| UIManager | `src/ui/main.gd` (hub + écran de match en direct), `src/ui/match_3d.gd` (vue 3D), `scenes/main.tscn` |
| MediaManager | Phase 4+ |
| État central | `src/core/game_state.gd` (RNG déterministe sérialisé) |

### Choix techniques clés

- **Un seul cœur sportif** : `MatchEngine` produit les résultats, événements, statistiques et xG via son API incrémentale (`start` / `advance` / `finalize`). La simulation instantanée, le match en direct et la vue 3D consomment exactement le même état (exigence §14 : un match simulé = un match joué — testé).
- **Déterminisme total** : tout l'aléa passe par `GameState.rng`, dont l'état est sauvegardé. Une même graine rejoue le même monde et les mêmes matchs.
- **Sauvegardes fiables** : JSON versionné, checksum SHA-256 du contenu, écriture temporaire vérifiée puis renommage atomique, copie `.bak` de secours, restauration automatique si le fichier principal est corrompu.
- **Tests** : chaque exigence testable de la section 24 du cahier des charges a son test dans `tests/run_validation.gd`.

## Base de données européenne

5 grands championnats (Angleterre, Espagne, Allemagne, Italie, France), chacun avec une D1 de 20 clubs et une D2 de 10 clubs : **10 ligues, 150 clubs, ~3 600 joueurs**, saisons de 42 semaines (38 journées + 4 tours de coupe).

Les clubs portent leur **vraie ville** et un **nom original fictif** ; les joueurs sont entièrement fictifs. Nous avons volontairement écarté les vrais noms de clubs (même modifiés d'un caractère) pour ne pas contourner les marques déposées — c'est la pratique standard de l'industrie. `data/clubs_europe.json` et `data/names.json` sont extensibles.

## Base de données réelle (en construction, par lots)

Un travail parallèle construit une base de **vraies données** dans [`FOOTBALL_MANAGER_ULTIMATE_DATABASE/`](FOOTBALL_MANAGER_ULTIMATE_DATABASE/) (archive ZIP incluse). Chaque information porte un statut : VERIFIED (source URL + date de consultation), ESTIMATED (attributs de jeu, note, potentiel, valeur — jamais des données officielles), UNKNOWN (aucune invention).

**Couverture actuelle (consultée le 2026-12-06, saison 2026-27)** : 5 pays (Angleterre, France, Espagne, Italie, Allemagne), 7 compétitions (Premier League, EFL Championship, Ligue 1, Ligue 2, La Liga, Serie A, Bundesliga), **138 clubs vérifiés** (villes, stades, capacités quand publiés), **2 779 joueurs** avec **90 effectifs complets** (18/20 clubs de Premier League, 19/20 de La Liga, 13/20 de Serie A, 16/18 de Bundesliga, 12/18 de Ligue 1, plus 9 clubs complétés par la base FC 27 via FIFA Index). **Fiches enrichies** : nationalité, date de naissance, taille (Wikidata SPARQL + API ciblée + infobox Wikipedia — chaque appariement contrôlé par la date de naissance pour éviter les homonymes), notes globales et **potentiels VERIFIÉS issus de FC 27** (EA Sports, échelle 1-99 — ce n'est pas l'échelle DLS 27, plafonnée à 86). 1 178 contrats, 24 prêts documentés, 8 agents libres, 16 membres de staff. **Aucune nationalité inconnue** (46 corrections ciblées Wikidata/Wikipedia, chaque appariement contrôlé par la date de naissance ; 2 dates corrigées avec note de traçabilité). 21 183 champs VERIFIED / 59 191 ESTIMATED / 14 252 UNKNOWN. 0 erreur, 0 doublon.

**Mission non terminée (périmètre arrêté : France jusqu'en L3 — la page National D3 n'existe pas dans les sources ; D1 uniquement à l'étranger)** : effectifs manquants pour ~50 clubs (pages sources sans tableau — dont Leeds United et Manchester United ; 13 pages FIFA Index inaccessibles : Manchester United, Red Star, Nancy, Rodez, Lecce, Torino, Boulogne, Levante, Frosinone, SC Paderborn, Clermont, Dijon, Montpellier), effectifs du Championship (24 clubs vérifiés), 48 pays européens restants, sélections nationales — voir `FOOTBALL_MANAGER_ULTIMATE_DATABASE/validation/missing_data.json` et `sources.json`.

## Guide d'utilisation

Voir [docs/GUIDE.md](docs/GUIDE.md).
