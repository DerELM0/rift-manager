extends Node
## Autoload "Database": liest beim Start die Standarddaten aus data/default/
## (teams.csv und players.csv) und stellt Teams und Spieler bereit.
##
## Probleme in den Daten werden mit push_warning gemeldet (im Godot-Debugger
## unter "Fehler"/"Errors"). Fehlerhafte Zeilen werden übersprungen, das Spiel läuft weiter.

const TEAMS_PATH: String = "res://data/default/teams.csv"
const PLAYERS_PATH: String = "res://data/default/players.csv"
const TRAITS_PATH: String = "res://data/default/traits.csv"
const TRAIT_COLUMNS: Array[String] = ["name", "art", "effekte", "tooltip"]
const LEAGUES_PATH: String = "res://data/default/leagues.csv"
const LEAGUE_COLUMNS: Array[String] = [
	"id", "name", "region", "tier", "teams", "teams_einstellung",
	"format_split1", "format_split2", "format_split3", "first_stand", "msi", "worlds",
	"tier1_modell", "gastplaetze", "parent",
]
const TIER1_MODELS: Array[String] = ["franchise", "gast"]
## Daten des Rookie-Generators und der Offseason (siehe PlayerGenerator).
const GENERATOR_PATH: String = "res://data/default/generator.csv"
const AGING_PATH: String = "res://data/default/aging.csv"
const REGIONS_PATH: String = "res://data/default/regions.csv"
const NAMES_PATH: String = "res://data/default/names.csv"
const ROOKIE_TRAITS_PATH: String = "res://data/default/rookie_traits.csv"
## Daten für Verträge und Markt (siehe MarketRules).
const MARKET_PATH: String = "res://data/default/market.csv"
const BOARDS_PATH: String = "res://data/default/boards.csv"
const PRIZE_MONEY_PATH: String = "res://data/default/prize_money.csv"
const SALARY_RULES_PATH: String = "res://data/default/salary_rules.csv"
## Moral v1: Zufriedenheit, Stimmung, Wechselwunsch (siehe MoraleRules).
const MORALE_PATH: String = "res://data/default/morale.csv"
## GM-Modus (GM0): Spiel-Einstellungen mit Standard und Tooltip (siehe GmRules).
const GM_SETTINGS_PATH: String = "res://data/default/gm_settings.csv"
const TRAINING_PATH: String = "res://data/default/training.csv"
## GM-Modus (GM1): Saisonziele des Vorstands (siehe GmRules.season_goals).
const BOARD_GOALS_PATH: String = "res://data/default/board_goals.csv"
## Welt-Einstellungen für die Einstellungs-Seite (GM1): Werte stehen in GameSettings.
const WORLD_SETTINGS_PATH: String = "res://data/default/world_settings.csv"

const TEAM_COLUMNS: Array[String] = [
	"short", "name", "league", "tier", "team_language", "chem",
	"coach_name", "coach_dra", "coach_dev", "coach_mot", "coach_tac", "coach_man",
]
const PLAYER_COLUMNS: Array[String] = [
	"team_short", "name", "nickname", "role", "age", "gender", "language", "english",
	"mechanics", "laning", "macro", "teamwork", "mental", "charisma", "potential", "ovr", "traits",
]

## Geldfaktor (GM0, Entscheidung 19.12.2026): Alle Geldwerte der Daten werden beim Laden
## damit multipliziert (geld_faktor in market.csv, 3,3 = echte Größenordnung). Die CSV-Werte
## bleiben die Grundwerte. Welche Werte Geld sind, steht in diesen Listen; neue Geldwerte
## hier eintragen. Prüfung: debug_database.gd, „Welt gleich bis auf Geld × Faktor“.
const MONEY_MARKET_KEYS: Array[String] = ["wert_basis", "gehalt_runden", "budget_runden", "start_budget_standard",
	"preisgeld_referenz_sponsor", "coach_kosten_basis", "geldnot_kontostand"]
const MONEY_SALARY_COLUMNS: Array[String] = ["schwelle", "untergrenze", "mindestgehalt"]
const MONEY_LEAGUE_COLUMNS: Array[String] = ["start_budget", "sponsor_basis"]
## Geldfaktor aus market.csv (1, wenn der Schlüssel fehlt).
var money_factor: float = 1.0
## Nur für Prüfungen: erzwungener Geldfaktor (< 0 = aus market.csv), siehe set_money_factor.
var _money_factor_override: float = -1.0

var _teams: Array[Team] = []
var _teams_by_short: Dictionary[String, Team] = {}
var _league_defs: Array[League] = []
var _league_defs_by_id: Dictionary = {}
var _player_count: int = 0
## Teamfarben aus der optionalen Spalte farbe (Kürzel -> Color). Nur für die Oberfläche.
var _team_colors: Dictionary[String, Color] = {}

## Erlaubte Abweichung zwischen berechnetem Overall und CSV-Spalte ovr.
## Die CSV speichert ovr auf 1 Nachkommastelle gerundet, deshalb liegen Werte
## wie 70.15 -> "70.1" genau 0.05 daneben. Das kleine Extra (1e-6) fängt den
## Rechenrest von Kommazahlen ab, damit diese Fälle nicht als Abweichung zählen.
const OVR_TOLERANCE: float = 0.05 + 1e-6
## Zähler für den OVR-Check beim Laden.
var _ovr_checked: int = 0
var _ovr_matching: int = 0


func _ready() -> void:
	load_traits(TRAITS_PATH)
	load_generator()
	load_market()
	load_salary_rules()
	load_morale()
	load_gm_settings()
	load_training()
	load_board_goals()
	load_championship_points()
	load_world_settings()
	load_leagues(LEAGUES_PATH)
	load_from_files(TEAMS_PATH, PLAYERS_PATH)
	check_team_leagues()
	print("Einstellungen: %s" % GameSettings.current().describe())


