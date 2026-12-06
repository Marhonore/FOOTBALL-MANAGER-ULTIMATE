class_name Match3DView
extends Node3D

## Présentation 3D d'un match en direct (Phase 4 — base fonctionnelle).
## Terrain, buts, 22 joueurs et ballon animés à partir de l'état réel du
## moteur de match (formations, possession, événements). Le déplacement des
## joueurs est une représentation par postes de la simulation, pas encore une
## IA de déplacement individuelle (état indiqué dans docs/ROADMAP.md).

const PITCH_LENGTH := 64.0
const PITCH_WIDTH := 40.0
const SLOT_X := {
	"G": 0.03, "DC": 0.16, "DG": 0.18, "DR": 0.18, "MDC": 0.34,
	"MC": 0.46, "MOC": 0.58, "AG": 0.62, "AD": 0.62, "BU": 0.74,
}

var state: Dictionary = {}
var home_color := Color(0.2, 0.9, 0.65)
var away_color := Color(0.9, 0.4, 0.4)
var players := {}
var ball: MeshInstance3D
var score_label: Label
var minute_label: Label
var event_label: Label
var ball_target := Vector3.ZERO
var wander_phase := {}
var seen_events := 0
var goal_flash := 0.0
var _t := 0.0


func setup(match_state: Dictionary) -> void:
	state = match_state
	var th: Dictionary = state["th"]
	var ta: Dictionary = state["ta"]
	var palette_home := Color(str((th["club"] as Club).color_primary))
	var palette_away := Color(str((ta["club"] as Club).color_primary))
	if palette_away.is_equal_approx(palette_home):
		palette_away = Color(0.92, 0.92, 0.92)
	home_color = palette_home
	away_color = palette_away
	_build_pitch()
	_build_goal(-PITCH_LENGTH / 2.0)
	_build_goal(PITCH_LENGTH / 2.0)
	_build_players(th, home_color, 1.0)
	_build_players(ta, away_color, -1.0)
	_build_ball()
	_build_hud()


func _build_pitch() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(PITCH_LENGTH, PITCH_WIDTH)
	var pitch := MeshInstance3D.new()
	pitch.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.13, 0.42, 0.18)
	pitch.material_override = mat
	add_child(pitch)
	var border_mat := StandardMaterial3D.new()
	border_mat.albedo_color = Color(0.9, 0.9, 0.9)
	for line in [
		[Vector3(0, 0.02, 0), Vector2(PITCH_LENGTH, 0.3)],
		[Vector3(0, 0.02, 0), Vector2(0.3, PITCH_WIDTH)],
		[Vector3(0, 0.02, -PITCH_WIDTH / 2.0 + 0.15), Vector2(PITCH_LENGTH, 0.3)],
		[Vector3(0, 0.02, PITCH_WIDTH / 2.0 - 0.15), Vector2(PITCH_LENGTH, 0.3)],
		[Vector3(-PITCH_LENGTH / 2.0 + 0.15, 0.02, 0), Vector2(0.3, PITCH_WIDTH)],
		[Vector3(PITCH_LENGTH / 2.0 - 0.15, 0.02, 0), Vector2(0.3, PITCH_WIDTH)],
	]:
		var bm := BoxMesh.new()
		bm.size = Vector3(line[1].x, 0.02, line[1].y)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = border_mat
		mi.position = line[0]
		add_child(mi)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 34, 30)
	cam.rotation_degrees = Vector3(-52, 0, 0)
	add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -30, 0)
	sun.light_energy = 1.2
	sun.shadow_enabled = bool(SettingsManager.load_settings().get("shadows_3d", true))
	add_child(sun)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.07, 0.1)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.65, 0.7)
	e.ambient_light_energy = 0.7
	env.environment = e
	add_child(env)


func _build_goal(x: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.95, 0.95, 0.95)
	for post in [Vector3(x, 1.2, -3.66), Vector3(x, 1.2, 3.66), Vector3(x, 2.44, 0)]:
		var bm := BoxMesh.new()
		bm.size = Vector3(0.25, 0.25 if post.y > 2.0 else 2.44, 0.25 if absf(post.z) > 3.0 else 7.5)
		var mi := MeshInstance3D.new()
		mi.mesh = bm
		mi.material_override = mat
		mi.position = post
		add_child(mi)


