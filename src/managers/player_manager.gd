class_name PlayerManager
extends RefCounted

## Application des résultats de match sur les joueurs, statistiques
## de saison / de carrière, récupération, historiques.

const STAT_KEYS := Player.STAT_KEYS


static func apply_match(gs: GameState, result: Dictionary) -> void:
	var player_stats: Dictionary = result["player_stats"]
	for pid in player_stats:
		var p: Player = gs.players.get(str(pid))
		if p == null:
			continue
		var entry: Dictionary = player_stats[pid]
		if int(entry["minutes"]) <= 0:
			continue
		_accumulate(p.season_stats, entry)
		_accumulate(p.career_stats, entry)
		p.form = clampi(p.form + _form_delta(entry), 0, 100)
	_update_fatigue_recovery(gs, result)


static func _accumulate(stats: Dictionary, entry: Dictionary) -> void:
	stats["matches"] = int(stats["matches"]) + 1
	stats["minutes"] = int(stats["minutes"]) + int(entry["minutes"])
	for key in ["goals", "assists", "shots", "shots_on", "passes", "passes_ok",
			"duels", "duels_won", "interceptions", "tackles", "saves", "yellow", "red"]:
		stats[key] = int(stats[key]) + int(entry.get(key, 0))
	stats["rating_sum"] = float(stats["rating_sum"]) + float(entry["rating"])


static func _form_delta(entry: Dictionary) -> int:
	var delta := 0
	delta += int(entry["goals"]) * 4
	delta += int(entry["assists"]) * 2
	if float(entry["rating"]) >= 7.5:
		delta += 3
	elif float(entry["rating"]) >= 6.8:
		delta += 1
	elif float(entry["rating"]) < 6.0:
		delta -= 2
	return delta


static func _update_fatigue_recovery(gs: GameState, result: Dictionary) -> void:
	var played_ids := {}
	for pid in result["player_stats"]:
		if int(result["player_stats"][pid]["minutes"]) > 0:
			played_ids[str(pid)] = true
	for side in ["home", "away"]:
		var club: Club = gs.clubs.get(str(result["%s_id" % side]))
		if club == null:
			continue
		for pid in club.squad:
			var p: Player = gs.players.get(str(pid))
			if p == null:
				continue
			if played_ids.has(str(pid)):
				p.fatigue = clampi(int(p.fatigue * 0.45), 0, 100)
			else:
				p.fatigue = clampi(p.fatigue - 18, 0, 100)
			if p.suspension_matches > 0:
				p.suspension_matches -= 1


static func weekly_recovery(gs: GameState) -> void:
	for pid in gs.players:
		var p: Player = gs.players[pid]
		if p.retired:
			continue
		if p.injury_days > 0:
			p.injury_days -= 7
			if p.injury_days <= 0:
				p.injury_days = 0
				p.injury_desc = ""
				gs.add_news("%s est de nouveau apte." % p.full_name())


static func top_scorer(gs: GameState, league: League) -> Player:
	var best: Player = null
	for cid in league.club_ids:
		var club: Club = gs.clubs.get(str(cid))
		if club == null:
			continue
		for pid in club.squad:
			var p: Player = gs.players.get(str(pid))
			if p == null or p.retired:
				continue
			if best == null or int(p.season_stats["goals"]) > int(best.season_stats["goals"]):
				best = p
	return best


static func archive_season(gs: GameState, league: League) -> void:
	for cid in league.club_ids:
		var club: Club = gs.clubs.get(str(cid))
		if club == null:
			continue
		for pid in club.squad:
			var p: Player = gs.players.get(str(pid))
			if p == null:
				continue
			p.add_season_to_history(gs.season, club.id)
			Player.reset_stats(p.season_stats)
			p.yellows_this_season = 0


static func squad_wage_bill(gs: GameState, club: Club) -> int:
	var total := 0
	for pid in club.squad:
		var p: Player = gs.players.get(str(pid))
		if p != null and not p.retired:
			total += p.wage
	return total


static func unavailable_players(gs: GameState, club: Club) -> Array:
	var out: Array = []
	for pid in club.squad:
		var p: Player = gs.players.get(str(pid))
		if p != null and not p.retired and not p.is_available():
			out.append(p)
	return out


static func sorted_squad(gs: GameState, club: Club, sort_key: String) -> Array:
	var out: Array = []
	for pid in club.squad:
		var p: Player = gs.players.get(str(pid))
		if p != null and not p.retired:
			out.append(p)
	match sort_key:
		"age":
			out.sort_custom(func(a, b): return a.birth_year < b.birth_year)
		"overall":
			out.sort_custom(func(a, b): return a.overall() > b.overall())
		"valeur":
			out.sort_custom(func(a, b): return a.value > b.value)
		"poste":
			out.sort_custom(func(a, b): return a.main_position < b.main_position)
		_:
			out.sort_custom(func(a, b): return a.overall() > b.overall())
	return out
