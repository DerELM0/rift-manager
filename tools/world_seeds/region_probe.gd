extends SceneTree
## Mess-Skript Regionsstärke (GDD 18.10, 01.01.2027; nur Messung, ändert nichts am Spiel).
## Jahre je Seed aus PYEARS (Standard 10), Seed aus PSEED, Wiederholungen je World Championship aus PREPS (6).
## Ausgabe (Trenner |):
##   TEAM|seed|jahr|zeitpunkt|region|kürzel|ovr|form|moral|chem|importe     zeitpunkt start oder worlds
##   SER|seed|jahr|turnier|stufe|bo|ko|regA|regB|ovrA|ovrB|formA|formB|siegeA|siegeB|kürzelA|kürzelB
##   WIN|seed|jahr|turnier|region|ovr|rang (Rang nach OVR im Teilnehmerfeld)
##   STAR|seed|jahr|region|ab80|ab85|importe80|importe85     Spieler unter Vertrag zu Beginn der World Championship
##   IMP|seed|jahr|region|kürzel|ligaplatz_ovr|importe_starter|ovr_importe|ovr_eigene
##   MOVE|seed|jahr|von|nach|ovr                       Regionswechsel seit dem Vorjahr
##   REP|seed|jahr|szenario|region|siege               World Championship nachgespielt mit denselben Teams
##   CHAMP|seed|jahr|liga|m1|m2|m3                     Meister je Split
##   TOP|seed|jahr|region|import|alter|ovr|potential|rookie  Starter der drei besten Teams zu Beginn der World Championship
##                                                     (rookie 1 = nicht aus den Startkadern)
##   UEB|seed|jahr|region|starter|über_pot|top3_starter|top3_über_pot   zu Beginn der World Championship
##   VERT|seed|jahr|n|mittel|p10|p50|p90|max|ab80|ab85|ab90      OVR aller Spieler unter Vertrag, Jahresbeginn
##   FA|seed|jahr|zeitpunkt|ab80|ab85                  Vereinslose Spieler (start = nach dem Transferfenster)
##   CHECK|seed|jahr|ok                                Nachspiel mit Original-Seed = echter Sieger
## Ausführen: nach rift-manager/_tmp/ kopieren, dann
##   python tools/checks/run_godot.py probe rift-manager/_tmp/region_probe.gd 1-20 --out <ordner>
## Varianten (Regionale Entwicklung, 01.01.2027): PSEED = Variante × 1000 + Seed, z. B. 1001-1020;
## Variante 0 = Werte aus regions.csv. Werte siehe VARIANTS; sie gelten nur im Mess-Lauf.
## Seit 01.01.2027 stehen die Werte von Variante 35 in den CSVs: Variante 0 = 35; die Varianten
## ohne "param" (1–9) laufen seitdem mit der Potential-Obergrenze, anders als bei der Messung.
## Auswerter: tools/world_seeds/agg_region.py

const WEST: Array[String] = ["EMEA", "Nordamerika"]
const EAST: Array[String] = ["Korea", "China"]
## Szenario -> Abzug auf alle fünf Werte je Region (Zuschlag negativ), dazu Sonderfälle.
const SCENARIOS: Dictionary = {
	"heute": {},
	"form_neutral": {"form": true},
	"swiss_bo3": {"bo3": true},
	"west-1": {"EMEA": -1.0, "Nordamerika": -1.0},
	"west-2": {"EMEA": -2.0, "Nordamerika": -2.0},
	"west-3": {"EMEA": -3.0, "Nordamerika": -3.0},
	"ost+1,5": {"Korea": 1.5, "China": 1.5},
	"E-1 N-3": {"EMEA": -1.0, "Nordamerika": -3.0},
	"E-1,5 N-3,5": {"EMEA": -1.5, "Nordamerika": -3.5},
	"E-2 N-4": {"EMEA": -2.0, "Nordamerika": -4.0},
	"E-1 N-3 O+1": {"EMEA": -1.0, "Nordamerika": -3.0, "Korea": 1.0, "China": 1.0},
}

