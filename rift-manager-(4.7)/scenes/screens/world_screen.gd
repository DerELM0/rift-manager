class_name WorldScreen
extends PanelContainer
## Einfacher Welt-Bildschirm: Jahr, Woche und Phase, Buttons zum Weiterspielen,
## Speichern und Laden, je Liga eine kompakte Karte (WorldLeagueCard).
## Die Logik steckt in World, das Speichern in WorldSave.
##
## Lange Vorgänge (Weiterspielen, Speichern, Laden, Neue Welt) laufen im
## Hintergrund (BackgroundJob), das Fenster bleibt bedienbar. Solange ein Vorgang
## läuft, gehört die Welt allein dem Hintergrund-Thread: Overlay über dem
## Bildschirm, alle Buttons gesperrt, dev_screens.gd sperrt die Navigation (busy_changed).
## Es läuft immer höchstens ein Vorgang.
##
## Layout und Texte in world_screen.tscn, Farben im Theme themes/rift_dark.tres.
## Die Buttons sind im Editor verbunden (Node-Dock > Signale).

## Klick auf „Im Saison-Bildschirm zeigen“ einer Liga. dev_screens.gd zeigt daraufhin die
## Saison im Saison-Bildschirm. label z. B. "LCK · Split 2 · 2026".
signal league_opened(season: Season, label: String, format: Dictionary)
## Eine andere Welt ist jetzt aktiv (neu angelegt oder geladen).
signal world_changed
## Ein Hintergrund-Vorgang beginnt (true) oder ist vorbei (false).
signal busy_changed(busy: bool)
## Klick auf eine Turnier-Serie. dev_screens.gd zeigt sie im Match-Bildschirm.
## ovr_a/ovr_b = Team-OVR zum Zeitpunkt des Spiels.
signal series_opened(series: SeriesResult, team_a: Team, team_b: Team, label: String, ovr_a: float, ovr_b: float)

const LEAGUE_CARD: PackedScene = preload("res://scenes/components/world_league_card.tscn")
const SAVE_SLOT_ROW: PackedScene = preload("res://scenes/components/save_slot_row.tscn")
const TOURNAMENT_CARD: PackedScene = preload("res://scenes/components/tournament_card.tscn")

@onready var _info_label: Label = %InfoLabel
@onready var _phase_chip: Label = %PhaseChip
@onready var _seed_spin: SpinBox = %SeedSpin
@onready var _timing_label: Label = %TimingLabel
@onready var _card_flow: HFlowContainer = %CardFlow
@onready var _tournaments_box: VBoxContainer = %TournamentsBox
@onready var _save_name_edit: LineEdit = %SaveNameEdit
@onready var _autosave_check: CheckBox = %AutosaveCheck
@onready var _message_label: Label = %MessageLabel
@onready var _saves_panel: Control = %SavesPanel
@onready var _saves_list: VBoxContainer = %SavesList
@onready var _saves_empty_label: Label = %SavesEmptyLabel
@onready var _confirm_dialog: ConfirmationDialog = %ConfirmDialog
@onready var _overlay: ProgressOverlay = %ProgressOverlay
## Alles, was während eines Vorgangs gesperrt wird (Liga-Karten und Spielstand-
## Zeilen sperren sich über set_locked()).
@onready var _lockable: Array[Control] = [
	%NextWeekButton, %PhaseEndButton, %YearEndButton, %SeedSpin, %RandomSeedButton,
	%NewWorldButton, %SaveNameEdit, %SaveButton, %LoadButton, %AutosaveCheck,
]

var _world: World = null
## Was nach „OK“ im Bestätigungsdialog passiert.
var _pending_action: Callable = Callable()
## Der laufende Hintergrund-Vorgang, sonst null.
var _job: BackgroundJob = null
## Wird im Hauptthread aufgerufen, wenn _job fertig ist (bekommt den Job).
var _job_done: Callable = Callable()
var _job_start_ms: int = 0


func _ready() -> void:
	set_process(false)
	_overlay.cancel_requested.connect(_on_overlay_cancel_requested)
	# Die erste Welt entsteht sofort (World.create kopiert nur Daten, das geht
	# schnell) und meldet kein world_changed: Kinder sind vor dem Eltern-Node
	# (dev_screens.gd) ready, dessen Referenzen wären noch leer. Es gibt auch noch keine
	# alte Welt, die andere Bildschirme vergessen müssten.
	_set_world(World.create(Database.get_all_teams(), Database.get_all_league_defs(),
			GameSettings.current(), int(_seed_spin.value)), false)
	_timing_label.text = "Neue Welt mit Seed %d." % _world.world_seed


