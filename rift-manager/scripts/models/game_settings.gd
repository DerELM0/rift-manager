class_name GameSettings
extends Resource
## Spieleinstellungen aus dem GDD (Einstellungen wie Tier-1-Modell, Formate, Burnout).
##
## Standardwerte stehen in data/default/game_settings.tres. Die Datei im Godot-Editor
## per Doppelklick öffnen und im Inspector ändern. Später bekommt jeder Spielstand
## seine eigenen Einstellungen: World.create() kopiert sie, der Spielstand speichert
## die Kopie, und der Welt-Bildschirm setzt sie beim Laden mit set_current().
##
## Abfrage von überall, auch aus der Simulation (keine Nodes nötig):
##   if GameSettings.current().burnout: ...
##
## Stand 27.11.2026: Benutzt wird bisher nur autosave (Welt-Bildschirm).

## Wo die Standardwerte liegen.
const DEFAULT_PATH: String = "res://data/default/game_settings.tres"

## Wie offen die Tier-1-Ligen sind (GDD, Abschnitt „Tier-1-Modell“).
enum Tier1Modell {
	## Kein Team verlässt Tier 1, Gastteams gelten als feste Partner.
	GESCHLOSSEN,
	## KEL, CEL, EPL geschlossen; NAPL, LBR, PPC verteidigen Gastplätze (Standard).
	WIE_2026,
	## In jeder Region steigt der Letzte der Tier-1-Liga ab, der Tier-2-Sieger auf.
	OFFEN,
}

## Welche Saisonformate gespielt werden (GDD, Abschnitt „Formate“).
enum Formate {
	## Formate je Liga wie 2026 (Spalten format_split1–3 in leagues.csv).
	ORIGINALGETREU,
	## Alle Tier-1-Ligen gleich: Split 1 Bo1, Split 2 und 3 Bo3, Top 6 in Bo5-Playoffs.
	EINHEITLICH,
}

## Wer im Match draftet (GDD, Abschnitt „Coach“).
enum Draft {
	## Der Coach draftet mit seiner DRA-Qualität.
	COACH,
	## Der Spieler draftet selbst und bekommt Notizen vom Coach.
	SELBST,
}

## Regionale Unterschiede bei Potential, Nachwuchs und Entwicklung (GDD 9.4, 01.01.2027).
enum RegionaleEntwicklung {
	## Werte je Region aus regions.csv: Korea und China bleiben vorn (Standard).
	REALISTISCH,
	## Keine regionalen Unterschiede; nur die Startstärke 2026 bleibt echt.
	GLEICH,
}

## Tier-1-Modell. Standard: Wie 2026.
@export var tier1_modell: Tier1Modell = Tier1Modell.WIE_2026
## Formate. Standard: Originalgetreu.
@export var formate: Formate = Formate.ORIGINALGETREU
## CEL mit 16 statt 14 Teams (Ascend/Nirvana 8/8 wie im Web-Simulator). Standard: aus.
@export var cel_16_teams: bool = false
## Regionale Entwicklung. Standard: Realistisch. Wirkt nur beim Anlegen der Welt und danach fest.
@export var regionale_entwicklung: RegionaleEntwicklung = RegionaleEntwicklung.REALISTISCH
## Burnout-System. Standard: an.
@export var burnout: bool = true
## Draft. Standard: Coach draftet.
@export var draft: Draft = Draft.COACH
## Spielerinnen und Trainerinnen im Generator. Standard: an.
@export var spielerinnen: bool = true
## Verletzungen mit Gesundheitswert (Backlog, noch ohne Wirkung). Standard: aus.
@export var verletzungen: bool = false
## Automatisch speichern am Ende jeder Phase (Spielstand „Autosave“). Standard: an.
@export var autosave: bool = true

static var _current: GameSettings = null


## Die aktuell gültigen Einstellungen. Beim ersten Aufruf aus DEFAULT_PATH geladen;
## fehlt die Datei, gelten die Standardwerte aus diesem Skript.
static func current() -> GameSettings:
	if _current == null:
		if ResourceLoader.exists(DEFAULT_PATH):
			_current = load(DEFAULT_PATH)
		if _current == null:
			push_warning("GameSettings: %s fehlt, nehme Standardwerte." % DEFAULT_PATH)
			_current = GameSettings.new()
	return _current


## Die Standardwerte (aus DEFAULT_PATH, sonst aus diesem Skript), unabhängig von current().
static func defaults() -> GameSettings:
	var d: GameSettings = null
	if ResourceLoader.exists(DEFAULT_PATH):
		d = (load(DEFAULT_PATH) as GameSettings)
	return d.duplicate() if d != null else GameSettings.new()


## Andere Einstellungen setzen (z. B. aus einem Spielstand).
static func set_current(settings: GameSettings) -> void:
	_current = settings


## Kurze Beschreibung aller Einstellungen, z. B. für die Debug-Ausgabe.
func describe() -> String:
	return Terms.fill("Tier-1-Modell %s, Formate %s, {CEL} mit 16 Teams %s, Regionale Entwicklung %s, Burnout %s, Draft %s, Spielerinnen %s, Verletzungen %s, Autosave %s") % [
		Tier1Modell.keys()[tier1_modell], Formate.keys()[formate], _on_off(cel_16_teams),
		RegionaleEntwicklung.keys()[regionale_entwicklung], _on_off(burnout), Draft.keys()[draft], _on_off(spielerinnen), _on_off(verletzungen), _on_off(autosave)]


static func _on_off(value: bool) -> String:
	return "an" if value else "aus"
