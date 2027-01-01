extends Node
## Globaler Spielzustand (Autoload „GameState“): die aktuelle Welt, „dein Team“, der
## Name des Spielstands und der laufende Hintergrund-Vorgang.
##
## Registrieren: Projekt → Projekteinstellungen → Globals → Autoload, Pfad
## res://autoload/game_state.gd, Name GameState. Bis dahin legt App.state() den Knoten
## beim Start selbst an; die Oberfläche greift deshalb immer über App.state() zu.
##
## Die Oberfläche liest nur. Ändern dürfen die Welt nur die Vorgänge hier (Neues Spiel,
## Weiter, Laden, Speichern), und die laufen im Hintergrund-Thread (BackgroundJob) mit
## Overlay. Solange ein Vorgang läuft (is_busy), gehört die Welt dem Thread: Seiten
## lesen sie dann nicht, Knöpfe sind gesperrt.
##
## Die Logik für Weiterspielen und Autosave entspricht dem Welt-Bildschirm
## (scenes/screens/world_screen.gd); Ergebnisse sind dadurch dieselben.

## Eine andere Welt ist aktiv (neu, geladen oder geschlossen) oder die Welt ist
## weitergelaufen. Seiten bauen sich daraufhin neu auf.
signal world_changed
## Ein Vorgang beginnt (true) oder ist vorbei (false).
signal busy_changed(busy: bool)
## „Dein Team“ hat sich geändert.
signal team_changed
## Meldung für die Oberfläche (z. B. „3 Wochen gespielt. Autosave …“).
signal message(text: String, is_error: bool)
## Eine Seite soll geöffnet werden (Link auf Spieler oder Team, siehe App.open).
## Der Spielrahmen nimmt sie in seinen Verlauf auf (Zurück/Vor).
signal open_requested(route: String)
## Gelesen/ungelesen im Posteingang hat sich geändert (Zahl am Reiter).
signal inbox_changed

const OVERLAY_SCENE: PackedScene = preload("res://scenes/components/progress_overlay.tscn")

## Die aktuelle Welt oder null (Hauptmenü ohne Spiel). Während is_busy() nicht lesen.
var world: World = null
## Ziel des letzten „Weiter“ ("week" oder "phase"); „Spielen“ läuft damit weiter.
var _target: String = "week"
## Name des zuletzt geladenen oder gespeicherten Spielstands (leer = noch nie gespeichert).
var save_name: String = ""
## Einstellungen für das nächste neue Spiel (Hauptmenü → Einstellungen).
var new_game_settings: GameSettings = null
## Vorschau-Welt für „Neues Spiel“ (GM1): schon angelegt, damit die Team-Karten Vorstand,
## Budget und Erwartung genau so zeigen, wie man sie bekommt. start_prepared_game macht sie
## zur aktuellen Welt. Seed und Einstellungen, mit denen sie angelegt wurde:
var preview_world: World = null
var preview_seed: int = -1
var _preview_settings: Dictionary = {}
## Seit dem letzten Speichern, Laden oder Autosave verändert (Speicher-Abfrage beim Verlassen).
var unsaved: bool = false

var _job: BackgroundJob = null
var _job_done: Callable = Callable()
var _overlay: ProgressOverlay = null
var _fx: ButtonFx = null
## Serien für Match-Adressen (siehe match_route): laufende Nummer -> {"series", "label"}.
var _match_refs: Dictionary = {}


func _ready() -> void:
	set_process(false)
	process_mode = Node.PROCESS_MODE_ALWAYS
	UiTheme.setup(get_tree().root)
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_overlay = OVERLAY_SCENE.instantiate()
	layer.add_child(_overlay)
	_overlay.cancel_requested.connect(_on_overlay_cancel_requested)
	_fx = ButtonFx.new()
	add_child(_fx)
	Tooltips.service()  # eigene Tooltips (Plan UI3) statt der eingebauten
	new_game_settings = GameSettings.current().duplicate()


## Spiel wird beendet: laufenden Vorgang abbrechen und auf das Ende warten, damit kein
## Thread auf freigegebene Daten zugreift.
func _exit_tree() -> void:
	if _job != null:
		_job.request_cancel()
		_job.collect()
		_job = null


# --- Abfragen ---------------------------------------------------------------

func has_world() -> bool:
	return world != null


func is_busy() -> bool:
	return _job != null


## Kürzel von „dein Team“ (leer = keins gewählt).
func user_team() -> String:
	return world.user_team if world != null else ""


## Das Team von „dein Team“ in der Welt, oder null.
func user_team_obj() -> Team:
	if world == null or world.user_team.is_empty():
		return null
	return WorldQuery.current_team(world, world.user_team)


