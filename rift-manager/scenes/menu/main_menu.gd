class_name MainMenu
extends Control
## Hauptmenü (GDD 15, Hauptmenü; Plan UI1): links Titel und Knöpfe, rechts die gewählte
## Ansicht (Neues Spiel, Laden, Einstellungen).
##
## - Neues Spiel: Modus (GM; Career ausgegraut „kommt später“), Team, Seed (optional).
##   Die Welt entsteht im Hintergrund (GameState.new_game) mit Overlay.
## - Laden: Liste der Spielstände (SaveSlotRow). Alte Stände ohne Team fragen nach dem Team.
## - Einstellungen: Spieleinstellungen für neue Spiele (noch wirkungslose ausgegraut) und
##   UI-Skalierung (gespeichert in user://ui.cfg).
## - Entwicklung (nur Debug-Build): die bisherigen Bildschirme Match, Saison, Welt.
##
## Das Layout entsteht im Code (_build); Farben und Schriften aus dem Theme.

## Eine Welt mit „dein Team“ ist bereit: main.gd wechselt in den Spielrahmen.
signal game_ready
## „Entwicklung“ gedrückt.
signal dev_requested

const SAVE_SLOT_ROW: PackedScene = preload("res://scenes/components/save_slot_row.tscn")

var _content: PanelContainer = null
var _views: Dictionary[String, Control] = {}
var _resume_button: Button = null
var _message: Label = null
var _confirm: ConfirmationDialog = null
var _pending_action: Callable = Callable()

# Neues Spiel
var _picker: TeamPicker = null
var _seed_spin: SpinBox = null
var _start_button: Button = null
var _selection_label: Label = null
# Laden
var _saves_list: VBoxContainer = null
var _saves_empty: Label = null
# Team wählen für geladene Welt ohne Team
var _late_picker: TeamPicker = null
var _late_button: Button = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	var state := App.state()
	state.busy_changed.connect(_on_busy_changed)
	state.message.connect(_on_message)
	_show_view("")


func _exit_tree() -> void:
	var state := App.state()
	if state == null:
		return
	if state.busy_changed.is_connected(_on_busy_changed):
		state.busy_changed.disconnect(_on_busy_changed)
	if state.message.is_connected(_on_message):
		state.message.disconnect(_on_message)


## Beim Zurückkehren aus dem Spiel: Fortsetzen-Knopf und Ansicht aktualisieren.
func refresh() -> void:
	_resume_button.visible = App.state().has_world()
	_show_view("")


# --- Aufbau -------------------------------------------------------------------

func _build() -> void:
	var bg := PanelContainer.new()
	bg.theme_type_variation = &"Background"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 56)
	bg.add_child(margin)
	var row := UiBuild.hbox(48)
	margin.add_child(row)

	# Linke Spalte: Titel und Knöpfe
	var left := UiBuild.vbox(14)
	left.custom_minimum_size = Vector2(400, 0)
	row.add_child(left)
	left.add_child(UiBuild.label("RIFT MANAGER", &"HeroTitleLabel"))
	left.add_child(UiBuild.label("LoL-Esport-Manager · Fanprojekt, nicht kommerziell", &"MutedLabel"))
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 36)
	left.add_child(gap)
	_resume_button = UiBuild.button("Weiterspielen", &"MenuBigButton", func() -> void: game_ready.emit())
	_resume_button.visible = false
	left.add_child(_resume_button)
	left.add_child(UiBuild.button("Neues Spiel", &"MenuBigButton", _show_view.bind("new")))
	left.add_child(UiBuild.button("Laden", &"MenuBigButton", _show_view.bind("load")))
	left.add_child(UiBuild.button("Einstellungen", &"MenuBigButton", _show_view.bind("settings")))
	if OS.is_debug_build():
		var dev := UiBuild.button("Entwicklung", &"MenuBigButton", func() -> void: dev_requested.emit())
		dev.tooltip_text = "Die bisherigen Bildschirme Match, Saison und Welt (nur im Debug-Build)."
		left.add_child(dev)
	left.add_child(UiBuild.button("Beenden", &"MenuBigButton", func() -> void: get_tree().quit()))
	for b: Node in left.get_children():
		if b is Button:
			(b as Button).alignment = HORIZONTAL_ALIGNMENT_LEFT
	left.add_child(UiBuild.spacer())
	_message = UiBuild.label("", &"MutedLabel", true)
	left.add_child(_message)
	left.add_child(UiBuild.label("Schrift: Inter (SIL Open Font License)", &"SmallMutedLabel"))

	# Rechte Seite: Ansichten
	_content = PanelContainer.new()
	_content.theme_type_variation = &"MenuPanel"
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_content)
	_views["new"] = _build_new_game()
	_views["load"] = _build_load()
	_views["settings"] = _build_settings()
	_views["team"] = _build_late_team()
	for view: Control in _views.values():
		_content.add_child(view)

	_confirm = ConfirmationDialog.new()
	_confirm.ok_button_text = "Ja"
	_confirm.cancel_button_text = "Abbrechen"
	_confirm.confirmed.connect(_on_confirmed)
	add_child(_confirm)


