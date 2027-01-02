class_name LeagueFormats
extends RefCounted
## Originalgetreue Ligaformate 2026 (Preset „Originalgetreu“, GDD 10.3) als Daten. Reine Logik.
## leagues.csv nennt je Split eine Id aus PRESETS (Spalten format_split1..3).
##
## Ein Format besteht aus der regulären Saison ("regular") und den Stufen danach
## ("stages", Turnier-Bausteine wie beim Season Opener, Mid-Year Masters und World Championship, siehe
## TournamentStage). Die Stufen laufen auf der Saison selbst als Serien-Engine
## (Form, Moral, Statistik wie in der Liga, kein Kontext international).
##
## "regular":
##   "type": "round_robin"   alle gegen alle, "rounds" 1 (einfach) oder 2 (doppelt)
##           "groups"        Gruppen ("groups": Namen), nach Team-OVR in Schlangenlinie
##                           verteilt, je Gruppe alle gegen alle ("rounds")
##           "carry_groups"  Gruppen nach der Tabelle des vorigen Splits (die ersten
##                           "size" in die erste Gruppe), Bilanz läuft weiter (KEL Runden 3–4)
##           "ranked_groups" Gruppen der Größen "sizes" nach der Platzierung des vorigen
##                           Splits (Split 1: letzter Split des Vorjahres), ohne Bilanz;
##                           fehlt sie (erstes Jahr), nach Team-OVR (CEL)
##           "none"          keine reguläre Saison (z. B. NAPL Lock-In: gleich Swiss)
## Stufe, zusätzlich zu den Einstellungen des Bausteins:
##   "from_table": {"places": [a, b]}        Tabellenplätze a bis b steigen hier ein
##                 {"group_places": [a, b]}  Plätze a bis b jeder Gruppe, sortiert nach
##                                           Gruppenplatz, dann Bilanz
##                 {"all": true}             alle Teams (Setzliste nach Team-OVR)
##                 {"places_list": [[a, b], …]}  mehrere Bereiche von Tabellenplätzen
##   "from_points": n  die n Besten nach Championship Points, ohne den Sieger der
##                Titel-Stufe und den Punktbesten (CEL Regional Finals)
##   "take": n    die besten n der vorigen Stufe (nach Platzierung) statt nur der
##                Weitergekommenen (z. B. Top 6 nach einer Swiss Stage)
## "bestOf" ist das Bo der regulären Saison (Anzeige und Spielplan).
## "title_stage": Index der Stufe, deren Sieger Meister ist (Standard: die letzte); spätere
##                Stufen dienen nur der Qualifikation (CEL Regional Finals).
## "qualification": Reihenfolge der Plätze für Season Opener, Mid-Year Masters und World Championship aus diesem Split:
##                "platz<k>" Platz k im Split, "cp" der Punktbeste, der noch fehlt,
##                "stufe<k>" Platz k der letzten Stufe; dahinter der Rest nach Platzierung.

