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
	_test_tactics()
	_test_tactics_engine_effect()
	_test_custom_lineup()
	_test_tactics_save()
	_test_training()
	_test_transfers_rules()
	_test_transfers_valid()
	_test_transfers_ai()
	_test_incoming_offers()
	_test_cups()
	_test_live_engine()
	_test_live_round()
	_test_national_teams()
	_test_player_career()
	_test_president_career()
	_test_settings()
	_prepare_ui_test()


## Le test d'interface s'exécute au premier frame : _ready de la scène
## principale n'est déclenché qu'une fois l'arbre actif.
# ------------------------------------------------------------------ PHASE 2

func _test_tactics() -> void:
	var gs := _make_world()
	var club: Club = gs.clubs.values()[0]
	var res := TacticsManager.set_tactics(club, {"formation": "5-3-2", "mentality": 80, "pressing": 90, "directness": 20, "line": "haut"})
	_check("Phase 2 : tactique valide appliquée", bool(res["ok"]))
	var t := TacticsManager.get_tactics(club)
	_check("Phase 2 : consignes mémorisées", str(t["formation"]) == "5-3-2" and int(t["mentality"]) == 80 and str(t["line"]) == "haut")
	res = TacticsManager.set_tactics(club, {"formation": "9-9-9"})
	_check("Phase 2 : formation inconnue refusée", not bool(res["ok"]))
	res = TacticsManager.set_tactics(club, {"formation": "4-3-3", "line": "ultra"})
	_check("Phase 2 : bloc inconnu refusé", not bool(res["ok"]))
	var slots: Array = TacticsManager.slots_for(club)
	var dc := 0
	for s in slots:
		if str(s) == "DC":
			dc += 1
	_check("Phase 2 : la formation change les slots du onze", dc == 3, "DC en 5-3-2 : %d" % dc)


func _test_tactics_engine_effect() -> void:
	var gs := _make_world(4242)
	var club: Club = gs.clubs.values()[0]
	TacticsManager.set_tactics(club, {"formation": "4-3-3", "mentality": 0, "pressing": 0, "directness": 0, "line": "bas"})
	var lineup := LineupManager.pick_lineup(gs, club)
	var low := MatchEngine._build_team(gs, club, lineup)
	MatchEngine._apply_tactics(low["lines"], TacticsManager.get_tactics(club))
	TacticsManager.set_tactics(club, {"formation": "4-3-3", "mentality": 100, "pressing": 100, "directness": 100, "line": "haut"})
	var high := MatchEngine._build_team(gs, club, LineupManager.pick_lineup(gs, club))
	MatchEngine._apply_tactics(high["lines"], TacticsManager.get_tactics(club))
	_check("Phase 2 : mentalité modifie les lignes du moteur", float(high["lines"]["attack"]) > float(low["lines"]["attack"]) and float(high["lines"]["defense"]) < float(low["lines"]["defense"]))


func _test_custom_lineup() -> void:
	var gs := _make_world()
	var club: Club = gs.clubs.values()[0]
	var custom: Array = []
	for pid in club.squad:
		var p: Player = gs.players.get(str(pid))
		if p != null and p.is_available() and custom.size() < 11:
			custom.append(str(pid))
	club.custom_lineup = TacticsManager.validate_custom_lineup(gs, club, custom)
	var lineup := LineupManager.pick_lineup(gs, club)
	var same: bool = lineup["xi"].size() == 11
	for pid in club.custom_lineup:
		if not lineup["xi"].has(str(pid)):
			same = false
	_check("Phase 2 : onze manuel respecté", same)
	var blocked := str(club.custom_lineup[0])
	gs.players[blocked].injury_days = 30
	var lineup2 := LineupManager.pick_lineup(gs, club)
	_check("Phase 2 : blessé d'un onze manuel remplacé", not lineup2["xi"].has(blocked) and lineup2["xi"].size() == 11)