## Variante -> Region -> [start_pot_delta, rookie_ovr_delta = rookie_pot_delta, entwicklung].
## Fehlende Regionen behalten regions.csv. "gleich": Einstellung statt Werte.
const VARIANTS: Dictionary = {
	1: {"Korea": [0.0, 1.0, 1.0], "China": [0.0, 1.0, 1.0], "EMEA": [-2.5, -2.5, 1.0], "Nordamerika": [-5.0, -5.0, 1.0]},
	2: {"Korea": [0.0, 0.5, 1.07], "China": [0.0, 0.5, 1.07], "EMEA": [-2.0, -2.0, 1.0], "Nordamerika": [-4.0, -4.5, 0.95],
		"Brasilien und Lateinamerika": [0.0, -6.0, 0.95], "APAC": [0.0, -6.0, 0.95]},
	3: {"Korea": [0.0, 2.0, 1.0], "China": [0.0, 2.0, 1.0], "EMEA": [-5.0, -5.0, 1.0], "Nordamerika": [-8.0, -8.0, 1.0],
		"Brasilien und Lateinamerika": [-3.0, -8.0, 1.0], "APAC": [-3.0, -8.0, 1.0]},
	4: {"Korea": [1.5, 3.0, 1.0], "China": [1.5, 3.0, 1.0], "EMEA": [-5.0, -5.0, 1.0], "Nordamerika": [-9.0, -9.0, 1.0],
		"Brasilien und Lateinamerika": [-4.0, -9.0, 1.0], "APAC": [-4.0, -9.0, 1.0]},
	5: {"Korea": [0.0, 1.0, 1.25], "China": [0.0, 1.0, 1.25], "EMEA": [-4.0, -4.0, 0.9], "Nordamerika": [-7.0, -7.0, 0.7],
		"Brasilien und Lateinamerika": [-3.0, -7.0, 0.7], "APAC": [-3.0, -7.0, 0.7]},
	6: {"Korea": [0.0, 1.0, 1.4], "China": [0.0, 1.0, 1.4], "EMEA": [-2.5, -2.5, 0.8], "Nordamerika": [-5.0, -5.0, 0.5],
		"Brasilien und Lateinamerika": [-2.0, -6.0, 0.5], "APAC": [-2.0, -6.0, 0.5]},
	7: {"Korea": [1.0, 3.0, 1.0], "China": [1.0, 3.0, 1.0], "EMEA": [-5.5, -5.5, 1.0], "Nordamerika": [-10.0, -10.0, 1.0],
		"Brasilien und Lateinamerika": [-4.0, -9.0, 1.0], "APAC": [-4.0, -9.0, 1.0]},
	8: {"Korea": [0.0, 2.0, 1.4], "China": [0.0, 2.0, 1.4], "EMEA": [-3.5, -3.5, 0.85], "Nordamerika": [-8.0, -9.0, 0.5],
		"Brasilien und Lateinamerika": [-2.0, -7.0, 0.5], "APAC": [-2.0, -7.0, 0.5]},
	9: {"gleich": true},
	# Potential als weiche Obergrenze allein ("param" überschreibt generator.csv)
	20: {"param": {"pot_ueber_faktor": 0.2, "pot_ueber_grenze": 3.0}},
	21: {"param": {"pot_ueber_faktor": 0.5, "pot_ueber_grenze": 5.0}},
	# Dämpfung 0,2 / +3 mit Regionswerten: 30 A mild, 31 B mild, 32–33 B in Schritten stärker, 39 gleich
	30: {"param": {"pot_ueber_faktor": 0.2, "pot_ueber_grenze": 3.0}, "Korea": [0.0, 1.0, 1.0], "China": [0.0, 1.0, 1.0], "EMEA": [-2.5, -2.5, 1.0],
		"Nordamerika": [-5.0, -5.0, 1.0], "Brasilien und Lateinamerika": [0.0, -6.0, 1.0], "APAC": [0.0, -6.0, 1.0]},
	31: {"param": {"pot_ueber_faktor": 0.2, "pot_ueber_grenze": 3.0}, "Korea": [0.0, 1.0, 1.1], "China": [0.0, 1.0, 1.1], "EMEA": [-2.5, -2.5, 1.0],
		"Nordamerika": [-5.0, -5.0, 0.9], "Brasilien und Lateinamerika": [0.0, -6.0, 0.9], "APAC": [0.0, -6.0, 0.9]},
	32: {"param": {"pot_ueber_faktor": 0.2, "pot_ueber_grenze": 3.0}, "Korea": [0.0, 2.0, 1.15], "China": [0.0, 2.0, 1.15], "EMEA": [-3.5, -3.5, 0.95],
		"Nordamerika": [-6.5, -7.0, 0.85], "Brasilien und Lateinamerika": [-2.0, -7.0, 0.85], "APAC": [-2.0, -7.0, 0.85]},
	33: {"param": {"pot_ueber_faktor": 0.2, "pot_ueber_grenze": 3.0}, "Korea": [0.0, 3.0, 1.2], "China": [0.0, 3.0, 1.2], "EMEA": [-4.5, -4.5, 0.9],
		"Nordamerika": [-8.0, -9.0, 0.8], "Brasilien und Lateinamerika": [-3.0, -8.0, 0.8], "APAC": [-3.0, -8.0, 0.8]},
	# 34 B Mittelweg, 35 dieselbe Idee ohne Entwicklungsfaktor (A)
	34: {"param": {"pot_ueber_faktor": 0.2, "pot_ueber_grenze": 3.0}, "Korea": [0.0, 3.0, 1.15], "China": [0.0, 3.0, 1.15], "EMEA": [-3.5, -3.5, 0.95],
		"Nordamerika": [-7.0, -8.0, 0.85], "Brasilien und Lateinamerika": [-2.0, -7.0, 0.85], "APAC": [-2.0, -7.0, 0.85]},
	35: {"param": {"pot_ueber_faktor": 0.2, "pot_ueber_grenze": 3.0}, "Korea": [0.0, 3.5, 1.0], "China": [0.0, 3.5, 1.0], "EMEA": [-3.5, -4.0, 1.0],
		"Nordamerika": [-7.0, -8.5, 1.0], "Brasilien und Lateinamerika": [-2.0, -7.0, 1.0], "APAC": [-2.0, -7.0, 1.0]},
	39: {"param": {"pot_ueber_faktor": 0.2, "pot_ueber_grenze": 3.0}, "gleich": true},
}