static var PRESETS: Dictionary = Terms.fill_all({
	"kel_cup": {
		"id": "kel_cup", "name": "{KEL} Cup", "bestOf": 3,
		"note": "Zwei Gruppen zu fünf ({titan} und {drake_mother}, nach Stärke verteilt), doppelte Runde im Bo3. Platz 1–2 jeder Gruppe direkt in die Playoffs, Platz 3–4 ins Play-In (Double Elimination, Bo3, 2 kommen weiter). Playoffs mit 6 Teams im Double Elimination (Bo5).",
		"regular": {"type": "groups", "groups": ["{titan}", "{drake_mother}"], "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Play-In", "best_of": 3, "advance": 2,
				"from_table": {"group_places": [3, 4]}},
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1,
				"from_table": {"group_places": [1, 2]}},
		],
	},
	"kel_road_to_mym": {
		"id": "kel_road_to_mym", "name": "Runden 1–2, Road to {mym}", "bestOf": 3,
		"note": "Runden 1–2: doppelte Runde aller Teams im Bo3. Road to {mym}: die Top 6 im Double Elimination (Bo5), Platz 1 und 2 steigen in Runde 2 ein. Die beiden Finalisten fahren zu den {mym}.",
		"regular": {"type": "round_robin", "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Road to {mym}", "best_of": 5, "advance": 1,
				"from_table": {"places": [1, 6]}},
		],
	},
	"kel_legend_rise": {
		"id": "kel_legend_rise", "name": "Runden 3–4, Legend und Rise", "bestOf": 3,
		"note": "Runden 3–4: Legend Group (Platz 1–5 nach Runde 2) und Rise Group spielen getrennt eine doppelte Runde im Bo3, die Bilanz läuft weiter. Legend 1–4 direkt in die Playoffs, Legend 5 und Rise 1–3 ins Play-In (Double Elimination, Bo5, 2 kommen weiter). Playoffs mit 6 Teams im Double Elimination (Bo5).",
		"regular": {"type": "carry_groups", "groups": ["Legend", "Rise"], "size": 5, "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Play-In", "best_of": 5, "advance": 2,
				"from_table": {"places": [5, 8]}},
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1,
				"from_table": {"places": [1, 4]}},
		],
	},
	"epl_versus": {
		"id": "epl_versus", "name": "{EPL} Versus", "bestOf": 1,
		"note": "Einfache Runde im Bo1 (die zwei Gastteams aus Tier 2 kommen später). Die Top 8 spielen Double Elimination, Runde 1 und 2 im Bo3, danach Bo5.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "best_of_early": 3, "early_rounds": 2,
				"advance": 1, "from_table": {"places": [1, 8]}},
		],
	},
	"epl_split": {
		"id": "epl_split", "name": "Spring/Summer", "bestOf": 3,
		"note": "Einfache Runde im Bo3. Die Top 6 spielen Double Elimination im Bo5, Platz 1 und 2 steigen in Runde 2 ein.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
	"napl_lock_in": {
		"id": "napl_lock_in", "name": "Lock-In", "bestOf": 3,
		"note": "Swiss Stage im Bo3 (3 Siege weiter, 3 Niederlagen raus), die besten 6 spielen Double Elimination im Bo5.",
		"regular": {"type": "none"},
		"stages": [
			{"type": "swiss", "name": "Swiss Stage", "wins": 3, "losses": 3, "best_of": 3,
				"from_table": {"all": true}},
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "take": 6},
		],
	},
	"napl_split": {
		"id": "napl_split", "name": "Spring/Summer", "bestOf": 3,
		"note": "Einfache Runde im Bo3. Die Top 6 spielen Double Elimination im Bo5, Platz 1 und 2 steigen in Runde 2 ein.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
	"lbr_cup": {
		"id": "lbr_cup", "name": "{LBR} Cup", "bestOf": 1,
		"note": "Einfache Runde im Bo1. Die Top 6 spielen Double Elimination im Bo5, Platz 1 und 2 steigen in Runde 2 ein.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
	"lbr_split": {
		"id": "lbr_split", "name": "Split", "bestOf": 3,
		"note": "Einfache Runde im Bo3. Die Top 6 spielen Double Elimination im Bo5, Platz 1 und 2 steigen in Runde 2 ein.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
	"cel_split1": {
		"id": "cel_split1", "name": "Split 1: Ascend, Perseverance, Nirvana", "bestOf": 3,
		"note": "Drei Gruppen (Ascend 6, Perseverance 4, Nirvana 4, nach der Platzierung des Vorjahres), je doppelte Runde im Bo3. Ascend 1–4 direkt in die Playoffs; Ascend 5–6, Perseverance 1–2 und Nirvana 1–2 spielen Knight's Road (Double Elimination, Bo5), die besten 4 kommen weiter. Playoffs mit 8 Teams im Double Elimination (Bo5).",
		"regular": {"type": "ranked_groups", "groups": ["Ascend", "Perseverance", "Nirvana"], "sizes": [6, 4, 4], "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Knight's Road", "best_of": 5, "advance": 2,
				"from_table": {"places_list": [[5, 6], [7, 8], [11, 12]]}},
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "take": 4,
				"from_table": {"places": [1, 4]}},
		],
	},
	"cel_split2": {
		"id": "cel_split2", "name": "Split 2: Ascend und Nirvana", "bestOf": 3,
		"note": "Ascend (Platz 1–8 aus Split 1) und Nirvana (Rest), je doppelte Runde im Bo3. Ascend 1–6 und Nirvana 1–2 spielen Playoffs mit 8 Teams im Double Elimination (Bo5).",
		"regular": {"type": "ranked_groups", "groups": ["Ascend", "Nirvana"], "sizes": [8, 6], "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1,
				"from_table": {"places_list": [[1, 6], [9, 10]]}},
		],
	},
	"cel_split3": {
		"id": "cel_split3", "name": "Split 3: Ascend und Nirvana, Regional Finals", "bestOf": 3,
		"note": "Wie Split 2 (Gruppen nach Split 2). {worlds}: Seed 1 der Sieger des Grand Final, Seed 2 der Punktbeste nach Championship Points, Seed 3 und ein möglicher Seed 4 aus den Regional Finals (die nächsten 4 nach Punkten, K.-o. im Bo5).",
		"regular": {"type": "ranked_groups", "groups": ["Ascend", "Nirvana"], "sizes": [8, 6], "rounds": 2},
		"title_stage": 0,
		"qualification": ["platz1", "cp", "stufe1", "stufe2"],
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1,
				"from_table": {"places_list": [[1, 6], [9, 10]]}},
			{"type": "single_elim", "name": "Regional Finals", "best_of": 5, "from_points": 4},
		],
	},
	"cel_split1_16": {
		"id": "cel_split1_16", "name": "Ascend und Nirvana (16 Teams)", "bestOf": 3,
		"note": "{CEL} mit 16 Teams (Einstellung): Ascend (die 8 Besten nach der Platzierung des vorigen Splits, im ersten Jahr nach Team-OVR) und Nirvana (8), je doppelte Runde im Bo3. Die Top 6 der Ascend spielen Double Elimination (Bo5).",
		"regular": {"type": "ranked_groups", "groups": ["Ascend", "Nirvana"], "sizes": [8, 8], "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
	"cel_split2_16": {
		"id": "cel_split2_16", "name": "Ascend und Nirvana (16 Teams)", "bestOf": 3,
		"note": "{CEL} mit 16 Teams (Einstellung): Ascend 8 und Nirvana 8 nach Split 1, je doppelte Runde im Bo3. Die Top 6 der Ascend spielen Double Elimination (Bo5).",
		"regular": {"type": "ranked_groups", "groups": ["Ascend", "Nirvana"], "sizes": [8, 8], "rounds": 2},
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
		],
	},
	"cel_split3_16": {
		"id": "cel_split3_16", "name": "Ascend und Nirvana, Regional Finals (16 Teams)", "bestOf": 3,
		"note": "{CEL} mit 16 Teams (Einstellung): wie Split 2. {worlds} wie mit 14 Teams: Seed 1 Grand-Final-Sieger, Seed 2 Punktbester, Seed 3 und 4 aus den Regional Finals.",
		"regular": {"type": "ranked_groups", "groups": ["Ascend", "Nirvana"], "sizes": [8, 8], "rounds": 2},
		"title_stage": 0,
		"qualification": ["platz1", "cp", "stufe1", "stufe2"],
		"stages": [
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "from_table": {"places": [1, 6]}},
			{"type": "single_elim", "name": "Regional Finals", "best_of": 5, "from_points": 4},
		],
	},
	"ppc_split1": {
		"id": "ppc_split1", "name": "Split 1", "bestOf": 3,
		"note": "Einfache Runde im Bo3, die Top 6 spielen K.-o. im Bo5 (Platz 1 und 2 steigen im Halbfinale ein). Championship Points für Tabelle, Spielpunkte und Playoffs.",
		"regular": {"type": "round_robin", "rounds": 1},
		"stages": [
			{"type": "single_elim", "name": "Playoffs", "best_of": 5, "from_table": {"places": [1, 6]}},
		],
	},
	"ppc_split2": {
		"id": "ppc_split2", "name": "Split 2", "bestOf": 3,
		"note": "Wie Split 1, Spielpunkte doppelt. {mym}: der Sieger und der Punktbeste aus Split 1 und 2.",
		"regular": {"type": "round_robin", "rounds": 1},
		"qualification": ["platz1", "cp"],
		"stages": [
			{"type": "single_elim", "name": "Playoffs", "best_of": 5, "from_table": {"places": [1, 6]}},
		],
	},
	"ppc_swiss": {
		"id": "ppc_swiss", "name": "Split 3: Swiss und Playoffs", "bestOf": 3,
		"note": "Swiss Stage mit allen 8 Teams (Bo3; 3 Siege weiter, 3 Niederlagen raus; Punkte nach Bilanz), die besten 4 spielen Double Elimination im Bo5. {worlds}: Platz 1 und 2 der Playoffs, dazu der Punktbeste nach Championship Points.",
		"regular": {"type": "none"},
		"qualification": ["platz1", "platz2", "cp"],
		"stages": [
			{"type": "swiss", "name": "Swiss Stage", "wins": 3, "losses": 3, "best_of": 3, "best_of_decider": 3,
				"from_table": {"all": true}},
			{"type": "double_elim", "name": "Playoffs", "best_of": 5, "advance": 1, "take": 4},
		],
	},
})


## Format zur Id (Kopie), leer wenn es die Id nicht gibt.
static func get_format(id: String) -> Dictionary:
	return (PRESETS.get(id, {}) as Dictionary).duplicate(true)


static func has(id: String) -> bool:
	return PRESETS.has(id)


## Die Stufen eines Formats als Turnier-Preset (für Tournament).
static func tournament_preset(format: Dictionary) -> Dictionary:
	return {"id": str(format.get("id", "")), "name": str(format.get("name", "")),
		"stages": (format.get("stages", []) as Array).duplicate(true)}
