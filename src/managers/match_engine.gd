class_name MatchEngine
extends RefCounted

## Moteur de simulation de match (cœur sportif unique).
## Toutes les présentations (future 3D, simulation rapide, instantanée)
## consommeront le même résultat produit par ce moteur : un match simulé
## et le même match présenté en 3D utiliseront les mêmes règles et données.
## Déterministe : le RNG de la partie (gs.rng) est la seule source d'aléa.

const SHOOTER_WEIGHTS := {
	"G": 0.0, "DG": 0.6, "DC": 0.7, "DR": 0.6, "MDC": 0.6, "MC": 1.2,
	"MOC": 2.2, "AG": 2.0, "AD": 2.0, "BU": 3.2,
}

const ASSIST_WEIGHTS := {
	"G": 0.1, "DG": 1.8, "DC": 0.6, "DR": 1.8, "MDC": 0.8, "MC": 2.0,
	"MOC": 3.0, "AG": 2.5, "AD": 2.5, "BU": 1.2,
}

const PASS_WEIGHTS := {
	"G": 0.6, "DG": 1.4, "DC": 1.4, "DR": 1.4, "MDC": 2.0, "MC": 2.4,
	"MOC": 1.8, "AG": 1.2, "AD": 1.2, "BU": 0.7,
}

const DEFENSIVE_WEIGHTS := {
	"G": 0.1, "DG": 2.2, "DC": 3.0, "DR": 2.2, "MDC": 2.6, "MC": 1.6,
	"MOC": 0.7, "AG": 0.4, "AD": 0.4, "BU": 0.2,
}


## API incrémentale : un match peut être simulé d'un coup (simulate) ou
## minute par minute (start / advance / finalize). La présentation en direct
## et la vue 3D consomment le même état : un match dirigé en direct et le
## même match simulé instantanément produisent les mêmes règles et données.
static func simulate(gs: GameState, home: Club, away: Club, comp_label: String, apply_stats := true) -> Dictionary:
	var state := start(gs, home, away, comp_label)
	advance(state, 90)
	return finalize(state, apply_stats)


static func start(gs: GameState, home: Club, away: Club, comp_label: String) -> Dictionary:
	var th := _build_team(gs, home, LineupManager.pick_lineup(gs, home))
	var ta := _build_team(gs, away, LineupManager.pick_lineup(gs, away))
	_apply_home_advantage(th)
	th["base_lines"] = th["lines"].duplicate(true)
	ta["base_lines"] = ta["lines"].duplicate(true)
	_apply_tactics(th["lines"], th["tactics"])
	_apply_tactics(ta["lines"], ta["tactics"])
	return {
		"gs": gs, "home": home, "away": away, "competition": comp_label,
		"th": th, "ta": ta, "events": [], "minute": 0, "finished": false,
		"ball_side": "midfield",
	}


static func advance(state: Dictionary, minutes: int) -> void:
	var gs: GameState = state["gs"]
	var th: Dictionary = state["th"]
	var ta: Dictionary = state["ta"]
	for i in minutes:
		if state["finished"]:
			return
		state["minute"] = int(state["minute"]) + 1
		var minute := int(state["minute"])
		var before_home := int(th["possession_minutes"])
		_simulate_minute(gs, th, ta, state["events"], minute)
		if int(th["possession_minutes"]) > before_home:
			state["ball_side"] = "home"
		var before_away := int(ta["possession_minutes"])
		_simulate_minute(gs, ta, th, state["events"], minute)
		if int(ta["possession_minutes"]) > before_away:
			state["ball_side"] = "away"
		_maybe_substitute(gs, th, state["events"], minute)
		_maybe_substitute(gs, ta, state["events"], minute)
		if minute >= 90:
			state["finished"] = true