## Team der Welt über das Kürzel (aktueller Stand, auch während Split oder Turnier), oder null.
func find_team(short: String) -> Team:
	if world == null:
		return null
	return WorldQuery.current_team(world, short)


## Liga (World.WorldLeague) eines Teams, oder null.
func league_of(short: String) -> World.WorldLeague:
	if world == null:
		return null
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			if team.short == short:
				return wl
	return null


## Datum für die Oberleiste: {"title": "KW 14 · 2026", "phase": "Split 2 · Woche 3 von 11"}.
func date_info() -> Dictionary:
	if world == null:
		return {"title": "", "phase": ""}
	var phase: Dictionary = world.current_phase()
	return {
		"title": "Woche %d von %d · %d" % [world.week + 1, World.weeks_per_year(), world.year],
		"phase": "%s · Woche %d von %d" % [phase["name"], world.week_in_phase() + 1, int(phase["weeks"])],
	}


# --- Welt setzen --------------------------------------------------------------

## Macht eine Welt zur aktuellen. Ihre Einstellungen werden die aktiven Einstellungen.
func set_world(new_world: World, name_of_save: String = "") -> void:
	if new_world != world:
		_match_refs.clear()
		_target = "week"
	world = new_world
	save_name = name_of_save
	unsaved = false
	if world != null:
		GameSettings.set_current(world.settings)
	world_changed.emit()
	team_changed.emit()


## Adresse für den Match-Bildschirm einer gespielten Serie: match/<id>/<spiel>
## (spiel 0-basiert, wird aufgeklappt). Die Serie wird dafür bis zum nächsten Laden
## oder neuen Spiel gemerkt (nur in dieser Sitzung, nicht im Spielstand).
func match_route(series: Season.Series, label: String, game_index: int = 0) -> String:
	var id: int = -1
	for key: int in _match_refs:
		if _match_refs[key]["series"] == series:
			id = key
	if id < 0:
		id = _match_refs.size() + 1
		_match_refs[id] = {"series": series, "label": label}
	return "match/%d/%d" % [id, game_index]


## Gemerkte Serie zu einer Match-Adresse: {"series", "label"} oder leer.
func match_ref(id: int) -> Dictionary:
	return _match_refs.get(id, {})


## Spiel schließen (zurück ins Hauptmenü ohne Welt).
func close_world() -> void:
	if is_busy():
		return
	set_world(null)


## Setzt „dein Team“ (z. B. nach dem Laden eines alten Spielstands ohne Team).
## Die Simulation liest es nur für Bereiche ohne Autopilot (GM0).
func set_user_team(short: String) -> void:
	if world == null or is_busy():
		return
	world.user_team = short
	world.board_goals = GmRules.season_goals(world, short)
	unsaved = true
	team_changed.emit()


# --- Einstellungen im laufenden Spiel ---------------------------------------

## Ändert eine Einstellung des laufenden Spiels (Einstellungs-Seite im Spiel, GM1). Nur
## „laufend“ und wirksame Einstellungen; Welt-Einstellungen in world.settings, GM-Einstellungen
## in world.gm_settings. Kleine Änderung im Hauptthread, nur wenn kein Vorgang läuft.
func set_game_setting(def: Dictionary, value: Variant) -> void:
	if world == null or is_busy() or def.get("aenderbar") != "laufend" or not GmRules.is_available(def):
		return
	var key: String = def["schluessel"]
	if def["ort"] == "welt":
		world.settings.set(key, GmRules.convert_page_value(def, value, world.settings))
	else:
		world.gm_settings[key] = GmRules.convert_page_value(def, value, world.settings)
		# Autopilot Aufstellung an: Der alte Auftrag verfällt. Schaltest du ihn wieder aus, gilt
		# die Aufstellung, die das Team dann hat.
		if key == "autopilot_aufstellung" and bool(world.gm_settings[key]):
			world.clear_order("aufstellung", world.user_team)
	unsaved = true


# --- Aufstellung und Training (GM2) -------------------------------------------

## Setzt einen Spieler auf seine Rolle in die Aufstellung von „dein Team“. Gilt bis zur
## Änderung. Kleine Änderung im Hauptthread, nur wenn kein Vorgang läuft.
func set_lineup_player(role: String, nickname: String) -> bool:
	if world == null or is_busy() or not world.user_controls("aufstellung"):
		return false
	var names: Dictionary = world.planned_lineup()
	names[role] = nickname
	world.set_user_lineup(names)
	unsaved = true
	return true


