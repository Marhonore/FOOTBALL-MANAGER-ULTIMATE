class_name CompetitionManager
extends RefCounted

## Compétitions : calendrier aller-retour (méthode du cercle), classements,
## montées/descentes, fin de saison.

const PROMOTION_SLOTS := 2
const RELEGATION_SLOTS := 2
## Semaines de coupes nationales (aucun match de championnat ces semaines-là).
const CUP_WEEKS := [8, 16, 24, 32]


static func build_fixtures(gs: GameState, league: League) -> void:
	var teams := gs.rng_shuffle(league.club_ids.duplicate())
	var n := teams.size()
	if n % 2 != 0:
		push_error("Nombre de clubs impair dans %s" % league.name)
		return
	var arr := teams.duplicate()
	var first_half: Array = []
	for r in n - 1:
		var pairs: Array = []
		for i in n / 2:
			var home = arr[i]
			var away = arr[n - 1 - i]
			if r % 2 == 1:
				var tmp = home
				home = away
				away = tmp
			pairs.append({"home": str(home), "away": str(away), "played": false, "hg": 0, "ag": 0})
		first_half.append(pairs)
		var last = arr.pop_back()
		arr.insert(1, last)
	var second_half: Array = []
	for pairs in first_half:
		var rev: Array = []
		for f in pairs:
			rev.append({"home": f["away"], "away": f["home"], "played": false, "hg": 0, "ag": 0})
		second_half.append(rev)
	league.fixtures = first_half + second_half
	league.current_round = 0


## Simule une semaine. Si defer_manager est vrai, le match du manager n'est
## pas joué : il est stocké dans gs.live_match pour être dirigé en direct,
## puis validé avec complete_live_round().
static func play_round(gs: GameState, defer_manager := false) -> Dictionary:
	var results := {"matches": [], "season_ended": false}
	var manager_club_id := str(gs.career.get("club_id", ""))
	if gs.week in CUP_WEEKS:
		results["cup_matches"] = CupManager.play_week(gs)
		for cm in results["cup_matches"]:
			if str(cm["home_id"]) == manager_club_id or str(cm["away_id"]) == manager_club_id:
				results["manager_match"] = cm["result"]
		_end_of_week(gs, results)
		return results

	var deferred_fixture = null
	var deferred_league: League = null
	for lid in gs.leagues:
		var league: League = gs.leagues[lid]
		if league.current_round >= league.fixtures.size():
			continue
		var round_fixtures: Array = league.fixtures[league.current_round]
		for fixture in round_fixtures:
			if bool(fixture.get("played", false)):
				continue
			var home: Club = gs.clubs.get(str(fixture["home"]))
			var away: Club = gs.clubs.get(str(fixture["away"]))
			if home == null or away == null:
				continue
			if defer_manager and deferred_fixture == null and (home.id == manager_club_id or away.id == manager_club_id):
				deferred_fixture = fixture
				deferred_league = league
				continue
			_play_fixture(gs, league, fixture, results)
		league.current_round += 1
	if deferred_fixture != null:
		gs.live_match = {
			"home_id": str(deferred_fixture["home"]), "away_id": str(deferred_fixture["away"]),
			"league_id": str(deferred_league.id),
		}
		results["live"] = true
	else:
		_end_of_week(gs, results)
	return results


static func _play_fixture(gs: GameState, league: League, fixture: Dictionary, results: Dictionary) -> void:
	var home: Club = gs.clubs.get(str(fixture["home"]))
	var away: Club = gs.clubs.get(str(fixture["away"]))
	if home == null or away == null:
		return
	var result := MatchEngine.simulate(gs, home, away, league.name)
	_apply_result(gs, league, fixture, result, results)


static func _apply_result(gs: GameState, league: League, fixture: Dictionary, result: Dictionary, results: Dictionary) -> void:
	var home: Club = gs.clubs.get(str(result["home_id"]))
	var away: Club = gs.clubs.get(str(result["away_id"]))
	fixture["played"] = true
	fixture["hg"] = int(result["hg"])
	fixture["ag"] = int(result["ag"])
	league.apply_result(str(result["home_id"]), str(result["away_id"]), int(result["hg"]), int(result["ag"]))
	FinanceManager.process_matchday(gs, home, true, result)
	FinanceManager.process_matchday(gs, away, false, result)
	_update_form(home, result, true)
	_update_form(away, result, false)
	var manager_club_id := str(gs.career.get("club_id", ""))
	if home != null and (home.id == manager_club_id or away.id == manager_club_id):
		results["manager_match"] = result
	results["matches"].append({
		"league": league.name, "home": home.name, "away": away.name,
		"hg": int(result["hg"]), "ag": int(result["ag"]),
	})


