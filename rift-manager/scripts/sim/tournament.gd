class_name Tournament
extends RefCounted
## Ein Turnier aus einer oder mehreren Stufen (Bausteine, siehe TournamentStage).
## Stufe A gibt ihre Weitergekommenen als Setzliste an Stufe B. Reine Logik.
##
## Setzliste einer Stufe: zuerst die Teilnehmer, die direkt in diese Stufe
## einsteigen (Entry.stage, in Teilnehmer-Reihenfolge), dahinter die
## Weitergekommenen der vorigen Stufe. Mit "seeding": "swiss_ko" baut eine
## K.-o.-Stufe ihre Paarungen aus den Swiss-Bilanzen (siehe _swiss_ko_seeds).
##
## Ablauf:
##   var t: Tournament = Tournament.create("opener", 2026, seed, teams, entries)
##   t.advance_week(weeks_left)   # spielt die Schritte dieser Woche
##   while t.play_step(): pass    # oder Schritt für Schritt (Runde für Runde)
##
## Serien, Form, Moral, Statistik und Wochenentwicklung laufen über eine Season als
## Serien-Engine (Preset "tournament") mit denselben Regeln wie in der Liga. Alle
## Spiele haben den Trait-Kontext "international" (Bühnenangst, Bühnentier). Druck
## und Playoffs gelten in Serien, deren Verlierer ausscheidet; sonst wie in der
## regulären Saison nur im Entscheidungsspiel.
##
## Das Turnier arbeitet auf Kopien der Teams (wie Season). Wer die Teams danach
## weiter braucht (die Welt), holt sie mit teams().

## Formate als Daten. "stages": Liste der Stufen, jede mit "type" und ihren
## Einstellungen (siehe BracketStage, SwissStage, GroupStage).
static var PRESETS: Dictionary = Terms.fill_all({
	"opener": {
		"id": "opener", "name": "{opener}",
		"note": "Zwei Vierergruppen im Double Elimination (Bo5), die Top 2 jeder Gruppe spielen K.-o. im Bo5.",
		"stages": [
			{"type": "groups", "name": "Gruppenphase", "groups": 2, "separate_regions": true,
				"group": {"type": "double_elim", "advance": 2, "best_of": 5}},
			{"type": "single_elim", "name": "K.-o.-Phase", "best_of": 5},
		],
	},
	"mym": {
		"id": "mym", "name": "{mym}",
		"note": "Play-In mit 4 Teams (Double Elimination, Bo5, 1 kommt weiter), dann Bracket Stage mit 8 Teams (Double Elimination, Bo5, Grand Final).",
		"stages": [
			{"type": "double_elim", "name": "Play-In", "best_of": 5, "advance": 1},
			{"type": "double_elim", "name": "Bracket Stage", "best_of": 5, "advance": 1},
		],
	},
	"worlds": {
		"id": "worlds", "name": "{worlds}",
		"note": "Play-In mit 4 Teams (Double Elimination, Bo5, 1 kommt weiter), Swiss Stage mit 16 Teams (Bo1, ab 2 Siegen oder 2 Niederlagen Bo3), K.-o. mit 8 Teams im Bo5.",
		## Wer ins Play-In muss: Liga -> Platz (ohne den Mid-Year-Masters-Sieger gezählt).
		"play_in": {"LBR": 2, "NAPL": 3, "EPL": 3, "PPC": 3},
		"stages": [
			{"type": "double_elim", "name": "Play-In", "best_of": 5, "advance": 1},
			{"type": "swiss", "name": "Swiss Stage", "wins": 3, "losses": 3, "best_of": 1,
				"best_of_decider": 3, "avoid_same_region": true, "first_round": "pots"},
			{"type": "single_elim", "name": "K.-o.-Phase", "best_of": 5, "seeding": "swiss_ko"},
		],
	},
})


## Ein Teilnehmer: Kürzel, Name, Region, Liga und wie er sich qualifiziert hat.
class Entry extends RefCounted:
	var short: String = ""
	var name: String = ""
	var region: String = ""
	var league_id: String = ""
	## z. B. "KEL 1" (Platz 1 der KEL in Split 1).
	var label: String = ""
	## Stufe, in der das Team einsteigt (0 = erste Stufe, z. B. 1 = direkt in die
	## Bracket Stage der Mid-Year Masters).
	var stage: int = 0
	## Qualifikationsplatz in der Liga (1 = Erster); 0 = über ein anderes Turnier
	## qualifiziert (z. B. Mid-Year-Masters-Sieger bei der World Championship).
	var place: int = 0


