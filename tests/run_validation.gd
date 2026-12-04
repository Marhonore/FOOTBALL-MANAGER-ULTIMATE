extends SceneTree

## Validation automatique — Phase 1 (à lancer avec :
##   godot --headless --import
##   godot --headless -s tests/run_validation.gd )
## Chaque test correspond à une exigence du cahier des charges (section 24).

var passed := 0
var failed := 0
var failures: Array = []
var ui_node: Node = null
var ui_checked := false
var ui_load_failed := false


func _initialize() -> void:
	print("=== Football Manager Ultimate — Validation Phase 1 ===")
	_test_world_generation()
	_test_lineup_rules()
	_test_match_coherence()
	_test_determinism()
	_test_standings_consistency()
	_test_injured_not_selected()
	_test_finance()
	_test_difficulty_effects()
	_test_save_roundtrip()
	_test_save_integrity()
	_test_full_season()
	_test_development()
	_prepare_ui_test()


## Le test d'interface s'exécute au premier frame : _ready de la scène
## principale n'est déclenché qu'une fois l'arbre actif.
func _process(_delta: float) -> bool:
	if not ui_checked:
		ui_checked = true
		_run_ui_test()
		print("======================================================")
		print("RÉSULTAT : %d réussis, %d échoués" % [passed, failed])
		for f in failures:
			print("ÉCHEC : " + f)
		quit(1 if failed > 0 else 0)
	return true


func _check(test_name: String, condition: bool, detail := "") -> void:
	if condition:
		passed += 1
		print("[OK]   %s" % test_name)
	else:
		failed += 1
		failures.append(test_name + (" — " + detail if detail != "" else ""))
		print("[FAIL] %s %s" % [test_name, detail])


func _make_world(seed_value := 42) -> GameState:
	var gs := GameState.new()
	WorldGenerator.generate_world(gs, seed_value)
	return gs


func _make_career(gs: GameState, difficulty := "normal") -> void:
	var clubs := gs.clubs.values()
	CareerManager.create_career(gs, {
		"manager_name": "Test Manager", "nationality": "Valdoria", "age": 40,
		"difficulty": difficulty, "club_id": str(clubs[0].id),
	})


# ------------------------------------------------------------------ TESTS

func _test_world_generation() -> void:
	var gs := _make_world()
	_check("Monde : 4 championnats", gs.leagues.size() == 4)
	_check("Monde : 56 clubs", gs.clubs.size() == 56)
	_check("Monde : effectifs 24 joueurs", (func():
		for cid in gs.clubs:
			if gs.clubs[cid].squad.size() != 24:
				return false
		return true).call())
	var ids := {}
	var all_valid := true
	var gk_gk_skill := 0.0
	var gk_n := 0
	var field_gk_skill := 0.0
	var field_n := 0
	for pid in gs.players:
		var p: Player = gs.players[pid]
		if ids.has(pid):
			all_valid = false
		ids[pid] = true
		for attr in p.attributes:
			var v := int(p.attributes[attr])
			if v < 1 or v > 99:
				all_valid = false
		var o := p.overall()
		if o < 25 or o > 95:
			all_valid = false
		if p.value <= 0 or p.wage <= 0:
			all_valid = false
		if p.main_position == "G":
			gk_gk_skill += float(p.attributes["reflexes"])
			gk_n += 1
		else:
			field_gk_skill += float(p.attributes["reflexes"])
			field_n += 1
	_check("Monde : identifiants uniques et attributs valides", all_valid)
	_check("Monde : gardiens meilleurs en réflexes", gk_gk_skill / gk_n > field_gk_skill / field_n + 15.0)
	_check("Monde : calendriers complets (26 journées)", (func():
		for lid in gs.leagues:
			if gs.leagues[lid].fixtures.size() != 26:
				return false
		return true).call())


func _test_lineup_rules() -> void:
	var gs := _make_world()
	var club: Club = gs.clubs.values()[0]
	for i in 3:
		CompetitionManager.play_round(gs)
	var lineup := LineupManager.pick_lineup(gs, club)
	_check("Compo : 11 titulaires", lineup["xi"].size() == 11)
	_check("Compo : un seul gardien", (func():
		var n := 0
		for pid in lineup["xi"]:
			var p: Player = gs.players[str(pid)]
			if p.main_position == "G":
				n += 1
		return n == 1).call())
	_check("Compo : pas de doublon", (func():
		var seen := {}
		for pid in lineup["xi"]:
			if seen.has(str(pid)):
				return false
			seen[str(pid)] = true
		return true).call())
	var home: Club = gs.clubs.values()[0]
	var away: Club = gs.clubs.values()[1]
	var r := MatchEngine.simulate(gs, home, away, "Test")
	var ids_home := {}
	for pid in r["lineups"]["home"]["xi"]:
		ids_home[str(pid)] = true
	var disjoint := true
	for pid in r["lineups"]["away"]["xi"]:
		if ids_home.has(str(pid)):
			disjoint = false
	_check("Match : deux équipes disjointes et cohérentes", disjoint and r["lineups"]["away"]["xi"].size() == 11)


