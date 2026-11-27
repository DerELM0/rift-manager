class_name WorldScreen
extends PanelContainer
## Einfacher Welt-Bildschirm: Jahr, Woche und Phase, Buttons zum Weiterspielen,
## Speichern und Laden, je Liga eine kompakte Karte (WorldLeagueCard).
## Die Logik steckt in World, das Speichern in WorldSave.
##
## Layout und Texte in world_screen.tscn, Farben im Theme themes/rift_dark.tres.
## Die Buttons sind im Editor verbunden (Node-Dock > Signale).

## Klick auf „Im Saison-Bildschirm zeigen“ einer Liga. main.gd zeigt daraufhin die
## Saison im Saison-Bildschirm. label z. B. "LCK · Split 2 · 2026".
signal league_opened(season: Season, label: String, format: Dictionary)
## Eine andere Welt ist jetzt aktiv (neu angelegt oder geladen).
signal world_changed

const LEAGUE_CARD: PackedScene = preload("res://scenes/components/world_league_card.tscn")
const SAVE_SLOT_ROW: PackedScene = preload("res://scenes/components/save_slot_row.tscn")

@onready var _info_label: Label = %InfoLabel
@onready var _phase_chip: Label = %PhaseChip
@onready var _seed_spin: SpinBox = %SeedSpin
@onready var _timing_label: Label = %TimingLabel
@onready var _card_flow: HFlowContainer = %CardFlow
@onready var _save_name_edit: LineEdit = %SaveNameEdit
@onready var _autosave_check: CheckBox = %AutosaveCheck
@onready var _message_label: Label = %MessageLabel
@onready var _saves_panel: Control = %SavesPanel
@onready var _saves_list: VBoxContainer = %SavesList
@onready var _saves_empty_label: Label = %SavesEmptyLabel
@onready var _confirm_dialog: ConfirmationDialog = %ConfirmDialog

var _world: World = null
## Was nach „OK“ im Bestätigungsdialog passiert.
var _pending_action: Callable = Callable()


func _ready() -> void:
	# Die erste Welt meldet kein world_changed: Kinder sind vor dem Eltern-Node
	# (main.gd) ready, dessen Referenzen wären noch leer. Es gibt auch noch keine
	# alte Welt, die andere Bildschirme vergessen müssten.
	_new_world(false)


## Die aktuelle Welt (z. B. für andere Bildschirme).
func get_world() -> World:
	return _world


## notify: world_changed senden (false nur für die erste Welt aus _ready).
func _new_world(notify: bool = true) -> void:
	_set_world(World.create(Database.get_all_teams(), Database.get_all_league_defs(),
			GameSettings.current(), int(_seed_spin.value)), notify)
	_timing_label.text = "Neue Welt mit Seed %d." % _world.world_seed


## Macht eine Welt zur aktuellen (neu angelegt oder geladen). Ihre Einstellungen
## werden die aktiven Einstellungen des Spiels.
func _set_world(world: World, notify: bool = true) -> void:
	_world = world
	GameSettings.set_current(_world.settings)
	_world.phase_ended.connect(_on_world_phase_ended)
	_seed_spin.set_value_no_signal(_world.world_seed)
	_autosave_check.set_pressed_no_signal(_world.settings.autosave)
	_build_cards()
	_refresh()
	if notify:
		world_changed.emit()


# --- Weiterspielen ----------------------------------------------------------

func _on_next_week_button_pressed() -> void:
	_advance(func() -> void: _world.advance_week())


func _on_phase_end_button_pressed() -> void:
	_advance(func() -> void: _world.advance_to_phase_end())


func _on_year_end_button_pressed() -> void:
	_advance(func() -> void: _world.advance_to_year_end())


func _on_new_world_button_pressed() -> void:
	_ask("Neue Welt mit Seed %d anlegen? Nicht gespeicherter Fortschritt geht verloren." % int(_seed_spin.value),
			_new_world)


func _on_random_seed_button_pressed() -> void:
	_seed_spin.value = randi() & 0x7FFFFFFF


## Führt einen Schritt aus und misst die Rechenzeit.
func _advance(step: Callable) -> void:
	var start_ms: int = Time.get_ticks_msec()
	step.call()
	_timing_label.text = "Letzter Schritt: %.2f s" % ((Time.get_ticks_msec() - start_ms) / 1000.0)
	_refresh()


## Autosave am Ende jeder Phase (Einstellung autosave, Standard an).
func _on_world_phase_ended(ended_phase: int, ended_year: int) -> void:
	if not _world.settings.autosave:
		return
	var result: WorldSave.SaveResult = WorldSave.save(_world, WorldSave.AUTOSAVE_NAME, WorldSave.AUTOSAVE_ID)
	if result.ok():
		_show_message("Autosave nach %s %d (%.0f KB)." % [World.PHASES[ended_phase]["name"], ended_year,
				result.file_bytes / 1024.0])
	else:
		_show_message("Autosave fehlgeschlagen: " + result.error, true)
	if _saves_panel.visible:
		_refresh_saves()


# --- Speichern und Laden ----------------------------------------------------

