class_name TransferManager
extends RefCounted

## Marché des transferts : fenêtres, offres avec respect strict des budgets
## et contrats, recrutement/ventes des clubs IA, prolongations, résiliations,
## agents libres. Journal complet dans gs.transfers.
## Non implémenté volontairement (Phase 2) : prêts, précontrats, clauses,
## commissions d'agents — état indiqué dans docs/ROADMAP.md.

const MAX_SQUAD := 26
const MIN_SQUAD := 16
const SUMMER_WINDOW := [1, 4]
const WINTER_WINDOW := [14, 17]
const RELEASE_WEEKS_COST := 13
const TRANSFER_LOG_LIMIT := 300


static func window_open(gs: GameState) -> bool:
	var w := int(gs.week - 1) % 52 + 1
	return (w >= SUMMER_WINDOW[0] and w <= SUMMER_WINDOW[1]) \
		or (w >= WINTER_WINDOW[0] and w <= WINTER_WINDOW[1])


static func window_label(gs: GameState) -> String:
	return "Fenêtre ouverte" if window_open(gs) else "Fenêtre fermée (agents libres uniquement)"


## Prix demandé par un club IA : fonction de la valeur, de l'âge et de la
## durée de contrat restante.
static func ask_price(p: Player, season: int) -> int:
	var years_left := p.contract_end - season
	var factor := 1.0
	if p.age(season) <= 23:
		factor += 0.25
	elif p.age(season) >= 31:
		factor -= 0.2
	if years_left <= 0:
		factor = 0.0
	elif years_left == 1:
		factor *= 0.7
	return int(float(p.value) * factor)


## Salaire demandé par le joueur : réputation et prestige du club acheteur.
static func wage_ask(gs: GameState, p: Player, buyer: Club) -> int:
	var rep_factor := 1.2 + clampf((p.reputation - buyer.reputation) / 200.0, -0.2, 0.6)
	return int(float(p.wage) * rep_factor)


static func make_offer(gs: GameState, buyer: Club, p: Player, fee: int, wage: int) -> Dictionary:
	if buyer == null or p == null:
		return {"ok": false, "error": "Club ou joueur introuvable."}
	if p.retired:
		return {"ok": false, "error": "%s est retraité." % p.last_name}
	if not window_open(gs) and str(p.club_id) != "":
		return {"ok": false, "error": "Fenêtre de transferts fermée."}
	if str(p.club_id) == buyer.id:
		return {"ok": false, "error": "%s joue déjà ici." % p.last_name}
	if buyer.squad.size() >= MAX_SQUAD:
		return {"ok": false, "error": "Effectif plein (maximum %d)." % MAX_SQUAD}
	if fee > buyer.transfer_budget:
		return {"ok": false, "error": "Offre de %s au-dessus du budget de transfert (%s)." % [FinanceManager.money_label(fee), FinanceManager.money_label(buyer.transfer_budget)]}
	var seller: Club = gs.clubs.get(str(p.club_id))
	if seller != null:
		if seller.id != buyer.id and seller.squad.size() <= MIN_SQUAD:
			return {"ok": false, "error": "%s refuse de vendre : effectif trop réduit." % seller.name}
		var ask := ask_price(p, gs.season)
		if fee < ask:
			return {"ok": false, "error": "%s refuse : demande au moins %s." % [seller.name, FinanceManager.money_label(ask)]}
	else:
		if fee > 0:
			return {"ok": false, "error": "Joueur libre : l'indemnité doit être de 0."}
	if wage < int(float(p.wage) * 1.05):
		return {"ok": false, "error": "%s exige au moins %s/semaine." % [p.last_name, FinanceManager.money_label(int(float(p.wage) * 1.05))]}
	_execute_transfer(gs, buyer, p, fee, wage, p.contract_end)
	return {"ok": true}


static func _execute_transfer(gs: GameState, buyer: Club, p: Player, fee: int, wage: int, contract_end: int) -> void:
	var seller: Club = gs.clubs.get(str(p.club_id))
	if seller != null:
		seller.squad.erase(p.id)
		seller.treasury += fee
		seller.transfer_budget += int(fee / 2.0)
		seller.transfer_list.erase(p.id)
		if seller.custom_lineup.has(p.id):
			seller.custom_lineup.erase(p.id)
	buyer.squad.append(p.id)
	buyer.transfer_budget -= fee
	buyer.treasury -= fee
	p.club_id = buyer.id
	p.wage = wage
	p.morale = clampi(p.morale + 10, 0, 100)
	gs.transfers.append({
		"season": gs.season, "week": gs.week, "player_id": p.id,
		"player_name": p.full_name(), "from": seller.name if seller != null else "Agents libres",
		"to": buyer.name, "fee": fee, "wage": wage,
	})
	if gs.transfers.size() > TRANSFER_LOG_LIMIT:
		gs.transfers.pop_front()
	if fee >= 1500000 or (seller != null and seller.reputation >= 65):
		gs.add_news("Transfert : %s quitte %s pour %s (%s)." % [p.full_name(), seller.name if seller != null else "agents libres", buyer.name, FinanceManager.money_label(fee)])


