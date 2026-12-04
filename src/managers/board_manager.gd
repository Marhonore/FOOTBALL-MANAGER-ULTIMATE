class_name BoardManager
extends RefCounted

## Direction du club : objectifs, confiance du board, pression sur le manager.
## Phase 1 : confiance et alertes. Licenciement complet : Phase 2 (état
## indiqué dans docs/ROADMAP.md).

const DIFFICULTY_EXPECTATIONS := {
	"debutant": {"target_pos": 10, "confidence_base": 70},
	"normal": {"target_pos": 6, "confidence_base": 60},
	"expert": {"target_pos": 3, "confidence_base": 50},
}


static func set_objective(gs: GameState, club: Club) -> void:
	var difficulty := str(gs.career.get("difficulty", "normal"))
	var expectation: Dictionary = DIFFICULTY_EXPECTATIONS.get(difficulty, DIFFICULTY_EXPECTATIONS["normal"])
	if club.reputation >= 70:
		club.expectation = mini(int(expectation["target_pos"]), 3)
	elif club.reputation >= 55:
		club.expectation = mini(int(expectation["target_pos"]), 6)
	else:
		club.expectation = maxi(int(expectation["target_pos"]), 10)
	club.board_confidence = int(expectation["confidence_base"])
	gs.career["board_confidence"] = club.board_confidence


static func objective_text(gs: GameState) -> String:
	var club := gs.manager_club()
	if club == null:
		return ""
	return "Terminer dans le top %d de %s." % [club.expectation, str(gs.leagues.get(club.league_id, League.new()).name)]


static func weekly_review(gs: GameState) -> void:
	FinanceManager.weekly_broadcast(gs)
	PlayerManager.weekly_recovery(gs)
	TrainingManager.apply_weekly(gs)
	TransferManager.process_weekly(gs)
	TacticsManager.ai_tweaks(gs)
	var club := gs.manager_club()
	if club == null:
		return
	var league: League = gs.leagues.get(club.league_id)
	if league == null:
		return
	var position := league.position_of(club.id)
	if position <= 0:
		return
	var rounds_played := league.current_round
	if rounds_played < 3:
		return
	var delta := club.expectation - position
	if delta >= 2:
		club.board_confidence = clampi(club.board_confidence + 2, 0, 100)
	elif delta <= -3:
		club.board_confidence = clampi(club.board_confidence - 3, 0, 100)
		if club.board_confidence <= 25 and rounds_played % 5 == 0:
			gs.add_news("Le conseil d'administration de %s s'impatiente : objectif top %d, position actuelle %d." % [club.name, club.expectation, position])
	elif club.board_confidence < 60:
		club.board_confidence = clampi(club.board_confidence + 1, 0, 100)
	gs.career["board_confidence"] = club.board_confidence
