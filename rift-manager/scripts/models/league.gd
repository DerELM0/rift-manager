class_name League
extends RefCounted
## Eine Liga aus data/default/leagues.csv.

## Präfix für Formate, die es noch nicht gibt, z. B. "geplant:kel_cup".
const PLANNED_PREFIX: String = "geplant:"

## Kürzel, über das teams.csv (Spalte league) die Liga verknüpft, z. B. "KEL".
var id: String = ""
var name: String = ""
## Region, z. B. "Korea" oder "EMEA".
var region: String = ""
## 1 = Top-Liga, 3 = unterste Stufe.
var tier: int = 1
## Teamzahl im Standard (z. B. CEL 14).
var team_count: int = 0
## Teamzahl, wenn eine Einstellung sie ändert (CEL mit 16 Teams), sonst 0.
var team_count_setting: int = 0
## Teams (Kürzel), die nur mit dieser Einstellung mitspielen (CEL: DDY und GKG). Ohne die
## Einstellung bleiben sie in den Daten, ihre Spieler starten vereinslos (19.12.2026).
var setting_only_teams: PackedStringArray = []
## Format-Preset je Split (Index 0 = Split 1). Ids aus Season.PRESETS
## oder "geplant:…" für Formate, die noch gebaut werden.
var formats: PackedStringArray = []
## Plätze beim Season Opener, Mid-Year Masters und World Championship (ohne Zusatzplätze aus Turnieren).
var slots_opener: int = 0
var slots_mym: int = 0
var slots_worlds: int = 0
## Verhalten im Tier-1-Modell „Wie 2026“: "franchise" (geschlossen) oder "gast"
## (Gastplätze, die in der Offseason verteidigt werden). Leer bei Tier 2/3.
var tier1_model: String = ""
## Zahl der Gastplätze (nur bei tier1_model "gast").
var guest_slots: int = 0
## Liga, in die Talente aufsteigen (id), leer bei Tier 1.
var parent: String = ""
## Startbudget eines Teams in € (vor dem Reputationsfaktor) und jährliche
## Sponsor-Basis (GDD Markt und Geld). 0 = nicht angegeben.
var start_budget: int = 0
var sponsor_basis: int = 0
## Höchstens so viele Nicht-Residenten im Line-up (Import-Regel).
var import_max: int = 2


## Preset-Id für einen Split (1 bis 3) im originalgetreuen Format.
func format_for_split(split: int) -> String:
	if split < 1 or split > formats.size():
		return ""
	return formats[split - 1]


## true, wenn das Format eines Splits noch nicht gebaut ist ("geplant:…").
func is_planned(split: int) -> bool:
	return format_for_split(split).begins_with(PLANNED_PREFIX)