## Zeigt eine Ansicht rechts ("" = keine, nur das Menü).
func _show_view(id: String) -> void:
	_content.visible = not id.is_empty()
	for key: String in _views:
		_views[key].visible = key == id
	if id == "load":
		_refresh_saves()
	elif id == "new":
		_picker.show_teams(Database.get_all_teams())
		_update_selection("")


## Ansicht mit Überschrift und scrollbarem Inhalt; footer (optional) bleibt unten stehen.
func _view(title: String, body: Control, footer: Control = null) -> Control:
	var box := UiBuild.vbox(16)
	box.add_child(UiBuild.label(title, &"PageTitleLabel"))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)
	box.add_child(scroll)
	if footer != null:
		box.add_child(HSeparator.new())
		box.add_child(footer)
	return box


# --- Neues Spiel --------------------------------------------------------------

func _build_new_game() -> Control:
	var body := UiBuild.vbox(14)

	body.add_child(UiBuild.label("1 · Modus", &"SectionLabel"))
	var modes := UiBuild.hbox(12)
	body.add_child(modes)
	var mode_group := ButtonGroup.new()
	var gm := UiBuild.button("GM-Modus\nDu führst ein Team als General Manager.", &"MenuBigButton")
	gm.toggle_mode = true
	gm.button_group = mode_group
	gm.button_pressed = true
	gm.alignment = HORIZONTAL_ALIGNMENT_LEFT
	gm.custom_minimum_size = Vector2(360, 0)
	modes.add_child(gm)
	var career := UiBuild.button("Career-Modus\nkommt später", &"MenuBigButton")
	career.toggle_mode = true
	career.button_group = mode_group
	career.disabled = true
	career.alignment = HORIZONTAL_ALIGNMENT_LEFT
	career.custom_minimum_size = Vector2(360, 0)
	career.tooltip_text = "Career-Modus: kommt später."
	modes.add_child(career)

	body.add_child(UiBuild.label("2 · Team", &"SectionLabel"))
	body.add_child(UiBuild.label("Dein Team bestimmt Startseite und Hervorhebung. Entscheidungen trifft vorerst weiter die KI.",
			&"MutedLabel", true))
	_picker = TeamPicker.new()
	_picker.team_selected.connect(_update_selection)
	body.add_child(_picker)

	var footer := UiBuild.hbox(12)
	footer.add_child(UiBuild.label("Seed", &"MutedLabel"))
	_seed_spin = SpinBox.new()
	_seed_spin.min_value = 0
	_seed_spin.max_value = 2147483647
	_seed_spin.step = 1
	_seed_spin.rounded = true
	_seed_spin.value = randi() & 0x7FFFFFFF
	_seed_spin.custom_minimum_size = Vector2(170, 0)
	_seed_spin.tooltip_text = "Gleicher Seed = gleiche Welt. Ohne Änderung ist er zufällig."
	footer.add_child(_seed_spin)
	footer.add_child(UiBuild.button("Zufall", &"", func() -> void: _seed_spin.value = randi() & 0x7FFFFFFF))
	footer.add_child(UiBuild.spacer())
	_selection_label = UiBuild.label("", &"MutedLabel")
	footer.add_child(_selection_label)
	_start_button = UiBuild.button("Spiel starten", &"AccentButton", _on_start_pressed)
	footer.add_child(_start_button)
	return _view("Neues Spiel", body, footer)


func _update_selection(short: String) -> void:
	_start_button.disabled = short.is_empty() or App.state().is_busy()
	if short.is_empty():
		_selection_label.text = "Noch kein Team gewählt"
	else:
		var team: Team = Database.get_team(short)
		_selection_label.text = "Dein Team: %s" % (team.name if team != null else short)


