# FOOTBALL MANAGER ULTIMATE

Jeu de management footballistique pour **PC (Windows) et Android**, construit avec **Godot 4.3**.

**État actuel : PHASE 1 — FONDATIONS, terminée et testée.** Le jeu est jouable en carrière de manager : monde généré, championnats avec montées/descentes, simulation de matchs complète, statistiques, finances, développement des joueurs, sauvegardes vérifiées. Voir [docs/ROADMAP.md](docs/ROADMAP.md) pour l'état exact de chaque fonctionnalité du cahier des charges — aucune fonctionnalité n'est présentée comme terminée si elle ne l'est pas.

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
godot --headless -s tests/run_validation.gd   # 43 tests de validation
godot --headless -s tests/soak_probe.gd       # endurance : 3 saisons complètes
godot --headless -s tests/quality_probe.gd    # calibration sportive
```

Résultat attendu : `RÉSULTAT : 43 réussis, 0 échoués` et `SOAK: OK`.

## Exporter les versions Windows et Android

- **Windows** : dans Godot → *Project → Export* → ajouter la préconfiguration **Windows Desktop** (fournie dans `export_presets.cfg`) → installer les export templates 4.3 → *Export Project*. Vous obtenez un `.exe` autonome.
- **Android** : suivre la [documentation Godot](https://docs.godotengine.org/fr/4.3/tutorials/export/exporting_for_android.html) (Android SDK, keystore de débogage), puis exporter avec la préconfiguration **Android** fournie. Le projet utilise déjà le renderer *Mobile* et une interface tactile (émulation tactile activée, disposition adaptative).

## Architecture

Modules indépendants, interfaces explicites, aucun autoload global :

| Module (cahier des charges) | Implémentation |
|---|---|
| DatabaseManager | `src/generation/*` + `data/names.json` (import/export JSON) |
| PlayerManager | `src/managers/player_manager.gd`, `src/data/player.gd` |
| ClubManager | `src/managers/board_manager.gd`, `src/managers/finance_manager.gd`, `src/data/club.gd` |
| CompetitionManager | `src/managers/competition_manager.gd`, `src/data/league.gd` |
| MatchEngine / MatchAI | `src/managers/match_engine.gd`, `src/managers/lineup_manager.gd` |
| TransferManager | `src/managers/transfer_manager.gd` (fenêtres, budgets, IA, journal) |
| TrainingManager | `src/managers/training_manager.gd` (+ `development_manager.gd`) |
| TacticsManager | `src/managers/tactics_manager.gd` (formations, consignes, plans, onze manuel) |
| CareerManager | `src/managers/career_manager.gd` |
| SaveManager | `src/managers/save_manager.gd` |
| UIManager | `src/ui/main.gd`, `scenes/main.tscn` |
| MediaManager | Phase 4+ |
| État central | `src/core/game_state.gd` (RNG déterministe sérialisé) |

### Choix techniques clés

- **Un seul cœur sportif** : `MatchEngine` produit les résultats, événements, statistiques et xG. Les futurs moteurs 3D et de simulation rapide consommeront exactement le même objet résultat (exigence §14 : un match simulé = un match joué).
- **Déterminisme total** : tout l'aléa passe par `GameState.rng`, dont l'état est sauvegardé. Une même graine rejoue le même monde et les mêmes matchs.
- **Sauvegardes fiables** : JSON versionné, checksum SHA-256 du contenu, écriture temporaire vérifiée puis renommage atomique, copie `.bak` de secours, restauration automatique si le fichier principal est corrompu.
- **Tests** : chaque exigence testable de la section 24 du cahier des charges a son test dans `tests/run_validation.gd`.

## Guide d'utilisation

Voir [docs/GUIDE.md](docs/GUIDE.md).
