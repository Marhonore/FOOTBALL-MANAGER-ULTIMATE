extends Control

## Interface principale de Football Manager Ultimate (Phase 1).
## Chaque bouton est relié à une action réelle des systèmes de jeu.

const COLOR_BG := Color("101722")
const COLOR_PANEL := Color("182335")
const COLOR_ACCENT := Color("2ee6a8")
const COLOR_GOLD := Color("e8b23a")
const COLOR_TEXT := Color("e8edf4")

var gs: GameState = null
var screens := {}
var current_screen := ""
var squad_sort := "overall"
var settings := {"fullscreen": false}
var live_state := {}
var live_speed := 1.0
var live_running := false
var live_accum := 0.0
var live_3d: Match3DView = null
var live_side := "th"
var live_log: RichTextLabel = null
var live_score_label: Label = null
var live_minute_label: Label = null
var live_event_label: Label = null

@onready var root_box: VBoxContainer = VBoxContainer.new()


func _ready() -> void:
	_load_settings()
	_apply_theme()
	add_child(root_box)
	NameGenerator.reload()
	if gs == null:
		gs = GameState.new()
		gs.rng.randomize()
	if gs.clubs.is_empty():
		WorldGenerator.generate_world(gs, gs.rng.randi_range(1, 999999999))
	_show_menu()


func _apply_theme() -> void:
	var theme := Theme.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COLOR_BG
	theme.set_stylebox("panel", "PanelContainer", style)
	var button_style := StyleBoxFlat.new()
	button_style.bg_color = COLOR_PANEL
	button_style.set_corner_radius_all(6)
	button_style.content_margin_left = 12
	button_style.content_margin_right = 12
	button_style.content_margin_top = 6
	button_style.content_margin_bottom = 6
	theme.set_stylebox("normal", "Button", button_style)
	var hover := button_style.duplicate()
	hover.bg_color = COLOR_PANEL.lightened(0.08)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_color("font_color", "Button", COLOR_TEXT)
	theme.set_color("font_color", "Label", COLOR_TEXT)
	theme.set_color("font_color", "Tree", COLOR_TEXT)
	theme.set_color("font_color", "ItemList", COLOR_TEXT)
	theme.set_color("default_font_size", "Tree", 13)
	theme.default_font_size = int(round(14.0 * float(settings.get("ui_scale", 1.0))))
	self.theme = theme


func _clear_screens() -> void:
	for child in root_box.get_children():
		child.queue_free()
	screens.clear()


func _show_screen(name: String, builder: Callable) -> void:
	_clear_screens()
	var screen := PanelContainer.new()
	screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_box.add_child(screen)
	builder.call(screen)
	screens[name] = screen
	current_screen = name


func _toast(text: String) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Football Manager Ultimate"
	dialog.dialog_text = text
	add_child(dialog)
	dialog.popup_centered()


# ---------------------------------------------------------------- MENU

func _show_menu() -> void:
	_show_screen("menu", func(parent: Control):
		var center := VBoxContainer.new()
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.alignment = BoxContainer.ALIGNMENT_CENTER
		center.add_theme_constant_override("separation", 6)
		parent.add_child(center)

		var title := Label.new()
		title.text = "FOOTBALL MANAGER ULTIMATE"
		title.add_theme_font_size_override("font_size", 34)
		title.add_theme_color_override("font_color", COLOR_ACCENT)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		center.add_child(title)
		var subtitle := Label.new()
		subtitle.text = "Phases 1 à 4 (base) — état détaillé et honnête dans l’écran État du projet"
		subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		subtitle.add_theme_color_override("font_color", Color(0.7, 0.76, 0.85))
		center.add_child(subtitle)
		center.add_child(HSeparator.new())

		_menu_button(center, "Carrière manager", _on_new_career)
		_menu_button(center, "Carrière président", _on_new_career_president)
		_menu_button(center, "Carrière joueur", _on_new_career_player)
		if SaveManager.has_any_save():
			_menu_button(center, "Continuer (sauvegarde auto)", _on_continue)
		_menu_button(center, "Charger une sauvegarde", _on_open_load_dialog)
		_menu_button(center, "Statistiques générales", _on_world_stats)
		_menu_button(center, "Trophées", _on_trophies)
		_menu_button(center, "Paramètres", _on_settings)
		_menu_button(center, "Exporter la base de données (JSON)", _on_export_db)
		_menu_button(center, "État du projet", _on_project_status)
		var saves := SaveManager.list_saves()
		if not saves.is_empty():
			center.add_child(HSeparator.new())
			center.add_child(_header("Dernières sauvegardes"))
			for i in mini(5, saves.size()):
				var meta: Dictionary = saves[i]["meta"]
				var lbl := Label.new()
				lbl.text = "%s — %s, saison %s, semaine %s" % [saves[i]["slot"], meta.get("club", "?"), meta.get("season", "?"), meta.get("week", "?")]
				lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				center.add_child(lbl)
		_menu_button(center, "Quitter", func(): get_tree().quit())
	)