func _on_start_pressed() -> void:
	var short: String = _picker.selected()
	if short.is_empty():
		return
	if App.state().has_world():
		_ask("Neues Spiel starten? Nicht gespeicherter Fortschritt des laufenden Spiels geht verloren.",
				_start_new_game)
	else:
		_start_new_game()


func _start_new_game() -> void:
	App.state().new_game(_picker.selected(), int(_seed_spin.value), func(ok: bool) -> void:
		if ok:
			game_ready.emit())


# --- Laden --------------------------------------------------------------------

func _build_load() -> Control:
	var body := UiBuild.vbox(4)
	_saves_empty = UiBuild.label("Noch keine Spielstände.", &"MutedLabel")
	body.add_child(_saves_empty)
	_saves_list = UiBuild.vbox(2)
	body.add_child(_saves_list)
	return _view("Laden", body)


func _refresh_saves() -> void:
	UiBuild.clear(_saves_list)
	var saves: Array[WorldSave.SaveInfo] = WorldSave.list_saves()
	_saves_empty.visible = saves.is_empty()
	for i: int in saves.size():
		var row: SaveSlotRow = SAVE_SLOT_ROW.instantiate()
		_saves_list.add_child(row)
		row.setup(i, saves[i])
		row.set_locked(App.state().is_busy())
		row.load_requested.connect(_on_load_requested)
		row.delete_requested.connect(_on_delete_requested)


func _on_load_requested(id: String, save_name: String) -> void:
	if App.state().has_world():
		_ask("Spielstand „%s“ laden? Nicht gespeicherter Fortschritt geht verloren." % save_name,
				_load.bind(id, save_name))
	else:
		_load(id, save_name)


func _load(id: String, save_name: String) -> void:
	App.state().load_game(id, save_name, func(ok: bool) -> void:
		if not ok:
			return
		if App.state().user_team().is_empty():
			_show_late_team()
		else:
			game_ready.emit())


func _on_delete_requested(id: String, save_name: String) -> void:
	_ask("Spielstand „%s“ endgültig löschen?" % save_name, func() -> void:
		var error: String = WorldSave.delete_save(id)
		_on_message("Gelöscht: „%s“." % save_name if error.is_empty() else error, not error.is_empty())
		_refresh_saves())


# --- Team für geladene Welt ohne Team -------------------------------------------

func _build_late_team() -> Control:
	var body := UiBuild.vbox(14)
	body.add_child(UiBuild.label("Dieser Spielstand ist älter und hat noch kein „dein Team“. Wähle eins; "
			+ "es wird beim nächsten Speichern mitgespeichert.", &"MutedLabel", true))
	_late_picker = TeamPicker.new()
	body.add_child(_late_picker)
	var footer := UiBuild.hbox(12)
	footer.add_child(UiBuild.spacer())
	_late_button = UiBuild.button("Mit diesem Team spielen", &"AccentButton", func() -> void:
		if _late_picker.selected().is_empty():
			return
		App.state().set_user_team(_late_picker.selected())
		game_ready.emit())
	_late_button.disabled = true
	_late_picker.team_selected.connect(func(_short: String) -> void: _late_button.disabled = false)
	footer.add_child(_late_button)
	return _view("Team wählen", body, footer)


func _show_late_team() -> void:
	_show_view("team")
	var teams: Array[Team] = []
	for wl: World.WorldLeague in App.state().world.leagues:
		teams.append_array(wl.teams)
	_late_picker.show_teams(teams)
	_late_button.disabled = true


# --- Einstellungen --------------------------------------------------------------