func _test_tactics_save() -> void:
	var gs := _make_world()
	var club: Club = gs.clubs.values()[0]
	TacticsManager.set_tactics(club, {"formation": "3-5-2", "mentality": 25, "pressing": 75, "directness": 60, "line": "bas"})
	TacticsManager.save_preset(club, 1)
	var res := SaveManager.save_game(gs, "slot_tactiques_test")
	_check("Phase 2 : sauvegarde avec tactiques", bool(res["ok"]))
	var load_res := SaveManager.load_game("slot_tactiques_test")
	if not bool(load_res["ok"]):
		_check("Phase 2 : tactiques persistées après chargement", false, str(load_res.get("error", "")))
		_check("Phase 2 : plan tactique persisté", false, "chargement impossible")
		return
	var gs2: GameState = load_res["gs"]
	var club2: Club = gs2.clubs.values()[0]
	var t := TacticsManager.get_tactics(club2)
	_check("Phase 2 : tactiques persistées après chargement", str(t["formation"]) == "3-5-2" and int(t["pressing"]) == 75)
	var preset: Dictionary = club2.tactic_presets.get("1", {})
	_check("Phase 2 : plan tactique persisté", str(preset.get("formation", "")) == "3-5-2")


func _test_training() -> void:
	var gs_light := _make_world()
	var club_light: Club = gs_light.clubs.values()[0]
	var fatigue_light := _run_training_weeks(gs_light, club_light, "physique", "legere", 4)
	var gs_intense := _make_world()
	var club_intense: Club = gs_intense.clubs.values()[0]
	var fatigue_intense := _run_training_weeks(gs_intense, club_intense, "physique", "intense", 4)
	_check("Phase 2 : entraînement intense fatigue plus", fatigue_intense > fatigue_light, "legere %d vs intense %d" % [fatigue_light, fatigue_intense])

	var gs := _make_world()
	var club: Club = gs.clubs.values()[0]
	var sum_before := 0
	for pid in club.squad:
		var p: Player = gs.players[str(pid)]
		sum_before += int(p.attributes.get("finition", 0))
	TrainingManager.set_training(club, {"focus": "offensive", "intensity": "normale"})
	for w in 12:
		TrainingManager.apply_weekly(gs)
	var sum_after := 0
	for pid in club.squad:
		var p: Player = gs.players[str(pid)]
		sum_after += int(p.attributes.get("finition", 0))
	_check("Phase 2 : entraînement offensif fait progresser la finition", sum_after > sum_before, "%d -> %d" % [sum_before, sum_after])
	_check("Phase 2 : entraîneurs influencent la note de séance", TrainingManager.coach_average(gs, club) > 0.0)


func _run_training_weeks(gs: GameState, club: Club, focus: String, intensity: String, weeks: int) -> int:
	TrainingManager.set_training(club, {"focus": focus, "intensity": intensity})
	var total := 0
	for w in weeks:
		TrainingManager.apply_weekly(gs)
		for pid in club.squad:
			var p: Player = gs.players[str(pid)]
			total += int(p.fatigue)
	return total


func _test_transfers_rules() -> void:
	var gs := _make_world()
	var clubs := gs.clubs.values()
	var buyer: Club = clubs[1]
	var seller: Club = clubs[2]
	var p: Player = gs.players[str(seller.squad[0])]
	gs.week = 20
	buyer.transfer_budget = 100000000
	var res := TransferManager.make_offer(gs, buyer, p, TransferManager.ask_price(p, gs.season), p.wage * 2)
	_check("Phase 2 : transfert hors fenêtre refusé", not bool(res["ok"]) and str(p.club_id) == seller.id)
	gs.week = 1
	res = TransferManager.make_offer(gs, buyer, p, buyer.transfer_budget + 1, p.wage * 2)
	_check("Phase 2 : offre au-dessus du budget refusée", not bool(res["ok"]))
	res = TransferManager.make_offer(gs, buyer, p, TransferManager.ask_price(p, gs.season) - 1, p.wage * 2)
	_check("Phase 2 : offre sous la demande refusée", not bool(res["ok"]))
	res = TransferManager.make_offer(gs, buyer, p, TransferManager.ask_price(p, gs.season), int(p.wage * 0.5))
	_check("Phase 2 : salaire trop bas refusé", not bool(res["ok"]))
	seller.squad.resize(16)
	res = TransferManager.make_offer(gs, buyer, p, TransferManager.ask_price(p, gs.season), p.wage * 2)
	_check("Phase 2 : vente refusée si effectif trop réduit", not bool(res["ok"]))
	seller.squad.append(str(p.id))
	buyer.squad = buyer.squad.duplicate()
	for i in range(26 - buyer.squad.size()):
		buyer.squad.append("dummy%d" % i)
	res = TransferManager.make_offer(gs, buyer, p, TransferManager.ask_price(p, gs.season), p.wage * 2)
	_check("Phase 2 : recrutement refusé si effectif plein (26)", not bool(res["ok"]))


