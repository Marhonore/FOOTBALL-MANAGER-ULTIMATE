class_name TrainingManager
extends RefCounted

## Entraînements hebdomadaires : focus par séance, intensité, effets réels sur
## attributs (plafonnés par le potentiel), fatigue, risque de blessure, forme,
## moral et cohésion. Les entraîneurs du club modulent la qualité des séances.

const FOCUSES := {
	"physique": ["endurance", "force", "vitesse", "acceleration"],
	"technique": ["controle", "technique", "dribble", "passe_courte"],
	"tactique": ["placement", "decisions", "anticipation", "collectif"],
	"defensive": ["tacles", "marquage", "jeu_aerien", "concentration"],
	"offensive": ["finition", "puissance_tir", "centres", "vision"],
	"coups_arretes": ["puissance_tir", "technique", "sang_froid", "centres"],
	"recuperation": [],
	"cohesion": [],
}

const INTENSITIES := {"legere": 0.6, "normale": 1.0, "intense": 1.5}

const DEFAULTS := {"focus": "equilibre", "intensity": "normale"}

const ATTRIBUTES_POOL := [
	"endurance", "force", "vitesse", "acceleration", "controle", "technique",
	"dribble", "passe_courte", "placement", "decisions", "anticipation",
	"collectif", "tacles", "marquage", "jeu_aerien", "concentration",
	"finition", "puissance_tir", "centres", "vision", "sang_froid",
]


static func default_training() -> Dictionary:
	return DEFAULTS.duplicate()


static func get_training(club: Club) -> Dictionary:
	var t: Dictionary = DEFAULTS.duplicate()
	if club.training != null and not club.training.is_empty():
		for key in DEFAULTS:
			if club.training.has(key):
				t[key] = club.training[key]
	return t


static func set_training(club: Club, t: Dictionary) -> Dictionary:
	var focus := str(t.get("focus", "equilibre"))
	if focus != "equilibre" and not FOCUSES.has(focus):
		return {"ok": false, "error": "Séance inconnue : %s" % focus}
	var intensity := str(t.get("intensity", "normale"))
	if not INTENSITIES.has(intensity):
		return {"ok": false, "error": "Intensité inconnue : %s" % intensity}
	club.training = {"focus": focus, "intensity": intensity}
	return {"ok": true}


static func coach_average(gs: GameState, club: Club) -> float:
	var total := 0.0
	var n := 0
	for sid in club.staff_ids:
		var s: StaffMember = gs.staff.get(str(sid))
		if s == null or not str(s.role).begins_with("coach"):
			continue
		total += float(s.skill)
		n += 1
	return (total / n) if n > 0 else 50.0


## Application hebdomadaire : gains d'attributs probabilistes (jamais garantis,
## plafonnés par le potentiel), fatigue, risque de blessure, forme, moral.
static func apply_weekly(gs: GameState) -> void:
	for cid in gs.clubs:
		var club: Club = gs.clubs[cid]
		var t := get_training(club)
		var intensity: float = INTENSITIES.get(str(t["intensity"]), 1.0)
		var focus := str(t["focus"])
		var coach := coach_average(gs, club)
		var attributes_target: Array = FOCUSES.get(focus, ATTRIBUTES_POOL)
		if focus == "equilibre":
			attributes_target = ATTRIBUTES_POOL
		for pid in club.squad:
			var p: Player = gs.players.get(str(pid))
			if p == null or p.retired or not p.is_available():
				continue
			var growth := 0.05 * intensity * (0.5 + coach / 100.0) * (1.0 + club.facilities * 0.06)
			if not attributes_target.is_empty() and gs.rng.randf() < growth:
				_raise_attribute(gs, p, attributes_target)
			var fatigue_delta := int(round(2.5 * intensity))
			p.fatigue = clampi(p.fatigue + fatigue_delta, 0, 99)
			if focus == "recuperation":
				p.fatigue = clampi(p.fatigue - 12, 0, 99)
				p.morale = clampi(p.morale + 1, 0, 100)
			if focus == "cohesion":
				p.morale = clampi(p.morale + 2, 0, 100)
			var injury_risk := 0.004 * intensity
			if gs.rng.randf() < injury_risk:
				p.injury_days = gs.rng.randi_range(4, 21)
				p.injury_desc = ["Entraînement : cuisse", "Entraînement : cheville", "Entraînement : dos"][gs.rng.randi_range(0, 2)]
				if str(cid) == str(gs.career.get("club_id", "")):
					gs.add_news("%s se blesse à l'entraînement (%s)." % [p.full_name(), p.injury_desc])
			elif gs.rng.randf() < 0.10 * intensity:
				p.form = clampi(p.form + 1, 0, 100)


static func _raise_attribute(gs: GameState, p: Player, pool: Array) -> void:
	var pool_use: Array = pool if not pool.is_empty() else ATTRIBUTES_POOL
	var key := str(pool_use[gs.rng.randi_range(0, pool_use.size() - 1)])
	var current := int(p.attributes.get(key, 45))
	var ceiling := maxi(p.potential, p.overall())
	if current >= ceiling:
		return
	p.attributes[key] = clampi(current + 1, 0, 100)