## Setzt den Wochenfokus im Training (id aus training.csv). Gilt bis zur Änderung und
## schaltet den Autopiloten Training aus, falls er an ist.
func set_training_focus(focus_id: String) -> bool:
	if world == null or is_busy() or world.user_team.is_empty():
		return false
	world.choose_training_focus(focus_id)
	unsaved = true
	return true


## Wartet gerade eine eigene Serie auf „Spielen“ (Vor-Spiel-Bildschirm)?
func match_waiting() -> bool:
	return world != null and not is_busy() and not world.open_week.is_empty()


## „Spielen“ im Vor-Spiel-Bildschirm: spielt die wartende Serie und läuft weiter bis zum
## nächsten Halt, höchstens bis zum Ziel des letzten „Weiter“. halt = false: Rest der Woche
## ohne weiteren Halt.
func play_match(halt: bool = true) -> void:
	advance(_target if halt else "week", halt)


# --- Posteingang ------------------------------------------------------------

## Markiert eine Nachricht als gelesen (index in world.inbox). Kleine Änderung im
## Hauptthread, nur wenn kein Vorgang läuft.
func mark_read(index: int, read: bool = true) -> void:
	if world == null or is_busy() or index < 0 or index >= world.inbox.size():
		return
	if bool(world.inbox[index].get("gelesen", false)) != read:
		world.inbox[index]["gelesen"] = read
		unsaved = true
		inbox_changed.emit()


func mark_all_read() -> void:
	if world == null or is_busy():
		return
	for i: int in world.inbox.size():
		mark_read(i)


## Ungelesene Nachrichten (für die Zahl am Reiter).
func unread_count() -> int:
	var n: int = 0
	if world != null:
		for msg: Dictionary in world.inbox:
			if not bool(msg.get("gelesen", false)):
				n += 1
	return n


# --- Hintergrund-Vorgänge ---------------------------------------------------

## Startet einen Vorgang: work läuft im Hintergrund und bekommt den BackgroundJob,
## done läuft danach im Hauptthread und bekommt den Job (auch bei Fehlern).
func _start_job(title: String, cancellable: bool, work: Callable, done: Callable) -> bool:
	if _job != null:
		return false
	_overlay.open(title, cancellable)
	_job_done = done
	_job = BackgroundJob.new()
	_job.start(work)
	set_process(true)
	busy_changed.emit(true)
	return true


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
	var done: Callable = _job_done
	_job_done = Callable()
	busy_changed.emit(false)
	if done.is_valid():
		done.call(job)
	elif not job.ok():
		message.emit(job.error, true)


func _on_overlay_cancel_requested() -> void:
	if _job != null:
		_job.request_cancel()


# --- Neues Spiel ------------------------------------------------------------

## Legt im Hintergrund die Vorschau-Welt für „Neues Spiel“ an (GM1). Gibt es schon eine mit
## demselben Seed und denselben Einstellungen, passiert nichts und on_done(true) läuft sofort.
func prepare_new_world(seed_value: int, on_done: Callable = Callable()) -> void:
	if is_busy():
		return
	var settings_now: Dictionary = WorldSave._enc_settings(new_game_settings)
	if preview_world != null and preview_seed == seed_value and settings_now == _preview_settings:
		if on_done.is_valid():
			on_done.call(true)
		return
	var teams: Array[Team] = Database.get_all_teams()
	var league_defs: Array[League] = Database.get_all_league_defs()
	var settings: GameSettings = new_game_settings.duplicate()
	var work := func(job: BackgroundJob) -> void:
		job.report(-1.0, "Teams, Vorstände und Budgets werden angelegt")
		job.finish(World.create(teams, league_defs, settings, seed_value))
	var done := func(job: BackgroundJob) -> void:
		var ok: bool = job.ok() and job.result is World
		if ok:
			preview_world = job.result
			preview_seed = seed_value
			_preview_settings = settings_now
		else:
			preview_world = null
			message.emit("Die Welt konnte nicht angelegt werden. " + job.error, true)
		if on_done.is_valid():
			on_done.call(ok)
	_start_job("Lege Welt an …", false, work, done)


## Macht die Vorschau-Welt zum laufenden Spiel: „dein Team“, GM-Name, Saisonziele,
## Begrüßung. gm_settings: Werte der Einstellungs-Seite (leer = Standard, siehe unten).
func start_prepared_game(team_short: String, name_of_gm: String, gm_settings: Dictionary = {}) -> bool:
	if preview_world == null or is_busy():
		return false
	var created: World = preview_world
	preview_world = null
	preview_seed = -1
	# Bis die Bereiche bedienbar sind (Verträge GM3, Transfers GM4), entscheidet dort die KI;
	# die übrigen Einstellungen haben ihren Standard.
	created.gm_settings = GmRules.normalize(gm_settings, GmRules.defaults_playable())
	created.start_gm(team_short, name_of_gm)
	set_world(created)
	unsaved = true
	message.emit("Neues Spiel mit %s (Seed %d)." % [team_short, created.world_seed], false)
	return true


