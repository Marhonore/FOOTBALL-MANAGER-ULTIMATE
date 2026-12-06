class_name SettingsManager
extends RefCounted

## Réglages persistants (user://settings.json), réellement appliqués :
## plein écran, FPS maximum, taille d'interface, ombres de la vue 3D.
## En headless (tests), l'application des réglages écran est sans effet.

const PATH := "user://settings.json"
const DEFAULTS := {"fullscreen": false, "max_fps": 60, "ui_scale": 1.0, "shadows_3d": true}

static var current: Dictionary = {}


static func load_settings() -> Dictionary:
	if not current.is_empty():
		return current
	var data := DEFAULTS.duplicate()
	if FileAccess.file_exists(PATH):
		var f := FileAccess.open(PATH, FileAccess.READ)
		if f != null:
			var parsed = JSON.parse_string(f.get_as_text())
			f.close()
			if parsed is Dictionary:
				for key in DEFAULTS:
					if parsed.has(key):
						data[key] = parsed[key]
	current = data
	return current


static func save_settings(data: Dictionary) -> void:
	current = data
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(data))
		f.close()


static func apply(data: Dictionary) -> void:
	current = data
	if DisplayServer.get_name() != "headless":
		var fullscreen := bool(data.get("fullscreen", false))
		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		var fps := int(data.get("max_fps", 60))
		Engine.max_fps = 0 if fps <= 0 else fps
