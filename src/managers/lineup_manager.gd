class_name LineupManager
extends RefCounted

## Sélection automatique du onze de départ et du banc.
## Règles strictes : 11 titulaires, exactement 1 gardien, pas de joueur
## blessé ni suspendu, pas de doublon.

const FORMATION := [
	"G", "DG", "DC", "DC", "DR", "MDC", "MC", "MC", "AG", "BU", "AD",
]

const BENCH_SLOTS := ["G", "DC", "MC", "MOC", "BU", "DG", "AD"]


static func pick_lineup(gs: GameState, club: Club) -> Dictionary:
	var available: Array = []
	for pid in club.squad:
		var p: Player = gs.players.get(pid)
		if p != null and not p.retired and p.is_available():
			available.append(p)
	available.sort_custom(func(a, b):
		return effective_rating(gs, a, a.main_position) > effective_rating(gs, b, b.main_position))

	var xi: Array = []
	var bench: Array = []
	var used := {}
	for slot in FORMATION:
		var best: Player = null
		var best_score := -1.0
		for p in available:
			if used.has(p.id):
				continue
			var score := effective_rating(gs, p, slot)
			if score > best_score:
				best_score = score
				best = p
		if best != null:
			used[best.id] = true
			xi.append(best.id)
	for slot in BENCH_SLOTS:
		var best: Player = null
		var best_score := -1.0
		for p in available:
			if used.has(p.id):
				continue
			var score := effective_rating(gs, p, slot)
			if score > best_score:
				best_score = score
				best = p
		if best != null:
			used[best.id] = true
			bench.append(best.id)
	return {"xi": xi, "bench": bench}


static func effective_rating(gs: GameState, p: Player, slot: String) -> float:
	var eval_slot := slot
	if not Attributes.POSITION_WEIGHTS.has(slot):
		eval_slot = p.main_position
	var fam := Attributes.familiarity(p.main_position, eval_slot)
	var eff := float(p.overall_at(eval_slot)) * fam
	eff *= 1.0 - (p.fatigue / 100.0) * 0.15
	eff *= 0.9 + (p.form / 100.0) * 0.2
	eff *= 0.95 + (p.morale / 100.0) * 0.1
	return eff