func _test_match_coherence() -> void:
	var gs := _make_world()
	var clubs := gs.clubs.values()
	var ok := true
	var detail := ""
	for i in 20:
		var home: Club = clubs[i * 2]
		var away: Club = clubs[i * 2 + 1]
		var r := MatchEngine.simulate(gs, home, away, "Test")
		var hs: Dictionary = r["stats"]["home"]
		var away_s: Dictionary = r["stats"]["away"]
		if int(r["hg"]) < 0 or int(r["ag"]) < 0:
			ok = false
			detail = "score négatif"
		if int(hs["shots"]) < int(hs["shots_on"]) or int(hs["shots_on"]) < int(r["hg"]):
			ok = false
			detail = "tirs incohérents domicile"
		if int(away_s["shots"]) < int(away_s["shots_on"]) or int(away_s["shots_on"]) < int(r["ag"]):
			ok = false
			detail = "tirs incohérents extérieur"
		if absf(float(hs["possession"]) + float(away_s["possession"]) - 100.0) > 0.3:
			ok = false
			detail = "possession != 100"
		var valid_ids := {}
		for pid in gs.clubs[str(home.id)].squad:
			valid_ids[str(pid)] = true
		for pid in gs.clubs[str(away.id)].squad:
			valid_ids[str(pid)] = true
		for e in r["events"]:
			if not valid_ids.has(str(e["player_id"])):
				ok = false
				detail = "événement avec joueur hors terrain"
		for pid in r["player_stats"]:
			var entry: Dictionary = r["player_stats"][pid]
			if int(entry["minutes"]) > 90:
				ok = false
				detail = "plus de 90 minutes"
	_check("Match : 20 matchs cohérents (tirs, possession, événements)", ok, detail)


func _test_determinism() -> void:
	var gs1 := _make_world(777)
	var gs2 := _make_world(777)
	var c1: Club = gs1.clubs.values()[0]
	var c2: Club = gs1.clubs.values()[1]
	var r1 := MatchEngine.simulate(gs1, gs1.clubs[str(c1.id)], gs1.clubs[str(c2.id)], "T")
	var r2 := MatchEngine.simulate(gs2, gs2.clubs[str(c1.id)], gs2.clubs[str(c2.id)], "T")
	var same := int(r1["hg"]) == int(r2["hg"]) and int(r1["ag"]) == int(r2["ag"])
	if same:
		for i in r1["events"].size():
			if str(r1["events"][i]["text"]) != str(r2["events"][i]["text"]):
				same = false
				break
	_check("Déterminisme : même graine = même match", same)

	var gs3 := _make_world(1234)
	var scorelines := {}
	var clubs3 := gs3.clubs.values()
	for i in 10:
		var r := MatchEngine.simulate(gs3, clubs3[i * 3], clubs3[i * 3 + 1], "T")
		scorelines["%d-%d" % [r["hg"], r["ag"]]] = true
	_check("Variété : graines différentes donnent des scores variés", scorelines.size() >= 4, "scores uniques : %d" % scorelines.size())


func _test_standings_consistency() -> void:
	var gs := _make_world()
	for i in 5:
		CompetitionManager.play_round(gs)
	var ok := true
	var detail := ""
	for lid in gs.leagues:
		var league: League = gs.leagues[lid]
		var rows := league.sorted_table()
		var total_pts := 0
		var total_w := 0
		var total_l := 0
		var total_d := 0
		var total_gf := 0
		var total_ga := 0
		for row in rows:
			total_pts += int(row["pts"])
			total_w += int(row["w"])
			total_l += int(row["l"])
			total_d += int(row["d"])
			total_gf += int(row["gf"])
			total_ga += int(row["ga"])
			if int(row["pts"]) != int(row["w"]) * 3 + int(row["d"]):
				ok = false
				detail = "points != 3V+N"
			if int(row["p"]) != league.current_round:
				ok = false
				detail = "matchs joués != journée"
		if total_w != total_l or total_d % 2 != 0 or total_gf != total_ga:
			ok = false
			detail = "totaux incohérents"
		if total_pts != total_w * 3 + total_d:
			ok = false
			detail = "total points incohérent"
	_check("Classement : cohérent avec les résultats après 5 journées", ok, detail)