var world: World
var seed: int = 1
var last_region: Dictionary = {}


func _initialize() -> void:
	_run.call_deferred()


func _env(key: String, fallback: int) -> int:
	return int(OS.get_environment(key)) if OS.get_environment(key) != "" else fallback


func _run() -> void:
	await process_frame
	seed = _env("PSEED", 1)
	var db: Node = root.get_node("Database")
	var settings: GameSettings = GameSettings.current()
	var variant: Dictionary = VARIANTS.get(seed / 1000, {})
	seed = seed % 1000
	if variant.has("param"):
		PlayerGenerator._params = PlayerGenerator._params.merged(variant["param"], true)
	if variant.has("gleich"):
		settings = settings.duplicate() as GameSettings
		settings.regionale_entwicklung = GameSettings.RegionaleEntwicklung.GLEICH
	else:
		for region: String in variant:
			if region == "param":
				continue
			var v: Array = variant[region]
			PlayerGenerator._regions[region].merge({"start_pot_delta": v[0], "rookie_ovr_delta": v[1],
					"rookie_pot_delta": v[1], "entwicklung": v[2]}, true)
	world = World.create(db.get_all_teams(), db.get_all_league_defs(), settings, seed)
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				start_names[p.nickname + "|" + p.role] = true
	var reps: int = _env("PREPS", 6)
	for w: int in _env("PYEARS", 10) * World.weeks_per_year():
		var phase: Dictionary = world.current_phase()
		var snap: Dictionary = {}
		if world.week == 0:
			_teams("start")
			_free("start")
			_distribution()
		if phase.has("tournament") and world.week_in_phase() == 0:
			snap = _snapshot()
			if phase["tournament"] == "worlds":
				_teams("worlds")
				_free("worlds")
				_champs()
				_players()
		var year: int = world.year
		world.advance_week()
		if not snap.is_empty():
			snaps = snap
		for t: Tournament in world.tournaments:
			if t.year == year and t.done and not seen.has("%d%s" % [year, t.id]):
				seen["%d%s" % [year, t.id]] = true
				_series(t, snaps)
				if t.id == "worlds":
					_replay(t, snaps, reps)
	_distribution()
	print("FERTIG")
	quit()


