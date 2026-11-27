class_name Tournament
extends RefCounted
## Ein Turnier aus einer oder mehreren Stufen (Bausteine, siehe TournamentStage).
## Stufe A gibt ihre Weitergekommenen als Setzliste an Stufe B. Reine Logik.
##
## Ablauf:
##   var t: Tournament = Tournament.create("first_stand", 2026, seed, teams, entries)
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
const PRESETS: Dictionary = {
	"first_stand": {
		"id": "first_stand", "name": "First Stand",
		"note": "Zwei Vierergruppen im Double Elimination (Bo5), die Top 2 jeder Gruppe spielen K.-o. im Bo5.",
		"stages": [
			{"type": "groups", "name": "Gruppenphase", "groups": 2, "separate_regions": true,
				"group": {"type": "double_elim", "advance": 2, "best_of": 5}},
			{"type": "single_elim", "name": "K.-o.-Phase", "best_of": 5},
		],
	},
}


## Ein Teilnehmer: Kürzel, Name, Region, Liga und wie er sich qualifiziert hat.
class Entry extends RefCounted:
	var short: String = ""
	var name: String = ""
	var region: String = ""
	var league_id: String = ""
	## z. B. "LCK 1" (Platz 1 der LCK in Split 1).
	var label: String = ""


## Preset-Id, z. B. "first_stand".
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
	var seeds: Array[String] = []
	for e: Entry in turnier_entries:
		seeds.append(e.short)
	var stage_configs: Array = t.preset.get("stages", [])
	if stage_configs.is_empty() or seeds.size() < 2:
		t.done = true
		return t
	var first: TournamentStage = make_stage(stage_configs[0], seeds, t, 0)
	if first == null:
		t.done = true
		return t
	t.stages.append(first)
	return t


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
	if weeks_left <= 1:
		while play_step():
			pass
	else:
		var steps: int = ceili(float(remaining_steps()) / weeks_left)
		for i: int in steps:
			if not play_step():
				break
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
		total += TournamentStage.estimate_steps(configs[i], teams_next)
		teams_next = TournamentStage.estimate_advancing(configs[i], teams_next)
	return total


## Ist die laufende Stufe fertig: nächste anlegen oder Turnier beenden.
func _advance_stages() -> void:
	var configs: Array = preset.get("stages", [])
	while not done and stages[stage_index].is_done():
		if stage_index + 1 < configs.size():
			var next: TournamentStage = make_stage(configs[stage_index + 1],
					stages[stage_index].advancing(), self, stage_index + 1)
			if next == null:
				done = true
				return
			stages.append(next)
			stage_index += 1
		else:
			done = true
			var winners: Array[String] = stages[stage_index].advancing()
			champion = winners[0] if not winners.is_empty() else ""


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
