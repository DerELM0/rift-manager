class_name World
extends RefCounted
## Die Spielwelt: ein Kalender mit Wochen und Phasen, in dem alle Tier-1-Ligen
## parallel ihre Splits spielen. Reine Logik, kennt keine Szenen oder Nodes.
##
## Ablauf:
##   var world: World = World.create(Database.get_all_teams(),
##           Database.get_all_league_defs(), GameSettings.current(), 1)
##   world.advance_week()          # eine Woche in allen Ligen
##   world.advance_to_phase_end()  # bis die aktuelle Phase vorbei ist
##   world.advance_to_year_end()   # bis das Jahr vorbei ist
##
## Die Welt arbeitet auf Kopien der Teams und Spieler. Die Database bleibt
## unverändert. Von Split zu Split werden die Kopien weitergereicht: Werte
## (Training), Form und Chemistry tragen sich weiter.
##
## Reproduzierbar: Aus dem Welt-Seed wird für jede Liga, jeden Split und jedes
## Jahr ein fester Unter-Seed abgeleitet (sub_seed). Jede Liga hat damit ihren
## eigenen Zufall, die Reihenfolge der Ligen spielt keine Rolle. Ob man Woche für
## Woche oder am Stück spielt, ergibt exakt dieselbe Welt.

## Eine Phase ist zu Ende (nach der letzten Woche der Phase). ended_phase ist der
## Index in PHASES, ended_year das Jahr der Phase. Der Welt-Bildschirm macht hier
## den Autosave. Kommt auch bei advance_to_year_end() für jede Phase einzeln.
signal phase_ended(ended_phase: int, ended_year: int)

## Erstes Spieljahr.
const START_YEAR: int = 2026

## Phasen eines Spieljahres laut GDD (Jahresablauf). split > 0: In dieser Phase
## spielen die Ligen diesen Split. "tournament": In dieser Phase läuft dieses
## internationale Turnier (Id aus Tournament.PRESETS). "offseason": In der ersten
## Woche läuft die Offseason (Finanzen, Alterung, Rücktritte, Rookies, Vertragsende),
## in den Wochen 2–5 je eine Transferrunde, in Woche 6 schließt das Fenster
## (Notfallregel, Aufstellungen).
static var PHASES: Array[Dictionary] = _named_phases([
	{"id": "split1", "name": "Split 1", "weeks": 8, "split": 1},
	{"id": "opener", "name": "{opener}", "weeks": 1, "split": 0, "tournament": "opener"},
	{"id": "split2", "name": "Split 2", "weeks": 11, "split": 2},
	{"id": "mym", "name": "{mym}", "weeks": 2, "split": 0, "tournament": "mym"},
	{"id": "split3", "name": "Split 3", "weeks": 10, "split": 3},
	{"id": "worlds", "name": "{worlds}", "weeks": 5, "split": 0, "tournament": "worlds"},
	{"id": "offseason", "name": "Offseason", "weeks": 6, "split": 0, "offseason": true},
])

## Preset „Einheitlich“ aus dem GDD, je Split (Index 0 = Split 1): Split 1 einfache
## Runde im Bo1, Split 2 und 3 einfache Runde im Bo3, jeweils Top 6 in Bo5-Playoffs.
## Nutzt die vorhandenen Season-Presets single1 und single3.
const UNIFORM_FORMATS: Array[Dictionary] = [
	{"id": "single1", "name": "Einheitlich: einfache Runde", "bestOf": 1,
		"note": "Preset Einheitlich, Split 1: einfache Runde im Bo1, die Top 6 erreichen die Bo5-Playoffs."},
	{"id": "single3", "name": "Einheitlich: einfache Runde", "bestOf": 3,
		"note": "Preset Einheitlich, Split 2: einfache Runde im Bo3, die Top 6 erreichen die Bo5-Playoffs."},
	{"id": "single3", "name": "Einheitlich: einfache Runde", "bestOf": 3,
		"note": "Preset Einheitlich, Split 3: einfache Runde im Bo3, die Top 6 erreichen die Bo5-Playoffs."},
]

## Weniger Teams reichen nicht für die Top-6-Playoffs.
const MIN_TEAMS: int = 6
## Anzahl der Playoff-Runden (Viertelfinale, Halbfinale, Finale).
const PLAYOFF_ROUNDS: int = 3


## Ergebnis einer Liga in einem Split (Grundlage für die Historie).
class SplitRecord extends RefCounted:
	var year: int = 0
	## 1 bis 3.
	var split: int = 0
	var league_id: String = ""
	## Das gespielte Format (Eintrag aus UNIFORM_FORMATS).
	var format: Dictionary = {}
	## Kürzel und Name des Meisters und des Finalisten.
	var champion: String = ""
	var champion_name: String = ""
	var runner_up: String = ""
	## Abschlusstabelle der regulären Saison, Platz 1 zuerst. Je Eintrag:
	## {"short", "name", "wins", "losses", "maps_won", "maps_lost"}.
	var table: Array[Dictionary] = []
	## Auszeichnungen als Text, damit sie ohne die Saison erhalten bleiben:
	## {"mvp", "all_pro" (Array, TOP bis SUP), "rookie", "improved", "improved_gain"}.
	## Spieler als "Name (KÜRZEL)", "" wenn es keinen gibt.
	var awards: Dictionary = {}
	## Platzierung nach dem Split: 1 Meister, 2 Finalist, 3 der in der regulären
	## Saison besser platzierte Halbfinal-Verlierer, 4 der andere, dann die
	## Viertelfinal-Verlierer und der Rest nach Tabelle. Grundlage für die
	## Qualifikation zu internationalen Turnieren (vereinfacht, solange alle Ligen
	## einheitlich spielen).
	var final_ranking: Array[String] = []
	## Championship Points (CEL, PPC): dieser Split und Gesamtstand des Jahres danach
	## (Kürzel -> Punkte), leer bei Ligen ohne Punkte.
	var points: Dictionary = {}
	var points_total: Dictionary = {}
	## Reihenfolge für Season Opener, Mid-Year Masters und World Championship, wenn sie von der Platzierung abweicht
	## (Format "qualification", z. B. CEL Seed 2 nach Punkten), sonst leer.
	var qualification: Array[String] = []
	## Die ganze Saison mit allen Spielen. Bleibt nur im laufenden Jahr erhalten,
	## beim Jahreswechsel wird sie verworfen (siehe GDD Speicherregeln). Spielstände
	## speichern genau das, was hier noch vorhanden ist.
	var season: Season = null


## Chronik eines Jahres, angelegt in der Offseason: wer aufgehört hat, wer neu
## dazukam, die Titel und ein Schnappschuss aller Spieler vor der Alterung.
class YearRecord extends RefCounted:
	var year: int = 0
	## Aktive Spieler vor den Rücktritten (Teams und vereinslos).
	var players_before: int = 0
	## Zurückgetreten: {"name", "team" ("" = vereinslos), "region", "role", "age", "ovr"}.
	var retired: Array[Dictionary] = []
	## Neue Talente (Gamertags), in der Reihenfolge ihrer Erzeugung.
	var rookies: Array[String] = []
	## Nachrücker und Verpflichtungen: {"name", "team", "role", "for" (für wen, leer =
	## nur Kader aufgefüllt), "aus" ("Kader" = Ersatz aus dem eigenen Kader,
	## "vereinslos" = verpflichtet)}.
	var promoted: Array[Dictionary] = []
	## Vertragsende (Schritt V4): {"auslaufend", "verlaengert", "kein_angebot",
	## "ersetzt" (durch einen besseren Vereinslosen), "starter_ersetzt",
	## "starter_schwach" (Starter mit schwacher Saison ersetzt), "abgelehnt"} als
	## Anzahl; "frei" = Gamertags der neu Vereinslosen.
	var contracts: Dictionary = {}
	## Transferfenster (Schritt V5): Zähler (int) wie "angebote", "verpflichtet",
	## "bieterwettbewerbe", "upgrades", "importe", "notfall", "starterwechsel", "pool_ende"
	## und Listen (Array[String]): "starter_vorher" ("Team|Rolle|Gamertag" vor der
	## Offseason), "pool_alt" (Vereinslose zu Beginn), "wunsch" ("Team|Gamertag": aus V4,
	## das Team will diesen Vereinslosen statt des eigenen Spielers). Siehe _transfer_round.
	var transfers: Dictionary = {}
	## Meister je Liga: Liga-Id -> [Kürzel Split 1, 2, 3].
	var champions: Dictionary = {}
	## Turniersieger: Turnier-Id -> Kürzel.
	var tournament_winners: Dictionary = {}
	## Bilanz je Team (Kürzel -> {"vorher", "sponsoren", "preisgeld", "gehaelter",
	## "staff", "zuschuss", "entnahme", "nachher"}, alles in €). Siehe World._book_finances.
	var finances: Dictionary = {}
	## Schnappschuss je Spieler vor der Alterung:
	## [Gamertag, Team ("" = vereinslos), Region, Rolle, Alter, OVR, MEC, LAN, MAC, TEA, MEN].
	var snapshot: Array = []


## Eine dauerhaft behaltene Liga-Serie früherer Jahre (Match-Archiv).
class ArchivedSeries extends RefCounted:
	var year: int = 0
	var split: int = 0
	var league_id: String = ""
	## Stufe, z. B. "Playoffs · Grand Final".
	var stage: String = ""
	var is_final: bool = false
	## Serie mit allen Spielen; die Teams sind Platzhalter (nur Kürzel, Name, Liga).
	var series: Season.Series = null


## Eine Liga in der Welt: ihre Teams (aktueller Stand), die laufende Saison und
## die Ergebnisse aller gespielten Splits.
class WorldLeague extends RefCounted:
	var league: League = null
	## Aktueller Stand der Teams (Kopien). Wird nach jedem Split durch die
	## Teams aus der Saison ersetzt.
	var teams: Array[Team] = []
	## Laufende Saison des aktuellen Splits, sonst null.
	var season: Season = null
	## Format der laufenden Saison.
	var format: Dictionary = {}
	## Alle gespielten Splits, ältester zuerst.
	var records: Array[SplitRecord] = []

	func id() -> String:
		return league.id

	## Ergebnis eines Splits, oder null.
	func record_for(year: int, split: int) -> SplitRecord:
		for r: SplitRecord in records:
			if r.year == year and r.split == split:
				return r
		return null

	## Die zuletzt sichtbare Saison: die laufende, sonst die des letzten Splits.
	func latest_season() -> Season:
		if season != null:
			return season
		for i: int in range(records.size() - 1, -1, -1):
			if records[i].season != null:
				return records[i].season
		return null

	## Format zu latest_season().
	func latest_format() -> Dictionary:
		if season != null:
			return format
		for i: int in range(records.size() - 1, -1, -1):
			if records[i].season != null:
				return records[i].format
		return {}


## Welt-Seed, aus dem alle Unter-Seeds abgeleitet werden.
var world_seed: int = 0
var settings: GameSettings = null
var year: int = START_YEAR
## Woche im Jahr, beginnt bei 0 (= nächste zu spielende Woche).
var week: int = 0
## Alle Ligen, die spielen (Tier 1), in der Reihenfolge aus leagues.csv.
var leagues: Array[WorldLeague] = []
## Alle internationalen Turniere, ältestes zuerst. Bleiben vollständig erhalten
## (GDD Speicherregeln: internationale Turniere bleiben voll).
var tournaments: Array[Tournament] = []
## Vereinslose Spieler je Region (Rookies und freie Spieler): Region -> Array[Player].
## Grundlage für SoloQ und Transfers später.
var free_agents: Dictionary = {}
## Jahres-Chronik, ältestes Jahr zuerst (siehe YearRecord).
var year_records: Array[YearRecord] = []
## Liga-Serien früherer Jahre, die dauerhaft bleiben (PLAN_MATCH F9): alle Serien von „dein
## Team“ und das Finale jedes Splits. Internationale Turniere bleiben ohnehin vollständig.
var match_archive: Array[ArchivedSeries] = []
## Zahlen der kleinen Transferfenster des laufenden Jahres (Schritt V6); gehen mit der
## Offseason in die Chronik (YearRecord.transfers) und werden dann geleert.
var window_stats: Dictionary = {}
## Nur Messung (Debug, V8c): Gamertag -> Zähler, wie es beobachteten Spielern im
## Hauptfenster ergeht (Kandidat, Angebote, Gründe ohne Angebot, Entscheidung). Leer =
## aus. Ändert nichts an der Simulation, wird nicht gespeichert.
var watch: Dictionary = {}
## Ruhestand (V8e, Comebacks): zurückgetretene Spieler, die noch zurückkommen können.
## Einträge {"player", "year" (Rücktrittsjahr), "ovr" (beim Rücktritt), "region", "team"}.
## Nur wer die Grenzen aus generator.csv erfüllt (rt_comeback_*), höchstens
## rt_comeback_max_jahre lang; wird gespeichert.
var retired_pool: Array[Dictionary] = []
## Nur Messung (Debug, V8d): Diagnose für Stars (OVR ab diag_ovr). An = Einträge in
## diag_log: Gründe, warum ein Star in Woche 1 nicht verlängert wird ("art" =
## "verlaengerung") und warum jedes Team ihm im Hauptfenster kein Angebot macht ("art" =
## "angebot", je Runde). Ändert nichts an der Simulation, wird nicht gespeichert.
static var diag_on: bool = false
static var diag_ovr: float = 80.0
static var diag_log: Array[Dictionary] = []
## Kürzel von „dein Team“ (Oberfläche, ab UI1). Leer = kein Team. Ab GM0 entscheidet für
## dieses Team in jedem Bereich ohne Autopilot der Spieler (über orders), sonst die KI.
var user_team: String = ""
## GM-Modus (GM0, 19.12.2026): Spiel-Einstellungen (Schlüssel -> Wert, siehe GmRules und
## gm_settings.csv), darunter der Autopilot je Bereich. Im Spielstand.
var gm_settings: Dictionary = {}
## Aufträge des Spielers (Leitlinie 2): {"typ", "team", …}. GM0 kennt "aufstellung"
## ({"aufstellung": {Rolle: Gamertag}}, gilt bis zur Änderung). Im Spielstand.
var orders: Array[Dictionary] = []
## Posteingang: Nachrichten (siehe GmRules.message), älteste zuerst. Im Spielstand.
var inbox: Array[Dictionary] = []
## Geldfaktor, mit dem die Geldwerte dieser Welt gerechnet sind (GM0, market.csv
## geld_faktor). Weicht er beim Laden vom aktuellen ab, rechnet WorldSave die Beträge um.
var money_factor: float = 1.0
## Name des GM (GM1, optional, nur Anzeige). Im Spielstand und in der Infodatei.
var gm_name: String = ""
## Saisonziele des Vorstands für „dein Team“ (GM1, siehe GmRules.season_goals), gesetzt beim
## Spielstart und zu Beginn jedes Jahres. Leer = kein Team. Im Spielstand.
var board_goals: Dictionary = {}
## GM2: angehaltene Woche. Leer = keine; sonst {"liga": Index der Liga, in der die eigene
## Serie wartet (−1 = Turnier), "schritte": offene Schritte dieser Liga}. Im Spielstand.
var open_week: Dictionary = {}
## GM2: eigene Serien der laufenden Woche für die Ergebnis-Nachricht:
## {"wettbewerb", "stufe", "gegner", "bo", "siege", "niederlagen"}. Im Spielstand.
var week_results: Array[Dictionary] = []
## GM2: zuletzt gemeldete Team-Stimmung (1 gut, 0 normal, −1 schlecht). Im Spielstand.
var reported_mood: int = 0
## Hält advance_week gerade vor eigenen Serien (Parameter pause)? Nicht im Spielstand.
var _pausing: bool = false


# --- Welt anlegen -----------------------------------------------------------

## Legt eine Welt an. teams und league_defs (aus der Database) werden nur gelesen.
static func create(teams: Array[Team], league_defs: Array[League], game_settings: GameSettings,
		seed_value: int) -> World:
	var w := World.new()
	w.world_seed = seed_value
	# Eigene Kopie: Jede Welt (und jeder Spielstand) hat ihre eigenen Einstellungen.
	w.settings = game_settings.duplicate() as GameSettings
	w.gm_settings = GmRules.defaults()
	w.money_factor = MarketRules.param("geld_faktor", 1.0)
	var benched: Array = []  # [Team, League] der Teams, die ohne Einstellung nicht mitspielen
	for def: League in league_defs:
		if def.tier != 1:
			continue  # Tier 2/3 kommen in einem späteren Teil
		var wl := WorldLeague.new()
		wl.league = def
		# CEL mit 14 oder 16 Teams (19.12.2026): Ohne die Einstellung spielen die Teams aus
		# teams_nur_einstellung nicht mit; ihre Spieler starten vereinslos (siehe unten).
		var sit_out: bool = not (w.settings.cel_16_teams and def.team_count_setting > 0)
		for team: Team in teams:
			if team.league != def.id:
				continue
			if sit_out and def.setting_only_teams.has(team.short):
				benched.append([team.copy(), def])
			else:
				wl.teams.append(team.copy())
		if wl.teams.size() < MIN_TEAMS:
			push_warning("World: Liga %s hat nur %d Teams (mindestens %d), spielt nicht mit."
					% [def.id, wl.teams.size(), MIN_TEAMS])
			continue
		w.leagues.append(wl)
	w._damp_start_potential()
	w.ensure_rosters(false)
	w.init_market_data()
	w._bench_players(benched)
	w._ensure_women_start()
	return w


## Spieler der Teams, die ohne Einstellung nicht mitspielen (CEL mit 14 Teams: DDY und
## GKG), starten als Vereinslose im Pool ihrer Region, mit Markt-Werten wie alle anderen.
## Eigener Zufall; mit 16 Teams passiert hier nichts.
func _bench_players(benched: Array) -> void:
	if benched.is_empty():
		return
	var rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "start:pool", 0))
	for entry: Array in benched:
		var team: Team = entry[0]
		var def: League = entry[1]
		var natives: PackedStringArray = PlayerGenerator.region_languages(def.region)
		for p: Player in team.players:
			if MarketRules.is_ready():
				_fill_player_market(p, def.tier, def.region, natives, rng)
			p.contract = null
			p.team_short = ""
			p.free_since = year
			if not free_agents.has(def.region):
				free_agents[def.region] = []
			(free_agents[def.region] as Array).append(p)


## Startwelt-Potential dämpfen (05.12.2026): Junge Spieler der Standarddatenbank (bis
## start_pot_alter_bis) bekommen ihr Potential nach der Rookie-Logik bezogen auf ihren
## OVR: OVR + Abstand(Alter) ± Streuung, Abstand = start_pot_abstand_basis −
## start_pot_abstand_jahr × (Alter − 17), mindestens start_pot_abstand_min. Nie höher
## als das Potential aus players.csv. Generationstalente (Chance rookie_genie_chance)
## behalten ihr Potential. Eigener Zufall.
## Danach für alle Spieler der Region (jedes Alter): start_pot_delta aus regions.csv
## (01.01.2027), nie unter den OVR. Die Startstärke ändert sich dadurch nicht.
func _damp_start_potential() -> void:
	if not PlayerGenerator.is_ready():
		return
	var rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "start:potential", 0))
	var until: int = int(PlayerGenerator.param("start_pot_alter_bis", 23))
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				var genie: float = rng.next_float()
				var spread: float = rng.next_float()
				var delta: float = region_value(wl.league.region, "start_pot_delta")
				if p.age > until or genie < PlayerGenerator.param("rookie_genie_chance", 0.015):
					if delta != 0.0:
						p.potential = clampi(roundi(p.potential + delta), mini(p.potential, roundi(p.overall())), 99)
					continue
				var gap: float = maxf(PlayerGenerator.param("start_pot_abstand_min", 2),
						PlayerGenerator.param("start_pot_abstand_basis", 13)
						- PlayerGenerator.param("start_pot_abstand_jahr", 1.5) * (p.age - 17))
				var s: float = PlayerGenerator.param("start_pot_streuung", 2)
				var pot: int = roundi(p.overall() + gap - s + spread * 2.0 * s)
				p.potential = clampi(mini(p.potential, pot), roundi(p.overall()), 99)
				if delta != 0.0:
					p.potential = clampi(roundi(p.potential + delta), roundi(p.overall()), 99)


## Regionaler Unterschied nach der Einstellung Regionale Entwicklung (PlayerGenerator.region_value).
func region_value(region: String, key: String) -> float:
	return PlayerGenerator.region_value(region, key, settings == null
			or settings.regionale_entwicklung == GameSettings.RegionaleEntwicklung.REALISTISCH)


## Entwicklungsumfeld (01.01.2027): Faktor auf die Trainingsentwicklung nach der Region, in der
## das Team spielt (regions.csv, entwicklung). Nur Faktoren ungleich 1 stehen in opt "regionScale".
func _set_region_scale(s: Season, region_of: Dictionary) -> void:
	var scale: Dictionary = {}
	for short: String in region_of:
		var factor: float = region_value(region_of[short], "entwicklung")
		if factor != 1.0:
			scale[short] = factor
	if not scale.is_empty():
		s.opt["regionScale"] = scale


## Spielerinnen beim Anlegen der Welt (sanfte Regel, keine Quote): Hat eine Rolle in
## einer Region weniger als spielerinnen_min_je_rolle Spielerinnen (Teams und
## vereinslos), kommen Talente (Spielerinnen) in den Pool. Eigener Zufall, damit sich
## sonst nichts verschiebt. Später wird nicht nachgefüllt; Spielerinnen wechseln wie
## alle anderen die Region. Ziel: ein komplettes Frauenteam ist möglich.
func _ensure_women_start() -> void:
	if not PlayerGenerator.is_ready() or (settings != null and not settings.spielerinnen):
		return
	var rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "start:spielerinnen", 0))
	var name_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "start:spielerinnen:namen", 0))
	var market_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "start:spielerinnen:markt", 0))
	var used: Dictionary = _used_names()
	var minimum: int = int(PlayerGenerator.param("spielerinnen_min_je_rolle", 3))
	for region: String in regions():
		for role: String in RiftSim.ROLES:
			var women: int = _count_women(region, role)
			while women < minimum:
				var p: Player = _add_rookie(null, region, role, true, true, rng, name_rng, used)
				if MarketRules.is_ready():
					_fill_player_market(p, 0, region, PlayerGenerator.region_languages(region), market_rng)
				women += 1


## Fester Unter-Seed für eine Liga in einem Split. FNV-1a (32 Bit) über den Text
## "weltseed|jahr|liga|split", auf 31 Bit gekürzt (Season rechnet seed * 1000).
static func sub_seed(base_seed: int, for_year: int, league_id: String, split: int) -> int:
	var key: String = "%d|%d|%s|%d" % [base_seed, for_year, _seed_key(league_id), split]
	var h: int = 0x811C9DC5
	for b: int in key.to_utf8_buffer():
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h & 0x7FFFFFFF


## Fester Zufallsschlüssel einer Liga, eines Turniers oder Fensters (Text als Hex). Die
## Umbenennung vom 02.01.2027 ändert dadurch keine Ergebnisse: gleicher Seed, gleiche Welt.
## Neue Ligen brauchen hier keinen Eintrag, für sie gilt die Kennung selbst.
const SEED_KEYS: Dictionary[String, String] = {
	"KEL": "4c434b", "CEL": "4c504c", "EPL": "4c4543", "NAPL": "4c4353", "LBR": "43424c4f4c", "PPC": "4c4350",
	"opener": "66697273745f7374616e64", "mym": "6d7369",
	"transfer:fenster:opener": "7472616e736665723a66656e737465723a6673",
	"transfer:fenster:mym": "7472616e736665723a66656e737465723a6d7369",
}


static func _seed_key(id: String) -> String:
	if SEED_KEYS.has(id):
		return SEED_KEYS[id].hex_decode().get_string_from_utf8()
	var colon: int = id.find(":")
	if colon > 0 and SEED_KEYS.has(id.left(colon)):
		return SEED_KEYS[id.left(colon)].hex_decode().get_string_from_utf8() + id.substr(colon)
	return id


# --- Kalender ---------------------------------------------------------------

## Phasen mit den Namen der Turniere aus begriffe.csv ({id}).
static func _named_phases(phases: Array[Dictionary]) -> Array[Dictionary]:
	Terms.fill_all(phases)
	return phases


## Wochen pro Jahr (Summe aller Phasen).
static func weeks_per_year() -> int:
	var total: int = 0
	for phase: Dictionary in PHASES:
		total += int(phase["weeks"])
	return total


## Index der aktuellen Phase in PHASES.
func phase_index() -> int:
	var start: int = 0
	for i: int in PHASES.size():
		start += int(PHASES[i]["weeks"])
		if week < start:
			return i
	return PHASES.size() - 1


## Die aktuelle Phase (Eintrag aus PHASES).
func current_phase() -> Dictionary:
	return PHASES[phase_index()]


