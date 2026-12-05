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
const PHASES: Array[Dictionary] = [
	{"id": "split1", "name": "Split 1", "weeks": 8, "split": 1},
	{"id": "first_stand", "name": "First Stand", "weeks": 1, "split": 0, "tournament": "first_stand"},
	{"id": "split2", "name": "Split 2", "weeks": 11, "split": 2},
	{"id": "msi", "name": "MSI", "weeks": 2, "split": 0, "tournament": "msi"},
	{"id": "split3", "name": "Split 3", "weeks": 10, "split": 3},
	{"id": "worlds", "name": "Worlds", "weeks": 5, "split": 0, "tournament": "worlds"},
	{"id": "offseason", "name": "Offseason", "weeks": 6, "split": 0, "offseason": true},
]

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


# --- Welt anlegen -----------------------------------------------------------

## Legt eine Welt an. teams und league_defs (aus der Database) werden nur gelesen.
static func create(teams: Array[Team], league_defs: Array[League], game_settings: GameSettings,
		seed_value: int) -> World:
	var w := World.new()
	w.world_seed = seed_value
	# Eigene Kopie: Jede Welt (und jeder Spielstand) hat ihre eigenen Einstellungen.
	w.settings = game_settings.duplicate() as GameSettings
	for def: League in league_defs:
		if def.tier != 1:
			continue  # Tier 2/3 kommen in einem späteren Teil
		var wl := WorldLeague.new()
		wl.league = def
		for team: Team in teams:
			if team.league == def.id:
				wl.teams.append(team.copy())
		if wl.teams.size() < MIN_TEAMS:
			push_warning("World: Liga %s hat nur %d Teams (mindestens %d), spielt nicht mit."
					% [def.id, wl.teams.size(), MIN_TEAMS])
			continue
		w.leagues.append(wl)
	w.ensure_rosters(false)
	w.init_market_data()
	w._ensure_women_start()
	return w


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
	var key: String = "%d|%d|%s|%d" % [base_seed, for_year, league_id, split]
	var h: int = 0x811C9DC5
	for b: int in key.to_utf8_buffer():
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h & 0x7FFFFFFF


# --- Kalender ---------------------------------------------------------------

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


## Turnier eines Jahres nach Preset-Id (z. B. "first_stand"), oder null.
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
func advance_week() -> void:
	var phase_before: int = phase_index()
	var year_before: int = year
	var phase: Dictionary = current_phase()
	var split: int = int(phase["split"])
	if split > 0:
		var weeks_left: int = int(phase["weeks"]) - week_in_phase()
		for wl: WorldLeague in leagues:
			if week_in_phase() == 0:
				_start_split(wl, split)
			_play_league_week(wl, weeks_left)
	elif phase.has("tournament"):
		var weeks_left: int = int(phase["weeks"]) - week_in_phase()
		var tournament_id: String = phase["tournament"]
		if week_in_phase() == 0 and get_tournament(year, tournament_id) == null:
			_start_tournament(tournament_id)
		var t: Tournament = get_tournament(year, tournament_id)
		if t != null and not t.done:
			t.advance_week(weeks_left)
			if t.done:
				_finish_tournament(t)
	elif phase.has("offseason"):
		var w: int = week_in_phase()
		var rounds: int = mini(int(MarketRules.param("transfer_runden", 4)), int(phase["weeks"]) - 2)
		if w == 0 and get_year_record(year) == null:
			_run_offseason()
		elif w >= 1 and w <= rounds:
			_transfer_round(w)
		elif w == rounds + 1:
			_close_window()
	week += 1
	if week >= weeks_per_year():
		_start_new_year()
	if year != year_before or phase_index() != phase_before:
		phase_ended.emit(phase_before, year_before)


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

## Format einer Liga in einem Split. Vorerst gilt für alle Ligen „Einheitlich“,
## egal was leagues.csv oder GameSettings.formate sagen (originalgetreue Formate
## kommen in einem späteren Teil).
func _format_for(_league: League, split: int) -> Dictionary:
	return UNIFORM_FORMATS[split - 1]


func _start_split(wl: WorldLeague, split: int) -> void:
	wl.format = _format_for(wl.league, split)
	wl.season = Season.create(wl.teams, {
		"seed": sub_seed(world_seed, year, wl.id(), split),
		"preset": wl.format["id"],
		"bestOf": wl.format["bestOf"],
		"keepForm": true,
	})


## Spielt die Schritte einer Liga in dieser Woche (siehe advance_week).
func _play_league_week(wl: WorldLeague, weeks_left: int) -> void:
	var s: Season = wl.season
	if s == null:
		return
	var remaining: int = _remaining_steps(s)
	var steps: int = ceili(float(remaining) / maxi(1, weeks_left))
	for i: int in steps:
		if not s.regular_done():
			s.play_week()
		else:
			s.play_playoff_round()
	if s.done:
		_finish_split(wl)


## Offene Schritte einer Saison: restliche Spielwochen plus offene Playoff-Runden.
static func _remaining_steps(s: Season) -> int:
	var playoff_rounds: int = 0 if s.playoffs == null else s.playoffs.rounds.size()
	return (s.total_weeks() - s.week) + (PLAYOFF_ROUNDS - playoff_rounds)


