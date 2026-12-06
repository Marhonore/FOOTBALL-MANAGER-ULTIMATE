class_name Club
extends RefCounted

## Club : identité, réputation, stade, budgets, effectif, staff, finances.

var id := ""
var name := ""
var short_name := ""
var city := ""
var country := ""
var color_primary := "#2ee6a8"
var color_secondary := "#101722"
var reputation := 50
var league_id := ""
var stadium_name := ""
var stadium_capacity := 15000
var ticket_price := 18
var treasury := 5000000
var transfer_budget := 2000000
var squad: Array = []
var staff_ids: Array = []
var finance_history: Array = []
var form: Array = []
var board_confidence := 60
var expectation := 8
var trophies: Array = []
var tactics := {}
var custom_lineup: Array = []
var tactic_presets := {}
var training := {}
var transfer_list: Array = []
var facilities := 0


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name,
		"facilities": facilities, "short_name": short_name, "city": city,
		"country": country, "color_primary": color_primary,
		"color_secondary": color_secondary, "reputation": reputation,
		"league_id": league_id, "stadium_name": stadium_name,
		"stadium_capacity": stadium_capacity, "ticket_price": ticket_price,
		"treasury": treasury, "transfer_budget": transfer_budget,
		"squad": squad.duplicate(), "staff_ids": staff_ids.duplicate(),
		"finance_history": finance_history.duplicate(), "form": form.duplicate(),
		"board_confidence": board_confidence, "expectation": expectation,
		"trophies": trophies.duplicate(),
		"tactics": tactics.duplicate(),
		"custom_lineup": custom_lineup.duplicate(),
		"tactic_presets": tactic_presets.duplicate(),
		"training": training.duplicate(),
		"transfer_list": transfer_list.duplicate(),
	}


static func from_dict(d: Dictionary) -> Club:
	var c := Club.new()
	c.id = str(d.get("id", ""))
	c.name = str(d.get("name", ""))
	c.short_name = str(d.get("short_name", ""))
	c.city = str(d.get("city", ""))
	c.country = str(d.get("country", ""))
	c.color_primary = str(d.get("color_primary", "#2ee6a8"))
	c.color_secondary = str(d.get("color_secondary", "#101722"))
	c.reputation = int(d.get("reputation", 50))
	c.facilities = int(d.get("facilities", 0))
	c.league_id = str(d.get("league_id", ""))
	c.stadium_name = str(d.get("stadium_name", ""))
	c.stadium_capacity = int(d.get("stadium_capacity", 15000))
	c.ticket_price = int(d.get("ticket_price", 18))
	c.treasury = int(d.get("treasury", 0))
	c.transfer_budget = int(d.get("transfer_budget", 0))
	c.squad = d.get("squad", []).duplicate()
	c.staff_ids = d.get("staff_ids", []).duplicate()
	c.finance_history = d.get("finance_history", []).duplicate()
	c.form = d.get("form", []).duplicate()
	c.board_confidence = int(d.get("board_confidence", 60))
	c.expectation = int(d.get("expectation", 8))
	c.trophies = d.get("trophies", []).duplicate()
	c.tactics = d.get("tactics", {}).duplicate()
	c.custom_lineup = d.get("custom_lineup", []).duplicate()
	c.tactic_presets = d.get("tactic_presets", {}).duplicate()
	c.training = d.get("training", {}).duplicate()
	c.transfer_list = d.get("transfer_list", []).duplicate()
	return c