## Spiel wird beendet oder der Bildschirm entfernt: laufenden Vorgang abbrechen und
## auf das Ende warten, damit kein Thread auf freigegebene Daten zugreift.
func _exit_tree() -> void:
	if _job != null:
		_job.request_cancel()
		_job.collect()
		_job = null


## Die aktuelle Welt (z. B. für andere Bildschirme). Während eines Vorgangs
## (is_busy) nicht lesen.
func get_world() -> World:
	return _world


## true, solange ein Hintergrund-Vorgang läuft.
func is_busy() -> bool:
	return _job != null


## Macht eine Welt zur aktuellen (neu angelegt oder geladen). Ihre Einstellungen
## werden die aktiven Einstellungen des Spiels.
func _set_world(world: World, notify: bool = true) -> void:
	_world = world
	GameSettings.set_current(_world.settings)
	_seed_spin.set_value_no_signal(_world.world_seed)
	_autosave_check.set_pressed_no_signal(_world.settings.autosave)
	_build_cards()
	_refresh()
	if notify:
		world_changed.emit()


# --- Hintergrund-Vorgänge ---------------------------------------------------

## Startet einen Vorgang: work läuft im Hintergrund und bekommt den BackgroundJob,
## done läuft danach im Hauptthread (auch bei Fehlern, siehe _finish_job).
func _start_job(title: String, cancellable: bool, work: Callable, done: Callable) -> void:
	if _job != null:
		return
	_set_locked(true)
	_overlay.open(title, cancellable)
	_job_done = done
	_job_start_ms = Time.get_ticks_msec()
	_job = BackgroundJob.new()
	_job.start(work)
	set_process(true)


func _process(_delta: float) -> void:
	if _job == null:
		set_process(false)
		return
	var state: Dictionary = _job.poll()
	_overlay.set_progress(state["progress"], state["text"])
	if _job.is_done():
		_finish_job()


func _finish_job() -> void:
	var job: BackgroundJob = _job
	job.collect()
	_job = null
	set_process(false)
	_overlay.close()
	_set_locked(false)
	var done: Callable = _job_done
	_job_done = Callable()
	_timing_label.text = "Letzter Vorgang: %.2f s" % ((Time.get_ticks_msec() - _job_start_ms) / 1000.0)
	if done.is_valid():
		done.call(job)
	elif not job.ok():
		_show_message(job.error, true)


func _on_overlay_cancel_requested() -> void:
	if _job != null:
		_job.request_cancel()


## Sperrt oder entsperrt alles, was die Welt lesen oder ändern könnte.
func _set_locked(locked: bool) -> void:
	for control: Control in _lockable:
		if control is BaseButton:
			(control as BaseButton).disabled = locked
		elif control is LineEdit:
			(control as LineEdit).editable = not locked
		elif control is SpinBox:
			(control as SpinBox).editable = not locked
	for card: Node in _card_flow.get_children():
		(card as WorldLeagueCard).set_locked(locked)
	for row: Node in _saves_list.get_children():
		(row as SaveSlotRow).set_locked(locked)
	busy_changed.emit(locked)


# --- Weiterspielen ----------------------------------------------------------

func _on_next_week_button_pressed() -> void:
	_advance("week")


func _on_phase_end_button_pressed() -> void:
	_advance("phase")


func _on_year_end_button_pressed() -> void:
	_advance("year")


