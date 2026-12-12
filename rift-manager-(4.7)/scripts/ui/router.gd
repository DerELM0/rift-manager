class_name Router
extends RefCounted
## Navigation im Spielrahmen wie im Browser: Jede Seite hat eine Adresse
## ("kader/aufstellung", später auch "spieler/<Gamertag>", "team/<Kürzel>",
## "lexikon/<id>"). Zurück und Vor über zwei Stapel. Ohne Nodes, damit testbar.
##
##   router.go("kader/kader")
##   router.back()      # vorige Seite
##   router.forward()   # wieder vor
##   router.changed.connect(func(route: String) -> void: ...)

## Die aktuelle Seite hat sich geändert (go, back oder forward).
signal changed(route: String)

## Höchstens so viele Seiten im Zurück-Stapel.
const MAX_HISTORY: int = 100

var _current: String = ""
var _back: PackedStringArray = []
var _forward: PackedStringArray = []


func current() -> String:
	return _current


## Bereich der aktuellen Seite ("kader" bei "kader/aufstellung").
func area() -> String:
	return _current.get_slice("/", 0)


## Unterseite bzw. Parameter ("aufstellung" bei "kader/aufstellung").
func page() -> String:
	return _current.get_slice("/", 1) if _current.contains("/") else ""


func can_back() -> bool:
	return not _back.is_empty()


func can_forward() -> bool:
	return not _forward.is_empty()


## Öffnet eine Seite. Gleiche Seite noch einmal: nichts passiert. Eine neue Seite
## leert den Vor-Stapel (wie im Browser).
func go(route: String) -> void:
	if route == _current or route.is_empty():
		return
	if not _current.is_empty():
		_back.append(_current)
		if _back.size() > MAX_HISTORY:
			_back.remove_at(0)
	_forward.clear()
	_current = route
	changed.emit(_current)


func back() -> void:
	if _back.is_empty():
		return
	_forward.append(_current)
	_current = _back[_back.size() - 1]
	_back.remove_at(_back.size() - 1)
	changed.emit(_current)


func forward() -> void:
	if _forward.is_empty():
		return
	_back.append(_current)
	_current = _forward[_forward.size() - 1]
	_forward.remove_at(_forward.size() - 1)
	changed.emit(_current)


## Verlauf leeren und auf eine Startseite setzen (z. B. bei neuem Spiel).
func reset(route: String) -> void:
	_back.clear()
	_forward.clear()
	_current = route
	changed.emit(_current)
