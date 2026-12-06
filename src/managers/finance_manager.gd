class_name FinanceManager
extends RefCounted

## Finances : recettes de match, droits TV, sponsors, salaires hebdomadaires,
## trésorerie et historique financier par club.

const WEEKS_PER_SEASON := 38


static func process_matchday(gs: GameState, club: Club, is_home: bool, result: Dictionary) -> void:
	var revenue := 0
	var detail := ""
	if is_home:
		var attendance := estimate_attendance(gs, club)
		revenue = attendance * club.ticket_price
		detail = "Recettes de billetterie : %d spectateurs" % attendance
	else:
		var hg := int(result["hg"]) if str(result["home_id"]) == club.id else int(result["ag"])
		var ag := int(result["ag"]) if str(result["home_id"]) == club.id else int(result["hg"])
		revenue = int(club.reputation * 2500.0 + gs.rng.randf_range(0.0, 40000.0))
		detail = "Déplacement (résultat %d-%d)" % [hg, ag]
	apply_week(gs, club, revenue, 0, detail)


static func apply_week(gs: GameState, club: Club, revenue: int, expenses: int, detail: String) -> void:
	club.treasury += revenue - expenses
	club.finance_history.append({
		"week": gs.week, "season": gs.season, "revenue": revenue,
		"expenses": expenses, "net": revenue - expenses, "detail": detail,
	})
	if club.finance_history.size() > 52:
		club.finance_history.pop_front()


static func estimate_attendance(gs: GameState, club: Club) -> int:
	var league: League = gs.leagues.get(club.league_id)
	var position := club.reputation
	if league != null:
		position = league.position_of(club.id)
		if position <= 0:
			position = 10
	var popularity := clampf(0.45 + (club.reputation / 200.0) - (position / 80.0), 0.3, 0.99)
	var attendance := int(club.stadium_capacity * popularity * gs.rng.randf_range(0.9, 1.05))
	return clampi(attendance, 500, club.stadium_capacity)


static func weekly_broadcast(gs: GameState) -> void:
	for cid in gs.clubs:
		var club: Club = gs.clubs[cid]
		var league: League = gs.leagues.get(club.league_id)
		var tv := int(club.reputation * 900.0)
		var sponsor := int(club.reputation * 600.0)
		if league != null and league.tier == 1:
			var pos := league.position_of(club.id)
			if pos > 0:
				tv += (league.club_ids.size() - pos) * 3000
		var wage_week := PlayerManager.squad_wage_bill(gs, club) / WEEKS_PER_SEASON
		var upkeep := int(club.stadium_capacity * 1.5) + 8000
		apply_week(gs, club, tv + sponsor, wage_week + upkeep, "Droits TV, sponsoring, salaires")


static func season_reset(gs: GameState) -> void:
	for cid in gs.clubs:
		var club: Club = gs.clubs[cid]
		club.transfer_budget = clampi(int(club.treasury * 0.35), 0, 200000000)
		if club.treasury < -2000000:
			gs.add_news("%s traverse une crise financière (trésorerie : %s)." % [club.name, money_label(club.treasury)])


static func money_label(amount: int) -> String:
	if absi(amount) >= 1000000:
		return "%.1f M€" % (amount / 1000000.0)
	return "%d k€" % (amount / 1000)