func _build_settings() -> Control:
	var body := UiBuild.vbox(10)
	var s: GameSettings = App.state().new_game_settings

	body.add_child(UiBuild.label("Spiel (gilt für neue Spiele)", &"SectionLabel"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	body.add_child(grid)

	var later: String = "noch ohne Wirkung"
	_setting_row(grid, "Tier-1-Modell", _option(["Geschlossen", "Wie 2026", "Offen"], s.tier1_modell), later)
	_setting_row(grid, "Formate", _option(["Originalgetreu", "Einheitlich"], s.formate),
			"noch ohne Wirkung (alle Ligen spielen vorerst einheitlich)")
	_setting_row(grid, "LPL mit 16 Teams", _check(s.lpl_16_teams), later)
	_setting_row(grid, "Burnout", _check(s.burnout), later)
	_setting_row(grid, "Draft", _option(["Coach draftet", "Selbst draften"], s.draft), later)
	var women := _check(s.spielerinnen)
	women.disabled = false
	women.toggled.connect(func(on: bool) -> void: App.state().new_game_settings.spielerinnen = on)
	_setting_row(grid, "Spielerinnen und Trainerinnen", women, "im Generator (neue Spiele)")
	var autosave := _check(s.autosave)
	autosave.disabled = false
	autosave.toggled.connect(func(on: bool) -> void:
		App.state().new_game_settings.autosave = on
		if App.state().has_world() and not App.state().is_busy():
			App.state().world.settings.autosave = on)
	_setting_row(grid, "Autosave am Phasenende", autosave, "auch für das laufende Spiel")

	body.add_child(HSeparator.new())
	body.add_child(UiBuild.label("Oberfläche", &"SectionLabel"))
	var ui_grid := GridContainer.new()
	ui_grid.columns = 3
	ui_grid.add_theme_constant_override("h_separation", 18)
	body.add_child(ui_grid)
	var scale_option := OptionButton.new()
	var current_scale: int = UiTheme.load_scale()
	var index: int = 0
	for percent: int in range(UiTheme.SCALE_MIN, UiTheme.SCALE_MAX + 1, UiTheme.SCALE_STEP):
		scale_option.add_item("%d %%" % percent, percent)
		if percent == current_scale:
			scale_option.select(index)
		index += 1
	scale_option.item_selected.connect(func(i: int) -> void:
		var percent: int = scale_option.get_item_id(i)
		UiTheme.save_scale(percent)
		UiTheme.apply_scale(get_tree().root, percent))
	_setting_row(ui_grid, "UI-Skalierung", scale_option, "zusätzlich zur Fenstergröße (1080p/1440p)")
	_setting_row(ui_grid, "Tooltip-Verzögerung", _seconds_spin(UiSettings.TOOLTIP_DELAY, Tooltips.DEFAULT_DELAY, 0.0, 2.0),
			"Sekunden Hover, bis ein Tooltip erscheint (Standard 0,4)")
	_setting_row(ui_grid, "Tooltip fixieren nach", _seconds_spin(UiSettings.TOOLTIP_FIX, Tooltips.DEFAULT_FIX, 0.3, 5.0),
			"weitere Sekunden, bis er fixiert ist und Links hat (Standard 1,5)")
	return _view("Einstellungen", body)


func _setting_row(grid: GridContainer, title: String, control: Control, note: String) -> void:
	grid.add_child(UiBuild.label(title))
	control.custom_minimum_size = Vector2(220, 0)
	grid.add_child(control)
	grid.add_child(UiBuild.label(note, &"SmallMutedLabel"))


## Sekunden-Feld für eine Tooltip-Zeit (gespeichert in user://ui.cfg, sofort wirksam).
func _seconds_spin(key: String, default: float, low: float, high: float) -> SpinBox:
	var spin := SpinBox.new()
	spin.min_value = low
	spin.max_value = high
	spin.step = 0.1
	spin.suffix = "s"
	spin.value = UiSettings.get_float(key, default)
	spin.value_changed.connect(func(v: float) -> void:
		UiSettings.set_float(key, v)
		var tips: Tooltips = Tooltips.service()
		if tips != null:
			tips.reload_settings())
	return spin


## Auswahlfeld, vorerst gesperrt (Einstellung ohne Wirkung).
func _option(items: Array[String], selected: int) -> OptionButton:
	var option := OptionButton.new()
	for item: String in items:
		option.add_item(item)
	option.select(selected)
	option.disabled = true
	return option


## Häkchen, vorerst gesperrt (Einstellung ohne Wirkung).
func _check(value: bool) -> CheckBox:
	var check := CheckBox.new()
	check.button_pressed = value
	check.text = "an"
	check.disabled = true
	return check


# --- Rückfrage, Meldungen, Sperren -------------------------------------------

func _ask(question: String, action: Callable) -> void:
	if App.state().is_busy():
		return
	_pending_action = action
	_confirm.dialog_text = question
	_confirm.popup_centered()


func _on_confirmed() -> void:
	var action: Callable = _pending_action
	_pending_action = Callable()
	if action.is_valid() and not App.state().is_busy():
		action.call()


func _on_message(text: String, is_error: bool) -> void:
	if not is_visible_in_tree():
		return
	_message.text = text
	_message.add_theme_color_override("font_color", UiPalette.BAD if is_error else UiPalette.TEXT_MUTED)


func _on_busy_changed(busy: bool) -> void:
	if _start_button != null:
		_start_button.disabled = busy or _picker.selected().is_empty()
	for row: Node in _saves_list.get_children():
		(row as SaveSlotRow).set_locked(busy)