static func renew_contract(gs: GameState, p: Player, years: int, wage: int) -> Dictionary:
	var club := gs.player_club(p)
	if club == null:
		return {"ok": false, "error": "%s n'a pas de club." % p.last_name}
	if years < 1 or years > 5:
		return {"ok": false, "error": "Durée invalide (1 à 5 ans)."}
	if wage < int(float(p.wage) * 1.05):
		return {"ok": false, "error": "%s exige au moins %s/semaine." % [p.last_name, FinanceManager.money_label(int(float(p.wage) * 1.05))]}
	p.contract_end = gs.season + years
	p.wage = wage
	p.morale = clampi(p.morale + 5, 0, 100)
	gs.add_news("%s prolonge son contrat avec %s jusqu'en %d." % [p.full_name(), club.name, p.contract_end])
	return {"ok": true}


static func release_player(gs: GameState, p: Player) -> Dictionary:
	var club := gs.player_club(p)
	if club == null:
		return {"ok": false, "error": "%s n'a pas de club." % p.last_name}
	if club.squad.size() <= MIN_SQUAD:
		return {"ok": false, "error": "Effectif trop réduit pour résilier (minimum %d)." % MIN_SQUAD}
	var cost := p.wage * RELEASE_WEEKS_COST
	club.treasury -= cost
	club.squad.erase(p.id)
	club.transfer_list.erase(p.id)
	if club.custom_lineup.has(p.id):
		club.custom_lineup.erase(p.id)
	p.club_id = ""
	p.contract_end = gs.season
	gs.add_news("%s résilie son contrat avec %s (indemnité %s)." % [p.full_name(), club.name, FinanceManager.money_label(cost)])
	return {"ok": true, "cost": cost}


static func accept_offer(gs: GameState, index: int) -> Dictionary:
	if index < 0 or index >= gs.incoming_offers.size():
		return {"ok": false, "error": "Offre introuvable."}
	var offer: Dictionary = gs.incoming_offers[index]
	var p: Player = gs.players.get(str(offer.get("player_id", "")))
	var buyer: Club = gs.clubs.get(str(offer.get("from_id", "")))
	if p == null or buyer == null:
		gs.incoming_offers.remove_at(index)
		return {"ok": false, "error": "Offre caduque."}
	_execute_transfer(gs, buyer, p, int(offer["fee"]), int(offer["wage"]), gs.season + gs.rng.randi_range(2, 4))
	gs.incoming_offers.remove_at(index)
	return {"ok": true}


static func reject_offer(gs: GameState, index: int) -> void:
	if index >= 0 and index < gs.incoming_offers.size():
		gs.incoming_offers.remove_at(index)


static func toggle_transfer_list(gs: GameState, p: Player) -> bool:
	var club := gs.player_club(p)
	if club == null:
		return false
	if club.transfer_list.has(p.id):
		club.transfer_list.erase(p.id)
		return false
	club.transfer_list.append(p.id)
	return true


## Semaine type du marché : offres entrantes sur les joueurs listés du manager
## (expirent après ~3 semaines), listing de joueurs de complément par les IA,
## acceptation ou refus d'offres entre clubs IA, et recrutement.
static func process_weekly(gs: GameState) -> void:
	_expire_offers(gs)
	_ai_incoming_offers(gs)
	_ai_accept_offers(gs)
	_ai_list_players(gs)
	_ai_recruit(gs)


## Les clubs IA mettent en vente leurs joueurs de complément quand l'effectif
## est large, ce qui alimente le marché et fait circuler les joueurs.
static func _ai_list_players(gs: GameState) -> void:
	var manager_club_id := str(gs.career.get("club_id", ""))
	for cid in gs.clubs:
		if cid == manager_club_id:
			continue
		var club: Club = gs.clubs[cid]
		if club.squad.size() <= 22 or gs.rng.randf() > 0.12:
			continue
		var weakest: Player = null
		for pid in club.squad:
			var p: Player = gs.players.get(str(pid))
			if p == null or p.retired or club.transfer_list.has(p.id):
				continue
			if weakest == null or p.overall() < weakest.overall():
				weakest = p
		if weakest != null and weakest.overall() < club.reputation:
			club.transfer_list.append(weakest.id)