## Nur für Prüfungen: lädt Markt, Gehaltsregeln und Ligen mit einem anderen Geldfaktor neu
## (factor < 0 = wieder aus market.csv). Laufende Welten behalten ihre Werte.
func set_money_factor(factor: float) -> void:
	_money_factor_override = factor
	load_market()
	load_salary_rules()
	load_leagues(LEAGUES_PATH)


## Geldbetrag aus den Daten mit dem Geldfaktor (gerundet auf ganze €).
func money(value: float) -> int:
	return roundi(value * money_factor)


# --- Abfragen ---------------------------------------------------------------

## Alle geladenen Teams in der Reihenfolge der CSV.
func get_all_teams() -> Array[Team]:
	return _teams.duplicate()


## Liga aus leagues.csv nach id (z. B. "LCK"), oder null.
func get_league_def(id: String) -> League:
	return _league_defs_by_id.get(id, null)


## Alle Ligen aus leagues.csv in der Reihenfolge der CSV.
func get_all_league_defs() -> Array[League]:
	return _league_defs.duplicate()


## Team nach Kürzel (z. B. "C7"), oder null, wenn es das Kürzel nicht gibt.
func get_team(short: String) -> Team:
	return _teams_by_short.get(short, null)


## Alle Teams einer Liga (z. B. "LCK").
func get_teams_in_league(league: String) -> Array[Team]:
	var result: Array[Team] = []
	for team: Team in _teams:
		if team.league == league:
			result.append(team)
	return result


## Alle Ligennamen, sortiert nach Tier und dann alphabetisch.
func get_leagues() -> Array[String]:
	var tier_of: Dictionary[String, int] = {}
	for team: Team in _teams:
		if not tier_of.has(team.league):
			tier_of[team.league] = team.tier
	var leagues: Array[String] = []
	leagues.assign(tier_of.keys())
	leagues.sort_custom(func(a: String, b: String) -> bool:
		if tier_of[a] != tier_of[b]:
			return tier_of[a] < tier_of[b]
		return a < b)
	return leagues


func get_team_count() -> int:
	return _teams.size()


## Anzahl der Spieler, die einem Team zugeordnet wurden.
func get_player_count() -> int:
	return _player_count


# --- Laden ------------------------------------------------------------------

## Lädt die Ligen aus leagues.csv und prüft sie (Tier, Formate, Tier-1-Modell, parent).
## Ob die Teams dazu passen, prüft check_team_leagues() nach dem Laden der Teams.
func load_leagues(path: String) -> void:
	_league_defs.clear()
	_league_defs_by_id.clear()
	var known_presets: PackedStringArray = Season.preset_ids()
	for format_id: String in LeagueFormats.PRESETS:
		known_presets.append(format_id)
	for row: Dictionary in _read_csv(path, LEAGUE_COLUMNS):
		var id: String = row.get("id", "")
		if id.is_empty():
			push_warning("Database: Liga ohne id in %s, übersprungen." % path)
			continue
		if _league_defs_by_id.has(id):
			push_warning("Database: Liga '%s' ist doppelt, zweiter Eintrag übersprungen." % id)
			continue
		var league := League.new()
		league.id = id
		league.name = row.get("name", id)
		league.region = row.get("region", "")
		league.tier = _to_int(row, "tier", id, 1)
		league.team_count = _to_int(row, "teams", id)
		league.team_count_setting = _optional_int(row, "teams_einstellung", id)
		for short: String in str(row.get("teams_nur_einstellung", "")).split(";", false):
			league.setting_only_teams.append(short.strip_edges())
		for split: int in range(1, 4):
			league.formats.append(row.get("format_split%d" % split, ""))
		league.slots_first_stand = _to_int(row, "first_stand", id)
		league.slots_msi = _to_int(row, "msi", id)
		league.slots_worlds = _to_int(row, "worlds", id)
		league.tier1_model = row.get("tier1_modell", "")
		league.guest_slots = _optional_int(row, "gastplaetze", id)
		league.parent = row.get("parent", "")
		league.start_budget = money(_optional_int(row, "start_budget", id))
		league.sponsor_basis = money(_optional_int(row, "sponsor_basis", id))
		if not str(row.get("import_max", "")).is_empty():
			league.import_max = _to_int(row, "import_max", id, 2)
		if league.tier == 1 and league.start_budget <= 0:
			push_warning("Database: Liga %s hat kein start_budget, Teams starten ohne Budget." % id)

		if league.tier < 1 or league.tier > 3:
			push_warning("Database: Liga %s hat Tier %d (erlaubt 1 bis 3)." % [id, league.tier])
		if league.team_count <= 0:
			push_warning("Database: Liga %s hat keine gültige Teamzahl (Spalte teams)." % id)
		for split: int in range(1, 4):
			var format: String = league.format_for_split(split)
			if format.is_empty():
				push_warning("Database: Liga %s hat kein Format für Split %d." % [id, split])
			elif league.is_planned(split):
				if format.length() <= League.PLANNED_PREFIX.length():
					push_warning("Database: Liga %s, Split %d: Platzhalter ohne Namen ('%s')." % [id, split, format])
			elif not known_presets.has(format):
				push_warning("Database: Liga %s, Split %d: unbekanntes Format '%s' (bekannt: %s; noch fehlende als geplant:name)."
						% [id, split, format, ", ".join(known_presets)])
		if league.tier == 1 and not TIER1_MODELS.has(league.tier1_model):
			push_warning("Database: Liga %s: tier1_modell '%s' unbekannt (erlaubt: %s)."
					% [id, league.tier1_model, ", ".join(PackedStringArray(TIER1_MODELS))])
		if league.tier > 1 and not league.tier1_model.is_empty():
			push_warning("Database: Liga %s ist nicht Tier 1, tier1_modell sollte leer sein." % id)
		if league.tier1_model == "gast" and league.guest_slots <= 0:
			push_warning("Database: Liga %s hat Gastplätze (tier1_modell gast), aber gastplaetze ist 0." % id)
		if league.tier1_model != "gast" and league.guest_slots > 0:
			push_warning("Database: Liga %s hat gastplaetze, ist aber nicht tier1_modell gast." % id)
		_league_defs.append(league)
		_league_defs_by_id[id] = league

	for league: League in _league_defs:
		if not league.parent.is_empty() and not _league_defs_by_id.has(league.parent):
			push_warning("Database: Liga %s: parent '%s' gibt es nicht." % [league.id, league.parent])
	print("Database: %d Ligen geladen." % _league_defs.size())