func _menu_button(parent: VBoxContainer, label: String, action: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.custom_minimum_size = Vector2(420, 38)
	b.pressed.connect(action)
	var wrap := HBoxContainer.new()
	wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	wrap.add_child(b)
	parent.add_child(wrap)


func _on_continue() -> void:
	var result := SaveManager.load_game(SaveManager.AUTOSAVE_SLOT)
	if result["ok"]:
		gs = result["gs"]
		_show_hub()
	else:
		_toast("Chargement impossible : %s" % result["error"])


func _on_open_load_dialog() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Charger une sauvegarde"
	dialog.min_size = Vector2i(560, 380)
	var box := VBoxContainer.new()
	dialog.add_child(box)
	var list := ItemList.new()
	list.custom_minimum_size = Vector2(520, 260)
	box.add_child(list)
	for entry in SaveManager.list_saves():
		var meta: Dictionary = entry["meta"]
		list.add_item("%s — %s (%s, semaine %s)" % [entry["slot"], meta.get("club", "?"), meta.get("season", "?"), meta.get("week", "?")])
	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	var load_btn := Button.new()
	load_btn.text = "Charger"
	buttons.add_child(load_btn)
	var delete_btn := Button.new()
	delete_btn.text = "Supprimer"
	buttons.add_child(delete_btn)
	var msg := Label.new()
	box.add_child(msg)
	load_btn.pressed.connect(func():
		var sel := list.get_selected_items()
		if sel.is_empty():
			msg.text = "Sélectionnez une sauvegarde."
			return
		var res := SaveManager.load_game(list.get_item_text(sel[0]).split(" — ")[0])
		if res["ok"]:
			gs = res["gs"]
			dialog.queue_free()
			_show_hub()
		else:
			msg.text = str(res["error"]))
	delete_btn.pressed.connect(func():
		var sel := list.get_selected_items()
		if sel.is_empty():
			msg.text = "Sélectionnez une sauvegarde."
			return
		SaveManager.delete_save(list.get_item_text(sel[0]).split(" — ")[0])
		dialog.queue_free()
		_show_menu())
	add_child(dialog)
	dialog.popup_centered()


func _on_new_career() -> void:
	_show_screen("new_career", func(parent: Control):
		var scroll := ScrollContainer.new()
		scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
		parent.add_child(scroll)
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(760, 0)
		box.add_theme_constant_override("separation", 8)
		scroll.add_child(box)

		box.add_child(_header("Nouvelle carrière"))

		var name_edit := LineEdit.new()
		name_edit.placeholder_text = "Nom du manager"
		box.add_child(_row("Nom du manager", name_edit))

		var nat_select := OptionButton.new()
		for nation in NameGenerator.nationality_ids():
			nat_select.add_item(NameGenerator.nationality_label(str(nation)))
		nat_select.select(0)
		box.add_child(_row("Nationalité", nat_select))

		var age_spin := SpinBox.new()
		age_spin.min_value = 25
		age_spin.max_value = 70
		age_spin.value = 38
		box.add_child(_row("Âge", age_spin))

		var diploma_select := OptionButton.new()
		for key in CareerManager.DIPLOMAS:
			diploma_select.add_item(str(CareerManager.DIPLOMAS[key]["label"]))
		diploma_select.select(1)
		box.add_child(_row("Diplômes", diploma_select))

		var exp_select := OptionButton.new()
		for key in CareerManager.EXPERIENCE_LEVELS:
			exp_select.add_item(str(CareerManager.EXPERIENCE_LEVELS[key]["label"]))
		box.add_child(_row("Expérience", exp_select))

		var diff_select := OptionButton.new()
		for d in ["debutant", "normal", "expert"]:
			diff_select.add_item(d.capitalize())
		diff_select.select(1)
		box.add_child(_row("Difficulté", diff_select))

		var country_select := OptionButton.new()
		for nation in NameGenerator.nationality_ids():
			if str(nation) == "international":
				continue
			country_select.add_item(NameGenerator.nationality_label(str(nation)))
		country_select.select(0)
		box.add_child(_row("Pays", country_select))

		var seed_spin := SpinBox.new()
		seed_spin.min_value = 1
		seed_spin.max_value = 999999999
		seed_spin.value = randi() % 99999999 + 1
		box.add_child(_row("Graine du monde", seed_spin))

		box.add_child(_header("Club de départ"))
		var club_list := ItemList.new()
		club_list.custom_minimum_size = Vector2(740, 220)
		box.add_child(club_list)

		var clubs_by_country := {}
		for club in CareerManager.available_clubs(gs):
			if not clubs_by_country.has(club.country):
				clubs_by_country[club.country] = []
			clubs_by_country[club.country].append(club)
		var refresh_clubs := func():
			club_list.clear()
			var country := country_select.get_item_text(country_select.selected)
			for club in clubs_by_country.get(country, []):
				var league: League = gs.leagues.get(club.league_id)
				club_list.add_item("%s — %s — Réputation %d — Budget %s" % [
					club.name, league.name if league != null else "?", club.reputation,
					FinanceManager.money_label(club.transfer_budget)])
		country_select.item_selected.connect(func(_i): refresh_clubs.call())
		refresh_clubs.call()

		var msg := Label.new()
		msg.add_theme_color_override("font_color", COLOR_GOLD)
		box.add_child(msg)
		var buttons := HBoxContainer.new()
		box.add_child(buttons)
		var create_btn := Button.new()
		create_btn.text = "Créer la carrière"
		buttons.add_child(create_btn)
		var back_btn := Button.new()
		back_btn.text = "Retour"
		buttons.add_child(back_btn)
		back_btn.pressed.connect(_show_menu)

		create_btn.pressed.connect(func():
			var sel := club_list.get_selected_items()
			if sel.is_empty():
				msg.text = "Choisissez un club de départ."
				return
			var country := country_select.get_item_text(country_select.selected)
			var clubs: Array = clubs_by_country.get(country, [])
			var club = clubs[sel[0]]
			var options := {
				"manager_name": name_edit.text,
				"nationality": country_select.get_item_text(country_select.selected),
				"age": int(age_spin.value),
				"difficulty": diff_select.get_item_text(diff_select.selected).to_lower(),
				"diploma": CareerManager.DIPLOMAS.keys()[diploma_select.selected],
				"experience": CareerManager.EXPERIENCE_LEVELS.keys()[exp_select.selected],
				"club_id": club.id,
			}
			var world_seed := int(seed_spin.value)
			var res := _start_career(options, world_seed)
			if not res["ok"]:
				msg.text = str(res["error"])
			else:
				_show_hub())
	)


func _start_career(options: Dictionary, world_seed: int) -> Dictionary:
	gs = GameState.new()
	WorldGenerator.generate_world(gs, world_seed)
	var res := CareerManager.create_career(gs, options)
	if res["ok"]:
		SaveManager.autosave(gs)
	return res


func _start_career_president(options: Dictionary, world_seed: int) -> Dictionary:
	gs = GameState.new()
	WorldGenerator.generate_world(gs, world_seed)
	var res := PresidentManager.create(gs, options)
	if res["ok"]:
		SaveManager.autosave(gs)
	return res


func _start_career_player(options: Dictionary, world_seed: int) -> Dictionary:
	gs = GameState.new()
	WorldGenerator.generate_world(gs, world_seed)
	var res := PlayerCareerManager.create(gs, options)
	if res["ok"]:
		SaveManager.autosave(gs)
	return res


func _on_new_career_president() -> void:
	_show_screen("new_president", func(parent: Control):
		var scroll := ScrollContainer.new()
		scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
		parent.add_child(scroll)
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(760, 0)
		box.add_theme_constant_override("separation", 8)
		scroll.add_child(box)

		box.add_child(_header("Carrière président — racheter un club"))
		var name_edit := LineEdit.new()
		name_edit.placeholder_text = "Votre nom"
		box.add_child(_row("Votre nom", name_edit))

		var fortune_select := OptionButton.new()
		for key in PresidentManager.FORTUNES:
			fortune_select.add_item("%s — %d M" % [PresidentManager.FORTUNES[key]["label"], int(PresidentManager.FORTUNES[key]["amount"]) / 1000000])
		fortune_select.select(1)
		box.add_child(_row("Fortune personnelle", fortune_select))

		var seed_spin := SpinBox.new()
		seed_spin.min_value = 1
		seed_spin.max_value = 999999999
		seed_spin.value = randi() % 99999999 + 1
		box.add_child(_row("Graine du monde", seed_spin))

		box.add_child(_header("Club à racheter"))
		var club_list := ItemList.new()
		club_list.custom_minimum_size = Vector2(740, 260)
		box.add_child(club_list)
		var all_clubs := CareerManager.available_clubs(gs)
		for club in all_clubs:
			var league: League = gs.leagues.get(club.league_id)
			club_list.add_item("%s — %s — Réputation %d — Trésorerie %s" % [
				club.name, league.name if league != null else "?", club.reputation,
				FinanceManager.money_label(club.treasury)])

		var msg := Label.new()
		msg.add_theme_color_override("font_color", COLOR_GOLD)
		box.add_child(msg)
		var buttons := HBoxContainer.new()
		box.add_child(buttons)
		var create_btn := Button.new()
		create_btn.text = "Racheter le club"
		buttons.add_child(create_btn)
		var back_btn := Button.new()
		back_btn.text = "Retour"
		buttons.add_child(back_btn)
		back_btn.pressed.connect(_show_menu)

		create_btn.pressed.connect(func():
			var sel := club_list.get_selected_items()
			if sel.is_empty():
				msg.text = "Choisissez un club à racheter."
				return
			var options := {
				"name": name_edit.text,
				"club_id": all_clubs[sel[0]].id,
				"fortune": PresidentManager.FORTUNES.keys()[fortune_select.selected],
			}
			var res := _start_career_president(options, int(seed_spin.value))
			if not res["ok"]:
				msg.text = str(res["error"])
			else:
				_show_hub())
	)


func _on_new_career_player() -> void:
	_show_screen("new_player", func(parent: Control):
		var scroll := ScrollContainer.new()
		scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
		parent.add_child(scroll)
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(760, 0)
		box.add_theme_constant_override("separation", 8)
		scroll.add_child(box)

		box.add_child(_header("Carrière joueur — devenir footballeur"))
		var name_edit := LineEdit.new()
		name_edit.placeholder_text = "Prénom Nom de votre joueur"
		box.add_child(_row("Nom du joueur", name_edit))

		var nat_select := OptionButton.new()
		var nation_ids: Array = []
		for nation in NameGenerator.nationality_ids():
			if str(nation) == "international":
				continue
			nation_ids.append(str(nation))
			nat_select.add_item(NameGenerator.nationality_label(str(nation)))
		nat_select.select(0)
		box.add_child(_row("Nationalité", nat_select))

		var pos_select := OptionButton.new()
		for pos in PlayerCareerManager.POSITIONS_LABELS:
			pos_select.add_item("%s (%s)" % [PlayerCareerManager.POSITIONS_LABELS[pos], pos])
		box.add_child(_row("Poste", pos_select))

		var age_spin := SpinBox.new()
		age_spin.min_value = 16
		age_spin.max_value = 21
		age_spin.value = 17
		box.add_child(_row("Âge de départ", age_spin))

		var seed_spin := SpinBox.new()
		seed_spin.min_value = 1
		seed_spin.max_value = 999999999
		seed_spin.value = randi() % 99999999 + 1
		box.add_child(_row("Graine du monde", seed_spin))

		box.add_child(_header("Club de départ"))
		box.add_child(_label("Vous commencez comme espoir : votre temps de jeu dépend de votre niveau face à la concurrence."))
		var club_list := ItemList.new()
		club_list.custom_minimum_size = Vector2(740, 220)
		box.add_child(club_list)
		var all_clubs := CareerManager.available_clubs(gs)
		for club in all_clubs:
			var league: League = gs.leagues.get(club.league_id)
			club_list.add_item("%s — %s — Réputation %d" % [
				club.name, league.name if league != null else "?", club.reputation])

		var msg := Label.new()
		msg.add_theme_color_override("font_color", COLOR_GOLD)
		box.add_child(msg)
		var buttons := HBoxContainer.new()
		box.add_child(buttons)
		var create_btn := Button.new()
		create_btn.text = "Commencer la carrière"
		buttons.add_child(create_btn)
		var back_btn := Button.new()
		back_btn.text = "Retour"
		buttons.add_child(back_btn)
		back_btn.pressed.connect(_show_menu)

		create_btn.pressed.connect(func():
			var sel := club_list.get_selected_items()
			if sel.is_empty():
				msg.text = "Choisissez un club de départ."
				return
			if name_edit.text.strip_edges() == "":
				msg.text = "Donnez un nom à votre joueur."
				return
			var positions: Array = PlayerCareerManager.POSITIONS_LABELS.keys()
			var options := {
				"player_name": name_edit.text,
				"nationality": nation_ids[nat_select.selected],
				"position": str(positions[pos_select.selected]),
				"age": int(age_spin.value),
				"club_id": all_clubs[sel[0]].id,
			}
			var res := _start_career_player(options, int(seed_spin.value))
			if not res["ok"]:
				msg.text = str(res["error"])
			else:
				_show_hub())
	)


# ---------------------------------------------------------------- HUB

func _show_hub() -> void:
	var resume_live := not gs.live_match.is_empty()
	_show_screen("hub", func(parent: Control):
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		parent.add_child(v)

		var top := HBoxContainer.new()
		v.add_child(top)
		var club := gs.manager_club()
		var title := Label.new()
		var confidence_label := "Confiance du board"
		if gs.career_mode() == "president":
			confidence_label = "Popularité"
		elif gs.career_mode() == "joueur":
			confidence_label = "Ambiance du club"
		title.text = "%s  |  %s  |  Saison %s  |  %s  |  %s : %d" % [
			club.name, club.country, gs.season_label(), gs.date_label(), confidence_label, club.board_confidence]
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(title)
		var menu_btn := Button.new()
		menu_btn.text = "Menu"
		menu_btn.pressed.connect(_show_menu)
		top.add_child(menu_btn)

		var main := HBoxContainer.new()
		main.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(main)

		var nav := VBoxContainer.new()
		nav.custom_minimum_size = Vector2(180, 0)
		main.add_child(nav)
		var content := PanelContainer.new()
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.size_flags_vertical = Control.SIZE_EXPAND_FILL
		main.add_child(content)

		var panels := {}
		var show_panel := func(name: String, builder: Callable):
			for child in content.get_children():
				child.queue_free()
			var panel := ScrollContainer.new()
			panel.set_anchors_preset(Control.PRESET_FULL_RECT)
			content.add_child(panel)
			builder.call(panel)
			panels[name] = panel

		_nav_button(nav, "Accueil", func(): show_panel.call("accueil", _build_home_panel))
		_nav_button(nav, "Effectif", func(): show_panel.call("effectif", _build_squad_panel))
		_nav_button(nav, "Classement", func(): show_panel.call("classement", _build_table_panel))
		_nav_button(nav, "Calendrier", func(): show_panel.call("calendrier", _build_calendar_panel))
		var mode := gs.career_mode()
		if mode == "manager":
			_nav_button(nav, "Finances", func(): show_panel.call("finances", _build_finance_panel))
			_nav_button(nav, "Staff", func(): show_panel.call("staff", _build_staff_panel))
			_nav_button(nav, "Tactiques", func(): show_panel.call("tactiques", _build_tactics_panel))
			_nav_button(nav, "Entraînement", func(): show_panel.call("entrainement", _build_training_panel))
			_nav_button(nav, "Mercato", func(): show_panel.call("mercato", _build_transfer_panel))
		elif mode == "president":
			_nav_button(nav, "Finances", func(): show_panel.call("finances", _build_finance_panel))
			_nav_button(nav, "Staff", func(): show_panel.call("staff", _build_staff_panel))
			_nav_button(nav, "Présidence", func(): show_panel.call("presidence", _build_president_panel))
		else:
			_nav_button(nav, "Ma carrière", func(): show_panel.call("carriere_joueur", _build_player_panel))
		panels.clear()

		var bottom := HBoxContainer.new()
		v.add_child(bottom)
		var sim_btn := Button.new()
		sim_btn.text = "Simuler la journée"
		sim_btn.add_theme_color_override("font_color", COLOR_ACCENT)
		bottom.add_child(sim_btn)
		var save_btn := Button.new()
		save_btn.text = "Sauvegarder"
		bottom.add_child(save_btn)
		var load_btn := Button.new()
		load_btn.text = "Charger"
		bottom.add_child(load_btn)

		show_panel.call("accueil", _build_home_panel)

		sim_btn.pressed.connect(func():
			var results := CareerManager.advance_round(gs, true)
			SaveManager.autosave(gs)
			if results.get("live", false):
				_show_live_screen()
			elif results.has("manager_match"):
				_show_match_popup(results["manager_match"])
			elif results.get("season_ended", false):
				_toast("Saison terminée ! Consultez les actualités et les trophées.")
			if not results.get("live", false):
				_show_hub())
		save_btn.pressed.connect(func():
			var res := SaveManager.save_game(gs, "slot_%s_%d" % [gs.manager_club().short_name, gs.season])
			_toast("Sauvegarde : %s" % ("OK" if res["ok"] else str(res["error"])))
			_show_hub())
		load_btn.pressed.connect(_on_open_load_dialog)
	)
	if resume_live:
		_show_live_screen()
		_toast("Match en direct en attente depuis la dernière sauvegarde : le coup d’envoi est relancé.")


# ------------------------------------------------- MATCH EN DIRECT

func _process(delta: float) -> void:
	if not live_running or live_state.is_empty():
		return
	live_accum += delta * live_speed
	while live_accum >= 0.25 and live_running and not live_state.is_empty():
		live_accum -= 0.25
		_live_step()


func _show_live_screen() -> void:
	var home: Club = gs.clubs[str(gs.live_match["home_id"])]
	var away: Club = gs.clubs[str(gs.live_match["away_id"])]
	var league: League = gs.leagues.get(str(gs.live_match["league_id"]))
	live_state = MatchEngine.start(gs, home, away, league.name if league != null else "Match")
	live_side = "th" if home.id == str(gs.career.get("club_id", "")) else "ta"
	live_running = false
	live_accum = 0.0
	live_speed = 1.0
	_show_screen("live", func(parent: Control):
		var v := VBoxContainer.new()
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.add_theme_constant_override("separation", 6)
		parent.add_child(v)

		var top := HBoxContainer.new()
		v.add_child(top)
		var home_l := Label.new()
		home_l.text = home.name
		home_l.add_theme_font_size_override("font_size", 22)
		home_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top.add_child(home_l)
		live_score_label = Label.new()
		live_score_label.text = "0 - 0"
		live_score_label.add_theme_font_size_override("font_size", 26)
		live_score_label.add_theme_color_override("font_color", COLOR_ACCENT)
		top.add_child(live_score_label)
		var away_l := Label.new()
		away_l.text = away.name
		away_l.add_theme_font_size_override("font_size", 22)
		away_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		away_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(away_l)
		live_minute_label = Label.new()
		live_minute_label.text = "0'"
		live_minute_label.add_theme_font_size_override("font_size", 18)
		v.add_child(live_minute_label)
		live_event_label = Label.new()
		live_event_label.add_theme_color_override("font_color", COLOR_GOLD)
		v.add_child(live_event_label)

		var log_scroll := ScrollContainer.new()
		log_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(log_scroll)
		live_log = RichTextLabel.new()
		live_log.bbcode_enabled = false
		live_log.custom_minimum_size = Vector2(900, 260)
		live_log.scroll_following = true
		log_scroll.add_child(live_log)

		var controls := HBoxContainer.new()
		v.add_child(controls)
		var kick_btn := Button.new()
		kick_btn.text = "Coup d'envoi"
		kick_btn.add_theme_color_override("font_color", COLOR_ACCENT)
		controls.add_child(kick_btn)
		var pause_btn := Button.new()
		pause_btn.text = "Pause / Reprendre"
		controls.add_child(pause_btn)
		var speed := OptionButton.new()
		for s in ["x1", "x3", "x8"]:
			speed.add_item(s)
		speed.select(0)
		controls.add_child(speed)
		var skip_btn := Button.new()
		skip_btn.text = "Passer à la fin"
		controls.add_child(skip_btn)
		var view3d_btn := Button.new()
		view3d_btn.text = "Vue 3D"
		controls.add_child(view3d_btn)

		var threed_holder := PanelContainer.new()
		threed_holder.custom_minimum_size = Vector2(0, 340)
		threed_holder.visible = false
		v.add_child(threed_holder)

		var tact_box := VBoxContainer.new()
		v.add_child(tact_box)
		if gs.career_mode() != "manager":
			tact_box.add_child(_label("Gestion sportive déléguée : les consignes tactiques ne sont pas modifiables depuis ce rôle."))
		else:
			tact_box.add_child(_header("Consignes en direct (effectives pour le reste du match)"))
			var sliders := {}
			var labels := {"mentality": "Mentalité", "pressing": "Pressing", "directness": "Jeu direct"}
			for key in ["mentality", "pressing", "directness"]:
				var sl := HSlider.new()
				sl.min_value = 0
				sl.max_value = 100
				sl.value = int(TacticsManager.get_tactics(gs.manager_club())[key])
				sl.custom_minimum_size = Vector2(260, 18)
				var h := _row(str(labels[key]), sl)
				tact_box.add_child(h)
				sliders[key] = sl
			var apply_t := Button.new()
			apply_t.text = "Appliquer les consignes"
			tact_box.add_child(apply_t)
			apply_t.pressed.connect(func():
				if live_state.is_empty():
					return
				MatchEngine.set_live_tactics(live_state, live_side, {
					"mentality": int(sliders["mentality"].value),
					"pressing": int(sliders["pressing"].value),
					"directness": int(sliders["directness"].value),
				})
				_toast("Consignes appliquées."))

		var quit_btn := Button.new()
		quit_btn.text = "Quitter (le match sera joué jusqu'au bout)"
		v.add_child(quit_btn)
		quit_btn.pressed.connect(func():
			if not live_state.is_empty():
				while not bool(live_state["finished"]):
					MatchEngine.advance(live_state, 1)
				_live_finish())

		kick_btn.pressed.connect(func():
			live_running = true
			_toast("Le match commence !"))
		pause_btn.pressed.connect(func(): live_running = not live_running)
		speed.item_selected.connect(func(idx: int): live_speed = [1.0, 3.0, 8.0][idx])
		skip_btn.pressed.connect(func():
			while not bool(live_state["finished"]):
				MatchEngine.advance(live_state, 1)
			_live_finish())
		view3d_btn.pressed.connect(func():
			if live_3d == null:
				live_3d = Match3DView.new()
				var svp := SubViewportContainer.new()
				svp.stretch = true
				svp.size_flags_vertical = Control.SIZE_EXPAND_FILL
				var svp_v := SubViewport.new()
				svp_v.own_world_3d = true
				svp.add_child(svp_v)
				svp_v.add_child(live_3d)
				live_3d.setup(live_state)
				threed_holder.add_child(svp)
				threed_holder.visible = true)
	)


func _live_step() -> void:
	if live_state.is_empty() or bool(live_state["finished"]):
		return
	var before := (live_state["events"] as Array).size()
	MatchEngine.advance(live_state, 1)
	var events: Array = live_state["events"]
	if live_score_label != null:
		live_score_label.text = "%d - %d" % [int(live_state["th"]["goals"]), int(live_state["ta"]["goals"])]
		live_minute_label.text = "%d'" % int(live_state["minute"])
	for i in range(before, events.size()):
		var e: Dictionary = events[i]
		if str(e["type"]) in ["but", "arret", "carton_jaune", "carton_rouge", "blessure", "remplacement", "tirs_au_but"]:
			live_log.append_text("%d' — %s\n" % [int(e["minute"]), str(e["text"])])
		if live_event_label != null and str(e["type"]) in ["but", "carton_rouge", "tirs_au_but"]:
			live_event_label.text = str(e["text"])
	if live_3d != null:
		live_3d.state = live_state
	if bool(live_state["finished"]):
		_live_finish()


func _live_finish() -> void:
	live_running = false
	if live_state.is_empty():
		return
	var result := MatchEngine.finalize(live_state)
	live_state = {}
	var res := CompetitionManager.complete_live_round(gs, result)
	SaveManager.autosave(gs)
	if live_3d != null:
		live_3d.queue_free()
		live_3d = null
	if res.get("season_ended", false):
		_toast("Saison terminée !")
	_show_match_popup(result)
	_show_hub()


func _nav_button(parent: Control, label: String, action: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.pressed.connect(action)
	parent.add_child(b)


func _header(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", COLOR_ACCENT)
	return l


func _row(label: String, control: Control) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	var l := Label.new()
	l.text = label
	l.custom_minimum_size = Vector2(220, 0)
	h.add_child(l)
	h.add_child(control)
	return h


# ---------------------------------------------------------------- PANNEAUX

func _build_home_panel(parent: Control) -> void:
	var club := gs.manager_club()
	var league: League = gs.leagues.get(club.league_id)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)

	box.add_child(_header("Prochain match"))
	var next_text := "Aucun match à venir (saison terminée)."
	var next_fixture := _next_fixture(league, club)
	if not next_fixture.is_empty():
		next_text = "%s vs %s — Journée %d" % [
			gs.clubs[str(next_fixture["home"])].name, gs.clubs[str(next_fixture["away"])].name,
			league.current_round + 1]
	box.add_child(_label(next_text))

	box.add_child(_header("Derniers résultats"))
	for line in _last_results(league, club):
		box.add_child(_label(line))

	box.add_child(_header("Classement (extrait)"))
	var rows := league.sorted_table()
	var position := league.position_of(club.id)
	box.add_child(_label("Votre position : %d / %d" % [position, league.club_ids.size()]))
	for i in mini(5, rows.size()):
		var c: Club = gs.clubs[str(rows[i]["club_id"])]
		box.add_child(_label("%d. %s — %d pts (%d J)" % [i + 1, c.name, rows[i]["pts"], rows[i]["p"]]))

	box.add_child(_header("Objectif du board"))
	box.add_child(_label(BoardManager.objective_text(gs)))
	box.add_child(_header("Indisponibles"))
	var unavailable := PlayerManager.unavailable_players(gs, club)
	if unavailable.is_empty():
		box.add_child(_label("Effectif au complet."))
	for p in unavailable:
		box.add_child(_label("%s — %s" % [p.full_name(), p.availability_label()]))

	box.add_child(_header("Finances"))
	box.add_child(_label("Trésorerie : %s | Budget transferts : %s | Masse salariale : %s/semaine" % [
		FinanceManager.money_label(club.treasury), FinanceManager.money_label(club.transfer_budget),
		FinanceManager.money_label(PlayerManager.squad_wage_bill(gs, club))]))

	box.add_child(_header("Actualités"))
	for n in gs.news.slice(0, 8):
		box.add_child(_label("S%d S%02d — %s" % [n["season"], n["week"], n["text"]]))


func _build_squad_panel(parent: Control) -> void:
	var club := gs.manager_club()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	box.add_child(_header("Effectif de %s" % club.name))

	var sort_row := HBoxContainer.new()
	box.add_child(sort_row)
	sort_row.add_child(_label("Trier par : "))
	for key in ["overall", "age", "valeur", "poste"]:
		var b := Button.new()
		b.text = key.capitalize()
		var k: String = key
		b.pressed.connect(func():
			squad_sort = k
			_show_hub())
		sort_row.add_child(b)

	var tree := Tree.new()
	tree.columns = 9
	tree.custom_minimum_size = Vector2(900, 480)
	tree.root_hidden = true
	box.add_child(tree)
	var head := tree.create_item()
	for col in ["Nom", "Poste", "Âge", "Note", "Pot.", "Fatigue", "Moral", "Valeur", "État"]:
		head.set_text(_col_index(col), col)
	for p in PlayerManager.sorted_squad(gs, club, squad_sort):
		var item := tree.create_item(head)
		item.set_text(0, p.full_name())
		item.set_text(1, "%s (%s)" % [p.main_position, ", ".join(p.secondary_positions)])
		item.set_text(2, str(p.age(gs.season)))
		item.set_text(3, str(p.overall()))
		item.set_text(4, str(p.potential))
		item.set_text(5, str(p.fatigue))
		item.set_text(6, str(p.morale))
		item.set_text(7, FinanceManager.money_label(p.value))
		item.set_text(8, p.availability_label())
		item.set_metadata(0, p.id)
	tree.item_activated.connect(func():
		var selected := tree.get_selected()
		if selected != null:
			_show_player_sheet(str(selected.get_metadata(0))))


func _col_index(header: String) -> int:
	return ["Nom", "Poste", "Âge", "Note", "Pot.", "Fatigue", "Moral", "Valeur", "État"].find(header)


func _build_table_panel(parent: Control) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	box.add_child(_header("Classements"))
	var league_select := OptionButton.new()
	for lid in gs.leagues:
		league_select.add_item(str(gs.leagues[lid].name))
	league_select.select(0)
	box.add_child(league_select)
	var tree := Tree.new()
	tree.columns = 9
	tree.custom_minimum_size = Vector2(900, 480)
	tree.root_hidden = true
	box.add_child(tree)

	var fill := func():
		tree.clear()
		var league: League = gs.leagues.values()[league_select.selected]
		var rows := league.sorted_table()
		var head := tree.create_item()
		for col in ["#", "Club", "J", "V", "N", "D", "BP", "BC", "Pts"]:
			head.set_text(["#", "Club", "J", "V", "N", "D", "BP", "BC", "Pts"].find(col), col)
		for i in rows.size():
			var row: Dictionary = rows[i]
			var item := tree.create_item(head)
			var c: Club = gs.clubs[str(row["club_id"])]
			item.set_text(0, str(i + 1))
			item.set_text(1, c.name)
			item.set_text(2, str(row["p"]))
			item.set_text(3, str(row["w"]))
			item.set_text(4, str(row["d"]))
			item.set_text(5, str(row["l"]))
			item.set_text(6, str(row["gf"]))
			item.set_text(7, str(row["ga"]))
			item.set_text(8, str(row["pts"]))
	league_select.item_selected.connect(func(_i): fill.call())
	fill.call()


func _build_calendar_panel(parent: Control) -> void:
	var club := gs.manager_club()
	var league: League = gs.leagues.get(club.league_id)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)
	box.add_child(_header("Calendrier de %s — %s" % [club.name, league.name]))
	for r in league.fixtures.size():
		for fixture in league.fixtures[r]:
			if str(fixture["home"]) != club.id and str(fixture["away"]) != club.id:
				continue
			var opponent = str(fixture["away"]) if str(fixture["home"]) == club.id else str(fixture["home"])
			var home_away := "vs" if str(fixture["home"]) == club.id else "@"
			var line := "J%02d %s %s" % [r + 1, home_away, gs.clubs[opponent].name]
			if bool(fixture["played"]):
				line += "  → %d - %d" % [fixture["hg"], fixture["ag"]]
			else:
				line += "  (à venir)"
			box.add_child(_label(line))


func _build_finance_panel(parent: Control) -> void:
	var club := gs.manager_club()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	box.add_child(_header("Finances de %s" % club.name))
	box.add_child(_label("Trésorerie : %s" % FinanceManager.money_label(club.treasury)))
	box.add_child(_label("Budget transferts : %s" % FinanceManager.money_label(club.transfer_budget)))
	box.add_child(_label("Masse salariale : %s / semaine" % FinanceManager.money_label(PlayerManager.squad_wage_bill(gs, club))))
	box.add_child(_label("Stade : %s (%d places, billet %d €)" % [club.stadium_name, club.stadium_capacity, club.ticket_price]))
	box.add_child(_header("Dernières écritures"))
	var history: Array = club.finance_history
	for i in range(history.size() - 1, maxi(history.size() - 11, -1), -1):
		if i < 0:
			break
		var e: Dictionary = history[i]
		box.add_child(_label("S%d S%02d — %+d € : %s" % [e["season"], e["week"], e["net"], e["detail"]]))


func _build_staff_panel(parent: Control) -> void:
	var club := gs.manager_club()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)
	box.add_child(_header("Staff de %s" % club.name))
	var tree := Tree.new()
	tree.columns = 4
	tree.custom_minimum_size = Vector2(700, 400)
	tree.root_hidden = true
	box.add_child(tree)
	var head := tree.create_item()
	for i in ["Nom", "Rôle", "Âge", "Niveau"]:
		head.set_text(i, i)
	for sid in club.staff_ids:
		var s: StaffMember = gs.staff.get(str(sid))
		if s == null:
			continue
		var item := tree.create_item(head)
		item.set_text(0, s.full_name())
		item.set_text(1, s.role_label())
		item.set_text(2, str(s.age))
		item.set_text(3, str(s.skill))


