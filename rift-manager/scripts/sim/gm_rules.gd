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

## Arten von Nachrichten im Posteingang. GM0: Rückfall der KI; GM1: Vorstand (Saisonziele)
## und Willkommen. Name je Typ für den Filter der Posteingang-Seite.
const NACHRICHT_RUECKFALL: String = "rueckfall"
const NACHRICHT_VORSTAND: String = "vorstand"
const NACHRICHT_WILLKOMMEN: String = "willkommen"
const NACHRICHT_NAMEN: Dictionary[String, String] = {
	"vorstand": "Vorstand", "rueckfall": "Aufstellung", "willkommen": "Allgemein",
}

## Saisonziele des Vorstands aus board_goals.csv (GM1, nur Anzeige; Bewertung kommt in GM5):
## Liste von {id, art (liga, immer, profil), rang_bis, profil, erwartung, titel, text}.
static var _goal_defs: Array[Dictionary] = []

## Einstellungen aus gm_settings.csv: Liste von {schluessel, art, standard, werte, aenderbar,
## name, tooltip}; standard schon umgewandelt (schalter -> bool, auswahl -> String/int).
static var _defs: Array[Dictionary] = []
## Welt-Einstellungen (world_settings.csv) für die Einstellungs-Seite; Werte in GameSettings.
static var _world_defs: Array[Dictionary] = []

## Gruppen der Einstellungs-Seite in dieser Reihenfolge: Schlüssel -> Überschrift.
const GRUPPEN: Dictionary[String, String] = {
	"welt": "Welt", "vorstand": "Vorstand und Entlassung", "autopilot": "Autopiloten",
	"ablauf": "Ablauf (Weiter, Fristen, Anhalten)", "anzeige": "Anzeige",
}


static func register(defs: Array[Dictionary]) -> void:
	_defs = defs


static func definitions() -> Array[Dictionary]:
	return _defs


## Definition einer Einstellung über den Schlüssel, oder leer.
static func definition(key: String) -> Dictionary:
	for def: Dictionary in _defs:
		if def["schluessel"] == key:
			return def
	return {}


static func register_world(defs: Array[Dictionary]) -> void:
	_world_defs = defs


## Alle Zeilen der Einstellungs-Seite (Welt und GM), nach Gruppe geordnet, in der Gruppe
## Welt-Einstellungen zuerst, sonst in CSV-Reihenfolge. "ort": "welt" oder "gm".
static func page_definitions() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for gruppe: String in GRUPPEN:
		for def: Dictionary in _world_defs + _defs:
			if def.get("gruppe", "") == gruppe:
				out.append(def)
	return out


## Wert der Einstellungs-Seite in die Art des Ziels umwandeln: GameSettings-Eigenschaft (bool
## oder Aufzählung als int) bzw. GM-Einstellung (convert_value).
static func convert_page_value(def: Dictionary, value: Variant, world_settings: GameSettings) -> Variant:
	if def["ort"] == "gm":
		return convert_value(def, value)
	var current: Variant = world_settings.get(def["schluessel"])
	if current is bool:
		return value if value is bool else str(value) == "1"
	return int(value) if value is bool else int(str(value))


## Wirkt die Einstellung schon (kein Text in kommt_spaeter)?
static func is_available(def: Dictionary) -> bool:
	return str(def.get("kommt_spaeter", "")).is_empty() and def.get("art", "") != "info"


static func register_goals(defs: Array[Dictionary]) -> void:
	_goal_defs = defs


## Saisonziele für ein Team der Welt (GM1): Rang des Kaders (Team-OVR) in der Liga bestimmt
## Erwartung und Liga-Ziel (erste Zeile „liga“ mit rang <= rang_bis), dazu die Ziele „immer“
## und die Ziele des Vorstandsprofils. Ergebnis: {jahr, team, liga, rang, teams, erwartung,
## ziele: [{id, titel, text}]}; leer, wenn das Team in keiner Liga ist.
static func season_goals(world: World, short: String) -> Dictionary:
	var league_teams: Array[Team] = []
	var league_id: String = ""
	var team: Team = null
	for wl: World.WorldLeague in world.leagues:
		for t: Team in wl.teams:
			if t.short == short:
				league_teams = wl.teams
				league_id = wl.league.id
				team = t
	if team == null:
		return {}
	var rank: int = 1
	var own: float = team.overall()
	for t: Team in league_teams:
		if t != team and t.overall() > own:
			rank += 1
	var goals: Array = []
	var expectation: String = ""
	for def: Dictionary in _goal_defs:
		var art: String = def["art"]
		if art == "liga":
			if expectation.is_empty() and rank <= int(def["rang_bis"]):
				expectation = def["erwartung"]
				goals.append({"id": def["id"], "titel": def["titel"], "text": def["text"]})
		elif art == "immer" or (art == "profil" and def["profil"] == team.board):
			goals.append({"id": def["id"], "titel": def["titel"], "text": def["text"]})
	return {"jahr": world.year, "team": short, "liga": league_id, "rang": rank, "teams": league_teams.size(),
		"erwartung": expectation, "ziele": goals}


## Nachricht des Vorstands mit den Saisonzielen.
static func goals_message(world: World, goals: Dictionary) -> Dictionary:
	var lines: PackedStringArray = []
	for g: Dictionary in goals.get("ziele", []):
		lines.append("• %s: %s" % [g["titel"], g["text"]])
	var text: String = ("Dein Kader ist der %d. stärkste von %d Teams der %s. Erwartung: %s.\n%s"
			% [int(goals["rang"]), int(goals["teams"]), goals["liga"], goals["erwartung"], "\n".join(lines)])
	return message(NACHRICHT_VORSTAND, world.year, world.week, "Saisonziele %d" % world.year, text,
			["seite:verein/vorstand", "team:" + str(goals["team"])])


## Absolute Woche (für Fristen): Jahr × Wochen je Jahr + Woche.
static func absolute_week(year: int, week: int) -> int:
	return year * World.weeks_per_year() + week


## Ist eine Nachricht eine offene Pflicht-Entscheidung (Pflicht, noch keine Antwort, Frist
## nicht abgelaufen)?
static func is_open_mandatory(msg: Dictionary, year: int, week: int) -> bool:
	if not bool(msg.get("pflicht", false)) or not (msg.get("antworten", []) as Array).is_empty():
		return false
	var deadline: int = int(msg.get("frist", -1))
	return deadline < 0 or absolute_week(year, week) <= deadline


## Standardwerte aller Einstellungen (Schlüssel -> Wert).
static func defaults() -> Dictionary:
	var d: Dictionary = {}
	for def: Dictionary in _defs:
		if def["art"] != "info":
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
		if def["art"] == "info":
			continue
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