## Prüft, ob teams.csv und leagues.csv zusammenpassen: Liga bekannt, Tier gleich,
## Teamzahl stimmt (Standard oder mit Einstellung, z. B. LPL mit 16 Teams).
func check_team_leagues() -> void:
	var counts: Dictionary = {}
	for team: Team in _teams:
		var league: League = get_league_def(team.league)
		if league == null:
			push_warning("Database: Team %s spielt in Liga '%s', die es in leagues.csv nicht gibt."
					% [team.short, team.league])
			continue
		counts[league.id] = int(counts.get(league.id, 0)) + 1
		if team.tier != league.tier:
			push_warning("Database: Team %s hat Tier %d, seine Liga %s aber Tier %d."
					% [team.short, team.tier, league.id, league.tier])
	for league: League in _league_defs:
		var count: int = counts.get(league.id, 0)
		if count == league.team_count:
			continue
		if league.team_count_setting > 0 and count == league.team_count_setting:
			continue
		var expected: String = str(league.team_count)
		if league.team_count_setting > 0:
			expected += " (mit Einstellung %d)" % league.team_count_setting
		push_warning("Database: Liga %s hat %d Teams in teams.csv, erwartet %s." % [league.id, count, expected])
	for league: League in _league_defs:
		if league.setting_only_teams.is_empty():
			continue
		if league.setting_only_teams.size() != league.team_count_setting - league.team_count:
			push_warning("Database: Liga %s: teams_nur_einstellung nennt %d Teams, erwartet %d (teams_einstellung − teams)."
					% [league.id, league.setting_only_teams.size(), league.team_count_setting - league.team_count])
		for short: String in league.setting_only_teams:
			var team: Team = get_team(short)
			if team == null or team.league != league.id:
				push_warning("Database: Liga %s: teams_nur_einstellung nennt %s, das nicht in dieser Liga spielt." % [league.id, short])

## Lädt die Traits aus traits.csv, prüft die Effekt-Bausteine und gibt sie an
## TraitRules weiter. Muss vor den Spielern geladen werden.
func load_traits(path: String) -> void:
	var traits: Array[TraitDef] = []
	var seen: Dictionary = {}
	for row: Dictionary in _read_csv(path, TRAIT_COLUMNS):
		var trait_name: String = row.get("name", "")
		if trait_name.is_empty():
			push_warning("Database: Trait ohne Namen in %s, übersprungen." % path)
			continue
		if seen.has(trait_name):
			push_warning("Database: Trait '%s' ist doppelt, zweiter Eintrag übersprungen." % trait_name)
			continue
		seen[trait_name] = true
		var t := TraitDef.new()
		t.name = trait_name
		t.art = row.get("art", "")
		if not TraitRules.is_valid_art(t.art):
			push_warning("Database: Trait '%s' hat unbekannte Art '%s' (erlaubt: %s)."
					% [trait_name, t.art, ", ".join(PackedStringArray(TraitRules.ARTS))])
		t.tooltip = row.get("tooltip", "")
		var errors: PackedStringArray = []
		t.effects = TraitRules.parse_effects(row.get("effekte", ""), trait_name, errors)
		for error: String in errors:
			push_warning("Database: Trait %s" % error)
		traits.append(t)
	TraitRules.register(traits)
	print("Database: %d Traits geladen." % traits.size())