# ---------------------------------------------------------------- OUTILS

func _label(text: String) -> Label:
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# ------------------------------------------------- TACTIQUES

func _build_tactics_panel(parent: Control) -> void:
	var club := gs.manager_club()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	box.add_child(_header("Tactiques \u2014 %s" % club.name))

	var t := TacticsManager.get_tactics(club)
	var formation := OptionButton.new()
	for fname in TacticsManager.FORMATIONS:
		formation.add_item(str(fname))
	formation.select(TacticsManager.FORMATIONS.keys().find(str(t["formation"])))
	box.add_child(_row("Formation", formation))

	var sliders := {}
	var slider_labels := {"mentality": "Mentalité (0 défensif \u2014 100 offensif)", "pressing": "Pressing", "directness": "Jeu direct"}
	for key in ["mentality", "pressing", "directness"]:
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 100
		s.value = int(t[key])
		s.custom_minimum_size = Vector2(300, 20)
		var value_label := _label(str(int(t[key])))
		s.value_changed.connect(func(v: float): value_label.text = str(int(v)))
		var h := _row(str(slider_labels[key]), s)
		h.add_child(value_label)
		box.add_child(h)
		sliders[key] = s

	var line := OptionButton.new()
	for bloc in TacticsManager.BLOCKS:
		line.add_item(bloc.capitalize())
	line.select(TacticsManager.BLOCKS.find(str(t["line"])))
	box.add_child(_row("Bloc défensif", line))

	box.add_child(_header("Onze de départ"))
	var slots: Array = TacticsManager.slots_for(club)
	var custom: Array = club.custom_lineup if club.custom_lineup.size() == slots.size() else []
	var auto := LineupManager.pick_lineup(gs, club)
	var picks: Array = custom if not custom.is_empty() else auto["xi"]
	var pickers: Array = []
	for i in slots.size():
		var slot := str(slots[i])
		var ob := OptionButton.new()
		var candidates: Array = []
		for pid in club.squad:
			var p: Player = gs.players.get(str(pid))
			if p != null and not p.retired and p.is_available():
				candidates.append(p)
		candidates.sort_custom(func(a, b): return LineupManager.effective_rating(gs, a, slot) > LineupManager.effective_rating(gs, b, slot))
		var selected := 0
		for j in candidates.size():
			var p: Player = candidates[j]
			ob.add_item("%s (%s, %d)" % [p.full_name(), p.main_position, p.overall()])
			ob.set_item_metadata(j, p.id)
			if str(picks[i]) == str(p.id):
				selected = j
		ob.select(selected)
		box.add_child(_row("%d. %s" % [i + 1, slot], ob))
		pickers.append({"ob": ob})

	var buttons := HBoxContainer.new()
	box.add_child(buttons)
	var apply_btn := Button.new()
	apply_btn.text = "Appliquer"
	apply_btn.add_theme_color_override("font_color", COLOR_ACCENT)
	buttons.add_child(apply_btn)
	var auto_btn := Button.new()
	auto_btn.text = "Onze automatique"
	buttons.add_child(auto_btn)

	box.add_child(_header("Plans tactiques sauvegardés"))
	var preset_row := HBoxContainer.new()
	box.add_child(preset_row)
	for slot in TacticsManager.MAX_PRESETS:
		var save_b := Button.new()
		save_b.text = "Sauver %d" % (slot + 1)
		save_b.pressed.connect(func():
			var res := TacticsManager.save_preset(club, slot)
			_toast("Plan %d : %s" % [slot + 1, "sauvegardé" if res["ok"] else str(res["error"])]))
		preset_row.add_child(save_b)
		var load_b := Button.new()
		load_b.text = "Charger %d" % (slot + 1)
		load_b.pressed.connect(func():
			var res := TacticsManager.load_preset(club, slot)
			_toast("Plan %d : %s" % [slot + 1, "chargé" if res["ok"] else str(res["error"])])
			_show_hub())
		preset_row.add_child(load_b)

	apply_btn.pressed.connect(func():
		var custom_ids: Array = []
		for picker in pickers:
			var ob: OptionButton = picker["ob"]
			var meta = ob.get_selected_metadata()
			custom_ids.append(str(meta) if meta != null else "")
		club.custom_lineup = TacticsManager.validate_custom_lineup(gs, club, custom_ids)
		var bloc_text := str(line.get_item_text(line.selected)).to_lower()
		var res := TacticsManager.set_tactics(club, {
			"formation": str(formation.get_item_text(formation.selected)),
			"mentality": int(sliders["mentality"].value),
			"pressing": int(sliders["pressing"].value),
			"directness": int(sliders["directness"].value),
			"line": bloc_text,
		})
		_toast("Tactique : %s" % ("appliquée" if res["ok"] else str(res["error"])))
		_show_hub())
	auto_btn.pressed.connect(func():
		TacticsManager.clear_custom_lineup(club)
		_toast("Onze automatique rétabli.")
		_show_hub())