## Split vorbei: Ergebnis speichern und die Teams für den nächsten Split übernehmen.
func _finish_split(wl: WorldLeague) -> void:
	var s: Season = wl.season
	var r := SplitRecord.new()
	r.year = year
	r.split = int(current_phase()["split"])
	r.league_id = wl.id()
	r.format = wl.format
	r.champion = s.playoffs.champion
	r.champion_name = s.get_team(r.champion).team.name
	var final_series: Season.Series = s.playoffs.rounds[PLAYOFF_ROUNDS - 1].series[0]
	r.runner_up = final_series.b if final_series.winner == final_series.a else final_series.a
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
	r.season = s
	wl.records.append(r)

	# Kopien übernehmen: Die Saison bleibt als Historie gespeichert und darf sich
	# später (Offseason, nächste Splits) nicht mitverändern.
	var next_teams: Array[Team] = []
	for t: SeasonTeam in s.teams:
		next_teams.append(t.team.copy())
	wl.teams = next_teams
	wl.season = null


## Platzierung nach dem Split (siehe SplitRecord.final_ranking).
static func _final_ranking(s: Season) -> Array[String]:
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
		"msi":
			entries = _entries_msi()
		"worlds":
			entries = _entries_worlds()
		_:
			entries = _entries_by_slots(tournament_id)
	if entries.size() < 2:
		return
	var teams: Array[Team] = []
	for e: Tournament.Entry in entries:
		teams.append(_team_in_league(e.league_id, e.short))
	tournaments.append(Tournament.create(tournament_id, year,
			sub_seed(world_seed, year, tournament_id, 0), teams, entries))


## First Stand: je Liga so viele Teams, wie leagues.csv Plätze nennt, nach der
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


## MSI (nach Split 2): Alle Ersten und der Zweite der First-Stand-Siegerregion
## steigen direkt in die Bracket Stage ein (Stufe 1), die übrigen Zweiten spielen
## das Play-In (Stufe 0). Setzliste: Erste in der Reihenfolge von leagues.csv, dann
## der Bonus-Zweite, dahinter der Play-In-Sieger.
func _entries_msi() -> Array[Tournament.Entry]:
	var bonus: WorldLeague = _msi_bonus_league()
	var entries: Array[Tournament.Entry] = []
	for wl: WorldLeague in leagues:
		var ranking: Array[String] = _ranking(wl, 2)
		if wl.league.slots_msi >= 1 and ranking.size() >= 1:
			entries.append(_entry(wl, ranking[0], 1, "%s 1" % wl.league.name, 1))
	if bonus != null:
		var ranking: Array[String] = _ranking(bonus, 2)
		if ranking.size() >= 2:
			entries.append(_entry(bonus, ranking[1], 2, "%s 2 (First-Stand-Bonus)" % bonus.league.name, 1))
	for wl: WorldLeague in leagues:
		var ranking: Array[String] = _ranking(wl, 2)
		if wl != bonus and wl.league.slots_msi >= 2 and ranking.size() >= 2:
			entries.append(_entry(wl, ranking[1], 2, "%s 2" % wl.league.name, 0))
	return entries


## Liga, deren Zweiter beim MSI direkt in die Bracket Stage darf: die Region des
## First-Stand-Siegers. Hat sie keinen zweiten MSI-Platz (z. B. CBLOL), geht der
## Bonus an die Region des First-Stand-Finalisten (bestätigt, siehe GDD).
## Gibt es in diesem Jahr kein First Stand (z. B. alter Spielstand), bekommt ihn die
## erste Liga in leagues.csv mit zwei MSI-Plätzen.
func _msi_bonus_league() -> WorldLeague:
	var regions: Array[String] = []
	var fs: Tournament = get_tournament(year, "first_stand")
	if fs != null and fs.done:
		regions.append(fs.champion_region())
		regions.append(fs.runner_up_region())
	for region: String in regions:
		for wl: WorldLeague in leagues:
			if wl.league.region == region and wl.league.slots_msi >= 2:
				return wl
	for wl: WorldLeague in leagues:
		if wl.league.slots_msi >= 2:
			return wl
	return null


