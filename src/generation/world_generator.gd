class_name WorldGenerator
extends RefCounted

## Génération du monde : 5 grands championnats européens (Angleterre, Espagne,
## Allemagne, Italie, France), chacun avec une D1 (20 clubs) et une D2 (10
## clubs) = 150 clubs. Villes réelles, noms de clubs fictifs (data/clubs_europe.json).
## Tout est reproductible via la graine.

const D1_CLUBS := 20
const D2_CLUBS := 10

const DIFFICULTY_MODIFIERS := {
	"debutant": {"budget": 1.5, "reputation_bonus": 10, "board_leniency": 15},
	"normal": {"budget": 1.0, "reputation_bonus": 0, "board_leniency": 0},
	"expert": {"budget": 0.7, "reputation_bonus": -5, "board_leniency": -15},
}


static func _load_countries() -> Array:
	var f := FileAccess.open("res://data/clubs_europe.json", FileAccess.READ)
	if f == null:
		push_error("Impossible de charger data/clubs_europe.json")
		return []
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary and parsed.has("countries"):
		return parsed["countries"]
	push_error("data/clubs_europe.json invalide")
	return []


static func generate_world(gs: GameState, seed_value: int) -> void:
	gs.rng.seed = seed_value
	gs.rng.state = seed_value
	gs.players.clear()
	gs.clubs.clear()
	gs.leagues.clear()
	gs.staff.clear()
	gs.news.clear()
	gs.history.clear()
	gs.transfers.clear()
	gs.incoming_offers.clear()
	gs.cups.clear()
	gs.live_match = {}
	gs.national_teams = {}
	gs.season = GameState.START_SEASON
	gs.week = 1
	gs.id_counters = {}
	gs.season_finished = false

	var countries := _load_countries()
	var nation_ids := NameGenerator.nationality_ids()
	for country in countries:
		var label := str(country["label"])
		var nation_id := str(country["id"])
		if not nation_ids.has(nation_id):
			nation_id = "international"
		for tier_def in [[1, D1_CLUBS, country.get("d1", [])], [2, D2_CLUBS, country.get("d2", [])]]:
			var tier := int(tier_def[0])
			var entries: Array = tier_def[2]
			var league := League.new()
			league.id = gs.new_id("L")
			league.country = label
			league.tier = tier
			league.name = "%s — Division %d" % [label, tier]
			var top_level := 82.0 if tier == 1 else 56.0
			var bottom_level := 60.0 if tier == 1 else 38.0
			for i in entries.size():
				var entry: Array = entries[i]
				var city := str(entry[0])
				var club_name := str(entry[1])
				var level: float = clampf(top_level + (bottom_level - top_level) * (float(i) / max(entries.size() - 1, 1)) + gs.rng.randf_range(-2.5, 2.5), 40.0, 80.0)
				var club := ClubGenerator.generate_club(gs, nation_id, city, level, club_name)
				club.league_id = league.id
				gs.clubs[club.id] = club
				league.club_ids.append(club.id)
			CompetitionManager.build_fixtures(gs, league)
			league.init_table()
			gs.leagues[league.id] = league

	CupManager.create_cups(gs)
	NationalManager.build_squads(gs)
	gs.add_news("Le monde de Football Manager Ultimate est généré. %d clubs, %d joueurs, 5 championnats et 5 coupes nationales." % [gs.clubs.size(), gs.players.size()])