# ------------------------------------------------- ENTRAINEMENT

func _build_training_panel(parent: Control) -> void:
	var club := gs.manager_club()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	box.add_child(_header("Entraînement \u2014 %s" % club.name))
	var t := TrainingManager.get_training(club)

	var focus := OptionButton.new()
	focus.add_item("Équilibré")
	for key in TrainingManager.FOCUSES:
		focus.add_item(key.capitalize())
	focus.select(TrainingManager.FOCUSES.keys().find(str(t["focus"])) + 1 if TrainingManager.FOCUSES.has(str(t["focus"])) else 0)
	box.add_child(_row("Séance de la semaine", focus))

	var intensity := OptionButton.new()
	for key in TrainingManager.INTENSITIES:
		intensity.add_item(key.capitalize())
	intensity.select(TrainingManager.INTENSITIES.keys().find(str(t["intensity"])))
	box.add_child(_row("Intensité", intensity))

	var apply_btn := Button.new()
	apply_btn.text = "Appliquer"
	apply_btn.add_theme_color_override("font_color", COLOR_ACCENT)
	box.add_child(apply_btn)
	apply_btn.pressed.connect(func():
		var focus_key := "equilibre"
		if focus.selected > 0:
			focus_key = str(TrainingManager.FOCUSES.keys()[focus.selected - 1])
		var intensity_key := str(TrainingManager.INTENSITIES.keys()[intensity.selected])
		var res := TrainingManager.set_training(club, {"focus": focus_key, "intensity": intensity_key})
		_toast("Entraînement : %s" % ("programmé" if res["ok"] else str(res["error"])))
		_show_hub())

	box.add_child(_header("Encadrement"))
	box.add_child(_label("Niveau moyen des entraîneurs : %d / 100" % int(TrainingManager.coach_average(gs, club))))
	box.add_child(_label("Effets hebdomadaires : gains d'attributs possibles (jamais garantis), fatigue selon intensité, risque de blessure accru en intensité élevée."))
	box.add_child(_label("Récupération fait baisser la fatigue ; cohésion améliore le moral."))


