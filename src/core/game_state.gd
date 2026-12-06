class_name GameState
extends RefCounted

## État central du jeu : monde, date, RNG déterministe, carrière, actualités.
## Aucun autoload : l'état est instancié par l'UI ou par les tests, ce qui
## garantit des simulations 100 % déterministes et testables.

const SAVE_VERSION := 1
const START_SEASON := 2026

var rng := RandomNumberGenerator.new()
var players := {}
var clubs := {}
var leagues := {}
var staff := {}
var career := {}
var news: Array = []
var history: Array = []
var season := START_SEASON
var week := 1
var id_counters := {}
var season_finished := false
var transfers: Array = []
var incoming_offers: Array = []
var cups := {}
var live_match := {}
var national_teams := {}


func new_id(prefix: String) -> String:
	var n := int(id_counters.get(prefix, 0)) + 1
	id_counters[prefix] = n
	return "%s%06d" % [prefix, n]


## Mélange déterministe piloté par le RNG de la partie.
func rng_shuffle(arr: Array) -> Array:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
	return arr


func add_news(text: String) -> void:
	news.push_front({"week": week, "season": season, "text": text})
	if news.size() > 120:
		news.resize(120)


func get_player(pid: String) -> Player:
	return players.get(pid)


func get_club(cid: String) -> Club:
	return clubs.get(cid)


func get_league(lid: String) -> League:
	return leagues.get(lid)


func player_club(p: Player) -> Club:
	return clubs.get(p.club_id)


func manager_club() -> Club:
	if career.is_empty():
		return null
	return clubs.get(str(career.get("club_id", "")))


func career_mode() -> String:
	return str(career.get("mode", "manager"))


func free_agents() -> Array:
	var out: Array = []
	for pid in players:
		var p: Player = players[pid]
		if not p.retired and str(p.club_id) == "":
			out.append(p)
	out.sort_custom(func(a, b): return a.overall() > b.overall())
	return out


func date_label() -> String:
	var month_names := ["janvier", "février", "mars", "avril", "mai", "juin",
		"juillet", "août", "septembre", "octobre", "novembre", "décembre"]
	var week_in_year := (week - 1) % 52
	var month_idx := 6 + int(week_in_year / 4.34)
	var year := season + (1 if month_idx >= 12 else 0)
	month_idx = month_idx % 12
	var day := ((week - 1) % 4) * 7 + 1
	return "%d %s %d" % [day, month_names[month_idx], year]


func season_label() -> String:
	return "%d/%d" % [season, season + 1]


func to_dict() -> Dictionary:
	var players_d := {}
	for pid in players:
		players_d[pid] = (players[pid] as Player).to_dict()
	var clubs_d := {}
	for cid in clubs:
		clubs_d[cid] = (clubs[cid] as Club).to_dict()
	var leagues_d := {}
	for lid in leagues:
		leagues_d[lid] = (leagues[lid] as League).to_dict()
	var staff_d := {}
	for sid in staff:
		staff_d[sid] = (staff[sid] as StaffMember).to_dict()
	return {
		"save_version": SAVE_VERSION,
		"rng_seed": str(rng.seed),
		"rng_state": str(rng.state),
		"players": players_d,
		"clubs": clubs_d,
		"leagues": leagues_d,
		"staff": staff_d,
		"career": career,
		"news": news,
		"history": history,
		"season": season,
		"week": week,
		"id_counters": id_counters,
		"season_finished": season_finished,
		"transfers": transfers.duplicate(),
		"incoming_offers": incoming_offers.duplicate(),
		"cups": cups.duplicate(true),
		"live_match": live_match.duplicate(true),
		"national_teams": national_teams.duplicate(true),
	}


static func from_dict(d: Dictionary) -> GameState:
	var gs := GameState.new()
	if int(d.get("save_version", 0)) > SAVE_VERSION:
		push_warning("Sauvegarde d'une version plus récente (%s)." % str(d.get("save_version")))
	gs.rng.seed = int(str(d.get("rng_seed", "0")))
	gs.rng.state = int(str(d.get("rng_state", "0")))
	gs.players = {}
	for pid in d.get("players", {}):
		gs.players[pid] = Player.from_dict(d["players"][pid])
	gs.clubs = {}
	for cid in d.get("clubs", {}):
		gs.clubs[cid] = Club.from_dict(d["clubs"][cid])
	gs.leagues = {}
	for lid in d.get("leagues", {}):
		gs.leagues[lid] = League.from_dict(d["leagues"][lid])
	gs.staff = {}
	for sid in d.get("staff", {}):
		gs.staff[sid] = StaffMember.from_dict(d["staff"][sid])
	gs.career = d.get("career", {}).duplicate()
	gs.news = d.get("news", []).duplicate()
	gs.history = d.get("history", []).duplicate()
	gs.season = int(d.get("season", START_SEASON))
	gs.week = int(d.get("week", 1))
	gs.id_counters = d.get("id_counters", {}).duplicate()
	gs.season_finished = bool(d.get("season_finished", false))
	gs.transfers = d.get("transfers", []).duplicate()
	gs.incoming_offers = d.get("incoming_offers", []).duplicate()
	gs.cups = d.get("cups", {}).duplicate(true)
	gs.live_match = d.get("live_match", {}).duplicate(true)
	gs.national_teams = d.get("national_teams", {}).duplicate(true)
	return gs