## Lädt die Daten für Offseason und Rookie-Generator und gibt sie an PlayerGenerator.
## Muss nach den Traits geladen werden (Start-Traits werden gegen traits.csv geprüft).
func load_generator() -> void:
	var params: Dictionary = {}
	for row: Dictionary in _read_csv(GENERATOR_PATH, ["schluessel", "wert"]):
		var key: String = row.get("schluessel", "")
		if key.is_empty():
			continue
		params[key] = _to_float(row, "wert", "generator.csv " + key)

	var aging: Array[Dictionary] = []
	var aging_columns: Array[String] = ["alter_von", "alter_bis", "mec_min", "mec_max", "lan_min", "lan_max",
		"reife_min", "reife_max"]
	for row: Dictionary in _read_csv(AGING_PATH, aging_columns):
		var context: String = "aging.csv %s-%s" % [row.get("alter_von", "?"), row.get("alter_bis", "?")]
		aging.append({"von": _to_int(row, "alter_von", context), "bis": _to_int(row, "alter_bis", context),
			"mec_min": _to_float(row, "mec_min", context), "mec_max": _to_float(row, "mec_max", context),
			"lan_min": _to_float(row, "lan_min", context), "lan_max": _to_float(row, "lan_max", context),
			"reife_min": _to_float(row, "reife_min", context), "reife_max": _to_float(row, "reife_max", context)})

	var regions: Dictionary = {}
	var market_factors: Dictionary = {}
	for row: Dictionary in _read_csv(REGIONS_PATH, ["region", "sprachen", "englisch_min", "englisch_max",
			"englisch_anteil", "englisch_rest_min", "englisch_rest_max"]):
		var region: String = row.get("region", "")
		var languages: Array = []
		for part: String in str(row.get("sprachen", "")).split(";", false):
			var pieces: PackedStringArray = part.split(":")
			var weight: float = pieces[1].to_float() if pieces.size() > 1 and pieces[1].is_valid_float() else 1.0
			languages.append([pieces[0].strip_edges(), weight])
		if languages.is_empty():
			push_warning("Database: regions.csv, Region %s hat keine Sprachen." % region)
			languages.append(["en", 1.0])
		regions[region] = {"sprachen": languages,
			"en_min": _to_float(row, "englisch_min", region), "en_max": _to_float(row, "englisch_max", region),
			"en_anteil": _to_float(row, "englisch_anteil", region),
			"rest_min": _to_float(row, "englisch_rest_min", region), "rest_max": _to_float(row, "englisch_rest_max", region),
			# Rookie-Stärke und Rookie-Grenzen je Region (V8a, 12.12.2026); fehlen die Spalten: 0 bzw. keine Grenze
			"rookie_ovr_delta": _optional_float(row, "rookie_ovr_delta", 0.0),
			"rookie_pot_delta": _optional_float(row, "rookie_pot_delta", 0.0),
			# Regionale Entwicklung (01.01.2027): Zuschlag auf das Potential der Startspieler und
			# Faktor auf die Trainingsentwicklung; fehlen die Spalten: 0 bzw. 1 (ohne Wirkung)
			"start_pot_delta": _optional_float(row, "start_pot_delta", 0.0),
			"entwicklung": _optional_float(row, "entwicklung", 1.0),
			"rookie_min": _optional_float(row, "rookie_min", -1.0), "rookie_max": _optional_float(row, "rookie_max", -1.0)}
		# Marktfaktor (V9d, 13.12.2026): Forderung und Buyout × Faktor; fehlt die Spalte: 1
		market_factors[region] = _optional_float(row, "marktfaktor", 1.0)

	var names: Dictionary = {}
	for row: Dictionary in _read_csv(NAMES_PATH, ["sprache", "art", "geschlecht", "wert"]):
		var key: String = "%s|%s|%s" % [row.get("sprache", ""), row.get("art", ""), row.get("geschlecht", "")]
		if not names.has(key):
			names[key] = PackedStringArray()
		var list: PackedStringArray = names[key]
		list.append(row.get("wert", ""))
		names[key] = list

	var trait_rules: Array[Dictionary] = []
	for row: Dictionary in _read_csv(ROOKIE_TRAITS_PATH, ["trait", "gewicht", "chance", "bedingung"]):
		var trait_name: String = row.get("trait", "")
		if TraitRules.get_trait(trait_name) == null:
			push_warning("Database: rookie_traits.csv nennt unbekannten Trait '%s', übersprungen." % trait_name)
			continue
		var conditions: Array = []
		for part: String in str(row.get("bedingung", "")).split(";", false):
			part = part.strip_edges()
			if part.begins_with("rolle="):
				conditions.append({"art": "rolle", "rollen": Array(part.substr(6).split("/", false))})
			else:
				var op: String = ">=" if part.contains(">=") else ("<=" if part.contains("<=") else "")
				var pieces: PackedStringArray = part.split(op) if not op.is_empty() else PackedStringArray()
				if pieces.size() != 2 or not pieces[1].is_valid_float():
					push_warning("Database: rookie_traits.csv, %s: Bedingung '%s' nicht verstanden." % [trait_name, part])
					continue
				conditions.append({"art": "wert", "wert": pieces[0].strip_edges(), "op": op, "zahl": pieces[1].to_float()})
		trait_rules.append({"trait": trait_name, "gewicht": _to_float(row, "gewicht", trait_name),
			"chance": _to_float(row, "chance", trait_name), "bedingungen": conditions})

	PlayerGenerator.register(params, aging, regions, names, trait_rules)
	MarketRules.set_region_factors(market_factors)
	print("Database: Generator geladen (%d Parameter, %d Altersstufen, %d Regionen, %d Namenslisten, %d Start-Traits)."
			% [params.size(), aging.size(), regions.size(), names.size(), trait_rules.size()])


## Lädt market.csv, boards.csv und prize_money.csv und gibt sie an MarketRules.
## Gehaltsregeln je Region (Schritt V9): Mindestgehalt, Cap, Luxussteuer, Star-Rabatt,
## Einzel-Obergrenze. Fehlt die Datei, gibt es keine Regeln (wie vor V9).
func load_salary_rules() -> void:
	var rules: Dictionary = {}
	for row: Dictionary in _read_csv(SALARY_RULES_PATH, ["region", "cap_typ", "schwelle", "untergrenze", "top_n",
			"steuer_stufen", "toleranz", "mindestgehalt", "star_rabatt", "star_rabatt_max", "star_kriterium",
			"einzel_obergrenze_je_stufe"]):
		var region: String = row.get("region", "")
		if region.is_empty():
			continue
		var context: String = "salary_rules.csv " + region
		var star_points: int = 0
		var star_years: int = 3
		var crit: PackedStringArray = str(row.get("star_kriterium", "")).split(":")
		if crit.size() == 3 and crit[0] == "titelpunkte":
			star_points = crit[1].to_int()
			star_years = crit[2].to_int()
		var shares: Dictionary = {}
		for part: String in str(row.get("einzel_obergrenze_je_stufe", "")).split(";", false):
			var bits: PackedStringArray = part.split(":")
			if bits.size() == 2:
				shares[bits[0].strip_edges()] = bits[1].to_float()
		rules[region] = {"cap_typ": row.get("cap_typ", "keiner"), "schwelle": money(_to_int(row, "schwelle", context)),
			"untergrenze": money(_to_int(row, "untergrenze", context)), "top_n": _to_int(row, "top_n", context, 5),
			"stufen": SalaryRules.parse_stages(str(row.get("steuer_stufen", ""))),
			"toleranz": _to_float(row, "toleranz", context), "mindestgehalt": money(_to_int(row, "mindestgehalt", context)),
			"star_rabatt": _to_float(row, "star_rabatt", context), "star_rabatt_max": _to_int(row, "star_rabatt_max", context),
			"star_punkte": star_points, "star_jahre": star_years, "einzel": shares, "quelle": row.get("quelle", "")}
	SalaryRules.register(rules)
	print("Database: Gehaltsregeln geladen (%d Regionen)." % rules.size())


