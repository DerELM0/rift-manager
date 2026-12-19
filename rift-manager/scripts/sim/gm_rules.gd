class_name GmRules
extends RefCounted
## GM-Modus, Grundlagen (Phase GM0, 19.12.2026; Plan docs/PLAN_GM.md). Reine Logik ohne
## Nodes: Spiel-Einstellungen des GM-Spiels, Autopilot je Bereich, Aufträge und
## Posteingang-Nachrichten. Die Liste der Einstellungen mit Standard, Art und Tooltip steht
## in data/default/gm_settings.csv (lädt die Database, register()).
##
## Die Werte eines Spiels stehen in World.gm_settings (Schlüssel -> bool, String oder int)
## und im Spielstand. Einstellungen mit aenderbar = "laufend" darf die Oberfläche auch im
## laufenden Spiel ändern, "start" nur beim neuen Spiel (Seite kommt in GM1).

## Bereiche mit Autopilot; Schlüssel der Einstellung = "autopilot_" + Bereich.
const BEREICHE: Array[String] = ["aufstellung", "verlaengerung", "transfers", "gespraeche", "training"]

## Arten von Nachrichten im Posteingang (GM0: nur der Rückfall der KI).
const NACHRICHT_RUECKFALL: String = "rueckfall"

## Einstellungen aus gm_settings.csv: Liste von {schluessel, art, standard, werte, aenderbar,
## name, tooltip}; standard schon umgewandelt (schalter -> bool, auswahl -> String/int).
static var _defs: Array[Dictionary] = []


static func register(defs: Array[Dictionary]) -> void:
	_defs = defs


static func definitions() -> Array[Dictionary]:
	return _defs


## Standardwerte aller Einstellungen (Schlüssel -> Wert).
static func defaults() -> Dictionary:
	var d: Dictionary = {}
	for def: Dictionary in _defs:
		d[def["schluessel"]] = def["standard"]
	return d


## Standardwerte mit allen Autopiloten an: verhält sich wie die Welt vor dem GM-Modus.
## Für alte Spielstände und für neue Spiele, bis die Einstellungs-Seite (GM1) da ist.
static func defaults_all_autopilot() -> Dictionary:
	var d: Dictionary = defaults()
	for bereich: String in BEREICHE:
		d["autopilot_" + bereich] = true
	return d


## Werte aus dem Spielstand: bekannte Schlüssel in ihre Art umwandeln, fehlende mit
## fallback (Schlüssel -> Wert) bzw. dem Standard auffüllen, unbekannte behalten.
static func normalize(raw: Dictionary, fallback: Dictionary = {}) -> Dictionary:
	var d: Dictionary = raw.duplicate()
	for def: Dictionary in _defs:
		var key: String = def["schluessel"]
		var value: Variant = d.get(key, fallback.get(key, def["standard"]))
		d[key] = convert_value(def, value)
	return d


## Wert in die Art der Einstellung umwandeln (schalter -> bool, auswahl mit Zahlen -> int).
static func convert_value(def: Dictionary, value: Variant) -> Variant:
	if def["art"] == "schalter":
		if value is String:
			return value == "1" or value == "true"
		return bool(value)
	if typeof(def["standard"]) == TYPE_INT:
		return int(value)
	return str(value)


## Ist der Bereich im Autopilot? Ohne Eintrag: ja (Verhalten wie vor dem GM-Modus).
static func autopilot(settings: Dictionary, bereich: String) -> bool:
	return bool(settings.get("autopilot_" + bereich, true))


## Neue Nachricht für den Posteingang. links: z. B. ["team:C7", "spieler:Faker"].
## frist = absolute Woche (Jahr × Wochen + Woche), bis zu der entschieden werden muss, −1 = keine.
static func message(typ: String, year: int, week: int, title: String, text: String,
		links: Array = [], mandatory: bool = false, deadline: int = -1) -> Dictionary:
	return {"typ": typ, "jahr": year, "woche": week, "titel": title, "text": text, "links": links,
		"pflicht": mandatory, "frist": deadline, "antworten": [], "gelesen": false}