func _test_injured_not_selected() -> void:
	var gs := _make_world()
	var club: Club = gs.clubs.values()[0]
	var sorted_squad := PlayerManager.sorted_squad(gs, club, "overall")
	for i in 6:
		var p: Player = sorted_squad[i]
		p.injury_days = 10
		p.injury_desc = "Test"
	var lineup := LineupManager.pick_lineup(gs, club)
	var clean := true
	for pid in lineup["xi"]:
		var p: Player = gs.players[str(pid)]
		if not p.is_available():
			clean = false
	_check("Sélection : joueur blessé non sélectionnable", clean and lineup["xi"].size() == 11)


func _test_finance() -> void:
	var gs := _make_world()
	_make_career(gs)
	var club := gs.manager_club()
	var before_treasury := club.treasury
	CompetitionManager.play_round(gs)
	var after_treasury := club.treasury
	var entries := club.finance_history
	_check("Finances : trésorerie recalculée après la journée", after_treasury != before_treasury)
	_check("Finances : écritures enregistrées", entries.size() >= 1)
	var attendance_ok := true
	for e in entries:
		if str(e["detail"]).begins_with("Recettes"):
			var parts: PackedStringArray = str(e["detail"]).split(" : ")
			var count := int(parts[1].split(" ")[0])
			if count <= 0 or count > club.stadium_capacity:
				attendance_ok = false
	_check("Finances : affluence dans la capacité du stade", attendance_ok)
	_check("Finances : salaires hebdomadaires déduits", (func():
		for e in club.finance_history:
			if str(e["detail"]).contains("salaires") and int(e["expenses"]) > 0:
				return true
		return false).call())


func _test_difficulty_effects() -> void:
	var gs1 := _make_world(99)
	var gs2 := _make_world(99)
	var club1: Club = gs1.clubs.values()[0]
	var club2: Club = gs2.clubs.values()[0]
	CareerManager.create_career(gs1, {"manager_name": "A", "nationality": "Valdoria",
		"age": 40, "difficulty": "debutant", "club_id": str(club1.id)})
	CareerManager.create_career(gs2, {"manager_name": "B", "nationality": "Valdoria",
		"age": 40, "difficulty": "expert", "club_id": str(club2.id)})
	_check("Difficulté : budgets différents", gs1.manager_club().transfer_budget > gs2.manager_club().transfer_budget)
	_check("Difficulté : objectifs différents", gs1.manager_club().expectation >= gs2.manager_club().expectation)


func _test_save_roundtrip() -> void:
	var gs := _make_world(555)
	_make_career(gs)
	for i in 3:
		CompetitionManager.play_round(gs)
	var club := gs.manager_club()
	var probe: Player = gs.players[str(club.squad[0])]
	var stats_before := {
		"matches": int(probe.season_stats["matches"]),
		"minutes": int(probe.season_stats["minutes"]),
		"goals": int(probe.season_stats["goals"]),
	}
	var pts_before := int(gs.leagues[club.league_id].table[club.id]["pts"])
	var treasury_before := club.treasury
	var res := SaveManager.save_game(gs, "test_slot")
	_check("Sauvegarde : écriture vérifiée", bool(res["ok"]), str(res.get("error", "")))

	for i in 2:
		CompetitionManager.play_round(gs)
	var load_res := SaveManager.load_game("test_slot")
	_check("Sauvegarde : relecture réussie", bool(load_res["ok"]), str(load_res.get("error", "")))
	if not bool(load_res["ok"]):
		return
	var gs2: GameState = load_res["gs"]
	var probe2: Player = gs2.players[str(probe.id)]
	_check("Sauvegarde : statistiques du joueur préservées",
		int(probe2.season_stats["matches"]) == stats_before["matches"]
		and int(probe2.season_stats["minutes"]) == stats_before["minutes"]
		and int(probe2.season_stats["goals"]) == stats_before["goals"])
	_check("Sauvegarde : classement préservé",
		int(gs2.leagues[club.league_id].table[club.id]["pts"]) == pts_before)
	_check("Sauvegarde : trésorerie préservée", gs2.manager_club().treasury == treasury_before)