## Worlds (nach Split 3): je Liga die Plätze aus leagues.csv, dazu der MSI-Sieger
## (fest dabei, steigt direkt in die Swiss Stage ein) und ein Zusatzplatz für die
## Region des MSI-Finalisten. Der MSI-Sieger zählt in seiner Liga nicht mit: Ist er
## dort ohnehin qualifiziert, rückt der Nächste nach. Der Zusatzplatz geht an den
## Nächstplatzierten der Zweitregion. Wer ins Play-In muss, steht im Preset
## ("play_in": Liga -> Platz). Setzliste: MSI-Sieger, dann alle Ersten, Zweiten,
## Dritten in der Reihenfolge von leagues.csv, dann der Zusatzplatz.
func _entries_worlds() -> Array[Tournament.Entry]:
	var play_in: Dictionary = (Tournament.PRESETS["worlds"] as Dictionary).get("play_in", {})
	var msi: Tournament = get_tournament(year, "msi")
	var msi_winner: String = ""
	var extra_league: String = ""
	var entries: Array[Tournament.Entry] = []
	if msi != null and msi.done:
		msi_winner = msi.champion
		var we: Tournament.Entry = msi.entry_of(msi_winner)
		var re: Tournament.Entry = msi.entry_of(msi.runner_up())
		extra_league = re.league_id if re != null else ""
		var wl_w: WorldLeague = get_league(we.league_id) if we != null else null
		if wl_w != null:
			entries.append(_entry(wl_w, msi_winner, 0, "MSI-Sieger (%s)" % wl_w.league.name, 1))
	var qualified: Dictionary = {}  # Liga-Id -> Array[String]
	var max_slots: int = 0
	for wl: WorldLeague in leagues:
		var list: Array[String] = _ranking(wl, 3)
		list.erase(msi_winner)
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
		list.erase(msi_winner)
		var taken: Array = qualified[wl_extra.id()]
		for short: String in list:
			if not taken.has(short):
				entries.append(_entry(wl_extra, short, taken.size() + 1,
						"%s %d (MSI-Zusatzplatz)" % [wl_extra.league.name, taken.size() + 1], 1))
				break
	return entries


## Platzierung einer Liga in einem Split dieses Jahres (leer, wenn nicht gespielt).
func _ranking(wl: WorldLeague, split: int) -> Array[String]:
	var r: SplitRecord = wl.record_for(year, split)
	var result: Array[String] = []
	if r != null:
		result.assign(r.final_ranking)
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
## 4. Rookies je Region: so viele wie Rücktritte plus rookie_extra (aufgerundet); die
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
	year_records.append(rec)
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

	# 2. Alterung
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				PlayerGenerator.age_player(p, aging_rng)
	for region: String in regions():
		for p: Player in free_agents_in(region):
			PlayerGenerator.age_player(p, aging_rng)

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
		var count: int = ceili(roles.size() * (1.0 + PlayerGenerator.param("rookie_extra", 0.05)) - 1e-9)
		var women_min: int = int(PlayerGenerator.param("spielerinnen_min_je_rolle", 3))
		for i: int in count:
			var role: String = roles[i] if i < roles.size() else RiftSim.ROLES[rookie_rng.int_range(0, 4)]
			var female: bool = allow_female and _count_women(region, role) < women_min
			_add_rookie(rec, region, role, female, allow_female, rookie_rng, name_rng, used)

	# 4b. Vertragsende (Schritt V4): auslaufende Verträge, Angebot des Teams im
	# Gehaltsrahmen, Entscheidung des Spielers. Wer geht, wird vereinslos und hinterlässt
	# eine Lücke wie ein Rücktritt.
	var limits: Dictionary = {}
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			limits[team.short] = _payroll_limit(team, rec)
	if MarketRules.is_ready():
		_expire_contracts(rec, vacancies, limits, _season_performance())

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
					p.contract = MarketRules.initial_contract(p, team.short, year, int(lengths[i]), rng)
				else:
					_complete_contract(p, team.short)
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
func _complete_contract(p: Player, team_short: String) -> void:
	var c: Contract = p.contract
	c.team = team_short
	if c.start_year <= 0:
		c.start_year = year
	if c.end_year < c.start_year:
		c.end_year = c.start_year
	if c.salary < 0:
		c.salary = MarketRules.round_to(MarketRules.salary_demand(p), MarketRules.param("gehalt_runden", 1000))
	if c.buyout < 0:
		c.buyout = MarketRules.buyout_for(p, c.years())


# --- Finanzen und Reputation (Schritt V2) -------------------------------------

## Jährliche Buchung je Team (Entscheidung 5): Sponsoren + Preisgeld − Gehälter −
## Staff (Head Coach). Preisgeld: Liga-Platz je Split (final_ranking), Platz bei
## First Stand, MSI und Worlds. Kein Minus: Fällt das Budget unter 0, gleicht der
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
		for team: Team in wl.teams:
			var before: int = team.budget
			var sponsors: int = MarketRules.sponsor_income(team, wl.league)
			var prize_money: int = int(league_prize.get(team.short, 0)) + int(tournament_prize.get(team.short, 0))
			var salaries: int = 0
			for p: Player in team.players:
				if p.contract != null:
					salaries += p.contract.salary
			var staff: int = MarketRules.coach_cost(team.coach)
			var after: int = before + sponsors + prize_money - salaries - staff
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


