class_name CupManager
extends RefCounted

## Coupes nationales à élimination directe : 16 clubs par pays (12 de D1,
## 4 de D2), tirage aléatoire à chaque tour, un match sur terrain du premier
## tiré, vainqueur sur tirs au but simulés en cas d'égalité.
## Jouées sur des semaines dédiées (voir CompetitionManager.CUP_WEEKS).

const D1_QUALIFIED := 12
const D2_QUALIFIED := 4
const WINNER_PRIZE := 2500000
const FINALIST_PRIZE := 1000000


static func create_cups(gs: GameState) -> void:
	gs.cups = {}
	var countries := {}
	for cid in gs.clubs:
		var c: Club = gs.clubs[cid]
		countries[str(c.country)] = true
	for country in countries:
		var d1: Array = []
		var d2: Array = []
		for cid in gs.clubs:
			var c: Club = gs.clubs[cid]
			if str(c.country) != country:
				continue
			var league: League = gs.leagues.get(str(c.league_id))
			if league != null and int(league.tier) == 2:
				d2.append(c)
			else:
				d1.append(c)
		d1.sort_custom(func(a, b): return a.reputation > b.reputation)
		d2.sort_custom(func(a, b): return a.reputation > b.reputation)
		var qualified: Array = []
		for i in mini(D1_QUALIFIED, d1.size()):
			qualified.append(d1[i].id)
		for i in mini(D2_QUALIFIED, d2.size()):
			qualified.append(d2[i].id)
		var cup := {
			"id": gs.new_id("K"), "name": "Coupe de %s" % country,
			"country": country, "round": 0, "alive": gs.rng_shuffle(qualified),
			"winner": "",
		}
		gs.cups[cup["id"]] = cup


static func _squad_strength(gs: GameState, club: Club) -> float:
	var total := 0.0
	var n := 0
	for pid in club.squad:
		var p: Player = gs.players.get(str(pid))
		if p != null and not p.retired:
			total += p.overall()
			n += 1
	return (total / n) if n > 0 else 40.0


static func play_week(gs: GameState) -> Array:
	var results: Array = []
	for cup_id in gs.cups:
		var cup: Dictionary = gs.cups[cup_id]
		if str(cup["winner"]) != "":
			continue
		var alive: Array = gs.rng_shuffle(cup["alive"].duplicate())
		var was_final := alive.size() == 2
		cup["round"] = int(cup["round"]) + 1
		var winners: Array = []
		var i := 0
		while i + 1 < alive.size():
			var home: Club = gs.clubs[str(alive[i])]
			var away: Club = gs.clubs[str(alive[i + 1])]
			var result := MatchEngine.simulate(gs, home, away, str(cup["name"]))
			var hg := int(result["hg"])
			var ag := int(result["ag"])
			var winner_id := ""
			if hg > ag:
				winner_id = home.id
			elif ag > hg:
				winner_id = away.id
			else:
				var score := clampf(0.5 + (_squad_strength(gs, home) - _squad_strength(gs, away)) / 200.0, 0.2, 0.8)
				winner_id = home.id if gs.rng.randf() < score else away.id
				result["events"].append({
					"minute": 90, "type": "tirs_au_but", "team": winner_id,
					"player_id": "",
					"text": "Tirs au but : %s se qualifie." % gs.clubs[winner_id].name,
				})
			FinanceManager.process_matchday(gs, home, true, result)
			FinanceManager.process_matchday(gs, away, false, result)
			winners.append(winner_id)
			results.append({
				"cup": str(cup["name"]), "round": int(cup["round"]),
				"home": home.name, "away": away.name,
				"home_id": home.id, "away_id": away.id,
				"hg": hg, "ag": ag, "winner": gs.clubs[winner_id].name,
				"result": result,
			})
			if was_final:
				var loser_id := away.id if winner_id == home.id else home.id
				gs.clubs[loser_id].treasury += FINALIST_PRIZE
			i += 2
		cup["alive"] = winners
		if winners.size() == 1:
			var winner: Club = gs.clubs[str(winners[0])]
			cup["winner"] = winner.id
			winner.trophies.append("%s %s" % [str(cup["name"]), gs.season_label()])
			winner.treasury += WINNER_PRIZE
			gs.add_news("%s remporte la %s !" % [winner.name, str(cup["name"])])
	return results


static func all_finished(gs: GameState) -> bool:
	for cup_id in gs.cups:
		if str(gs.cups[cup_id]["winner"]) == "":
			return false
	return true