## Spielt im Hintergrund weiter: "week" (eine Woche), "phase" (bis Phasenende)
## oder "year" (bis Jahresende). Abbrechen hält nach der laufenden Woche an.
## Autosave am Phasenende passiert ebenfalls im Hintergrund (Einstellung autosave).
func _advance(target: String) -> void:
	var world: World = _world
	var autosave: bool = world.settings.autosave
	var start_year: int = world.year
	var start_phase: int = world.phase_index()
	var total: int = 1
	if target == "phase":
		total = int(world.current_phase()["weeks"]) - world.week_in_phase()
	elif target == "year":
		total = World.weeks_per_year() - world.week
	var titles: Dictionary = {"week": "Spiele eine Woche …", "phase": "Spiele bis Phasenende …",
			"year": "Spiele bis Jahresende …"}

	var work := func(job: BackgroundJob) -> void:
		var played: int = 0
		var messages: PackedStringArray = []
		var cancelled: bool = false
		while played < total:
			if played > 0 and job.is_cancel_requested():
				cancelled = true
				break
			job.report(float(played) / total, "Woche %d von %d · %s" % [world.week + 1,
					World.weeks_per_year(), world.current_phase()["name"]])
			var phase_before: int = world.phase_index()
			var year_before: int = world.year
			world.advance_week()
			played += 1
			if autosave and (world.year != year_before or world.phase_index() != phase_before):
				var saved: WorldSave.SaveResult = WorldSave.save(world, WorldSave.AUTOSAVE_NAME, WorldSave.AUTOSAVE_ID)
				if saved.ok():
					messages.append("Autosave nach %s %d (%.0f KB)." % [World.PHASES[phase_before]["name"],
							year_before, saved.file_bytes / 1024.0])
				else:
					messages.append("Autosave fehlgeschlagen: " + saved.error)
			if target == "phase" and (world.year != start_year or world.phase_index() != start_phase):
				break
			if target == "year" and world.year != start_year:
				break
		job.report(1.0, "Fertig")
		job.finish({"played": played, "cancelled": cancelled, "messages": messages})

	_start_job(titles[target], target != "week", work, _on_advance_done)


func _on_advance_done(job: BackgroundJob) -> void:
	_refresh()
	if not job.ok():
		_show_message("Beim Weiterspielen ist ein Fehler aufgetreten. " + job.error, true)
		return
	var info: Dictionary = job.result
	var text: String = "%d Woche(n) gespielt." % info["played"]
	if info["cancelled"]:
		text = "Abgebrochen nach %d Woche(n)." % info["played"]
	var messages: PackedStringArray = info["messages"]
	if not messages.is_empty():
		text += " " + messages[-1]
	_show_message(text, messages.size() > 0 and messages[-1].begins_with("Autosave fehlgeschlagen"))
	if _saves_panel.visible and not messages.is_empty():
		_refresh_saves()


func _on_new_world_button_pressed() -> void:
	_ask("Neue Welt mit Seed %d anlegen? Nicht gespeicherter Fortschritt geht verloren." % int(_seed_spin.value),
			_new_world)


## Legt im Hintergrund eine neue Welt an. Die Daten aus der Database werden vorher
## im Hauptthread geholt (Database ist ein Node).
func _new_world() -> void:
	var teams: Array[Team] = Database.get_all_teams()
	var league_defs: Array[League] = Database.get_all_league_defs()
	var settings: GameSettings = GameSettings.current()
	var seed_value: int = int(_seed_spin.value)
	var work := func(job: BackgroundJob) -> void:
		job.report(-1.0, "Teams und Spieler werden kopiert")
		job.finish(World.create(teams, league_defs, settings, seed_value))
	_start_job("Lege neue Welt an …", false, work, _on_new_world_done)


func _on_new_world_done(job: BackgroundJob) -> void:
	if not job.ok():
		_show_message("Neue Welt konnte nicht angelegt werden. " + job.error, true)
		return
	_set_world(job.result)
	_show_message("Neue Welt mit Seed %d angelegt." % _world.world_seed)


func _on_random_seed_button_pressed() -> void:
	_seed_spin.value = randi() & 0x7FFFFFFF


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


## Speichert im Hintergrund (nicht abbrechbar).
func _save(save_name: String, id: String) -> void:
	var world: World = _world
	var work := func(job: BackgroundJob) -> void:
		job.report(-1.0, "„%s“" % save_name)
		job.finish(WorldSave.save(world, save_name, id))
	_start_job("Speichere …", false, work, _on_save_done.bind(save_name))


func _on_save_done(job: BackgroundJob, save_name: String) -> void:
	if not job.ok():
		_show_message("Speichern fehlgeschlagen. " + job.error, true)
		return
	var result: WorldSave.SaveResult = job.result
	if result.ok():
		_show_message("Gespeichert: „%s“ (%.0f KB)." % [save_name, result.file_bytes / 1024.0])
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


## Lädt im Hintergrund (nicht abbrechbar). Die aktuelle Welt bleibt, bis die neue
## fehlerfrei geladen ist.
func _load(id: String, save_name: String) -> void:
	var work := func(job: BackgroundJob) -> void:
		job.report(-1.0, "„%s“" % save_name)
		job.finish(WorldSave.load_save(id))
	_start_job("Lade Spielstand …", false, work, _on_load_done.bind(save_name))


