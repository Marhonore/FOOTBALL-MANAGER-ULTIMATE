class_name PresidentManager
extends RefCounted

## Carrière président : direction du club au niveau administratif et
## financier (injection de fonds, stade, installations, staff, objectifs).
## La gestion sportive (tactique, compos) est déléguée à un manager IA :
## le club suit les mêmes règles que les clubs IA.

const FORTUNES := {
	"modeste": {"label": "Petite fortune", "amount": 20000000},
	"riche": {"label": "Grande fortune", "amount": 100000000},
	"empire": {"label": "Empire industriel", "amount": 400000000},
}

const STADIUM_STEP := 3000
const STADIUM_COST := 4000000
const MAX_CAPACITY := 90000
const MAX_FACILITIES := 5
const FACILITY_BASE_COST := 6000000


static func create(gs: GameState, options: Dictionary) -> Dictionary:
	var required := ["name", "club_id", "fortune"]
	for key in required:
		if not options.has(key) or str(options[key]).strip_edges() == "":
			return {"ok": false, "error": "Champ manquant : %s" % key}
	var club: Club = gs.clubs.get(str(options["club_id"]))
	if club == null:
		return {"ok": false, "error": "Club inconnu."}
	var fortune_key := str(options["fortune"])
	if not FORTUNES.has(fortune_key):
		return {"ok": false, "error": "Fortune inconnue."}
	gs.career = {
		"mode": "president",
		"name": str(options["name"]).strip_edges(),
		"club_id": club.id,
		"fortune": int(FORTUNES[fortune_key]["amount"]),
		"fortune_key": fortune_key,
		"start_season": gs.season,
	}
	gs.add_news("%s rachète %s et en devient le président." % [str(gs.career["name"]), club.name])
	return {"ok": true, "club": club}


static func inject_funds(gs: GameState, amount: int, to_transfers: bool) -> Dictionary:
	amount = clampi(amount, 100000, int(gs.career.get("fortune", 0)))
	if amount > int(gs.career.get("fortune", 0)):
		return {"ok": false, "error": "Fortune insuffisante."}
	var club: Club = gs.manager_club()
	if club == null:
		return {"ok": false, "error": "Club introuvable."}
	gs.career["fortune"] = int(gs.career["fortune"]) - amount
	if to_transfers:
		club.transfer_budget += amount
	else:
		club.treasury += amount
	return {"ok": true, "amount": amount}


static func withdraw_funds(gs: GameState, amount: int) -> Dictionary:
	var club: Club = gs.manager_club()
	if club == null:
		return {"ok": false, "error": "Club introuvable."}
	if amount <= 0 or amount > club.treasury - 500000:
		return {"ok": false, "error": "Trésorerie insuffisante (0,5 M à conserver)."}
	club.treasury -= amount
	gs.career["fortune"] = int(gs.career.get("fortune", 0)) + amount
	return {"ok": true, "amount": amount}


static func expand_stadium(gs: GameState) -> Dictionary:
	var club: Club = gs.manager_club()
	if club == null:
		return {"ok": false, "error": "Club introuvable."}
	if club.stadium_capacity + STADIUM_STEP > MAX_CAPACITY:
		return {"ok": false, "error": "Capacité maximale atteinte."}
	if club.treasury < STADIUM_COST:
		return {"ok": false, "error": "Trésorerie insuffisante (4 M nécessaires)."}
	club.stadium_capacity += STADIUM_STEP
	FinanceManager.apply_week(gs, club, 0, STADIUM_COST, "Agrandissement du stade")
	gs.add_news("%s agrandit son stade : %d places." % [club.name, club.stadium_capacity])
	return {"ok": true}


static func invest_facilities(gs: GameState) -> Dictionary:
	var club: Club = gs.manager_club()
	if club == null:
		return {"ok": false, "error": "Club introuvable."}
	if club.facilities >= MAX_FACILITIES:
		return {"ok": false, "error": "Installations déjà au niveau maximal."}
	var cost := FACILITY_BASE_COST * (club.facilities + 1)
	if club.treasury < cost:
		return {"ok": false, "error": "Trésorerie insuffisante (%d M)." % int(cost / 1000000.0)}
	club.facilities += 1
	FinanceManager.apply_week(gs, club, 0, cost, "Investissement centre de formation")
	gs.add_news("%s investit dans ses installations (niveau %d)." % [club.name, club.facilities])
	return {"ok": true}