## Changement de consignes en plein match (contrôle en direct) : affecte le
## reste de la rencontre uniquement, sans modifier les tactiques du club.
static func set_live_tactics(state: Dictionary, side: String, t: Dictionary) -> void:
	var team: Dictionary = state[side]
	var validated := {
		"formation": str(team["tactics"].get("formation", "4-3-3")),
		"mentality": clampi(int(t.get("mentality", 50)), 0, 100),
		"pressing": clampi(int(t.get("pressing", 50)), 0, 100),
		"directness": clampi(int(t.get("directness", 50)), 0, 100),
		"line": str(t.get("line", "moyen")) if str(t.get("line", "moyen")) in TacticsManager.BLOCKS else "moyen",
	}
	team["tactics"] = validated
	var lines: Dictionary = team["base_lines"].duplicate(true)
	_apply_tactics(lines, validated)
	team["lines"] = lines


## apply_stats = false pour les matchs hors compétitions de club (tournoi
## international) : le résultat est produit mais ne pollue pas les stats de
## saison des joueurs.
static func finalize(state: Dictionary, apply_stats := true) -> Dictionary:
	var gs: GameState = state["gs"]
	var home: Club = state["home"]
	var away: Club = state["away"]
	var th: Dictionary = state["th"]
	var ta: Dictionary = state["ta"]
	var events: Array = state["events"]
	var hg := int(th["goals"])
	var ag := int(ta["goals"])
	_finalize_ratings(th, hg, ag)
	_finalize_ratings(ta, ag, hg)
	var total_poss := int(th["possession_minutes"]) + int(ta["possession_minutes"])
	th["stats"]["possession"] = snappedf(100.0 * float(th["possession_minutes"]) / max(total_poss, 1), 0.1)
	ta["stats"]["possession"] = snappedf(100.0 - float(th["stats"]["possession"]), 0.1)
	th["stats"]["distance"] = snappedf(_team_distance(th), 0.1)
	ta["stats"]["distance"] = snappedf(_team_distance(ta), 0.1)

	var result := {
		"home_id": home.id, "away_id": away.id, "hg": hg, "ag": ag,
		"competition": state["competition"], "week": gs.week, "season": gs.season,
		"events": events,
		"stats": {"home": th["stats"], "away": ta["stats"]},
		"player_stats": _merge_player_stats(th, ta),
		"lineups": {
			"home": {"xi": th["xi_ids"], "bench": th["bench_ids"]},
			"away": {"xi": ta["xi_ids"], "bench": ta["bench_ids"]},
		},
		"home_name": home.name, "away_name": away.name,
	}
	if apply_stats:
		PlayerManager.apply_match(gs, result)
	return result


static func _build_team(gs: GameState, club: Club, lineup: Dictionary) -> Dictionary:
	var formation_slots: Array = lineup.get("slots", LineupManager.FORMATION)
	var slots := {}
	var players := {}
	var idx := 0
	for pid in lineup["xi"]:
		slots[str(pid)] = str(formation_slots[idx]) if idx < formation_slots.size() else "MOC"
		idx += 1
	for pid in lineup["bench"]:
		players[str(pid)] = _player_state(gs, gs.players[str(pid)], "Banc", false)
	for pid in lineup["xi"]:
		players[str(pid)] = _player_state(gs, gs.players[str(pid)], slots[str(pid)], true)
	var lines := _compute_lines(lineup["xi"], slots, players)
	return {
		"club": club, "club_id": club.id, "xi_ids": lineup["xi"].duplicate(),
		"bench_ids": lineup["bench"].duplicate(), "slots": slots, "players": players,
		"lines": lines, "tactics": TacticsManager.get_tactics(club),
		"goals": 0, "subs_used": 0, "possession_minutes": 0,
		"stats": _new_team_stats(),
	}


## Les consignes collectives modifient réellement les lignes et probabilités :
## mentalité (attaque contre défense), pressing (interceptions, tacles, fautes,
## fatigue), jeu direct (occasions et nombre de passes).
static func _apply_tactics(lines: Dictionary, t: Dictionary) -> void:
	var mentality := float(t.get("mentality", 50))
	lines["attack"] = lines["attack"] * (0.92 + mentality / 625.0)
	lines["defense"] = lines["defense"] * (1.08 - mentality / 625.0)