## Legt im Hintergrund eine neue Welt an und setzt „dein Team“. Die Daten aus der
## Database werden vorher im Hauptthread geholt (Database ist ein Node).
## on_done(ok: bool) läuft danach im Hauptthread.
func new_game(team_short: String, seed_value: int, on_done: Callable = Callable()) -> void:
	var teams: Array[Team] = Database.get_all_teams()
	var league_defs: Array[League] = Database.get_all_league_defs()
	var settings: GameSettings = new_game_settings.duplicate()
	var work := func(job: BackgroundJob) -> void:
		job.report(-1.0, "Teams und Spieler werden kopiert")
		job.finish(World.create(teams, league_defs, settings, seed_value))
	var done := func(job: BackgroundJob) -> void:
		var ok: bool = job.ok() and job.result is World
		if ok:
			var created: World = job.result
			created.gm_settings = GmRules.defaults_playable()
			created.start_gm(team_short, "")
			set_world(created)
			unsaved = true
			message.emit("Neues Spiel mit %s (Seed %d)." % [team_short, seed_value], false)
		else:
			message.emit("Neues Spiel konnte nicht angelegt werden. " + job.error, true)
		if on_done.is_valid():
			on_done.call(ok)
	_start_job("Lege neue Welt an …", false, work, done)


# --- Weiterspielen ----------------------------------------------------------

## Spielt im Hintergrund weiter: "week" (eine Woche) oder "phase" (bis Phasenende).
## Abbrechen hält nach der laufenden Woche an. Ist „Vor eigenen Spielen anhalten“ an, hält
## jeder Lauf vor der nächsten eigenen Serie und öffnet den Vor-Spiel-Bildschirm (GM2);
## halt = false schaltet das für diesen Lauf ab. Autosave am Phasenende wie im
## Welt-Bildschirm (Einstellung autosave).
func advance(target: String, halt: bool = true) -> void:
	if world == null or is_busy():
		return
	var w: World = world
	_target = target
	var pause: bool = halt and not w.user_team.is_empty() and bool(w.gm_settings.get("vor_spielen_anhalten", true))
	var own_before: int = _own_series_count(w)
	var autosave: bool = w.settings.autosave
	var start_year: int = w.year
	var start_phase: int = w.phase_index()
	var total: int = 1
	if target == "phase":
		total = int(w.current_phase()["weeks"]) - w.week_in_phase()
	var work := func(job: BackgroundJob) -> void:
		var played: int = 0
		var messages: PackedStringArray = []
		var cancelled: bool = false
		var stopped: bool = false
		var at_match: bool = false
		var autosaved_last: bool = false
		while played < total:
			if played > 0 and job.is_cancel_requested():
				cancelled = true
				break
			# GM1: „Bis Phasenende“ hält bei offenen Pflicht-Entscheidungen (eine Woche geht immer).
			if target == "phase" and w.open_week.is_empty() and w.should_stop_for_decisions():
				stopped = true
				break
			job.report(float(played) / total, "Woche %d von %d · %s" % [w.week + 1,
					World.weeks_per_year(), w.current_phase()["name"]])
			var phase_before: int = w.phase_index()
			var year_before: int = w.year
			if not w.advance_week(pause):
				at_match = true
				autosaved_last = false
				break
			played += 1
			autosaved_last = false
			if autosave and (w.year != year_before or w.phase_index() != phase_before):
				var saved: WorldSave.SaveResult = WorldSave.save(w, WorldSave.AUTOSAVE_NAME, WorldSave.AUTOSAVE_ID)
				if saved.ok():
					autosaved_last = true
					messages.append("Autosave nach %s %d." % [World.PHASES[phase_before]["name"], year_before])
				else:
					messages.append("Autosave fehlgeschlagen: " + saved.error)
			if target == "phase" and (w.year != start_year or w.phase_index() != start_phase):
				break
		job.report(1.0, "Fertig")
		job.finish({"played": played, "cancelled": cancelled, "stopped": stopped, "messages": messages,
			"autosaved_last": autosaved_last, "at_match": at_match, "own_before": own_before})
	var title: String = "Spiele eine Woche …" if target == "week" else "Spiele bis Phasenende …"
	_start_job(title, target != "week", work, _on_advance_done)