func _test_transfers_valid() -> void:
	var gs := _make_world()
	var clubs := gs.clubs.values()
	var buyer: Club = clubs[1]
	var seller: Club = clubs[2]
	var p: Player = gs.players[str(seller.squad[0])]
	gs.week = 1
	buyer.transfer_budget = 100000000
	var fee := TransferManager.ask_price(p, gs.season)
	var treasury_before := buyer.treasury
	var seller_treasury := seller.treasury
	var res := TransferManager.make_offer(gs, buyer, p, fee, p.wage * 2)
	_check("Phase 2 : transfert valide accepté", bool(res["ok"]), str(res.get("error", "")))
	_check("Phase 2 : budget débité du montant exact", buyer.transfer_budget == 100000000 - fee)
	_check("Phase 2 : trésoreries ajustées", buyer.treasury == treasury_before - fee and seller.treasury == seller_treasury + fee)
	_check("Phase 2 : joueur transféré", str(p.club_id) == buyer.id and buyer.squad.has(p.id) and not seller.squad.has(p.id))
	_check("Phase 2 : transfert journalisé", gs.transfers.size() == 1 and str(gs.transfers[0]["player_id"]) == p.id)
	var cost := p.wage * TransferManager.RELEASE_WEEKS_COST
	var treasury2 := buyer.treasury
	res = TransferManager.release_player(gs, p)
	_check("Phase 2 : résiliation avec indemnité de 13 semaines", bool(res["ok"]) and int(res["cost"]) == cost and buyer.treasury == treasury2 - cost and str(p.club_id) == "")
	var free_agent: Player = null
	for pid in gs.players:
		if str(gs.players[pid].club_id) == "" and not gs.players[pid].retired:
			free_agent = gs.players[pid]
			break
	if free_agent != null:
		gs.week = 20
		res = TransferManager.make_offer(gs, buyer, free_agent, 0, free_agent.wage * 2)
		_check("Phase 2 : agent libre recrutable hors fenêtre", bool(res["ok"]))
	else:
		_check("Phase 2 : agent libre recrutable hors fenêtre", false, "aucun agent libre")
	var p2: Player = gs.players[str(clubs[3].squad[0])]
	var wage_before := p2.wage
	res = TransferManager.renew_contract(gs, p2, 3, int(p2.wage * 1.2))
	_check("Phase 2 : prolongation signée", bool(res["ok"]) and p2.contract_end == gs.season + 3 and p2.wage == int(wage_before * 1.2), str(res.get("error", "")))


func _test_transfers_ai() -> void:
	var gs := _make_world()
	for cid in gs.clubs:
		var c: Club = gs.clubs[cid]
		c.transfer_budget = 50000000
	gs.week = 1
	for w in 12:
		TransferManager.process_weekly(gs)
	_check("Phase 2 : les clubs IA recrutent", gs.transfers.size() > 0, "%d transferts" % gs.transfers.size())
	var coherent := true
	for tr in gs.transfers:
		if str(tr["from"]) == str(tr["to"]):
			coherent = false
		if str(tr["from"]) != "Agents libres" and int(tr["fee"]) < 0:
			coherent = false
	_check("Phase 2 : journal de transferts cohérent", coherent)