## Moral v1 (V9d): Schlüssel/Wert aus morale.csv.
func load_morale() -> void:
	var params: Dictionary = {}
	for row: Dictionary in _read_csv(MORALE_PATH, ["schluessel", "wert"]):
		var key: String = row.get("schluessel", "")
		if not key.is_empty():
			params[key] = _to_float(row, "wert", "morale.csv " + key)
	MoraleRules.register(params)
	print("Database: Moral geladen (%d Parameter)." % params.size())


## Wochenfokus im Training (GM2): je Zeile ein Fokus mit Faktoren für Chemistry und die fünf
## Leistungswerte und der Erholung (siehe TrainingRules).
func load_training() -> void:
	var defs: Array[Dictionary] = []
	for row: Dictionary in _read_csv(TRAINING_PATH, ["id", "name", "chemie", "mec", "lan", "mac", "tea", "men", "erholung"]):
		var id: String = row.get("id", "")
		if id.is_empty():
			continue
		var context: String = "training.csv " + id
		var factors: Array[float] = []
		for key: String in ["mec", "lan", "mac", "tea", "men"]:
			factors.append(_to_float(row, key, context))
		defs.append({"id": id, "name": row.get("name", id), "chemie": _to_float(row, "chemie", context),
			"werte": factors, "erholung": _to_float(row, "erholung", context), "beschreibung": row.get("beschreibung", "")})
	TrainingRules.register(defs)
	if TrainingRules.definition(TrainingRules.NEUTRAL).is_empty():
		push_warning("Database: training.csv: Der neutrale Fokus '%s' fehlt." % TrainingRules.NEUTRAL)
	print("Database: Wochenfokus geladen (%d)." % defs.size())


## Spiel-Einstellungen des GM-Modus (GM0): eine Zeile je Einstellung. art "schalter"
## (standard 1/0) oder "auswahl" (werte mit ; getrennt; sind alle Werte Zahlen, ist der
## Wert eine Zahl). aenderbar "start" oder "laufend".
func load_gm_settings() -> void:
	var defs: Array[Dictionary] = []
	for row: Dictionary in _read_csv(GM_SETTINGS_PATH, ["schluessel", "art", "standard", "werte", "aenderbar", "name", "tooltip"]):
		var key: String = row.get("schluessel", "")
		if key.is_empty():
			continue
		var art: String = row.get("art", "")
		var werte: PackedStringArray = str(row.get("werte", "")).split(";", false)
		var standard: Variant = str(row.get("standard", ""))
		if art == "info":
			standard = ""
		elif art == "schalter":
			standard = standard == "1"
		elif art == "auswahl":
			var numeric: bool = not werte.is_empty()
			for w: String in werte:
				numeric = numeric and w.is_valid_int()
			if numeric:
				standard = int(standard)
			if not werte.has(str(row.get("standard", ""))):
				push_warning("Database: gm_settings.csv %s: Standard '%s' ist keiner der Werte %s." % [key, row.get("standard", ""), ", ".join(werte)])
		else:
			push_warning("Database: gm_settings.csv %s: unbekannte Art '%s' (erlaubt: schalter, auswahl, info)." % [key, art])
			continue
		var aenderbar: String = row.get("aenderbar", "")
		if aenderbar != "start" and aenderbar != "laufend":
			push_warning("Database: gm_settings.csv %s: aenderbar '%s' (erlaubt: start, laufend)." % [key, aenderbar])
		var gruppe: String = row.get("gruppe", "")
		if not GmRules.GRUPPEN.has(gruppe):
			push_warning("Database: gm_settings.csv %s: unbekannte Gruppe '%s'." % [key, gruppe])
		defs.append({"schluessel": key, "art": art, "standard": standard, "werte": werte, "aenderbar": aenderbar,
			"name": row.get("name", key), "tooltip": row.get("tooltip", ""), "gruppe": gruppe,
			"werte_namen": str(row.get("werte_namen", "")).split(";", false),
			"kommt_spaeter": row.get("kommt_spaeter", ""), "ort": "gm"})
	GmRules.register(defs)
	print("Database: GM-Einstellungen geladen (%d)." % defs.size())


## Welt-Einstellungen (GameSettings) mit Gruppe, Tooltip und „kommt später“ für die
## Einstellungs-Seite. Der Standard steht in GameSettings (game_settings.tres).
func load_world_settings() -> void:
	var defs: Array[Dictionary] = []
	var defaults: GameSettings = GameSettings.defaults()
	for row: Dictionary in _read_csv(WORLD_SETTINGS_PATH, ["schluessel", "art", "werte", "werte_namen", "aenderbar",
			"gruppe", "kommt_spaeter", "name", "tooltip"]):
		var key: String = row.get("schluessel", "")
		if key != "seed" and not key in defaults:
			push_warning("Database: world_settings.csv: '%s' gibt es in GameSettings nicht." % key)
			continue
		defs.append({"schluessel": key, "art": row.get("art", ""), "werte": str(row.get("werte", "")).split(";", false),
			"werte_namen": str(row.get("werte_namen", "")).split(";", false), "aenderbar": row.get("aenderbar", ""),
			"gruppe": row.get("gruppe", ""), "kommt_spaeter": row.get("kommt_spaeter", ""), "name": row.get("name", key),
			"tooltip": row.get("tooltip", ""), "ort": "welt",
			"standard": defaults.get(key) if key != "seed" else ""})
	GmRules.register_world(defs)