## Preset-Id, z. B. "opener".
var id: String = ""
var name: String = ""
var year: int = 0
## Startwert für den Zufall des Turniers (Serien, Wochenentwicklung, Auslosung).
var tournament_seed: int = 0
## Das Format (Kopie aus PRESETS, damit Spielstände ihr eigenes Format behalten).
var preset: Dictionary = {}
## Teilnehmer in Setzreihenfolge.
var entries: Array[Entry] = []
## Serien-Engine mit den Turnier-Kopien der Teams.
var engine: Season = null
## Angelegte Stufen (die nächste entsteht erst, wenn die vorige fertig ist).
var stages: Array[TournamentStage] = []
## Index der laufenden Stufe.
var stage_index: int = 0
var weeks_played: int = 0
## Angehaltene Turnierwoche (GM2): so viele Schritte fehlen noch, −1 = keine.
var open_steps: int = -1
var done: bool = false
## Kürzel des Siegers, leer solange das Turnier läuft.
var champion: String = ""


## Legt ein Turnier an. teams wird nur gelesen (kopiert), entries bestimmt die
## Setzliste (gleiche Kürzel wie teams). custom_preset: eigenes Format statt
## PRESETS[preset_id] (z. B. für Tests oder später Ligaformate).
static func create(preset_id: String, for_year: int, seed_value: int, source_teams: Array[Team],
		turnier_entries: Array[Entry], custom_preset: Dictionary = {}) -> Tournament:
	var t := Tournament.new()
	t.id = preset_id
	t.preset = (custom_preset if not custom_preset.is_empty() else PRESETS.get(preset_id, {})).duplicate(true)
	t.name = str(t.preset.get("name", preset_id))
	t.year = for_year
	t.tournament_seed = seed_value
	t.entries = turnier_entries
	t.engine = Season.create(source_teams, {"seed": seed_value, "preset": Season.TOURNAMENT_PRESET,
		"bestOf": 1, "keepForm": true, "international": true})
	t._start_first_stage()
	return t


## Turnier auf einer vorhandenen Saison als Serien-Engine (Ligaformate, siehe
## LeagueFormats): keine Kopien, kein Kontext international; Form, Moral und Statistik
## landen direkt in der Saison.
static func create_on(engine_season: Season, preset_id: String, for_year: int, seed_value: int,
		turnier_entries: Array[Entry], custom_preset: Dictionary) -> Tournament:
	var t := Tournament.new()
	t.id = preset_id
	t.preset = custom_preset.duplicate(true)
	t.name = str(t.preset.get("name", preset_id))
	t.year = for_year
	t.tournament_seed = seed_value
	t.entries = turnier_entries
	t.engine = engine_season
	t._start_first_stage()
	return t


func _start_first_stage() -> void:
	var t: Tournament = self
	var seeds: Array[String] = t.direct_entries(0)
	var stage_configs: Array = t.preset.get("stages", [])
	if stage_configs.is_empty() or seeds.size() < 2:
		t.done = true
		return
	var first: TournamentStage = make_stage(stage_configs[0], seeds, t, 0)
	if first == null:
		t.done = true
		return
	t.stages.append(first)


## Legt den passenden Baustein an (Feld "type"). index: Nummer der Stufe im Turnier
## (für den Zufall der Auslosung). Unbekannter Typ: null und Warnung.
static func make_stage(stage_config: Dictionary, stage_seeds: Array[String], tournament: Tournament,
		index: int) -> TournamentStage:
	var stage: TournamentStage = null
	match str(stage_config.get("type", "")):
		"single_elim", "double_elim":
			stage = BracketStage.new()
		"swiss":
			stage = SwissStage.new()
		"groups":
			stage = GroupStage.new()
		_:
			push_warning("Turnier: unbekannter Baustein '%s'." % stage_config.get("type", ""))
			return null
	stage.name = str(stage_config.get("name", ""))
	stage.config = stage_config
	stage.seeds = stage_seeds.duplicate()
	stage.setup(tournament, index)
	return stage


# --- Für die Bausteine ------------------------------------------------------

## Spielt eine Serie über die Engine (Form, Moral, Statistik wie in der Liga).
func play_series(a: String, b: String, best_of: int, elimination: bool) -> Season.Series:
	return engine.play_series(a, b, best_of, elimination)


## Kürzel der Teilnehmer, die direkt in Stufe index einsteigen (Teilnehmer-Reihenfolge).
func direct_entries(index: int) -> Array[String]:
	var result: Array[String] = []
	for e: Entry in entries:
		if e.stage == index:
			result.append(e.short)
	return result


func region_of(short: String) -> String:
	for e: Entry in entries:
		if e.short == short:
			return e.region
	return ""


func entry_of(short: String) -> Entry:
	for e: Entry in entries:
		if e.short == short:
			return e
	return null