static func _player_state(gs: GameState, p: Player, slot: String, on_pitch: bool) -> Dictionary:
	return {
		"id": p.id, "player": p, "slot": slot, "on_pitch": on_pitch,
		"eff": LineupManager.effective_rating(gs, p, slot),
		"minutes": 0, "rating": 6.5, "stats": _new_player_stats(),
	}


static func _new_player_stats() -> Dictionary:
	var d := {}
	for key in Player.STAT_KEYS:
		d[key] = 0
	d["distance"] = 0.0
	return d


static func _new_team_stats() -> Dictionary:
	return {
		"possession": 0.0, "shots": 0, "shots_on": 0, "xg": 0.0,
		"passes": 0, "passes_ok": 0, "corners": 0, "fouls": 0,
		"yellow": 0, "red": 0, "saves": 0, "distance": 0.0,
	}


static func _compute_lines(xi: Array, slots: Dictionary, players: Dictionary) -> Dictionary:
	var gk := 0.0
	var gk_n := 0
	var def := 0.0
	var def_n := 0
	var mid := 0.0
	var mid_n := 0
	var att := 0.0
	var att_n := 0
	for pid in xi:
		var slot: String = slots[str(pid)]
		var eff: float = players[str(pid)]["eff"]
		match slot:
			"G":
				gk += eff
				gk_n += 1
			"DC", "DG", "DR":
				def += eff
				def_n += 1
			"MDC", "MC", "MOC":
				mid += eff
				mid_n += 1
			_:
				att += eff
				att_n += 1
	var gk_v: float = (gk / gk_n) if gk_n > 0 else 45.0
	var def_v: float = (def / max(def_n, 1)) if def_n > 0 else 45.0
	var mid_v: float = (mid / max(mid_n, 1)) if mid_n > 0 else 45.0
	var att_v: float = (att / max(att_n, 1)) if att_n > 0 else 45.0
	return {
		"gk": gk_v, "def": def_v, "mid": mid_v, "att": att_v,
		"attack": att_v * 0.7 + mid_v * 0.3,
		"midfield": mid_v,
		"defense": def_v * 0.6 + mid_v * 0.25 + gk_v * 0.15,
	}


static func _apply_home_advantage(team: Dictionary) -> void:
	var lines: Dictionary = team["lines"]
	for key in ["attack", "midfield", "defense", "gk", "def", "mid", "att"]:
		lines[key] = lines[key] * 1.06


static func _weighted_pick(gs: GameState, team: Dictionary, weights: Dictionary) -> Dictionary:
	var pool: Array = []
	var total := 0.0
	for pid in team["xi_ids"]:
		var ps: Dictionary = team["players"][str(pid)]
		if not bool(ps["on_pitch"]):
			continue
		var w := float(weights.get(str(ps["slot"]), 0.5))
		if w <= 0.0:
			continue
		total += w
		pool.append([ps, w])
	if pool.is_empty() or total <= 0.0:
		for pid in team["xi_ids"]:
			var ps: Dictionary = team["players"][str(pid)]
			if bool(ps["on_pitch"]):
				return ps
		return {}
	var roll := gs.rng.randf() * total
	for entry in pool:
		roll -= float(entry[1])
		if roll <= 0.0:
			return entry[0]
	return pool.back()[0]


static func _simulate_minute(gs: GameState, team: Dictionary, opp: Dictionary, events: Array, minute: int) -> void:
	var lines: Dictionary = team["lines"]
	var opp_lines: Dictionary = opp["lines"]
	var mid_sum := float(lines["midfield"]) + float(opp_lines["midfield"])
	var possession_prob := clampf(float(lines["midfield"]) / max(mid_sum, 1.0), 0.3, 0.7)
	if gs.rng.randf() < possession_prob:
		team["possession_minutes"] = int(team["possession_minutes"]) + 1
		_simulate_attack_minute(gs, team, opp, events, minute)
	_simulate_defensive_minute(gs, team, events, minute)
	_advance_minutes(team)
	_maybe_injury(gs, team, events, minute)