var snaps: Dictionary = {}
var start_names: Dictionary = {}
var seen: Dictionary = {}


func _snapshot() -> Dictionary:
	var result: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			result[team.short] = team.copy()
	return result


func _form(team: Team, span: float) -> float:
	var total: float = 0.0
	for p: Player in team.starters():
		total += Season.season_form_bonus(p, team.morale, span)
	return total / 5.0


func _imports(team: Team, region: String) -> Array[Player]:
	var result: Array[Player] = []
	for p: Player in team.starters():
		if not MarketRules.is_native(p, region):
			result.append(p)
	return result


func _teams(when: String) -> void:
	for wl: World.WorldLeague in world.leagues:
		if wl.league.tier != 1:
			continue
		for team: Team in wl.teams:
			print("TEAM|%d|%d|%s|%s|%s|%.2f|%.2f|%.2f|%.1f|%d" % [seed, world.year, when, wl.league.region, team.short,
				team.overall(), _form(team, 3.0), team.morale, team.chemistry, _imports(team, wl.league.region).size()])


func _distribution() -> void:
	var v: Array[float] = []
	for wl: World.WorldLeague in world.leagues:
		if wl.league.tier == 1:
			for team: Team in wl.teams:
				for p: Player in team.players:
					v.append(p.overall())
	v.sort()
	var total: float = 0.0
	var c: Array[int] = [0, 0, 0]
	for x: float in v:
		total += x
		c[0] += int(x >= 80.0)
		c[1] += int(x >= 85.0)
		c[2] += int(x >= 90.0)
	print("VERT|%d|%d|%d|%.2f|%.2f|%.2f|%.2f|%.2f|%d|%d|%d" % [seed, world.year, v.size(), total / v.size(),
		v[v.size() / 10], v[v.size() / 2], v[v.size() * 9 / 10], v[-1], c[0], c[1], c[2]])


func _free(when: String) -> void:
	var c: Array[int] = [0, 0]
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			c[0] += int(p.overall() >= 80.0)
			c[1] += int(p.overall() >= 85.0)
	print("FA|%d|%d|%s|%d|%d" % [seed, world.year, when, c[0], c[1]])


func _champs() -> void:
	for wl: World.WorldLeague in world.leagues:
		var champs: PackedStringArray = []
		for r: World.SplitRecord in wl.records:
			if r.year == world.year:
				champs.append(r.champion)
		print("CHAMP|%d|%d|%s|%s" % [seed, world.year, wl.id(), "|".join(champs)])


func _mean(list: Array[Player]) -> float:
	var total: float = 0.0
	for p: Player in list:
		total += p.overall()
	return total / list.size() if not list.is_empty() else 0.0


func _players() -> void:
	var now: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		if wl.league.tier != 1:
			continue
		var region: String = wl.league.region
		var c: Array[int] = [0, 0, 0, 0]
		var u: Array[int] = [0, 0, 0, 0]
		var sorted: Array = RiftSim.stable_sort(wl.teams, func(a: Team, b: Team) -> bool: return a.overall() > b.overall())
		for i: int in sorted.size():
			var team: Team = sorted[i]
			var imp: Array[Player] = _imports(team, region)
			var own: Array[Player] = []
			for p: Player in team.starters():
				if not imp.has(p):
					own.append(p)
			print("IMP|%d|%d|%s|%s|%d|%d|%.2f|%.2f" % [seed, world.year, region, team.short, i + 1, imp.size(),
				_mean(imp), _mean(own)])
			for p: Player in team.players:
				var foreign: bool = not MarketRules.is_native(p, region)
				var ovr: float = p.overall()
				if ovr >= 80.0:
					c[0] += 1
					c[2] += int(foreign)
				if ovr >= 85.0:
					c[1] += 1
					c[3] += int(foreign)
				var key: String = p.nickname + "|" + p.role
				now[key] = region
				if team.is_starter(p):
					var above: int = int(ovr > p.potential)
					u[0] += 1
					u[1] += above
					if i < 3:
						u[2] += 1
						u[3] += above
				if i < 3 and team.is_starter(p):
					print("TOP|%d|%d|%s|%d|%d|%.2f|%d|%d" % [seed, world.year, region, int(foreign), p.age, ovr, p.potential,
							int(not start_names.has(key))])
				if last_region.has(key) and last_region[key] != region:
					print("MOVE|%d|%d|%s|%s|%.2f" % [seed, world.year, last_region[key], region, ovr])
		print("UEB|%d|%d|%s|%d|%d|%d|%d" % [seed, world.year, region, u[0], u[1], u[2], u[3]])
		print("STAR|%d|%d|%s|%d|%d|%d|%d" % [seed, world.year, region, c[0], c[1], c[2], c[3]])
	for key: String in now:
		last_region[key] = now[key]