## Les clubs IA vendent les joueurs listés lorsqu'une offre tient la route.
static func _ai_accept_offers(gs: GameState) -> void:
	var manager_club_id := str(gs.career.get("club_id", ""))
	for i in range(gs.incoming_offers.size() - 1, -1, -1):
		var offer: Dictionary = gs.incoming_offers[i]
		var p: Player = gs.players.get(str(offer.get("player_id", "")))
		var seller: Club = gs.clubs.get(str(p.club_id)) if p != null else null
		if p == null or seller == null or seller.id == manager_club_id:
			continue
		if not seller.transfer_list.has(p.id):
			gs.incoming_offers.remove_at(i)
			continue
		if gs.rng.randf() < 0.4:
			var buyer: Club = gs.clubs.get(str(offer.get("from_id", "")))
			if buyer != null and buyer.squad.size() < MAX_SQUAD:
				_execute_transfer(gs, buyer, p, int(offer["fee"]), int(offer["wage"]), gs.season + gs.rng.randi_range(2, 4))
			gs.incoming_offers.remove_at(i)


static func _expire_offers(gs: GameState) -> void:
	var kept: Array = []
	for offer in gs.incoming_offers:
		if int(offer.get("expires_week", gs.week)) >= gs.week:
			kept.append(offer)
	gs.incoming_offers = kept


static func _ai_incoming_offers(gs: GameState) -> void:
	var manager_club_id := str(gs.career.get("club_id", ""))
	for cid in gs.clubs:
		if cid == manager_club_id:
			continue
		var club: Club = gs.clubs[cid]
		if club.squad.size() >= MAX_SQUAD or not window_open(gs):
			continue
		for pid in club.transfer_list.duplicate():
			if gs.incoming_offers.size() >= 12:
				return
			var p: Player = gs.players.get(str(pid))
			if p == null or p.retired:
				continue
			if gs.rng.randf() > 0.25:
				continue
			var fee := int(float(ask_price(p, gs.season)) * gs.rng.randf_range(0.9, 1.25))
			var buyer := _pick_buyer(gs, club, p, fee)
			if buyer == null:
				continue
			gs.incoming_offers.append({
				"player_id": p.id, "player_name": p.full_name(),
				"from": buyer.name, "from_id": buyer.id, "fee": fee,
				"wage": wage_ask(gs, p, buyer),
				"expires_week": gs.week + 3,
			})
			gs.add_news("Offre de %s pour %s (%s)." % [buyer.name, p.full_name(), FinanceManager.money_label(fee)])


static func _pick_buyer(gs: GameState, seller: Club, p: Player, fee: int) -> Club:
	var candidates: Array = []
	for cid in gs.clubs:
		var c: Club = gs.clubs[cid]
		if c.id == seller.id or c.squad.size() >= MAX_SQUAD:
			continue
		if c.transfer_budget < fee:
			continue
		if p.reputation > c.reputation + 25:
			continue
		candidates.append(c)
	if candidates.is_empty():
		return null
	return candidates[gs.rng.randi_range(0, candidates.size() - 1)]


static func _ai_recruit(gs: GameState) -> void:
	for cid in gs.clubs:
		var club: Club = gs.clubs[cid]
		if club.squad.size() >= MAX_SQUAD:
			continue
		if gs.rng.randf() > 0.30:
			continue
		var target := _find_target(gs, club)
		if target == null:
			continue
		var fee := ask_price(target, gs.season) if str(target.club_id) != "" else 0
		var wage := wage_ask(gs, target, club)
		var can_buy := fee <= club.transfer_budget and (window_open(gs) or str(target.club_id) == "")
		if not can_buy:
			continue
		if str(target.club_id) != "":
			var seller: Club = gs.clubs.get(str(target.club_id))
			if seller != null and seller.squad.size() <= MIN_SQUAD:
				continue
		if gs.rng.randf() < 0.6:
			_execute_transfer(gs, club, target, fee, wage, gs.season + gs.rng.randi_range(2, 4))


static func _find_target(gs: GameState, club: Club) -> Player:
	var candidates: Array = []
	for pid in gs.players:
		var p: Player = gs.players[pid]
		if p.retired or str(p.club_id) == club.id:
			continue
		if p.overall() > club.reputation + 5:
			continue
		if gs.rng.randf() > 0.02:
			continue
		candidates.append(p)
	if candidates.is_empty():
		return null
	return candidates[gs.rng.randi_range(0, candidates.size() - 1)]
