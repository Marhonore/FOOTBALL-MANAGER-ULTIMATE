class_name DevelopmentManager
extends RefCounted

## Évolution des joueurs en fin de saison : progression selon l'âge,
## le temps de jeu et l'encadrement, déclin, retraites, arrivée de jeunes.
## La progression n'est JAMAIS garantie : elle dépend du RNG de la partie.

const MIN_SQUAD := 16
const MAX_SQUAD := 26


static func end_of_season(gs: GameState) -> void:
	var retired_names: Array = []
	var to_retire: Array = []
	for cid in gs.clubs:
		var club: Club = gs.clubs[cid]
		var coach_skill := _coach_average(gs, club)
		var survivors: Array = []
		for pid in club.squad:
			var p: Player = gs.players.get(str(pid))
			if p == null:
				continue
			var age := p.age(gs.season)
			if _should_retire(gs, p, age):
				retired_names.append("%s (%s, %d ans)" % [p.full_name(), club.short_name, age])
				to_retire.append(p.id)
				continue
			_develop_player(gs, p, age, coach_skill)
			p.contract_end -= 1
			var is_career_player := gs.career_mode() == "joueur" and str(p.id) == str(gs.career.get("player_id", ""))
			if is_career_player:
				p.value = PlayerGenerator.market_value(p, gs.season + 1)
				survivors.append(pid)
				continue
			if p.contract_end < gs.season + 1:
				if gs.rng.randf() < 0.65:
					p.contract_end = gs.season + gs.rng.randi_range(2, 4)
					p.wage = PlayerGenerator.suggested_wage(p)
				else:
					p.club_id = ""
					gs.add_news("%s quitte %s (fin de contrat)." % [p.full_name(), club.short_name])
					continue
			p.value = PlayerGenerator.market_value(p, gs.season + 1)
			survivors.append(pid)
		_youth_intake(gs, club, survivors)
		_trim_squad(gs, club, survivors)
		club.squad = survivors
	for rid in to_retire:
		var p: Player = gs.players.get(str(rid))
		if p != null:
			p.retired = true
			p.club_id = ""
	if not retired_names.is_empty():
		gs.add_news("Retraites : %s." % ", ".join(retired_names.slice(0, 5)))


static func _should_retire(gs: GameState, p: Player, age: int) -> bool:
	if age >= 38:
		return true
	if age >= 34:
		return gs.rng.randf() < 0.3 + (age - 34) * 0.18
	return false


static func _develop_player(gs: GameState, p: Player, age: int, coach_skill: int) -> void:
	var o := p.overall()
	var room := p.potential - o
	var minutes := int(p.season_stats.get("minutes", 0))
	var growth := 0
	if age <= 21:
		var chance := 0.55 + coach_skill / 250.0 + clampf(minutes / 2500.0, 0.0, 0.35)
		if room > 0 and gs.rng.randf() < chance:
			growth = gs.rng.randi_range(1, mini(4, room))
	elif age <= 25:
		var chance := 0.35 + coach_skill / 300.0 + clampf(minutes / 3000.0, 0.0, 0.2)
		if room > 0 and gs.rng.randf() < chance:
			growth = gs.rng.randi_range(1, mini(2, room))
	elif age <= 29:
		if gs.rng.randf() < 0.2 and room > 0:
			growth = 1
	else:
		var decline := gs.rng.randi_range(0, 1 + int((age - 29) / 3.0))
		if decline > 0:
			_decline(gs, p, decline)
			return
	if growth > 0:
		_improve(gs, p, growth)


static func _improve(gs: GameState, p: Player, amount: int) -> void:
	var weights: Dictionary = Attributes.POSITION_WEIGHTS[p.main_position]
	var candidates: Array = []
	for attr in weights:
		if float(weights[attr]) > 0.0:
			candidates.append(attr)
	if candidates.is_empty():
		return
	for i in amount:
		var attr: String = candidates[gs.rng.randi_range(0, candidates.size() - 1)]
		p.attributes[attr] = clampi(int(p.attributes[attr]) + 1, 1, 99)


static func _decline(gs: GameState, p: Player, amount: int) -> void:
	var physical: Array = Attributes.ATTRIBUTE_GROUPS["physique"]
	for i in amount:
		var attr: String = physical[gs.rng.randi_range(0, physical.size() - 1)]
		p.attributes[attr] = clampi(int(p.attributes[attr]) - 1, 1, 99)


static func _coach_average(gs: GameState, club: Club) -> int:
	var total := 0
	var n := 0
	for sid in club.staff_ids:
		var s: StaffMember = gs.staff.get(str(sid))
		if s != null and str(s.role).begins_with("coach"):
			total += s.skill
			n += 1
	return (total / n) if n > 0 else 50


static func _youth_intake(gs: GameState, club: Club, survivors: Array) -> void:
	var needed := maxi(0, 20 - survivors.size())
	var target := 2 + needed + (1 if gs.rng.randf() < 0.5 else 0)
	var nation := NationalManager.nation_for_country(club.country)
	for i in target:
		if survivors.size() >= MAX_SQUAD:
			return
		var level := clampf(club.reputation - 22.0 + club.facilities * 1.5 + gs.rng.randf_range(-8.0, 10.0), 20.0, 78.0)
		var p := PlayerGenerator.generate_player(gs, nation, gs.rng.randi_range(15, 17), level)
		p.club_id = club.id
		p.contract_end = gs.season + gs.rng.randi_range(2, 4)
		p.value = PlayerGenerator.market_value(p, gs.season)
		p.wage = PlayerGenerator.suggested_wage(p)
		gs.players[p.id] = p
		survivors.append(p.id)
		if p.potential >= 78:
			gs.add_news("%s voit émerger un grand espoir : %s (%d ans, potentiel estimé élevé)." % [club.name, p.full_name(), p.age(gs.season)])


static func _trim_squad(gs: GameState, club: Club, survivors: Array) -> void:
	while survivors.size() > MAX_SQUAD:
		var worst: Player = null
		for pid in survivors:
			var p: Player = gs.players.get(str(pid))
			if p == null:
				continue
			if worst == null or p.overall() < worst.overall():
				worst = p
		if worst == null:
			break
		survivors.erase(worst.id)
		worst.club_id = ""
