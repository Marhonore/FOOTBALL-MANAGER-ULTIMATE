# FOOTBALL MANAGER ULTIMATE — BASE DE DONNÉES

Base de données footballistique réelle pour FOOTBALL MANAGER ULTIMATE (Godot 4).
**État : mission en cours par lots — LIRE LA COUVERTURE AVANT TOUTE UTILISATION.**

## Couverture réelle (au 2026-12-06)

| Périmètre | Réalisé | Non réalisé |
|---|---|---|
| Pays européens | **5 / ~50** (Angleterre, France, Espagne, Italie, Allemagne) | ~45 pays — voir `validation/missing_data.json` |
| Compétitions | **6** (Premier League + Championship + Ligue 1 + La Liga + Serie A + Bundesliga) | formats et règlements hors PL : UNKNOWN |
| Clubs | **120** (identités vérifiées, stades/capacités quand publiés) | D2/D3 de la plupart des pays |
| Clubs avec effectif | **30 / 120** | 90 clubs sans effectif (liste dans `validation/missing_data.json`) |
| Joueurs | **982** (identités vérifiées depuis les pages saison 2026-27) | ~70 000 joueurs visés par la mission |
| Contrats | **485** (fins de contrat vérifiées quand publiées) | — |
| Prêts | **24** prêts documentés en détail (Arsenal/Liverpool/Hull) | prêts des autres clubs : inclus dans les effectifs, non détaillés |
| Agents libres | **8** (confirmés sans club au 06/12/2026) | — |
| Staff | **16** membres (3 clubs) | staff des autres clubs |
| Sélections nationales | 0 | prévu dans un lot ultérieur |

Effectifs (mode) : 23 effectifs publiés, 4 dérivés du tableau d'apparitions
(joueurs transférés sortants exclus — Brighton, Crystal Palace, Fulham, Sunderland).

## Statuts des informations (compte réel : 6686 VERIFIED / 20622 ESTIMATED / 7107 UNKNOWN)

- **VERIFIED** : confirmée par une source de `sources.json` (consultée le 2026-12-06).
- **ESTIMATED** : estimation clairement identifiée (attributs de jeu, note générale, potentiel, valeur marchande, salaire). **Ce ne sont jamais des statistiques officielles** — profil par poste, modulé par l'âge, tirage déterministe par identifiant, confiance `low`.
- **UNKNOWN** : information indisponible dans les sources — **aucune invention** ne la remplace (taille, pied fort, dates de naissance des formats sans DOB, règlements hors PL...).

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

L'archive `FOOTBALL_MANAGER_ULTIMATE_DATABASE.zip` est un instantané de la base au 2026-12-06. Régénérer avec `python3 db_build/scrape_wiki.py` puis `python3 db_build/build_db.py`.

Les identifiants sont stables et uniques (`eng-arsenal`, `es-real-madrid-cf`, `eng-arsenal-david-raya`…). Les fiches joueurs référencent leur club par identifiant, sans recopier les données du club.

## Import dans FOOTBALL MANAGER ULTIMATE (Godot 4)

Le jeu lit déjà du JSON. Pour fusionner cette base réelle avec le monde du jeu : charger `clubs.json` et `players.json` avec `FileAccess` + `JSON.parse_string`, mapper `club.id` → `Club` et `player.id` → `Player` du jeu (`src/data/club.gd`, `src/data/player.gd`). Les champs `ESTIMATED` alimentent directement les attributs du jeu ; les champs `UNKNOWN` doivent rester à leurs valeurs par défaut du générateur. Un adaptateur dédié est prévu lors de l'extension de la base.

## Méthode et prochains lots

Méthode (§8 de la mission) : par pays et division → identification des clubs → vérification de participation → effectifs → sources → contrôles qualité → export → relecture. Les lots suivants conserveront les mêmes identifiants et formats.

Faits (lots 1 à 5) : 20 clubs de PL identifiés ; effectifs complets vérifiés pour 17 clubs de PL (Arsenal, Liverpool, Hull manuellement avec détails ; 14 autres scrappés) ; 5 grands championnats (clubs et stades vérifiés) ; effectifs complets de 13 grands clubs européens (Real Madrid, Barcelona, Atlético, Bayern, Leverkusen, Dortmund, PSG, Marseille, Monaco, Inter, Juventus, Milan, Napoli).

Manquants déclarés : effectifs de Bournemouth, Leeds United, Manchester United (aucun tableau d'effectif publié sur leurs pages source), effectifs des 100 autres clubs (Championship et D1 européennes), D2/D3 de France/Espagne/Italie/Allemagne, League One, 45 autres pays, sélections nationales. **Aucun pays ne sera déclaré terminé tant que ses clubs et effectifs manquent.**

Prochains lots proposés : (1) effectifs des clubs de Ligue 1 restants (France prioritaire) ; (2) effectifs des autres clubs de PL ; (3) Championship ; (4) La Liga / Serie A / Bundesliga restants.

## Régénérer / valider

```bash
python3 db_build/scrape_wiki.py   # (re)télécharge et analyse les pages sources (cache local)
python3 db_build/build_db.py      # régénère toute l'arborescence depuis les données sourcées
```
Les rapports de validation sont régénérés à chaque exécution (`validation/`).