## Woche innerhalb der aktuellen Phase, beginnt bei 0.
func week_in_phase() -> int:
	var start: int = 0
	for i: int in phase_index():
		start += int(PHASES[i]["weeks"])
	return week - start


## Turnier eines Jahres nach Preset-Id (z. B. "opener"), oder null.
func get_tournament(for_year: int, id: String) -> Tournament:
	for t: Tournament in tournaments:
		if t.year == for_year and t.id == id:
			return t
	return null


## Chronik eines Jahres, oder null (die Offseason des Jahres lief noch nicht).
func get_year_record(for_year: int) -> YearRecord:
	for r: YearRecord in year_records:
		if r.year == for_year:
			return r
	return null


## Regionen der Ligen in der Reihenfolge von leagues.csv (ohne Doppelte).
func regions() -> Array[String]:
	var result: Array[String] = []
	for wl: WorldLeague in leagues:
		if not result.has(wl.league.region):
			result.append(wl.league.region)
	return result


## Vereinslose Spieler einer Region (Kopie der Liste).
func free_agents_in(region: String) -> Array[Player]:
	var result: Array[Player] = []
	result.assign(free_agents.get(region, []))
	return result


## Liga nach id, oder null.
func get_league(id: String) -> WorldLeague:
	for wl: WorldLeague in leagues:
		if wl.id() == id:
			return wl
	return null


# --- Spielen ----------------------------------------------------------------

## Spielt eine Woche in allen Ligen (Playoffs inklusive).
##
## In einer Split-Phase startet in der ersten Woche jede Liga ihre Saison. Jede
## Woche spielt eine Liga so viele Schritte (Spielwoche oder Playoff-Runde), dass
## sie bis zum Phasenende fertig wird: aufgerundet „offene Schritte / offene
## Wochen“. Passt alles hinein, ist das ein Schritt pro Woche; die Liga ist dann
## eventuell vor Phasenende fertig und wartet.
##
## pause (GM2): hält vor jeder Serie von „dein Team“ an und gibt false zurück; open_match()
## sagt, welche wartet. Der nächste Aufruf spielt sie und macht genau dort weiter (mit pause =
## false bis zum Wochenende). true = die Woche ist fertig. Anhalten ändert keine Ergebnisse.
func advance_week(pause: bool = false) -> bool:
	_pausing = pause and not user_team.is_empty()
	var resume: Dictionary = open_week
	open_week = {}
	var phase_before: int = phase_index()
	var year_before: int = year
	var phase: Dictionary = current_phase()
	var split: int = int(phase["split"])
	if split > 0:
		var weeks_left: int = int(phase["weeks"]) - week_in_phase()
		if week_in_phase() == 0 and resume.is_empty():
			_comeback_recovery()
		for i: int in range(int(resume.get("liga", 0)), leagues.size()):
			var wl: WorldLeague = leagues[i]
			var resumed: bool = not resume.is_empty() and i == int(resume["liga"])
			if week_in_phase() == 0 and not resumed:
				_start_split(wl, split)
			var s: Season = wl.season
			_prepare_season(s)
			var left: int = _play_league_week(wl, weeks_left, int(resume["schritte"]) if resumed else -1)
			_collect_season(s, "%s Split %d" % [wl.id(), split])
			if left > 0:
				open_week = {"liga": i, "schritte": left}
				return false
	elif phase.has("tournament"):
		var weeks_left: int = int(phase["weeks"]) - week_in_phase()
		var tournament_id: String = phase["tournament"]
		if week_in_phase() == 0 and get_tournament(year, tournament_id) == null:
			_start_tournament(tournament_id)
		var t: Tournament = get_tournament(year, tournament_id)
		if t != null and not t.done:
			_prepare_season(t.engine)
			t.advance_week(weeks_left)
			_collect_season(t.engine, t.name)
			if t.engine.is_waiting():
				open_week = {"liga": -1, "schritte": 0}
				return false
			if t.done:
				_finish_tournament(t)
		# Kleine Transferfenster (Schritt V6) in der letzten Woche vom Season Opener und Mid-Year Masters.
		if week_in_phase() == int(phase["weeks"]) - 1 and (tournament_id == "opener" or tournament_id == "mym"):
			_small_window(tournament_id)
	elif phase.has("offseason"):
		var w: int = week_in_phase()
		var rounds: int = mini(int(MarketRules.param("transfer_runden", 4)), int(phase["weeks"]) - 2)
		if w == 0 and get_year_record(year) == null:
			_run_offseason()
		elif w >= 1 and w <= rounds:
			_transfer_round(w)
		elif w == rounds + 1:
			_close_window()
			_sync_user_lineup()
	# Moral v1 (V9d): Zufriedenheit etwa monatlich (alle update_wochen Wochen)
	if MoraleRules.is_ready() and (week + 1) % maxi(1, int(MoraleRules.param("update_wochen", 4))) == 0:
		_update_morale()
	_weekly_messages()
	week += 1
	if week >= weeks_per_year():
		_start_new_year()
		_tidy_inbox()
		_new_board_goals()
	if year != year_before or phase_index() != phase_before:
		phase_ended.emit(phase_before, year_before)
	return true


# --- GM-Modus: Aufträge, Autopilot, Posteingang (GM0) -----------------------

## Entscheidet der Spieler in diesem Bereich für sein Team (Team gewählt, Autopilot aus)?
func user_controls(bereich: String) -> bool:
	return not user_team.is_empty() and not GmRules.autopilot(gm_settings, bereich)


## Auftrag eines Typs für ein Team, oder ein leeres Dictionary.
func get_order(typ: String, team_short: String) -> Dictionary:
	for o: Dictionary in orders:
		if o.get("typ") == typ and o.get("team") == team_short:
			return o
	return {}


## Legt einen Auftrag an oder ersetzt den bisherigen desselben Typs für dasselbe Team.
func set_order(order: Dictionary) -> void:
	for i: int in orders.size():
		if orders[i].get("typ") == order.get("typ") and orders[i].get("team") == order.get("team"):
			orders[i] = order
			return
	orders.append(order)


## Aufstellung vorgeben (Rolle -> Gamertag); gilt, bis sie geändert wird.
func set_lineup_order(team_short: String, lineup_names: Dictionary) -> void:
	set_order({"typ": "aufstellung", "team": team_short, "aufstellung": lineup_names.duplicate()})


func clear_order(typ: String, team_short: String) -> void:
	for i: int in range(orders.size() - 1, -1, -1):
		if orders[i].get("typ") == typ and orders[i].get("team") == team_short:
			orders.remove_at(i)


## Team von „dein Team“ im aktuellen Stand (Kopie in Saison oder laufendem Turnier), oder null.
func user_team_now() -> Team:
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			if team.short != user_team:
				continue
			if wl.season != null and wl.season.get_team(user_team) != null:
				return wl.season.get_team(user_team).team
			if current_phase().has("tournament"):
				var t: Tournament = get_tournament(year, current_phase()["tournament"])
				if t != null and not t.done and t.engine.get_team(user_team) != null:
					return t.engine.get_team(user_team).team
			return team
	return null


## Region der Liga von „dein Team“ ("" = kein Team).
func region_of_user() -> String:
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			if team.short == user_team:
				return wl.league.region
	return ""


## Wartende eigene Serie (GM2): {"a", "b", "bo", "stufe", "wettbewerb", "liga" (Liga-Id oder ""
## bei Turnieren), "import_max" (−1 = keine Importregel)}, leer = keine Serie wartet.
func open_match() -> Dictionary:
	if open_week.is_empty():
		return {}
	var s: Season = null
	var info: Dictionary = {}
	var i: int = int(open_week["liga"])
	if i >= 0:
		s = leagues[i].season
		info = {"wettbewerb": "%s Split %d" % [leagues[i].id(), int(current_phase()["split"])], "liga": leagues[i].id()}
	else:
		var t: Tournament = get_tournament(year, str(current_phase().get("tournament", "")))
		s = t.engine if t != null else null
		info = {"wettbewerb": t.name if t != null else "", "liga": ""}
	if s == null or not s.is_waiting():
		return {}
	info.merge(s.waiting)
	info["import_max"] = int(s.opt.get("importMax", -1))
	return info


## Aufstellung, die für „dein Team“ als Nächstes gilt (Rolle -> Gamertag): der Auftrag, wenn
## der Spieler aufstellt, sonst die aktuelle Aufstellung.
func planned_lineup() -> Dictionary:
	if user_controls("aufstellung"):
		var order: Dictionary = get_order("aufstellung", user_team)
		if not order.is_empty():
			return (order["aufstellung"] as Dictionary).duplicate()
	var team: Team = user_team_now()
	return GmRules.lineup_names(team) if team != null else {}


## Der Spieler ändert seine Aufstellung (GM2): Auftrag setzen und, wenn die Spieler da sind,
## gleich im Team zeigen. Die Importregel prüft die Saison vor der Serie (Rückfallregel).
func set_user_lineup(names: Dictionary) -> void:
	set_lineup_order(user_team, names)
	_sync_user_lineup()


func _sync_user_lineup() -> void:
	if not user_controls("aufstellung"):
		return
	var order: Dictionary = get_order("aufstellung", user_team)
	var team: Team = user_team_now()
	if team != null and not order.is_empty() and GmRules.lineup_problem(team, order["aufstellung"], "", -1).is_empty():
		GmRules.apply_lineup(team, order["aufstellung"])


## Wochenfokus im Training für „dein Team“ (GM2): der Auftrag, sonst (auch mit Autopilot)
## der neutrale Fokus.
func training_focus() -> String:
	if user_controls("training"):
		return str(get_order("training", user_team).get("fokus", TrainingRules.NEUTRAL))
	return TrainingRules.NEUTRAL


## Der Spieler wählt selbst einen Wochenfokus (01.01.2027): Der Autopilot Training geht damit
## aus. Gibt true zurück, wenn er dafür ausgeschaltet wurde (Hinweis in der Oberfläche).
func choose_training_focus(focus_id: String) -> bool:
	var was_auto: bool = GmRules.autopilot(gm_settings, "training")
	if was_auto:
		gm_settings["autopilot_training"] = false
	set_training_order(focus_id)
	return was_auto


func set_training_order(focus_id: String) -> void:
	set_order({"typ": "training", "team": user_team, "fokus": focus_id})


## Neue Nachricht in den Posteingang.
func add_message(msg: Dictionary) -> void:
	inbox.append(msg)


## Beginn eines GM-Spiels (GM1): Team, GM-Name, Saisonziele und Begrüßung im Posteingang.
func start_gm(team_short: String, name_of_gm: String) -> void:
	user_team = team_short
	gm_name = name_of_gm.strip_edges()
	var team: Team = null
	for wl: WorldLeague in leagues:
		for t: Team in wl.teams:
			if t.short == team_short:
				team = t
	var greeting: String = "Willkommen" + (", " + gm_name if not gm_name.is_empty() else "")
	add_message(GmRules.message(GmRules.NACHRICHT_WILLKOMMEN, year, week, "%s bei %s" % [greeting,
			team.name if team != null else team_short],
			"Du bist ab sofort General Manager. Im Posteingang landen Nachrichten des Vorstands, Rückfälle "
			+ "der KI und später Angebote und Entscheidungen. Pflicht-Entscheidungen stehen oben; solange "
			+ "eine offen ist, hält „Weiter bis Phasenende“ an.", ["team:" + team_short, "seite:portal/kalender"]))
	_new_board_goals()


## Saisonziele für „dein Team“ neu setzen und als Nachricht melden (Spielstart, Jahresbeginn).
func _new_board_goals() -> void:
	if user_team.is_empty():
		board_goals = {}
		return
	board_goals = GmRules.season_goals(self, user_team)
	if not board_goals.is_empty():
		add_message(GmRules.goals_message(self, board_goals))


## Offene Pflicht-Entscheidungen im Posteingang (Indizes in inbox).
func open_mandatory() -> Array[int]:
	var out: Array[int] = []
	for i: int in inbox.size():
		if GmRules.is_open_mandatory(inbox[i], year, week):
			out.append(i)
	return out


## Soll „Weiter bis Phasenende“ jetzt anhalten (Einstellung weiter_stopp an und eine
## Pflicht-Entscheidung offen)? „Eine Woche“ fragt das nicht (Leitlinie 4).
func should_stop_for_decisions() -> bool:
	return not user_team.is_empty() and bool(gm_settings.get("weiter_stopp", true)) \
			and not open_mandatory().is_empty()


## Vor einer Spielwoche: Anhalten vor eigenen Serien, Wochenfokus und Aufstellung für die
## Saison setzen (nichts davon steht im Spielstand der Saison).
func _prepare_season(s: Season) -> void:
	if s == null:
		return
	s.pause_team = user_team if _pausing else ""
	s.cleared = _pausing and s.is_waiting()
	s.waiting = {}
	s.log_team = user_team
	s.training.clear()
	var effect: Dictionary = TrainingRules.effect(training_focus())
	if not user_team.is_empty() and not effect.is_empty():
		s.training[user_team] = effect
	_prepare_lineups(s)


## Nach einer Spielwoche oder beim Anhalten: Rückfälle melden, eigene Serien merken.
func _collect_season(s: Season, competition: String) -> void:
	if s == null:
		return
	_collect_lineup_fallbacks(s)
	for entry: Dictionary in s.own_log:
		var sr: Season.Series = entry["series"]
		var own_a: bool = sr.a == user_team
		week_results.append({"wettbewerb": competition, "stufe": entry["stufe"], "gegner": sr.b if own_a else sr.a,
			"bo": sr.best_of, "siege": sr.wins_a if own_a else sr.wins_b, "niederlagen": sr.wins_b if own_a else sr.wins_a})
	s.own_log.clear()


## Nachrichten am Ende jeder Woche (GM2): Ergebnisse der eigenen Serien und Umschwünge der
## Team-Stimmung. Wechselwünsche und Zufriedenheit meldet _update_morale.
func _weekly_messages() -> void:
	if user_team.is_empty():
		return
	if not week_results.is_empty():
		add_message(GmRules.results_message(self, week_results))
		week_results.clear()
	var team: Team = user_team_now()
	if team == null or not MoraleRules.is_ready():
		return
	var limit: float = MoraleRules.param("meldung_moral", 0.4)
	var mood: int = reported_mood
	if absf(team.morale) >= limit:
		mood = 1 if team.morale > 0.0 else -1
	elif absf(team.morale) < limit / 2.0:
		mood = 0
	if mood != reported_mood:
		reported_mood = mood
		if mood != 0:
			add_message(GmRules.mood_message(self, team, mood))


## Jahreswechsel: Nachrichten, die älter als ein Jahr sind, gehen aus dem Posteingang
## (Pflicht-Entscheidungen ohne Antwort bleiben).
func _tidy_inbox() -> void:
	var keep: Array[Dictionary] = []
	for msg: Dictionary in inbox:
		if int(msg.get("jahr", 0)) >= year - 1 or GmRules.is_open_mandatory(msg, year, week):
			keep.append(msg)
	inbox = keep


## Vor einer Spielwoche: Steuert der Spieler die Aufstellung, bekommt die Saison seine
## Vorgabe. Ohne Auftrag gilt die aktuelle Aufstellung des Teams als Vorgabe.
func _prepare_lineups(s: Season) -> void:
	if s == null:
		return
	s.manual_lineups.clear()
	if not user_controls("aufstellung"):
		return
	var st: SeasonTeam = s.get_team(user_team)
	if st == null:
		return
	var order: Dictionary = get_order("aufstellung", user_team)
	if order.is_empty():
		set_lineup_order(user_team, GmRules.lineup_names(st.team))
		order = get_order("aufstellung", user_team)
	s.manual_lineups[user_team] = (order["aufstellung"] as Dictionary).duplicate()


## Nach einer Spielwoche: Rückfälle (KI ist eingesprungen) als Nachricht melden und die
## Aufstellung der KI als neue Vorgabe übernehmen (Leitlinie 3).
func _collect_lineup_fallbacks(s: Season) -> void:
	if s == null:
		return
	for f: Dictionary in s.lineup_fallbacks:
		var short: String = f["team"]
		var names: Dictionary = s.manual_lineups.get(short, {})
		set_lineup_order(short, names)
		var parts: PackedStringArray = []
		for role: String in RiftSim.ROLES:
			parts.append("%s %s" % [role, names.get(role, "–")])
		add_message(GmRules.message(GmRules.NACHRICHT_RUECKFALL, year, week,
				"Aufstellung ungültig, die KI ist eingesprungen",
				"%s Die KI hat für die Serie aufgestellt: %s. Diese Aufstellung gilt, bis du sie änderst."
				% [f["grund"], ", ".join(parts)], ["team:" + short]))
	s.lineup_fallbacks.clear()


## Spielt bis zum Ende der aktuellen Phase (mindestens eine Woche).
func advance_to_phase_end() -> void:
	var start_phase: int = phase_index()
	var start_year: int = year
	advance_week()
	while year == start_year and phase_index() == start_phase:
		advance_week()


## Spielt bis zum Ende des Jahres (mindestens eine Woche). Danach steht die Welt
## in Woche 1 des nächsten Jahres.
func advance_to_year_end() -> void:
	var start_year: int = year
	while year == start_year:
		advance_week()


# --- Intern -----------------------------------------------------------------

## Format einer Liga in einem Split. Einstellung „Einheitlich“: UNIFORM_FORMATS.
## „Originalgetreu“ (Standard, 20.12.2026): das Format aus leagues.csv (LeagueFormats);
## Ligen, deren Format noch geplant ist (CEL, PPC bis Schritt B), spielen einheitlich.
func _format_for(league: League, split: int) -> Dictionary:
	if settings != null and settings.formate == GameSettings.Formate.ORIGINALGETREU:
		var id: String = league.format_for_split(split)
		# CEL mit 16 Teams (Einstellung): eigene Variante "<id>_16", wenn es sie gibt.
		if league.team_count_setting > 0 and settings.cel_16_teams and LeagueFormats.has(id + "_16"):
			id += "_16"
		if LeagueFormats.has(id):
			return LeagueFormats.get_format(id)
	return UNIFORM_FORMATS[split - 1]


func _start_split(wl: WorldLeague, split: int) -> void:
	wl.format = _format_for(wl.league, split)
	var options: Dictionary = {
		"seed": sub_seed(world_seed, year, wl.id(), split),
		"preset": wl.format["id"],
		"bestOf": wl.format["bestOf"],
		"keepForm": true,
		"importMax": wl.league.import_max,
		"region": wl.league.region,
	}
	if wl.format.has("stages"):
		# Originalgetreu: Stufen nach der regulären Saison, Training einmal je Spielwoche
		# der Phase (über die Welt), Bilanz aus dem vorigen Split (KEL Runden 3–4).
		options["format"] = wl.format
		options["worldDev"] = true
		options["year"] = year
		options["league"] = wl.id()
		options["split"] = split
		options["carry"] = _carry_table(wl, split)
	wl.season = Season.create(wl.teams, options)
	wl.season.opt.erase("carry")
	var before: SplitRecord = wl.record_for(year, split - 1)
	if before != null and ChampionshipPoints.has_league(wl.id()) and wl.season.is_format_mode():
		wl.season.points_before = before.points_total.duplicate()
	# Training normiert (05.12.2026): Trainiert wird nur in Spielwochen; damit jede Liga
	# gleich viel trainiert, zählt jede Spielwoche wie Phasenwochen / Spielwochen.
	# Originalgetreu: jede Phasenwoche einmal (gleich viel Training, egal wie viele Spiele).
	var train_weeks: int = int(current_phase()["weeks"]) if wl.season.is_format_mode() \
			else maxi(1, wl.season.total_weeks())
	wl.season.opt["trainScale"] = float(current_phase()["weeks"]) / train_weeks \
			* PlayerGenerator.param("training_faktor", 0.8)
	_set_game_bonus(wl.season)
	wl.season.opt["formSpan"] = PlayerGenerator.param("sf_spanne_split%d" % split, float(split))
	var region_of: Dictionary = {}
	for team: Team in wl.teams:
		region_of[team.short] = wl.league.region
	_set_region_scale(wl.season, region_of)


## Spielt die Schritte einer Liga in dieser Woche (siehe advance_week).
## resume_steps >= 0: angehaltene Woche mit so vielen offenen Schritten fortsetzen (GM2).
## Gibt 0 zurück, wenn die Woche fertig ist, sonst die offenen Schritte (vor einer eigenen
## Serie gehalten, Season.is_waiting).
func _play_league_week(wl: WorldLeague, weeks_left: int, resume_steps: int = -1) -> int:
	var s: Season = wl.season
	if s == null:
		return 0
	var remaining: int = s.remaining_steps()
	var steps: int = ceili(float(remaining) / maxi(1, weeks_left))
	if weeks_left <= 1 and s.is_format_mode():
		steps = 1000  # letzte Woche: alles zu Ende spielen (Schätzung kann zu niedrig sein)
	if resume_steps >= 0:
		steps = resume_steps
	while steps > 0 and not s.done:
		if not s.regular_done():
			s.play_week()
		else:
			s.play_playoff_round()
		if s.is_waiting():
			return steps
		steps -= 1
	if s.is_format_mode():
		if s.bracket != null:
			s.bracket.weeks_played += 1
		s.develop_world_week()
	if s.done:
		_finish_split(wl)
	return 0


## Tabelle des vorigen Splits dieses Jahres für Formate mit weiterlaufender Bilanz
## ("carry_groups"): [[Kürzel, Siege, Niederlagen, Maps +, Maps −], …] nach Tabelle.
func _carry_table(wl: WorldLeague, split: int) -> Array:
	var result: Array = []
	var kind: String = str((wl.format.get("regular", {}) as Dictionary).get("type", ""))
	if kind == "ranked_groups":
		# Gruppen nach der Platzierung des vorigen Splits (Split 1: Split 3 des Vorjahres).
		var prev: SplitRecord = wl.record_for(year, split - 1) if split > 1 else wl.record_for(year - 1, 3)
		if prev != null:
			for short: String in prev.final_ranking:
				result.append([short])
		return result
	if kind != "carry_groups":
		return result
	var r: SplitRecord = wl.record_for(year, split - 1)
	if r == null:
		return result
	for row: Dictionary in r.table:
		result.append([str(row["short"]), int(row["wins"]), int(row["losses"]), int(row["maps_won"]),
				int(row["maps_lost"])])
	return result


## Split vorbei: Ergebnis speichern und die Teams für den nächsten Split übernehmen.
func _finish_split(wl: WorldLeague) -> void:
	var s: Season = wl.season
	var r := SplitRecord.new()
	r.year = year
	r.split = int(current_phase()["split"])
	r.league_id = wl.id()
	r.format = wl.format
	r.champion = s.champion()
	r.champion_name = s.get_team(r.champion).team.name
	r.runner_up = s.runner_up()
	for t: SeasonTeam in s.standings():
		r.table.append({"short": t.short(), "name": t.team.name, "wins": t.wins, "losses": t.losses,
				"maps_won": t.maps_won, "maps_lost": t.maps_lost})
	var aw: Season.Awards = s.awards()
	var all_pro: Array[String] = []
	for sp: SeasonPlayer in aw.all_pro:
		all_pro.append(_player_label(s, sp))
	r.awards = {
		"mvp": _player_label(s, aw.mvp),
		"all_pro": all_pro,
		"rookie": _player_label(s, aw.rookie),
		"improved": _player_label(s, aw.improved),
		"improved_gain": aw.improved_gain,
	}
	r.final_ranking = _final_ranking(s)
	if s.is_format_mode() and ChampionshipPoints.has_league(wl.id()):
		r.points = s.split_points()
		r.points_total = s.points_totals()
	if s.is_format_mode() and s.format().has("qualification"):
		r.qualification = s.qualification_order()
	r.season = s
	wl.records.append(r)

	# Kopien übernehmen: Die Saison bleibt als Historie gespeichert und darf sich
	# später (Offseason, nächste Splits) nicht mitverändern.
	var next_teams: Array[Team] = []
	for t: SeasonTeam in s.teams:
		next_teams.append(t.team.copy())
	# Saisonform: Meister und Finalist gewinnen Moral, frühes Aus (erste Playoff-Runde)
	# kostet Moral. Wirkt in den nächsten Split bzw. das nächste Turnier.
	var first_round: Array[String] = []
	if s.is_format_mode():
		first_round = s.bracket_first_out()
	elif not s.playoffs.rounds.is_empty():
		for ser: Season.Series in s.playoffs.rounds[0].series:
			first_round.append(ser.b if ser.winner == ser.a else ser.a)
	for team: Team in next_teams:
		_morale_event(team, r.champion, r.runner_up, first_round)
	wl.teams = next_teams
	wl.season = null


