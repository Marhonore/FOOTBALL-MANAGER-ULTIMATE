class_name NationalManager
extends RefCounted

## Équipes nationales : une sélection de 23 joueurs par pays, tournoi
## international en fin de saison utilisant le même moteur de match que les
## clubs (exigence §14). Les sélections (caps) et buts internationaux sont
## comptabilisés sur les joueurs.

const SQUAD_SIZE := 23
const GK_COUNT := 3
const TOURNAMENT_LABEL := "Tournoi international"


static func nation_for_country(country_label: String) -> String:
	for nid in NameGenerator.nationality_ids():
		if NameGenerator.nationality_label(nid) == country_label:
			return nid
	return "international"


static func build_squads(gs: GameState) -> void:
	gs.national_teams = {}
	for nid in NameGenerator.nationality_ids():
		if nid == "international":
			continue
		var pool: Array = []
		for pid in gs.players:
			var p: Player = gs.players[pid]
			if p.nationality == nid and not p.retired and p.club_id != "":
				pool.append(p)
		if pool.size() < 16:
			continue
		pool.sort_custom(func(a, b): return a.overall() > b.overall())
		var squad: Array = []
		for p in pool:
			if p.main_position == "G" and squad.size() < GK_COUNT:
				squad.append(p.id)
		for p in pool:
			if squad.size() >= SQUAD_SIZE:
				break
			if p.main_position != "G":
				squad.append(p.id)
		gs.national_teams[nid] = {
			"name": "Sélection " + NameGenerator.nationality_label(nid),
			"squad": squad,
			"titles": 0,
		}


static func _temp_club(gs: GameState, team: Dictionary, nation_id: String) -> Club:
	var c := Club.new()
	c.id = "NAT_" + nation_id
	c.name = str(team["name"])
	c.short_name = NameGenerator.nationality_label(nation_id).substr(0, 3).to_upper()
	c.squad = team["squad"].duplicate()
	c.tactics = TacticsManager.default_tactics()
	var total := 0
	var n := 0
	for pid in c.squad:
		var p: Player = gs.players.get(str(pid))
		if p != null:
			total += p.overall()
			n += 1
	c.reputation = int((total / float(n)) if n > 0 else 40.0)
	return c


static func play_tournament(gs: GameState) -> String:
	if gs.national_teams.is_empty():
		build_squads(gs)
	if gs.national_teams.size() < 2:
		return ""
	var ids: Array = gs.national_teams.keys()
	var clubs := {}
	for nid in ids:
		clubs[nid] = _temp_club(gs, gs.national_teams[nid], str(nid))
	var table := {}
	for nid in ids:
		table[nid] = {"pts": 0, "gd": 0, "gf": 0, "played": 0}
	var arr := gs.rng_shuffle(ids.duplicate())
	var n := arr.size()
	for r in n - 1:
		for i in n / 2:
			var a = arr[i]
			var b = arr[n - 1 - i]
			var home: Club = clubs[str(a)]
			var away: Club = clubs[str(b)]
			if gs.rng.randf() < 0.5:
				var tmp: Club = home
				home = away
				away = tmp
			var result := MatchEngine.simulate(gs, home, away, TOURNAMENT_LABEL, false)
			var hg := int(result["hg"])
			var ag := int(result["ag"])
			var th: Dictionary = table[str(home.id.substr(4))]
			var ta: Dictionary = table[str(away.id.substr(4))]
			th["gf"] += hg
			th["gd"] += hg - ag
			th["played"] += 1
			ta["gf"] += ag
			ta["gd"] += ag - hg
			ta["played"] += 1
			if hg > ag:
				th["pts"] += 3
			elif ag > hg:
				ta["pts"] += 3
			else:
				th["pts"] += 1
				ta["pts"] += 1
			_count_caps(gs, result)
	var ranked := ids.duplicate()
	ranked.sort_custom(func(a, b):
		var ta: Dictionary = table[a]
		var tb: Dictionary = table[b]
		if int(ta["pts"]) != int(tb["pts"]):
			return int(ta["pts"]) > int(tb["pts"])
		if int(ta["gd"]) != int(tb["gd"]):
			return int(ta["gd"]) > int(tb["gd"])
		return int(ta["gf"]) > int(tb["gf"]))
	var winner_id := str(ranked[0])
	var winner: Dictionary = gs.national_teams[winner_id]
	winner["titles"] = int(winner.get("titles", 0)) + 1
	var label := "%s remporte le %s %d/%d." % [winner["name"], TOURNAMENT_LABEL, gs.season, gs.season + 1]
	gs.add_news(label)
	return str(winner["name"])


static func _count_caps(gs: GameState, result: Dictionary) -> void:
	for pid in result.get("player_stats", {}):
		var entry: Dictionary = result["player_stats"][pid]
		if int(entry.get("minutes", 0)) <= 0:
			continue
		var p: Player = gs.players.get(str(pid))
		if p == null:
			continue
		p.caps += 1
		p.intl_goals += int(entry.get("goals", 0))