## Reputation des Jahres (Entscheidung 6). Spieler: Leistungs-REP = Grundwert aus OVR,
## Liga und Erfahrung + Erfolge des Jahres (Titel, Finale, Awards, internationale
## Turniere, gedeckelt), Annäherung 30 %. Teams: Grundwert + Platzierungen der Splits
## + internationale Erfolge. Erfolge zählen auch in der Karriere (honors).
func _update_reputation() -> void:
	var player_bonus: Dictionary = {}  # "Team|Gamertag" oder "Team|*" -> Bonus
	var team_bonus: Dictionary = {}  # Kürzel -> Bonus
	var honors: Dictionary = {}  # "Team|Gamertag" oder "Team|*" -> Array[String]
	for wl: WorldLeague in leagues:
		var place_bonus: Dictionary = {}
		for split: int in range(1, 4):
			var r: SplitRecord = wl.record_for(year, split)
			if r == null:
				continue
			for i: int in r.final_ranking.size():
				place_bonus[r.final_ranking[i]] = float(place_bonus.get(r.final_ranking[i], 0.0)) \
						+ MarketRules.team_place_bonus(i + 1) / 3.0
			_add_bonus(player_bonus, honors, r.champion + "|*", MarketRules.param("rep_bonus_liga_titel", 6), "liga_titel")
			_add_bonus(player_bonus, honors, r.runner_up + "|*", MarketRules.param("rep_bonus_liga_finale", 2), "")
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
				bonus += MarketRules.param("rep_bonus_%s_sieg" % ("fs" if t.id == "first_stand" else t.id), 0)
			elif i == 1:
				bonus += MarketRules.param("rep_bonus_%s_finale" % t.id, 0)
			elif i <= 3 and t.id == "worlds":
				bonus += MarketRules.param("rep_bonus_worlds_halbfinale", 0)
			_add_bonus(player_bonus, honors, places[i] + "|*", bonus, honor)
			team_bonus[places[i]] = float(team_bonus.get(places[i], 0.0)) + bonus

	var cap: float = MarketRules.param("rep_bonus_max", 25)
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				var own: String = team.short + "|" + p.display_name()
				var all: String = team.short + "|*"
				for key: String in [all, own]:
					for honor: Variant in honors.get(key, []):
						p.honors[honor] = int(p.honors.get(honor, 0)) + 1
				var bonus: float = minf(cap, float(player_bonus.get(all, 0.0)) + float(player_bonus.get(own, 0.0)))
				var target: float = MarketRules.base_reputation(p, wl.league.tier) + bonus
				p.reputation = MarketRules.next_reputation(maxi(0, p.reputation), clampf(target, 1.0, 99.0),
						TraitRules.reputation_growth_factor(p), MarketRules.is_legend(p))
			var team_target: float = MarketRules.param("team_rep_basis", 50) + (MarketRules.param("team_rep_tier1", 10)
					if wl.league.tier == 1 else 0.0) + float(team_bonus.get(team.short, 0.0))
			team.reputation = MarketRules.next_reputation(maxi(0, team.reputation), clampf(team_target, 1.0, 99.0), 1.0, false)
	for region: String in regions():
		for p: Player in free_agents_in(region):
			p.reputation = MarketRules.next_reputation(maxi(0, p.reputation),
					clampf(MarketRules.base_reputation(p, 0), 1.0, 99.0), TraitRules.reputation_growth_factor(p),
					MarketRules.is_legend(p))


static func _add_bonus(bonus: Dictionary, honors: Dictionary, key: String, value: float, honor: String) -> void:
	bonus[key] = float(bonus.get(key, 0.0)) + value
	if not honor.is_empty():
		if not honors.has(key):
			honors[key] = []
		(honors[key] as Array).append(honor)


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
					p.contract = MarketRules.contract_at_demand(p, team.short, year + 1, rookie_years)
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
		var demand: float = MarketRules.salary_demand(p)
		if room < 0 or demand <= room:
			if best == null or p.overall() > best.overall():
				best = p
		if cheapest == null or demand < MarketRules.salary_demand(cheapest):
			cheapest = p
	if best == null:
		best = cheapest
	if best == null:
		best = _add_rookie(rec, region, role, false, allow_female, rng, name_rng, used)
	(free_agents[region] as Array).erase(best)
	best.team_short = team.short
	best.free_since = 0
	if market_rng != null and MarketRules.is_ready():
		_fill_player_market(best, wl.league.tier, region, PlayerGenerator.region_languages(region), market_rng)
		best.contract = MarketRules.contract_at_demand(best, team.short, first_year, int(MarketRules.param("rookie_vertrag", 2)))
	team.players.append(best)
	return best


# --- Vertragsende und Verlängerung (Schritt V4) -----------------------------------