func _on_advance_done(job: BackgroundJob) -> void:
	world_changed.emit()
	if not job.ok():
		message.emit("Beim Weiterspielen ist ein Fehler aufgetreten. " + job.error, true)
		return
	var info: Dictionary = job.result
	if int(info["played"]) > 0 or info["at_match"]:
		unsaved = not bool(info["autosaved_last"])
	var text: String = "%d Woche(n) gespielt." % info["played"]
	if info["at_match"]:
		text = "Dein Team spielt als Nächstes."
	var result_text: String = _new_results_text(int(info["own_before"]))
	if not result_text.is_empty():
		text = result_text + " " + text
	if info["cancelled"]:
		text = "Abgebrochen nach %d Woche(n)." % info["played"]
	if info["stopped"]:
		text = ("Angehalten: Im Posteingang wartet eine Pflicht-Entscheidung (%d Woche(n) gespielt)."
				% info["played"])
	var messages: PackedStringArray = info["messages"]
	var failed: bool = false
	if not messages.is_empty():
		text += " " + messages[-1]
		failed = messages[-1].begins_with("Autosave fehlgeschlagen")
	message.emit(text, failed)
	if info["at_match"]:
		open_requested.emit("vorspiel")


## Anzahl der eigenen Serien im laufenden Jahr.
static func _own_series_count(w: World) -> int:
	return WorldQuery.team_series_of_year(w, w.user_team).size() if not w.user_team.is_empty() else 0


## Ergebnis der gerade gespielten eigenen Serie für die Meldung, z. B. „Sieg 2:1 gegen X.“;
## leer bei keiner oder mehreren neuen Serien (dafür gibt es die Wochen-Nachricht).
func _new_results_text(before: int) -> String:
	if world == null or world.user_team.is_empty():
		return ""
	var series: Array[Dictionary] = WorldQuery.team_series_of_year(world, world.user_team)
	if series.size() != before + 1:
		return ""
	var sr: Season.Series = series[-1]["series"]
	var own_a: bool = series[-1]["side"] == "A"
	return "%s %d:%d gegen %s." % ["Sieg" if sr.winner == world.user_team else "Niederlage",
			sr.wins_a if own_a else sr.wins_b, sr.wins_b if own_a else sr.wins_a,
			GmRules.team_name(world, str(series[-1]["opponent"]))]


# --- Speichern und Laden ----------------------------------------------------

## Speichert im Hintergrund unter einem Namen (gleicher Name = gleiche Datei).
func save_game(name_of_save: String, on_done: Callable = Callable()) -> void:
	if world == null or is_busy():
		return
	var w: World = world
	var id: String = WorldSave.id_from_name(name_of_save)
	var work := func(job: BackgroundJob) -> void:
		job.report(-1.0, "„%s“" % name_of_save)
		job.finish(WorldSave.save(w, name_of_save, id))
	var done := func(job: BackgroundJob) -> void:
		var ok: bool = job.ok() and (job.result as WorldSave.SaveResult).ok()
		if ok:
			save_name = name_of_save
			unsaved = false
			message.emit("Gespeichert: „%s“." % name_of_save, false)
		else:
			var err: String = job.error if not job.ok() else (job.result as WorldSave.SaveResult).error
			message.emit("Speichern fehlgeschlagen. " + err, true)
		if on_done.is_valid():
			on_done.call(ok)
	_start_job("Speichere …", false, work, done)


## Lädt im Hintergrund. Die aktuelle Welt bleibt, bis die neue fehlerfrei geladen ist.
## on_done(ok: bool) läuft danach im Hauptthread.
func load_game(id: String, name_of_save: String, on_done: Callable = Callable()) -> void:
	if is_busy():
		return
	var work := func(job: BackgroundJob) -> void:
		job.report(-1.0, "„%s“" % name_of_save)
		job.finish(WorldSave.load_save(id))
	var done := func(job: BackgroundJob) -> void:
		var ok: bool = false
		if not job.ok():
			message.emit("Laden von „%s“ nicht möglich. %s" % [name_of_save, job.error], true)
		else:
			var result: WorldSave.LoadResult = job.result
			if result.ok():
				ok = true
				set_world(result.world, name_of_save if id != WorldSave.AUTOSAVE_ID else "")
				message.emit("Geladen: „%s“." % name_of_save, false)
			else:
				message.emit("Laden von „%s“ nicht möglich. %s" % [name_of_save, result.error], true)
		if on_done.is_valid():
			on_done.call(ok)
	_start_job("Lade Spielstand …", false, work, done)
