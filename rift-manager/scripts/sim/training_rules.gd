class_name TrainingRules
extends RefCounted
## Wochenfokus im Training (GM2, 30.12.2026; Platzhalter mit kleiner Wirkung, F7, ohne
## Burnout). Reine Logik, Werte aus data/default/training.csv (lädt die Database).
##
## Ein Fokus ändert für ein Team je Trainingswoche: den Zuwachs je Leistungswert, das
## Wachstum der Chemistry und (Pause) die Erholung von Formtiefs. „Ausgewogen“ ist der
## neutrale Fokus: So trainieren alle KI-Teams und dein Team mit Autopilot Training.

const NEUTRAL: String = "ausgewogen"

## Liste von {id, name, chemie, werte (Faktoren in der Reihenfolge von Player.stats()),
## erholung, beschreibung} in CSV-Reihenfolge.
static var _defs: Array[Dictionary] = []


static func register(defs: Array[Dictionary]) -> void:
	_defs = defs


static func definitions() -> Array[Dictionary]:
	return _defs


## Definition eines Fokus, leer wenn unbekannt.
static func definition(id: String) -> Dictionary:
	for def: Dictionary in _defs:
		if def["id"] == id:
			return def
	return {}


## Wirkung für Season.training: leer beim neutralen oder unbekannten Fokus.
static func effect(id: String) -> Dictionary:
	return {} if id == NEUTRAL else definition(id)
