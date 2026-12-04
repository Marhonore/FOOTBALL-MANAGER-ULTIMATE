class_name ClubGenerator
extends RefCounted

## Génération d'un club : identité, stade, finances, effectif et staff.

const SQUAD_PROFILE := [
	"G", "G", "G",
	"DC", "DC", "DC", "DC", "DG", "DG", "DR", "DR",
	"MDC", "MDC", "MC", "MC", "MC", "MOC", "MOC",
	"AG", "AG", "AD", "AD", "BU", "BU",
]


static func generate_club(gs: GameState, nation_id: String, city: String, level: float, club_name := "") -> Club:
	var c := Club.new()
	c.id = gs.new_id("C")
	if club_name != "":
		c.name = club_name
	else:
		var prefixes := NameGenerator.club_prefixes(nation_id)
		var prefix := ""
		if not prefixes.is_empty():
			prefix = str(prefixes[gs.rng.randi_range(0, prefixes.size() - 1)])
		c.name = ("%s %s" % [prefix, city]).strip_edges()
	c.short_name = c.name.substr(0, mini(3, c.name.length())).to_upper()
	c.city = city
	c.country = NameGenerator.nationality_label(nation_id)
	var palette := ["#2ee6a8", "#e8b23a", "#e05c5c", "#5c9de0", "#b45ce0", "#e08a2e", "#39c4b4"]
	c.color_primary = palette[gs.rng.randi_range(0, palette.size() - 1)]
	c.color_secondary = "#101722" if c.color_primary != "#101722" else "#e8b23a"
	c.reputation = clampi(int(level + gs.rng.randf_range(-6.0, 6.0)), 10, 95)

	var tier_factor := 1.0 if c.reputation >= 55 else 0.6
	c.stadium_capacity = int(clampf((c.reputation * 420.0 + gs.rng.randf_range(-2500.0, 4000.0)) * tier_factor, 3000.0, 68000.0))
	var stad_prefixes := NameGenerator.stadium_prefixes(nation_id)
	var sprefix := ""
	if not stad_prefixes.is_empty():
		sprefix = str(stad_prefixes[gs.rng.randi_range(0, stad_prefixes.size() - 1)])
	c.stadium_name = ("%s %s" % [sprefix, city]).strip_edges()
	c.ticket_price = 15 + int(c.reputation / 10.0)

	c.treasury = int((c.reputation * 180000.0 + gs.rng.randf_range(0.0, 2000000.0)) * tier_factor)
	c.transfer_budget = int(c.treasury * 0.3)

	for slot in SQUAD_PROFILE:
		var age := gs.rng.randi_range(17, 35)
		var player_level := level + gs.rng.randf_range(-7.0, 7.0)
		if gs.rng.randf() < 0.12:
			age = gs.rng.randi_range(16, 19)
			player_level -= 8.0
		var p := PlayerGenerator.generate_player(gs, nation_id, age, player_level)
		p.main_position = slot
		p.secondary_positions = Attributes.secondary_positions(slot)
		p.attributes = PlayerGenerator._generate_attributes(gs.rng, slot, player_level + gs.rng.randf_range(-6.0, 6.0))
		p.contract_end = gs.season + gs.rng.randi_range(1, 4)
		p.value = PlayerGenerator.market_value(p, gs.season)
		p.wage = PlayerGenerator.suggested_wage(p)
		p.club_id = c.id
		gs.players[p.id] = p
		c.squad.append(p.id)

	_generate_staff(gs, c, nation_id)
	return c


static func _generate_staff(gs: GameState, c: Club, nation_id: String) -> void:
	var roles := ["manager", "ds", "coach_physique", "coach_technique", "coach_tactique",
		"coach_mental", "medecin", "kine", "analyste", "recruteur", "recruteur"]
	for role in roles:
		var s := StaffMember.new()
		s.id = gs.new_id("S")
		var names := NameGenerator.player_name(gs.rng, nation_id)
		s.first_name = names[0]
		s.last_name = names[1]
		s.role = role
		s.age = gs.rng.randi_range(30, 65)
		s.nationality = NameGenerator.nationality_label(nation_id)
		var base := clampf(c.reputation + gs.rng.randf_range(-18.0, 18.0), 15.0, 95.0)
		s.skill = int(base)
		s.experience = clampi(int(base + gs.rng.randf_range(-15.0, 15.0)), 10, 99)
		s.club_id = c.id
		gs.staff[s.id] = s
		c.staff_ids.append(s.id)
