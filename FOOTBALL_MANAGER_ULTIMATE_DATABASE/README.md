# FOOTBALL MANAGER ULTIMATE — BASE DE DONNÉES

Base de données footballistique réelle pour FOOTBALL MANAGER ULTIMATE (Godot 4).
**État : Lot 1 sur un très long terme — LIRE LA COUVERTURE AVANT TOUTE UTILISATION.**

## Couverture réelle (au 2026-12-06)

| Périmètre | Réalisé | Non réalisé |
|---|---|---|
| Pays européens | **1 / ~50** (Angleterre) | 49 pays — voir `validation/missing_data.json` |
| Divisions | **1** (Premier League 2026-27) | Championship, League One, toutes les D2/D3 d'Europe |
| Clubs | **20** (les 20 clubs de PL, identités/stades/managers vérifiés) | effectifs complets des 17 autres |
| Joueurs | **95** (Arsenal 27, Liverpool 35, Hull City 33 — effectifs complets vérifiés, prêts inclus) | ~70 000 joueurs visés par la mission |
| Prêts | **24** prêts documentés (propriétaire + club actuel) | — |
| Agents libres | **8** (confirmés sans club au 06/12/2026) | — |
| Staff | **16** membres (3 clubs) | — |
| Sélections nationales | 0 | prévu dans un lot ultérieur |

## Statuts des informations

- **VERIFIED** : confirmée par une source de `sources.json` (consultée le 2026-12-06).
- **ESTIMATED** : estimation clairement identifiée (attributs de jeu, note générale, potentiel, valeur marchande, salaire). **Ce ne sont jamais des statistiques officielles** — profil par poste, modulé par l'âge, tirage déterministe par identifiant, confiance `low`.
- **UNKNOWN** : information indisponible dans les sources — **aucune invention** ne la remplace.

## Sources et licences

Sources : Wikipedia (pages saison 2026-27, détail dans `sources.json`, URL + date de consultation + périmètre).
**Transfermarkt/FBref volontairement non utilisés** : leurs conditions d'utilisation interdisent la redistribution des données. Les faits proviennent de Wikipedia (CC BY-SA 4.0 — attribution requise en cas de redistribution) et sont des données factuelles (noms, dates, postes, montants). Aucune source n'est fabriquée.

## Arborescence

```
countries.json / competitions.json / clubs.json / players.json
contracts.json / loans.json / free_agents.json / staff.json
national_teams.json / sources.json
countries/  competitions/  clubs/  players/   (1 fichier par entité)
statistics/                                  (stats de saison vérifiées)
validation/  quality_report.json · missing_data.json · duplicate_report.json
```

## Archive

L'archive `FOOTBALL_MANAGER_ULTIMATE_DATABASE.zip` est un instantané de la base au 2026-12-06. Régénérer avec `python3 db_build/build_db.py` après chaque lot.

Les identifiants sont stables et uniques (`eng-arsenal`, `eng-arsenal-david-raya`…). Les fiches joueurs référencent leur club par identifiant, sans recopier les données du club.

## Import dans FOOTBALL MANAGER ULTIMATE (Godot 4)

Le jeu lit déjà du JSON. Pour fusionner cette base réelle avec le monde du jeu : charger `clubs.json` et `players.json` avec `FileAccess` + `JSON.parse_string`, mapper `club.id` → `Club` et `player.id` → `Player` du jeu (`src/data/club.gd`, `src/data/player.gd`). Les champs `ESTIMATED` alimentent directement les attributs du jeu ; les champs `UNKNOWN` doivent rester à leurs valeurs par défaut du générateur. Un adaptateur dédié est prévu lors de l'extension de la base.

## Méthode et prochain lots

Méthode (§8 de la mission) : par pays et division → identification des clubs → vérification de participation → effectifs → sources → contrôles qualité → export → relecture. Les lots suivants conserveront les mêmes identifiants et formats.

Prochains lots proposés : (1) effectifs des 17 autres clubs de PL ; (2) EFL Championship ; (3) France Ligue 1 ; etc. **Aucun pays ne sera déclaré terminé tant que ses clubs et effectifs manquent.**

## Régénérer / valider

```bash
python3 db_build/build_db.py     # régénère toute l'arborescence depuis les données sourcées
```
Les rapports de validation sont régénérés à chaque exécution (`validation/`).