# ------------------------------------------------- MERCATO

func _build_transfer_panel(parent: Control) -> void:
	var club := gs.manager_club()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	parent.add_child(box)
	box.add_child(_header("Mercato \u2014 %s" % club.name))
	box.add_child(_label("%s | Budget transferts : %s | Trésorerie : %s" % [
		TransferManager.window_label(gs),
		FinanceManager.money_label(club.transfer_budget),
		FinanceManager.money_label(club.treasury)]))

	box.add_child(_header("Offres reçues"))
	if gs.incoming_offers.is_empty():
		box.add_child(_label("Aucune offre en attente."))
	for i in gs.incoming_offers.size():
		var offer: Dictionary = gs.incoming_offers[i]
		var h := HBoxContainer.new()
		box.add_child(h)
		h.add_child(_label("%s propose %s pour %s (salaire proposé %s) \u2014 expire semaine %d" % [
			str(offer["from"]), FinanceManager.money_label(int(offer["fee"])),
			str(offer["player_name"]), FinanceManager.money_label(int(offer["wage"])),
			int(offer["expires_week"])]))
		var accept_btn := Button.new()
		accept_btn.text = "Accepter"
		var accept_idx := i
		accept_btn.pressed.connect(func():
			var res := TransferManager.accept_offer(gs, accept_idx)
			_toast("Offre : %s" % ("transfert réalisé" if res["ok"] else str(res["error"])))
			_show_hub())
		h.add_child(accept_btn)
		var reject_btn := Button.new()
		reject_btn.text = "Refuser"
		var reject_idx := i
		reject_btn.pressed.connect(func():
			TransferManager.reject_offer(gs, reject_idx)
			_show_hub())
		h.add_child(reject_btn)

	box.add_child(_header("Chercher un joueur"))
	var pos_filter := OptionButton.new()
	pos_filter.add_item("Tous postes")
	for pos in Attributes.POSITIONS:
		pos_filter.add_item(pos)
	box.add_child(_row("Filtre poste", pos_filter))
	var tree := Tree.new()
	tree.columns = 6
	tree.custom_minimum_size = Vector2(860, 260)
	tree.root_hidden = true
	box.add_child(tree)
	var fill_market := func():
		tree.clear()
		var head := tree.create_item()
		for col in ["Nom", "Poste", "Club", "Note", "Âge", "Valeur"]:
			head.set_text(["Nom", "Poste", "Club", "Note", "Âge", "Valeur"].find(col), col)
		var pool: Array = []
		for pid in gs.players:
			var p: Player = gs.players[pid]
			if p.retired or str(p.club_id) == club.id:
				continue
			if pos_filter.selected > 0 and p.main_position != str(Attributes.POSITIONS[pos_filter.selected - 1]):
				continue
			pool.append(p)
		pool.sort_custom(func(a, b): return a.overall() > b.overall())
		for j in mini(pool.size(), 40):
			var p: Player = pool[j]
			var item := tree.create_item(head)
			var club_name := "Agents libres" if str(p.club_id) == "" else str(gs.clubs.get(p.club_id, Club.new()).name)
			item.set_text(0, p.full_name())
			item.set_text(1, p.main_position)
			item.set_text(2, club_name)
			item.set_text(3, str(p.overall()))
			item.set_text(4, str(p.age(gs.season)))
			item.set_text(5, FinanceManager.money_label(p.value))
			item.set_metadata(0, p.id)
	fill_market.call()
	pos_filter.item_selected.connect(func(_idx: int): fill_market.call())
	tree.item_activated.connect(func():
		var selected := tree.get_selected()
		if selected != null:
			_offer_dialog(str(selected.get_metadata(0))))
	box.add_child(_label("Double-cliquez sur un joueur pour faire une offre."))

	box.add_child(_header("Mon effectif \u2014 vente, prolongation, résiliation"))
	var my_tree := Tree.new()
	my_tree.columns = 4
	my_tree.custom_minimum_size = Vector2(860, 200)
	my_tree.root_hidden = true
	box.add_child(my_tree)
	var head2 := my_tree.create_item()
	for col in ["Nom", "Note", "Contrat", "Listé"]:
		head2.set_text(["Nom", "Note", "Contrat", "Listé"].find(col), col)
	for p in PlayerManager.sorted_squad(gs, club, "overall"):
		var item := my_tree.create_item(head2)
		item.set_text(0, p.full_name())
		item.set_text(1, str(p.overall()))
		item.set_text(2, "jusqu'en %d" % p.contract_end)
		item.set_text(3, "Oui" if club.transfer_list.has(p.id) else "Non")
		item.set_metadata(0, p.id)
	var actions := HBoxContainer.new()
	box.add_child(actions)
	var renew_btn := Button.new()
	renew_btn.text = "Prolonger (+2 ans, +10 %)"
	actions.add_child(renew_btn)
	var list_btn := Button.new()
	list_btn.text = "Lister / retirer de la liste"
	actions.add_child(list_btn)
	var release_btn := Button.new()
	release_btn.text = "Résilier"
	actions.add_child(release_btn)
	renew_btn.pressed.connect(func():
		var sel := my_tree.get_selected()
		if sel == null:
			_toast("Sélectionnez un joueur.")
			return
		var p: Player = gs.players.get(str(sel.get_metadata(0)))
		if p != null:
			var res := TransferManager.renew_contract(gs, p, 2, int(p.wage * 1.1))
			_toast("Prolongation : %s" % ("signée" if res["ok"] else str(res["error"])))
		_show_hub())
	list_btn.pressed.connect(func():
		var sel := my_tree.get_selected()
		if sel == null:
			_toast("Sélectionnez un joueur.")
			return
		var p: Player = gs.players.get(str(sel.get_metadata(0)))
		if p != null:
			var listed := TransferManager.toggle_transfer_list(gs, p)
			_toast("%s : %s" % [p.full_name(), "listé au transfert" if listed else "retiré de la liste"])
		_show_hub())
	release_btn.pressed.connect(func():
		var sel := my_tree.get_selected()
		if sel == null:
			_toast("Sélectionnez un joueur.")
			return
		var p: Player = gs.players.get(str(sel.get_metadata(0)))
		if p != null:
			var res := TransferManager.release_player(gs, p)
			var msg := str(res["error"]) if not res["ok"] else "effective (indemnité %s)" % FinanceManager.money_label(int(res["cost"]))
			_toast("Résiliation : %s" % msg)
		_show_hub())

	box.add_child(_header("Derniers transferts du monde"))
	var log_start := maxi(0, gs.transfers.size() - 10)
	for i in range(gs.transfers.size() - 1, log_start - 1, -1):
		var tr: Dictionary = gs.transfers[i]
		box.add_child(_label("S%d \u2014 %s vers %s : %s (%s)" % [
			int(tr["season"]), str(tr["from"]), str(tr["to"]), str(tr["player_name"]),
			FinanceManager.money_label(int(tr["fee"]))]))
	if gs.transfers.is_empty():
		box.add_child(_label("Aucun transfert réalisé pour l'instant."))


