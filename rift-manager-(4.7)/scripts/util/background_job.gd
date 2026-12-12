class_name BackgroundJob
extends RefCounted
## Ein Vorgang, der im Hintergrund (WorkerThreadPool) läuft, damit das Fenster
## bedienbar bleibt. Kennt keine Szenen oder Nodes.
##
## Ablauf:
##   var job := BackgroundJob.new()
##   job.start(func(j: BackgroundJob) -> void:
##       for i: int in 10:
##           if j.is_cancel_requested():
##               break
##           j.report(i / 10.0, "Schritt %d" % i)
##           ...  # Arbeit, nur auf eigenen Daten, keine Nodes anfassen
##       j.finish(ergebnis))
##   # im Hauptthread, z. B. in _process():
##   var state: Dictionary = job.poll()   # {"progress", "text"}
##   if job.is_done():
##       job.collect()   # Pflicht: gibt den Thread frei
##       if job.ok(): ... job.result ...
##
## Regeln für die Arbeit im Hintergrund:
## - Keine Nodes, Szenen oder UI anfassen (auch keine Signale an Nodes senden).
## - Die Daten, auf denen gearbeitet wird, darf der Hauptthread solange nicht lesen
##   oder ändern (der Aufrufer sperrt dazu seine Buttons).
## - Ergebnis mit finish(), Fehler mit fail(). Endet die Arbeit ohne beides (z. B.
##   durch einen Skriptfehler), meldet collect() einen Fehler statt zu hängen.

## Ergebnis aus finish(), nach collect() gültig.
var result: Variant = null
## Fehlermeldung aus fail() oder collect(), leer wenn alles geklappt hat.
var error: String = ""

var _mutex := Mutex.new()
var _work: Callable = Callable()
var _task_id: int = -1
var _progress: float = 0.0
var _text: String = ""
var _cancel_requested: bool = false
var _finished: bool = false
var _collected: bool = false


## Startet die Arbeit im Hintergrund. work bekommt diesen Job als Parameter.
func start(work: Callable) -> void:
	_work = work
	_task_id = WorkerThreadPool.add_task(_run, false, "Rift Manager: Hintergrund-Vorgang")


func _run() -> void:
	_work.call(self)


# --- Aufrufe aus dem Hintergrund --------------------------------------------

## Fortschritt melden. progress 0 bis 1, negativ = unbestimmt (Balken ohne Prozent).
func report(progress: float, text: String) -> void:
	_mutex.lock()
	_progress = progress
	_text = text
	_mutex.unlock()


## true, wenn im Hauptthread „Abbrechen“ gedrückt wurde. Die Arbeit entscheidet
## selbst, wann sie anhält (z. B. nach der laufenden Woche).
func is_cancel_requested() -> bool:
	_mutex.lock()
	var value: bool = _cancel_requested
	_mutex.unlock()
	return value


## Arbeit erfolgreich beendet.
func finish(value: Variant = null) -> void:
	_mutex.lock()
	result = value
	_finished = true
	_mutex.unlock()


## Arbeit mit einer verständlichen Fehlermeldung beendet.
func fail(message: String) -> void:
	_mutex.lock()
	error = message
	_finished = true
	_mutex.unlock()


# --- Aufrufe aus dem Hauptthread --------------------------------------------

func request_cancel() -> void:
	_mutex.lock()
	_cancel_requested = true
	_mutex.unlock()


## Aktueller Stand: {"progress": float, "text": String}.
func poll() -> Dictionary:
	_mutex.lock()
	var state: Dictionary = {"progress": _progress, "text": _text}
	_mutex.unlock()
	return state


## true, sobald der Hintergrund-Thread fertig ist (auch nach einem Skriptfehler).
func is_done() -> bool:
	return _task_id >= 0 and WorkerThreadPool.is_task_completed(_task_id)


## Wartet auf das Ende (blockiert, nur kurz verwenden, z. B. beim Beenden des
## Spiels) und gibt den Thread frei. Danach gelten result und error.
func collect() -> void:
	if _collected or _task_id < 0:
		return
	WorkerThreadPool.wait_for_task_completion(_task_id)
	_collected = true
	_mutex.lock()
	if not _finished and error.is_empty():
		error = "Der Vorgang wurde unerwartet abgebrochen (vermutlich ein Programmfehler, Details im Debugger)."
	_mutex.unlock()


func ok() -> bool:
	return _collected and error.is_empty()