static func fire_manager(gs: GameState) -> Dictionary:
	var club: Club = gs.manager_club()
	if club == null:
		return {"ok": false, "error": "Club introuvable."}
	var current: StaffMember = _find_manager(gs, club)
	if current == null:
		return {"ok": false, "error": "Aucun manager en poste."}
	var indemnity := 200000 + current.skill * 3000
	if club.treasury < indemnity:
		return {"ok": false, "error": "Trésorerie insuffisante pour l'indemnité."}
	club.staff_ids.erase(current.id)
	gs.staff.erase(current.id)
	FinanceManager.apply_week(gs, club, 0, indemnity, "Indemnité de licenciement du manager")
	gs.add_news("%s licencie son manager %s." % [club.name, current.full_name()])
	return {"ok": true}


## Trois candidats générés (nom, âge, niveau, coût de signature).
static func manager_candidates(gs: GameState) -> Array:
	var nations: Array = []
	for nid in NameGenerator.nationality_ids():
		if nid != "international":
			nations.append(nid)
	var out: Array = []
	for i in 3:
		var names := NameGenerator.player_name(gs.rng, nations[gs.rng.randi_range(0, nations.size() - 1)])
		var skill := gs.rng.randi_range(45, 88)
		out.append({
			"name": "%s %s" % [names[0], names[1]],
			"age": gs.rng.randi_range(38, 62),
			"skill": skill,
			"cost": 100000 + skill * 5000,
		})
	return out


static func hire_manager(gs: GameState, candidate: Dictionary) -> Dictionary:
	var club: Club = gs.manager_club()
	if club == null:
		return {"ok": false, "error": "Club introuvable."}
	var cost := int(candidate.get("cost", 0))
	if club.treasury < cost:
		return {"ok": false, "error": "Trésorerie insuffisante pour la signature."}
	var current: StaffMember = _find_manager(gs, club)
	if current != null:
		club.staff_ids.erase(current.id)
		gs.staff.erase(current.id)
	var s := StaffMember.new()
	s.id = gs.new_id("S")
	var parts := str(candidate.get("name", "Manager Anonyme")).split(" ", false)
	s.first_name = str(parts[0]) if parts.size() > 0 else "Manager"
	s.last_name = " ".join(parts.slice(1)) if parts.size() > 1 else "Anonyme"
	s.role = "manager"
	s.age = int(candidate.get("age", 45))
	s.skill = int(candidate.get("skill", 50))
	s.experience = int(candidate.get("skill", 50))
	s.club_id = club.id
	gs.staff[s.id] = s
	club.staff_ids.append(s.id)
	FinanceManager.apply_week(gs, club, 0, cost, "Signature du manager %s" % s.full_name())
	gs.add_news("%s nomme %s manager (niveau %d)." % [club.name, s.full_name(), s.skill])
	return {"ok": true}


static func set_objective(gs: GameState, expectation: int) -> Dictionary:
	var club: Club = gs.manager_club()
	if club == null:
		return {"ok": false, "error": "Club introuvable."}
	club.expectation = clampi(expectation, 1, 20)
	gs.add_news("%s : le président fixe l'objectif top %d." % [club.name, club.expectation])
	return {"ok": true}


## Qualité du manager en poste (0,3 à 1,0) — pilote la fréquence des ajustements
## tactiques IA du club en mode président.
static func manager_skill(gs: GameState, club: Club) -> float:
	var current: StaffMember = _find_manager(gs, club)
	if current == null:
		return 0.3
	return clampf(current.skill / 100.0, 0.3, 1.0)


static func _find_manager(gs: GameState, club: Club) -> StaffMember:
	for sid in club.staff_ids:
		var s: StaffMember = gs.staff.get(str(sid))
		if s != null and s.role == "manager":
			return s
	return null
