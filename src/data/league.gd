class_name League
extends RefCounted

## Championnat : clubs, calendrier aller-retour, classement calculé
## automatiquement à partir des résultats.

var id := ""
var name := ""
var country := ""
var tier := 1
var club_ids: Array = []
var fixtures: Array = []
var current_round := 0
var table := {}


func init_table() -> void:
	table.clear()
	for cid in club_ids:
		table[cid] = {"p": 0, "w": 0, "d": 0, "l": 0, "gf": 0, "ga": 0, "pts": 0}


func apply_result(home_id: String, away_id: String, hg: int, ag: int) -> void:
	var th: Dictionary = table.get(home_id, {})
	var ta: Dictionary = table.get(away_id, {})
	if th.is_empty() or ta.is_empty():
		return
	th["p"] = int(th["p"]) + 1
	ta["p"] = int(ta["p"]) + 1
	th["gf"] = int(th["gf"]) + hg
	th["ga"] = int(th["ga"]) + ag
	ta["gf"] = int(ta["gf"]) + ag
	ta["ga"] = int(ta["ga"]) + hg
	if hg > ag:
		th["w"] = int(th["w"]) + 1
		ta["l"] = int(ta["l"]) + 1
		th["pts"] = int(th["pts"]) + 3
	elif hg < ag:
		ta["w"] = int(ta["w"]) + 1
		th["l"] = int(th["l"]) + 1
		ta["pts"] = int(ta["pts"]) + 3
	else:
		th["d"] = int(th["d"]) + 1
		ta["d"] = int(ta["d"]) + 1
		th["pts"] = int(th["pts"]) + 1
		ta["pts"] = int(ta["pts"]) + 1


func goal_difference(entry: Dictionary) -> int:
	return int(entry.get("gf", 0)) - int(entry.get("ga", 0))


func sorted_table() -> Array:
	var rows: Array = []
	for cid in table:
		var e: Dictionary = table[cid]
		rows.append({
			"club_id": cid, "p": int(e["p"]), "w": int(e["w"]), "d": int(e["d"]),
			"l": int(e["l"]), "gf": int(e["gf"]), "ga": int(e["ga"]),
			"gd": goal_difference(e), "pts": int(e["pts"]),
		})
	rows.sort_custom(func(a, b):
		if a["pts"] != b["pts"]:
			return a["pts"] > b["pts"]
		if a["gd"] != b["gd"]:
			return a["gd"] > b["gd"]
		if a["gf"] != b["gf"]:
			return a["gf"] > b["gf"]
		return str(a["club_id"]) < str(b["club_id"]))
	return rows


func position_of(club_id: String) -> int:
	var rows := sorted_table()
	for i in rows.size():
		if str(rows[i]["club_id"]) == club_id:
			return i + 1
	return -1


func is_finished() -> bool:
	return current_round >= fixtures.size()


func to_dict() -> Dictionary:
	return {
		"id": id, "name": name, "country": country, "tier": tier,
		"club_ids": club_ids.duplicate(), "fixtures": fixtures,
		"current_round": current_round, "table": table,
	}


static func from_dict(d: Dictionary) -> League:
	var l := League.new()
	l.id = str(d.get("id", ""))
	l.name = str(d.get("name", ""))
	l.country = str(d.get("country", ""))
	l.tier = int(d.get("tier", 1))
	l.club_ids = d.get("club_ids", []).duplicate()
	l.fixtures = d.get("fixtures", [])
	l.current_round = int(d.get("current_round", 0))
	l.table = d.get("table", {})
	return l