## Gehaltsrahmen fürs nächste Jahr: (Einnahmen des Jahres − Staff) × gehalt_budget_anteil
## + Budget × gehalt_ruecklage_anteil; mit Zuschuss im Jahr × spar_faktor_zuschuss.
## Ohne Bilanz (z. B. Markt-Daten fehlen): ohne Rahmen (−1).
func _payroll_limit(team: Team, rec: YearRecord) -> int:
	var f: Dictionary = rec.finances.get(team.short, {}) if rec != null else {}
	if f.is_empty():
		return -1
	var income: float = int(f["sponsoren"]) + int(f["preisgeld"])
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
		performance: Dictionary) -> void:
	var wishes: Array[String] = []
	var stats: Dictionary = {"auslaufend": 0, "verlaengert": 0, "kein_angebot": 0, "ersetzt": 0,
		"starter_ersetzt": 0, "starter_schwach": 0, "abgelehnt": 0}
	var released: Array[String] = []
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
			for p: Player in sorted:
				stats["auslaufend"] = int(stats["auslaufend"]) + 1
				var starter: bool = team.is_starter(p)
				var perf: float = float(performance.get(p.display_name(), 0.5))
				var salary: int = MarketRules.offer_salary(p, team.board)
				var room: int = _payroll_room(team, limits)
				var stays: bool = false
				var wanted: bool = _team_wants(team, p, starter)
				var rival: Player = null
				if wanted:
					rival = _better_free_agent(team, region, p, perf, salary, room, performance, price_scale)
				if rival != null:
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
				if not wanted or (room >= 0 and salary > room):
					stats["kein_angebot"] = int(stats["kein_angebot"]) + 1
				elif MarketRules.offer_utility(p, team, region, salary, starter, true, perf) >= threshold:
					var years: int = MarketRules.extension_years(p)
					p.contract = Contract.make(team.short, salary, year + 1, year + years, MarketRules.buyout_for(p, years))
					stats["verlaengert"] = int(stats["verlaengert"]) + 1
					stays = true
				else:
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


## Spieler aus dem Team nehmen und vereinslos machen (Pool seiner Region).
func _release(team: Team, p: Player, region: String) -> void:
	_remove_from_team(team, p)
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
func _better_free_agent(team: Team, region: String, own: Player, own_perf: float, own_salary: int,
		room: int, performance: Dictionary, price_scale: float) -> Player:
	var bar: float = MarketRules.deal_score(own, own_perf, team.board, own_salary, price_scale, team.language) \
			+ MarketRules.param("wechsel_schwelle", 0.08)
	var best: Player = null
	var best_score: float = bar
	for fa: Player in free_agents_in(region):
		if fa.role != own.role:
			continue
		var perf: float = float(performance.get(fa.display_name(), 0.5))
		var demand: float = MarketRules.demand_with_reputation(fa, perf, _fa_factor(fa, 1))
		if room >= 0 and demand > room:
			continue
		var score: float = MarketRules.deal_score(fa, perf, team.board, demand, price_scale, team.language)
		if score >= best_score:
			best = fa
			best_score = score
	return best


# --- Transferfenster (Schritt V5) --------------------------------------------------

## Eine Transferrunde (Offseason-Wochen 2–5). Alle Teams bieten gleichzeitig
## (_collect_offers), danach entscheidet jeder Vereinslose mit Angeboten nach U
## (_decide_offers). Ohne Zufall. Läuft je Runde nur einmal (auch nach dem Laden).
func _transfer_round(round_no: int) -> void:
	var rec: YearRecord = get_year_record(year)
	if rec == null or not MarketRules.is_ready():
		return
	if int(rec.transfers.get("runde", 0)) >= round_no:
		return
	rec.transfers["runde"] = round_no
	var performance: Dictionary = _season_performance()
	var offers: Array[Dictionary] = _collect_offers(rec, performance, round_no)
	_decide_offers(rec, offers, performance, round_no)


## Angebote aller Teams einer Runde. Je Team in dieser Reihenfolge: Wunsch-Vereinslose
## aus V4 (nur Runde 1), unbesetzte Rollen, Kader unter kader_min, Talentplatz
## (talent_platz), ein Star-Angebot über den Rahmen (ueber_rahmen_anteil > 0), ein
## Upgrade. Jedes Angebot braucht einen freien Kaderplatz (höchstens kader_max; nur das
## Star-Angebot geht auch bei vollem Kader, dann wird der verdrängte Starter abgegeben)
## und Platz im Gehaltsrahmen; reserviert wird das Höchstgebot.
func _collect_offers(rec: YearRecord, performance: Dictionary, round_no: int) -> Array[Dictionary]:
	var offers: Array[Dictionary] = []
	var minimum: int = int(MarketRules.param("kader_min", 6))
	var maximum: int = int(MarketRules.param("kader_max", 8))
	var wishes: Array = rec.transfers.get("wunsch", []) if round_no == 1 else []
	for wl: WorldLeague in leagues:
		var region: String = wl.league.region
		for team: Team in wl.teams:
			var slots: int = maximum - team.players.size()
			var stretch: float = MarketRules.board_value(team.board, "ueber_rahmen_anteil", 0.0)
			if slots <= 0 and stretch <= 0.0:
				continue
			var limit: int = _payroll_limit(team, rec)
			var room: int = _round_room(team, rec)
			var price_scale: float = _price_scale(team, limit, wl)
			var imports_left: int = wl.league.import_max - _non_residents(team, region)
			var asked: Array[Player] = []
			var needs: Array[Dictionary] = []
			for w: Variant in wishes:
				var parts: PackedStringArray = str(w).split("|")
				if parts.size() == 2 and parts[0] == team.short:
					needs.append({"kind": "wunsch", "role": "", "name": parts[1]})
			var filled: int = 0
			for role: String in RiftSim.ROLES:
				if team.get_player(role) == null:
					needs.append({"kind": "luecke", "role": role})
					filled += 1
			for i: int in maxi(0, minimum - team.players.size() - filled):
				needs.append({"kind": "kader", "role": ""})
			var talents: int = 0
			for p: Player in team.players:
				if _is_talent(p):
					talents += 1
			for i: int in maxi(0, int(MarketRules.board_value(team.board, "talent_platz", 0)) - talents):
				needs.append({"kind": "talent", "role": ""})
			if stretch > 0.0 and room >= 0:
				needs.append({"kind": "star", "role": ""})
			needs.append({"kind": "upgrade", "role": ""})
			for need: Dictionary in needs:
				if slots <= 0 and need["kind"] != "star":
					continue
				var offer: Dictionary = _best_candidate(team, wl, need, room, asked, imports_left, performance,
						price_scale, round_no, slots <= 0)
				if offer.is_empty():
					continue
				offers.append(offer)
				asked.append(offer["player"])
				if slots > 0:
					slots -= 1
				if room >= 0:
					room = maxi(0, room - int(offer["max"]))
				if not offer["resident"]:
					imports_left -= 1
	return offers


