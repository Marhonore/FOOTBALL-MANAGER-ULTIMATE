class_name Player
extends RefCounted

## Joueur : identité, attributs 1-100, état physique, contrat, statistiques.

const STAT_KEYS := [
	"matches", "minutes", "goals", "assists", "shots", "shots_on",
	"passes", "passes_ok", "duels", "duels_won", "interceptions",
	"tackles", "saves", "yellow", "red", "rating_sum",
]

var id := ""
var first_name := ""
var last_name := ""
var birth_year := 2000
var nationality := ""
var height_cm := 180
var foot := "Droit"
var main_position := "MC"
var secondary_positions: Array = []
var attributes := {}
var potential := 60
var personality := "Équilibré"
var morale := 70
var form := 60
var fatigue := 0
var injury_days := 0
var injury_desc := ""
var suspension_matches := 0
var yellows_this_season := 0
var value := 100000
var wage := 5000
var contract_end := 2028
var club_id := ""
var reputation := 40
var caps := 0
var intl_goals := 0
var retired := false
var season_stats := {}
var career_stats := {}
var history: Array = []


func _init() -> void:
	reset_stats(season_stats)
	reset_stats(career_stats)


static func reset_stats(dict: Dictionary) -> void:
	for key in STAT_KEYS:
		dict[key] = 0


func full_name() -> String:
	return first_name + " " + last_name


func age(current_season: int) -> int:
	return current_season - birth_year


func overall() -> int:
	return Attributes.overall_for(attributes, main_position)


func overall_at(position: String) -> int:
	return Attributes.overall_for(attributes, position)


func is_available() -> bool:
	return injury_days <= 0 and suspension_matches <= 0


func availability_label() -> String:
	if injury_days > 0:
		return "Blessé (%d j)" % injury_days
	if suspension_matches > 0:
		return "Suspendu (%d match)" % suspension_matches
	return "Disponible"


func season_rating() -> float:
	var matches := int(season_stats.get("matches", 0))
	if matches <= 0:
		return 0.0
	return float(season_stats.get("rating_sum", 0.0)) / matches


func add_season_to_history(season: int, club_id: String) -> void:
	var entry := {"season": season, "club_id": club_id}
	for key in STAT_KEYS:
		entry[key] = int(season_stats.get(key, 0))
	entry["rating"] = season_rating()
	history.append(entry)


func to_dict() -> Dictionary:
	return {
		"id": id, "first_name": first_name, "last_name": last_name,
		"caps": caps, "intl_goals": intl_goals,
		"birth_year": birth_year, "nationality": nationality,
		"height_cm": height_cm, "foot": foot,
		"main_position": main_position, "secondary_positions": secondary_positions,
		"attributes": attributes, "potential": potential,
		"personality": personality, "morale": morale, "form": form,
		"fatigue": fatigue, "injury_days": injury_days, "injury_desc": injury_desc,
		"suspension_matches": suspension_matches, "yellows_this_season": yellows_this_season,
		"value": value, "wage": wage, "contract_end": contract_end,
		"club_id": club_id, "reputation": reputation, "retired": retired,
		"season_stats": season_stats, "career_stats": career_stats,
		"history": history,
	}


static func from_dict(d: Dictionary) -> Player:
	var p := Player.new()
	p.id = str(d.get("id", ""))
	p.first_name = str(d.get("first_name", ""))
	p.last_name = str(d.get("last_name", ""))
	p.birth_year = int(d.get("birth_year", 2000))
	p.nationality = str(d.get("nationality", ""))
	p.height_cm = int(d.get("height_cm", 180))
	p.foot = str(d.get("foot", "Droit"))
	p.main_position = str(d.get("main_position", "MC"))
	p.secondary_positions = d.get("secondary_positions", []).duplicate()
	p.attributes = d.get("attributes", {}).duplicate()
	p.potential = int(d.get("potential", 60))
	p.personality = str(d.get("personality", "Équilibré"))
	p.morale = int(d.get("morale", 70))
	p.form = int(d.get("form", 60))
	p.fatigue = int(d.get("fatigue", 0))
	p.injury_days = int(d.get("injury_days", 0))
	p.injury_desc = str(d.get("injury_desc", ""))
	p.suspension_matches = int(d.get("suspension_matches", 0))
	p.yellows_this_season = int(d.get("yellows_this_season", 0))
	p.value = int(d.get("value", 0))
	p.wage = int(d.get("wage", 0))
	p.contract_end = int(d.get("contract_end", 2028))
	p.club_id = str(d.get("club_id", ""))
	p.reputation = int(d.get("reputation", 40))
	p.caps = int(d.get("caps", 0))
	p.intl_goals = int(d.get("intl_goals", 0))
	p.retired = bool(d.get("retired", false))
	p.season_stats = merge_stats(d.get("season_stats", {}))
	p.career_stats = merge_stats(d.get("career_stats", {}))
	p.history = d.get("history", []).duplicate()
	return p


static func merge_stats(source: Dictionary) -> Dictionary:
	var out := {}
	reset_stats(out)
	for key in STAT_KEYS:
		if source.has(key):
			out[key] = source[key]
	return out