static func _team_pressing(team: Dictionary) -> float:
	return float(team.get("tactics", {}).get("pressing", 50))


static func _team_directness(team: Dictionary) -> float:
	return float(team.get("tactics", {}).get("directness", 50))


static func _team_line(team: Dictionary) -> String:
	return str(team.get("tactics", {}).get("line", "moyen"))


static func _simulate_attack_minute(gs: GameState, team: Dictionary, opp: Dictionary, events: Array, minute: int) -> void:
	var lines: Dictionary = team["lines"]
	var opp_lines: Dictionary = opp["lines"]
	var ratio: float = float(lines["attack"]) / max(float(opp_lines["defense"]), 1.0)
	var directness := _team_directness(team)
	var chance_prob := clampf(0.24 * ratio * (1.0 + (directness - 50.0) / 1000.0), 0.06, 0.5)
	if gs.rng.randf() >= chance_prob:
		_simulate_passes(gs, team)
		return

	var shooter := _weighted_pick(gs, team, SHOOTER_WEIGHTS)
	if shooter.is_empty():
		return
	var shooter_player: Player = shooter["player"]
	var quality := gs.rng.randf_range(0.02, 0.26)
	match _team_line(team):
		"haut":
			quality *= 1.05
		"bas":
			quality *= 0.95
	match _team_line(opp):
		"haut":
			quality *= 1.08
		"bas":
			quality *= 0.92
	var finish := clampf(float(shooter_player.attributes.get("finition", 50)) / 70.0, 0.5, 1.6)
	var gk_skill := clampf(float(opp["lines"]["gk"]) / 70.0, 0.5, 1.6)
	var p_goal := clampf(quality * finish / gk_skill, 0.01, 0.7)

	var tstats: Dictionary = team["stats"]
	tstats["shots"] = int(tstats["shots"]) + 1
	tstats["xg"] = float(tstats["xg"]) + quality
	var pstats: Dictionary = shooter["stats"]
	pstats["shots"] = int(pstats["shots"]) + 1

	if gs.rng.randf() < p_goal:
		pstats["shots_on"] = int(pstats["shots_on"]) + 1
		tstats["shots_on"] = int(tstats["shots_on"]) + 1
		_score_goal(gs, team, shooter, events, minute)
	else:
		var roll := gs.rng.randf()
		if roll < 0.5:
			pstats["shots_on"] = int(pstats["shots_on"]) + 1
			tstats["shots_on"] = int(tstats["shots_on"]) + 1
			var gk_ps := _find_gk(opp)
			if not gk_ps.is_empty():
				var gk_stats: Dictionary = gk_ps["stats"]
				gk_stats["saves"] = int(gk_stats["saves"]) + 1
				gk_ps["rating"] = float(gk_ps["rating"]) + 0.15
				opp["stats"]["saves"] = int(opp["stats"]["saves"]) + 1
				events.append({"minute": minute, "type": "arret", "team": str(team["club_id"]),
					"player_id": str(shooter["id"]),
					"text": "%s force le gardien à une parade." % shooter_player.last_name})
		elif roll < 0.75:
			events.append({"minute": minute, "type": "tir", "team": str(team["club_id"]),
				"player_id": str(shooter["id"]),
				"text": "Frappe de %s qui passe au-dessus." % shooter_player.last_name})
		else:
			events.append({"minute": minute, "type": "tir", "team": str(team["club_id"]),
				"player_id": str(shooter["id"]),
				"text": "Tentative de %s contrée." % shooter_player.last_name})
		if gs.rng.randf() < 0.2:
			tstats["corners"] = int(tstats["corners"]) + 1
	_simulate_passes(gs, team)