func _build_players(team: Dictionary, color: Color, direction: float) -> void:
	var grouped := {}
	for pid in team["xi_ids"]:
		var slot := str(team["players"][str(pid)]["slot"])
		if not grouped.has(slot):
			grouped[slot] = []
		grouped[slot].append(str(pid))
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	for slot in grouped:
		var ids: Array = grouped[slot]
		var base_x: float = float(SLOT_X.get(slot, 0.5))
		for j in ids.size():
			var mesh := CapsuleMesh.new()
			mesh.radius = 0.45
			mesh.height = 1.8
			var mi := MeshInstance3D.new()
			mi.mesh = mesh
			mi.material_override = mat
			var z := lerpf(-PITCH_WIDTH * 0.32, PITCH_WIDTH * 0.32, (float(j) + 0.5) / float(ids.size()))
			mi.position = Vector3(direction * (base_x - 0.5) * PITCH_LENGTH, 0.9, z)
			add_child(mi)
			players[str(ids[j])] = {"node": mi, "slot": slot, "dir": direction, "base_x": base_x, "base_z": z}
			wander_phase[str(ids[j])] = float(j) * 1.7 + base_x * 10.0


func _build_ball() -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.35
	mesh.height = 0.7
	ball = MeshInstance3D.new()
	ball.mesh = mesh
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.98, 0.98, 0.98)
	ball.material_override = mat
	ball.position = Vector3.ZERO
	add_child(ball)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	box.offset_top = 8.0
	hud.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var th: Dictionary = state["th"]
	var ta: Dictionary = state["ta"]
	var home_label := Label.new()
	home_label.text = str((th["club"] as Club).name)
	home_label.add_theme_color_override("font_color", home_color)
	home_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(home_label)
	score_label = Label.new()
	top.add_child(score_label)
	var away_label := Label.new()
	away_label.text = str((ta["club"] as Club).name)
	away_label.add_theme_color_override("font_color", away_color)
	away_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	away_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(away_label)
	minute_label = Label.new()
	minute_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(minute_label)
	event_label = Label.new()
	event_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	event_label.add_theme_font_size_override("font_size", 18)
	event_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	box.add_child(event_label)
	_update_hud()


func _update_hud() -> void:
	if state.is_empty():
		return
	var hg := int(state["th"]["goals"])
	var ag := int(state["ta"]["goals"])
	score_label.text = "%d - %d" % [hg, ag]
	minute_label.text = "%d'" % int(state["minute"])
	var events: Array = state["events"]
	if events.size() > 0 and events.size() != seen_events:
		var last: Dictionary = events[events.size() - 1]
		if str(last["type"]) == "but":
			event_label.text = str(last["text"])
			goal_flash = 3.0
		elif goal_flash <= 0.0:
			event_label.text = str(last["text"]) if str(last["type"]) in ["arret", "carton_rouge", "carton_jaune", "blessure", "tirs_au_but"] else event_label.text
		seen_events = events.size()


func _process(delta: float) -> void:
	if state.is_empty():
		return
	_t += delta
	goal_flash = maxf(0.0, goal_flash - delta)
	for pid in players:
		var entry: Dictionary = players[pid]
		var node: MeshInstance3D = entry["node"]
		var attack_push := 0.0
		if str(state["ball_side"]) == ("home" if float(entry["dir"]) > 0.0 else "away"):
			attack_push = 6.0
		else:
			attack_push = -3.0
		var phase: float = float(wander_phase[pid])
		var tx := float(entry["dir"]) * (float(entry["base_x"]) - 0.5) * PITCH_LENGTH \
			+ float(entry["dir"]) * attack_push + sin(_t * 0.7 + phase) * 1.6
		tx = clampf(tx, -PITCH_LENGTH / 2.0 + 1.0, PITCH_LENGTH / 2.0 - 1.0)
		var tz := float(entry["base_z"]) + cos(_t * 0.9 + phase) * 1.6
		node.position.x = lerpf(node.position.x, tx, delta * 1.4)
		node.position.z = lerpf(node.position.z, tz, delta * 1.4)
	var target := Vector3.ZERO
	match str(state["ball_side"]):
		"home":
			target = Vector3(PITCH_LENGTH * 0.22, 0.35, sin(_t * 1.3) * 8.0)
		"away":
			target = Vector3(-PITCH_LENGTH * 0.22, 0.35, cos(_t * 1.3) * 8.0)
		_:
			target = Vector3.ZERO
	if goal_flash > 0.0:
		target = Vector3(PITCH_LENGTH / 2.0 - 2.0 if int(state["th"]["goals"]) > 0 and goal_flash > 0.0 else 0.0, 0.8, 0.0)
	ball.position = ball.position.lerp(target, delta * 2.5)
	_update_hud()