func _series(t: Tournament, snap: Dictionary) -> void:
	var span: float = float(t.engine.opt.get("formSpan", 0.0))
	for st: TournamentStage in t.stages:
		for m: TournamentMatch in st.all_matches():
			if m.series == null:
				continue
			var a: Team = snap[m.series.a]
			var b: Team = snap[m.series.b]
			print("SER|%d|%d|%s|%s|%d|%d|%s|%s|%.2f|%.2f|%.2f|%.2f|%d|%d|%s|%s" % [seed, t.year, t.id, st.name,
				m.series.best_of, int(m.elimination), t.region_of(a.short), t.region_of(b.short), a.overall(), b.overall(),
				_form(a, span), _form(b, span), m.series.wins_a, m.series.wins_b, a.short, b.short])
	var rank: int = 1
	var own: float = (snap[t.champion] as Team).overall()
	for e: Tournament.Entry in t.entries:
		if (snap[e.short] as Team).overall() > own:
			rank += 1
	print("WIN|%d|%d|%s|%s|%.2f|%d" % [seed, t.year, t.id, t.champion_region(), own, rank])


func _replay_once(t: Tournament, snap: Dictionary, scenario: Dictionary, seed_value: int) -> Tournament:
	var teams: Array[Team] = []
	for e: Tournament.Entry in t.entries:
		var team: Team = (snap[e.short] as Team).copy()
		var delta: float = float(scenario.get(e.region, 0.0))
		for p: Player in team.players:
			p.mechanics += delta
			p.laning += delta
			p.macro += delta
			p.teamwork += delta
			p.mental += delta
			if scenario.has("form"):
				p.form = 71.0
		if scenario.has("form"):
			team.morale = 0.0
		teams.append(team)
	var preset: Dictionary = t.preset.duplicate(true)
	if scenario.has("bo3"):
		for stage: Dictionary in preset["stages"]:
			if stage["type"] == "swiss":
				stage["best_of"] = 3
	var r: Tournament = Tournament.create(t.id, t.year, seed_value, teams, t.entries, preset)
	for key: String in ["trainScale", "gameBonus", "gameBonusMult", "formSpan"]:
		r.engine.opt[key] = t.engine.opt[key]
	if t.engine.opt.has("regionScale"):
		r.engine.opt["regionScale"] = t.engine.opt["regionScale"]
	for left: int in range(5, 0, -1):
		r.advance_week(left)
	return r


func _replay(t: Tournament, snap: Dictionary, reps: int) -> void:
	var check: Tournament = _replay_once(t, snap, {}, t.tournament_seed)
	print("CHECK|%d|%d|%d" % [seed, t.year, int(check.champion == t.champion)])
	# PSCEN: nur diese Szenarien (getrennt mit ;), leer = alle
	var only: PackedStringArray = OS.get_environment("PSCEN").split(";", false)
	for name: String in SCENARIOS:
		if not only.is_empty() and not only.has(name):
			continue
		var wins: Dictionary = {}
		for i: int in reps:
			var r: Tournament = _replay_once(t, snap, SCENARIOS[name], World.sub_seed(seed, t.year, "region_probe", i))
			wins[r.champion_region()] = int(wins.get(r.champion_region(), 0)) + 1
		for region: String in wins:
			print("REP|%d|%d|%s|%s|%d" % [seed, t.year, name, region, wins[region]])