## Fester Zufallswert für eine Stufe (z. B. die Gruppenauslosung).
func stage_seed(index: int) -> int:
	return World.sub_seed(tournament_seed, year, id + ":stage", index)


# --- Spielen ----------------------------------------------------------------

## Spielt den nächsten Schritt (alle gerade spielbaren Paarungen der laufenden
## Stufe). false, wenn das Turnier fertig ist.
func play_step() -> bool:
	_advance_stages()
	if done:
		return false
	var played: bool = stages[stage_index].play_step(self)
	if engine.is_waiting():
		return false
	_advance_stages()
	if not played and not done:
		push_warning("Turnier %s: Stufe %s hat nichts zu spielen, ist aber nicht fertig." % [name, stages[stage_index].name])
		done = true  # nicht hängen bleiben
	return played


## Spielt eine Woche: so viele Schritte, dass das Turnier bis zum Phasenende fertig
## wird (wie bei den Ligen), in der letzten Woche alles. Danach einmal die
## Wochenentwicklung für alle Teilnehmer.
func advance_week(weeks_left: int) -> void:
	if done:
		return
	var steps: int = open_steps
	if steps < 0:
		steps = 1000 if weeks_left <= 1 else ceili(float(remaining_steps()) / weeks_left)
	open_steps = -1
	while steps > 0:
		var played: bool = play_step()
		if engine.is_waiting():
			open_steps = steps  # GM2: vor einer eigenen Serie gehalten, der Schritt ist noch offen
			return
		if not played:
			break
		steps -= 1
	engine.develop_week()
	weeks_played += 1


## Geschätzte offene Schritte (laufende Stufe plus noch nicht angelegte Stufen).
func remaining_steps() -> int:
	if done or stages.is_empty():
		return 0
	var configs: Array = preset.get("stages", [])
	var total: int = stages[stage_index].remaining_steps()
	var teams_next: int = TournamentStage.estimate_advancing(configs[stage_index], stages[stage_index].seeds.size())
	for i: int in range(stage_index + 1, configs.size()):
		if (configs[i] as Dictionary).has("take"):
			teams_next = int(configs[i]["take"])
		if (configs[i] as Dictionary).has("from_points"):
			teams_next = int(configs[i]["from_points"])
		teams_next += direct_entries(i).size()
		total += TournamentStage.estimate_steps(configs[i], teams_next)
		teams_next = TournamentStage.estimate_advancing(configs[i], teams_next)
	return total


## Ist die laufende Stufe fertig: nächste anlegen oder Turnier beenden.
func _advance_stages() -> void:
	var configs: Array = preset.get("stages", [])
	while not done and stages[stage_index].is_done():
		if stage_index + 1 < configs.size():
			var next: TournamentStage = make_stage(configs[stage_index + 1],
					_stage_seeds(stage_index + 1), self, stage_index + 1)
			if next == null:
				done = true
				return
			stages.append(next)
			stage_index += 1
		else:
			done = true
			var winners: Array[String] = stages[stage_index].advancing()
			champion = winners[0] if not winners.is_empty() else ""


## Setzliste für Stufe index (> 0): Direkteinsteiger, dann die Weitergekommenen
## der vorigen Stufe; bei "seeding": "swiss_ko" die Swiss-Paarungen.
func _stage_seeds(index: int) -> Array[String]:
	var config: Dictionary = (preset.get("stages", []) as Array)[index]
	var previous: TournamentStage = stages[index - 1]
	if str(config.get("seeding", "")) == "swiss_ko" and previous is SwissStage \
			and previous.advancing().size() == 8:
		return _swiss_ko_seeds(previous as SwissStage, index)
	var seeds: Array[String] = direct_entries(index)
	if config.has("from_points"):
		# Ligaformate (CEL Regional Finals): die Besten nach Championship Points
		return engine.points_seeds(int(config["from_points"]))
	if config.has("take"):
		# Ligaformate: die besten n der vorigen Stufe (z. B. Top 6 nach der Swiss Stage)
		seeds.append_array(previous.placements().slice(0, int(config["take"])))
	else:
		seeds.append_array(previous.advancing())
	return seeds


