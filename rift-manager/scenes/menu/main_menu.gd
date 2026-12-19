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
var _leave: LeavePrompt = null

# Neues Spiel
var _picker: TeamPicker = null
var _seed_spin: SpinBox = null
var _start_button: Button = null
var _selection_label: Label = null
var _gm_name_edit: LineEdit = null
# Einstellungs-Seite nach der Teamwahl (GM1)
var _setup_form: SettingsForm = null
var _setup_info: Label = null
var _setup_gm: Dictionary = {}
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
	left.add_child(UiBuild.button("Beenden", &"MenuBigButton", func() -> void:
		_leave.ask("Beenden", func() -> void: get_tree().quit())))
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
	_views["setup"] = _build_setup()
	_views["settings"] = _build_settings()
	_views["team"] = _build_late_team()
	for view: Control in _views.values():
		_content.add_child(view)

	_confirm = ConfirmationDialog.new()
	_confirm.ok_button_text = "Ja"
	_confirm.cancel_button_text = "Abbrechen"
	_confirm.confirmed.connect(_on_confirmed)
	add_child(_confirm)
	UiBuild.shade_modal(_confirm)
	_leave = LeavePrompt.new()
	add_child(_leave)
	UiBuild.shade_modal(_leave)


## Zeigt eine Ansicht rechts ("" = keine, nur das Menü).
func _show_view(id: String) -> void:
	_content.visible = not id.is_empty()
	for key: String in _views:
		_views[key].visible = key == id
	if id == "load":
		_refresh_saves()
	elif id == "new":
		_prepare_world()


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

	body.add_child(UiBuild.label("2 · Liga und Team", &"SectionLabel"))
	body.add_child(UiBuild.label("Wähle eine Liga und dein Team. Die Karten zeigen Kader-OVR, Vorstand, Budget und "
			+ "was der Vorstand erwartet. Bereiche, die du noch nicht selbst steuern kannst, übernimmt die KI.",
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
	_seed_spin.tooltip_text = "Gleicher Seed = gleiche Welt (auch Vorstände und Budgets). Ohne Änderung ist er zufällig."
	_seed_spin.value_changed.connect(func(_v: float) -> void: _prepare_world())
	footer.add_child(_seed_spin)
	footer.add_child(UiBuild.button("Zufall", &"", func() -> void: _seed_spin.value = randi() & 0x7FFFFFFF))
	footer.add_child(UiBuild.spacer())
	_selection_label = UiBuild.label("", &"MutedLabel")
	footer.add_child(_selection_label)
	_gm_name_edit = LineEdit.new()
	_gm_name_edit.placeholder_text = "Dein Name (optional)"
	_gm_name_edit.max_length = 32
	_gm_name_edit.custom_minimum_size = Vector2(210, 0)
	_gm_name_edit.tooltip_text = "Name des GM. Erscheint in der Begrüßung und in der Liste der Spielstände."
	footer.add_child(_gm_name_edit)
	_start_button = UiBuild.button("Weiter zu den Einstellungen", &"AccentButton", _show_setup)
	footer.add_child(_start_button)
	return _view("Neues Spiel", body, footer)


## Vorschau-Welt zum Seed anlegen (im Hintergrund) und die Liga-Reiter und Karten zeigen.
func _prepare_world() -> void:
	if not _views.has("new") or not _views["new"].visible or App.state().is_busy():
		return
	App.state().prepare_new_world(int(_seed_spin.value), func(ok: bool) -> void:
		_picker.show_world(App.state().preview_world if ok else null)
		_update_selection(""))


func _update_selection(short: String) -> void:
	_start_button.disabled = short.is_empty() or App.state().is_busy() or App.state().preview_world == null
	if short.is_empty():
		_selection_label.text = "Noch kein Team gewählt"
	else:
		var team: Team = Database.get_team(short)
		_selection_label.text = "Dein Team: %s" % (team.name if team != null else short)


# --- Spiel-Einstellungen (nach der Teamwahl) ------------------------------------

func _build_setup() -> Control:
	var body := UiBuild.vbox(14)
	_setup_info = UiBuild.label("", &"MutedLabel", true)
	body.add_child(_setup_info)
	body.add_child(UiBuild.label("Jede Einstellung einzeln; der Tooltip erklärt sie. „Nur beim Start“ kannst du später "
			+ "nicht mehr ändern, die übrigen im Spiel unter Menü › Einstellungen. Ausgegraut ist, was erst später kommt.",
			&"MutedLabel", true))
	_setup_form = SettingsForm.new()
	_setup_form.changed.connect(_on_setup_changed)
	body.add_child(_setup_form)
	var footer := UiBuild.hbox(12)
	footer.add_child(UiBuild.button("← Zurück zur Teamwahl", &"", func() -> void: _show_view("new")))
	footer.add_child(UiBuild.spacer())
	footer.add_child(UiBuild.button("Standard wiederherstellen", &"", func() -> void:
		App.state().new_game_settings = GameSettings.defaults()
		_reset_setup()))
	footer.add_child(UiBuild.button("Spiel starten", &"AccentButton", _on_start_pressed))
	return _view("Spiel-Einstellungen", body, footer)


## Zur Einstellungs-Seite: Werte der GM-Einstellungen auf Standard (nur wirksame).
func _show_setup() -> void:
	if _picker.selected().is_empty() or App.state().is_busy():
		return
	_reset_setup()
	_show_view("setup")


func _reset_setup() -> void:
	_setup_gm = {}
	for def: Dictionary in GmRules.definitions():
		if GmRules.is_available(def):
			_setup_gm[def["schluessel"]] = def["standard"]
	var team: Team = Database.get_team(_picker.selected())
	var gm_name: String = _gm_name_edit.text.strip_edges()
	_setup_info.text = "Dein Team: %s · Seed %d%s" % [team.name if team != null else _picker.selected(),
			int(_seed_spin.value), (" · GM " + gm_name) if not gm_name.is_empty() else ""]
	_setup_form.setup("start", App.state().new_game_settings, _setup_gm, int(_seed_spin.value))


func _on_setup_changed(def: Dictionary, value: Variant) -> void:
	var settings: GameSettings = App.state().new_game_settings
	var converted: Variant = GmRules.convert_page_value(def, value, settings)
	if def["ort"] == "welt":
		settings.set(def["schluessel"], converted)
	else:
		_setup_gm[def["schluessel"]] = converted


func _on_start_pressed() -> void:
	if _picker.selected().is_empty():
		return
	_leave.ask("Neues Spiel starten", _start_new_game)


## Startet mit der Vorschau-Welt. Wurden Welt-Einstellungen geändert, entsteht sie vorher
## neu (gleicher Seed); prepare_new_world tut nichts, wenn sie schon passt.
func _start_new_game() -> void:
	var short: String = _picker.selected()
	var gm_name: String = _gm_name_edit.text
	var gm_values: Dictionary = _setup_gm.duplicate()
	App.state().prepare_new_world(int(_seed_spin.value), func(ok: bool) -> void:
		if ok and App.state().start_prepared_game(short, gm_name, gm_values):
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
	_leave.ask("Spielstand „%s“ laden" % save_name, _load.bind(id, save_name))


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
	_late_picker.show_world(App.state().world)
	_late_button.disabled = true


# --- Einstellungen --------------------------------------------------------------

func _build_settings() -> Control:
	var body := UiBuild.vbox(10)

	body.add_child(UiBuild.label("Spiel", &"SectionLabel"))
	body.add_child(UiBuild.label("Die Spiel-Einstellungen (Welt, Vorstand, Autopiloten, Ablauf, Anzeige) wählst du bei "
			+ "jedem neuen Spiel nach der Teamwahl. Was im laufenden Spiel änderbar ist, findest du dort unter "
			+ "Menü › Einstellungen.", &"MutedLabel", true))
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
