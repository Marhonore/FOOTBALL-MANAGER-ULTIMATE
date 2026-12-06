class_name PlayerCareerManager
extends RefCounted

## Carrière joueur : le joueur humain est un joueur de son club. Sa place
## dans le onze (titulaire, banc, tribune) dépend uniquement de son niveau
## réel face à la concurrence — la sélection est automatique et identique à
## celle de tous les clubs (aucun traitement de faveur).
## Les propositions de contrat / transferts arrivent quand le contrat arrive
## à échéance ; le joueur décide.

const POSITIONS_LABELS := {
	"G": "Gardien", "DG": "Latéral gauche", "DC": "Défenseur central",
	"DR": "Latéral droit", "MDC": "Milieu défensif", "MC": "Milieu central",
	"MOC": "Milieu offensif", "AG": "Ailier gauche", "AD": "Ailier droit",
	"BU": "Buteur",
}


static func career_player(gs: GameState) -> Player:
	return gs.players.get(str(gs.career.get("player_id", "")))


static func create(gs: GameState, options: Dictionary) -> Dictionary:
	var required := ["player_name", "nationality", "position", "age", "club_id"]
	for key in required:
		if not options.has(key) or str(options[key]).strip_edges() == "":
			return {"ok": false, "error": "Champ manquant : %s" % key}
	var club: Club = gs.clubs.get(str(options["club_id"]))
	if club == null:
		return {"ok": false, "error": "Club inconnu."}
	var position := str(options["position"])
	if not Attributes.POSITIONS.has(position):
		return {"ok": false, "error": "Poste inconnu : %s" % position}
	var nation := str(options["nationality"])
	if not NameGenerator.nationality_ids().has(nation):
		return {"ok": false, "error": "Nationalité inconnue."}
	var age := clampi(int(options["age"]), 16, 21)

	var squad_level := 0.0
	var n := 0
	for pid in club.squad:
		var q: Player = gs.players.get(str(pid))
		if q != null:
			squad_level += q.overall()
			n += 1
	var level := clampf((squad_level / n if n > 0 else 50.0) - 6.0, 25.0, 80.0)

	var p := PlayerGenerator.generate_player(gs, nation, age, level)
	var raw := str(options["player_name"]).strip_edges()
	var parts := raw.split(" ", false)
	if parts.size() >= 2:
		p.first_name = str(parts[0])
		p.last_name = " ".join(parts.slice(1))
	else:
		p.last_name = raw
	p.main_position = position
	p.secondary_positions = Attributes.secondary_positions(position)
	p.contract_end = gs.season + 2
	p.wage = PlayerGenerator.suggested_wage(p)
	p.value = PlayerGenerator.market_value(p, gs.season)
	p.club_id = club.id
	gs.players[p.id] = p
	club.squad.append(p.id)
	gs.career = {
		"mode": "joueur",
		"player_id": p.id,
		"club_id": club.id,
		"name": p.full_name(),
		"start_season": gs.season,
		"player_offers": [],
	}
	gs.add_news("%s (%d ans, %s) signe à %s." % [p.full_name(), age, str(POSITIONS_LABELS.get(position, position)), club.name])
	return {"ok": true, "player": p, "club": club}


## Appelé chaque semaine en mode joueur : quand le contrat arrive à échéance,
## des propositions arrivent (prolongation + intérêts d'autres clubs).
static func process_weekly(gs: GameState) -> void:
	var p := career_player(gs)
	if p == null or p.retired:
		return
	if int(p.contract_end) > gs.season:
		return
	if not gs.career.get("player_offers", []).is_empty():
		return
	var current: Club = gs.player_club(p)
	var offers: Array = []
	if current != null:
		offers.append({
			"kind": "prolongation", "club_id": current.id, "club_name": current.name,
			"fee": 0, "wage": PlayerGenerator.suggested_wage(p) + gs.rng.randi_range(0, 800),
			"years": gs.rng.randi_range(2, 3),
		})
	var interested: Array = []
	var min_rep := (current.reputation - 5) if current != null else 0
	for cid in gs.clubs:
		var c: Club = gs.clubs[cid]
		if current != null and c.id == current.id:
			continue
		if c.reputation < min_rep:
			continue
		if c.squad.size() >= TransferManager.MAX_SQUAD:
			continue
		interested.append(c)
	gs.rng_shuffle(interested)
	var fee := 0 if current == null else TransferManager.ask_price(p, gs.season)
	for i in mini(2, interested.size()):
		var buyer: Club = interested[i]
		offers.append({
			"kind": "transfert", "club_id": buyer.id, "club_name": buyer.name,
			"fee": fee,
			"wage": PlayerGenerator.suggested_wage(p) + gs.rng.randi_range(500, 2500),
			"years": gs.rng.randi_range(2, 4),
		})
	gs.career["player_offers"] = offers
	if not offers.is_empty():
		gs.add_news("%s : des propositions de contrat sont sur la table." % p.full_name())


static func accept_offer(gs: GameState, index: int) -> Dictionary:
	var offers: Array = gs.career.get("player_offers", [])
	if index < 0 or index >= offers.size():
		return {"ok": false, "error": "Offre introuvable."}
	var offer: Dictionary = offers[index]
	var p := career_player(gs)
	if p == null:
		return {"ok": false, "error": "Joueur introuvable."}
	if str(offer["kind"]) == "prolongation":
		p.contract_end = gs.season + int(offer["years"])
		p.wage = int(offer["wage"])
	else:
		var buyer: Club = gs.clubs.get(str(offer["club_id"]))
		if buyer == null:
			return {"ok": false, "error": "Club introuvable."}
		TransferManager._execute_transfer(gs, buyer, p, int(offer["fee"]), int(offer["wage"]), gs.season + int(offer["years"]))
		gs.career["club_id"] = buyer.id
	gs.career["player_offers"] = []
	gs.add_news("%s s'engage avec %s jusqu'en %d." % [p.full_name(), str(offer["club_name"]), int(p.contract_end)])
	return {"ok": true}