## Bester Kandidat für einen Bedarf, oder {}. Kandidaten: Vereinslose der eigenen Region,
## mit freiem Importplatz auch aller anderen Regionen. Bewertung = Spielerwert − Preis −
## Sprachabzug (MarketRules.deal_score) + talent_bonus des Vorstands für Talente.
## Forderung = mit Reputation, Leistung und Abschlag ohne Vertrag (_fa_factor).
## Grundangebot = Forderung × angebot_faktor; es muss in den Rahmen passen. Höchstgebot
## = Forderung × bieter_max, begrenzt durch den Rahmen. Upgrade: nur, wenn der Kandidat
## den Starter seiner Rolle um upgrade_ovr_min OVR und in der Bewertung um
## upgrade_schwelle übertrifft. Star: wie Upgrade, aber mindestens star_ovr_abstand OVR
## besser; der Rahmen darf um ueber_rahmen_anteil × Budget (Kontostand) überschritten
## werden; bei vollem Kader (full) wird der verdrängte Starter abgegeben, sein Gehalt
## zählt dann zum Rahmen.
func _best_candidate(team: Team, wl: WorldLeague, need: Dictionary, room: int, asked: Array[Player],
		imports_left: int, performance: Dictionary, price_scale: float, round_no: int, full: bool) -> Dictionary:
	var region: String = wl.league.region
	var kind: String = need["kind"]
	var role: String = need["role"]
	var best: Dictionary = {}
	var best_score: float = -INF
	var step: float = MarketRules.param("gehalt_runden", 1000)
	var extra: int = 0
	if kind == "star":
		extra = roundi(MarketRules.board_value(team.board, "ueber_rahmen_anteil", 0.0) * maxi(0, team.budget))
	var pools: Array[String] = [region]
	for r: String in regions():
		if r != region:
			pools.append(r)
	for pool: String in pools:
		for fa: Player in free_agents_in(pool):
			if asked.has(fa):
				continue
			if kind == "wunsch" and fa.display_name() != str(need["name"]):
				continue
			if not role.is_empty() and fa.role != role:
				continue
			if kind == "talent" and not _is_talent(fa):
				continue
			var resident: bool = _counts_as_resident(fa, region)
			if not resident and imports_left <= 0:
				continue
			var starter: Player = team.get_player(fa.role)
			var budget_room: int = room
			if kind == "star":
				if starter == null or fa.overall() < starter.overall() + MarketRules.param("star_ovr_abstand", 6):
					continue
				budget_room = room + extra
				if full and starter.contract != null:
					budget_room += starter.contract.salary
			var perf: float = float(performance.get(fa.display_name(), 0.5))
			var demand: float = MarketRules.demand_with_reputation(fa, perf, _fa_factor(fa, round_no))
			var base: int = MarketRules.round_to(demand * MarketRules.board_value(team.board, "angebot_faktor", 1.0), step)
			if budget_room >= 0 and base > budget_room:
				continue
			var score: float = MarketRules.deal_score(fa, perf, team.board, base, price_scale, team.language)
			if _is_talent(fa):
				score += MarketRules.board_value(team.board, "talent_bonus", 0.0)
			if kind == "upgrade" or kind == "star":
				if kind == "upgrade" and (starter == null
						or fa.overall() < starter.overall() + MarketRules.param("upgrade_ovr_min", 3)):
					continue
				var own_salary: float = starter.contract.salary if starter.contract != null else MarketRules.salary_demand(starter)
				var own_score: float = MarketRules.deal_score(starter, float(performance.get(starter.display_name(), 0.5)),
						team.board, own_salary, price_scale, team.language)
				if score < own_score + MarketRules.board_value(team.board, "upgrade_schwelle", 0.1):
					continue
			if score > best_score:
				var top: int = MarketRules.round_to(demand * MarketRules.board_value(team.board, "bieter_max", 1.2), step)
				if budget_room >= 0:
					top = mini(top, budget_room)
				best_score = score
				best = {"team": team, "league": wl, "player": fa, "kind": kind, "demand": demand, "base": base,
					"max": maxi(base, top), "resident": resident,
					"starter": starter == null or fa.overall() > starter.overall(),
					"release": starter if kind == "star" and full else null}
	return best