func _offer_dialog(pid: String) -> void:
	var p: Player = gs.players.get(pid)
	if p == null:
		return
	var club := gs.manager_club()
	var dialog := AcceptDialog.new()
	dialog.title = "Offre pour %s" % p.full_name()
	dialog.min_size = Vector2i(560, 340)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	dialog.add_child(box)
	var is_free := str(p.club_id) == ""
	box.add_child(_label("%s \u2014 %s \u2014 Note %d \u2014 Valeur %s \u2014 Salaire actuel %s/sem." % [
		p.full_name(), p.main_position, p.overall(),
		FinanceManager.money_label(p.value), FinanceManager.money_label(p.wage)]))
	var ask := TransferManager.ask_price(p, gs.season) if not is_free else 0
	box.add_child(_label("Demande du club : %s | Budget disponible : %s" % [
		FinanceManager.money_label(ask), FinanceManager.money_label(club.transfer_budget)]))
	var fee := SpinBox.new()
	fee.min_value = 0
	fee.max_value = 200000000
	fee.step = 50000
	fee.value = ask
	box.add_child(_row("Indemnité de transfert", fee))
	var wage := SpinBox.new()
	wage.min_value = 0
	wage.max_value = 5000000
	wage.step = 500
	wage.value = TransferManager.wage_ask(gs, p, club) if not is_free else int(p.wage * 1.1)
	box.add_child(_row("Salaire hebdomadaire proposé", wage))
	var send := Button.new()
	send.text = "Envoyer l'offre"
	send.add_theme_color_override("font_color", COLOR_ACCENT)
	box.add_child(send)
	send.pressed.connect(func():
		var res := TransferManager.make_offer(gs, club, p, int(fee.value), int(wage.value))
		_toast("Offre : %s" % ("acceptée, transfert réalisé" if res["ok"] else str(res["error"])))
		dialog.queue_free()
		_show_hub())
	add_child(dialog)
	dialog.popup_centered()


func _next_fixture(league: League, club: Club) -> Dictionary:
	for r in range(league.current_round, league.fixtures.size()):
		for fixture in league.fixtures[r]:
			if str(fixture["home"]) == club.id or str(fixture["away"]) == club.id:
				return fixture
	return {}


func _last_results(league: League, club: Club) -> Array:
	var out: Array = []
	for r in range(league.current_round - 1, -1, -1):
		for fixture in league.fixtures[r]:
			if str(fixture["home"]) != club.id and str(fixture["away"]) != club.id:
				continue
			if not bool(fixture["played"]):
				continue
			var opponent = str(fixture["away"]) if str(fixture["home"]) == club.id else str(fixture["home"])
			out.append("J%02d %s %s : %d - %d" % [r + 1, gs.clubs[opponent].name, "à domicile" if str(fixture["home"]) == club.id else "à l'extérieur", fixture["hg"], fixture["ag"]])
		if out.size() >= 5:
			break
	return out