## K.-o. nach einer Swiss Stage (8 Teams): Die vier Besten (zuerst 3-0, dann 3-1)
## bekommen je einen Gegner aus den vier anderen, möglichst mit der Bilanz, die die
## Faltung vorsieht (Bester gegen Schlechtesten, also 3-0 gegen 3-2), und möglichst
## ohne Duell derselben Region. Die Gegner werden zufällig (reproduzierbar)
## gemischt; unter allen Zuteilungen gewinnt die erste mit den wenigsten
## Bilanz-Abweichungen, dann den wenigsten Regionsduellen. Die beiden 3-0-Teams
## landen in verschiedenen Hälften des Baums.
func _swiss_ko_seeds(swiss: SwissStage, index: int) -> Array[String]:
	var adv: Array[String] = swiss.advancing()
	var tops: Array[String] = adv.slice(0, 4)
	var rng: RiftSim.Rng = RiftSim.make_rng(stage_seed(index))
	var bottoms: Array[String] = shuffled(adv.slice(4, 8), rng)
	var best: Array = []
	var best_score: int = -1
	for perm: Array in _permutations(4):
		var score: int = 0
		for i: int in 4:
			var partner: String = bottoms[perm[i]]
			if swiss.record_text(partner) != swiss.record_text(adv[7 - i]):
				score += 100
			if region_of(partner) == region_of(tops[i]):
				score += 1
		if best_score < 0 or score < best_score:
			best_score = score
			best = perm
	var p: Array[String] = []
	for i: int in 4:
		p.append(bottoms[best[i]])
	# Bracket-Reihenfolge für 8: 1-8 und 4-5 in der oberen, 2-7 und 3-6 in der unteren Hälfte
	var seeds: Array[String] = [tops[0], tops[1], tops[2], tops[3], p[3], p[2], p[1], p[0]]
	return seeds


## Alle Permutationen von 0..n-1 in lexikografischer Reihenfolge.
static func _permutations(n: int) -> Array:
	var result: Array = []
	_permute_into([], n, result)
	return result


static func _permute_into(prefix: Array, n: int, result: Array) -> void:
	if prefix.size() == n:
		result.append(prefix.duplicate())
		return
	for i: int in n:
		if not prefix.has(i):
			prefix.append(i)
			_permute_into(prefix, n, result)
			prefix.pop_back()


## Mischt eine Liste reproduzierbar: jedes Element bekommt der Reihe nach eine
## Zufallszahl, dann stabil danach sortiert (wie Season._shuffle).
static func shuffled(items: Array[String], rng: RiftSim.Rng) -> Array[String]:
	var keyed: Array = []
	for item: String in items:
		keyed.append([rng.next_float(), item])
	keyed = RiftSim.stable_sort(keyed, func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var result: Array[String] = []
	for entry: Array in keyed:
		result.append(entry[1])
	return result


# --- Ergebnisse -------------------------------------------------------------

## Platzierung aller Teilnehmer: zuerst die der letzten Stufe, dann wer in
## früheren Stufen ausgeschieden ist.
func placements() -> Array[String]:
	var result: Array[String] = []
	for i: int in range(stages.size() - 1, -1, -1):
		for short: String in stages[i].placements():
			if not result.has(short):
				result.append(short)
	for e: Entry in entries:
		if not result.has(e.short):
			result.append(e.short)
	return result


## Finalist (Platz 2), leer solange das Turnier läuft.
func runner_up() -> String:
	if not done:
		return ""
	var p: Array[String] = placements()
	return p[1] if p.size() > 1 else ""


func champion_region() -> String:
	return region_of(champion)


## Region des Finalisten, leer solange das Turnier läuft.
func runner_up_region() -> String:
	return region_of(runner_up())


## Die beiden Halbfinal-Verlierer der letzten Stufe (bei K.-o.-Turnieren), besser
## platzierter zuerst. Leer, solange das Turnier läuft.
func semifinalists() -> Array[String]:
	var result: Array[String] = []
	if not done:
		return result
	var p: Array[String] = placements()
	for i: int in range(2, mini(4, p.size())):
		result.append(p[i])
	return result


## Die Turnier-Kopien der Teams (aktueller Stand, z. B. für die Welt nach dem Turnier).
func teams() -> Array[Team]:
	var result: Array[Team] = []
	for t: SeasonTeam in engine.teams:
		result.append(t.team)
	return result


## Team (Turnier-Kopie) nach Kürzel, oder null.
func get_team(short: String) -> Team:
	var t: SeasonTeam = engine.get_team(short)
	return t.team if t != null else null


## Alle Paarungen aller Stufen in Spielreihenfolge.
func all_matches() -> Array[TournamentMatch]:
	var result: Array[TournamentMatch] = []
	for st: TournamentStage in stages:
		result.append_array(st.all_matches())
	return result


## Kurzer Status, z. B. "Gruppenphase läuft", "Sieger: Team X".
func status_text() -> String:
	if done:
		var t: Team = get_team(champion)
		return "Sieger: %s" % (t.name if t != null else champion)
	if stages.is_empty():
		return "Noch nicht gestartet"
	return "%s läuft" % stages[stage_index].name