## Entscheidungen der Vereinslosen einer Runde. Mehrere Angebote = Bieterwettbewerb:
## Jedes Team erhöht bis zum zweithöchsten Höchstgebot (höchstens bis zum eigenen), der
## Spieler nimmt das Angebot mit dem besten U, wenn es mindestens die Schwelle der
## Runde erreicht (fa_schwelle_start − fa_schwelle_senkung je Runde); sonst wartet er.
func _decide_offers(rec: YearRecord, offers: Array[Dictionary], performance: Dictionary, round_no: int) -> void:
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
	for p: Player in order:
		var list: Array = by_player[p]
		_count(rec, "angebote", list.size())
		var second: int = 0
		if list.size() >= 2:
			_count(rec, "bieterwettbewerbe", 1)
			var tops: Array[int] = []
			for o: Dictionary in list:
				tops.append(int(o["max"]))
			tops.sort()
			second = tops[tops.size() - 2]
		var perf: float = float(performance.get(p.display_name(), 0.5))
		var best: Dictionary = {}
		var best_u: float = -INF
		var best_salary: int = 0
		for o: Dictionary in list:
			var salary: int = int(o["base"])
			if list.size() >= 2:
				salary = mini(int(o["max"]), maxi(salary, second))
			var team: Team = o["team"]
			var wl: WorldLeague = o["league"]
			var u: float = MarketRules.offer_utility(p, team, wl.league.region, salary, o["starter"], false, perf,
					_fa_factor(p, round_no))
			if u > best_u:
				best_u = u
				best = o
				best_salary = salary
		if best_u < threshold:
			_count(rec, "gewartet", 1)
			continue
		_sign_offer(rec, best, best_salary, list.size(), round_no)


## Vertrag aus einem angenommenen Angebot: Laufzeit nach Alter, Buyout nach V1; der
## Spieler wechselt in die Region des Teams (Residenzjahre dort beginnen bei 0, für
## Muttersprachler bei residenz_jahre). Wird er Starter, rückt der bisherige auf die Bank.
func _sign_offer(rec: YearRecord, o: Dictionary, salary: int, offer_count: int, round_no: int) -> void:
	var p: Player = o["player"]
	var team: Team = o["team"]
	var wl: WorldLeague = o["league"]
	var region: String = wl.league.region
	var from_region: String = region
	for r: Variant in free_agents:
		if (free_agents[r] as Array).has(p):
			from_region = str(r)
		(free_agents[r] as Array).erase(p)
	_count(rec, "wechsel|%s|%s" % [from_region, region], 1)
	_count(rec, "wechsel_ovr10|%s|%s" % [from_region, region], roundi(p.overall() * 10.0))
	if not p.region_years.has(region):
		p.region_years[region] = int(MarketRules.param("residenz_jahre", 4)) if _is_native(p, region) else 0
	p.team_short = team.short
	p.free_since = 0
	var years: int = MarketRules.extension_years(p)
	p.contract = Contract.make(team.short, salary, year + 1, year + years, MarketRules.buyout_for(p, years))
	var released: Variant = o.get("release")
	if released != null and team.players.size() >= int(MarketRules.param("kader_max", 8)) \
			and team.players.has(released):
		_release(team, released, region)
		_count(rec, "abgegeben_fuer_star", 1)
	team.players.append(p)
	var current: Player = team.get_player(p.role)
	if current == p or current == null or p.overall() > current.overall():
		team.lineup[p.role] = p
	_count(rec, "verpflichtet", 1)
	_count(rec, "angebote_verpflichtete", offer_count)
	_count(rec, "gehalt_summe", salary)
	_count(rec, "forderung_summe", roundi(float(o["demand"])))
	if o["kind"] == "upgrade":
		_count(rec, "upgrades", 1)
	if o["kind"] == "star":
		_count(rec, "stars", 1)
	if o["kind"] == "talent" or _is_talent(p):
		_count(rec, "talente", 1)
	if not o["resident"]:
		_count(rec, "importe", 1)
	rec.promoted.append({"name": p.display_name(), "team": team.short, "role": p.role, "for": "",
		"aus": "Runde %d" % round_no})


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
					var signed: Player = _sign_free_agent(team, wl, role, rec, rng, name_rng, market_rng, used,
							allow_female, year + 1, _payroll_room(team, limits))
					team.lineup[role] = signed
					if rec != null:
						rec.promoted.append({"name": signed.display_name(), "team": team.short, "role": role,
							"for": "", "aus": "Notfall"})
			_fill_roster(team, wl, rec, rng, name_rng, market_rng, used, allow_female, year + 1, limits)
			emergency += team.players.size() - before
			_set_best_lineup(team)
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


## Aufstellung je Rolle: der Spieler mit dem höchsten OVR (Gleichstand: der bisherige).
static func _set_best_lineup(team: Team) -> void:
	for role: String in RiftSim.ROLES:
		var best: Player = team.get_player(role)
		if best == null:
			continue
		for p: Player in team.players:
			if p.role == role and p.overall() > best.overall():
				best = p
		team.lineup[role] = best


