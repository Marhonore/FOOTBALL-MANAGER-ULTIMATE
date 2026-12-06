class_name CareerManager
extends RefCounted

## Création et progression de carrière de manager.

const DIFFICULTY_LIST := ["debutant", "normal", "expert"]
const DIPLOMAS := {
	"aucun": {"reputation": 0, "label": "Aucun diplôme"},
	"brevet": {"reputation": 5, "label": "Brevet d'entraîneur"},
	"pro": {"reputation": 12, "label": "Diplôme pro"},
	"elite": {"reputation": 20, "label": "Licence elite"},
}
const EXPERIENCE_LEVELS := {
	"amateur": {"reputation": 0, "label": "Débutant amateur"},
	"adjoint": {"reputation": 8, "label": "Adjoint (D2)"},
	"pro": {"reputation": 18, "label": "Manager pro (D1)"},
}


static func available_clubs(gs: GameState) -> Array:
	var out: Array = []
	for cid in gs.clubs:
		out.append(gs.clubs[cid])
	out.sort_custom(func(a, b):
		if a.country != b.country:
			return a.country < b.country
		return a.reputation > b.reputation)
	return out


static func create_career(gs: GameState, options: Dictionary) -> Dictionary:
	var required := ["manager_name", "nationality", "age", "difficulty", "club_id"]
	for key in required:
		if not options.has(key) or str(options[key]).strip_edges() == "":
			return {"ok": false, "error": "Champ manquant : %s" % key}
	var club: Club = gs.clubs.get(str(options["club_id"]))
	if club == null:
		return {"ok": false, "error": "Club inconnu."}
	var difficulty := str(options["difficulty"])
	if not difficulty in DIFFICULTY_LIST:
		return {"ok": false, "error": "Difficulté inconnue."}

	var modifier: Dictionary = WorldGenerator.DIFFICULTY_MODIFIERS[difficulty]
	var rep := clampi(club.reputation + int(modifier["reputation_bonus"])
		+ int(DIPLOMAS.get(str(options.get("diploma", "brevet")), DIPLOMAS["brevet"])["reputation"]) / 2
		+ int(EXPERIENCE_LEVELS.get(str(options.get("experience", "amateur")), EXPERIENCE_LEVELS["amateur"])["reputation"]) / 2,
		5, 95)

	gs.career = {
		"manager_name": str(options["manager_name"]).strip_edges(),
		"nationality": str(options["nationality"]),
		"age": clampi(int(options["age"]), 25, 70),
		"difficulty": difficulty,
		"club_id": club.id,
		"reputation": rep,
		"diploma": str(options.get("diploma", "brevet")),
		"experience": str(options.get("experience", "amateur")),
		"start_season": gs.season,
		"board_confidence": club.board_confidence,
	}

	club.transfer_budget = int(club.transfer_budget * float(modifier["budget"]))
	club.treasury = int(club.treasury * float(modifier["budget"]))
	BoardManager.set_objective(gs, club)
	gs.add_news("%s est nommé manager de %s." % [str(gs.career["manager_name"]), club.name])
	return {"ok": true, "club": club}


static func advance_round(gs: GameState, defer_manager := false) -> Dictionary:
	if gs.career.is_empty():
		return {"error": "Aucune carrière active."}
	if gs.career_mode() == "joueur":
		PlayerCareerManager.process_weekly(gs)
	return CompetitionManager.play_round(gs, defer_manager)