static func _score_goal(gs: GameState, team: Dictionary, shooter: Dictionary, events: Array, minute: int) -> void:
	team["goals"] = int(team["goals"]) + 1
	var shooter_player: Player = shooter["player"]
	var pstats: Dictionary = shooter["stats"]
	pstats["goals"] = int(pstats["goals"]) + 1
	shooter["rating"] = float(shooter["rating"]) + 1.0
	var assist_ps := {}
	if gs.rng.randf() < 0.68:
		assist_ps = _weighted_pick(gs, team, ASSIST_WEIGHTS)
		if not assist_ps.is_empty() and str(assist_ps["id"]) != str(shooter["id"]):
			var a_stats: Dictionary = assist_ps["stats"]
			a_stats["assists"] = int(a_stats["assists"]) + 1
			assist_ps["rating"] = float(assist_ps["rating"]) + 0.7
		else:
			assist_ps = {}
	var assist_text := ""
	if not assist_ps.is_empty():
		var ap: Player = assist_ps["player"]
		assist_text = " (passe de %s)" % ap.last_name
	events.append({"minute": minute, "type": "but", "team": str(team["club_id"]),
		"player_id": str(shooter["id"]),
		"text": "BUT ! %s marque pour %s%s." % [shooter_player.last_name, str(team["club"]["name"]), assist_text]})


static func _find_gk(team: Dictionary) -> Dictionary:
	for pid in team["xi_ids"]:
		var ps: Dictionary = team["players"][str(pid)]
		if bool(ps["on_pitch"]) and str(ps["slot"]) == "G":
			return ps
	return {}


static func _simulate_passes(gs: GameState, team: Dictionary) -> void:
	var n := gs.rng.randi_range(3, 7)
	if _team_directness(team) > 50:
		n = maxi(2, int(round(float(n) * (1.0 - (_team_directness(team) - 50.0) / 250.0))))
	var passer := _weighted_pick(gs, team, PASS_WEIGHTS)
	if passer.is_empty():
		return
	var p: Player = passer["player"]
	var success_rate := clampf(0.55 + float(p.attributes.get("passe_courte", 50)) / 250.0, 0.5, 0.95)
	var ok := int(round(n * success_rate))
	var pstats: Dictionary = passer["stats"]
	pstats["passes"] = int(pstats["passes"]) + n
	pstats["passes_ok"] = int(pstats["passes_ok"]) + ok
	var tstats: Dictionary = team["stats"]
	tstats["passes"] = int(tstats["passes"]) + n
	tstats["passes_ok"] = int(tstats["passes_ok"]) + ok


static func _simulate_defensive_minute(gs: GameState, team: Dictionary, events: Array, minute: int) -> void:
	var tstats: Dictionary = team["stats"]
	var pressing := _team_pressing(team)
	if gs.rng.randf() < 0.24 * (1.0 + (pressing - 50.0) / 2500.0):
		var defender := _weighted_pick(gs, team, DEFENSIVE_WEIGHTS)
		if not defender.is_empty():
			tstats["fouls"] = int(tstats["fouls"]) + 1
			var roll := gs.rng.randf()
			if roll < 0.12:
				_give_card(team, defender, events, minute, true)
			elif roll < 0.125:
				_give_card(team, defender, events, minute, false)
	if gs.rng.randf() < 0.30 * (1.0 + (pressing - 50.0) / 1000.0):
		var interceptor := _weighted_pick(gs, team, DEFENSIVE_WEIGHTS)
		if not interceptor.is_empty():
			var i_stats: Dictionary = interceptor["stats"]
			i_stats["interceptions"] = int(i_stats["interceptions"]) + 1
	if gs.rng.randf() < 0.25 * (1.0 + (pressing - 50.0) / 1250.0):
		var tackler := _weighted_pick(gs, team, DEFENSIVE_WEIGHTS)
		if not tackler.is_empty():
			var t_stats: Dictionary = tackler["stats"]
			t_stats["tackles"] = int(t_stats["tackles"]) + 1
	if gs.rng.randf() < 0.6:
		var dueler := _weighted_pick(gs, team, DEFENSIVE_WEIGHTS)
		if not dueler.is_empty():
			var p: Player = dueler["player"]
			var d_stats: Dictionary = dueler["stats"]
			d_stats["duels"] = int(d_stats["duels"]) + 1
			var win_prob := clampf(0.4 + float(p.overall()) / 250.0, 0.35, 0.75)
			if gs.rng.randf() < win_prob:
				d_stats["duels_won"] = int(d_stats["duels_won"]) + 1