## Championship Points (LPL, LCP) aus championship_points.csv (siehe ChampionshipPoints).
func load_championship_points() -> void:
	var rules: Dictionary = {}
	var count: int = 0
	for row: Dictionary in _read_csv("res://data/default/championship_points.csv", ["liga", "split", "art", "schluessel", "punkte"]):
		var liga: String = row.get("liga", "")
		var split: int = int(str(row.get("split", "0")))
		var art: String = row.get("art", "")
		var key: String = str(row.get("schluessel", ""))
		var points: float = float(str(row.get("punkte", "0")))
		if liga.is_empty() or split < 1 or split > 3:
			push_warning("Database: championship_points.csv: Zeile ohne gültige Liga oder Split (%s)." % str(row))
			continue
		if not rules.has(liga):
			rules[liga] = {}
		if not (rules[liga] as Dictionary).has(split):
			rules[liga][split] = {}
		var r: Dictionary = rules[liga][split]
		match art:
			"platz", "tabelle":
				if not r.has(art):
					r[art] = {}
				r[art][int(key)] = int(points)
			"swiss":
				if not r.has(art):
					r[art] = {}
				r[art][key] = int(points)
			"maps":
				r["maps"] = points
			"minimum":
				r["minimum"] = int(points)
			_:
				push_warning("Database: championship_points.csv: unbekannte Art '%s' (erlaubt: platz, tabelle, maps, swiss, minimum)." % art)
				continue
		count += 1
	ChampionshipPoints.register(rules)
	print("Database: Championship Points geladen (%d Zeilen, Ligen %s)." % [count, ", ".join(PackedStringArray(rules.keys()))])


func load_board_goals() -> void:
	var defs: Array[Dictionary] = []
	for row: Dictionary in _read_csv(BOARD_GOALS_PATH, ["id", "art", "rang_bis", "profil", "erwartung", "titel", "text"]):
		var art: String = row.get("art", "")
		if not ["liga", "immer", "profil"].has(art):
			push_warning("Database: board_goals.csv %s: unbekannte Art '%s' (erlaubt: liga, immer, profil)." % [row.get("id", ""), art])
			continue
		if art == "profil" and not MarketRules.board_ids().has(str(row.get("profil", ""))):
			push_warning("Database: board_goals.csv %s: unbekanntes Vorstandsprofil '%s'." % [row.get("id", ""), row.get("profil", "")])
		defs.append({"id": row.get("id", ""), "art": art, "rang_bis": int(str(row.get("rang_bis", "0"))),
			"profil": row.get("profil", ""), "erwartung": row.get("erwartung", ""), "titel": row.get("titel", ""),
			"text": row.get("text", "")})
	GmRules.register_goals(defs)


func load_market() -> void:
	var params: Dictionary = {}
	for row: Dictionary in _read_csv(MARKET_PATH, ["schluessel", "wert"]):
		var key: String = row.get("schluessel", "")
		if not key.is_empty():
			params[key] = _to_float(row, "wert", "market.csv " + key)
	money_factor = _money_factor_override if _money_factor_override > 0.0 else float(params.get("geld_faktor", 1.0))
	params["geld_faktor"] = money_factor  # Spielstände lesen ihn über MarketRules (Umrechnung beim Laden)
	for key: String in MONEY_MARKET_KEYS:
		if params.has(key):
			params[key] = float(params[key]) * money_factor
	var boards: Array[Dictionary] = []
	var board_columns: Array[String] = ["id", "name", "gewicht", "bonus_hohe_rep", "bonus_kleines_budget",
		"bonus_einheitliche_sprache", "ovr_ziel_zuschlag", "unter_buyout_annahme", "ruecklage_faktor", "angebot_faktor",
		"wert_ovr", "wert_leistung", "wert_rep", "wert_zukunft", "preis_gewicht",
		"bieter_max", "upgrade_schwelle", "talent_bonus", "talent_platz", "ueber_rahmen_anteil", "ablose_gebot", "ambition", "cap_ueberschreitung"]
	for row: Dictionary in _read_csv(BOARDS_PATH, board_columns):
		var id: String = row.get("id", "")
		if id.is_empty():
			continue
		var board: Dictionary = {"id": id, "name": row.get("name", id)}
		for column: String in board_columns.slice(2):
			board[column] = _to_float(row, column, "boards.csv " + id)
		boards.append(board)
	var prizes: Array[Dictionary] = []
	for row: Dictionary in _read_csv(PRIZE_MONEY_PATH, ["wettbewerb", "platz_von", "platz_bis", "betrag"]):
		var context: String = "prize_money.csv %s" % row.get("wettbewerb", "?")
		prizes.append({"wettbewerb": row.get("wettbewerb", ""), "von": _to_int(row, "platz_von", context),
			"bis": _to_int(row, "platz_bis", context), "betrag": money(_to_int(row, "betrag", context))})
	MarketRules.register(params, boards, prizes)
	print("Database: Markt geladen (%d Parameter, %d Vorstandsprofile, %d Preisgeld-Zeilen, Geldfaktor %s)." % [
		params.size(), boards.size(), prizes.size(), str(money_factor)])


## Meldet Traits eines Spielers, die es in traits.csv nicht gibt (sie wirken nicht).
func _check_player_traits(player: Player) -> void:
	for trait_name: String in player.traits:
		if TraitRules.get_trait(trait_name) == null:
			push_warning("Database: Spieler %s (%s) hat unbekannten Trait '%s', der Trait wirkt nicht."
					% [player.display_name(), player.team_short, trait_name])