func _test_save_integrity() -> void:
	var gs := _make_world(556)
	_make_career(gs)
	SaveManager.save_game(gs, "integrity")
	SaveManager.save_game(gs, "integrity")
	var path := SaveManager._slot_path("integrity", "save")
	var content := FileAccess.get_file_as_string(path)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(content.substr(0, content.length() / 2))
	f.close()
	var res := SaveManager.load_game("integrity")
	_check("Intégrité : fichier corrompu détecté", not bool(res["ok"]) or bool(res.get("recovered_from_backup", false)))
	var res2 := SaveManager.load_game("integrity")
	_check("Intégrité : secours .bak fonctionnel", bool(res2["ok"]) and bool(res2.get("recovered_from_backup", false)), str(res2.get("error", "")))


func _test_full_season() -> void:
	var gs := _make_world(2024)
	_make_career(gs, "expert")
	var club := gs.manager_club()
	var d1: League = gs.leagues[club.league_id]
	var guard := 0
	while gs.season == 2026 and guard < 60:
		CompetitionManager.play_round(gs)
		guard += 1
	_check("Saison : terminée en 26 journées", gs.season == 2027 and guard == 26)
	_check("Saison : historique créé", gs.history.size() == 1 and int(gs.history[0]["season"]) == 2026)
	_check("Saison : champion enregistré", not gs.history[0]["champions"].is_empty())
	_check("Saison : nouveau calendrier de 26 journées", d1.fixtures.size() == 26 and d1.current_round == 0)
	_check("Saison : effectifs valides après développement", (func():
		for cid in gs.clubs:
			var size: int = gs.clubs[cid].squad.size()
			if size < 16 or size > 26:
				return false
		return true).call())
	_check("Saison : stats de saison remises à zéro", (func():
		for cid in gs.clubs:
			for pid in gs.clubs[cid].squad:
				var p: Player = gs.players[str(pid)]
				if int(p.season_stats["matches"]) > 0:
					return false
		return true).call())
	_check("Saison : statistiques de carrière conservées", (func():
		for cid in gs.clubs:
			for pid in gs.clubs[cid].squad:
				var p: Player = gs.players[str(pid)]
				if int(p.career_stats["matches"]) > 0:
					return true
		return false).call())
	for i in 3:
		CompetitionManager.play_round(gs)
	_check("Saison : la saison suivante démarre correctement", gs.week == 4)


func _test_development() -> void:
	var gs := _make_world(808)
	var club: Club = gs.clubs.values()[0]
	var young: Player = null
	for pid in club.squad:
		var p: Player = gs.players[str(pid)]
		if p.age(gs.season) <= 19 and p.potential - p.overall() >= 8:
			young = p
			break
	if young == null:
		for pid in club.squad:
			var p: Player = gs.players[str(pid)]
			if p.age(gs.season) <= 21:
				young = p
				break
	var before_overall := 0
	if young != null:
		young.season_stats["minutes"] = 2200
		before_overall = young.overall()
	DevelopmentManager.end_of_season(gs)
	_check("Développement : effectifs valides", (func():
		for cid in gs.clubs:
			var size: int = gs.clubs[cid].squad.size()
			if size < 16 or size > 26:
				return false
		return true).call())
	_check("Développement : jeunes intégrés", (func():
		for cid in gs.clubs:
			for pid in gs.clubs[cid].squad:
				if gs.players[str(pid)].age(gs.season) <= 18:
					return true
		return false).call())
	if young != null:
		_check("Développement : jeune suivi ne régresse pas artificiellement",
			young.overall() >= before_overall or young.retired)
	var has_youth := false
	for pid in gs.players:
		var p: Player = gs.players[pid]
		if not p.retired and p.age(gs.season) <= 17:
			has_youth = true
	_check("Développement : nouvelle génération créée", has_youth)


func _prepare_ui_test() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		ui_load_failed = true
		return
	ui_node = packed.instantiate()
	root.add_child(ui_node)


func _run_ui_test() -> void:
	if ui_load_failed or ui_node == null:
		_check("Interface : scène principale chargeable", false, "main.tscn introuvable")
		return
	_check("Interface : menu principal construit", ui_node.current_screen == "menu")
	if ui_node.gs == null or ui_node.gs.clubs.is_empty():
		_check("Interface : monde généré au démarrage", false)
		return
	var res = ui_node._start_career({
		"manager_name": "UI Test", "nationality": "Valdoria", "age": 42,
		"difficulty": "normal", "club_id": str(ui_node.gs.clubs.values()[0].id),
	}, 4242)
	_check("Interface : carrière créée depuis l'UI", bool(res["ok"]))
	ui_node._show_hub()
	_check("Interface : hub de gestion construit", ui_node.current_screen == "hub")
	ui_node.queue_free()
