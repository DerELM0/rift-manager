class_name LeagueFormats
extends RefCounted
## Originalgetreue Ligaformate 2026 (Preset „Originalgetreu“, GDD 10.3) als Daten. Reine Logik.
## leagues.csv nennt je Split eine Id aus PRESETS (Spalten format_split1..3).
##
## Ein Format besteht aus der regulären Saison ("regular") und den Stufen danach
## ("stages", Turnier-Bausteine wie bei First Stand, MSI und Worlds, siehe
## TournamentStage). Die Stufen laufen auf der Saison selbst als Serien-Engine
## (Form, Moral, Statistik wie in der Liga, kein Kontext international).
##
## "regular":
##   "type": "round_robin"   alle gegen alle, "rounds" 1 (einfach) oder 2 (doppelt)
##           "groups"        Gruppen ("groups": Namen), nach Team-OVR in Schlangenlinie
##                           verteilt, je Gruppe alle gegen alle ("rounds")
##           "carry_groups"  Gruppen nach der Tabelle des vorigen Splits (die ersten
##                           "size" in die erste Gruppe), Bilanz läuft weiter (LCK Runden 3–4)
##           "none"          keine reguläre Saison (z. B. LCS Lock-In: gleich Swiss)
## Stufe, zusätzlich zu den Einstellungen des Bausteins:
##   "from_table": {"places": [a, b]}        Tabellenplätze a bis b steigen hier ein
##                 {"group_places": [a, b]}  Plätze a bis b jeder Gruppe, sortiert nach
##                                           Gruppenplatz, dann Bilanz
##                 {"all": true}             alle Teams (Setzliste nach Team-OVR)
##   "take": n    die besten n der vorigen Stufe (nach Platzierung) statt nur der
##                Weitergekommenen (z. B. Top 6 nach einer Swiss Stage)
## "bestOf" ist das Bo der regulären Saison (Anzeige und Spielplan).

const PRESETS: Dictionary = {
	"lck_cup": {
		"id": "lck_cup", "name": "LCK Cup", "bestOf": 3,
		"note": "Zwei Gruppen zu fünf (Baron und Elder, nach Stärke verteilt), doppelte Runde im Bo3. Platz 1–2 jeder Gruppe direkt in die Playoffs, Platz 3–4 ins Play-In (Double Elimination, Bo3, 2 kommen weiter). Playoffs mit 6 Teams im Double Elimination (Bo5).",
		"regular": {"type": "groups", "groups": ["Baron", "Elder"], "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Play-In", "best_of": 3, "advance": 2,
				"from_table": {"group_places": [3, 4]}},
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1,
				"from_table": {"group_places": [1, 2]}},
		],
	},
	"lck_road_to_msi": {
		"id": "lck_road_to_msi", "name": "Runden 1–2, Road to MSI", "bestOf": 3,
		"note": "Runden 1–2: doppelte Runde aller Teams im Bo3. Road to MSI: die Top 6 im Double Elimination (Bo5), Platz 1 und 2 steigen in Runde 2 ein. Die beiden Finalisten fahren zum MSI.",
		"regular": {"type": "round_robin", "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Road to MSI", "best_of": 5, "advance": 1,
				"from_table": {"places": [1, 6]}},
		],
	},
	"lck_legend_rise": {
		"id": "lck_legend_rise", "name": "Runden 3–4, Legend und Rise", "bestOf": 3,
		"note": "Runden 3–4: Legend Group (Platz 1–5 nach Runde 2) und Rise Group spielen getrennt eine doppelte Runde im Bo3, die Bilanz läuft weiter. Legend 1–4 direkt in die Playoffs, Legend 5 und Rise 1–3 ins Play-In (Double Elimination, Bo5, 2 kommen weiter). Playoffs mit 6 Teams im Double Elimination (Bo5).",
		"regular": {"type": "carry_groups", "groups": ["Legend", "Rise"], "size": 5, "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Play-In", "best_of": 5, "advance": 2,
				"from_table": {"places": [5, 8]}},
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1,
				"from_table": {"places": [1, 4]}},
		],
	},
	"lec_versus": {
		"id": "lec_versus", "name": "LEC Versus", "bestOf": 1,
		"note": "Einfache Runde im Bo1 (die zwei Gastteams aus Tier 2 kommen später). Die Top 8 spielen Double Elimination, Runde 1 und 2 im Bo3, danach Bo5.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "best_of_early": 3, "early_rounds": 2,
				"advance": 1, "from_table": {"places": [1, 8]}},
		],
	},
	"lec_split": {
		"id": "lec_split", "name": "Spring/Summer", "bestOf": 3,
		"note": "Einfache Runde im Bo3. Die Top 6 spielen Double Elimination im Bo5, Platz 1 und 2 steigen in Runde 2 ein.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
	"lcs_lock_in": {
		"id": "lcs_lock_in", "name": "Lock-In", "bestOf": 3,
		"note": "Swiss Stage im Bo3 (3 Siege weiter, 3 Niederlagen raus), die besten 6 spielen Double Elimination im Bo5.",
		"regular": {"type": "none"},
		"stages": [
			{"type": "swiss", "name": "Swiss Stage", "wins": 3, "losses": 3, "best_of": 3,
				"from_table": {"all": true}},
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "take": 6},
		],
	},
	"lcs_split": {
		"id": "lcs_split", "name": "Spring/Summer", "bestOf": 3,
		"note": "Einfache Runde im Bo3. Die Top 6 spielen Double Elimination im Bo5, Platz 1 und 2 steigen in Runde 2 ein.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
	"cblol_cup": {
		"id": "cblol_cup", "name": "CBLOL Cup", "bestOf": 1,
		"note": "Einfache Runde im Bo1. Die Top 6 spielen Double Elimination im Bo5, Platz 1 und 2 steigen in Runde 2 ein.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
	"cblol_split": {
		"id": "cblol_split", "name": "Split", "bestOf": 3,
		"note": "Einfache Runde im Bo3. Die Top 6 spielen Double Elimination im Bo5, Platz 1 und 2 steigen in Runde 2 ein.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
}


## Format zur Id (Kopie), leer wenn es die Id nicht gibt.
static func get_format(id: String) -> Dictionary:
	return (PRESETS.get(id, {}) as Dictionary).duplicate(true)


static func has(id: String) -> bool:
	return PRESETS.has(id)


## Die Stufen eines Formats als Turnier-Preset (für Tournament).
static func tournament_preset(format: Dictionary) -> Dictionary:
	return {"id": str(format.get("id", "")), "name": str(format.get("name", "")),
		"stages": (format.get("stages", []) as Array).duplicate(true)}