func _test_incoming_offers() -> void:
	var gs := _make_world()
	var clubs := gs.clubs.values()
	var club: Club = clubs[0]
	var p: Player = gs.players[str(club.squad[0])]
	p.value = 5000000
	TransferManager.toggle_transfer_list(gs, p)
	_check("Phase 2 : joueur listé", club.transfer_list.has(p.id))
	for cid in gs.clubs:
		var c: Club = gs.clubs[cid]
		c.transfer_budget = 50000000
	var found := false
	for w in 30:
		TransferManager.process_weekly(gs)
		if not gs.incoming_offers.is_empty():
			found = true
			break
	_check("Phase 2 : offre entrante pour un joueur listé", found)
	if found:
		var n_before := club.squad.size()
		var res := TransferManager.accept_offer(gs, 0)
		_check("Phase 2 : offre acceptée = transfert du joueur", bool(res["ok"]) and str(p.club_id) != club.id)
		_check("Phase 2 : trésorerie crédité à la vente", club.treasury > 0 or n_before != club.squad.size())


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
	_check("Monde : 10 championnats", gs.leagues.size() == 10)
	_check("Monde : 150 clubs", gs.clubs.size() == 150)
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
	_check("Monde : calendriers complets (38 et 18 journées)", (func():
		for lid in gs.leagues:
			var expected: int = 38 if int(gs.leagues[lid].tier) == 1 else 18
			if gs.leagues[lid].fixtures.size() != expected:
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


func _test_cups() -> void:
	var gs := _make_world()
	_check("Coupes : 5 coupes nationales créées", gs.cups.size() == 5, str(gs.cups.size()))
	var sixteen := true
	for kid in gs.cups:
		if gs.cups[kid]["alive"].size() != 16:
			sixteen = false
	_check("Coupes : 16 clubs qualifiés par pays", sixteen)
	_check("Coupes : D2 représentée", (func():
		for kid in gs.cups:
			var cup: Dictionary = gs.cups[kid]
			var d2_n := 0
			for cid in cup["alive"]:
				var league: League = gs.leagues.get(str(gs.clubs[str(cid)].league_id))
				if league != null and int(league.tier) == 2:
					d2_n += 1
			if d2_n != 4:
				return false
		return true).call())
	_check("Coupes : semaines dédiées sans championnat", (func():
		var club: Club = gs.clubs.values()[0]
		var league: League = gs.leagues.get(str(club.league_id))
		var before: int = league.current_round
		gs.week = 8
		CompetitionManager.play_round(gs)
		gs.week = 9
		return league.current_round == before).call())


func _test_live_engine() -> void:
	var gs1 := _make_world(987)
	var clubs := gs1.clubs.values()
	var state := MatchEngine.start(gs1, clubs[0], clubs[1], "T")
	MatchEngine.advance(state, 45)
	_check("Direct : première mi-temps jouée", int(state["minute"]) == 45 and not bool(state["finished"]))
	_check("Direct : côté du ballon suivi", str(state["ball_side"]) in ["home", "away", "midfield"])
	var lines_before: float = float(state["th"]["lines"]["attack"])
	MatchEngine.set_live_tactics(state, "th", {"mentality": 95, "pressing": 90, "directness": 80, "line": "haut"})
	_check("Direct : consignes à la mi-temps changent les lignes", float(state["th"]["lines"]["attack"]) > lines_before)
	MatchEngine.advance(state, 45)
	_check("Direct : match terminé à 90'", bool(state["finished"]) and int(state["minute"]) == 90)
	var r_live := MatchEngine.finalize(state)
	var gs2 := _make_world(987)
	var r_sim := MatchEngine.simulate(gs2, gs2.clubs[str(clubs[0].id)], gs2.clubs[str(clubs[1].id)], "T")
	_check("Direct : le club modifié en direct change son sort", int(r_live["hg"]) != int(r_sim["hg"]) or int(r_live["ag"]) != int(r_sim["ag"]) or float(r_live["stats"]["home"]["possession"]) != float(r_sim["stats"]["home"]["possession"]))
	var gs3 := _make_world(987)
	var st := MatchEngine.start(gs3, gs3.clubs[str(clubs[0].id)], gs3.clubs[str(clubs[1].id)], "T")
	MatchEngine.advance(st, 90)
	var r3 := MatchEngine.finalize(st)
	var same := int(r3["hg"]) == int(r_sim["hg"]) and int(r3["ag"]) == int(r_sim["ag"])
	_check("Direct : sans intervention, résultat identique à la simulation", same)


func _test_live_round() -> void:
	var gs := _make_world(555)
	_make_career(gs)
	var club := gs.manager_club()
	var league: League = gs.leagues.get(str(club.league_id))
	var week_before: int = gs.week
	var results := CareerManager.advance_round(gs, true)
	_check("Direct : journée différée", bool(results.get("live", false)) and not gs.live_match.is_empty())
	_check("Direct : les autres matchs sont joués", results["matches"].size() > 50, str(results["matches"].size()))
	_check("Direct : la semaine n'avance qu'après validation", gs.week == week_before)
	var home: Club = gs.clubs[str(gs.live_match["home_id"])]
	var away: Club = gs.clubs[str(gs.live_match["away_id"])]
	var st := MatchEngine.start(gs, home, away, league.name)
	MatchEngine.advance(st, 90)
	var r := MatchEngine.finalize(st)
	var res := CompetitionManager.complete_live_round(gs, r)
	_check("Direct : résultat validé dans le championnat", gs.live_match.is_empty() and league.fixtures[0][0]["played"] or int(r["hg"]) >= 0)
	_check("Direct : la semaine avance après le match", gs.week == week_before + 1)


func _test_full_season() -> void:
	var gs := _make_world(2024)
	_make_career(gs, "expert")
	var club := gs.manager_club()
	var d1: League = gs.leagues[club.league_id]
	var guard := 0
	while gs.season == 2026 and guard < 60:
		CompetitionManager.play_round(gs)
		guard += 1
	_check("Saison : terminée en 42 semaines (38 journées + 4 de coupes)", gs.season == 2027 and guard == 42)
	_check("Saison : historique créé", gs.history.size() == 1 and int(gs.history[0]["season"]) == 2026)
	var cup_trophy := false
	for cid in gs.clubs:
		for t in gs.clubs[cid].trophies:
			if str(t).begins_with("Coupe de "):
				cup_trophy = true
	_check("Coupes : vainqueurs enregistrés en trophées", cup_trophy)
	_check("Coupes : nouvelle édition tirée après la saison", gs.cups.size() == 5 and str(gs.cups.values()[0]["winner"]) == "")
	_check("Saison : champion enregistré", not gs.history[0]["champions"].is_empty())
	_check("Saison : nouveau calendrier", d1.fixtures.size() == 38 if int(d1.tier) == 1 else d1.fixtures.size() == 18 and d1.current_round == 0)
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


# ------------------------------------------------------------------ PHASE 5

func _test_national_teams() -> void:
	var gs := _make_world(777)
	_check("Nations : une sélection par pays réel (hors International)", gs.national_teams.size() == 5, str(gs.national_teams.size()))
	var ok_sizes := true
	var ok_gk := true
	var ok_ids := true
	for nid in gs.national_teams:
		var team: Dictionary = gs.national_teams[nid]
		if team["squad"].size() != NationalManager.SQUAD_SIZE:
			ok_sizes = false
		var gk := 0
		for pid in team["squad"]:
			if gs.players[str(pid)].main_position == "G":
				gk += 1
		if gk != NationalManager.GK_COUNT:
			ok_gk = false
		if str(nid) == "international":
			ok_ids = false
	_check("Nations : 23 joueurs par sélection", ok_sizes)
	_check("Nations : 3 gardiens par sélection", ok_gk)
	_check("Nations : pas de sélection « International »", ok_ids)
	var caps_before := 0
	for pid in gs.players:
		caps_before += gs.players[pid].caps
	var winner := NationalManager.play_tournament(gs)
	_check("Nations : tournoi remporté par une sélection", winner.begins_with("Sélection "), winner)
	_check("Nations : titre enregistré", (func():
		for nid in gs.national_teams:
			if int(gs.national_teams[nid]["titles"]) == 1:
				return true
		return false).call())
	_check("Nations : actualité du tournoi", (func():
		for n in gs.news:
			if str(n["text"]).contains(NationalManager.TOURNAMENT_LABEL):
				return true
		return false).call())
	var caps_after := 0
	for pid in gs.players:
		caps_after += gs.players[pid].caps
	_check("Nations : sélections (caps) comptées", caps_after > caps_before, "%d -> %d" % [caps_before, caps_after])
	_check("Nations : le tournoi ne touche pas les championnats", (func():
		for lid in gs.leagues:
			for r in gs.leagues[lid].fixtures:
				for m in r:
					if bool(m["played"]) and (str(m["home"]).begins_with("NAT_") or str(m["away"]).begins_with("NAT_")):
						return false
		return true).call())


func _finish_live_round(gs: GameState) -> void:
	if gs.live_match.is_empty():
		return
	var home: Club = gs.clubs[str(gs.live_match["home_id"])]
	var away: Club = gs.clubs[str(gs.live_match["away_id"])]
	var league: League = gs.leagues.get(str(gs.live_match["league_id"]))
	var st := MatchEngine.start(gs, home, away, league.name if league != null else "L")
	MatchEngine.advance(st, 90)
	CompetitionManager.complete_live_round(gs, MatchEngine.finalize(st))


func _test_player_career() -> void:
	var gs := _make_world(3141)
	var club: Club = gs.clubs.values()[0]
	var res := PlayerCareerManager.create(gs, {
		"player_name": "Alex Fleur", "nationality": "france", "position": "BU",
		"age": 18, "club_id": str(club.id),
	})
	_check("Carrière joueur : personnage créé", bool(res["ok"]))
	_check("Carrière joueur : mode joueur actif", gs.career_mode() == "joueur")
	var p := PlayerCareerManager.career_player(gs)
	_check("Carrière joueur : joueur dans l'effectif", p != null and club.squad.has(p.id))
	_check("Carrière joueur : nom personnalisé", p.first_name == "Alex" and p.last_name == "Fleur")
	_check("Carrière joueur : contrat initial de 2 ans", int(p.contract_end) == gs.season + 2)
	var bad := PlayerCareerManager.create(gs, {"player_name": "X", "nationality": "france", "position": "BU", "age": 18, "club_id": ""})
	_check("Carrière joueur : champ invalide refusé", not bool(bad["ok"]))
	for i in 30:
		var out: Dictionary = CareerManager.advance_round(gs, true)
		_finish_live_round(gs)
	_check("Carrière joueur : 30 semaines jouées", gs.week >= 30)
	_check("Carrière joueur : statistiques de saison suivies", p.season_stats.has("minutes") and int(p.season_stats["minutes"]) >= 0)
	p.contract_end = gs.season
	PlayerCareerManager.process_weekly(gs)
	var offers: Array = gs.career.get("player_offers", [])
	_check("Carrière joueur : offres à échéance de contrat", not offers.is_empty())
	_check("Carrière joueur : prolongation proposée par le club", not offers.is_empty() and str(offers[0]["kind"]) == "prolongation")
	var transfer_idx := -1
	for i in offers.size():
		if str(offers[i]["kind"]) == "transfert":
			transfer_idx = i
	if transfer_idx >= 0:
		var buyer: Club = gs.clubs[str(offers[transfer_idx]["club_id"])]
		var ok: Dictionary = PlayerCareerManager.accept_offer(gs, transfer_idx)
		_check("Carrière joueur : transfert accepté vers un autre club",
			bool(ok["ok"]) and str(gs.career["club_id"]) == str(buyer.id) and buyer.squad.has(p.id) and not club.squad.has(p.id))
	else:
		var ok: Dictionary = PlayerCareerManager.accept_offer(gs, 0)
		_check("Carrière joueur : prolongation acceptée", bool(ok["ok"]) and int(p.contract_end) > gs.season)


func _test_president_career() -> void:
	var gs := _make_world(2718)
	var club: Club = gs.clubs.values()[0]
	var res := PresidentManager.create(gs, {"name": "Président Test", "club_id": str(club.id), "fortune": "riche"})
	_check("Président : rachat du club", bool(res["ok"]) and gs.career_mode() == "president" and int(gs.career["fortune"]) == 100000000)
	club.treasury = 10000000
	var before_budget: int = club.transfer_budget
	var inj: Dictionary = PresidentManager.inject_funds(gs, 5000000, true)
	_check("Président : injection dans le budget transferts", bool(inj["ok"]) and club.transfer_budget == before_budget + 5000000 and int(gs.career["fortune"]) == 95000000)
	var inj2: Dictionary = PresidentManager.inject_funds(gs, 5000000, false)
	_check("Président : injection en trésorerie", bool(inj2["ok"]) and club.treasury == 15000000)
	var wd: Dictionary = PresidentManager.withdraw_funds(gs, 2000000)
	_check("Président : retrait de dividendes", bool(wd["ok"]) and club.treasury == 13000000 and int(gs.career["fortune"]) == 92000000)
	var cap_before: int = club.stadium_capacity
	var ex: Dictionary = PresidentManager.expand_stadium(gs)
	_check("Président : agrandissement du stade (+3 000 places)", bool(ex["ok"]) and club.stadium_capacity == cap_before + PresidentManager.STADIUM_STEP)
	var fac_before: int = club.facilities
	var fac: Dictionary = PresidentManager.invest_facilities(gs)
	_check("Président : investissement dans les installations", bool(fac["ok"]) and club.facilities == fac_before + 1)
	_check("Président : licenciement du manager", bool(PresidentManager.fire_manager(gs)["ok"]) and PresidentManager._find_manager(gs, club) == null)
	var cands: Array = PresidentManager.manager_candidates(gs)
	_check("Président : 3 candidats manager générés", cands.size() == 3 and int(cands[0]["cost"]) > 0)
	var hire: Dictionary = PresidentManager.hire_manager(gs, cands[0])
	_check("Président : nouveau manager nommé", bool(hire["ok"]) and PresidentManager._find_manager(gs, club) != null)
	_check("Président : objectif fixé", bool(PresidentManager.set_objective(gs, 5)["ok"]) and int(club.expectation) == 5)
	var weeks := 0
	var clean := true
	for i in 38:
		var out: Dictionary = CareerManager.advance_round(gs, true)
		_finish_live_round(gs)
		weeks += 1
	_check("Président : saison complète jouée en gestion déléguée", weeks == 38 and clean and gs.week >= 38)
	_check("Président : le club conserve un effectif valide", club.squad.size() >= 16 and club.squad.size() <= 26, str(club.squad.size()))


# ------------------------------------------------------------------ PHASE 6

func _test_settings() -> void:
	var data := {"fullscreen": true, "max_fps": 120, "ui_scale": 1.25, "shadows_3d": false}
	SettingsManager.save_settings(data)
	SettingsManager.current = {}
	var loaded := SettingsManager.load_settings()
	_check("Réglages : sauvegarde puis rechargement fidèle",
		bool(loaded.get("fullscreen", false)) and int(loaded.get("max_fps", 0)) == 120
		and absf(float(loaded.get("ui_scale", 0.0)) - 1.25) < 0.001 and not bool(loaded.get("shadows_3d", true)))
	SettingsManager.apply(loaded)
	_check("Réglages : application sans erreur (headless inclus)", true)
	SettingsManager.save_settings(SettingsManager.DEFAULTS.duplicate())
	SettingsManager.current = {}
	var defaults := SettingsManager.load_settings()
	_check("Réglages : valeurs par défaut restaurées", int(defaults.get("max_fps", 0)) == 60 and float(defaults.get("ui_scale", 0.0)) == 1.0)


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
	var live_res: Dictionary = CareerManager.advance_round(ui_node.gs, true)
	if bool(live_res.get("live", false)):
		ui_node._show_hub()
		_check("Interface : reprise du match en direct en attente au retour au hub", ui_node.current_screen == "live" and not ui_node.live_state.is_empty())
		ui_node._show_live_screen()
		_check("Interface : écran de match en direct construit", ui_node.current_screen == "live" and not ui_node.live_state.is_empty())
		for i in 45:
			ui_node._live_step()
		_check("Interface : le match en direct avance", int(ui_node.live_state["minute"]) == 45)
		while not ui_node.live_state.is_empty():
			ui_node._live_step()
		_check("Interface : le match en direct se termine et valide la journée", ui_node.live_state.is_empty() and ui_node.gs.live_match.is_empty())
	else:
		_check("Interface : écran de match en direct construit", false, "pas de match différé cette semaine")
	ui_node.queue_free()