## Freier Gehaltsrahmen in einer Transferrunde (−1 = ohne Rahmen).
func _round_room(team: Team, rec: YearRecord) -> int:
	var limit: int = _payroll_limit(team, rec)
	if limit < 0:
		return -1
	return maxi(0, limit - _committed_payroll(team))


## Nicht-Residenten im Kader eines Teams (für import_max; gezählt wird der ganze Kader,
## damit jede Aufstellung die Regel einhält).
static func _non_residents(team: Team, region: String) -> int:
	var n: int = 0
	for p: Player in team.players:
		if not _counts_as_resident(p, region):
			n += 1
	return n


## Resident: residenz_jahre in der Region, oder noch nie dort und Muttersprachler.
static func _counts_as_resident(p: Player, region: String) -> bool:
	if p.region_years.has(region):
		return MarketRules.is_resident(p, region)
	return _is_native(p, region)


static func _is_native(p: Player, region: String) -> bool:
	var natives: PackedStringArray = PlayerGenerator.region_languages(region)
	for language: String in p.languages:
		if natives.has(language):
			return true
	return false


## Zähler in der Transfer-Chronik erhöhen.
static func _count(rec: YearRecord, key: String, amount: int) -> void:
	rec.transfers[key] = int(rec.transfers.get(key, 0)) + amount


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
	return MarketRules.free_agent_factor(years, round_no - 1)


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


func _retires(p: Player, rng: RiftSim.Rng) -> bool:
	var chance: float = PlayerGenerator.retire_chance(p.age)
	if chance <= 0.0:
		return false
	return rng.next_float() < chance


func _retired_entry(p: Player, team_short: String, region: String) -> Dictionary:
	return {"name": p.display_name(), "team": team_short, "region": region, "role": p.role, "age": p.age,
		"ovr": snappedf(p.overall(), 0.1)}


static func _add_role(map: Dictionary, region: String, role: String) -> void:
	if not map.has(region):
		map[region] = []
	(map[region] as Array).append(role)


func _add_rookie(rec: YearRecord, region: String, role: String, force_female: bool, allow_female: bool,
		rng: RiftSim.Rng, name_rng: RiftSim.Rng, used: Dictionary) -> Player:
	var p: Player = PlayerGenerator.make_rookie(region, role, force_female, allow_female, rng, name_rng, used)
	p.free_since = year
	if not free_agents.has(region):
		free_agents[region] = []
	(free_agents[region] as Array).append(p)
	if rec != null:
		rec.rookies.append(p.display_name())
		_count(rec, "rookie_n|" + region, 1)
		_count(rec, "rookie_ovr10|" + region, roundi(p.overall() * 10.0))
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
func _snapshot() -> Array:
	var rows: Array = []
	for wl: WorldLeague in leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				rows.append(_snapshot_row(p, team.short, wl.league.region))
	for region: String in regions():
		for p: Player in free_agents_in(region):
			rows.append(_snapshot_row(p, "", region))
	return rows


static func _snapshot_row(p: Player, team_short: String, region: String) -> Array:
	return [p.display_name(), team_short, region, p.role, p.age, snappedf(p.overall(), 0.1),
		snappedf(p.mechanics, 0.1), snappedf(p.laning, 0.1), snappedf(p.macro, 0.1),
		snappedf(p.teamwork, 0.1), snappedf(p.mental, 0.1)]


## Welcher Split für ein Turnier qualifiziert.
static func _qualifying_split(tournament_id: String) -> int:
	match tournament_id:
		"first_stand":
			return 1
		"msi":
			return 2
	return 3


## Plätze einer Liga bei einem Turnier (aus leagues.csv).
static func _slots(league: League, tournament_id: String) -> int:
	match tournament_id:
		"first_stand":
			return league.slots_first_stand
		"msi":
			return league.slots_msi
		"worlds":
			return league.slots_worlds
	return 0


## Turnier vorbei: Der Stand der Turnier-Teams (Werte, Form, Chemistry) geht als
## Kopie zurück in die Ligen. Das Turnier bleibt als Historie unverändert.
func _finish_tournament(t: Tournament) -> void:
	for team: Team in t.teams():
		var wl: WorldLeague = get_league(team.league)
		if wl == null:
			continue
		for i: int in wl.teams.size():
			if wl.teams[i].short == team.short:
				wl.teams[i] = team.copy()


static func _player_label(s: Season, sp: SeasonPlayer) -> String:
	if sp == null:
		return ""
	return "%s (%s)" % [sp.player.display_name(), s.team_of(sp).short()]


## Neues Jahr: Woche 0, ganze Saisons des alten Jahres verwerfen (nur die
## Zusammenfassung im SplitRecord bleibt). Hält Speicher und Spielstände klein.
func _start_new_year() -> void:
	year += 1
	week = 0
	for wl: WorldLeague in leagues:
		for r: SplitRecord in wl.records:
			if r.year < year:
				r.season = null