func _on_load_done(job: BackgroundJob, save_name: String) -> void:
	if not job.ok():
		_show_message("Laden von „%s“ nicht möglich. %s" % [save_name, job.error], true)
		return
	var result: WorldSave.LoadResult = job.result
	if not result.ok():
		_show_message("Laden von „%s“ nicht möglich. %s" % [save_name, result.error], true)
		return
	_set_world(result.world)
	_saves_panel.visible = false
	_show_message("Geladen: „%s“." % save_name)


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
		row.set_locked(is_busy())
		row.load_requested.connect(_on_slot_load_requested)
		row.delete_requested.connect(_on_slot_delete_requested)


# --- Rückfrage und Meldungen ------------------------------------------------

## Zeigt den Bestätigungsdialog; bei „OK“ wird action ausgeführt.
func _ask(question: String, action: Callable) -> void:
	if is_busy():
		return
	_pending_action = action
	_confirm_dialog.dialog_text = question
	_confirm_dialog.popup_centered()


func _on_confirm_dialog_confirmed() -> void:
	var action: Callable = _pending_action
	_pending_action = Callable()
	if action.is_valid() and not is_busy():
		action.call()


func _show_message(text: String, is_error: bool = false) -> void:
	_message_label.text = text
	_message_label.theme_type_variation = &"DeltaDownLabel" if is_error else &"MutedLabel"


# --- Ligen ------------------------------------------------------------------

func _on_card_open_requested(league_id: String) -> void:
	if is_busy():
		return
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


## Baut die Anzeige aus der Welt neu auf. Nie während eines Vorgangs aufrufen.
func _refresh() -> void:
	var phase: Dictionary = _world.current_phase()
	_info_label.text = "Jahr %d · Woche %d von %d · %s (Woche %d von %d)" % [
		_world.year, _world.week + 1, World.weeks_per_year(), phase["name"],
		_world.week_in_phase() + 1, int(phase["weeks"])]
	if int(phase["split"]) > 0:
		_phase_chip.text = "Spielt: alle Tier-1-Ligen"
	elif phase.has("tournament"):
		_phase_chip.text = "Spielt: %s" % phase["name"]
	else:
		_phase_chip.text = "Platzhalter-Wochen"
	var cards: Array[Node] = _card_flow.get_children()
	for i: int in _world.leagues.size():
		var card: WorldLeagueCard = cards[i]
		card.setup(_world, _world.leagues[i])
	_refresh_tournaments()


## Turnierkarten: die Turniere des laufenden Jahres; gibt es noch keine, die des
## Vorjahres (damit der letzte Sieger sichtbar bleibt).
func _refresh_tournaments() -> void:
	for child: Node in _tournaments_box.get_children():
		_tournaments_box.remove_child(child)
		child.queue_free()
	var shown: Array[Tournament] = []
	for y: int in [_world.year, _world.year - 1]:
		for t: Tournament in _world.tournaments:
			if t.year == y:
				shown.append(t)
		if not shown.is_empty():
			break
	for t: Tournament in shown:
		var card: TournamentCard = TOURNAMENT_CARD.instantiate()
		_tournaments_box.add_child(card)
		card.setup(t)
		card.series_pressed.connect(_on_tournament_series_pressed)


## Klick auf eine Turnier-Serie: im Match-Bildschirm zeigen. Team-OVR zum Spielzeitpunkt
## aus dem Verlauf der Turnier-Engine (Werte ändern sich nur am Wochenende).
func _on_tournament_series_pressed(t: Tournament, series: Season.Series, label: String) -> void:
	if is_busy():
		return
	var week_number: int = 1
	for m: TournamentMatch in t.all_matches():
		if m.series == series:
			week_number = m.week
	var result := SeriesResult.new()
	result.games = series.games
	result.wins_a = series.wins_a
	result.wins_b = series.wins_b
	var team_a: SeasonTeam = t.engine.get_team(series.a)
	var team_b: SeasonTeam = t.engine.get_team(series.b)
	series_opened.emit(result, team_a.team, team_b.team, "%s %d · %s" % [t.name, t.year, label],
			_ovr_at(team_a, week_number), _ovr_at(team_b, week_number))


static func _ovr_at(t: SeasonTeam, week_number: int) -> float:
	var total: float = 0.0
	for sp: SeasonPlayer in t.players:
		var index: int = clampi(week_number - 1, 0, sp.history.size() - 1)
		total += float(sp.history[index]["ovr"])
	return total / 5.0