func _on_save_button_pressed() -> void:
	var save_name: String = _save_name_edit.text.strip_edges()
	if save_name.is_empty():
		save_name = "Welt %d · Jahr %d · Woche %d" % [_world.world_seed, _world.year, _world.week + 1]
	var id: String = WorldSave.id_from_name(save_name)
	if id == WorldSave.AUTOSAVE_ID:
		_show_message("Der Name ist für den Autosave reserviert. Bitte einen anderen wählen.", true)
		return
	if FileAccess.file_exists(WorldSave.data_path(id)):
		_ask("Es gibt schon einen Spielstand „%s“. Überschreiben?" % save_name, _save.bind(save_name, id))
	else:
		_save(save_name, id)


func _save(save_name: String, id: String) -> void:
	var start_ms: int = Time.get_ticks_msec()
	var result: WorldSave.SaveResult = WorldSave.save(_world, save_name, id)
	if result.ok():
		_show_message("Gespeichert: „%s“ (%.0f KB, %d ms)." % [save_name, result.file_bytes / 1024.0,
				Time.get_ticks_msec() - start_ms])
	else:
		_show_message("Speichern fehlgeschlagen: " + result.error, true)
	if _saves_panel.visible:
		_refresh_saves()


func _on_load_button_pressed() -> void:
	_saves_panel.visible = not _saves_panel.visible
	if _saves_panel.visible:
		_refresh_saves()


func _on_autosave_check_toggled(enabled: bool) -> void:
	_world.settings.autosave = enabled


func _on_slot_load_requested(id: String, save_name: String) -> void:
	_ask("Spielstand „%s“ laden? Nicht gespeicherter Fortschritt geht verloren." % save_name,
			_load.bind(id, save_name))


func _load(id: String, save_name: String) -> void:
	var start_ms: int = Time.get_ticks_msec()
	var result: WorldSave.LoadResult = WorldSave.load_save(id)
	if not result.ok():
		_show_message("Laden von „%s“ nicht möglich. %s" % [save_name, result.error], true)
		return
	_set_world(result.world)
	_saves_panel.visible = false
	_show_message("Geladen: „%s“ (%d ms)." % [save_name, Time.get_ticks_msec() - start_ms])


func _on_slot_delete_requested(id: String, save_name: String) -> void:
	_ask("Spielstand „%s“ endgültig löschen?" % save_name, _delete.bind(id, save_name))


func _delete(id: String, save_name: String) -> void:
	var error: String = WorldSave.delete_save(id)
	if error.is_empty():
		_show_message("Gelöscht: „%s“." % save_name)
	else:
		_show_message(error, true)
	_refresh_saves()


func _refresh_saves() -> void:
	for child: Node in _saves_list.get_children():
		_saves_list.remove_child(child)
		child.queue_free()
	var saves: Array[WorldSave.SaveInfo] = WorldSave.list_saves()
	_saves_empty_label.visible = saves.is_empty()
	for i: int in saves.size():
		var row: SaveSlotRow = SAVE_SLOT_ROW.instantiate()
		_saves_list.add_child(row)
		row.setup(i, saves[i])
		row.load_requested.connect(_on_slot_load_requested)
		row.delete_requested.connect(_on_slot_delete_requested)


# --- Rückfrage und Meldungen ------------------------------------------------

## Zeigt den Bestätigungsdialog; bei „OK“ wird action ausgeführt.
func _ask(question: String, action: Callable) -> void:
	_pending_action = action
	_confirm_dialog.dialog_text = question
	_confirm_dialog.popup_centered()


func _on_confirm_dialog_confirmed() -> void:
	if _pending_action.is_valid():
		_pending_action.call()
	_pending_action = Callable()


func _show_message(text: String, is_error: bool = false) -> void:
	_message_label.text = text
	_message_label.theme_type_variation = &"DeltaDownLabel" if is_error else &"MutedLabel"


# --- Ligen ------------------------------------------------------------------

func _on_card_open_requested(league_id: String) -> void:
	var wl: World.WorldLeague = _world.get_league(league_id)
	var season: Season = wl.latest_season() if wl != null else null
	if season == null:
		return
	var split: int = int(_world.current_phase()["split"]) if wl.season != null else wl.records[-1].split
	var year: int = _world.year if wl.season != null else wl.records[-1].year
	league_opened.emit(season, "%s · Split %d · %d" % [wl.league.name, split, year], wl.latest_format())


func _build_cards() -> void:
	for child: Node in _card_flow.get_children():
		_card_flow.remove_child(child)
		child.queue_free()
	for wl: World.WorldLeague in _world.leagues:
		var card: WorldLeagueCard = LEAGUE_CARD.instantiate()
		_card_flow.add_child(card)
		card.open_requested.connect(_on_card_open_requested)


func _refresh() -> void:
	var phase: Dictionary = _world.current_phase()
	_info_label.text = "Jahr %d · Woche %d von %d · %s (Woche %d von %d)" % [
		_world.year, _world.week + 1, World.weeks_per_year(), phase["name"],
		_world.week_in_phase() + 1, int(phase["weeks"])]
	_phase_chip.text = "Spielt: alle Tier-1-Ligen" if int(phase["split"]) > 0 else "Platzhalter-Wochen"
	var cards: Array[Node] = _card_flow.get_children()
	for i: int in _world.leagues.size():
		var card: WorldLeagueCard = cards[i]
		card.setup(_world, _world.leagues[i])