## Lädt die Datenbank neu aus zwei CSV-Dateien. Vorherige Daten werden verworfen.
## Die Traits (load_traits) sollten vorher geladen sein.
func load_from_files(teams_path: String, players_path: String) -> void:
	_teams.clear()
	_teams_by_short.clear()
	_team_colors.clear()
	_player_count = 0
	_ovr_checked = 0
	_ovr_matching = 0

	for row: Dictionary in _read_csv(teams_path, TEAM_COLUMNS):
		var team: Team = _team_from_row(row)
		if team != null:
			_teams.append(team)
			_teams_by_short[team.short] = team
			_read_team_color(team.short, str(row.get("farbe", "")).strip_edges())

	for row: Dictionary in _read_csv(players_path, PLAYER_COLUMNS):
		var player: Player = _player_from_row(row)
		if player == null:
			continue
		var team: Team = get_team(player.team_short)
		if team == null:
			push_warning("Database: Spieler '%s' gehört zu unbekanntem Team '%s', übersprungen."
					% [player.display_name(), player.team_short])
			continue
		team.players.append(player)
		_player_count += 1
		_check_player_traits(player)

	for team: Team in _teams:
		team.players.sort_custom(func(a: Player, b: Player) -> bool:
			return RiftSim.ROLES.find(a.role) < RiftSim.ROLES.find(b.role))
		_check_roster(team)

	print("Database: %d Teams, %d Spieler geladen." % [_teams.size(), _player_count])
	print("OVR-Check: %d/%d stimmen überein" % [_ovr_matching, _ovr_checked])


func _team_from_row(row: Dictionary) -> Team:
	var short: String = row.get("short", "")
	if short.is_empty():
		push_warning("Database: Team ohne Kürzel (Spalte short), übersprungen.")
		return null
	if _teams_by_short.has(short):
		push_warning("Database: Team-Kürzel '%s' ist doppelt, zweiter Eintrag übersprungen." % short)
		return null

	var team := Team.new()
	team.short = short
	team.name = row.get("name", short)
	team.league = row.get("league", "")
	team.tier = _to_int(row, "tier", short, 1)
	team.language = row.get("team_language", "en")
	team.chemistry = _to_float(row, "chem", short)

	var coach_name: String = row.get("coach_name", "")
	if not coach_name.is_empty():
		var coach := Coach.new()
		coach.name = coach_name
		coach.drafting = _to_int(row, "coach_dra", short)
		coach.development = _to_int(row, "coach_dev", short)
		coach.motivation = _to_int(row, "coach_mot", short)
		coach.tactics = _to_int(row, "coach_tac", short)
		coach.management = _to_int(row, "coach_man", short)
		team.coach = coach
	# Optionale Spalten (fehlen sie, erzeugt die Welt die Werte, siehe MarketRules)
	team.budget = _optional_number(row, "budget", short)
	team.reputation = _optional_number(row, "reputation", short)
	team.board = str(row.get("vorstand", "")).strip_edges()
	if not team.board.is_empty() and not MarketRules.board_ids().has(team.board):
		push_warning("Database: Team %s hat unbekanntes Vorstandsprofil '%s' (erlaubt: %s), wird erzeugt."
				% [short, team.board, ", ".join(MarketRules.board_ids())])
		team.board = ""
	return team


## Liest die Teamfarbe (Hex wie #C8102E). Leer = keine Farbe, die Oberfläche erzeugt
## dann eine aus dem Teamnamen (UiPalette.team_color).
func _read_team_color(short: String, raw: String) -> void:
	if raw.is_empty():
		return
	if not Color.html_is_valid(raw):
		push_warning("Database: Team %s hat keine gültige Farbe '%s' (Spalte farbe, z. B. #C8102E), wird erzeugt."
				% [short, raw])
		return
	_team_colors[short] = Color.html(raw)


## true, wenn für das Team in teams.csv eine Farbe steht (Spalte farbe).
func has_team_color(short: String) -> bool:
	return _team_colors.has(short)


## Teamfarbe aus teams.csv; ohne Eintrag Schwarz (vorher has_team_color prüfen).
func get_team_color(short: String) -> Color:
	return _team_colors.get(short, Color.BLACK)


func _player_from_row(row: Dictionary) -> Player:
	var player := Player.new()
	player.team_short = row.get("team_short", "")
	player.real_name = row.get("name", "")
	player.nickname = row.get("nickname", "")
	var label: String = "%s (%s)" % [player.display_name(), player.team_short]

	player.role = row.get("role", "").to_upper()
	if not RiftSim.ROLES.has(player.role):
		push_warning("Database: Spieler %s hat unbekannte Rolle '%s', übersprungen. Erlaubt: %s"
				% [label, player.role, ", ".join(PackedStringArray(RiftSim.ROLES))])
		return null

	player.age = _to_int(row, "age", label)
	player.gender = row.get("gender", "")
	player.languages = _split_list(row.get("language", ""))
	player.english = _to_float(row, "english", label)
	player.mechanics = _to_float(row, "mechanics", label)
	player.laning = _to_float(row, "laning", label)
	player.macro = _to_float(row, "macro", label)
	player.teamwork = _to_float(row, "teamwork", label)
	player.mental = _to_float(row, "mental", label)
	player.charisma = _to_int(row, "charisma", label)
	player.potential = _to_int(row, "potential", label)
	player.traits = _split_list(row.get("traits", ""))
	# Optionale Spalten (fehlen sie, erzeugt die Welt die Werte, siehe MarketRules)
	player.reputation = _optional_number(row, "reputation", label)
	player.professionalism = _optional_number(row, "professionalism", label)
	var contract_end: int = _optional_number(row, "contract_end", label)
	if contract_end > 0:
		player.contract = Contract.make(player.team_short, _optional_number(row, "salary", label), 0,
				contract_end, _optional_number(row, "buyout", label))
	_check_overall(player, row, label)
	return player