static func _give_card(team: Dictionary, player_state: Dictionary, events: Array, minute: int, yellow: bool) -> void:
	var p: Player = player_state["player"]
	if yellow:
		p.yellows_this_season += 1
		team["stats"]["yellow"] = int(team["stats"]["yellow"]) + 1
		player_state["stats"]["yellow"] = int(player_state["stats"]["yellow"]) + 1
		player_state["rating"] = float(player_state["rating"]) - 0.4
		events.append({"minute": minute, "type": "carton_jaune", "team": str(team["club_id"]),
			"player_id": p.id, "text": "Carton jaune pour %s." % p.last_name})
		if p.yellows_this_season in [5, 8, 11]:
			p.suspension_matches += 1
			events.append({"minute": minute, "type": "suspension", "team": str(team["club_id"]),
				"player_id": p.id,
				"text": "%s est suspendu un match (cumul d'avertissements)." % p.last_name})
	else:
		team["stats"]["red"] = int(team["stats"]["red"]) + 1
		player_state["stats"]["red"] = int(player_state["stats"]["red"]) + 1
		player_state["rating"] = float(player_state["rating"]) - 1.8
		player_state["on_pitch"] = false
		p.suspension_matches += 2
		events.append({"minute": minute, "type": "carton_rouge", "team": str(team["club_id"]),
			"player_id": p.id, "text": "Carton rouge ! %s est expulsé." % p.last_name})


static func _maybe_injury(gs: GameState, team: Dictionary, events: Array, minute: int) -> void:
	for pid in team["xi_ids"].duplicate():
		var ps: Dictionary = team["players"][str(pid)]
		if not bool(ps["on_pitch"]):
			continue
		var p: Player = ps["player"]
		var risk := 0.0008 * (1.0 + p.fatigue / 100.0)
		if gs.rng.randf() < risk:
			p.injury_days = gs.rng.randi_range(5, 35)
			p.injury_desc = ["Cheville", "Cuisse", "Ischio-jambiers", "Genou", "Dos", "Épaule"][gs.rng.randi_range(0, 5)]
			events.append({"minute": minute, "type": "blessure", "team": str(team["club_id"]),
				"player_id": p.id,
				"text": "%s se blesse (%s), sortie du terrain." % [p.last_name, p.injury_desc]})
			_substitute(gs, team, str(pid), events, minute)


static func _maybe_substitute(gs: GameState, team: Dictionary, events: Array, minute: int) -> void:
	if not minute in [60, 68, 76]:
		return
	if int(team["subs_used"]) >= 3:
		return
	var worst_id := ""
	var worst_eff := 999.0
	for pid in team["xi_ids"]:
		var ps: Dictionary = team["players"][str(pid)]
		if not bool(ps["on_pitch"]) or str(ps["slot"]) == "G":
			continue
		if float(ps["eff"]) < worst_eff and int(ps["minutes"]) >= 55:
			worst_eff = float(ps["eff"])
			worst_id = str(pid)
	if worst_id != "":
		_substitute(gs, team, worst_id, events, minute)
		team["subs_used"] = int(team["subs_used"]) + 1


