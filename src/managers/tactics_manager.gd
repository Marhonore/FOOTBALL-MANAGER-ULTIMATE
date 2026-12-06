class_name TacticsManager
extends RefCounted

## Tactiques : 7 formations, consignes collectives réellement utilisées par
## le moteur de match, plans sauvegardés, onze manuel avec validation.

const FORMATIONS := {
	"4-3-3": ["G", "DG", "DC", "DC", "DR", "MDC", "MC", "MOC", "AG", "BU", "AD"],
	"4-2-3-1": ["G", "DG", "DC", "DC", "DR", "MDC", "MDC", "MOC", "AG", "AD", "BU"],
	"4-4-2": ["G", "DG", "DC", "DC", "DR", "MC", "MC", "AG", "AD", "BU", "BU"],
	"3-5-2": ["G", "DC", "DC", "DC", "DG", "DR", "MDC", "MC", "MOC", "BU", "BU"],
	"3-4-3": ["G", "DC", "DC", "DC", "DG", "DR", "MC", "MC", "AG", "AD", "BU"],
	"5-3-2": ["G", "DG", "DC", "DC", "DC", "DR", "MDC", "MC", "MC", "BU", "BU"],
	"4-1-4-1": ["G", "DG", "DC", "DC", "DR", "MDC", "MC", "MC", "AG", "AD", "BU"],
}

const BLOCKS := ["bas", "moyen", "haut"]

const DEFAULTS := {
	"formation": "4-3-3", "mentality": 50, "pressing": 50,
	"directness": 50, "line": "moyen",
}

const MAX_PRESETS := 3


static func default_tactics() -> Dictionary:
	return DEFAULTS.duplicate()


static func get_tactics(club: Club) -> Dictionary:
	var t: Dictionary = DEFAULTS.duplicate()
	if club.tactics != null and not club.tactics.is_empty():
		for key in DEFAULTS:
			if club.tactics.has(key):
				t[key] = club.tactics[key]
	return t


static func slots_for(club: Club) -> Array:
	return FORMATIONS.get(str(get_tactics(club)["formation"]), FORMATIONS["4-3-3"]).duplicate()


static func set_tactics(club: Club, t: Dictionary) -> Dictionary:
	var formation := str(t.get("formation", "4-3-3"))
	if not FORMATIONS.has(formation):
		return {"ok": false, "error": "Formation inconnue : %s" % formation}
	var line := str(t.get("line", "moyen"))
	if not line in BLOCKS:
		return {"ok": false, "error": "Bloc défensif inconnu : %s" % line}
	club.tactics = {
		"formation": formation,
		"mentality": clampi(int(t.get("mentality", 50)), 0, 100),
		"pressing": clampi(int(t.get("pressing", 50)), 0, 100),
		"directness": clampi(int(t.get("directness", 50)), 0, 100),
		"line": line,
	}
	return {"ok": true}


static func save_preset(club: Club, slot: int) -> Dictionary:
	if slot < 0 or slot >= MAX_PRESETS:
		return {"ok": false, "error": "Emplacement de plan invalide."}
	club.tactic_presets[str(slot)] = get_tactics(club)
	return {"ok": true}


static func load_preset(club: Club, slot: int) -> Dictionary:
	var preset: Dictionary = club.tactic_presets.get(str(slot), {})
	if preset.is_empty():
		return {"ok": false, "error": "Aucun plan sauvegardé dans cet emplacement."}
	return set_tactics(club, preset)


## Valide et complète un onze manuel : les postes invalides, indisponibles ou
## en doublon sont remplacés par le meilleur joueur disponible pour le slot.
static func validate_custom_lineup(gs: GameState, club: Club, custom: Array) -> Array:
	var formation_slots := slots_for(club)
	var available: Array = []
	for pid in club.squad:
		var p: Player = gs.players.get(str(pid))
		if p != null and not p.retired and p.is_available():
			available.append(p)
	var used := {}
	var out: Array = []
	for i in formation_slots.size():
		var pid := ""
		if i < custom.size():
			var candidate := str(custom[i])
			var p: Player = gs.players.get(candidate)
			if p != null and not p.retired and p.is_available() and not used.has(candidate):
				pid = candidate
				used[candidate] = true
		out.append(pid)
	for i in formation_slots.size():
		if out[i] != "":
			continue
		var best: Player = null
		var best_score := -1.0
		for p in available:
			if used.has(p.id):
				continue
			var score := LineupManager.effective_rating(gs, p, str(formation_slots[i]))
			if score > best_score:
				best_score = score
				best = p
		if best != null:
			used[best.id] = true
			out[i] = best.id
	return out


static func clear_custom_lineup(club: Club) -> void:
	club.custom_lineup = []


## Les clubs de l'IA ajustent occasionnellement leurs consignes.
static func ai_tweaks(gs: GameState) -> void:
	var mode := gs.career_mode()
	var career_club_id := str(gs.career.get("club_id", ""))
	for cid in gs.clubs:
		var is_career_club: bool = cid == career_club_id
		if is_career_club and mode == "manager":
			continue
		var chance := 0.10
		if is_career_club:
			chance = 0.03 + PresidentManager.manager_skill(gs, gs.clubs[cid]) * 0.12
		if gs.rng.randf() > chance:
			continue
		var club: Club = gs.clubs[cid]
		var t := get_tactics(club)
		t["mentality"] = clampi(int(t["mentality"]) + gs.rng.randi_range(-12, 12), 10, 90)
		t["pressing"] = clampi(int(t["pressing"]) + gs.rng.randi_range(-10, 10), 10, 90)
		if gs.rng.randf() < 0.3:
			var names: Array = FORMATIONS.keys()
			t["formation"] = str(names[gs.rng.randi_range(0, names.size() - 1)])
		set_tactics(club, t)