## Valide le match dirigé en direct (résultat produit par l'UI via
## MatchEngine.finalize), puis termine la semaine comme un tour classique.
static func complete_live_round(gs: GameState, result: Dictionary) -> Dictionary:
	var results := {"matches": [], "season_ended": false}
	var league: League = gs.leagues.get(str(gs.live_match.get("league_id", "")))
	if league != null:
		var fixture = null
		for round_fixtures in league.fixtures:
			for f in round_fixtures:
				if not bool(f.get("played", false)) and str(f["home"]) == str(result["home_id"]) and str(f["away"]) == str(result["away_id"]):
					fixture = f
					break
			if fixture != null:
				break
		if fixture != null:
			_apply_result(gs, league, fixture, result, results)
			results["manager_match"] = result
	gs.live_match = {}
	_end_of_week(gs, results)
	return results


static func _end_of_week(gs: GameState, results: Dictionary) -> void:
	gs.week += 1
	BoardManager.weekly_review(gs)
	if _all_leagues_finished(gs) and CupManager.all_finished(gs):
		finish_season(gs)
		results["season_ended"] = true


static func _update_form(club: Club, result: Dictionary, is_home: bool) -> void:
	var hg := int(result["hg"]) if is_home else int(result["ag"])
	var ag := int(result["ag"]) if is_home else int(result["hg"])
	var outcome := "N"
	if hg > ag:
		outcome = "V"
	elif hg < ag:
		outcome = "D"
	club.form.append(outcome)
	if club.form.size() > 5:
		club.form.pop_front()


static func _all_leagues_finished(gs: GameState) -> bool:
	for lid in gs.leagues:
		var league: League = gs.leagues[lid]
		if league.current_round < league.fixtures.size():
			return false
	return true


static func finish_season(gs: GameState) -> void:
	var season_summary := {"season": gs.season, "champions": {}, "top_scorers": {}}
	for lid in gs.leagues:
		var league: League = gs.leagues[lid]
		var rows := league.sorted_table()
		if rows.is_empty():
			continue
		var champion: Club = gs.clubs.get(str(rows[0]["club_id"]))
		if champion != null:
			champion.trophies.append("%s %d/%d" % [league.name, gs.season, gs.season + 1])
			season_summary["champions"][lid] = {"club": champion.name, "pts": int(rows[0]["pts"])}
			gs.add_news("%s remporte %s %d/%d !" % [champion.name, league.name, gs.season, gs.season + 1])
		var top_scorer := PlayerManager.top_scorer(gs, league)
		if top_scorer != null:
			season_summary["top_scorers"][lid] = {
				"player": top_scorer.full_name(), "goals": int(top_scorer.season_stats["goals"]),
			}
			gs.add_news("%s meilleur buteur de %s avec %d buts." % [top_scorer.full_name(), league.name, int(top_scorer.season_stats["goals"])])
		PlayerManager.archive_season(gs, league)
	season_summary["international_champion"] = NationalManager.play_tournament(gs)
	gs.history.append(season_summary)
	_apply_promotions_relegations(gs)
	DevelopmentManager.end_of_season(gs)
	NationalManager.build_squads(gs)
	for lid in gs.leagues:
		var league: League = gs.leagues[lid]
		league.init_table()
		build_fixtures(gs, league)
	FinanceManager.season_reset(gs)
	gs.incoming_offers = []
	CupManager.create_cups(gs)
	gs.live_match = {}
	gs.season += 1
	gs.week = 1
	gs.add_news("Nouvelle saison %s : les calendriers sont tirés." % gs.season_label())


static func _apply_promotions_relegations(gs: GameState) -> void:
	for nation_id in NameGenerator.nationality_ids():
		if nation_id == "international":
			continue
		var country := NameGenerator.nationality_label(nation_id)
		var d1 := _find_league(gs, country, 1)
		var d2 := _find_league(gs, country, 2)
		if d1 == null or d2 == null:
			continue
		var rows1 := d1.sorted_table()
		var rows2 := d2.sorted_table()
		if rows1.size() <= RELEGATION_SLOTS or rows2.size() <= PROMOTION_SLOTS:
			continue
		var relegated: Array = []
		for i in RELEGATION_SLOTS:
			relegated.append(str(rows1[rows1.size() - 1 - i]["club_id"]))
		var promoted: Array = []
		for i in PROMOTION_SLOTS:
			promoted.append(str(rows2[i]["club_id"]))
		for cid in relegated:
			var c: Club = gs.clubs[cid]
			d1.club_ids.erase(cid)
			d2.club_ids.append(cid)
			c.league_id = d2.id
			gs.add_news("%s est relégué en %s." % [c.name, d2.name])
		for cid in promoted:
			var c: Club = gs.clubs[cid]
			d2.club_ids.erase(cid)
			d1.club_ids.append(cid)
			c.league_id = d1.id
			gs.add_news("%s est promu en %s !" % [c.name, d1.name])


static func _find_league(gs: GameState, country: String, tier: int) -> League:
	for lid in gs.leagues:
		var l: League = gs.leagues[lid]
		if l.country == country and l.tier == tier:
			return l
	return null


static func league_of_club(gs: GameState, club: Club) -> League:
	return gs.leagues.get(club.league_id)
