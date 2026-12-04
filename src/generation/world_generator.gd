class_name WorldGenerator
extends RefCounted

## Génération du monde : 2 pays fictifs, chacun avec D1 (14 clubs) et
## D2 (14 clubs). Tout est reproductible via la graine.

const CLUBS_PER_LEAGUE := 14

const DIFFICULTY_MODIFIERS := {
	"debutant": {"budget": 1.5, "reputation_bonus": 10, "board_leniency": 15},
	"normal": {"budget": 1.0, "reputation_bonus": 0, "board_leniency": 0},
	"expert": {"budget": 0.7, "reputation_bonus": -5, "board_leniency": -15},
}


static func generate_world(gs: GameState, seed_value: int) -> void:
	gs.rng.seed = seed_value
	gs.rng.state = seed_value
	gs.players.clear()
	gs.clubs.clear()
	gs.leagues.clear()
	gs.staff.clear()
	gs.news.clear()
	gs.history.clear()
	gs.season = GameState.START_SEASON
	gs.week = 1
	gs.id_counters = {}
	gs.season_finished = false

	for nation_id in NameGenerator.nationality_ids():
		if nation_id == "international":
			continue
		var cities := NameGenerator.cities(nation_id).duplicate()
		gs.rng_shuffle(cities)
		var used_cities := {}
		for tier in [1, 2]:
			var league := League.new()
			league.id = gs.new_id("L")
			league.country = NameGenerator.nationality_label(nation_id)
			league.tier = tier
			league.name = "%s Division %d" % [league.country, tier]
			var level := 74.0 if tier == 1 else 58.0
			for i in CLUBS_PER_LEAGUE:
				var city := ""
				for city_candidate in cities:
					if not used_cities.has(city_candidate):
						city = str(city_candidate)
						used_cities[city] = true
						break
				if city == "":
					var base_city: String = cities[i % cities.size()]
					var districts := ["Nord", "Sud", "Est", "Ouest", "Centre"]
					city = "%s-%s" % [base_city, districts[(i / cities.size()) % districts.size()]]
				var club := ClubGenerator.generate_club(gs, nation_id, city, level + gs.rng.randf_range(-5.0, 5.0))
				club.league_id = league.id
				gs.clubs[club.id] = club
				league.club_ids.append(club.id)
			CompetitionManager.build_fixtures(gs, league)
			league.init_table()
			gs.leagues[league.id] = league

	gs.add_news("Le monde de Football Manager Ultimate est généré. %d clubs, %d joueurs." % [gs.clubs.size(), gs.players.size()])
