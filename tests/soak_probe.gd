extends SceneTree

## Test d'endurance : 3 saisons complètes + vérifications de cohérence.

func _initialize() -> void:
	var gs := GameState.new()
	WorldGenerator.generate_world(gs, 31415)
	CareerManager.create_career(gs, {"manager_name": "Soak", "nationality": "Valdoria", "age": 40, "difficulty": "normal", "club_id": str(gs.clubs.values()[0].id)})
	var t0 := Time.get_ticks_msec()
	for s in 3:
		var guard := 0
		var start_season := gs.season
		while gs.season == start_season and guard < 40:
			CompetitionManager.play_round(gs)
			guard += 1
		print("Saison %d terminée en %d journées" % [start_season, guard])
	var elapsed := Time.get_ticks_msec() - t0
	var ok := true
	for cid in gs.clubs:
		var size: int = gs.clubs[cid].squad.size()
		if size < 16 or size > 26:
			ok = false
			print("Effectif invalide: %s (%d)" % [gs.clubs[cid].name, size])
	var active := 0
	var retired := 0
	for pid in gs.players:
		if gs.players[pid].retired:
			retired += 1
		else:
			active += 1
	print("Joueurs actifs: %d, retraités: %d, clubs: %d, historiques saison: %d" % [active, retired, gs.clubs.size(), gs.history.size()])
	print("Effectifs valides: %s" % ok)
	print("Temps total 3 saisons (%d matchs): %d ms" % [3 * 4 * 26 * 7, elapsed])
	print("SOAK: %s" % ("OK" if ok and gs.history.size() == 3 and active > 1000 else "ÉCHEC"))
	quit(0)