## Platzierung nach dem Split (siehe SplitRecord.final_ranking).
static func _final_ranking(s: Season) -> Array[String]:
	if s.is_format_mode():
		return s.bracket_ranking()
	var table: Array[SeasonTeam] = s.standings()
	var order: Array[String] = []
	for t: SeasonTeam in table:
		order.append(t.short())
	var by_table := func(x: String, y: String) -> bool: return order.find(x) < order.find(y)
	var result: Array[String] = [s.playoffs.champion]
	var final_series: Season.Series = s.playoffs.rounds[PLAYOFF_ROUNDS - 1].series[0]
	result.append(final_series.b if final_series.winner == final_series.a else final_series.a)
	for round_index: int in [1, 0]:  # Halbfinal-, dann Viertelfinal-Verlierer
		var losers: Array[String] = []
		for sr: Season.Series in s.playoffs.rounds[round_index].series:
			losers.append(sr.b if sr.winner == sr.a else sr.a)
		var sorted: Array = RiftSim.stable_sort(losers, by_table)
		for short: Variant in sorted:
			result.append(str(short))
	for short: String in order:
		if not result.has(short):
			result.append(short)
	return result


## Startet ein internationales Turnier mit den Qualifizierten (siehe _entries_*).
## Die Teams kommen als Kopien ins Turnier und nach dem Turnier zurück in ihre Ligen.
func _start_tournament(tournament_id: String) -> void:
	var entries: Array[Tournament.Entry] = []
	match tournament_id:
		"mym":
			entries = _entries_mym()
		"worlds":
			entries = _entries_worlds()
		_:
			entries = _entries_by_slots(tournament_id)
	if entries.size() < 2:
		return
	var teams: Array[Team] = []
	for e: Tournament.Entry in entries:
		teams.append(_team_in_league(e.league_id, e.short))
	var t: Tournament = Tournament.create(tournament_id, year, sub_seed(world_seed, year, tournament_id, 0), teams, entries)
	t.engine.opt["trainScale"] = PlayerGenerator.param("training_faktor", 0.8)
	_set_game_bonus(t.engine)
	t.engine.opt["formSpan"] = PlayerGenerator.param("sf_spanne_" + tournament_id, 2.0)
	var region_of: Dictionary = {}
	for e: Tournament.Entry in entries:
		region_of[e.short] = e.region
	_set_region_scale(t.engine, region_of)
	tournaments.append(t)


## Spielbonus (05.12.2026) für Saisons und Turniere der Welt: je gespieltem Spiel
## spiel_bonus Trainingswochen, in Playoffs und international × spiel_bonus_druck.
func _set_game_bonus(s: Season) -> void:
	s.opt["gameBonus"] = PlayerGenerator.param("spiel_bonus", 0.1)
	s.opt["gameBonusMult"] = PlayerGenerator.param("spiel_bonus_druck", 1.5)


## Season Opener: je Liga so viele Teams, wie leagues.csv Plätze nennt, nach der
## Platzierung des vorigen Splits. Setzliste: alle Ersten in der Reihenfolge von
## leagues.csv, dann alle Zweiten usw.
func _entries_by_slots(tournament_id: String) -> Array[Tournament.Entry]:
	var split: int = _qualifying_split(tournament_id)
	var max_slots: int = 0
	for wl: WorldLeague in leagues:
		max_slots = maxi(max_slots, _slots(wl.league, tournament_id))
	var entries: Array[Tournament.Entry] = []
	for place: int in range(1, max_slots + 1):
		for wl: WorldLeague in leagues:
			if _slots(wl.league, tournament_id) < place:
				continue
			var ranking: Array[String] = _ranking(wl, split)
			if ranking.size() >= place:
				entries.append(_entry(wl, ranking[place - 1], place, "%s %d" % [wl.league.name, place], 0))
	return entries


## Mid-Year Masters (nach Split 2): Alle Ersten und der Zweite der Season-Opener-Siegerregion
## steigen direkt in die Bracket Stage ein (Stufe 1), die übrigen Zweiten spielen
## das Play-In (Stufe 0). Setzliste: Erste in der Reihenfolge von leagues.csv, dann
## der Bonus-Zweite, dahinter der Play-In-Sieger.
func _entries_mym() -> Array[Tournament.Entry]:
	var bonus: WorldLeague = _mym_bonus_league()
	var entries: Array[Tournament.Entry] = []
	for wl: WorldLeague in leagues:
		var ranking: Array[String] = _ranking(wl, 2)
		if wl.league.slots_mym >= 1 and ranking.size() >= 1:
			entries.append(_entry(wl, ranking[0], 1, "%s 1" % wl.league.name, 1))
	if bonus != null:
		var ranking: Array[String] = _ranking(bonus, 2)
		if ranking.size() >= 2:
			entries.append(_entry(bonus, ranking[1], 2, Terms.fill("%s 2 ({opener}-Bonus)") % bonus.league.name, 1))
	for wl: WorldLeague in leagues:
		var ranking: Array[String] = _ranking(wl, 2)
		if wl != bonus and wl.league.slots_mym >= 2 and ranking.size() >= 2:
			entries.append(_entry(wl, ranking[1], 2, "%s 2" % wl.league.name, 0))
	return entries


## Liga, deren Zweiter bei den Mid-Year Masters direkt in die Bracket Stage darf: die Region des
## Season-Opener-Siegers. Hat sie keinen zweiten Mid-Year-Masters-Platz (z. B. LBR), geht der
## Bonus an die Region des Season-Opener-Finalisten (bestätigt, siehe GDD).
## Gibt es in diesem Jahr kein Season Opener (z. B. alter Spielstand), bekommt ihn die
## erste Liga in leagues.csv mit zwei Mid-Year-Masters-Plätzen.
func _mym_bonus_league() -> WorldLeague:
	var regions: Array[String] = []
	var fs: Tournament = get_tournament(year, "opener")
	if fs != null and fs.done:
		regions.append(fs.champion_region())
		regions.append(fs.runner_up_region())
	for region: String in regions:
		for wl: WorldLeague in leagues:
			if wl.league.region == region and wl.league.slots_mym >= 2:
				return wl
	for wl: WorldLeague in leagues:
		if wl.league.slots_mym >= 2:
			return wl
	return null


## World Championship (nach Split 3): je Liga die Plätze aus leagues.csv, dazu der Mid-Year-Masters-Sieger
## (fest dabei, steigt direkt in die Swiss Stage ein) und ein Zusatzplatz für die
## Region des Mid-Year-Masters-Finalisten. Der Mid-Year-Masters-Sieger zählt in seiner Liga nicht mit: Ist er
## dort ohnehin qualifiziert, rückt der Nächste nach. Der Zusatzplatz geht an den
## Nächstplatzierten der Zweitregion. Wer ins Play-In muss, steht im Preset
## ("play_in": Liga -> Platz). Setzliste: Mid-Year-Masters-Sieger, dann alle Ersten, Zweiten,
## Dritten in der Reihenfolge von leagues.csv, dann der Zusatzplatz.
func _entries_worlds() -> Array[Tournament.Entry]:
	var play_in: Dictionary = (Tournament.PRESETS["worlds"] as Dictionary).get("play_in", {})
	var mym: Tournament = get_tournament(year, "mym")
	var mym_winner: String = ""
	var extra_league: String = ""
	var entries: Array[Tournament.Entry] = []
	if mym != null and mym.done:
		mym_winner = mym.champion
		var we: Tournament.Entry = mym.entry_of(mym_winner)
		var re: Tournament.Entry = mym.entry_of(mym.runner_up())
		extra_league = re.league_id if re != null else ""
		var wl_w: WorldLeague = get_league(we.league_id) if we != null else null
		if wl_w != null:
			entries.append(_entry(wl_w, mym_winner, 0, Terms.fill("{mym}-Sieger (%s)") % wl_w.league.name, 1))
	var qualified: Dictionary = {}  # Liga-Id -> Array[String]
	var max_slots: int = 0
	for wl: WorldLeague in leagues:
		var list: Array[String] = _ranking(wl, 3)
		list.erase(mym_winner)
		qualified[wl.id()] = list.slice(0, wl.league.slots_worlds)
		max_slots = maxi(max_slots, wl.league.slots_worlds)
	for place: int in range(1, max_slots + 1):
		for wl: WorldLeague in leagues:
			var list: Array = qualified[wl.id()]
			if list.size() < place:
				continue
			var stage: int = 0 if int(play_in.get(wl.id(), 0)) == place else 1
			entries.append(_entry(wl, list[place - 1], place, "%s %d" % [wl.league.name, place], stage))
	var wl_extra: WorldLeague = get_league(extra_league)
	if wl_extra != null:
		var list: Array[String] = _ranking(wl_extra, 3)
		list.erase(mym_winner)
		var taken: Array = qualified[wl_extra.id()]
		for short: String in list:
			if not taken.has(short):
				entries.append(_entry(wl_extra, short, taken.size() + 1,
						Terms.fill("%s %d ({mym}-Zusatzplatz)") % [wl_extra.league.name, taken.size() + 1], 1))
				break
	return entries


## Platzierung einer Liga in einem Split dieses Jahres (leer, wenn nicht gespielt).
func _ranking(wl: WorldLeague, split: int) -> Array[String]:
	var r: SplitRecord = wl.record_for(year, split)
	var result: Array[String] = []
	if r != null:
		result.assign(r.qualification if not r.qualification.is_empty() else r.final_ranking)
	return result


func _entry(wl: WorldLeague, short: String, place: int, label: String, stage: int) -> Tournament.Entry:
	var e := Tournament.Entry.new()
	e.short = short
	var team: Team = _team_in_league(wl.id(), short)
	e.name = team.name if team != null else short
	e.region = wl.league.region
	e.league_id = wl.id()
	e.label = label
	e.place = place
	e.stage = stage
	return e


## Aktueller Stand eines Teams in seiner Liga, oder null.
func _team_in_league(league_id: String, short: String) -> Team:
	var wl: WorldLeague = get_league(league_id)
	if wl == null:
		return null
	for team: Team in wl.teams:
		if team.short == short:
			return team
	return null


# --- Offseason ---------------------------------------------------------------

## Offseason (erste Offseason-Woche), Reihenfolge laut GDD:
## 1. Chronik und Schnappschuss aller Spieler (vor der Alterung).
## 2. Alterung aller Spieler (Teams, dann Vereinslose), Alter + 1.
## 3. Rücktritte (Chance nach Alter, siehe PlayerGenerator.retire_chance).
## 4. Rookies je Region: so viele wie Rücktritte aus Kadern plus rookie_extra
##    (aufgerundet; Rücktritte Vereinsloser zählen seit V7b nicht, _rookies_for_pool); die
##    ersten auf den Rollen der Zurückgetretenen, der Rest auf zufälligen Rollen.
##    Alle kommen in den Pool der Vereinslosen.
## 5. Behelf bis zu Transfers und KI-Managern: Für jeden zurückgetretenen
##    Stammspieler rückt der beste Vereinslose seiner Region auf dieser Rolle nach.
##    Sanfte Regel Spielerinnen: Hat die Rolle in der Region (Teams und vereinslos)
##    weniger als spielerinnen_min_je_rolle Spielerinnen, wird das Talent eine
##    Spielerin. Es kommen keine zusätzlichen Talente dazu (keine Quote).
## Jeder Schritt hat seinen eigenen Zufall (fester Unter-Seed je Jahr).
func _run_offseason() -> void:
	var rec := YearRecord.new()
	rec.year = year
	for wl: WorldLeague in leagues:
		var champs: Array[String] = []
		for split: int in range(1, 4):
			var r: SplitRecord = wl.record_for(year, split)
			champs.append(r.champion if r != null else "")
		rec.champions[wl.id()] = champs
	for t: Tournament in tournaments:
		if t.year == year and t.done:
			rec.tournament_winners[t.id] = t.champion
	rec.snapshot = _snapshot()
	var starters_before: Array[String] = []
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for role: String in RiftSim.ROLES:
				var s: Player = team.get_player(role)
				starters_before.append("%s|%s|%s" % [team.short, role, s.display_name() if s != null else ""])
	rec.transfers["starter_vorher"] = starters_before
	for key: Variant in window_stats:
		rec.transfers[key] = window_stats[key]
	window_stats = {}
	year_records.append(rec)
	# Chemistry-Abbau (V8b): Jede Team-Chemistry geht um chem_offseason_abbau Richtung 50
	# zurück (zusätzlich zum Abzug für neue Starter in Woche 6).
	var chem_decay: float = MarketRules.param("chem_offseason_abbau", 0.0) if MarketRules.is_ready() else 0.0
	if chem_decay > 0.0:
		for wl: WorldLeague in leagues:
			for team: Team in wl.teams:
				team.chemistry += (50.0 - team.chemistry) * chem_decay
	# Finanzen und Reputation (Schritt V2) vor der Alterung: Grundlage ist die
	# abgelaufene Spielzeit. Ohne Zufall, ohne Wirkung auf den Sport.
	if MarketRules.is_ready():
		_book_finances(rec)
		_update_reputation()
	if not PlayerGenerator.is_ready():
		push_warning("World: Generator-Daten fehlen, Offseason ohne Alterung, Rücktritte und Rookies.")
		return

	var aging_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:aging", 0))
	var retire_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:retire", 0))
	var rookie_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:rookies", 0))
	var name_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:names", 0))

	# 2. Alterung. Junge Spieler im Team bekommen den Reife-Schub (V6c, ohne Zufall).
	var reife_bis: int = int(PlayerGenerator.param("reife_schub_bis", 23))
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				var young: bool = p.age <= reife_bis
				var ovr_before: float = p.overall()
				PlayerGenerator.age_player(p, aging_rng)
				if young:
					PlayerGenerator.youth_growth(p)
					_count(rec.transfers, "reife_n", 1)
					_count(rec.transfers, "reife_ovr10", roundi((p.overall() - ovr_before) * 10.0))
	var snap_ovr: Dictionary = {}
	for row: Array in rec.snapshot:
		snap_ovr[str(row[0])] = float(row[5])
	var team_delta: float = 0.0
	var team_n: int = 0
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				team_delta += p.overall() - float(snap_ovr.get(p.display_name(), p.overall()))
				team_n += 1
	rec.transfers["alterung_team_n"] = team_n
	rec.transfers["alterung_team_ovr10"] = roundi(team_delta * 10.0)
	# Vereinslose (Schritt V6): Wer mindestens ein Jahr ohne Vertrag war, bekommt nur
	# fa_reife_faktor der Reife und verliert Werte (PlayerGenerator.free_agent_decline).
	# Form zurück zur Mitte (Saisonform: Reset nach der World Championship), Teams und Vereinslose; Team-
	# Moral auf 0.
	var form_rest: float = PlayerGenerator.param("form_offseason_rest", 0.0)
	var form_center: float = float(RiftSim.DEFAULTS["formCenter"])
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			team.morale = 0.0
			for p: Player in team.players:
				if p.has_form():
					p.form = form_center + (p.form - form_center) * form_rest
	for region: String in regions():
		for p: Player in free_agents_in(region):
			if p.has_form():
				p.form = form_center + (p.form - form_center) * form_rest
	# Junge Vereinslose (bis fa_jung_bis) verlieren nichts, sondern wachsen über SoloQ.
	var fa_young_until: int = int(PlayerGenerator.param("fa_jung_bis", 21))
	for region: String in regions():
		for p: Player in free_agents_in(region):
			var free_years: int = year - p.free_since if p.free_since > 0 else 0
			var before_ovr: float = p.overall()
			var young_fa: bool = p.age <= fa_young_until
			PlayerGenerator.age_player(p, aging_rng,
					PlayerGenerator.param("fa_reife_faktor", 0.25) if free_years >= 1 and not young_fa else 1.0)
			if young_fa:
				PlayerGenerator.soloq_growth(p)
				_count(rec.transfers, "soloq_n", 1)
				_count(rec.transfers, "soloq_ovr10", roundi((p.overall() - before_ovr) * 10.0))
			else:
				PlayerGenerator.free_agent_decline(p, free_years)
			var group: String = str(mini(free_years, 3))
			_count(rec.transfers, "alterung_frei_n|" + group, 1)
			_count(rec.transfers, "alterung_frei_ovr10|" + group, roundi((p.overall() - before_ovr) * 10.0))

	# 3. Rücktritte (Spieler verlassen Kader bzw. Pool)
	var vacancies: Array[Dictionary] = []  # {"team", "league", "role", "name", "starter"}
	var retired_roles: Dictionary = {}  # Region -> Array[String]
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			var gone: Array[Player] = []
			for p: Player in team.players:
				rec.players_before += 1
				if _retires(p, retire_rng):
					rec.retired.append(_retired_entry(p, team.short, wl.league.region))
					_remember_retired(p, wl.league.region, team.short)
					vacancies.append({"team": team, "league": wl, "role": p.role, "name": p.display_name(),
						"starter": team.is_starter(p)})
					_add_role(retired_roles, wl.league.region, p.role)
					gone.append(p)
			for p: Player in gone:
				_remove_from_team(team, p)
	for region: String in regions():
		var stay: Array[Player] = []
		for p: Player in free_agents_in(region):
			rec.players_before += 1
			if _retires(p, retire_rng):
				rec.retired.append(_retired_entry(p, "", region))
				_remember_retired(p, region, "")
				if _rookies_for_pool():
					_add_role(retired_roles, region, p.role)
			else:
				stay.append(p)
		free_agents[region] = stay
	var pool_before: Array[String] = []
	for region: String in regions():
		for p: Player in free_agents_in(region):
			pool_before.append(p.display_name())
	rec.transfers["pool_alt"] = pool_before

	# 4. Rookies
	var used: Dictionary = _used_names()
	var allow_female: bool = settings == null or settings.spielerinnen
	for region: String in regions():
		var roles: Array = retired_roles.get(region, [])
		var count: int = _rookie_count(region, roles.size())
		var women_min: int = int(PlayerGenerator.param("spielerinnen_min_je_rolle", 3))
		for i: int in count:
			var role: String = roles[i] if i < roles.size() else RiftSim.ROLES[rookie_rng.int_range(0, 4)]
			var female: bool = allow_female and _count_women(region, role) < women_min
			_add_rookie(rec, region, role, female, allow_female, rookie_rng, name_rng, used)

	# 4a. Comebacks (V8e): Zurückgetretene der letzten Jahre kommen selten zurück, als
	# Vereinslose vor dem Transferfenster. Nach den Rookies, damit deren Zahl gleich bleibt.
	_comebacks(rec)

	# 4b. Vertragsende (Schritt V4): auslaufende Verträge, Angebot des Teams im
	# Gehaltsrahmen, Entscheidung des Spielers. Wer geht, wird vereinslos und hinterlässt
	# eine Lücke wie ein Rücktritt.
	var limits: Dictionary = {}
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			limits[team.short] = _payroll_limit(team, rec)
	if MarketRules.is_ready():
		_expire_contracts(rec, vacancies, limits, _season_performance(), _season_games())

	# 5. Kader: Für jeden zurückgetretenen oder gegangenen Starter rückt der beste Ersatz
	# derselben Rolle aus dem eigenen Kader nach. Verpflichtet wird erst in den
	# Transferrunden (Wochen 2–5, Schritt V5); die Notfallregel in Woche 6 sorgt dafür,
	# dass am Ende jede Rolle besetzt ist und jeder Kader 6–8 Spieler hat.
	for v: Dictionary in vacancies:
		var team: Team = v["team"]
		var role: String = v["role"]
		var own: Player = null
		for p: Player in team.players:
			if p.role == role and (own == null or p.overall() > own.overall()):
				own = p
		if own != null:
			if v["starter"]:
				team.lineup[role] = own
			rec.promoted.append({"name": own.display_name(), "team": team.short, "role": role, "for": v["name"],
				"aus": "Kader"})

	# 7. Markt (eigener Zufall): neue Spieler bekommen REP, PRO und Residenz; alle aktiven
	# Spieler sind ein Jahr länger in ihrer Region.
	_offseason_market()


# --- Markt (Schritt V1) ---------------------------------------------------------

## Erzeugt fehlende Markt-Werte (Reputation, Professionalität, Residenz, Verträge,
## Team-Reputation, Budget, Vorstandsprofil) mit eigenem Zufall. Werte aus den CSVs
## bleiben. Wird beim Anlegen der Welt und beim Laden alter Spielstände aufgerufen;
## ändert nichts an der Simulation.
func init_market_data() -> void:
	if not MarketRules.is_ready():
		push_warning("World: Markt-Daten fehlen (market.csv, boards.csv), keine Verträge erzeugt.")
		return
	var rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "markt:start", 0))
	var min_years: int = int(MarketRules.param("vertrag_min", 1))
	var max_years: int = int(MarketRules.param("vertrag_max", 3))
	for wl: WorldLeague in leagues:
		var region: String = wl.league.region
		var natives: PackedStringArray = PlayerGenerator.region_languages(region)
		var league_avg: float = 0.0
		for team: Team in wl.teams:
			league_avg += team.overall()
		league_avg /= maxi(1, wl.teams.size())
		for team: Team in wl.teams:
			for p: Player in team.players:
				_fill_player_market(p, wl.league.tier, region, natives, rng)
			if team.reputation < 0:
				team.reputation = MarketRules.initial_team_reputation(team.overall(), league_avg, wl.league.tier)
			if team.budget < 0:
				team.budget = MarketRules.initial_budget(wl.league, team.reputation)
			# Gestaffelte Laufzeiten: je Team 1, 2 und 3 Jahre, der Rest zufällig, gemischt
			var lengths: Array[String] = []
			for i: int in team.players.size():
				var years: int = min_years + (i % (max_years - min_years + 1)) if i < (max_years - min_years + 1) \
						else rng.int_range(min_years, max_years)
				lengths.append(str(years))
			lengths = Tournament.shuffled(lengths, rng)
			for i: int in team.players.size():
				var p: Player = team.players[i]
				if p.contract == null:
					p.contract = MarketRules.initial_contract(p, team.short, year, int(lengths[i]), rng, region)
					p.contract.salary = SalaryRules.clamp_salary(p, region, p.contract.salary)
				else:
					_complete_contract(p, team.short, region)
		var budget_avg: float = 0.0
		for team: Team in wl.teams:
			budget_avg += team.budget
		budget_avg /= maxi(1, wl.teams.size())
		for team: Team in wl.teams:
			if team.board.is_empty():
				team.board = MarketRules.pick_board(team, budget_avg, rng)
	for region: String in regions():
		var natives: PackedStringArray = PlayerGenerator.region_languages(region)
		for p: Player in free_agents_in(region):
			_fill_player_market(p, 0, region, natives, rng)


## REP, PRO und Residenz für einen Spieler, nur wo sie fehlen. tier 0 = vereinslos.
func _fill_player_market(p: Player, tier: int, region: String, natives: PackedStringArray, rng: RiftSim.Rng) -> void:
	if p.reputation < 0:
		p.reputation = MarketRules.initial_reputation(p, tier, rng)
	if p.professionalism < 0:
		p.professionalism = MarketRules.initial_professionalism(rng)
	if p.region_years.is_empty():
		var native: bool = false
		for language: String in p.languages:
			if natives.has(language):
				native = true
		p.region_years[region] = int(MarketRules.param("residenz_jahre", 4)) if native \
				else int(MarketRules.param("residenz_import_start", 2))


## Vertrag aus der CSV ergänzen (Startjahr, Gehalt, Buyout, wenn sie fehlen).
func _complete_contract(p: Player, team_short: String, region: String = "") -> void:
	var c: Contract = p.contract
	c.team = team_short
	if c.start_year <= 0:
		c.start_year = year
	if c.end_year < c.start_year:
		c.end_year = c.start_year
	if c.salary < 0:
		c.salary = MarketRules.round_to(MarketRules.salary_demand(p, region), MarketRules.param("gehalt_runden", 1000))
	if c.buyout < 0:
		c.buyout = MarketRules.buyout_for(p, c.years(), region)


# --- Finanzen und Reputation (Schritt V2) -------------------------------------

