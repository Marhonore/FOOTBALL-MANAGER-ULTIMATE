extends SceneTree

func _initialize() -> void:
	var gs := GameState.new()
	WorldGenerator.generate_world(gs, 2027)
	CareerManager.create_career(gs, {"manager_name": "Q", "nationality": "France", "age": 40, "difficulty": "normal", "club_id": str(gs.clubs.values()[0].id)})
	for i in 10:
		CompetitionManager.play_round(gs)
	var leagues := gs.leagues.values()
	var l: League = leagues[0]
	for lg in leagues:
		if int(lg.tier) == 1:
			l = lg
			break
	var rows := l.sorted_table()
	print("=== %s après 10 journées ===" % l.name)
	for i in 6:
		var c: Club = gs.clubs[str(rows[i]["club_id"])]
		print("  %d. %s %d pts (%d-%d)" % [i+1, c.name, rows[i]["pts"], rows[i]["gf"], rows[i]["ga"]])
	var ts := PlayerManager.top_scorer(gs, l)
	print("Meilleur buteur: %s (%d buts, %d matchs)" % [ts.full_name(), ts.season_stats["goals"], ts.season_stats["matches"]])
	var total_goals := 0
	var n_matches := 0
	for lid in gs.leagues:
		for round_fixtures in gs.leagues[lid].fixtures:
			for f in round_fixtures:
				if bool(f["played"]):
					total_goals += int(f["hg"]) + int(f["ag"])
					n_matches += 1
	print("Buts/match sur %d matchs: %.2f" % [n_matches, float(total_goals) / n_matches])
	quit(0)