static func _substitute(gs: GameState, team: Dictionary, out_id: String, events: Array, minute: int) -> void:
	var slot: String = str(team["players"][out_id]["slot"])
	var best_id := ""
	var best_score := -1.0
	for bid in team["bench_ids"]:
		var ps: Dictionary = team["players"][str(bid)]
		if bool(ps["on_pitch"]):
			continue
		var cand: Player = ps["player"]
		var fam := Attributes.familiarity(cand.main_position, slot)
		if fam < 0.85:
			continue
		var score := float(cand.overall_at(slot)) * fam
		if score > best_score:
			best_score = score
			best_id = str(bid)
	if best_id == "":
		return
	var in_ps: Dictionary = team["players"][best_id]
	var out_ps: Dictionary = team["players"][out_id]
	in_ps["on_pitch"] = true
	in_ps["slot"] = slot
	in_ps["eff"] = LineupManager.effective_rating(gs, in_ps["player"], slot)
	out_ps["on_pitch"] = false
	var idx: int = team["xi_ids"].find(out_id)
	if idx >= 0:
		team["xi_ids"][idx] = best_id
	var in_player: Player = in_ps["player"]
	var out_player: Player = out_ps["player"]
	events.append({"minute": minute, "type": "remplacement", "team": str(team["club_id"]),
		"player_id": best_id,
		"text": "%s remplace %s." % [in_player.last_name, out_player.last_name]})


static func _advance_minutes(team: Dictionary) -> void:
	for pid in team["xi_ids"]:
		var ps: Dictionary = team["players"][str(pid)]
		if not bool(ps["on_pitch"]):
			continue
		ps["minutes"] = int(ps["minutes"]) + 1
		var p: Player = ps["player"]
		var endurance := float(p.attributes.get("endurance", 50))
		var rate := 0.30 * (1.35 - endurance / 150.0) * (1.0 + _team_pressing(team) / 200.0)
		p.fatigue = clampi(p.fatigue + int(round(rate)), 0, 99)
		var run_rate := 0.115 if str(ps["slot"]) in ["AG", "AD", "BU", "DG", "DR", "MC"] else 0.105
		ps["stats"]["distance"] = float(ps["stats"]["distance"]) + run_rate


static func _finalize_ratings(team: Dictionary, goals_for: int, goals_against: int) -> void:
	var outcome := 0.0
	if goals_for > goals_against:
		outcome = 0.2
	elif goals_for < goals_against:
		outcome = -0.1
	for pid in team["players"]:
		var ps: Dictionary = team["players"][pid]
		if int(ps["minutes"]) <= 0:
			continue
		var adj := outcome
		var slot := str(ps["slot"])
		if slot in ["G", "DC", "DG", "DR"]:
			adj -= 0.08 * goals_against
			if goals_against == 0:
				adj += 0.2
		ps["rating"] = clampf(float(ps["rating"]) + adj, 4.0, 10.0)


static func _team_distance(team: Dictionary) -> float:
	var total := 0.0
	for pid in team["players"]:
		var ps: Dictionary = team["players"][pid]
		if int(ps["minutes"]) > 0:
			total += float(ps["stats"]["distance"])
	return total


static func _merge_player_stats(th: Dictionary, ta: Dictionary) -> Dictionary:
	var out := {}
	for team in [th, ta]:
		for pid in team["players"]:
			var ps: Dictionary = team["players"][pid]
			if int(ps["minutes"]) <= 0 and str(ps["slot"]) == "Banc":
				continue
			var entry := {}
			for key in Player.STAT_KEYS:
				entry[key] = int(ps["stats"][key])
			entry["distance"] = snappedf(float(ps["stats"]["distance"]), 0.1)
			entry["minutes"] = int(ps["minutes"])
			entry["rating"] = snappedf(float(ps["rating"]), 0.1)
			entry["slot"] = str(ps["slot"])
			out[str(pid)] = entry
	return out