## Jährliche Buchung je Team (Entscheidung 5): Sponsoren + Preisgeld − Gehälter −
## Staff (Head Coach). Preisgeld: Liga-Platz je Split (final_ranking), Platz bei
## Season Opener, Mid-Year Masters und World Championship. Kein Minus: Fällt das Budget unter 0, gleicht der
## Vorstand bis 0 aus (Zuschuss). Rücklage-Obergrenze: Liegt das Budget danach über
## ruecklage_faktor (je Vorstandsprofil) × Jahresausgaben, entnimmt der Vorstand den
## Rest als Gewinn (Entnahme).
func _book_finances(rec: YearRecord) -> void:
	var tournament_prize: Dictionary = {}  # Kürzel -> €
	for t: Tournament in tournaments:
		if t.year != year or not t.done:
			continue
		var places: Array[String] = t.placements()
		for i: int in places.size():
			tournament_prize[places[i]] = int(tournament_prize.get(places[i], 0)) + MarketRules.prize(t.id, i + 1)
	for wl: WorldLeague in leagues:
		var league_prize: Dictionary = {}
		for split: int in range(1, 4):
			var r: SplitRecord = wl.record_for(year, split)
			if r == null:
				continue
			for i: int in r.final_ranking.size():
				league_prize[r.final_ranking[i]] = int(league_prize.get(r.final_ranking[i], 0)) \
						+ MarketRules.league_prize(wl.league, i + 1)
		# Salary Cap (V9): Cap-Summe und Luxussteuer je Team, Umverteilung an die Teams
		# zwischen Untergrenze und Schwelle (zu gleichen Teilen).
		var region: String = wl.league.region
		var cap_of: Dictionary = {}
		var tax_of: Dictionary = {}
		var tax_total: int = 0
		var receivers: Array[String] = []
		if SalaryRules.has_cap(region):
			for team: Team in wl.teams:
				var entries: Array = []
				for p: Player in team.players:
					if p.contract != null:
						entries.append([p, p.contract.salary])
				var total: int = SalaryRules.cap_sum(entries, region, year)
				cap_of[team.short] = total
				tax_of[team.short] = SalaryRules.tax_for(region, total)
				tax_total += int(tax_of[team.short])
				if total >= SalaryRules.floor_value(region) and total <= SalaryRules.threshold(region):
					receivers.append(team.short)
		var share: int = tax_total / receivers.size() if not receivers.is_empty() else 0
		for team: Team in wl.teams:
			var before: int = team.budget
			var sponsors: int = MarketRules.sponsor_income(team, wl.league)
			var prize_money: int = int(league_prize.get(team.short, 0)) + int(tournament_prize.get(team.short, 0))
			var salaries: int = 0
			for p: Player in team.players:
				if p.contract != null:
					salaries += p.contract.salary
			var staff: int = MarketRules.coach_cost(team.coach)
			var tax: int = int(tax_of.get(team.short, 0))
			var received: int = share if receivers.has(team.short) else 0
			var after: int = before + sponsors + prize_money - salaries - staff - tax + received
			var subsidy: int = 0
			if after < 0:
				subsidy = -after
				after = 0
			var withdrawal: int = 0
			var cap: int = roundi(MarketRules.reserve_factor(team.board) * (salaries + staff))
			if after > cap:
				withdrawal = after - cap
				after = cap
			team.budget = after
			rec.finances[team.short] = {"vorher": before, "sponsoren": sponsors, "preisgeld": prize_money,
				"gehaelter": salaries, "staff": staff, "zuschuss": subsidy, "entnahme": withdrawal, "nachher": after}
			if SalaryRules.has_cap(region):
				rec.finances[team.short]["steuer"] = tax
				rec.finances[team.short]["umverteilung"] = received
				rec.finances[team.short]["cap_summe"] = int(cap_of.get(team.short, 0))


## Reputation des Jahres (Entscheidung 6). Spieler: Leistungs-REP = Grundwert aus OVR,
## Liga und Erfahrung + Erfolge des Jahres (Titel, Finale, Awards, internationale
## Turniere, gedeckelt), Annäherung 30 %. Teams: Grundwert + Platzierungen der Splits
## + internationale Erfolge. Erfolge zählen auch in der Karriere (honors).
## Titel (Entscheidung 06.12.2026): Es zählt der Kader zum Zeitpunkt des Titels (aus der
## gespeicherten Saison bzw. Turnier-Engine). Spieler mit Einsatz bekommen Titel und
## REP-Bonus, Spieler ohne Einsatz nur den Titel mit dem Zusatz "_ohne_einsatz" (zählt
## nicht für den Legendenstatus). Fehlt die Saison, gilt der Kader am Jahresende.
func _update_reputation() -> void:
	var player_bonus: Dictionary = {}  # "Team|Gamertag", "Team|*" oder "@Gamertag" -> Bonus
	var team_bonus: Dictionary = {}  # Kürzel -> Bonus
	var honors: Dictionary = {}  # "Team|Gamertag", "Team|*" oder "@Gamertag" -> Array[String]
	for wl: WorldLeague in leagues:
		var place_bonus: Dictionary = {}
		for split: int in range(1, 4):
			var r: SplitRecord = wl.record_for(year, split)
			if r == null:
				continue
			for i: int in r.final_ranking.size():
				place_bonus[r.final_ranking[i]] = float(place_bonus.get(r.final_ranking[i], 0.0)) \
						+ MarketRules.team_place_bonus(i + 1) / 3.0
			_add_roster_bonus(player_bonus, honors, r.season, r.champion, MarketRules.param("rep_bonus_liga_titel", 6), "liga_titel")
			_add_roster_bonus(player_bonus, honors, r.season, r.runner_up, MarketRules.param("rep_bonus_liga_finale", 2), "")
			_add_award(player_bonus, honors, str(r.awards.get("mvp", "")), MarketRules.param("rep_bonus_mvp", 6), "mvp")
			for label: Variant in r.awards.get("all_pro", []):
				_add_award(player_bonus, honors, str(label), MarketRules.param("rep_bonus_all_pro", 3), "all_pro")
			_add_award(player_bonus, honors, str(r.awards.get("rookie", "")), MarketRules.param("rep_bonus_rookie", 3), "")
		for short: Variant in place_bonus:
			team_bonus[short] = float(team_bonus.get(short, 0.0)) + float(place_bonus[short])
	for t: Tournament in tournaments:
		if t.year != year or not t.done:
			continue
		var places: Array[String] = t.placements()
		for i: int in places.size():
			var bonus: float = MarketRules.param("rep_bonus_teilnahme", 1)
			var honor: String = ""
			if i == 0:
				honor = t.id
				bonus += MarketRules.param("rep_bonus_%s_sieg" % t.id, 0)
			elif i == 1:
				bonus += MarketRules.param("rep_bonus_%s_finale" % t.id, 0)
			elif i <= 3 and t.id == "worlds":
				bonus += MarketRules.param("rep_bonus_worlds_halbfinale", 0)
			_add_roster_bonus(player_bonus, honors, t.engine, places[i], bonus, honor)
			team_bonus[places[i]] = float(team_bonus.get(places[i], 0.0)) + bonus

	var cap: float = MarketRules.param("rep_bonus_max", 25)
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				var own: String = team.short + "|" + p.display_name()
				var all: String = team.short + "|*"
				var tag: String = "@" + p.display_name()
				var season: Dictionary = {}
				for key: String in [all, own, tag]:
					for honor: Variant in honors.get(key, []):
						p.honors[honor] = int(p.honors.get(honor, 0)) + 1
						if not str(honor).ends_with("_ohne_einsatz"):
							season[str(honor)] = int(season.get(str(honor), 0)) + 1
				var bonus: float = minf(cap, float(player_bonus.get(all, 0.0)) + float(player_bonus.get(own, 0.0))
						+ float(player_bonus.get(tag, 0.0)))
				var target: float = MarketRules.base_reputation(p, wl.league.tier) + bonus
				var rep_before: int = maxi(0, p.reputation)
				p.reputation = MarketRules.next_reputation(maxi(0, p.reputation), clampf(target, 1.0, 99.0),
						TraitRules.reputation_growth_factor(p), MarketRules.is_legend(p))
				_note_season(p, season, p.reputation - rep_before)
			var team_target: float = MarketRules.param("team_rep_basis", 50) + (MarketRules.param("team_rep_tier1", 10)
					if wl.league.tier == 1 else 0.0) + float(team_bonus.get(team.short, 0.0))
			team.reputation = MarketRules.next_reputation(maxi(0, team.reputation), clampf(team_target, 1.0, 99.0), 1.0, false)
	for region: String in regions():
		for p: Player in free_agents_in(region):
			# Titel des Jahres, auch wenn der Spieler inzwischen vereinslos ist (REP ohne Bonus wie bisher)
			var season: Dictionary = {}
			for honor: Variant in honors.get("@" + p.display_name(), []):
				p.honors[honor] = int(p.honors.get(honor, 0)) + 1
				if not str(honor).ends_with("_ohne_einsatz"):
					season[str(honor)] = int(season.get(str(honor), 0)) + 1
			var rep_before: int = maxi(0, p.reputation)
			p.reputation = MarketRules.next_reputation(maxi(0, p.reputation),
					clampf(MarketRules.base_reputation(p, 0), 1.0, 99.0), TraitRules.reputation_growth_factor(p),
					MarketRules.is_legend(p))
			_note_season(p, season, p.reputation - rep_before)


## Erfolge der gebuchten Saison am Spieler (V9): season_honors, rep_change und
## Titelpunkte des Jahres (für Gehaltsanstieg und Star-Rabatt); alte Titelpunkte (älter
## als 5 Jahre) fallen weg.
func _note_season(p: Player, season: Dictionary, rep_delta: int) -> void:
	p.season_honors = season
	p.rep_change = rep_delta
	var points: int = SalaryRules.points_for(season)
	if points > 0:
		p.title_points[str(year)] = points
	for key: Variant in p.title_points.keys():
		if int(key) <= year - 5:
			p.title_points.erase(key)


static func _add_bonus(bonus: Dictionary, honors: Dictionary, key: String, value: float, honor: String) -> void:
	bonus[key] = float(bonus.get(key, 0.0)) + value
	if not honor.is_empty():
		if not honors.has(key):
			honors[key] = []
		(honors[key] as Array).append(honor)


## Titel bzw. Platzierung eines Teams an den Kader zum Zeitpunkt des Wettbewerbs:
## mit Einsatz (mindestens ein Spiel) Bonus und Titel, ohne Einsatz nur der Titel mit
## Zusatz "_ohne_einsatz". Ohne gespeicherte Saison: ganzer Kader am Jahresende ("|*").
static func _add_roster_bonus(bonus: Dictionary, honors: Dictionary, season: Season, short: String,
		value: float, honor: String) -> void:
	var st: SeasonTeam = season.get_team(short) if season != null else null
	if st == null:
		_add_bonus(bonus, honors, short + "|*", value, honor)
		return
	for sp: SeasonPlayer in st.players:
		var key: String = "@" + sp.player.display_name()
		if sp.games > 0:
			_add_bonus(bonus, honors, key, value, honor)
		elif not honor.is_empty():
			_add_bonus(bonus, honors, key, 0.0, honor + "_ohne_einsatz")


## Auszeichnung aus einem Text "Gamertag (KÜRZEL)".
static func _add_award(bonus: Dictionary, honors: Dictionary, label: String, value: float, honor: String) -> void:
	var open: int = label.rfind(" (")
	if open < 0 or not label.ends_with(")"):
		return
	var tag: String = label.substr(0, open)
	var short: String = label.substr(open + 2, label.length() - open - 3)
	_add_bonus(bonus, honors, short + "|" + tag, value, honor)


## Offseason-Teil des Markts (siehe _run_offseason, Schritt 7).
func _offseason_market() -> void:
	if not MarketRules.is_ready():
		return
	var rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:markt", 0))
	var rookie_years: int = int(MarketRules.param("rookie_vertrag", 2))
	for wl: WorldLeague in leagues:
		var region: String = wl.league.region
		var natives: PackedStringArray = PlayerGenerator.region_languages(region)
		for team: Team in wl.teams:
			for p: Player in team.players:
				_fill_player_market(p, wl.league.tier, region, natives, rng)
				# Sicherheitsnetz: Wer im Kader ohne gültigen Vertrag steht (sollte seit V4
				# nicht vorkommen), bekommt einen Rookie-Vertrag zur Forderung.
				if p.contract == null or p.contract.end_year <= year:
					p.contract = MarketRules.contract_at_demand(p, team.short, year + 1, rookie_years, region)
					p.contract.salary = SalaryRules.clamp_salary(p, region, p.contract.salary)
				p.region_years[region] = int(p.region_years.get(region, 0)) + 1
	for region: String in regions():
		var natives: PackedStringArray = PlayerGenerator.region_languages(region)
		for p: Player in free_agents_in(region):
			_fill_player_market(p, 0, region, natives, rng)
			p.region_years[region] = int(p.region_years.get(region, 0)) + 1
			if p.free_since <= 0:
				p.free_since = year


# --- Kader (Schritt V3) ----------------------------------------------------------

## Füllt alle Kader auf mindestens kader_min (market.csv). Beim Anlegen der Welt
## (with_market = false) ohne Verträge, die erzeugt danach init_market_data; beim
## Laden alter Spielstände (with_market = true) mit REP, PRO und Vertrag. Eigener
## Zufall (fester Unter-Seed), damit sich nichts anderes verschiebt.
func ensure_rosters(with_market: bool) -> void:
	if not PlayerGenerator.is_ready():
		return
	var rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "kader:start", 0))
	var name_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "kader:start:namen", 0))
	var market_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "kader:start:markt", 0)) if with_market else null
	var used: Dictionary = _used_names()
	var allow_female: bool = settings == null or settings.spielerinnen
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			_fill_roster(team, wl, null, rng, name_rng, market_rng, used, allow_female, year)


## Kader auf mindestens kader_min auffüllen. rec null: nichts in der Chronik. limits:
## Gehaltsrahmen je Team (leer = ohne Rahmen, z. B. beim Anlegen der Welt).
func _fill_roster(team: Team, wl: WorldLeague, rec: YearRecord, rng: RiftSim.Rng, name_rng: RiftSim.Rng,
		market_rng: RiftSim.Rng, used: Dictionary, allow_female: bool, first_year: int, limits: Dictionary = {}) -> void:
	var minimum: int = int(MarketRules.param("kader_min", 6))
	var maximum: int = int(MarketRules.param("kader_max", 8))
	while team.players.size() < mini(minimum, maximum):
		var role: String = _needed_role(team)
		var signed: Player = _sign_free_agent(team, wl, role, rec, rng, name_rng, market_rng, used, allow_female,
				first_year, _payroll_room(team, limits))
		if rec != null:
			rec.promoted.append({"name": signed.display_name(), "team": team.short, "role": role, "for": "",
				"aus": "vereinslos"})


## Rolle, auf der ein Team am dringendsten Ersatz braucht: die mit den wenigsten
## Spielern; bei Gleichstand die, deren Starter am ältesten ist (wahrscheinlich der
## nächste Rücktritt), dann die Reihenfolge TOP bis SUP.
static func _needed_role(team: Team) -> String:
	var best_role: String = ""
	var best_count: int = 0
	var best_age: int = -1
	for role: String in RiftSim.ROLES:
		var count: int = 0
		for p: Player in team.players:
			if p.role == role:
				count += 1
		var starter: Player = team.get_player(role)
		var age: int = starter.age if starter != null else 99
		if best_role.is_empty() or count < best_count or (count == best_count and age > best_age):
			best_role = role
			best_count = count
			best_age = age
	return best_role


## Verpflichtet einen Vereinslosen der Region auf einer Rolle: den besten (höchster
## OVR), dessen Forderung in den Gehaltsrahmen passt (room, −1 = ohne Rahmen); passt
## keiner, den günstigsten; gibt es keinen, ein neues Talent. Mit market_rng bekommt er
## fehlende REP, PRO, Residenz und einen Rookie-Vertrag zur Forderung (Behelf bis V5).
func _sign_free_agent(team: Team, wl: WorldLeague, role: String, rec: YearRecord, rng: RiftSim.Rng,
		name_rng: RiftSim.Rng, market_rng: RiftSim.Rng, used: Dictionary, allow_female: bool,
		first_year: int, room: int = -1) -> Player:
	var region: String = wl.league.region
	var best: Player = null
	var cheapest: Player = null
	for p: Player in free_agents_in(region):
		if p.role != role:
			continue
		var demand: float = MarketRules.salary_demand(p, region)
		if room < 0 or demand <= room:
			if best == null or p.overall() > best.overall():
				best = p
		if cheapest == null or demand < MarketRules.salary_demand(cheapest, region):
			cheapest = p
	if best == null:
		best = cheapest
	if best == null:
		best = _add_rookie(rec, region, role, false, allow_female, rng, name_rng, used)
	(free_agents[region] as Array).erase(best)
	best.team_short = team.short
	best.free_since = 0
	MoraleRules.reset_for_new_team(best)
	if market_rng != null and MarketRules.is_ready():
		_fill_player_market(best, wl.league.tier, region, PlayerGenerator.region_languages(region), market_rng)
		best.contract = MarketRules.contract_at_demand(best, team.short, first_year, int(MarketRules.param("rookie_vertrag", 2)),
				region)
		best.contract.salary = SalaryRules.clamp_salary(best, region, best.contract.salary)
	team.players.append(best)
	if rec != null:
		_log_transfer(rec.transfers, best, "", team.short, 0, best.contract.salary if best.contract != null else 0, "notfall")
	return best


# --- Vertragsende und Verlängerung (Schritt V4) -----------------------------------

## Gehaltsrahmen fürs nächste Jahr: (Einnahmen des Jahres − Staff) × gehalt_budget_anteil
## + Budget × gehalt_ruecklage_anteil; mit Zuschuss im Jahr × spar_faktor_zuschuss.
## Ohne Bilanz (z. B. Markt-Daten fehlen): ohne Rahmen (−1).
func _payroll_limit(team: Team, rec: YearRecord) -> int:
	var f: Dictionary = rec.finances.get(team.short, {}) if rec != null else {}
	if f.is_empty():
		return -1
	var income: float = int(f["sponsoren"]) + int(f["preisgeld"]) + int(f.get("umverteilung", 0)) - int(f.get("steuer", 0))
	var limit: float = (income - int(f["staff"])) * MarketRules.param("gehalt_budget_anteil", 0.8) \
			+ maxi(0, team.budget) * MarketRules.param("gehalt_ruecklage_anteil", 0.15)
	if int(f["zuschuss"]) > 0:
		limit *= MarketRules.param("spar_faktor_zuschuss", 0.85)
	return maxi(0, roundi(limit))


## Gehaltssumme fürs nächste Jahr: alle Verträge, die über dieses Jahr hinaus laufen.
func _committed_payroll(team: Team) -> int:
	var total: int = 0
	for p: Player in team.players:
		if p.contract != null and p.contract.end_year > year:
			total += p.contract.salary
	return total


# --- Gehaltsregeln (Schritt V9) ------------------------------------------------------

## Gehälter eines Teams für die Cap-Summe: [[Player, Gehalt], …]. next_season: nur Verträge,
## die über dieses Jahr hinaus laufen (Offseason, Hauptfenster); sonst die laufenden.
func _cap_entries(team: Team, next_season: bool, exclude: Player = null) -> Array:
	var entries: Array = []
	for p: Player in team.players:
		if p == exclude or p.contract == null:
			continue
		if next_season and p.contract.end_year <= year:
			continue
		entries.append([p, p.contract.salary])
	return entries


## Höchste Cap-Summe, die der Vorstand zulässt (−1 = Region ohne Cap): Schwelle ×
## (1 + cap_ueberschreitung des Vorstands), mindestens bis zum Beginn der Steuer.
func _cap_allowance(team: Team, region: String) -> int:
	if not SalaryRules.has_cap(region):
		return -1
	var over: float = MarketRules.board_value(team.board, "cap_ueberschreitung", 0.0)
	return maxi(SalaryRules.tax_start(region), roundi(SalaryRules.threshold(region) * (1.0 + over)))


## Höchstes Gehalt für p, bei dem die Cap-Summe im erlaubten Bereich bleibt (−1 = ohne
## Cap). Liegt das Team schon darüber, darf die Cap-Summe nicht weiter steigen.
func _cap_max_salary(team: Team, region: String, p: Player, entries: Array) -> int:
	var allow: int = _cap_allowance(team, region)
	if allow < 0:
		return -1
	var limit: int = maxi(allow, SalaryRules.cap_sum(entries, region, year))
	var with_new: Array = entries.duplicate()
	with_new.append([p, 0])
	# Suche in Grundwerten (bis 4 Mio. €, auf 1.000 € genau), geprüft wird der Betrag × Geldfaktor
	# (GM0, 19.12.2026): Bei Faktor 1 rechnet sie genau wie vorher.
	var factor: float = MarketRules.param("geld_faktor", 1.0)
	var lo: int = 0
	var hi: int = 4000000
	while hi - lo > 1000:
		var mid: int = (lo + hi) / 2
		with_new[with_new.size() - 1] = [p, roundi(mid * factor)]
		if SalaryRules.cap_sum(with_new, region, year) <= limit:
			lo = mid
		else:
			hi = mid
	return roundi(lo * factor)


## Mehr Luxussteuer durch das Gehalt salary für p (0 ohne Cap).
func _cap_tax_increase(region: String, p: Player, salary: int, entries: Array) -> int:
	if not SalaryRules.has_cap(region):
		return 0
	var with_new: Array = entries.duplicate()
	with_new.append([p, salary])
	return maxi(0, SalaryRules.tax_for(region, SalaryRules.cap_sum(with_new, region, year))
			- SalaryRules.tax_for(region, SalaryRules.cap_sum(entries, region, year)))


## Faktor auf die Forderung, wenn die Einzel-Obergrenze das Gehalt begrenzt (V9): Der
## Spieler kennt die Regel und misst das Angebot an der Obergrenze, nicht an seiner Forderung.
static func _cap_demand_factor(p: Player, region: String, demand: float) -> float:
	var top: int = SalaryRules.individual_cap(p, region)
	if top < 0 or demand <= top:
		return 1.0
	return maxf(0.01, top / maxf(1.0, demand))


## Freier Rahmen für die Verlängerung eines eigenen Stars (V8e, 12.12.2026): Rahmen plus
## Spielraum minus gebundene Gehälter. Spielraum = ueber_rahmen_anteil des Vorstands ×
## Kontostand (wie beim Star-Angebot im Markt), höchstens verl_ueber_rahmen_max × Rahmen.
## −1 = ohne Rahmen.
func _star_extension_room(team: Team, limit: int) -> int:
	if limit < 0:
		return -1
	var extra: int = mini(roundi(MarketRules.board_value(team.board, "ueber_rahmen_anteil", 0.0) * maxi(0, team.budget)),
			roundi(MarketRules.param("verl_ueber_rahmen_max", 0.0) * limit))
	return maxi(0, limit + maxi(0, extra) - _committed_payroll(team))


## Freier Gehaltsrahmen eines Teams (−1 = ohne Rahmen).
func _payroll_room(team: Team, limits: Dictionary) -> int:
	var limit: int = int(limits.get(team.short, -1))
	if limit < 0:
		return -1
	return maxi(0, limit - _committed_payroll(team))