func _show_player_sheet(pid: String) -> void:
	var p: Player = gs.players.get(pid)
	if p == null:
		return
	var dialog := AcceptDialog.new()
	dialog.title = p.full_name()
	dialog.min_size = Vector2i(640, 520)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(600, 460)
	dialog.add_child(scroll)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(560, 0)
	box.add_theme_constant_override("separation", 4)
	scroll.add_child(box)

	var club_name := "Sans club" if str(p.club_id) == "" else str(gs.clubs.get(p.club_id, Club.new()).name)
	box.add_child(_label("%s — %s, %d ans — %s — %s (%d cm), %s" % [
		p.full_name(), NameGenerator.nationality_label(p.nationality), p.age(gs.season),
		club_name, p.main_position, p.height_cm, p.foot]))
	box.add_child(_label("Note : %d | Potentiel : %d | Valeur : %s | Salaire : %s/sem." % [
		p.overall(), p.potential, FinanceManager.money_label(p.value), FinanceManager.money_label(p.wage)]))
	box.add_child(_label("Contrat jusqu'en %d | Moral : %d | Forme : %d | Fatigue : %d | %s" % [
		p.contract_end, p.morale, p.form, p.fatigue, p.availability_label()]))
	box.add_child(_label("Personnalité : %s | Réputation : %d" % [p.personality, p.reputation]))

	box.add_child(_header("Attributs"))
	for group in Attributes.ATTRIBUTE_GROUPS:
		var line := "%s : " % group.capitalize()
		for attr in Attributes.ATTRIBUTE_GROUPS[group]:
			line += "%s %d   " % [attr.capitalize(), int(p.attributes.get(attr, 0))]
		box.add_child(_label(line))

	box.add_child(_header("Saison %s" % gs.season_label()))
	box.add_child(_label(_stats_line(p.season_stats)))
	box.add_child(_header("Carrière"))
	box.add_child(_label(_stats_line(p.career_stats)))
	box.add_child(_header("Historique par saison"))
	for h in p.history:
		box.add_child(_label("%d-%d : %d matchs, %d buts, %d passes dé., note %.2f" % [
			h["season"], h["season"] + 1, h["matches"], h["goals"], h["assists"], h.get("rating", 0.0)]))
	add_child(dialog)
	dialog.popup_centered()


func _stats_line(stats: Dictionary) -> String:
	return "%d matchs, %d min, %d buts, %d passes dé., %d tirs, %d passes (%d %s), note moyenne %.2f" % [
		stats["matches"], stats["minutes"], stats["goals"], stats["assists"],
		stats["shots"], stats["passes"], stats["passes_ok"], "réussies",
		(float(stats["rating_sum"]) / stats["matches"]) if int(stats["matches"]) > 0 else 0.0]


func _build_president_panel(parent: Control) -> void:
	var club := gs.manager_club()
	if club == null:
		parent.add_child(_label("Club introuvable."))
		return
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, 0)
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)

	box.add_child(_header("Présidence de %s" % club.name))
	box.add_child(_label("Fortune personnelle : %s | Trésorerie du club : %s | Budget transferts : %s" % [
		FinanceManager.money_label(int(gs.career.get("fortune", 0))),
		FinanceManager.money_label(club.treasury),
		FinanceManager.money_label(club.transfer_budget)]))
	box.add_child(_label("Stade : %s (%d places) | Installations : niveau %d/%d | Objectif : top %d" % [
		club.stadium_name, club.stadium_capacity, club.facilities,
		PresidentManager.MAX_FACILITIES, club.expectation]))
	box.add_child(_label("La gestion sportive (tactique, compos, entraînements) est déléguée au manager du club : les résultats dépendent de son niveau et de l'effectif."))

	var funds_row := HBoxContainer.new()
	box.add_child(funds_row)
	var inject_spin := SpinBox.new()
	inject_spin.min_value = 1
	inject_spin.max_value = 500
	inject_spin.value = 5
	inject_spin.suffix = " M"
	funds_row.add_child(inject_spin)
	var inject_t := Button.new()
	inject_t.text = "Investir dans les transferts"
	funds_row.add_child(inject_t)
	inject_t.pressed.connect(func():
		var res := PresidentManager.inject_funds(gs, int(inject_spin.value) * 1000000, true)
		_toast(str(res["error"]) if not res["ok"] else "%s vers le budget transferts." % FinanceManager.money_label(int(res["amount"])))
		_show_hub())
	var inject_c := Button.new()
	inject_c.text = "Renflouer la trésorerie"
	funds_row.add_child(inject_c)
	inject_c.pressed.connect(func():
		var res := PresidentManager.inject_funds(gs, int(inject_spin.value) * 1000000, false)
		_toast(str(res["error"]) if not res["ok"] else "%s vers la trésorerie." % FinanceManager.money_label(int(res["amount"])))
		_show_hub())

	var withdraw_row := HBoxContainer.new()
	box.add_child(withdraw_row)
	var withdraw_spin := SpinBox.new()
	withdraw_spin.min_value = 1
	withdraw_spin.max_value = 500
	withdraw_spin.value = 1
	withdraw_spin.suffix = " M"
	withdraw_row.add_child(withdraw_spin)
	var withdraw_btn := Button.new()
	withdraw_btn.text = "Prélever sur la trésorerie"
	withdraw_row.add_child(withdraw_btn)
	withdraw_btn.pressed.connect(func():
		var res := PresidentManager.withdraw_funds(gs, int(withdraw_spin.value) * 1000000)
		_toast(str(res["error"]) if not res["ok"] else "%s prélevés." % FinanceManager.money_label(int(res["amount"])))
		_show_hub())

	var infra_row := HBoxContainer.new()
	box.add_child(infra_row)
	var stadium_btn := Button.new()
	stadium_btn.text = "Agrandir le stade (+3000 places, 4 M)"
	infra_row.add_child(stadium_btn)
	stadium_btn.pressed.connect(func():
		var res := PresidentManager.expand_stadium(gs)
		_toast(str(res["error"]) if not res["ok"] else "Stade agrandi : %d places." % gs.manager_club().stadium_capacity)
		_show_hub())
	var fac_btn := Button.new()
	fac_btn.text = "Investir dans les installations"
	infra_row.add_child(fac_btn)
	fac_btn.pressed.connect(func():
		var res := PresidentManager.invest_facilities(gs)
		_toast(str(res["error"]) if not res["ok"] else "Installations améliorées : entraînements et jeunes bénéficient du niveau %d." % gs.manager_club().facilities)
		_show_hub())

	box.add_child(_header("Direction sportive (déléguée)"))
	var current_mgr := PresidentManager._find_manager(gs, club)
	box.add_child(_label("Manager en poste : %s (niveau %d)" % [current_mgr.full_name() if current_mgr != null else "aucun", current_mgr.skill if current_mgr != null else 0]))
	var fire_btn := Button.new()
	fire_btn.text = "Licencier le manager (indemnité + coût)"
	box.add_child(fire_btn)
	fire_btn.pressed.connect(func():
		var res := PresidentManager.fire_manager(gs)
		_toast(str(res["error"]) if not res["ok"] else "Manager licencié.")
		_show_hub())

	var candidates := PresidentManager.manager_candidates(gs)
	for cand in candidates:
		var row := HBoxContainer.new()
		box.add_child(row)
		row.add_child(_label("%s, %d ans, niveau %d — signature %s" % [cand["name"], cand["age"], cand["skill"], FinanceManager.money_label(int(cand["cost"]))]))
		var hire := Button.new()
		hire.text = "Nommer"
		row.add_child(hire)
		hire.pressed.connect(func():
			var res := PresidentManager.hire_manager(gs, cand)
			_toast(str(res["error"]) if not res["ok"] else "%s est nommé manager." % str(cand["name"]))
			_show_hub())

	var obj_row := HBoxContainer.new()
	box.add_child(obj_row)
	var obj_spin := SpinBox.new()
	obj_spin.min_value = 1
	obj_spin.max_value = 20
	obj_spin.value = club.expectation
	obj_row.add_child(obj_spin)
	var obj_btn := Button.new()
	obj_btn.text = "Fixer l'objectif (top N)"
	obj_row.add_child(obj_btn)
	obj_btn.pressed.connect(func():
		PresidentManager.set_objective(gs, int(obj_spin.value))
		_show_hub())


func _build_player_panel(parent: Control) -> void:
	var p := PlayerCareerManager.career_player(gs)
	if p == null:
		parent.add_child(_label("Joueur introuvable."))
		return
	var club := gs.player_club(p)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, 0)
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)

	box.add_child(_header("Ma carrière — %s" % p.full_name()))
	box.add_child(_label("%s, %d ans — %s — %s" % [
		NameGenerator.nationality_label(p.nationality), p.age(gs.season),
		p.main_position, club.name if club != null else "sans club"]))
	box.add_child(_label("Niveau %d / potentiel %d — Valeur %s — Salaire %s/semaine — Contrat jusqu'en %d" % [
		p.overall(), p.potential, FinanceManager.money_label(p.value),
		FinanceManager.money_label(p.wage), p.contract_end]))
	box.add_child(_label("Saison : %d matchs, %d buts, %d passes dé., note %.2f" % [
		int(p.season_stats["matches"]), int(p.season_stats["goals"]),
		int(p.season_stats["assists"]), p.season_rating()]))
	box.add_child(_label("Carrière : %d matchs, %d buts" % [
		int(p.career_stats["matches"]), int(p.career_stats["goals"])]))
	var nt: Dictionary = gs.national_teams.get(p.nationality, {})
	var sel_label := "Non sélectionné en équipe nationale"
	if nt.has("name") and (nt["squad"] as Array).has(p.id):
		sel_label = "Sélectionné en %s — %d sélections, %d buts" % [nt["name"], p.caps, p.intl_goals]
	elif p.caps > 0:
		sel_label = "%d sélections, %d buts en équipe nationale" % [p.caps, p.intl_goals]
	box.add_child(_label(sel_label))
	box.add_child(_label("Votre temps de jeu dépend de votre niveau face à la concurrence : brillez quand vous jouez pour gagner votre place."))

	var offers: Array = gs.career.get("player_offers", [])
	if not offers.is_empty():
		box.add_child(_header("Propositions (contrat en fin de parcours)"))
		for i in offers.size():
			var offer: Dictionary = offers[i]
			var row := HBoxContainer.new()
			box.add_child(row)
			var kind := "Prolongation" if str(offer["kind"]) == "prolongation" else "Transfert"
			var fee_txt := "" if int(offer["fee"]) == 0 else ", indemnité %s" % FinanceManager.money_label(int(offer["fee"]))
			row.add_child(_label("%s — %s : %s/semaine, %d ans%s" % [
				kind, offer["club_name"], FinanceManager.money_label(int(offer["wage"])), int(offer["years"]), fee_txt]))
			var accept := Button.new()
			accept.text = "Accepter"
			row.add_child(accept)
			accept.pressed.connect(func():
				var res := PlayerCareerManager.accept_offer(gs, i)
				_toast(str(res["error"]) if not res["ok"] else "Contrat signé !")
				_show_hub())