## Vergleicht den berechneten Overall mit der CSV-Spalte ovr und zählt Treffer.
func _check_overall(player: Player, row: Dictionary, label: String) -> void:
	_ovr_checked += 1
	var csv_ovr: float = _to_float(row, "ovr", label)
	var calc_ovr: float = player.overall()
	if absf(calc_ovr - csv_ovr) > OVR_TOLERANCE:
		push_warning("Database: OVR von %s weicht ab: berechnet %.2f, CSV %.2f."
				% [label, calc_ovr, csv_ovr])
	else:
		_ovr_matching += 1


## Meldet, wenn ein Team nicht genau einen Spieler pro Rolle hat.
func _check_roster(team: Team) -> void:
	if team.players.size() != 5:
		push_warning("Database: Team %s hat %d statt 5 Spieler." % [team.short, team.players.size()])
	for role: String in RiftSim.ROLES:
		var count: int = 0
		for player: Player in team.players:
			if player.role == role:
				count += 1
		if count == 0:
			push_warning("Database: Team %s hat keinen Spieler auf %s." % [team.short, role])
		elif count > 1:
			push_warning("Database: Team %s hat %d Spieler auf %s." % [team.short, count, role])


# --- Hilfsfunktionen für Werte ----------------------------------------------

## Wie _to_int, aber eine leere oder fehlende Zelle ergibt −1 (Wert wird erzeugt).
func _optional_number(row: Dictionary, key: String, context: String) -> int:
	if str(row.get(key, "")).is_empty():
		return -1
	return _to_int(row, key, context, -1)


## Kommazahl aus einer optionalen Spalte: leer oder fehlend ergibt fallback.
func _optional_float(row: Dictionary, key: String, fallback: float) -> float:
	var raw: String = str(row.get(key, ""))
	return raw.to_float() if raw.is_valid_float() else fallback


## Wie _to_int, aber eine leere Zelle ist erlaubt und ergibt 0.
func _optional_int(row: Dictionary, key: String, context: String) -> int:
	if str(row.get(key, "")).is_empty():
		return 0
	return _to_int(row, key, context)


func _to_int(row: Dictionary, key: String, context: String, fallback: int = 0) -> int:
	var raw: String = row.get(key, "")
	if raw.is_valid_int():
		return raw.to_int()
	if raw.is_valid_float():
		return roundi(raw.to_float())
	push_warning("Database: %s: Wert '%s' in Spalte %s ist keine Zahl, nehme %d." % [context, raw, key, fallback])
	return fallback


func _to_float(row: Dictionary, key: String, context: String, fallback: float = 0.0) -> float:
	var raw: String = row.get(key, "")
	if raw.is_valid_float():
		return raw.to_float()
	push_warning("Database: %s: Wert '%s' in Spalte %s ist keine Zahl, nehme %s." % [context, raw, key, fallback])
	return fallback


## Teilt "Shotcaller;Mentor" in ["Shotcaller", "Mentor"]. Leere Einträge fallen weg.
func _split_list(raw: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for part: String in raw.split(";", false):
		var value: String = part.strip_edges()
		if not value.is_empty():
			result.append(value)
	return result


# --- CSV lesen --------------------------------------------------------------

## Liest eine CSV-Datei mit Kopfzeile. Jede Zeile wird ein Dictionary
## Spaltenname -> Text (Leerzeichen am Rand entfernt).
## Gibt bei Fehlern eine leere Liste zurück und meldet sie per push_warning.
func _read_csv(path: String, required_columns: Array[String]) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if not FileAccess.file_exists(path):
		push_warning("Database: Datei fehlt: %s" % path)
		return result
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Database: Datei %s kann nicht geöffnet werden (Fehler %d)." % [path, FileAccess.get_open_error()])
		return result

	var text: String = file.get_as_text()
	if text.begins_with(char(0xFEFF)):  # BOM am Dateianfang entfernen
		text = text.substr(1)

	var rows: Array[PackedStringArray] = parse_csv_text(text)
	if rows.is_empty():
		push_warning("Database: Datei %s ist leer." % path)
		return result

	var header: PackedStringArray = []
	for column: String in rows[0]:
		header.append(column.strip_edges().to_lower())
	for column: String in required_columns:
		if not header.has(column):
			push_warning("Database: In %s fehlt die Spalte '%s'." % [path, column])

	for i: int in range(1, rows.size()):
		var cells: PackedStringArray = rows[i]
		if cells.size() == 1 and cells[0].strip_edges().is_empty():
			continue  # Leerzeile
		if cells.size() != header.size():
			push_warning("Database: %s, Zeile %d hat %d statt %d Felder, übersprungen."
					% [path, i + 1, cells.size(), header.size()])
			continue
		var row: Dictionary = {}
		for c: int in header.size():
			row[header[c]] = cells[c].strip_edges()
		result.append(row)
	return result


## Zerlegt CSV-Text in Zeilen und Felder. Unterstützt Felder in Anführungszeichen
## (mit Komma, Zeilenumbruch oder "" darin) und Zeilenenden \n oder \r\n.
static func parse_csv_text(text: String) -> Array[PackedStringArray]:
	var rows: Array[PackedStringArray] = []
	var row: PackedStringArray = []
	var field: String = ""
	var in_quotes: bool = false
	var i: int = 0
	var n: int = text.length()
	while i < n:
		var c: String = text[i]
		if in_quotes:
			if c == "\"":
				if i + 1 < n and text[i + 1] == "\"":
					field += "\""
					i += 1
				else:
					in_quotes = false
			else:
				field += c
		elif c == "\"":
			in_quotes = true
		elif c == ",":
			row.append(field)
			field = ""
		elif c == "\n" or c == "\r":
			if c == "\r" and i + 1 < n and text[i + 1] == "\n":
				i += 1
			row.append(field)
			rows.append(row)
			row = PackedStringArray()
			field = ""
		else:
			field += c
		i += 1
	if not field.is_empty() or not row.is_empty():
		row.append(field)
		rows.append(row)
	return rows