## Auslaufende Verträge (Endjahr = dieses Jahr). Je Team zuerst die Starter (nach
## OVR), dann die Ersatzspieler (Talente zuerst). Zuerst vergleicht das Team den
## Spieler mit den bezahlbaren Vereinslosen derselben Rolle in der Region
## (_better_free_agent); ist einer klar besser, wird der eigene nicht verlängert und das
## Team bietet in der ersten Transferrunde zuerst um diesen Vereinslosen (Wunsch).
## Sonst bietet das Team, wenn es den Spieler will (_team_wants) und das Angebot in den
## freien Gehaltsrahmen passt; der Spieler nimmt an, wenn sein Nutzen U mindestens
## u_schwelle ist. Wer nicht bleibt, wird vereinslos; ohne Ersatz hinterlässt er eine
## Lücke (vacancies). performance: Gamertag -> Saisonleistung 0–1.
func _expire_contracts(rec: YearRecord, vacancies: Array[Dictionary], limits: Dictionary,
		performance: Dictionary, games: Dictionary) -> void:
	var wishes: Array[String] = []
	var stats: Dictionary = {"auslaufend": 0, "verlaengert": 0, "kein_angebot": 0, "ersetzt": 0,
		"starter_ersetzt": 0, "starter_schwach": 0, "abgelehnt": 0}
	var released: Array[String] = []
	var poker: Array[String] = []
	var poker_plan: Dictionary = _plan_poker(limits, performance)
	var threshold: float = MarketRules.param("u_schwelle", 0.6)
	var weak: float = MarketRules.param("leistung_schwach", 0.45)
	for wl: WorldLeague in leagues:
		var region: String = wl.league.region
		for team: Team in wl.teams:
			var price_scale: float = _price_scale(team, int(limits.get(team.short, -1)), wl)
			var expiring: Array[Player] = []
			for p: Player in team.players:
				if p.contract == null or p.contract.end_year <= year:
					expiring.append(p)
			var sorted: Array = RiftSim.stable_sort(expiring, func(x: Player, y: Player) -> bool:
				return _keep_priority(team, x) > _keep_priority(team, y))
			var poked: bool = false
			for p: Player in sorted:
				stats["auslaufend"] = int(stats["auslaufend"]) + 1
				var starter: bool = team.is_starter(p)
				var perf: float = float(performance.get(p.display_name(), 0.5))
				var salary: int = SalaryRules.clamp_salary(p, region, MarketRules.offer_salary(p, team.board, region))
				var room: int = _payroll_room(team, limits)
				var stays: bool = false
				var wanted: bool = _team_wants(team, p, starter)
				var rival: Player = null
				# V8e: eigener Star (Starter ab star_halten_ovr) – Ersatz nur mit OVR-Vorsprung,
				# Verlängerung auch über den Rahmen (_star_extension_room).
				var star: bool = starter and p.overall() >= MarketRules.param("star_halten_ovr", 999.0)
				var min_ovr: float = p.overall() + MarketRules.param("star_halten_abstand", 0.0) if star else 0.0
				if star:
					room = _star_extension_room(team, int(limits.get(team.short, -1)))
				if wanted:
					rival = _better_free_agent(team, region, p, perf, salary, room, performance, price_scale, min_ovr)
				if rival != null:
					if diag_on and p.overall() >= diag_ovr:
						_diag_extension(team, p, starter, "Team holt besseren/günstigeren Vereinslosen", salary, room, perf,
								games, threshold, wl)
					stats["ersetzt"] = int(stats["ersetzt"]) + 1
					if starter:
						stats["starter_ersetzt"] = int(stats["starter_ersetzt"]) + 1
						if perf < weak:
							stats["starter_schwach"] = int(stats["starter_schwach"]) + 1
					vacancies.append({"team": team, "league": wl, "role": p.role, "name": p.display_name(),
						"starter": starter})
					_release(team, p, region)
					released.append(p.display_name())
					wishes.append("%s|%s" % [team.short, rival.display_name()])
					continue
				# Pokern (V6b): Vor der Verlängerung eines Starters schaut das Team, ob ein klar
				# besserer Vereinsloser bezahlbar wäre; dann wartet es mit der Verlängerung.
				var planned: String = str(poker_plan.get(team.short + "|" + p.display_name(), ""))
				if wanted and starter and not poked and not planned.is_empty():
					var target: Player = _poker_target(team, wl, p, room, performance, planned)
					if target != null:
						if diag_on and p.overall() >= diag_ovr:
							_diag_extension(team, p, starter, "Team pokert um einen Star", salary, room, perf, games,
									threshold, wl)
						poked = true
						stats["pokern"] = int(stats.get("pokern", 0)) + 1
						poker.append("%s|%s|%s" % [team.short, target.display_name(), p.display_name()])
						vacancies.append({"team": team, "league": wl, "role": p.role, "name": p.display_name(),
							"starter": starter})
						_release(team, p, region)
						released.append(p.display_name())
						continue
				var ambition: float = _ambition_factor(team, wl, p) \
						* _cap_demand_factor(p, region, MarketRules.demand_with_reputation(p, perf, 1.0, region))
				# Salary Cap (V9): Das Gehalt muss in die erlaubte Cap-Summe passen; die Luxussteuer
				# zählt zu den Kosten (auch bei der Verlängerung über den Rahmen).
				var cap_entries: Array = _cap_entries(team, true, p)
				var cap_max: int = _cap_max_salary(team, region, p, cap_entries)
				var cost: int = salary + _cap_tax_increase(region, p, salary, cap_entries)
				if wanted and cap_max >= 0 and salary > cap_max:
					_count(rec.transfers, "cap_keine_verlaengerung", 1)
				if not wanted or (room >= 0 and cost > room) or (cap_max >= 0 and salary > cap_max):
					if diag_on and p.overall() >= diag_ovr:
						_diag_extension(team, p, starter, "Team will ihn nicht (Ersatz, Alter, Kader)" if not wanted
								else "Gehaltsrahmen zu klein", salary, room, perf, games, threshold, wl)
					stats["kein_angebot"] = int(stats["kein_angebot"]) + 1
				elif MarketRules.offer_utility(p, team, region, salary, starter, true, perf, ambition) \
						- _discontent(p, team, games, perf, false) - MoraleRules.extension_malus(p) >= threshold:
					if ambition < 1.0:
						_count(rec.transfers, "ambitions_rabatt_verlaengert", 1)
					var years: int = MarketRules.extension_years(p)
					p.contract = Contract.make(team.short, salary, year + 1, year + years, MarketRules.buyout_for(p, years, region))
					stats["verlaengert"] = int(stats["verlaengert"]) + 1
					stays = true
				else:
					if diag_on and p.overall() >= diag_ovr:
						var u_plain: float = MarketRules.offer_utility(p, team, region, salary, starter, true, perf, ambition)
						_diag_extension(team, p, starter, "Spieler will weg (unzufrieden)" if u_plain >= threshold
								else "Angebot zu niedrig für ihn (Spieler fordert mehr)", salary, room, perf, games,
								threshold, wl)
					stats["abgelehnt"] = int(stats["abgelehnt"]) + 1
				if stays:
					continue
				vacancies.append({"team": team, "league": wl, "role": p.role, "name": p.display_name(),
					"starter": starter})
				_release(team, p, region)
				released.append(p.display_name())
	stats["frei"] = released
	rec.contracts = stats
	rec.transfers["wunsch"] = wishes
	rec.transfers["pokern"] = poker


## Pokern, Vorab-Durchgang (V6b, eingegrenzt 05.12.2026): Je Team der auslaufende
## Starter mit dem größten möglichen Gewinn (siehe _poker_target), aber nicht, wenn er
## selbst stark ist (ab pokern_eigen_ovr_max OVR) oder eine gute Saison hatte (Leistung
## ab pokern_leistung_max). Je Star dürfen höchstens pokern_max_teams Teams pokern: die
## mit dem besten U für den Star (Grundangebot als Starter). Ergebnis: "Team|eigener
## Spieler" -> Gamertag des Stars. Rahmen: frei vor allen Verlängerungen.
func _plan_poker(limits: Dictionary, performance: Dictionary) -> Dictionary:
	var by_target: Dictionary = {}  # Gamertag des Stars -> Array von [U, Schlüssel]
	for wl: WorldLeague in leagues:
		var region: String = wl.league.region
		for team: Team in wl.teams:
			var room: int = _payroll_room(team, limits)
			var best_key: String = ""
			var best_target: Player = null
			var best_gain: float = 0.0
			for p: Player in team.players:
				if p.contract != null and p.contract.end_year > year:
					continue
				if not team.is_starter(p) or not _team_wants(team, p, true):
					continue
				if p.overall() >= MarketRules.param("pokern_eigen_ovr_max", 88) \
						or float(performance.get(p.display_name(), 0.5)) >= MarketRules.param("pokern_leistung_max", 0.55):
					continue
				var target: Player = _poker_target(team, wl, p, room, performance)
				if target != null and target.overall() - p.overall() > best_gain:
					best_gain = target.overall() - p.overall()
					best_target = target
					best_key = team.short + "|" + p.display_name()
			if best_target == null:
				continue
			var perf: float = float(performance.get(best_target.display_name(), 0.5))
			var factor: float = _fa_factor(best_target, 1) * _ambition_factor(team, wl, best_target)
			var base: int = MarketRules.round_to(MarketRules.demand_with_reputation(best_target, perf, factor, region)
					* MarketRules.board_value(team.board, "angebot_faktor", 1.0), MarketRules.param("gehalt_runden", 1000))
			var u: float = MarketRules.offer_utility(best_target, team, region, base, true, false, perf, factor)
			var key: String = best_target.display_name()
			if not by_target.has(key):
				by_target[key] = []
			(by_target[key] as Array).append([u, best_key])
	var plan: Dictionary = {}
	var limit: int = int(MarketRules.param("pokern_max_teams", 2))
	for target: Variant in by_target:
		var list: Array = RiftSim.stable_sort(by_target[target], func(x: Array, y: Array) -> bool:
			return float(x[0]) > float(y[0]))
		for i: int in mini(limit, list.size()):
			plan[str(list[i][1])] = str(target)
	return plan


## Pokern (V6b, eingegrenzt 05.12.2026): bester Vereinsloser derselben Rolle (alle
## Regionen), der ein echter Star ist (ab pokern_star_ovr OVR und pokern_rep_min
## Reputation), mindestens pokern_ovr_abstand OVR über dem eigenen auslaufenden Starter
## liegt, einen Importplatz im Line-up bekäme und dessen Grundangebot (Forderung mit
## Abschlag ohne Vertrag und Ambitions-Rabatt × angebot_faktor) in den freien Rahmen
## passt; der freie Rahmen enthält das Gehalt des eigenen Spielers nicht, weil sein
## Vertrag ausläuft. only: nur dieser Gamertag (aus dem Vorab-Durchgang). Sonst null.
func _poker_target(team: Team, wl: WorldLeague, own: Player, room: int, performance: Dictionary,
		only: String = "") -> Player:
	var region: String = wl.league.region
	var own_ovr: float = own.overall()
	var best: Player = null
	var best_ovr: float = own_ovr
	for pool: String in regions():
		for fa: Player in free_agents_in(pool):
			if fa.role != own.role or fa.reputation < MarketRules.param("pokern_rep_min", 65):
				continue
			if not only.is_empty() and fa.display_name() != only:
				continue
			var ovr: float = fa.overall()
			if ovr <= best_ovr:
				continue
			if ovr < own_ovr + MarketRules.param("pokern_ovr_abstand", 3) or ovr < MarketRules.param("pokern_star_ovr", 85):
				continue
			if not MarketRules.counts_as_resident(fa, region) and _lineup_imports(team, region, own.role) >= wl.league.import_max:
				continue
			var demand: float = MarketRules.demand_with_reputation(fa, float(performance.get(fa.display_name(), 0.5)),
					_fa_factor(fa, 1) * _ambition_factor(team, wl, fa), region)
			var base: int = MarketRules.round_to(demand * MarketRules.board_value(team.board, "angebot_faktor", 1.0),
					MarketRules.param("gehalt_runden", 1000))
			if room >= 0 and base > room:
				continue
			best = fa
			best_ovr = ovr
	return best


## Ambitions-Rabatt (V6b): Stars (ab star_rabatt_ovr OVR und star_rep_min Reputation)
## fordern bei Spitzenteams (Vorstand mit ambition = 1, z. B. Titeljagd, oder höchstens
## Platz spitze_platz im letzten Split der Liga) star_rabatt weniger. Faktor auf die
## Forderung (1 = kein Rabatt).
func _ambition_factor(team: Team, wl: WorldLeague, p: Player) -> float:
	if p.overall() < MarketRules.param("star_rabatt_ovr", 85) or p.reputation < MarketRules.param("star_rep_min", 50):
		return 1.0
	var top: bool = MarketRules.board_value(team.board, "ambition", 0.0) > 0.0
	if not top and not wl.records.is_empty():
		var ranking: Array[String] = wl.records[wl.records.size() - 1].final_ranking
		var place: int = ranking.find(team.short)
		top = place >= 0 and place < int(MarketRules.param("spitze_platz", 2))
	return 1.0 - MarketRules.param("star_rabatt", 0.15) if top else 1.0


# --- Moral v1 (Schritt V9d) --------------------------------------------------------

## Ein Update der Zufriedenheit aller Spieler in Kadern (MoraleRules.step). Neue
## Wechselwünsche zählen in window_stats ("wunsch_neu|Grund"), mit der Offseason in der Chronik.
func _update_morale() -> void:
	var games: Dictionary = _season_games()
	var performance: Dictionary = _season_performance()
	var limit: float = MoraleRules.param("meldung_zufriedenheit", 45.0)
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				var before: float = p.satisfaction
				var parts: Dictionary = MoraleRules.target_parts(p, satisfaction_inputs(p, team, wl, games, performance))
				var reason: String = MoraleRules.step(p, parts)
				if not reason.is_empty():
					_count(window_stats, "wunsch_neu|" + reason, 1)
				if team.short == user_team:
					if not reason.is_empty():
						add_message(GmRules.wish_message(self, p, reason))
					elif before >= limit and p.satisfaction < limit:
						add_message(GmRules.unhappy_message(self, p, MoraleRules.main_reason(parts)))


## Eingaben für die Zufriedenheit eines Spielers (siehe MoraleRules.target_parts).
func satisfaction_inputs(p: Player, team: Team, wl: WorldLeague, games: Dictionary, performance: Dictionary) -> Dictionary:
	var region: String = wl.league.region
	var most: int = 0
	for q: Player in team.players:
		most = maxi(most, int(games.get(q.display_name(), 0)))
	var share: float = -1.0
	if most >= int(MoraleRules.param("rolle_min_spiele", 6)):
		share = float(games.get(p.display_name(), 0)) / most
	var pay: float = -1.0
	if p.contract != null:
		var demand: float = MarketRules.demand_with_reputation(p, float(performance.get(p.display_name(), 0.5)), 1.0, region)
		pay = p.contract.salary / maxf(1.0, demand)
	var success: float = -1.0
	var sum: float = 0.0
	var n: int = 0
	var splits: int = int(MoraleRules.param("erfolg_splits", 3))
	for i: int in range(wl.records.size() - 1, -1, -1):
		if n >= splits:
			break
		var ranking: Array[String] = wl.records[i].final_ranking
		var place: int = ranking.find(team.short)
		if place < 0 or ranking.size() < 2:
			continue
		sum += 1.0 - float(place) / (ranking.size() - 1)
		n += 1
	if n > 0:
		success = sum / n
	return {"share": share, "starter": team.is_starter(p), "pay": pay, "success": success,
		"chemistry": team.chemistry, "native": MarketRules.is_native(p, region),
		"years": int(p.region_years.get(region, 0)), "team_language": p.languages.has(team.language),
		"english": p.english}


## Zufriedenheit für die Anzeige (liest nur): {"parts" (Beiträge zum Zielwert), "inputs"
## (siehe satisfaction_inputs), "target"}. Leer, wenn der Spieler in keinem Kader ist.
func satisfaction_detail(p: Player, games: Dictionary = {}, performance: Dictionary = {}) -> Dictionary:
	if not MoraleRules.is_ready():
		return {}
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			if team.players.has(p):
				if games.is_empty():
					games = _season_games()
				if performance.is_empty():
					performance = _season_performance()
				var inputs: Dictionary = satisfaction_inputs(p, team, wl, games, performance)
				var parts: Dictionary = MoraleRules.target_parts(p, inputs)
				return {"parts": parts, "inputs": inputs, "target": MoraleRules.target_of(parts)}
	return {}


## Region der Liga eines Teams ("" = Team nicht in der Welt).
func region_of_team(team: Team) -> String:
	if team == null:
		return ""
	for wl: WorldLeague in leagues:
		if wl.teams.has(team):
			return wl.league.region
	return ""


## Spieler aus dem Team nehmen und vereinslos machen (Pool seiner Region).
func _release(team: Team, p: Player, region: String) -> void:
	_remove_from_team(team, p)
	p.satisfaction = -1.0
	p.satisfaction_low = 0
	p.transfer_wish = ""
	p.contract = null
	p.team_short = ""
	p.free_since = year
	if not free_agents.has(region):
		free_agents[region] = []
	(free_agents[region] as Array).append(p)


## Bester bezahlbarer Vereinsloser derselben Rolle in der Region, der klar besser ist
## als der eigene auslaufende Spieler (Bewertung = Spielerwert − Preis aus Sicht des
## Vorstands, mindestens wechsel_schwelle höher), sonst null. Bezahlbar: seine
## Forderung (mit Reputation, Leistung und Abschlag ohne Vertrag) passt in den freien
## Gehaltsrahmen. Die Sprache zählt in der Bewertung mit (K in der Teamsprache).
## min_ovr (V8e): Mindest-OVR des Vereinslosen (für eigene Stars: OVR + star_halten_abstand).
func _better_free_agent(team: Team, region: String, own: Player, own_perf: float, own_salary: int,
		room: int, performance: Dictionary, price_scale: float, min_ovr: float = 0.0) -> Player:
	var bar: float = MarketRules.deal_score(own, own_perf, team.board, own_salary, price_scale, team.language, region) \
			+ MarketRules.param("wechsel_schwelle", 0.08)
	var best: Player = null
	var best_score: float = bar
	for fa: Player in free_agents_in(region):
		if fa.role != own.role or fa.overall() < min_ovr:
			continue
		var perf: float = float(performance.get(fa.display_name(), 0.5))
		var demand: float = MarketRules.demand_with_reputation(fa, perf, _fa_factor(fa, 1), region)
		if room >= 0 and demand > room:
			continue
		var score: float = MarketRules.deal_score(fa, perf, team.board, demand, price_scale, team.language, region)
		if score >= best_score:
			best = fa
			best_score = score
	return best


# --- Transfers (Schritte V5 und V6) -------------------------------------------------

## Eine Transferrunde im Hauptfenster (Offseason-Wochen 2–5). Läuft je Runde nur einmal
## (auch nach dem Laden). Siehe _market_round.
func _transfer_round(round_no: int) -> void:
	var rec: YearRecord = get_year_record(year)
	if rec == null or not MarketRules.is_ready():
		return
	if int(rec.transfers.get("runde", 0)) >= round_no:
		return
	rec.transfers["runde"] = round_no
	_market_round({"stats": rec.transfers, "rec": rec, "round": round_no, "window": "", "excluded": {},
		"rng": RiftSim.make_rng(sub_seed(world_seed, year, "transfer:runde", round_no))})


## Kleines Transferfenster (Schritt V6): eine Runde in der Season-Opener-Woche vor Split 2
## ("opener") und in der letzten Mid-Year-Masters-Woche vor Split 3 ("mym"). Nur Vereinslose und
## Ersatzspieler anderer Teams; Teams im laufenden Turnier machen nicht mit. Die Zahlen
## kommen in window_stats und mit der Offseason in die Chronik des Jahres.
func _small_window(window_id: String) -> void:
	if not MarketRules.is_ready() or int(window_stats.get("fenster|" + window_id, 0)) == 1:
		return
	window_stats["fenster|" + window_id] = 1
	var excluded: Dictionary = {}
	var t: Tournament = get_tournament(year, window_id)
	if t != null:
		for e: Tournament.Entry in t.entries:
			excluded[e.short] = true
	_market_round({"stats": window_stats, "rec": null, "round": 1, "window": window_id, "excluded": excluded,
		"rng": RiftSim.make_rng(sub_seed(world_seed, year, "transfer:fenster:" + window_id, 0))})


## Eine Runde: Kandidaten sammeln (Vereinslose und Spieler unter Vertrag), alle Teams
## bieten gleichzeitig (_collect_offers), danach entscheiden abgebende Teams (Ablöse
## unter dem Buyout) und Spieler (U) (_decide_offers). ctx: {"stats" (Zähler), "rec"
## (Chronik oder null), "round", "window" ("" = Hauptfenster), "excluded" (Kürzel der
## Teams im Turnier), "rng" (für Verhandlungen)}.
func _market_round(ctx: Dictionary) -> void:
	var performance: Dictionary = _season_performance()
	var games: Dictionary = _season_games()
	ctx["performance"] = performance
	var candidates: Array[Dictionary] = _market_candidates(ctx, performance, games)
	var offers: Array[Dictionary] = _collect_offers(ctx, candidates)
	var rounds: int = int(MarketRules.param("transfer_runden", 4))
	var diagnose: bool = (ctx["window"] as String).is_empty() and (int(ctx["round"]) == 1 or int(ctx["round"]) == rounds)
	var watched: Array[Dictionary] = []
	if diagnose:
		for c: Dictionary in candidates:
			var p: Player = c["player"]
			if c["seller"] == null and float(c["ovr"]) >= MarketRules.param("diagnose_ovr", 85) \
					and p.free_since > 0 and year - p.free_since >= 1:
				watched.append(c)
	var notes: Array[String] = []
	for c: Dictionary in watched:
		notes.append(_diagnose_free_agent(ctx, c, offers))
	if not watch.is_empty() and (ctx["window"] as String).is_empty():
		for c: Dictionary in candidates:
			var wp: Player = c["player"]
			if c["seller"] != null and watch.has(wp.display_name()):
				var w: Dictionary = watch[wp.display_name()]
				_count(w, "kandidat|%d" % int(ctx["round"]), 1)
				if int(ctx["round"]) == 1:
					w["gruende"] = _diagnose_free_agent(ctx, c, offers)
	if diag_on and (ctx["window"] as String).is_empty():
		for c: Dictionary in candidates:
			if c["seller"] == null and float(c["ovr"]) >= diag_ovr:
				diag_log.append(_diag_star_offers(ctx, c, offers))
	_decide_offers(ctx, offers)
	if not watched.is_empty():
		var lines: Array = (ctx["stats"] as Dictionary).get("diagnose", [])
		for i: int in watched.size():
			var p: Player = watched[i]["player"]
			lines.append(notes[i] + "; Ergebnis: " + ("verpflichtet von " + p.team_short if not p.team_short.is_empty()
					else "vereinslos"))
		(ctx["stats"] as Dictionary)["diagnose"] = lines


## Diagnose (Info): Warum bietet kein Team für einen starken Vereinslosen? Für jedes Team
## der erste Grund in der Reihenfolge der Prüfung in _best_candidate: Angebot gemacht,
## Starter seiner Rolle stark genug (kein Upgrade), Kader voll, Importplatz im Line-up,
## Gehaltsrahmen, Bewertung (Spielerwert − Preis − Sprachabzug unter der Schwelle),
## sonst anderer Bedarf/Kandidat (das Team hat Rahmen oder Platz schon anders vergeben).
## Dazu Pool, Muttersprache, Englisch, Ø Sprachabzug über alle Teams und das beste U
## seiner Angebote gegen die Schwelle der Runde.
func _diagnose_free_agent(ctx: Dictionary, c: Dictionary, offers: Array[Dictionary]) -> String:
	var p: Player = c["player"]
	var reasons: Dictionary = {"Angebot": 0, "Starter stark genug": 0, "Kader voll": 0, "Importplatz": 0,
		"Gehaltsrahmen": 0, "Bewertung": 0, "anderer Bedarf": 0}
	var offered: Dictionary = {}
	var best_u: float = -1.0
	for o: Dictionary in offers:
		if o["player"] == p:
			offered[o["team"]] = true
			var owl: WorldLeague = o["league"]
			best_u = maxf(best_u, MarketRules.offer_utility(p, o["team"], owl.league.region, int(o["base"]), o["starter"],
					false, float(c["perf"]), float(c["factor"]) * float(o.get("ambition", 1.0))))
	var maximum: int = int(MarketRules.param("kader_max", 8))
	var k_sum: float = 0.0
	var teams: int = 0
	var ovr: float = c["ovr"]
	for wl: WorldLeague in leagues:
		var region: String = wl.league.region
		for team: Team in wl.teams:
			teams += 1
			k_sum += MarketRules.language_penalty(p, team.language, region)
			if offered.has(team):
				reasons["Angebot"] += 1
				continue
			var starter: Player = team.get_player(p.role)
			var stretch: float = MarketRules.board_value(team.board, "ueber_rahmen_anteil", 0.0)
			var star_ok: bool = stretch > 0.0 and starter != null \
					and ovr >= starter.overall() + MarketRules.param("star_ovr_abstand", 6)
			var slots: int = maximum - team.players.size()
			if starter != null and ovr < starter.overall() + MarketRules.param("upgrade_ovr_min", 3):
				reasons["Starter stark genug"] += 1
				continue
			if slots <= 0 and not star_ok:
				reasons["Kader voll"] += 1
				continue
			if not MarketRules.counts_as_resident(p, region) and _lineup_imports(team, region, p.role) >= wl.league.import_max:
				reasons["Importplatz"] += 1
				continue
			var room: int = _market_room(ctx, team)
			if star_ok and room >= 0:
				room += roundi(stretch * maxi(0, team.budget))
				if slots <= 0 and starter.contract != null:
					room += starter.contract.salary
			var base: int = MarketRules.round_to(float(c["demand"]) * _ambition_factor(team, wl, p) * MarketRules.region_factor(region)
					* MarketRules.board_value(team.board, "angebot_faktor", 1.0), MarketRules.param("gehalt_runden", 1000))
			if room >= 0 and base > room:
				reasons["Gehaltsrahmen"] += 1
				continue
			if starter != null:
				var scale: float = _price_scale(team, _market_limit(ctx, team), wl)
				var score: float = _candidate_score(c, team, base, scale, region)
				var own_salary: float = starter.contract.salary if starter.contract != null \
						else MarketRules.salary_demand(starter, region)
				var own_score: float = MarketRules.deal_score(starter,
						float((ctx["performance"] as Dictionary).get(starter.display_name(), 0.5)), team.board, own_salary,
						scale, team.language, region)
				if score < own_score + MarketRules.board_value(team.board, "upgrade_schwelle", 0.1):
					reasons["Bewertung"] += 1
					continue
			reasons["anderer Bedarf"] += 1
	var pool: String = c["from"]
	var parts: PackedStringArray = []
	for key: Variant in reasons:
		parts.append("%s %d" % [key, reasons[key]])
	var threshold: float = MarketRules.param("fa_schwelle_start", 0.55) \
			- MarketRules.param("fa_schwelle_senkung", 0.1) * (int(ctx["round"]) - 1)
	return "Runde %d: %s (%s, Pool %s, Muttersprache %s, Englisch %d, OVR %.1f, %d J., %d Jahre ohne Vertrag, Forderung %d Tsd. €): %d Teams – %s; Ø Sprachabzug %.3f; bestes U %s / Schwelle %.2f" % [
		int(ctx["round"]), p.display_name(), p.role, pool, ",".join(p.languages), roundi(p.english), ovr, p.age,
		year - p.free_since, roundi(float(c["demand"]) / 1000.0), teams, ", ".join(parts), k_sum / maxi(1, teams),
		("%.2f" % best_u) if best_u >= 0.0 else "-", threshold]


