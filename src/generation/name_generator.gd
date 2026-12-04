class_name NameGenerator
extends RefCounted

## Générateur de noms chargé depuis data/names.json (échange de données JSON).
## Tous les noms proviennent de réserves fictives : aucune donnée réelle
## n'est présentée comme vérifiée.

static var _data: Dictionary = {}


static func _load_data() -> Dictionary:
	if not _data.is_empty():
		return _data
	var f := FileAccess.open("res://data/names.json", FileAccess.READ)
	if f == null:
		push_error("Impossible de charger data/names.json")
		_data = {"nationalities": [], "first_names": {}, "last_names": {}}
		return _data
	var parsed = JSON.parse_string(f.get_as_text())
	if parsed is Dictionary:
		_data = parsed
	else:
		push_error("data/names.json invalide")
		_data = {"nationalities": [], "first_names": {}, "last_names": {}}
	return _data


static func reload() -> void:
	_data = {}


static func nationality_ids() -> Array:
	var out: Array = []
	for n in _load_data()["nationalities"]:
		out.append(str(n["id"]))
	return out


static func nationality_label(nation_id: String) -> String:
	for n in _load_data()["nationalities"]:
		if str(n["id"]) == nation_id:
			return str(n["label"])
	return nation_id


static func cities(nation_id: String) -> Array:
	for n in _load_data()["nationalities"]:
		if str(n["id"]) == nation_id:
			return n.get("cities", [])
	return []


static func club_prefixes(nation_id: String) -> Array:
	for n in _load_data()["nationalities"]:
		if str(n["id"]) == nation_id:
			return n.get("club_prefixes", [])
	return []


static func stadium_prefixes(nation_id: String) -> Array:
	for n in _load_data()["nationalities"]:
		if str(n["id"]) == nation_id:
			return n.get("stadium_prefixes", [])
	return []


static func _pick(rng: RandomNumberGenerator, arr: Array) -> String:
	if arr.is_empty():
		return ""
	return str(arr[rng.randi_range(0, arr.size() - 1)])


static func first_name(rng: RandomNumberGenerator, nation_id: String) -> String:
	var fn: Dictionary = _load_data()["first_names"]
	var pool: Array = fn.get(nation_id, [])
	if pool.is_empty() or rng.randf() < 0.25:
		pool = fn.get("international", [])
	return _pick(rng, pool)


static func last_name(rng: RandomNumberGenerator, nation_id: String) -> String:
	var ln: Dictionary = _load_data()["last_names"]
	var pool: Array = ln.get(nation_id, [])
	if pool.is_empty() or rng.randf() < 0.25:
		pool = ln.get("international", [])
	return _pick(rng, pool)


static func player_name(rng: RandomNumberGenerator, nation_id: String) -> Array:
	return [first_name(rng, nation_id), last_name(rng, nation_id)]
