class_name PlayerGenerator
extends RefCounted

## Génération de joueurs fictifs cohérents : profil par poste, note générale
## calculée, potentiel, valeur marchande, salaire et contrat.

const VALUE_BASE := 300000.0


static func generate_player(gs: GameState, nation_id: String, age: int, level: float,
		potential_hint := -1) -> Player:
	var p := Player.new()
	p.id = gs.new_id("P")
	var names := NameGenerator.player_name(gs.rng, nation_id)
	p.first_name = names[0]
	p.last_name = names[1]
	p.birth_year = gs.season - age
	p.nationality = nation_id
	p.height_cm = gs.rng.randi_range(168, 198)
	p.foot = "Gauche" if gs.rng.randf() < 0.24 else "Droit"

	var main_pos := ""
	if gs.rng.randf() < 0.075:
		main_pos = "G"
	else:
		main_pos = Attributes.POSITIONS[gs.rng.randi_range(1, Attributes.POSITIONS.size() - 1)]
	p.main_position = main_pos

	var base := level + gs.rng.randf_range(-9.0, 9.0)
	base = clampf(base, 25.0, 88.0)
	p.attributes = _generate_attributes(gs.rng, main_pos, base)
	p.secondary_positions = Attributes.secondary_positions(main_pos)
	p.potential = _generate_potential(gs.rng, age, Attributes.overall_for(p.attributes, main_pos), potential_hint)
	p.personality = Attributes.PERSONALITIES[gs.rng.randi_range(0, Attributes.PERSONALITIES.size() - 1)]
	p.morale = gs.rng.randi_range(55, 85)
	p.form = gs.rng.randi_range(40, 75)
	p.reputation = clampi(int(p.potential * 0.5 + Attributes.overall_for(p.attributes, main_pos) * 0.5), 5, 95)
	p.contract_end = gs.season + gs.rng.randi_range(1, 4)
	p.value = market_value(p, gs.season)
	p.wage = suggested_wage(p)
	return p


static func _generate_attributes(rng: RandomNumberGenerator, position: String, base: float) -> Dictionary:
	var attrs := {}
	var weights: Dictionary = Attributes.POSITION_WEIGHTS[position]
	for attr in Attributes.ALL_ATTRIBUTES:
		var w := float(weights.get(attr, 0.0))
		var mean := base
		if w >= 3.0:
			mean = base + rng.randf_range(4.0, 12.0)
		elif w > 0.0:
			mean = base + rng.randf_range(-3.0, 6.0)
		else:
			mean = base + rng.randf_range(-16.0, -2.0)
		attrs[attr] = clampi(int(round(mean + rng.randf_range(-4.0, 4.0))), 1, 99)
	return attrs


static func _generate_potential(rng: RandomNumberGenerator, age: int, overall: int, hint: int) -> int:
	if hint >= 0:
		return clampi(hint, overall, 99)
	var growth := 0
	if age <= 18:
		growth = rng.randi_range(6, 32)
	elif age <= 21:
		growth = rng.randi_range(3, 20)
	elif age <= 24:
		growth = rng.randi_range(1, 10)
	elif age <= 28:
		growth = rng.randi_range(0, 4)
	return clampi(overall + growth, overall, 99)


static func market_value(p: Player, current_season: int) -> int:
	var o := p.overall()
	if o <= 42:
		return 25000
	var core := pow((o - 40) / 10.0, 3.2) * VALUE_BASE
	var age := p.age(current_season)
	var factor := 1.0
	if age <= 21:
		factor = 1.25 + clampf((p.potential - o) / 40.0, 0.0, 0.5)
	elif age <= 28:
		factor = 1.05
	elif age <= 31:
		factor = 0.7
	else:
		factor = maxf(0.2, 1.0 - (age - 31) * 0.18)
	return int(clampf(core * factor, 25000.0, 250000000.0))


static func suggested_wage(p: Player) -> int:
	return int(clampf(p.value * 0.002 / 10.0, 1.0, 400.0) * 1000)