## Diagnose V8d (nur Messung): Grund, warum ein Star in Woche 1 nicht verlängert wird.
func _diag_extension(team: Team, p: Player, starter: bool, reason: String, salary: int, room: int, perf: float,
		games: Dictionary, threshold: float, wl: WorldLeague) -> void:
	diag_log.append({"art": "verlaengerung", "year": year, "name": p.display_name(), "ovr": snappedf(p.overall(), 0.1),
		"age": p.age, "rep": p.reputation, "team": team.short, "starter": starter, "grund": reason, "gehalt": salary,
		"rahmen": room, "forderung": roundi(MarketRules.demand_with_reputation(p, perf, 1.0, wl.league.region)),
		"unzufrieden": snappedf(_discontent(p, team, games, perf, false), 0.001), "tier": wl.league.tier})


## Diagnose V8d (nur Messung): Für einen vereinslosen Star in einer Runde des Hauptfensters
## je Team der erste Grund ohne Angebot, in der Reihenfolge von _collect_offers und
## _best_candidate. "passend" = Teams mit Bedarf (Starter schwächer bzw. Lücke), Platz,
## Importplatz und Rahmen; für sie bleibt Bewertung, anderes Ziel oder sonstiges.
## gruende_region: nur Teams der Region, in deren Pool der Spieler steht.
func _diag_star_offers(ctx: Dictionary, c: Dictionary, offers: Array[Dictionary]) -> Dictionary:
	var p: Player = c["player"]
	var reasons: Dictionary = {"Angebot gemacht": 0, "kein Bedarf (Starter gleich gut)": 0, "Kader voll": 0,
		"Importplatz": 0, "Gehaltsrahmen": 0, "Preis/Wert-Bewertung": 0, "anderes Ziel gewählt": 0, "sonstiges": 0}
	var reasons_home: Dictionary = reasons.duplicate()
	var home: String = c["from"]
	var offered: Dictionary = {}
	var busy: Dictionary = {}
	for o: Dictionary in offers:
		if o["player"] == p:
			offered[o["team"]] = true
		else:
			busy[o["team"]] = true
	var maximum: int = int(MarketRules.param("kader_max", 8))
	var ovr: float = c["ovr"]
	for wl: WorldLeague in leagues:
		var region: String = wl.league.region
		for team: Team in wl.teams:
			if (ctx["excluded"] as Dictionary).has(team.short):
				continue
			var reason: String = "sonstiges"
			var starter: Player = team.get_player(p.role)
			var stretch: float = MarketRules.board_value(team.board, "ueber_rahmen_anteil", 0.0)
			var star_ok: bool = stretch > 0.0 and starter != null \
					and ovr >= starter.overall() + MarketRules.param("star_ovr_abstand", 6)
			var slots: int = maximum - team.players.size()
			if offered.has(team):
				reason = "Angebot gemacht"
			elif starter != null and ovr < starter.overall() + MarketRules.param("upgrade_ovr_min", 3):
				reason = "kein Bedarf (Starter gleich gut)"
			elif slots <= 0 and not star_ok:
				reason = "Kader voll"
			elif not MarketRules.counts_as_resident(p, region) and _lineup_imports(team, region, p.role) >= wl.league.import_max:
				reason = "Importplatz"
			else:
				var room: int = _market_room(ctx, team)
				if star_ok and room >= 0:
					room += roundi(stretch * maxi(0, team.budget))
					if slots <= 0 and starter.contract != null:
						room += starter.contract.salary
				var base: int = MarketRules.round_to(float(c["demand"]) * _ambition_factor(team, wl, p) * MarketRules.region_factor(region)
						* MarketRules.board_value(team.board, "angebot_faktor", 1.0), MarketRules.param("gehalt_runden", 1000))
				if room >= 0 and base > room:
					reason = "Gehaltsrahmen"
				else:
					var low_score: bool = false
					if starter != null:
						var scale: float = _price_scale(team, _market_limit(ctx, team), wl)
						var score: float = _candidate_score(c, team, base, scale, region)
						var own_salary: float = starter.contract.salary if starter.contract != null \
								else MarketRules.salary_demand(starter, region)
						var own_score: float = MarketRules.deal_score(starter,
								float((ctx["performance"] as Dictionary).get(starter.display_name(), 0.5)), team.board,
								own_salary, scale, team.language, region)
						low_score = score < own_score + MarketRules.board_value(team.board, "upgrade_schwelle", 0.1)
					if low_score:
						reason = "Preis/Wert-Bewertung"
					elif busy.has(team):
						reason = "anderes Ziel gewählt"
			reasons[reason] = int(reasons[reason]) + 1
			if region == home:
				reasons_home[reason] = int(reasons_home[reason]) + 1
	return {"art": "angebot", "year": year, "round": int(ctx["round"]), "name": p.display_name(), "ovr": snappedf(ovr, 0.1),
		"age": p.age, "rep": p.reputation, "fresh": p.free_since == year, "gruende": reasons, "gruende_region": reasons_home,
		"forderung": int(c["demand"])}