func _show_match_popup(result: Dictionary) -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Résultat — %s" % result["competition"]
	dialog.min_size = Vector2i(700, 560)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(660, 500)
	dialog.add_child(scroll)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(620, 0)
	box.add_theme_constant_override("separation", 4)
	scroll.add_child(box)

	box.add_child(_header("%s %d - %d %s" % [result["home_name"], result["hg"], result["ag"], result["away_name"]]))
	var home_stats: Dictionary = result["stats"]["home"]
	var away_stats: Dictionary = result["stats"]["away"]
	box.add_child(_label("Possession %s %% - %s %% | Tirs %d-%d (cadrés %d-%d) | xG %.2f-%.2f" % [
		home_stats["possession"], away_stats["possession"], home_stats["shots"], away_stats["shots"],
		home_stats["shots_on"], away_stats["shots_on"], home_stats["xg"], away_stats["xg"]]))
	box.add_child(_label("Passes %d-%d | Corners %d-%d | Fautes %d-%d | Distance %.1f-%.1f km" % [
		home_stats["passes"], away_stats["passes"], home_stats["corners"], away_stats["corners"],
		home_stats["fouls"], away_stats["fouls"], home_stats["distance"], away_stats["distance"]]))

	box.add_child(_header("Chronologie"))
	var chrono := VBoxContainer.new()
	box.add_child(chrono)
	var key_types: Array = ["but", "carton_rouge", "blessure", "suspension"]
	var my_club_id := str(gs.career.get("club_id", ""))
	var render_chrono := func(highlights_only: bool) -> void:
		for child in chrono.get_children():
			chrono.remove_child(child)
			child.queue_free()
		for e in result["events"]:
			if not highlights_only or e["type"] in key_types or str(e["team"]) == my_club_id:
				chrono.add_child(_label("%02d' %s" % [e["minute"], e["text"]]))
	render_chrono.call(true)
	var filter_btn := CheckButton.new()
	filter_btn.text = "Temps forts uniquement"
	filter_btn.button_pressed = true
	filter_btn.toggled.connect(func(on: bool): render_chrono.call(on))
	box.add_child(filter_btn)

	box.add_child(_header("Meilleures notes"))
	var ratings: Array = []
	for pid in result["player_stats"]:
		var entry: Dictionary = result["player_stats"][pid]
		if int(entry["minutes"]) > 0:
			var p: Player = gs.players.get(str(pid))
			if p != null:
				ratings.append({"p": p, "r": float(entry["rating"]), "g": int(entry["goals"])})
	ratings.sort_custom(func(a, b): return a["r"] > b["r"])
	for i in mini(5, ratings.size()):
		box.add_child(_label("%s — %.1f (%d buts)" % [ratings[i]["p"].full_name(), ratings[i]["r"], ratings[i]["g"]]))
	add_child(dialog)
	dialog.popup_centered()


# ---------------------------------------------------------------- MENUS SECONDAIRES

func _on_world_stats() -> void:
	var total_overall := 0.0
	var best: Player = null
	var gks := 0
	for pid in gs.players:
		var p: Player = gs.players[pid]
		if p.retired:
			continue
		total_overall += p.overall()
		if p.main_position == "G":
			gks += 1
		if best == null or p.overall() > best.overall():
			best = p
	var richest: Club = null
	for cid in gs.clubs:
		var c: Club = gs.clubs[cid]
		if richest == null or c.treasury > richest.treasury:
			richest = c
	_toast("Monde : %d joueurs actifs (%d gardiens), %d clubs, %d championnats.\nNote moyenne : %.1f\nMeilleur joueur : %s (%d)\nClub le plus riche : %s (%s)" % [
		gs.players.size(), gks, gs.clubs.size(), gs.leagues.size(),
		total_overall / maxi(gs.players.size(), 1),
		best.full_name() + " (" + str(best.overall()) + ")" if best != null else "-",
		best.overall() if best != null else 0,
		richest.name if richest != null else "-", FinanceManager.money_label(richest.treasury) if richest != null else "-"])


func _on_trophies() -> void:
	var text := "Palmarès des saisons simulées :\n\n"
	if gs.history.is_empty():
		text += "Aucune saison terminée pour l'instant."
	for h in gs.history:
		text += "Saison %d-%d\n" % [h["season"], h["season"] + 1]
		for lid in h["champions"]:
			text += "  %s : %s (%s pts)\n" % [str(gs.leagues.get(lid, League.new()).name), h["champions"][lid]["club"], h["champions"][lid]["pts"]]
		for lid in h["top_scorers"]:
			text += "  Meilleur buteur : %s (%s buts)\n" % [h["top_scorers"][lid]["player"], h["top_scorers"][lid]["goals"]]
	_toast(text)


func _on_settings() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Paramètres"
	var box := VBoxContainer.new()
	dialog.add_child(box)
	var check := CheckButton.new()
	check.text = "Plein écran"
	check.button_pressed = bool(settings.get("fullscreen", false))
	box.add_child(check)
	var fps := OptionButton.new()
	for entry in [["30", 30], ["60", 60], ["120", 120], ["Illimité", 0]]:
		fps.add_item(entry[0])
	fps.select([30, 60, 120, 0].find(int(settings.get("max_fps", 60))) if [30, 60, 120, 0].has(int(settings.get("max_fps", 60))) else 1)
	box.add_child(_row("Limite de FPS", fps))
	fps.item_selected.connect(func(idx: int):
		settings["max_fps"] = [30, 60, 120, 0][idx]
		_save_settings())

	var ui_scale := OptionButton.new()
	var scales: Array = [0.85, 1.0, 1.25]
	for entry in ["Compacte (0,85)", "Normale (1,0)", "Grande (1,25)"]:
		ui_scale.add_item(str(entry))
	ui_scale.select(maxi(scales.find(float(settings.get("ui_scale", 1.0))), 0))
	box.add_child(_row("Taille de l'interface", ui_scale))
	ui_scale.item_selected.connect(func(idx: int):
		settings["ui_scale"] = scales[idx]
		_save_settings()
		_apply_theme())

	var shadows := CheckButton.new()
	shadows.text = "Ombres de la vue 3D (désactiver sur machine peu puissante)"
	shadows.button_pressed = bool(settings.get("shadows_3d", true))
	box.add_child(shadows)
	shadows.toggled.connect(func(on):
		settings["shadows_3d"] = on
		_save_settings())

	var note := Label.new()
	note.text = "Les réglages sont appliqués immédiatement et conservés entre les sessions."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(420, 0)
	box.add_child(note)
	add_child(dialog)
	dialog.popup_centered()


func _on_export_db() -> void:
	var path := SaveManager.export_world_json(gs)
	if path == "":
		_toast("Export impossible.")
	else:
		_toast("Base exportée en JSON :\n%s" % path)


func _on_project_status() -> void:
	_toast("""État du projet (honnête) :
[FAIT] Phase 1 — Fondations : monde, joueurs, clubs, staff, championnats avec montées/descentes, moteur de simulation de match, statistiques, classements, finances de base, board, développement des joueurs, sauvegardes vérifiées, carrière manager.
[EN COURS] Phase 2 — Management : éditeur tactique, entraînements planifiés, mercato complet (transferts, prêts, agents), réseau de recrutement.
[À VENIR] Phase 3 — Simulation avancée : coupes, compétitions internationales, xG raffiné, décisions tactiques en cours de match.
[À VENIR] Phase 4 — Moteur 3D : terrain, joueurs 3D animés, ballon physique, caméras, interface de match.
[À VENIR] Phase 5 — Carrières président / joueur, équipes nationales.
[À VENIR] Phase 6 — Optimisation et export Windows/Android finaux.""")


func _load_settings() -> void:
	settings = SettingsManager.load_settings()
	SettingsManager.apply(settings)


func _save_settings() -> void:
	SettingsManager.save_settings(settings)
	SettingsManager.apply(settings)
