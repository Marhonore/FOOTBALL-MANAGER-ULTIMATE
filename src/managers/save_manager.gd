class_name SaveManager
extends RefCounted

## Sauvegardes : JSON versionné, intégrité SHA-256, écriture atomique
## (écriture temporaire vérifiée puis renommage), copie de secours (.bak),
## sauvegarde automatique, plusieurs emplacements.

const SAVE_DIR := "user://saves"
const AUTOSAVE_SLOT := "autosave"
const APP_ID := "fmu"


static func _dir() -> DirAccess:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	return DirAccess.open(SAVE_DIR)


static func _slot_path(slot: String, ext := "save") -> String:
	return "%s/%s.%s" % [SAVE_DIR, slot, ext]


static func save_game(gs: GameState, slot: String) -> Dictionary:
	var payload := gs.to_dict()
	var payload_str := JSON.stringify(payload)
	var body := {
		"app": APP_ID,
		"save_version": GameState.SAVE_VERSION,
		"payload_sha256": payload_str.sha256_text(),
		"payload_size": payload_str.length(),
		"meta": {
			"career_name": str(gs.career.get("manager_name", "")),
			"club": gs.manager_club().name if gs.manager_club() != null else "",
			"season": gs.season, "week": gs.week,
			"saved_at": Time.get_datetime_string_from_system(true),
		},
		"payload": payload,
	}
	var dir := _dir()
	if dir == null:
		return {"ok": false, "error": "Dossier de sauvegarde inaccessible."}

	var tmp_path := _slot_path(slot, "tmp")
	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return {"ok": false, "error": "Écriture impossible : %s" % error_string(FileAccess.get_open_error())}
	f.store_string(JSON.stringify(body))
	f.close()

	if not _verify_body_of_file(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
		return {"ok": false, "error": "Vérification d'intégrité échouée, sauvegarde annulée."}

	if dir.file_exists(slot + ".save"):
		dir.rename(slot + ".save", slot + ".bak")
	var err := dir.rename(slot + ".tmp", slot + ".save")
	if err != OK:
		return {"ok": false, "error": "Renommage impossible (%d)." % err}
	return {"ok": true, "slot": slot}


static func _verify_body_of_file(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var body = JSON.parse_string(f.get_as_text())
	f.close()
	if not body is Dictionary:
		return false
	var payload_str := JSON.stringify(body["payload"])
	return str(body.get("payload_sha256", "")) == payload_str.sha256_text()


static func load_game(slot: String) -> Dictionary:
	var result := _load_slot_file(_slot_path(slot, "save"))
	if result["ok"]:
		return result
	var dir := _dir()
	if dir != null and dir.file_exists(slot + ".bak"):
		var backup := _load_slot_file(_slot_path(slot, "bak"))
		if backup["ok"]:
			backup["recovered_from_backup"] = true
			return backup
	return result


static func _load_slot_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "Sauvegarde introuvable : %s" % path}
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"ok": false, "error": "Lecture impossible."}
	var body = JSON.parse_string(f.get_as_text())
	f.close()
	if not body is Dictionary or str(body.get("app", "")) != APP_ID:
		return {"ok": false, "error": "Fichier de sauvegarde invalide."}
	if not _verify_body_of_file(path):
		return {"ok": false, "error": "Intégrité compromise (checksum invalide)."}
	var payload: Dictionary = body["payload"]
	var gs := GameState.from_dict(payload)
	return {"ok": true, "gs": gs, "meta": body.get("meta", {})}


static func list_saves() -> Array:
	var out: Array = []
	var dir := _dir()
	if dir == null:
		return out
	for fname in dir.get_files():
		if not str(fname).ends_with(".save"):
			continue
		var slot := str(fname).trim_suffix(".save")
		var f := FileAccess.open(_slot_path(slot, "save"), FileAccess.READ)
		if f == null:
			continue
		var body = JSON.parse_string(f.get_as_text())
		f.close()
		if body is Dictionary:
			out.append({"slot": slot, "meta": body.get("meta", {}), "size": int(body.get("payload_size", 0))})
	out.sort_custom(func(a, b): return str(a["slot"]) < str(b["slot"]))
	return out


static func delete_save(slot: String) -> bool:
	var dir := _dir()
	if dir == null:
		return false
	var ok := true
	if dir.file_exists(slot + ".save"):
		ok = dir.remove(slot + ".save") == OK
	if dir.file_exists(slot + ".bak"):
		ok = dir.remove(slot + ".bak") == OK and ok
	return ok


static func autosave(gs: GameState) -> void:
	save_game(gs, AUTOSAVE_SLOT)


static func has_any_save() -> bool:
	var dir := _dir()
	if dir == null:
		return false
	for f in dir.get_files():
		if str(f).ends_with(".save"):
			return true
	return false


static func export_world_json(gs: GameState) -> String:
	var path := "user://export_world_%d.json" % gs.season
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return ""
	f.store_string(JSON.stringify(gs.to_dict(), "\t"))
	f.close()
	return ProjectSettings.globalize_path(path)