## Kandidaten einer Runde mit vorberechneten Werten. Vereinslose aller Regionen (Forderung
## mit Abschlag ohne Vertrag) und Spieler unter Vertrag (Forderung mit Reputation und
## Leistung, Unzufriedenheit). Spieler unter Vertrag nur, wenn ihr Team danach noch
## kader_min Spieler hätte, sie in diesem Fenster noch nicht gewechselt sind und (im
## kleinen Fenster) sie Ersatzspieler eines Teams außerhalb des Turniers sind.
func _market_candidates(ctx: Dictionary, performance: Dictionary, games: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var round_no: int = ctx["round"]
	var window: String = ctx["window"]
	var minimum: int = int(MarketRules.param("kader_min", 6))
	var moved: Array = (ctx["stats"] as Dictionary).get("neu", [])
	var moved_set: Dictionary = {}
	for n: Variant in moved:
		moved_set[str(n)] = true
	for region: String in regions():
		for p: Player in free_agents_in(region):
			var perf: float = float(performance.get(p.display_name(), 0.5))
			var factor: float = _fa_factor(p, round_no if window.is_empty() else 1)
			result.append(_candidate(p, perf, MarketRules.demand_with_reputation(p, perf, factor), factor,
					null, null, region, 0.0))
	var willing: int = 0
	var last_round: bool = round_no >= int(MarketRules.param("transfer_runden", 4))
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			# Ablösen (V9d): Im Hauptfenster sind Spieler unter Vertrag auch bei Teams mit kader_min
			# Spielern zu haben; das Team muss danach einen Ersatz der Rolle haben oder ihn in den
			# folgenden Runden finden (in der letzten Runde nur mit Ersatz). Kleine Fenster wie bisher.
			var thin: bool = team.players.size() <= minimum
			if (thin and not window.is_empty()) or (ctx["excluded"] as Dictionary).has(team.short):
				if not watch.is_empty() and window.is_empty():
					for q: Player in team.players:
						if watch.has(q.display_name()):
							_count(watch[q.display_name()], "kein_kandidat_kader|%d" % round_no, 1)
				continue
			for p: Player in team.players:
				if p.contract == null or moved_set.has(p.display_name()):
					continue
				if not window.is_empty() and team.is_starter(p):
					continue
				if (thin or last_round) and not _has_backup(team, p):
					continue
				var perf: float = float(performance.get(p.display_name(), 0.5))
				var discontent: float = _discontent(p, team, games, perf)
				if discontent >= MarketRules.param("wechselwillig_ab", 0.05) or not p.transfer_wish.is_empty():
					willing += 1
				result.append(_candidate(p, perf, MarketRules.demand_with_reputation(p, perf), 1.0, team, wl,
						wl.league.region, discontent))
	if round_no == 1:
		_count(ctx["stats"], "wechselwillig" + ("" if window.is_empty() else "|" + window), willing)
	return result


## Hat das Team außer p noch einen Spieler derselben Rolle (Ersatz nach einem Verkauf)?
static func _has_backup(team: Team, p: Player) -> bool:
	for q: Player in team.players:
		if q != p and q.role == p.role:
			return true
	return false


## Ablöse-Käufe eines Teams im laufenden Fenster (V9d: höchstens abloese_kaeufe_max).
static func _buyouts_used(ctx: Dictionary, team: Team) -> int:
	return int((ctx["stats"] as Dictionary).get("abloese_kauf|%s|%s" % [str(ctx["window"]), team.short], 0))


## Geldnot (V9d): Kontostand unter geldnot_kontostand oder Zuschuss des Vorstands in der
## letzten Bilanz. Nur dann verkauft ein Team unter dem Buyout.
func _in_money_trouble(team: Team) -> bool:
	if team.budget < int(MarketRules.param("geldnot_kontostand", 100000)):
		return true
	for i: int in range(year_records.size() - 1, -1, -1):
		var f: Dictionary = year_records[i].finances.get(team.short, {})
		if not f.is_empty():
			return int(f.get("zuschuss", 0)) > 0
	return false


static func _candidate(p: Player, perf: float, demand: float, factor: float, seller: Team, seller_wl: WorldLeague,
		from_region: String, discontent: float) -> Dictionary:
	return {"player": p, "perf": perf, "demand": demand, "factor": factor, "seller": seller, "seller_league": seller_wl,
		"from": from_region, "discontent": discontent, "ovr": p.overall(), "parts": MarketRules.value_parts(p),
		"buyout": p.contract.buyout if p.contract != null and seller != null else 0}


## Angebote aller Teams einer Runde. Je Team in dieser Reihenfolge: Wunsch-Vereinslose
## aus V4 (nur Runde 1 des Hauptfensters), unbesetzte Rollen, Kader unter kader_min,
## Talentplatz, ein Star-Angebot über den Rahmen (Hauptfenster, ueber_rahmen_anteil > 0),
## ein Upgrade. Im kleinen Fenster nur Lücken, Kader unter kader_min und ein Upgrade.
## Jedes Angebot braucht einen freien Kaderplatz (höchstens kader_max; nur das
## Star-Angebot geht auch bei vollem Kader, dann wird der verdrängte Starter abgegeben),
## Platz im Gehaltsrahmen (reserviert wird das Höchstgebot) und für Spieler unter
## Vertrag Platz im Ablöse-Budget (ablose_budget_anteil × Kontostand).
func _collect_offers(ctx: Dictionary, candidates: Array[Dictionary]) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var window: String = ctx["window"]
	var minimum: int = int(MarketRules.param("kader_min", 6))
	var maximum: int = int(MarketRules.param("kader_max", 8))
	var wishes: Array = []
	if window.is_empty() and int(ctx["round"]) == 1:
		wishes = (ctx["stats"] as Dictionary).get("wunsch", [])
	var poker: Array = (ctx["stats"] as Dictionary).get("pokern", []) if window.is_empty() else []
	var free_roles: Dictionary = {}  # Gamertag eines Vereinslosen -> Rolle
	for c: Dictionary in candidates:
		if c["seller"] == null:
			free_roles[(c["player"] as Player).display_name()] = (c["player"] as Player).role
	var last_round: bool = int(ctx["round"]) >= int(MarketRules.param("transfer_runden", 4))
	for wl: WorldLeague in leagues:
		var region: String = wl.league.region
		for team: Team in wl.teams:
			if (ctx["excluded"] as Dictionary).has(team.short):
				continue
			var slots: int = maximum - team.players.size()
			var stretch: float = MarketRules.board_value(team.board, "ueber_rahmen_anteil", 0.0) if window.is_empty() else 0.0
			if slots <= 0 and stretch <= 0.0:
				continue
			var money: Dictionary = {"room": _market_room(ctx, team),
				"fees": roundi(MarketRules.param("ablose_budget_anteil", 0.5) * maxi(0, team.budget)),
				"scale": _price_scale(team, _market_limit(ctx, team), wl),
				"cap_entries": _cap_entries(team, window.is_empty()) if SalaryRules.has_cap(region) else [],
				"buyouts": maxi(0, mini(1, int(MarketRules.param("abloese_kaeufe_max", 1)) - _buyouts_used(ctx, team)))}
			var needs: Array[Dictionary] = []
			for w: Variant in wishes:
				var parts: PackedStringArray = str(w).split("|")
				if parts.size() == 2 and parts[0] == team.short:
					needs.append({"kind": "wunsch", "role": "", "name": parts[1]})
			# Pokern (V6b): zuerst um den Wunsch-Star bieten; ist er woanders unterschrieben
			# oder die letzte Runde erreicht, um den eigenen Ex-Spieler.
			var wish_roles: Dictionary = {}
			for e: Variant in poker:
				var parts: PackedStringArray = str(e).split("|")
				if parts.size() != 3 or parts[0] != team.short:
					continue
				var target_free: bool = free_roles.has(parts[1])
				var target_here: bool = false
				for q: Player in team.players:
					if q.display_name() == parts[1]:
						target_here = true
				if target_free:
					needs.append({"kind": "wunsch", "role": "", "name": parts[1]})
					wish_roles[free_roles[parts[1]]] = true
				if not target_here and (not target_free or last_round) and free_roles.has(parts[2]) \
						and int(ctx["round"]) > 1:
					needs.append({"kind": "wunsch", "role": "", "name": parts[2], "treue": true})
					wish_roles[free_roles[parts[2]]] = true
			var filled: int = 0
			for role: String in RiftSim.ROLES:
				if team.get_player(role) == null:
					filled += 1
					if not wish_roles.has(role):
						needs.append({"kind": "luecke", "role": role})
			for i: int in maxi(0, minimum - team.players.size() - filled):
				needs.append({"kind": "kader", "role": ""})
			if window.is_empty():
				var talents: int = 0
				for p: Player in team.players:
					if _is_talent(p):
						talents += 1
				for i: int in maxi(0, int(MarketRules.board_value(team.board, "talent_platz", 0)) - talents):
					needs.append({"kind": "talent", "role": ""})
				if stretch > 0.0 and int(money["room"]) >= 0:
					needs.append({"kind": "star", "role": ""})
			needs.append({"kind": "upgrade", "role": ""})
			var asked: Dictionary = {}
			for need: Dictionary in needs:
				if slots <= 0 and need["kind"] != "star":
					continue
				var offer: Dictionary = _best_candidate(ctx, team, wl, need, money, asked, candidates, slots <= 0)
				if offer.is_empty():
					continue
				offers.append(offer)
				asked[offer["player"]] = true
				if slots > 0:
					slots -= 1
				if int(money["room"]) >= 0:
					money["room"] = maxi(0, int(money["room"]) - int(offer["max"]))
				if SalaryRules.has_cap(region):
					(money["cap_entries"] as Array).append([offer["player"], int(offer["max"])])
				money["fees"] = maxi(0, int(money["fees"]) - int(offer["fee"]))
				if (offer["cand"] as Dictionary)["seller"] != null:
					money["buyouts"] = int(money["buyouts"]) - 1
	return offers


## Bester Kandidat für einen Bedarf, oder {}. Kandidaten: Vereinslose aller Regionen und
## Spieler anderer Teams. Importregel (im Line-up): Ein Nicht-Resident kommt für Bedarf,
## der einen Starter braucht (Wunsch, Lücke, Star, Upgrade), nur in Frage, wenn im
## Line-up noch ein Importplatz frei ist (der verdrängte Starter zählt nicht mehr).
## Bewertung = Spielerwert − Preis (Gehalt + Ablöse / Laufzeit) − Sprachabzug +
## Talentbonus. Grundangebot = Forderung × angebot_faktor, Höchstgebot = Forderung ×
## bieter_max (begrenzt durch den Rahmen). Ablöse = Buyout × ablose_gebot des Vorstands.
## Upgrade: mindestens upgrade_ovr_min OVR über dem Starter und upgrade_schwelle in der
## Bewertung. Star: wie Upgrade, mindestens star_ovr_abstand OVR besser; Rahmen +
## ueber_rahmen_anteil × Kontostand, bei vollem Kader (full) zählt das Gehalt des
## verdrängten Starters dazu (er wird verkauft oder abgegeben).
func _best_candidate(ctx: Dictionary, team: Team, wl: WorldLeague, need: Dictionary, money: Dictionary,
		asked: Dictionary, candidates: Array[Dictionary], full: bool) -> Dictionary:
	var region: String = wl.league.region
	var kind: String = need["kind"]
	var role: String = need["role"]
	var room: int = money["room"]
	var scale: float = money["scale"]
	var step: float = MarketRules.param("gehalt_runden", 1000)
	var needs_starter: bool = kind in ["wunsch", "luecke", "star", "upgrade"]
	var import_max: int = wl.league.import_max
	var extra: int = 0
	if kind == "star":
		extra = roundi(MarketRules.board_value(team.board, "ueber_rahmen_anteil", 0.0) * maxi(0, team.budget))
	var offer_factor: float = MarketRules.board_value(team.board, "angebot_faktor", 1.0)
	var fee_factor: float = MarketRules.board_value(team.board, "ablose_gebot", 0.8)
	var best: Dictionary = {}
	var best_score: float = -INF
	for c: Dictionary in candidates:
		var p: Player = c["player"]
		if asked.has(p) or c["seller"] == team:
			continue
		if kind == "wunsch" and (p.display_name() != str(need["name"]) or c["seller"] != null):
			continue
		if not role.is_empty() and p.role != role:
			continue
		if kind == "talent" and not _is_talent(p):
			continue
		var ovr: float = c["ovr"]
		var starter: Player = team.get_player(p.role)
		if kind == "upgrade" and (starter == null or ovr < starter.overall() + MarketRules.param("upgrade_ovr_min", 3)):
			continue
		if kind == "star" and (starter == null or ovr < starter.overall() + MarketRules.param("star_ovr_abstand", 6)):
			continue
		var resident: bool = MarketRules.counts_as_resident(p, region)
		if not resident and needs_starter and _lineup_imports(team, region, p.role) >= import_max:
			continue
		var budget_room: int = room
		if kind == "star":
			budget_room = room + extra
			if full and starter.contract != null:
				budget_room += starter.contract.salary
		var ambition: float = _ambition_factor(team, wl, p) if c["seller"] == null else 1.0
		# Kandidaten-Forderung ist ohne Marktfaktor; es gilt der Faktor der Region des Teams (V9d)
		var demand: float = float(c["demand"]) * ambition * MarketRules.region_factor(region)
		var base: int = SalaryRules.clamp_salary(p, region, MarketRules.round_to(demand * offer_factor, step))
		if budget_room >= 0 and base > budget_room:
			continue
		var fee: int = 0
		var years: int = MarketRules.extension_years(p)
		if c["seller"] != null:
			# Ablöse (V9d): Gebot = Buyout. Reicht das Ablöse-Budget nicht, bietet das Team
			# Buyout × ablose_gebot, aber nur einem Verkäufer in Geldnot (sonst lehnt er ab).
			if int(money.get("buyouts", 1)) <= 0:
				continue
			fee = int(c["buyout"])
			if fee > int(money["fees"]):
				fee = MarketRules.round_to(float(c["buyout"]) * fee_factor, step)
				if fee > int(money["fees"]) or not _in_money_trouble(c["seller"]):
					continue
		# Salary Cap (V9): Cap-Summe im erlaubten Bereich, Luxussteuer zählt zu den Kosten.
		var cap_max: int = -1
		var tax_inc: int = 0
		if SalaryRules.has_cap(region):
			var cap_entries: Array = money.get("cap_entries", [])
			if kind == "star" and full and starter != null:
				cap_entries = cap_entries.filter(func(e: Array) -> bool: return e[0] != starter)
			cap_max = _cap_max_salary(team, region, p, cap_entries)
			if base > cap_max:
				continue
			tax_inc = _cap_tax_increase(region, p, base, cap_entries)
			if budget_room >= 0 and base + tax_inc > budget_room:
				continue
		var cost: float = base + tax_inc + float(fee) / maxi(1, years)
		var score: float = _candidate_score(c, team, cost, scale, region)
		if _is_talent(p):
			score += MarketRules.board_value(team.board, "talent_bonus", 0.0)
		if kind == "upgrade" or kind == "star":
			var own_salary: float = starter.contract.salary if starter.contract != null \
					else MarketRules.salary_demand(starter, region)
			var own_score: float = MarketRules.deal_score(starter,
					float((ctx["performance"] as Dictionary).get(starter.display_name(), 0.5)), team.board, own_salary,
					scale, team.language, region)
			if score < own_score + MarketRules.board_value(team.board, "upgrade_schwelle", 0.1):
				continue
		if score > best_score:
			var top: int = MarketRules.round_to(demand * MarketRules.board_value(team.board, "bieter_max", 1.2), step)
			if budget_room >= 0:
				top = mini(top, budget_room - tax_inc)
			if cap_max >= 0:
				top = mini(top, cap_max)
			var single: int = SalaryRules.individual_cap(p, region)
			if single >= 0:
				top = mini(top, single)
			best_score = score
			best = {"team": team, "league": wl, "player": p, "kind": kind, "demand": demand, "base": base,
				"max": maxi(base, top), "resident": resident, "fee": fee, "cand": c,
				"ambition": ambition * _cap_demand_factor(p, region, demand),
				"treue": bool(need.get("treue", false)),
				"starter": starter == null or ovr > starter.overall(),
				"release": starter if kind == "star" and full else null}
	return best


## Bewertung eines Kandidaten (wie MarketRules.deal_score, mit vorberechneten Teilen).
func _candidate_score(c: Dictionary, team: Team, cost: float, scale: float, region: String) -> float:
	var key: String = "w|" + team.board
	if not c.has(key):
		c[key] = MarketRules.value_from_parts(c["parts"], float(c["perf"]), team.board)
	var lang_key: String = "k|%s|%s" % [team.language, region]
	if not c.has(lang_key):
		c[lang_key] = MarketRules.language_penalty(c["player"], team.language, region)
	return float(c[key]) - MarketRules.board_value(team.board, "preis_gewicht", 0.06) * cost / maxf(1.0, scale) \
			- float(c[lang_key])


## Entscheidungen einer Runde. Für Spieler unter Vertrag entscheidet zuerst das
## abgebende Team über jedes Angebot unter dem Buyout (_seller_accepts, Zufall); ab dem
## Buyout muss es annehmen. Mehrere verbleibende Angebote = Bieterwettbewerb: Jedes Team
## erhöht das Gehalt bis zum zweithöchsten Höchstgebot (höchstens bis zum eigenen). Der
## Spieler nimmt das Angebot mit dem besten U. Vereinsloser: wenn U die Schwelle der
## Runde erreicht (sonst wartet er). Spieler unter Vertrag: wenn U über seinem U im
## aktuellen Team (minus Unzufriedenheit) plus wechsel_huerde liegt.
func _decide_offers(ctx: Dictionary, offers: Array[Dictionary]) -> void:
	var stats: Dictionary = ctx["stats"]
	var rng: RiftSim.Rng = ctx["rng"]
	var round_no: int = ctx["round"]
	var by_player: Dictionary = {}
	var order: Array[Player] = []
	for o: Dictionary in offers:
		var p: Player = o["player"]
		if not by_player.has(p):
			by_player[p] = []
			order.append(p)
		(by_player[p] as Array).append(o)
	var threshold: float = MarketRules.param("fa_schwelle_start", 0.55) \
			- MarketRules.param("fa_schwelle_senkung", 0.1) * (round_no - 1)
	if not (ctx["window"] as String).is_empty():
		threshold = MarketRules.param("fenster_schwelle", 0.45)
	for p: Player in order:
		var list: Array = by_player[p]
		var c: Dictionary = (list[0] as Dictionary)["cand"]
		var seller: Team = c["seller"]
		_count(stats, "angebote", list.size())
		if seller == null and (ctx["window"] as String).is_empty():
			_note_free_agent_offers(stats, p, list)
		var w: Dictionary = watch.get(p.display_name(), {}) if seller != null and (ctx["window"] as String).is_empty() else {}
		if not w.is_empty():
			_count(w, "angebote", list.size())
		if seller != null:
			var kept: Array = []
			for o: Dictionary in list:
				# V9d: ab dem Buyout muss er annehmen, darunter nur in Geldnot (mit Chance)
				if int(o["fee"]) >= int(c["buyout"]) or (_in_money_trouble(seller) and _seller_accepts(seller, p, rng)):
					kept.append(o)
				else:
					_count(stats, "verkauf_abgelehnt", 1)
			if not w.is_empty():
				_count(w, "verkauf_abgelehnt", list.size() - kept.size())
			list = kept
			if list.is_empty():
				continue
		var second: int = 0
		if list.size() >= 2:
			_count(stats, "bieterwettbewerbe", 1)
			var tops: Array[int] = []
			for o: Dictionary in list:
				tops.append(int(o["max"]))
			tops.sort()
			second = tops[tops.size() - 2]
		var perf: float = c["perf"]
		var best: Dictionary = {}
		var best_u: float = -INF
		var best_salary: int = 0
		for o: Dictionary in list:
			var salary: int = int(o["base"])
			if list.size() >= 2:
				salary = mini(int(o["max"]), maxi(salary, second))
			var team: Team = o["team"]
			var wl: WorldLeague = o["league"]
			var u: float = MarketRules.offer_utility(p, team, wl.league.region, salary, o["starter"],
					bool(o.get("treue", false)), perf, float(c["factor"]) * float(o.get("ambition", 1.0)))
			if u > best_u:
				best_u = u
				best = o
				best_salary = salary
		var bar: float = threshold
		if seller != null:
			var swl: WorldLeague = c["seller_league"]
			bar = MarketRules.offer_utility(p, seller, swl.league.region, p.contract.salary, seller.is_starter(p), true,
					perf) - float(c["discontent"]) + MarketRules.param("wechsel_huerde", 0.03) \
					- MoraleRules.transfer_bonus(p)
		if not w.is_empty():
			# Messung: Wäre er ohne Treue-Bonus und Wechselhürde gegangen? Rahmen: bestes Gehalt / Forderung
			var tie: float = MarketRules.param("u_treue", 0.05) + MarketRules.param("wechsel_huerde", 0.03)
			_count(w, "entscheidung|" + ("gewechselt" if best_u >= bar else ("geblieben_treue" if best_u >= bar - tie else "geblieben")), 1)
			_count(w, "gehalt_angebot", best_salary)
			_count(w, "gehalt_alt", p.contract.salary)
		if best_u < bar:
			_count(stats, "gewartet" if seller == null else "geblieben", 1)
			continue
		_sign_offer(ctx, best, best_salary, list.size())


## Merkt für die Rücktritts-Zuschläge in Woche 6 (Schritt V7), welche Vereinslosen im
## Hauptfenster ein Angebot hatten ("fa_angebot") und welche davon ein Angebot als
## Starter ("fa_angebot_start"). Gamertags, je Spieler einmal.
static func _note_free_agent_offers(stats: Dictionary, p: Player, list: Array) -> void:
	var tag: String = p.display_name()
	var any: Array = stats.get("fa_angebot", [])
	if not any.has(tag):
		any.append(tag)
	stats["fa_angebot"] = any
	for o: Dictionary in list:
		if bool(o["starter"]):
			var start: Array = stats.get("fa_angebot_start", [])
			if not start.has(tag):
				start.append(tag)
			stats["fa_angebot_start"] = start
			break


## Nimmt das abgebende Team ein Angebot unter dem Buyout an? Chance =
## unter_buyout_annahme des Vorstands + verkauf_ersatz_bonus (es hat einen Ersatz derselben
## Rolle, höchstens verkauf_ersatz_abstand OVR schwächer) + verkauf_bank_bonus (der
## Spieler ist Ersatz) bzw. − verkauf_starter_malus (er ist Starter), begrenzt 0–1.
func _seller_accepts(seller: Team, p: Player, rng: RiftSim.Rng) -> bool:
	var chance: float = MarketRules.board_value(seller.board, "unter_buyout_annahme", 0.3)
	for q: Player in seller.players:
		if q != p and q.role == p.role and q.overall() >= p.overall() - MarketRules.param("verkauf_ersatz_abstand", 3):
			chance += MarketRules.param("verkauf_ersatz_bonus", 0.2)
			break
	if seller.is_starter(p):
		chance -= MarketRules.param("verkauf_starter_malus", 0.2)
	else:
		chance += MarketRules.param("verkauf_bank_bonus", 0.2)
	return rng.next_float() < clampf(chance, 0.0, 1.0)


## Vertrag aus einem angenommenen Angebot: Laufzeit nach Alter, Buyout nach V1 (im
## Hauptfenster ab nächstem Jahr, im kleinen Fenster ab diesem Jahr). Spieler unter
## Vertrag: Die Ablöse geht vom Kontostand des Käufers auf den des Verkäufers. Der
## Spieler wechselt in die Region des Teams (Residenzjahre dort beginnen bei 0, für
## Muttersprachler bei residenz_jahre). Wird er Starter, rückt der bisherige auf die
## Bank; muss bei vollem Kader jemand gehen (Star), wird er verkauft (_sell_displaced).
func _sign_offer(ctx: Dictionary, o: Dictionary, salary: int, offer_count: int) -> void:
	var stats: Dictionary = ctx["stats"]
	var window: String = ctx["window"]
	var p: Player = o["player"]
	var team: Team = o["team"]
	var wl: WorldLeague = o["league"]
	var c: Dictionary = o["cand"]
	var region: String = wl.league.region
	var from_region: String = c["from"]
	var seller: Team = c["seller"]
	var fee: int = o["fee"]
	if seller != null:
		var was_starter: bool = seller.is_starter(p)
		_remove_from_team(seller, p)
		if was_starter:
			_best_in_role(seller, p.role)
		seller.budget += fee
		team.budget -= fee
		_count(stats, "ablose_n", 1)
		_count(stats, "ablose_summe", fee)
		_count(stats, "ablose_buyout", int(c["buyout"]))
		if fee >= int(c["buyout"]):
			_count(stats, "buyout_zahlungen", 1)
		_count(stats, "verkauf_ein|" + (c["seller_league"] as WorldLeague).id(), fee)
		_count(stats, "abloese_kauf|%s|%s" % [window, team.short], 1)
	else:
		for r: Variant in free_agents:
			(free_agents[r] as Array).erase(p)
	_count(stats, "wechsel|%s|%s" % [from_region, region], 1)
	_count(stats, "wechsel_ovr10|%s|%s" % [from_region, region], roundi(p.overall() * 10.0))
	if not p.region_years.has(region):
		p.region_years[region] = int(MarketRules.param("residenz_jahre", 4)) if MarketRules.is_native(p, region) else 0
	p.team_short = team.short
	p.free_since = 0
	MoraleRules.reset_for_new_team(p)
	var years: int = MarketRules.extension_years(p)
	var first: int = year + 1 if window.is_empty() else year
	salary = SalaryRules.clamp_salary(p, region, salary)
	p.contract = Contract.make(team.short, salary, first, first + years - 1, MarketRules.buyout_for(p, years, region))
	var released: Variant = o.get("release")
	if team.players.size() >= int(MarketRules.param("kader_max", 8)):
		# Kader voll: der verdrängte Starter des Star-Angebots geht; ist er schon weg (z. B. in
		# derselben Runde verkauft), geht der schwächste Ersatzspieler (Korrektur 12.12.2026,
		# vorher konnte der Kader so auf 9 Spieler wachsen).
		if released == null or not team.players.has(released):
			released = _weakest_bench(team)
		if released != null:
			_sell_displaced(ctx, team, wl, released)
	team.players.append(p)
	_log_transfer(stats, p, seller.short if seller != null else "", team.short, fee, salary, window)
	var current: Player = team.get_player(p.role)
	if current == p or current == null or p.overall() > current.overall():
		team.lineup[p.role] = p
	var neu: Array = stats.get("neu", [])
	neu.append(p.display_name())
	stats["neu"] = neu
	_count(stats, "verpflichtet", 1)
	_count(stats, "angebote_verpflichtete", offer_count)
	_count(stats, "gehalt_summe", salary)
	_count(stats, "forderung_summe", roundi(float(o["demand"])))
	if float(o.get("ambition", 1.0)) < 1.0:
		_count(stats, "ambitions_rabatt", 1)
	if o["kind"] == "upgrade":
		_count(stats, "upgrades", 1)
	if o["kind"] == "star":
		_count(stats, "stars", 1)
	if o["kind"] == "talent" or _is_talent(p):
		_count(stats, "talente", 1)
	if not o["resident"]:
		_count(stats, "importe", 1)
	if not window.is_empty():
		_count(stats, "fenster_wechsel|" + window, 1)
		_count(stats, "fenster_gehalt|" + team.short, salary)
	var rec: YearRecord = ctx["rec"]
	if rec != null:
		rec.promoted.append({"name": p.display_name(), "team": team.short, "role": p.role, "for": "",
			"aus": "Runde %d" % int(ctx["round"])})


## Wechselliste für die Oberfläche (UI4, 12.12.2026; nur Chronik, ändert nichts an der
## Simulation): je Wechsel ein Eintrag "Gamertag|Rolle|von|nach|Ablöse|Gehalt|Fenster|OVR|
## Woche|Alter" in stats["wechsel_liste"]. von "" = vereinslos; Fenster "" = Hauptfenster,
## "opener"/"mym" = kleine Fenster, "notfall" = Notfallregel bzw. Kader auffüllen; Woche = Woche
## des Jahres (1-basiert).
func _log_transfer(stats: Dictionary, p: Player, from_short: String, to_short: String, fee: int, salary: int,
		window: String) -> void:
	var list: Array = stats.get("wechsel_liste", [])
	list.append("%s|%s|%s|%s|%d|%d|%s|%.1f|%d|%d" % [p.display_name(), p.role, from_short, to_short, fee, salary, window,
			p.overall(), week + 1, p.age])
	stats["wechsel_liste"] = list


## Schwächster Spieler ohne Stammplatz (für einen vollen Kader), oder null.
static func _weakest_bench(team: Team) -> Player:
	var weakest: Player = null
	for q: Player in team.players:
		if not team.is_starter(q) and (weakest == null or q.overall() < weakest.overall()):
			weakest = q
	return weakest


## Verdrängter Starter bei einem Star-Angebot mit vollem Kader: Verkauf an das Team, bei
## dem er am meisten verbessert (er wäre dort Starter, sein Vertrag passt in dessen
## Rahmen, die Ablöse = Buyout × verkauf_anteil passt ins Ablöse-Budget, Importplatz
## frei) und das er annimmt (U ≥ verkauf_u_schwelle). Der Käufer übernimmt den Vertrag.
## Findet sich keiner, wird der Vertrag ohne Ablöse aufgelöst (Spieler vereinslos).
func _sell_displaced(ctx: Dictionary, team: Team, wl: WorldLeague, p: Player) -> void:
	var stats: Dictionary = ctx["stats"]
	var maximum: int = int(MarketRules.param("kader_max", 8))
	var fee: int = MarketRules.round_to(float(p.contract.buyout) * MarketRules.param("verkauf_anteil", 0.5),
			MarketRules.param("gehalt_runden", 1000))
	var best: Team = null
	var best_wl: WorldLeague = null
	var best_gain: float = 0.0
	for owl: WorldLeague in leagues:
		var region: String = owl.league.region
		for buyer: Team in owl.teams:
			if buyer == team or buyer.players.size() >= maximum or (ctx["excluded"] as Dictionary).has(buyer.short):
				continue
			if _buyouts_used(ctx, buyer) >= int(MarketRules.param("abloese_kaeufe_max", 1)):
				continue
			var room: int = _market_room(ctx, buyer)
			if room >= 0 and p.contract.salary > room:
				continue
			if fee > roundi(MarketRules.param("ablose_budget_anteil", 0.5) * maxi(0, buyer.budget)):
				continue
			var starter: Player = buyer.get_player(p.role)
			var gain: float = p.overall() - (starter.overall() if starter != null else 0.0)
			if gain <= best_gain:
				continue
			if not MarketRules.counts_as_resident(p, region) and _lineup_imports(buyer, region, p.role) >= owl.league.import_max:
				continue
			if MarketRules.offer_utility(p, buyer, region, p.contract.salary, true, false) < MarketRules.param("verkauf_u_schwelle", 0.4):
				continue
			best = buyer
			best_wl = owl
			best_gain = gain
	if best == null:
		_release(team, p, wl.league.region)
		_count(stats, "aufgeloest", 1)
		return
	_remove_from_team(team, p)
	team.budget += fee
	best.budget -= fee
	var region: String = best_wl.league.region
	if not p.region_years.has(region):
		p.region_years[region] = int(MarketRules.param("residenz_jahre", 4)) if MarketRules.is_native(p, region) else 0
	p.team_short = best.short
	p.contract.team = best.short
	MoraleRules.reset_for_new_team(p)
	best.players.append(p)
	best.lineup[p.role] = p
	_log_transfer(stats, p, team.short, best.short, fee, p.contract.salary, str(ctx["window"]))
	var neu: Array = stats.get("neu", [])
	neu.append(p.display_name())
	stats["neu"] = neu
	_count(stats, "verkauft", 1)
	_count(stats, "abloese_kauf|%s|%s" % [str(ctx["window"]), best.short], 1)
	_count(stats, "ablose_n", 1)
	_count(stats, "ablose_summe", fee)
	_count(stats, "ablose_buyout", p.contract.buyout)
	_count(stats, "verkauf_ein|" + wl.id(), fee)
	_count(stats, "wechsel|%s|%s" % [wl.league.region, region], 1)
	_count(stats, "wechsel_ovr10|%s|%s" % [wl.league.region, region], roundi(p.overall() * 10.0))


## Gehaltsrahmen eines Teams in einer Runde: Hauptfenster wie V4 (Chronik dieses Jahres);
## kleines Fenster: Rahmen aus der Chronik des Vorjahres (−1, wenn es keine gibt).
func _market_limit(ctx: Dictionary, team: Team) -> int:
	if (ctx["window"] as String).is_empty():
		return _payroll_limit(team, ctx["rec"])
	return _payroll_limit(team, get_year_record(year - 1))


## Freier Gehaltsrahmen in einer Runde (−1 = ohne Rahmen). Hauptfenster: Rahmen −
## Gehälter, die über dieses Jahr hinaus laufen. Kleines Fenster: fenster_budget_anteil ×
## Kontostand minus die in den kleinen Fenstern dieses Jahres schon vergebenen Gehälter.
func _market_room(ctx: Dictionary, team: Team) -> int:
	if (ctx["window"] as String).is_empty():
		return _round_room(team, ctx["rec"])
	var spent: int = int(window_stats.get("fenster_gehalt|" + team.short, 0))
	return maxi(0, roundi(MarketRules.param("fenster_budget_anteil", 0.1) * maxi(0, team.budget)) - spent)


## Nicht-Residenten in der Aufstellung, ohne den Starter der Rolle role (der würde
## verdrängt).
static func _lineup_imports(team: Team, region: String, role: String) -> int:
	var n: int = 0
	for r: String in RiftSim.ROLES:
		if r == role:
			continue
		var s: Player = team.get_player(r)
		if s != null and not MarketRules.counts_as_resident(s, region):
			n += 1
	return n


## Unzufriedenheit eines Spielers unter Vertrag (senkt im Vergleich sein U im aktuellen
## Team): u_bank_unzufrieden × (1 − Spielanteil / bank_grenze), wenn er weniger als
## bank_grenze der Spiele seines Teams in diesem Jahr gemacht hat (Spielanteil = seine
## Spiele / Spiele des meisteingesetzten Mitspielers), plus u_lohn_unzufrieden ×
## (Forderung / Gehalt − 1), begrenzt 0–1.
func _discontent(p: Player, team: Team, games: Dictionary, perf: float, with_pay: bool = true) -> float:
	var most: int = 0
	for q: Player in team.players:
		most = maxi(most, int(games.get(q.display_name(), 0)))
	var share: float = 1.0 if most == 0 else float(games.get(p.display_name(), 0)) / most
	var limit: float = maxf(0.01, MarketRules.param("bank_grenze", 0.5))
	var bench: float = MarketRules.param("u_bank_unzufrieden", 0.15) * clampf(1.0 - share / limit, 0.0, 1.0)
	if not with_pay:
		return bench
	var salary: float = maxf(1.0, p.contract.salary if p.contract != null else 1.0)
	var pay: float = MarketRules.param("u_lohn_unzufrieden", 0.2) \
			* clampf(MarketRules.demand_with_reputation(p, perf, 1.0, region_of_team(team)) / salary - 1.0, 0.0, 1.0)
	return bench + pay


## Starter einer Rolle neu setzen: höchster OVR derselben Rolle, sonst Rolle frei.
static func _best_in_role(team: Team, role: String) -> void:
	var best: Player = null
	for q: Player in team.players:
		if q.role == role and (best == null or q.overall() > best.overall()):
			best = q
	if best == null:
		team.lineup.erase(role)
	else:
		team.lineup[role] = best


## Fenster schließt (Woche 6): Notfallregel und Aufstellungen. Fehlt einer Rolle ein
## Spieler, verpflichtet das Team den besten Vereinslosen der Region, dessen Forderung
## in den Rahmen passt (sonst den günstigsten, gibt es keinen, ein neues Talent); danach
## jeden Kader auf kader_min auffüllen. Aufstellung je Rolle: höchster OVR. Dazu die
## Zahlen für die Chronik (Starterwechsel, Pool, Teams über dem Gehaltsrahmen).
func _close_window() -> void:
	var rec: YearRecord = get_year_record(year)
	if rec != null and int(rec.transfers.get("geschlossen", 0)) == 1:
		return
	if not PlayerGenerator.is_ready():
		return
	var rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:notfall", 0))
	var name_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:notfall:namen", 0))
	var market_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:notfall:markt", 0)) \
			if MarketRules.is_ready() else null
	_late_retirements(rec)
	var used: Dictionary = _used_names()
	var allow_female: bool = settings == null or settings.spielerinnen
	var limits: Dictionary = {}
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			limits[team.short] = _payroll_limit(team, rec) if MarketRules.is_ready() else -1
	var emergency: int = 0
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			var before: int = team.players.size()
			for role: String in RiftSim.ROLES:
				if team.get_player(role) == null:
					# Kader voll, aber Rolle leer: zuerst den schwächsten Ersatzspieler freistellen
					# (Korrektur 12.12.2026, vorher wuchs der Kader so auf 9 Spieler).
					if team.players.size() >= int(MarketRules.param("kader_max", 8)):
						var spare: Player = _weakest_bench(team)
						if spare != null:
							_release(team, spare, wl.league.region)
					var signed: Player = _sign_free_agent(team, wl, role, rec, rng, name_rng, market_rng, used,
							allow_female, year + 1, _payroll_room(team, limits))
					team.lineup[role] = signed
					if rec != null:
						rec.promoted.append({"name": signed.display_name(), "team": team.short, "role": role,
							"for": "", "aus": "Notfall"})
			_fill_roster(team, wl, rec, rng, name_rng, market_rng, used, allow_female, year + 1, limits)
			emergency += team.players.size() - before
			_set_best_lineup(team, wl)
	if rec == null:
		return
	rec.transfers["notfall"] = emergency
	var before_map: Dictionary = {}
	for e: Variant in rec.transfers.get("starter_vorher", []):
		var parts: PackedStringArray = str(e).split("|")
		if parts.size() == 3:
			before_map[parts[0] + "|" + parts[1]] = parts[2]
	var changes: int = 0
	var over: int = 0
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for role: String in RiftSim.ROLES:
				var key: String = team.short + "|" + role
				var now: Player = team.get_player(role)
				if before_map.has(key) and (now == null or now.display_name() != str(before_map[key])):
					changes += 1
			var limit: int = int(limits.get(team.short, -1))
			if limit >= 0 and _committed_payroll(team) > limit:
				over += 1
	rec.transfers["starterwechsel"] = changes
	rec.transfers["ueber_rahmen"] = over
	# Chemistry-Abzug (V7): je neuem Starter chem_neuer_starter weniger Team-Chemistry.
	var chem_loss: float = MarketRules.param("chem_neuer_starter", 8) if MarketRules.is_ready() else 0.0
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			var n: int = 0
			var returning: int = 0  # Comeback-Spieler unter den neuen Startern (V8e)
			for role: String in RiftSim.ROLES:
				var key: String = team.short + "|" + role
				var now: Player = team.get_player(role)
				if before_map.has(key) and (now == null or now.display_name() != str(before_map[key])):
					n += 1
					if now != null and now.comeback_year == year:
						returning += 1
			_count(rec.transfers, "starterwechsel_teams|%d" % mini(n, 3), 1)
			if n > 0 and chem_loss > 0.0:
				var before_chem: float = team.chemistry
				team.chemistry = maxf(0.0, team.chemistry - chem_loss * n
						- PlayerGenerator.param("rt_comeback_chem", 0.0) * returning)
				_count(rec.transfers, "chem_abzug10", roundi((before_chem - team.chemistry) * 10.0))
	var team_of: Dictionary = {}
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for q: Player in team.players:
				team_of[q.display_name()] = team.short
	var per_star: Dictionary = {}
	for e: Variant in rec.transfers.get("pokern", []):
		var parts: PackedStringArray = str(e).split("|")
		if parts.size() != 3:
			continue
		per_star[parts[1]] = int(per_star.get(parts[1], 0)) + 1
		if str(team_of.get(parts[1], "")) == parts[0]:
			_count(rec.transfers, "pokern_erfolg", 1)
		elif str(team_of.get(parts[2], "")) == parts[0]:
			_count(rec.transfers, "pokern_zurueck", 1)
		else:
			_count(rec.transfers, "pokern_verloren", 1)
	if not per_star.is_empty():
		var most: int = 0
		for star: Variant in per_star:
			most = maxi(most, int(per_star[star]))
		rec.transfers["pokern_stars"] = per_star.size()
		rec.transfers["pokern_je_star_max"] = most
	var best_free: Player = null
	var best_region: String = ""
	for region: String in regions():
		for q: Player in free_agents_in(region):
			if q.overall() >= 88.0:
				_count(rec.transfers, "frei_88", 1)
			if q.overall() >= 90.0:
				_count(rec.transfers, "frei_90", 1)
			if best_free == null or q.overall() > best_free.overall():
				best_free = q
				best_region = region
	if best_free != null:
		var years: int = year - best_free.free_since if best_free.free_since > 0 else 0
		var best_text: Array[String] = ["%s (%s, %s, OVR %.1f, %d J., REP %d, %d Jahre ohne Vertrag)" % [
			best_free.display_name(), best_free.role, best_region, best_free.overall(), best_free.age,
			best_free.reputation, years]]
		rec.transfers["bester_vereinsloser"] = best_text
	var old: Dictionary = {}
	for n: Variant in rec.transfers.get("pool_alt", []):
		old[str(n)] = true
	var pool: int = 0
	var stayed: int = 0
	for region: String in regions():
		for p: Player in free_agents_in(region):
			pool += 1
			if old.has(p.display_name()):
				stayed += 1
	rec.transfers["pool_ende"] = pool
	rec.transfers["pool_vorjahr"] = stayed
	rec.transfers["geschlossen"] = 1


## Aufstellung je Rolle: der Spieler mit dem höchsten OVR (Gleichstand: der bisherige),
## danach die Importregel im Line-up.
static func _set_best_lineup(team: Team, wl: WorldLeague) -> void:
	for role: String in RiftSim.ROLES:
		var best: Player = team.get_player(role)
		if best == null:
			continue
		for p: Player in team.players:
			if p.role == role and p.overall() > best.overall():
				best = p
		team.lineup[role] = best
	MarketRules.enforce_import_rule(team, wl.league.region, wl.league.import_max,
			func(p: Player) -> float: return p.overall())


## Freier Gehaltsrahmen in einer Transferrunde (−1 = ohne Rahmen).
func _round_room(team: Team, rec: YearRecord) -> int:
	var limit: int = _payroll_limit(team, rec)
	if limit < 0:
		return -1
	return maxi(0, limit - _committed_payroll(team))


## Resident für die Importregel (siehe MarketRules.counts_as_resident).
static func _counts_as_resident(p: Player, region: String) -> bool:
	return MarketRules.counts_as_resident(p, region)


static func _is_native(p: Player, region: String) -> bool:
	return MarketRules.is_native(p, region)


## Zähler in einer Transfer-Statistik erhöhen (Chronik oder window_stats).
static func _count(stats: Dictionary, key: String, amount: int) -> void:
	stats[key] = int(stats.get(key, 0)) + amount


## Preis-Maßstab der KI: ein Kaderplatz-Anteil am Gehaltsrahmen des Teams (Rahmen /
## preis_kaderplaetze); ohne Rahmen das Durchschnittsgehalt der Liga.
func _price_scale(team: Team, limit: int, wl: WorldLeague) -> float:
	if limit > 0:
		return float(limit) / maxf(1.0, MarketRules.param("preis_kaderplaetze", 6))
	return _average_salary(wl)


## Faktor auf die Forderung eines Vereinslosen in einer Transferrunde: Jahre ohne
## Vertrag (seit free_since) und Runden ohne Vertrag in diesem Fenster (Runde 1 = 0).
func _fa_factor(p: Player, round_no: int) -> float:
	var years: int = year - p.free_since if p.free_since > 0 else 0
	var f: float = MarketRules.free_agent_factor(years, round_no - 1)
	if p.comeback_year > 0 and p.comeback_year == year:
		f *= PlayerGenerator.param("rt_comeback_forderung", 1.0)  # Comeback (V8e): leicht gesenkt
	return f


## Durchschnittsgehalt der Spieler einer Liga (Maßstab für den Preis ohne Rahmen).
static func _average_salary(wl: WorldLeague) -> float:
	var total: float = 0.0
	var n: int = 0
	for team: Team in wl.teams:
		for p: Player in team.players:
			if p.contract != null:
				total += p.contract.salary
				n += 1
	return total / maxi(1, n)


## Ligaspiele des laufenden Jahres je Gamertag (alle bisher gespielten Splits).
func _season_games() -> Dictionary:
	var result: Dictionary = {}
	for wl: WorldLeague in leagues:
		for split: int in range(1, 4):
			var r: SplitRecord = wl.record_for(year, split)
			if r == null or r.season == null:
				continue
			for t: SeasonTeam in r.season.teams:
				for sp: SeasonPlayer in t.players:
					var key: String = sp.player.display_name()
					result[key] = int(result.get(key, 0)) + sp.games
	return result


## Saisonleistung des Jahres je Gamertag (0–1, 0,5 = wie erwartet) aus den Ligaspielen
## aller drei Splits. Erwartete Note je Spiel = Notenschnitt der Liga im Split +
## leistung_ovr_steigung × (OVR zu Splitbeginn − Liga-Ø-OVR). Internationale Turniere
## zählen noch nicht. Ohne Saisondaten (z. B. alter Spielstand): leer = neutral.
func _season_performance() -> Dictionary:
	var agg: Dictionary = {}
	var slope: float = MarketRules.param("leistung_ovr_steigung", 0.28)
	var form_center: float = 71.0
	for wl: WorldLeague in leagues:
		for split: int in range(1, 4):
			var r: SplitRecord = wl.record_for(year, split)
			if r == null or r.season == null:
				continue
			var s: Season = r.season
			form_center = float(s._c["formCenter"])
			var games: int = 0
			var grades: float = 0.0
			var ovr_sum: float = 0.0
			for t: SeasonTeam in s.teams:
				for sp: SeasonPlayer in t.players:
					games += sp.games
					grades += sp.grade_sum
					ovr_sum += sp.start_ovr * sp.games
			if games == 0:
				continue
			var mean_grade: float = grades / games
			var mean_ovr: float = ovr_sum / games
			for t: SeasonTeam in s.teams:
				for sp: SeasonPlayer in t.players:
					var key: String = sp.player.display_name()
					if not agg.has(key):
						agg[key] = {"games": 0, "grade_sum": 0.0, "expected_sum": 0.0, "mvps": 0, "form_sum": 0.0, "form_n": 0}
					var a: Dictionary = agg[key]
					a["games"] = int(a["games"]) + sp.games
					a["grade_sum"] = float(a["grade_sum"]) + sp.grade_sum
					a["expected_sum"] = float(a["expected_sum"]) + sp.games * (mean_grade + slope * (sp.start_ovr - mean_ovr))
					a["mvps"] = int(a["mvps"]) + sp.mvps
					if sp.games > 0:
						for h: Dictionary in sp.history.slice(1):
							a["form_sum"] = float(a["form_sum"]) + float(h["form"])
							a["form_n"] = int(a["form_n"]) + 1
	var result: Dictionary = {}
	for key: Variant in agg:
		result[key] = MarketRules.season_performance(agg[key], form_center)
	return result


## Reihenfolge der Entscheidungen im Team: Starter vor Ersatz, Talente vor anderen
## Ersatzspielern, sonst nach OVR.
func _keep_priority(team: Team, p: Player) -> float:
	var value: float = p.overall()
	if team.is_starter(p):
		value += 1000.0
	elif _is_talent(p):
		value += 500.0
	return value


func _is_talent(p: Player) -> bool:
	return p.age <= int(MarketRules.param("talent_alter_bis", 21)) \
			and p.potential - p.overall() >= MarketRules.param("talent_pot_abstand", 8)


## Will das Team den Spieler grundsätzlich halten? Starter ja (ob ein Vereinsloser
## besser ist und ob das Budget reicht, prüft der Aufrufer). Ersatzspieler: nicht ab
## ersatz_alter_grenze; Talente ja; sonst nur, wenn der Kader ohne ihn unter kader_min
## fiele (wer schon gegangen ist, steht nicht mehr im Kader).
func _team_wants(team: Team, p: Player, starter: bool) -> bool:
	if starter:
		return true
	if p.age >= int(MarketRules.param("ersatz_alter_grenze", 31)):
		return false
	if _is_talent(p):
		return true
	return team.players.size() - 1 < int(MarketRules.param("kader_min", 6))


static func _remove_from_team(team: Team, p: Player) -> void:
	team.players.erase(p)
	for role: Variant in team.lineup.keys():
		if team.lineup[role] == p:
			team.lineup.erase(role)


## Rookies einer Region (Offseason-Woche 1, V7c, 12.12.2026): Regler statt fester Prozente.
## Rücktritte aus Kadern + round(pool_ausgleich × (Ziel-Pool − Pool der Region jetzt)).
## Ziel-Pool = pool_ziel_je_team × Teams der Region. Der Pool wird nach den Rücktritten
## gezählt, vor den Vertragsenden. Grenzen seit V8a je Region aus regions.csv
## (rookie_min, rookie_max); fehlen sie, gilt wie in V7c mindestens die Rücktritte,
## höchstens das Doppelte. Ohne pool_ziel_je_team (alte Daten) gilt wie vorher
## Rücktritte plus rookie_extra.
func _rookie_count(region: String, retired: int) -> int:
	var per_team: float = PlayerGenerator.param("pool_ziel_je_team", -1.0)
	if per_team < 0.0:
		return ceili(retired * (1.0 + PlayerGenerator.param("rookie_extra", 0.05)) - 1e-9)
	var teams: int = 0
	for wl: WorldLeague in leagues:
		if wl.league.region == region:
			teams += wl.teams.size()
	var target: float = per_team * teams
	var gap: float = target - free_agents_in(region).size()
	var count: int = retired + roundi(PlayerGenerator.param("pool_ausgleich", 0.5) * gap)
	var limits: Array[int] = PlayerGenerator.rookie_limits(region)
	var low: int = limits[0] if limits[0] >= 0 else retired
	var high: int = limits[1] if limits[1] >= 0 else 2 * retired
	return clampi(count, low, maxi(low, high))


## Erzeugen Rücktritte aus dem Pool der Vereinslosen Nachwuchs? Seit V7b nicht mehr
## (rookie_aus_pool 0 in generator.csv): Nur wer aus einem Kader zurücktritt, macht einen
## Platz frei; sonst wächst der Pool Jahr für Jahr.
static func _rookies_for_pool() -> bool:
	return PlayerGenerator.param("rookie_aus_pool", 0) > 0.0


## Rücktritt nach Alter (Offseason-Woche 1), mit Professionalität (V7).
func _retires(p: Player, rng: RiftSim.Rng) -> bool:
	var chance: float = PlayerGenerator.retire_chance(p.age)
	if chance <= 0.0:
		return false
	return rng.next_float() < chance * PlayerGenerator.pro_retire_factor(p)


## Eintrag der Chronik. reason: "alter", "kein_angebot", "nur_bank", "lange_vereinslos" (V7).
## "titel" und "rep" (UI4, 12.12.2026, nur Chronik): Erfolge als "schlüssel=anzahl;…" (wie
## Player.honors) und Reputation beim Rücktritt, damit Historie und Bestenlisten sie behalten.
func _retired_entry(p: Player, team_short: String, region: String, reason: String = "alter") -> Dictionary:
	var keys: Array = p.honors.keys()
	keys.sort()
	var titles: PackedStringArray = []
	for key: Variant in keys:
		titles.append("%s=%d" % [key, int(p.honors[key])])
	return {"name": p.display_name(), "team": team_short, "region": region, "role": p.role, "age": p.age,
		"ovr": snappedf(p.overall(), 0.1), "grund": reason, "pro": p.professionalism, "titel": ";".join(titles),
		"rep": p.reputation}


## Merkt sich einen Zurückgetretenen für ein mögliches Comeback (V8e), wenn er die Grenzen
## erfüllt: noch kein Comeback, OVR beim Rücktritt ab rt_comeback_min_ovr, im nächsten Jahr
## höchstens rt_comeback_max_alter. Der Spieler verliert Vertrag und Team.
func _remember_retired(p: Player, region: String, team_short: String) -> void:
	if not PlayerGenerator.is_ready() or p.comeback_year > 0:
		return
	if p.overall() < PlayerGenerator.param("rt_comeback_min_ovr", 999.0) \
			or p.age + 1 > int(PlayerGenerator.param("rt_comeback_max_alter", 0)):
		return
	p.contract = null
	p.team_short = ""
	retired_pool.append({"player": p, "year": year, "ovr": snappedf(p.overall(), 0.1), "region": region,
		"team": team_short})


## Comebacks (V8e, Offseason-Woche 1 vor dem Transferfenster). Zuerst fallen alle aus dem
## Ruhestand, deren Rücktritt mehr als rt_comeback_max_jahre her ist oder die zu alt wären.
## Jeder andere würfelt einmal: rt_comeback_chance, × rt_comeback_rep_faktor ab REP
## rt_comeback_rep_ab, × rt_comeback_jahr2_faktor ab dem zweiten Jahr. Bei Rückkehr:
## Alter nachgezogen, alle fünf Werte um einen Formverlust zwischen rt_comeback_verlust_min
## und _max niedriger (kommt zu Beginn der drei Splits zu je einem Drittel zurück, siehe
## _comeback_recovery), Form auf die Mitte, vereinslos in seiner Region (Forderung ×
## rt_comeback_forderung, siehe _fa_factor). Chronik: transfers["comebacks"] als
## "Gamertag|Rolle|Region|Alter|OVR beim Rücktritt|OVR jetzt|Rücktrittsjahr|letztes Team".
func _comebacks(rec: YearRecord) -> void:
	var max_years: int = int(PlayerGenerator.param("rt_comeback_max_jahre", 2))
	var max_age: int = int(PlayerGenerator.param("rt_comeback_max_alter", 29))
	var rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:comeback", 0))
	var keep: Array[Dictionary] = []
	var back: Array[String] = []
	for e: Dictionary in retired_pool:
		var p: Player = e["player"]
		var since: int = year - int(e["year"])
		var age_now: int = p.age + since
		if since > max_years or age_now > max_age:
			continue
		if since < 1:
			keep.append(e)
			continue
		var chance: float = PlayerGenerator.param("rt_comeback_chance", 0.0)
		if p.reputation >= int(PlayerGenerator.param("rt_comeback_rep_ab", 70)):
			chance *= PlayerGenerator.param("rt_comeback_rep_faktor", 1.0)
		if since >= 2:
			chance *= PlayerGenerator.param("rt_comeback_jahr2_faktor", 1.0)
		if rng.next_float() >= chance:
			keep.append(e)
			continue
		p.age = age_now
		var loss: float = PlayerGenerator.param("rt_comeback_verlust_min", 2.0) + rng.next_float() \
				* (PlayerGenerator.param("rt_comeback_verlust_max", 4.0) - PlayerGenerator.param("rt_comeback_verlust_min", 2.0))
		p.mechanics = maxf(1.0, p.mechanics - loss)
		p.laning = maxf(1.0, p.laning - loss)
		p.macro = maxf(1.0, p.macro - loss)
		p.teamwork = maxf(1.0, p.teamwork - loss)
		p.mental = maxf(1.0, p.mental - loss)
		if p.has_form():
			p.form = float(RiftSim.DEFAULTS["formCenter"])
		p.comeback_year = year
		p.comeback_rest = loss
		p.comeback_step = loss / 3.0
		p.free_since = year
		var region: String = e["region"]
		if not free_agents.has(region):
			free_agents[region] = []
		(free_agents[region] as Array).append(p)
		back.append("%s|%s|%s|%d|%.1f|%.1f|%d|%s" % [p.display_name(), p.role, region, p.age, float(e["ovr"]),
				p.overall(), int(e["year"]), e["team"]])
	retired_pool = keep
	rec.transfers["comebacks"] = back


## Aufholen nach einem Comeback (V8e): Zu Beginn jedes Splits bekommt jeder Spieler mit
## offenem Formverlust comeback_step (ein Drittel des Verlusts) auf alle fünf Werte zurück,
## bis comeback_rest aufgebraucht ist. So ist der Verlust nach dem ersten Jahr aufgeholt
## (das normale Training wirkt mit 27–29 Jahren kaum). Ohne Zufall.
func _comeback_recovery() -> void:
	var everyone: Array[Player] = []
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			everyone.append_array(team.players)
	for region: String in regions():
		everyone.append_array(free_agents_in(region))
	for p: Player in everyone:
		if p.comeback_rest <= 0.0:
			continue
		var back: float = minf(p.comeback_rest, p.comeback_step)
		p.mechanics = minf(99.0, p.mechanics + back)
		p.laning = minf(99.0, p.laning + back)
		p.macro = minf(99.0, p.macro + back)
		p.teamwork = minf(99.0, p.teamwork + back)
		p.mental = minf(99.0, p.mental + back)
		p.comeback_rest = maxf(0.0, p.comeback_rest - back)
		if p.comeback_rest < 0.001:
			p.comeback_rest = 0.0


## Rücktritte aus Zuschlägen (V7), wenn das Fenster schließt (Offseason-Woche 6, vor der
## Notfallregel): Jeder Vereinslose würfelt einmal mit der Summe seiner Zuschläge
## (PlayerGenerator.retire_surcharges) × Professionalitäts-Faktor. Grund in der Chronik
## ist der größte Zuschlag. Nachwuchs gibt es dafür seit V7b nicht (es sind nur
## Vereinslose, siehe _rookies_for_pool); mit rookie_aus_pool 1 wie in Woche 1.
func _late_retirements(rec: YearRecord) -> void:
	if rec == null or int(rec.transfers.get("ruecktritt_w6", 0)) == 1:
		return
	rec.transfers["ruecktritt_w6"] = 1
	var rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:retire:w6", 0))
	var rookie_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:rookies:w6", 0))
	var name_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:names:w6", 0))
	var offered: Dictionary = {}
	for tag: Variant in rec.transfers.get("fa_angebot", []):
		offered[str(tag)] = true
	var starter_offer: Dictionary = {}
	for tag: Variant in rec.transfers.get("fa_angebot_start", []):
		starter_offer[str(tag)] = true
	var tier_of: Dictionary = {}
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			tier_of[team.short] = wl.league.tier
	var former_starter: Dictionary = {}
	for e: Variant in rec.transfers.get("starter_vorher", []):
		var parts: PackedStringArray = str(e).split("|")
		if parts.size() == 3 and int(tier_of.get(parts[0], 0)) == 1:
			former_starter[parts[2]] = true
	var retired_roles: Dictionary = {}
	for region: String in regions():
		var stay: Array[Player] = []
		for p: Player in free_agents_in(region):
			var tag: String = p.display_name()
			var free_years: int = year - p.free_since if p.free_since > 0 else 0
			var parts: Dictionary = PlayerGenerator.retire_surcharges(p, offered.has(tag), starter_offer.has(tag),
					former_starter.has(tag), free_years)
			var total: float = 0.0
			var reason: String = ""
			for key: String in ["kein_angebot", "nur_bank", "lange_vereinslos"]:
				var part: float = float(parts[key])
				total += part
				if part > 0.0 and (reason.is_empty() or part > float(parts[reason])):
					reason = key
			if total > 0.0 and rng.next_float() < clampf(total * PlayerGenerator.pro_retire_factor(p), 0.0, 1.0):
				rec.retired.append(_retired_entry(p, "", region, reason))
				_remember_retired(p, region, "")
				if _rookies_for_pool():
					_add_role(retired_roles, region, p.role)
			else:
				stay.append(p)
		free_agents[region] = stay
	var used: Dictionary = _used_names()
	var allow_female: bool = settings == null or settings.spielerinnen
	var women_min: int = int(PlayerGenerator.param("spielerinnen_min_je_rolle", 3))
	var market_rng: RiftSim.Rng = RiftSim.make_rng(sub_seed(world_seed, year, "offseason:markt:w6", 0))
	for region: String in regions():
		var roles: Array = retired_roles.get(region, [])
		var count: int = ceili(roles.size() * (1.0 + PlayerGenerator.param("rookie_extra", 0.05)) - 1e-9)
		var natives: PackedStringArray = PlayerGenerator.region_languages(region)
		for i: int in count:
			var role: String = roles[i] if i < roles.size() else RiftSim.ROLES[rookie_rng.int_range(0, 4)]
			var female: bool = allow_female and _count_women(region, role) < women_min
			var rookie: Player = _add_rookie(rec, region, role, female, allow_female, rookie_rng, name_rng, used)
			if MarketRules.is_ready():
				_fill_player_market(rookie, 0, region, natives, market_rng)


static func _add_role(map: Dictionary, region: String, role: String) -> void:
	if not map.has(region):
		map[region] = []
	(map[region] as Array).append(role)


func _add_rookie(rec: YearRecord, region: String, role: String, force_female: bool, allow_female: bool,
		rng: RiftSim.Rng, name_rng: RiftSim.Rng, used: Dictionary) -> Player:
	var p: Player = PlayerGenerator.make_rookie(region, role, force_female, allow_female, rng, name_rng, used,
			settings == null or settings.regionale_entwicklung == GameSettings.RegionaleEntwicklung.REALISTISCH)
	p.free_since = year
	if not free_agents.has(region):
		free_agents[region] = []
	(free_agents[region] as Array).append(p)
	if rec != null:
		rec.rookies.append(p.display_name())
		_count(rec.transfers, "rookie_n|" + region, 1)
		_count(rec.transfers, "rookie_ovr10|" + region, roundi(p.overall() * 10.0))
	return p


## Spielerinnen einer Rolle in einer Region (Teams und vereinslos).
func _count_women(region: String, role: String) -> int:
	var n: int = 0
	for wl: WorldLeague in leagues:
		if wl.league.region != region:
			continue
		for team: Team in wl.teams:
			for p: Player in team.players:
				if p.role == role and p.gender == "f":
					n += 1
	for p: Player in free_agents_in(region):
		if p.role == role and p.gender == "f":
			n += 1
	return n


## Alle vergebenen Gamertags (kleingeschrieben): aktive Spieler und alle früheren aus
## der Chronik. Neue Talente bekommen keinen davon.
func _used_names() -> Dictionary:
	var used: Dictionary = {}
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				used[p.display_name().to_lower()] = true
	for region: String in free_agents:
		for p: Player in free_agents[region]:
			used[p.display_name().to_lower()] = true
	for r: YearRecord in year_records:
		for row: Variant in r.snapshot:
			used[str(row[0]).to_lower()] = true
	return used


## Schnappschuss aller aktiven Spieler (siehe YearRecord.snapshot).
## Spalte 12 (UI4, 12.12.2026): Ligaspiele des Jahres (für ewige Bestenlisten; nur Chronik).
func _snapshot() -> Array:
	var games: Dictionary = _season_games()
	var rows: Array = []
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				rows.append(_snapshot_row(p, team.short, wl.league.region, int(games.get(p.display_name(), 0))))
	for region: String in regions():
		for p: Player in free_agents_in(region):
			rows.append(_snapshot_row(p, "", region, int(games.get(p.display_name(), 0))))
	return rows


static func _snapshot_row(p: Player, team_short: String, region: String, games: int) -> Array:
	return [p.display_name(), team_short, region, p.role, p.age, snappedf(p.overall(), 0.1),
		snappedf(p.mechanics, 0.1), snappedf(p.laning, 0.1), snappedf(p.macro, 0.1),
		snappedf(p.teamwork, 0.1), snappedf(p.mental, 0.1), games]


## Welcher Split für ein Turnier qualifiziert.
static func _qualifying_split(tournament_id: String) -> int:
	match tournament_id:
		"opener":
			return 1
		"mym":
			return 2
	return 3


## Plätze einer Liga bei einem Turnier (aus leagues.csv).
static func _slots(league: League, tournament_id: String) -> int:
	match tournament_id:
		"opener":
			return league.slots_opener
		"mym":
			return league.slots_mym
		"worlds":
			return league.slots_worlds
	return 0


## Turnier vorbei: Der Stand der Turnier-Teams (Werte, Form, Chemistry) geht als
## Kopie zurück in die Ligen. Das Turnier bleibt als Historie unverändert.
func _finish_tournament(t: Tournament) -> void:
	var first_out: Array[String] = []
	if not t.stages.is_empty():
		var places: Array[String] = t.placements()
		# Erste Stufe: die Teams, die nur dort spielten (am Ende der Platzierung)
		var later: Dictionary = {}
		for i: int in range(1, t.stages.size()):
			for short: String in t.stages[i].placements():
				later[short] = true
		for short: String in places:
			if not later.has(short):
				first_out.append(short)
	for team: Team in t.teams():
		var wl: WorldLeague = get_league(team.league)
		if wl == null:
			continue
		for i: int in wl.teams.size():
			if wl.teams[i].short == team.short:
				wl.teams[i] = team.copy()
				_morale_event(wl.teams[i], t.champion, t.runner_up(), first_out)


## Saisonform: Moral nach einem Split oder Turnier (Titel + sf_moral_titel, Finalist die
## Hälfte, frühes Aus − sf_moral_aus), begrenzt −1 bis 1.
static func _morale_event(team: Team, champion: String, runner_up: String, early_out: Array[String]) -> void:
	var change: float = 0.0
	if team.short == champion:
		change = PlayerGenerator.param("sf_moral_titel", 0.25)
	elif team.short == runner_up:
		change = PlayerGenerator.param("sf_moral_titel", 0.25) * 0.5
	elif early_out.has(team.short):
		change = -PlayerGenerator.param("sf_moral_aus", 0.15)
	team.morale = clampf(team.morale + change, -1.0, 1.0)


static func _player_label(s: Season, sp: SeasonPlayer) -> String:
	if sp == null:
		return ""
	return "%s (%s)" % [sp.player.display_name(), s.team_of(sp).short()]


## Legt die eigenen Liga-Serien und die Split-Finals eines Jahres ins Archiv.
func archive_league_matches(of_year: int) -> void:
	for wl: WorldLeague in leagues:
		for r: SplitRecord in wl.records:
			if r.year != of_year or r.season == null:
				continue
			var items: Array[Dictionary] = WorldQuery.competition_series(r.season)
			# Finale = letzte Serie Meister gegen Finalist (danach können noch Regional Finals kommen)
			var final_index: int = -1
			for i: int in items.size():
				var ser: Season.Series = items[i]["series"]
				if (ser.a == r.champion and ser.b == r.runner_up) or (ser.a == r.runner_up and ser.b == r.champion):
					final_index = i
			for i: int in items.size():
				var source: Season.Series = items[i]["series"]
				var final: bool = i == final_index
				if not final and (user_team.is_empty() or (source.a != user_team and source.b != user_team)):
					continue
				var entry := ArchivedSeries.new()
				entry.year = r.year
				entry.split = r.split
				entry.league_id = r.league_id
				entry.stage = items[i]["stage"]
				entry.is_final = final
				entry.series = _detached_series(source, r.league_id)
				match_archive.append(entry)


static func _detached_series(source: Season.Series, league_id: String) -> Season.Series:
	var s := Season.Series.new()
	s.a = source.a
	s.b = source.b
	s.best_of = source.best_of
	s.wins_a = source.wins_a
	s.wins_b = source.wins_b
	s.winner = source.winner
	var stubs: Array[Team] = []
	for team: Team in [source.games[0].team_a, source.games[0].team_b]:
		stubs.append(team_stub(team.short, team.name, league_id))
	for g: MatchResult in source.games:
		s.games.append(g.detached(stubs[0], stubs[1]))
	return s


## Team ohne Kader, nur zum Anzeigen archivierter Spiele.
static func team_stub(short: String, team_name: String, league_id: String) -> Team:
	var t := Team.new()
	t.short = short
	t.name = team_name
	t.league = league_id
	return t


## Neues Jahr: Woche 0, ganze Saisons des alten Jahres verwerfen (nur die
## Zusammenfassung im SplitRecord und das Archiv bleiben). Hält Speicher und Spielstände klein.
func _start_new_year() -> void:
	archive_league_matches(year)
	year += 1
	week = 0
	for wl: WorldLeague in leagues:
		for r: SplitRecord in wl.records:
			if r.year < year:
				r.season = null
