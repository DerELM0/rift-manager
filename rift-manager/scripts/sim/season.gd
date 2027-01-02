class_name Season
extends RefCounted
## Saison-Loop, 1:1 portiert aus web-sim/season.js.
## Kennt keine Szenen oder Nodes.
##
## Ablauf:
##   var season: Season = Season.create(Database.get_teams_in_league("KEL"),
##           {"seed": 1, "preset": "kel", "bestOf": 3})
##   while season.play_week():
##       pass
##   var table: Array[SeasonTeam] = season.standings()
##   season.start_playoffs()
##   var awards: Season.Awards = season.awards()
##
## Die Saison arbeitet auf Kopien der Teams und Spieler (SeasonTeam.team).
## Die Daten in der Database bleiben unverändert.
##
## Gleicher Seed ergibt exakt dieselbe Saison wie im Web-Simulator. Die Reihenfolge
## der Zufallszahlen, die stabile Sortierung und das Runden folgen dem Original.
## Wer hier etwas umstellt, ändert alle Ergebnisse.
##
## Optionen (opt), wie im Original:
##   "seed": int        Startwert für alle Zufallszahlen der Saison.
##   "preset": String   Format: "kel", "cel", "single3", "single1" oder "double1"
##                      (siehe PRESETS). Unbekannt = einfache Runde.
##   "bestOf": int      Spiele pro Serie in der regulären Saison (1, 3, 5).
##   "consts": Dictionary  Überschreibt einzelne Werte aus RiftSim.DEFAULTS.
##   "international": bool  Neu: alle Spiele im Trait-Kontext "international" (Turniere).
##   "keepForm": bool   Neu (nicht im Original): Spieler behalten ihre Form, wenn sie
##                      schon eine haben. Für die Welt, die Teams von Split zu Split
##                      weiterreicht. Standard false = alle starten mit formCenter.

## Trainingsschwerpunkt je Rolle: Index des Stats, der voll trainiert wird
## (0 Mechanics, 1 Laning, 2 Macro, 3 Teamwork). Die anderen bekommen 30 %.
const FOCUS: Dictionary = {"TOP": 1, "JGL": 2, "MID": 0, "ADC": 0, "SUP": 3}

## Preset ohne Spielplan: Die Saison dient nur als Serien-Engine für ein Turnier
## (Tournament). Gleiche Regeln für Serien, Form, Moral und Wochenentwicklung.
const TOURNAMENT_PRESET: String = "tournament"

## Formate nach den echten Ligen 2026 (vereinfacht: Playoffs als Top-6-Bracket).
## Je Liga eine Liste möglicher Formate. bestOf ist nur ein Vorschlag für opt["bestOf"].
static var PRESETS: Dictionary = Terms.fill_all({
	"KEL": [{"id": "kel", "name": "Saison, Runden 1–4 (Bo3)",
		"note": "Runden 1–2: doppelte Runde aller 10 Teams. Runden 3–4: Legend Group (Platz 1–5) und Rise Group (Platz 6–10) spielen getrennt eine doppelte Runde, die Bilanz läuft weiter. Alles Bo3.",
		"bestOf": 3}],  # im Original erst 1, direkt danach auf 3 gesetzt
	"CEL": [{"id": "cel", "name": "Split mit Ascend und Nirvana (Bo3)",
		"note": "Die 8 stärksten Teams bilden die Ascend Group, die übrigen die Nirvana Group. Beide spielen eine doppelte Runde im Bo3. Die Top 6 der Ascend Group erreichen die Playoffs.",
		"bestOf": 3}],
	"EPL": [
		{"id": "single3", "name": "Spring/Summer: einfache Runde, Bo3", "note": "Einfache Runde im Bo3, die Top 6 erreichen die Playoffs.", "bestOf": 3},
		{"id": "single1", "name": "Versus: einfache Runde, Bo1", "note": "Einfache Runde im Bo1, die Top 6 erreichen die Playoffs.", "bestOf": 1},
	],
	"NAPL": [{"id": "single3", "name": "Spring/Summer: einfache Runde, Bo3", "note": "Einfache Runde im Bo3, die Top 6 erreichen die Playoffs.", "bestOf": 3}],
	"LBR": [
		{"id": "single3", "name": "Split 1/2: einfache Runde, Bo3", "note": "Einfache Runde im Bo3, die Top 6 erreichen die Playoffs.", "bestOf": 3},
		{"id": "single1", "name": "{LBR} Cup: einfache Runde, Bo1", "note": "Einfache Runde im Bo1, die Top 6 erreichen die Playoffs.", "bestOf": 1},
	],
	"PPC": [{"id": "single3", "name": "Split 1/2: einfache Runde, Bo3", "note": "Einfache Runde im Bo3, die Top 6 erreichen die Playoffs.", "bestOf": 3}],
})


## Eine gespielte Serie (Rückgabe von playSeries im Original).
class Series extends RefCounted:
	## Kürzel der beiden Teams; a ist Team A in der Simulation.
	var a: String = ""
	var b: String = ""
	var best_of: int = 1
	## Gewonnene Maps von a und b.
	var wins_a: int = 0
	var wins_b: int = 0
	var games: Array[MatchResult] = []
	## Kürzel des Siegers.
	var winner: String = ""


## Eine gespielte Woche (Eintrag in results).
class Week extends RefCounted:
	## Wochennummer, beginnt bei 1.
	var number: int = 0
	## Spieltage der Woche, jeder mit seinen Serien.
	var days: Array[Array] = []
	## 1 = reguläre Saison, 2 = KEL Runden 3–4.
	var phase: int = 1


## Eine Playoff-Runde.
class PlayoffRound extends RefCounted:
	## "Viertelfinale", "Halbfinale" oder "Finale".
	var name: String = ""
	var series: Array[Series] = []


## Die Playoffs (Top-6-Bracket).
## Namen der Playoff-Runden in Spielreihenfolge.
const PLAYOFF_ROUND_NAMES: Array[String] = ["Viertelfinale", "Halbfinale", "Finale"]


class Playoffs extends RefCounted:
	## Kürzel der 6 gesetzten Teams, Platz 1 zuerst.
	var seeds: Array[String] = []
	var rounds: Array[PlayoffRound] = []
	## Kürzel des Meisters.
	var champion: String = ""


## Saisonauszeichnungen. Jeder Eintrag ist ein SeasonPlayer (oder null, wenn
## es keinen passenden Spieler gibt). Das Team dazu: team_of(player).
class Awards extends RefCounted:
	## Meiste MVP-Auszeichnungen, bei Gleichstand beste Durchschnittsnote.
	var mvp: SeasonPlayer = null
	## Bester Spieler je Rolle (Durchschnittsnote), Reihenfolge TOP bis SUP.
	var all_pro: Array[SeasonPlayer] = []
	## Bester Spieler mit höchstens 19 Jahren.
	var rookie: SeasonPlayer = null
	## Größter Overall-Zuwachs seit Saisonbeginn.
	var improved: SeasonPlayer = null
	## Overall-Zuwachs von improved.
	var improved_gain: float = 0.0


var opt: Dictionary = {}
## Alle Teams der Saison (Kopien), in der Reihenfolge, in der sie übergeben wurden.
var teams: Array[SeasonTeam] = []
## Spielplan: je Woche eine Liste von Spieltagen, je Spieltag eine Liste von
## Paarungen [kürzel_a, kürzel_b].
var weeks: Array = []
## Anzahl gespielter Wochen (= Index der nächsten Woche).
var week: int = 0
var results: Array[Week] = []
var playoffs: Playoffs = null
## Saisonform (Welt, Info): Team mit der besten Saisonform der Starter am Ende der
## regulären Saison, festgehalten beim Start der Playoffs (vor Titel- und Playoff-Moral).
var form_leader: String = ""
## true, sobald die Playoffs gespielt sind.
var done: bool = false
## 1 = reguläre Saison, 2 = KEL Runden 3–4.
var phase: int = 1
## KEL: Phase 2 (Legend/Rise Group) wird nach Phase 1 noch angesetzt.
var phase2_pending: bool = false
## Originalgetreue Formate (opt "format", siehe LeagueFormats): Stufen nach der regulären
## Saison (Play-In, Playoffs, Swiss) als Turnier auf dieser Saison als Serien-Engine.
## null, solange die reguläre Saison läuft, und bei den alten Formaten.
var bracket: Tournament = null
## Wochenentwicklungen, die die Welt angestoßen hat (opt "worldDev", siehe develop_world_week).
var dev_count: int = 0
## Championship Points der vorigen Splits dieses Jahres (Kürzel -> Punkte), von der Welt
## beim Start des Splits gesetzt (CEL, PPC).
var points_before: Dictionary = {}

var _c: Dictionary = {}
var _rng: RiftSim.Rng = null
## Zähler für die Seeds der Serien (seedCtr im Original).
var _seed_ctr: int = 0
var _by_short: Dictionary = {}
## GM-Modus (GM0): Aufstellungen, die der Spieler vorgibt (Kürzel -> {Rolle: Gamertag}).
## Die Welt setzt sie vor jeder Woche aus ihren Aufträgen; nicht im Spielstand der Saison.
var manual_lineups: Dictionary = {}
## Rückfälle (Leitlinie 3): Vorgaben, die ungültig waren, so dass die KI aufgestellt hat.
## Einträge {"team", "grund"}; die Welt macht daraus Posteingang-Nachrichten und leert sie.
var lineup_fallbacks: Array[Dictionary] = []
## GM2, Anhalten vor eigenen Serien (siehe pause_before). pause_team, cleared, log_team,
## own_log und training setzt die Welt vor jeder Woche neu; nicht im Spielstand.
var pause_team: String = ""
## Die Serie, vor der gehalten wurde, ist freigegeben („Spielen“).
var cleared: bool = false
## Offene eigene Serie {"a", "b", "bo", "stufe"}, leer = es wartet keine. Im Spielstand.
var waiting: Dictionary = {}
## Die letzte Woche in results ist angehalten (noch nicht alle Serien gespielt). Im Spielstand.
var week_open: bool = false
## Angehaltene Playoff-Runde der alten Top-6-Playoffs, sonst null. Im Spielstand.
var open_round: PlayoffRound = null
## Serien dieses Teams landen für die Wochen-Nachricht in own_log ({"stufe", "series"}).
var log_team: String = ""
var own_log: Array[Dictionary] = []
## Wochenfokus im Training (GM2): Kürzel -> Wirkung (TrainingRules.effect). Teams ohne
## Eintrag trainieren ausgewogen wie bisher.
var training: Dictionary = {}
## Stufe der nächsten Serie (für own_log).
var _stage: String = ""


# --- Saison anlegen ---------------------------------------------------------

## Legt eine Saison an (create im Original). teams wird nur gelesen.
static func create(source_teams: Array[Team], options: Dictionary) -> Season:
	var st := Season.new()
	st.opt = options
	st._c = RiftSim.merge_consts(options.get("consts", {}))
	var seed_value: int = int(options.get("seed", 0)) & 0xFFFFFFFF
	st._rng = RiftSim.make_rng(seed_value)
	var keep_form: bool = bool(options.get("keepForm", false))
	for source: Team in source_teams:
		var t := SeasonTeam.new(source, st._c["formCenter"], keep_form)
		st.teams.append(t)
		st._by_short[t.short()] = t
	var preset: String = str(options.get("preset", ""))
	if preset == TOURNAMENT_PRESET:
		# Nur Serien-Engine für ein Turnier: kein Spielplan, kein Mischen.
		st._seed_ctr = seed_value * 1000 + 1
		return st
	var shorts: Array[String] = []
	for t: SeasonTeam in st.teams:
		shorts.append(t.short())
	var ids: Array[String] = st._shuffle(shorts)
	st._seed_ctr = seed_value * 1000 + 1

	var fmt: Dictionary = options.get("format", {})
	if not fmt.is_empty():
		st._schedule_format(ids, fmt, options.get("carry", []))
		return st
	if preset == "kel":
		st.weeks = _to_weeks(_double(_round_robin(ids)))
		st.phase2_pending = true
	elif preset == "cel":
		var by_ovr: Array = RiftSim.stable_sort(st.teams, func(x: SeasonTeam, y: SeasonTeam) -> bool:
			return x.team.overall() > y.team.overall())
		var ascend: Array[String] = []
		var nirvana: Array[String] = []
		for i: int in by_ovr.size():
			var t: SeasonTeam = by_ovr[i]
			t.group = "Ascend" if i < 8 else "Nirvana"
			if i < 8:
				ascend.append(t.short())
			else:
				nirvana.append(t.short())
		var rounds_ascend: Array = _double(_round_robin(st._shuffle(ascend)))
		var rounds_nirvana: Array = _double(_round_robin(st._shuffle(nirvana)))
		st.weeks = _to_weeks(_merge([rounds_ascend, rounds_nirvana]))
	elif preset == "double1":
		st.weeks = _to_weeks(_double(_round_robin(ids)))
	else:
		st.weeks = _to_weeks(_round_robin(ids))
	return st


# --- Öffentliche Funktionen -------------------------------------------------

## Spielt die nächste Woche (playWeek). Gibt false zurück, wenn die reguläre
## Saison vorbei ist oder vor einer eigenen Serie gehalten wird (is_waiting). Bei der KEL wird nach Phase 1 automatisch Phase 2 angesetzt.
func play_week() -> bool:
	if week >= weeks.size():
		if phase2_pending:
			_start_phase2()
		else:
			return false
	var best_of: int = int(opt.get("bestOf", 1))
	var world_dev: bool = bool(opt.get("worldDev", false))
	var result: Week = null
	if week_open:
		result = results[results.size() - 1]  # angehaltene Woche weiterspielen (GM2)
	else:
		result = Week.new()
		result.number = week + 1
		result.phase = phase
		results.append(result)
		week_open = true
	var rounds: Array = weeks[week]
	for d: int in rounds.size():
		if d >= result.days.size():
			var new_day: Array[Series] = []
			result.days.append(new_day)
		var day: Array[Series] = result.days[d]
		var round_pairs: Array = rounds[d]
		for k: int in range(day.size(), round_pairs.size()):
			var a: String = round_pairs[k][0]
			var b: String = round_pairs[k][1]
			if pause_before(a, b, best_of, "Spielwoche %d" % result.number):
				return false
			var r: Series = _play_series(a, b, best_of, false)
			var w_team: SeasonTeam = get_team(r.winner)
			var l_team: SeasonTeam = get_team(b if r.winner == a else a)
			w_team.wins += 1
			l_team.losses += 1
			w_team.last.append("S")
			l_team.last.append("N")
			var team_a: SeasonTeam = get_team(a)
			var team_b: SeasonTeam = get_team(b)
			team_a.maps_won += r.wins_a
			team_a.maps_lost += r.wins_b
			team_b.maps_won += r.wins_b
			team_b.maps_lost += r.wins_a
			day.append(r)
	if not world_dev:
		_weekly_development()
	week_open = false
	week += 1
	return true


# --- Anhalten vor eigenen Serien (GM2) --------------------------------------

## Vor jeder Serie aufgerufen (Liga, Playoffs, Turnier-Bausteine). true = jetzt anhalten:
## Es ist eine Serie von pause_team, die der Spieler noch nicht freigegeben hat. Der Aufrufer
## bricht dann ab und macht beim nächsten Aufruf genau hier weiter. Verbraucht keinen Zufall,
## Anhalten ändert also keine Ergebnisse.
func pause_before(a: String, b: String, best_of: int, stage: String) -> bool:
	_stage = stage
	if pause_team.is_empty() or (a != pause_team and b != pause_team):
		return false
	if cleared:
		cleared = false
		return false
	waiting = {"a": a, "b": b, "bo": best_of, "stufe": stage}
	# Für die Anzeige: Die KI-Teams stehen schon so da, wie sie gleich spielen.
	for short: String in [a, b]:
		if not manual_lineups.has(short):
			_pick_ai_lineup(get_team(short))
	return true


## Hält die Saison gerade vor einer eigenen Serie?
func is_waiting() -> bool:
	return not waiting.is_empty()


## Tabelle (standings): erst Gruppe (obere vor unterer), dann Siege,
## dann Map-Differenz, dann Team-Overall. Bei Gleichstand bleibt die Reihenfolge.
func standings() -> Array[SeasonTeam]:
	var sorted: Array = RiftSim.stable_sort(teams, func(x: SeasonTeam, y: SeasonTeam) -> bool:
		return _standings_compare(x, y) < 0)
	var result: Array[SeasonTeam] = []
	result.assign(sorted)
	return result


## Alle bekannten Format-Ids (aus PRESETS plus "double1", das create ebenfalls kennt).
## Wird beim Laden von leagues.csv zur Prüfung benutzt.
static func preset_ids() -> PackedStringArray:
	var ids: PackedStringArray = ["double1"]
	for league: String in PRESETS:
		for preset: Dictionary in PRESETS[league]:
			if not ids.has(preset["id"]):
				ids.append(preset["id"])
	return ids


## Spielt die Playoffs komplett (startPlayoffs im Original): Top 6 der Tabelle, Bo5.
## Viertelfinale 3–6 und 4–5, Halbfinale gegen 1 und 2, dann Finale.
## Wurden schon Runden gespielt, werden nur die restlichen gespielt.
func start_playoffs() -> void:
	play_remaining_playoffs()


## Spielt alle noch offenen Playoff-Runden.
func play_remaining_playoffs() -> void:
	while play_playoff_round():
		pass


## Spielt die nächste Playoff-Runde (Viertelfinale, Halbfinale, Finale).
## Gibt false zurück, wenn nichts mehr zu spielen ist (reguläre Saison läuft noch
## oder Playoffs fertig) oder vor einer eigenen Serie gehalten wird (is_waiting).
##
## Rundenweise oder am Stück: Die Serien werden in genau derselben Reihenfolge
## gespielt wie im Original (VF 3–6, VF 4–5, HF 1, HF 2, Finale), und die
## Playoffs verbrauchen nur die Serien-Seeds (_seed_ctr), keine anderen
## Zufallszahlen. Dazwischen ändert sich nichts an Teams oder Seeds. Deshalb ist
## das Ergebnis bei gleichem Seed exakt gleich.
func play_playoff_round() -> bool:
	if done or not regular_done():
		return false
	if is_format_mode():
		return _play_bracket_step()
	if playoffs == null:
		# Seeds erst aus der Tabelle holen, DANN das Playoffs-Objekt anlegen:
		# playoff_seeds() liefert die gespeicherten Seeds, sobald playoffs existiert.
		var table_seeds: Array[String] = playoff_seeds()
		form_leader = _best_season_form()
		playoffs = Playoffs.new()
		playoffs.seeds = table_seeds
	var seeds: Array[String] = playoffs.seeds
	var index: int = playoffs.rounds.size()
	var pairs: Array = []
	match index:
		0:
			pairs = [[seeds[2], seeds[5]], [seeds[3], seeds[4]]]
		1:
			var qf_winners: Array[String] = semifinal_opponents()
			pairs = [[seeds[0], qf_winners[1]], [seeds[1], qf_winners[0]]]
		2:
			var sf: Array[Series] = playoffs.rounds[1].series
			pairs = [[sf[0].winner, sf[1].winner]]
	if open_round == null:
		open_round = _playoff_round(PLAYOFF_ROUND_NAMES[index], [] as Array[Series])
	for k: int in range(open_round.series.size(), pairs.size()):
		if pause_before(pairs[k][0], pairs[k][1], 5, "Playoffs · " + PLAYOFF_ROUND_NAMES[index]):
			return false
		open_round.series.append(_play_series(pairs[k][0], pairs[k][1], 5, true))
	playoffs.rounds.append(open_round)
	open_round = null
	if index == 2:
		playoffs.champion = playoffs.rounds[2].series[0].winner
		done = true
	return true


# --- Originalgetreue Formate --------------------------------------------------

## true bei einem originalgetreuen Format (opt "format").
func is_format_mode() -> bool:
	return not (opt.get("format", {}) as Dictionary).is_empty()


## Das Format (opt "format"), leer bei den alten Formaten.
func format() -> Dictionary:
	return opt.get("format", {})


## Index der Stufe, deren Sieger Meister ist ("title_stage", Standard: die letzte).
func title_stage_index() -> int:
	var n: int = (format().get("stages", []) as Array).size()
	return clampi(int(format().get("title_stage", n - 1)), 0, maxi(0, n - 1))


## Die Titel-Stufe, wenn sie gespielt ist, sonst null.
func title_stage() -> TournamentStage:
	var i: int = title_stage_index()
	if bracket == null or bracket.stages.size() <= i or not bracket.stages[i].is_done():
		return null
	return bracket.stages[i]


## Meister: Sieger der Titel-Stufe bzw. der Playoffs, leer solange offen.
func champion() -> String:
	if is_format_mode():
		var st: TournamentStage = title_stage()
		var adv: Array[String] = st.advancing() if st != null else ([] as Array[String])
		return adv[0] if not adv.is_empty() else ""
	return playoffs.champion if playoffs != null else ""


## Finalist, leer solange offen.
func runner_up() -> String:
	if is_format_mode():
		var st: TournamentStage = title_stage()
		var p: Array[String] = st.placements() if st != null else ([] as Array[String])
		return p[1] if p.size() > 1 else ""
	if playoffs == null or playoffs.rounds.size() < 3:
		return ""
	var f: Series = playoffs.rounds[2].series[0]
	return f.b if f.winner == f.a else f.a


## Platzierung nach dem Split: Platzierung der Stufen (letzte Stufe zuerst, dann wer
## früher ausgeschieden ist), dahinter der Rest nach Tabelle. Nur Formate.
func bracket_ranking() -> Array[String]:
	var result: Array[String] = []
	if bracket != null:
		# Titel-Stufe zuerst, dann wer in früheren Stufen ausschied; spätere Stufen
		# (Regional Finals) zählen nicht für den Platz im Split.
		for i: int in range(mini(title_stage_index(), bracket.stages.size() - 1), -1, -1):
			for short: String in bracket.stages[i].placements():
				if not result.has(short):
					result.append(short)
	for t: SeasonTeam in standings():
		if not result.has(t.short()):
			result.append(t.short())
	return result


## Früh ausgeschieden (Moral wie nach dem Viertelfinale): die beiden Letzten der
## letzten Stufe. Nur Formate.
func bracket_first_out() -> Array[String]:
	var result: Array[String] = []
	if bracket == null or bracket.stages.size() <= title_stage_index():
		return result
	var p: Array[String] = bracket.stages[title_stage_index()].placements()
	for i: int in range(maxi(0, p.size() - 2), p.size()):
		result.append(p[i])
	return result


## Wochenentwicklung, angestoßen von der Welt (opt "worldDev"): einmal je Spielwoche
## der Liga, egal ob reguläre Saison, Play-In oder Playoffs.
func develop_world_week() -> void:
	_weekly_development()
	dev_count += 1


## Offene Schritte: restliche Spielwochen plus Stufen (geschätzt, eher zu hoch).
func remaining_steps() -> int:
	var regular: int = total_weeks() - week
	if not is_format_mode():
		return regular + (3 - (0 if playoffs == null else playoffs.rounds.size()))
	if done:
		return 0
	if bracket != null:
		return regular + bracket.remaining_steps()
	var total: int = 0
	var teams_next: int = 0
	for config: Dictionary in format().get("stages", []):
		var n: int = _table_seeds(config).size()
		n += int(config.get("take", config.get("from_points", teams_next)))
		total += TournamentStage.estimate_steps(config, n)
		teams_next = TournamentStage.estimate_advancing(config, n)
	return regular + total


## Spielplan eines Formats (siehe LeagueFormats). ids: gemischte Kürzel.
func _schedule_format(ids: Array[String], fmt: Dictionary, carry: Array) -> void:
	var regular: Dictionary = fmt.get("regular", {})
	var rounds_per: int = int(regular.get("rounds", 1))
	match str(regular.get("type", "round_robin")):
		"none":
			weeks = []
		"groups":
			var names: Array = regular.get("groups", [])
			var by_ovr: Array = RiftSim.stable_sort(teams, func(x: SeasonTeam, y: SeasonTeam) -> bool:
				return x.team.overall() > y.team.overall())
			var lists: Array = []
			for g: int in names.size():
				lists.append([] as Array[String])
			var n: int = names.size()
			for i: int in by_ovr.size():
				var lap: int = i / n
				var g: int = i % n if lap % 2 == 0 else n - 1 - i % n  # Schlangenlinie
				var t: SeasonTeam = by_ovr[i]
				t.group = str(names[g])
				(lists[g] as Array[String]).append(t.short())
			var schedules: Array = []
			for list: Array[String] in lists:
				var rr: Array = _round_robin(_shuffle(list))
				schedules.append(_double(rr) if rounds_per >= 2 else rr)
			weeks = _to_weeks(_merge(schedules))
		"ranked_groups":
			var names: Array = regular.get("groups", [])
			var sizes: Array = regular.get("sizes", [])
			var order: Array[String] = []
			for row: Variant in carry:
				var short: String = str(row[0]) if row is Array and not (row as Array).is_empty() else ""
				if get_team(short) != null and not order.has(short):
					order.append(short)
			# Neue oder fehlende Teams (kein voriger Split, z. B. im ersten Jahr): nach Team-OVR.
			var by_ovr: Array = RiftSim.stable_sort(teams, func(x: SeasonTeam, y: SeasonTeam) -> bool:
				return x.team.overall() > y.team.overall())
			if order.size() < teams.size() / 2:
				order.clear()
			for t: SeasonTeam in by_ovr:
				if not order.has(t.short()):
					order.append(t.short())
			var schedules: Array = []
			var start: int = 0
			for g: int in names.size():
				var size: int = int(sizes[g]) if g < sizes.size() else order.size() - start
				if g == names.size() - 1:
					size = order.size() - start
				var members: Array[String] = []
				for i: int in range(start, mini(start + size, order.size())):
					get_team(order[i]).group = str(names[g])
					members.append(order[i])
				start += size
				var rr: Array = _round_robin(_shuffle(members))
				schedules.append(_double(rr) if rounds_per >= 2 else rr)
			weeks = _to_weeks(_merge(schedules))
		"carry_groups":
			var names: Array = regular.get("groups", [])
			var size: int = int(regular.get("size", 5))
			var order: Array[String] = []
			for row: Variant in carry:
				if row is Array and (row as Array).size() >= 5 and get_team(str(row[0])) != null:
					order.append(str(row[0]))
			if order.size() != teams.size():
				# Keine Tabelle des vorigen Splits (z. B. alter Spielstand): nach Team-OVR.
				order.clear()
				var by_ovr: Array = RiftSim.stable_sort(teams, func(x: SeasonTeam, y: SeasonTeam) -> bool:
					return x.team.overall() > y.team.overall())
				for t: SeasonTeam in by_ovr:
					order.append(t.short())
			else:
				for row: Variant in carry:
					var t: SeasonTeam = get_team(str(row[0]))
					t.wins = int(row[1])
					t.losses = int(row[2])
					t.maps_won = int(row[3])
					t.maps_lost = int(row[4])
			var upper: Array[String] = []
			var lower: Array[String] = []
			for i: int in order.size():
				get_team(order[i]).group = str(names[0] if i < size else names[1])
				if i < size:
					upper.append(order[i])
				else:
					lower.append(order[i])
			var a: Array = _round_robin(upper)
			var b: Array = _round_robin(lower)
			if rounds_per >= 2:
				a = _double(a)
				b = _double(b)
			weeks = _to_weeks(_merge([a, b]))
		_:
			var rr: Array = _round_robin(ids)
			weeks = _to_weeks(_double(rr) if rounds_per >= 2 else rr)


## Teams, die laut "from_table" direkt in eine Stufe einsteigen (Setzreihenfolge).
func _table_seeds(config: Dictionary) -> Array[String]:
	var result: Array[String] = []
	var spec: Dictionary = config.get("from_table", {})
	if spec.is_empty():
		return result
	var table: Array[SeasonTeam] = standings()
	if bool(spec.get("all", false)):
		var by_ovr: Array = RiftSim.stable_sort(teams, func(x: SeasonTeam, y: SeasonTeam) -> bool:
			return x.team.overall() > y.team.overall())
		for t: SeasonTeam in by_ovr:
			result.append(t.short())
		return result
	if spec.has("places"):
		var p: Array = spec["places"]
		for i: int in range(int(p[0]) - 1, mini(int(p[1]), table.size())):
			result.append(table[i].short())
		return result
	if spec.has("places_list"):
		for p: Array in spec["places_list"]:
			for i: int in range(int(p[0]) - 1, mini(int(p[1]), table.size())):
				result.append(table[i].short())
		return result
	if spec.has("group_places"):
		var p: Array = spec["group_places"]
		var place_in_group: Dictionary = {}
		var counts: Dictionary = {}
		for t: SeasonTeam in table:
			counts[t.group] = int(counts.get(t.group, 0)) + 1
			place_in_group[t.short()] = int(counts[t.group])
		var picked: Array = []
		for t: SeasonTeam in table:
			var place: int = place_in_group[t.short()]
			if place >= int(p[0]) and place <= int(p[1]):
				picked.append(t)
		var sorted: Array = RiftSim.stable_sort(picked, func(x: SeasonTeam, y: SeasonTeam) -> bool:
			var px: int = place_in_group[x.short()]
			var py: int = place_in_group[y.short()]
			if px != py:
				return px < py
			return _record_compare(x, y) < 0)
		for t: SeasonTeam in sorted:
			result.append(t.short())
	return result


## Vergleich nur nach Bilanz (Siege, Map-Differenz, Team-OVR), ohne Gruppe.
func _record_compare(x: SeasonTeam, y: SeasonTeam) -> float:
	var by_wins: int = y.wins - x.wins
	if by_wins != 0:
		return by_wins
	var by_maps: int = (y.maps_won - y.maps_lost) - (x.maps_won - x.maps_lost)
	if by_maps != 0:
		return by_maps
	return y.team.overall() - x.team.overall()


## Championship Points dieses Splits bisher (Tabelle, Spielpunkte, Platzierung der Stufen
## bis zur Titel-Stufe, Swiss-Bilanz), siehe ChampionshipPoints. Leer ohne Punkte-Regeln.
func split_points() -> Dictionary:
	var league_id: String = str(opt.get("league", ""))
	var split: int = int(opt.get("split", 0))
	if not ChampionshipPoints.has_league(league_id):
		return {}
	var table: Array = []
	if not weeks.is_empty() and regular_done():
		for t: SeasonTeam in standings():
			table.append({"short": t.short(), "maps_won": t.maps_won, "maps_lost": t.maps_lost})
	var ranking: Array[String] = []
	if title_stage() != null:
		ranking = bracket_ranking()
	var swiss: Dictionary = {}
	if bracket != null:
		for st: TournamentStage in bracket.stages:
			if st is SwissStage and st.is_done():
				swiss = (st as SwissStage).records
	return ChampionshipPoints.split_points(league_id, split, ranking, table, swiss)


## Gesamtstand Championship Points: vorige Splits des Jahres (points_before) plus
## dieser Split.
func points_totals() -> Dictionary:
	var totals: Dictionary = points_before.duplicate()
	ChampionshipPoints.add_split(totals, str(opt.get("league", "")), int(opt.get("split", 0)), split_points())
	return totals


## Die n Besten nach Championship Points ohne den Meister (Sieger der Titel-Stufe) und
## ohne den Punktbesten danach (CEL: Seed 2). Gleichstand nach Platz im Split.
func points_seeds(n: int) -> Array[String]:
	var totals: Dictionary = points_totals()
	var order: Array[String] = ChampionshipPoints.sorted_by_points(totals, bracket_ranking())
	var champ: String = champion()
	order.erase(champ)
	if not order.is_empty():
		order.remove_at(0)  # der Punktbeste (Seed 2)
	var result: Array[String] = []
	for short: String in order:
		if get_team(short) != null and result.size() < n:
			result.append(short)
	return result


## Reihenfolge für Season Opener, Mid-Year Masters und World Championship aus diesem Split (Format "qualification",
## siehe LeagueFormats); ohne Angabe die Platzierung (bracket_ranking).
func qualification_order() -> Array[String]:
	var ranking: Array[String] = bracket_ranking()
	var rules: Array = format().get("qualification", [])
	if rules.is_empty():
		return ranking
	var result: Array[String] = []
	var by_points: Array[String] = ChampionshipPoints.sorted_by_points(points_totals(), ranking)
	var last: Array[String] = []
	if bracket != null and not bracket.stages.is_empty():
		last = bracket.stages[bracket.stages.size() - 1].placements()
	for rule: Variant in rules:
		var r: String = str(rule)
		var pick: String = ""
		if r == "cp":
			for short: String in by_points:
				if not result.has(short):
					pick = short
					break
		elif r.begins_with("platz"):
			var i: int = int(r.substr(5)) - 1
			pick = ranking[i] if i < ranking.size() else ""
		elif r.begins_with("stufe"):
			var i: int = int(r.substr(5)) - 1
			pick = last[i] if i < last.size() else ""
		if not pick.is_empty() and not result.has(pick):
			result.append(pick)
	for short: String in ranking:
		if not result.has(short):
			result.append(short)
	return result


## Ein Schritt der Stufen (alle gerade spielbaren Paarungen). Beim ersten Aufruf
## entsteht das Turnier aus der Tabelle.
func _play_bracket_step() -> bool:
	if bracket == null:
		form_leader = _best_season_form()
		var entries: Array[Tournament.Entry] = []
		var stages: Array = format().get("stages", [])
		for i: int in stages.size():
			for short: String in _table_seeds(stages[i]):
				var e := Tournament.Entry.new()
				e.short = short
				e.name = get_team(short).team.name
				e.region = str(opt.get("region", ""))
				e.league_id = str(opt.get("league", ""))
				e.stage = i
				e.label = "Platz %d" % (standings().find(get_team(short)) + 1)
				entries.append(e)
		bracket = Tournament.create_on(self, str(format().get("id", "")), int(opt.get("year", 0)),
				int(opt.get("seed", 0)), entries, LeagueFormats.tournament_preset(format()))
	var played: bool = bracket.play_step()
	if is_waiting():
		return false
	if bracket.done:
		done = true
	return played or done


## Die 6 Playoff-Teams (Kürzel), Platz 1 zuerst. Vor dem ersten Playoff-Spiel aus
## der Tabelle, danach die festgelegten Seeds.
func playoff_seeds() -> Array[String]:
	if playoffs != null:
		return playoffs.seeds
	var seeds: Array[String] = []
	var table: Array[SeasonTeam] = standings()
	for i: int in mini(6, table.size()):
		seeds.append(table[i].short())
	return seeds


## Index der nächsten Playoff-Runde (0 Viertelfinale, 1 Halbfinale, 2 Finale)
## oder -1, wenn keine Runde ansteht.
func next_playoff_round() -> int:
	if done or not regular_done():
		return -1
	return 0 if playoffs == null else playoffs.rounds.size()


## Viertelfinal-Sieger nach Setzplatz sortiert (besser gesetzter zuerst).
## Der schwächer gesetzte spielt im Halbfinale gegen Platz 1, der andere gegen
## Platz 2. Leer, solange das Viertelfinale nicht gespielt ist.
func semifinal_opponents() -> Array[String]:
	var result: Array[String] = []
	if playoffs == null or playoffs.rounds.is_empty():
		return result
	var seeds: Array[String] = playoffs.seeds
	var qf: Array[Series] = playoffs.rounds[0].series
	var sorted: Array = RiftSim.stable_sort([qf[0].winner, qf[1].winner], func(x: String, y: String) -> bool:
		return seeds.find(x) < seeds.find(y))
	result.assign(sorted)
	return result


## Saisonauszeichnungen (awards). Berücksichtigt werden Spieler mit mindestens
## halb so vielen Spielen wie der Spieler mit den meisten Spielen.
func awards() -> Awards:
	var all: Array[SeasonPlayer] = []
	for t: SeasonTeam in teams:
		all.append_array(t.players)
	var max_games: int = 0
	for sp: SeasonPlayer in all:
		max_games = maxi(max_games, sp.games)
	var min_games: int = maxi(1, floori(max_games * 0.5))
	var eligible: Array[SeasonPlayer] = []
	for sp: SeasonPlayer in all:
		if sp.games >= min_games:
			eligible.append(sp)

	var result := Awards.new()
	var by_mvps: Array = RiftSim.stable_sort(eligible, func(x: SeasonPlayer, y: SeasonPlayer) -> bool:
		if x.mvps != y.mvps:
			return x.mvps > y.mvps
		return x.average_grade() > y.average_grade())
	result.mvp = by_mvps[0] if not by_mvps.is_empty() else null
	for role: String in RiftSim.ROLES:
		result.all_pro.append(_best_average(eligible.filter(func(sp: SeasonPlayer) -> bool:
			return sp.player.role == role)))
	result.rookie = _best_average(eligible.filter(func(sp: SeasonPlayer) -> bool:
		return sp.player.age <= 19))
	var by_gain: Array = RiftSim.stable_sort(all, func(x: SeasonPlayer, y: SeasonPlayer) -> bool:
		return x.ovr_gain() > y.ovr_gain())
	if not by_gain.is_empty():
		result.improved = by_gain[0]
		result.improved_gain = result.improved.ovr_gain()
	return result


## Spielt eine einzelne Serie mit allen Folgen (Form, Statistik, Moral), wie in
## der Liga. Für Turniere. elimination: Der Verlierer scheidet aus. Dann gelten wie
## in Liga-Playoffs die Trait-Kontexte "druck" und "playoffs" in jedem Spiel;
## sonst nur im Entscheidungsspiel einer Serie "druck" (wie reguläre Saison).
func play_series(a: String, b: String, best_of: int, elimination: bool) -> Series:
	return _play_series(a, b, best_of, elimination)


## Wochenentwicklung aller Teams (Training, Formschwankung, Chemistry, Englisch),
## wie nach jeder Ligawoche. Für Turniere: einmal je Turnierwoche. Zählt week hoch.
func develop_week() -> void:
	_weekly_development()
	week += 1


## Team nach Kürzel, oder null.
func get_team(short: String) -> SeasonTeam:
	return _by_short.get(short, null)


## Das Team, zu dem ein Saisonspieler gehört.
func team_of(season_player: SeasonPlayer) -> SeasonTeam:
	for t: SeasonTeam in teams:
		if t.players.has(season_player):
			return t
	return null


## Gesamtzahl der Wochen; bei der KEL vor Phase 2 inklusive der 4 noch kommenden.
## Bei den originalgetreuen Formaten nur die reguläre Saison (ohne Stufen).
func total_weeks() -> int:
	return weeks.size() + (4 if phase2_pending else 0)


## true, wenn die reguläre Saison vorbei ist.
func regular_done() -> bool:
	return week >= weeks.size() and not phase2_pending


# --- Spielplan --------------------------------------------------------------

## Mischt eine Liste mit dem Saison-Zufall (shuffle im Original).
func _shuffle(items: Array[String]) -> Array[String]:
	var keyed: Array = []
	for item: String in items:
		keyed.append([_rng.next_float(), item])
	keyed = RiftSim.stable_sort(keyed, func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var result: Array[String] = []
	for entry: Array in keyed:
		result.append(entry[1])
	return result


## Jeder gegen jeden, eine Runde pro Spieltag (Rundenturnier, roundRobin).
## Bei ungerader Teamzahl hat pro Spieltag ein Team frei.
static func _round_robin(ids: Array[String]) -> Array:
	var t: Array[String] = ids.duplicate()
	if t.size() % 2 == 1:
		t.append("")  # "" = spielfrei
	var n: int = t.size()
	var rounds: Array = []
	for r: int in n - 1:
		var pairs: Array = []
		for i: int in n >> 1:  # n ist gerade, also n / 2
			var a: String = t[i]
			var b: String = t[n - 1 - i]
			if not a.is_empty() and not b.is_empty():
				pairs.append([b, a] if r % 2 == 1 else [a, b])
		rounds.append(pairs)
		t.insert(1, t.pop_back())
	return rounds


## Hin- und Rückrunde: alle Spieltage noch einmal mit getauschten Seiten (dbl).
static func _double(rounds: Array) -> Array:
	var result: Array = rounds.duplicate()
	for pairs: Array in rounds:
		var swapped: Array = []
		for pair: Array in pairs:
			swapped.append([pair[1], pair[0]])
		result.append(swapped)
	return result


## Mehrere Gruppen parallel: Spieltag i aller Gruppen zu einem Spieltag (merge).
static func _merge(lists: Array) -> Array:
	var n: int = 0
	for list: Array in lists:
		n = maxi(n, list.size())
	var out: Array = []
	for i: int in n:
		var day: Array = []
		for list: Array in lists:
			if i < list.size():
				day.append_array(list[i])
		out.append(day)
	return out


## Fasst je 2 Spieltage zu einer Woche zusammen (toWeeks).
static func _to_weeks(rounds: Array, per_week: int = 2) -> Array:
	var result: Array = []
	for i: int in range(0, rounds.size(), per_week):
		result.append(rounds.slice(i, i + per_week))
	return result


## KEL Runden 3–4: Platz 1–5 bilden die Legend Group, der Rest die Rise Group.
func _start_phase2() -> void:
	var table: Array[SeasonTeam] = standings()
	var legend: Array[String] = []
	var rise: Array[String] = []
	for i: int in table.size():
		table[i].group = "Legend" if i < 5 else "Rise"
		if i < 5:
			legend.append(table[i].short())
		else:
			rise.append(table[i].short())
	var rounds: Array = _merge([_double(_round_robin(legend)), _double(_round_robin(rise))])
	weeks.append_array(_to_weeks(rounds))
	phase = 2
	phase2_pending = false


func _playoff_round(round_name: String, series: Array[Series]) -> PlayoffRound:
	var r := PlayoffRound.new()
	r.name = round_name
	r.series = series
	return r


# --- Serien, Form und Moral -------------------------------------------------

## Spielt eine Serie und wendet Form, Statistik und Moral an (playSeries).
func _play_series(a: String, b: String, best_of: int, pressure: bool) -> Series:
	var team_a: SeasonTeam = get_team(a)
	var team_b: SeasonTeam = get_team(b)
	_pick_lineup(team_a)
	_pick_lineup(team_b)
	_seed_ctr += 7919
	var res: SeriesResult = MatchSim.simulate_series(team_a.team, team_b.team, best_of,
			{"pressure": pressure, "playoffs": pressure, "international": bool(opt.get("international", false)),
			"consts": opt.get("consts", {}), "formSpan": float(opt.get("formSpan", 0.0))}, _seed_ctr & 0xFFFFFFFF)
	for game: MatchResult in res.games:
		_apply_game(team_a, team_b, game, pressure)
	var winner: String = a if res.wins_a > res.wins_b else b
	_series_morale(get_team(winner), get_team(b if winner == a else a), pressure)
	var s := Series.new()
	s.a = a
	s.b = b
	s.best_of = best_of
	s.wins_a = res.wins_a
	s.wins_b = res.wins_b
	s.games = res.games
	s.winner = winner
	if not log_team.is_empty() and (a == log_team or b == log_team):
		own_log.append({"stufe": _stage, "series": s})
	return s


## Aufstellung vor einer Serie (KI, Entscheidung „Kader“): je Rolle der Spieler mit
## der besten Spielstärke = OVR + Formwirkung (wie im Match: (Form − 71)/12, ±4).
## Bei Gleichstand bleibt der bisherige Starter. Teams mit 5 Spielern: nichts zu tun.
## Ligen (opt "importMax", "region"): danach die Importregel im Line-up (Schritt V6).
func _pick_lineup(t: SeasonTeam) -> void:
	if manual_lineups.has(t.team.short):
		var reason: String = _apply_manual_lineup(t, manual_lineups[t.team.short])
		if reason.is_empty():
			return
		# Rückfallregel: Die KI stellt auf, ihre Aufstellung gilt ab jetzt als Vorgabe.
		_pick_ai_lineup(t)
		var names: Dictionary = {}
		for role: String in RiftSim.ROLES:
			var p: Player = t.team.get_player(role)
			names[role] = p.nickname if p != null else ""
		manual_lineups[t.team.short] = names
		lineup_fallbacks.append({"team": t.team.short, "grund": reason})
		return
	_pick_ai_lineup(t)


## Vorgabe des Spielers übernehmen (GM0). Gibt "" zurück oder den Grund, warum sie
## ungültig ist (Spieler fehlt, falsche Rolle, Importregel); dann bleibt die Aufstellung
## unverändert und die KI springt ein.
func _apply_manual_lineup(t: SeasonTeam, order: Dictionary) -> String:
	var problem: String = GmRules.lineup_problem(t.team, order, str(opt.get("region", "")),
			int(opt.get("importMax", -1)))
	if problem.is_empty():
		GmRules.apply_lineup(t.team, order)
	return problem


## Aufstellung der KI (siehe _pick_lineup).
func _pick_ai_lineup(t: SeasonTeam) -> void:
	if t.team.players.size() <= 5:
		return
	for role: String in RiftSim.ROLES:
		var best: Player = t.team.get_player(role)
		if best == null:
			continue
		var best_score: float = _lineup_score(best)
		for p: Player in t.team.players:
			if p.role == role and p != best:
				var score: float = _lineup_score(p)
				if score > best_score:
					best = p
					best_score = score
		t.team.lineup[role] = best
	if opt.has("importMax"):
		MarketRules.enforce_import_rule(t.team, str(opt.get("region", "")), int(opt["importMax"]), _lineup_score)


func _lineup_score(p: Player) -> float:
	var span: float = float(opt.get("formSpan", 0.0))
	if span > 0.0:
		return p.overall() + season_form_bonus(p, 0.0, span)
	var form_effect: float = 0.0
	if p.has_form():
		form_effect = clampf((p.form - _c["formCenter"]) / _c["formDiv"], -4.0, 4.0)
	return p.overall() + form_effect


## Wirkung eines Spiels auf Form und Statistik der Spieler (applyGame).
## Die Spielnote zieht die Form mit; ein motivierender Coach dämpft Einbrüche.
## Welt (opt "gameBonus"): Jedes gespielte Spiel gibt dem Spieler zusätzlich einen
## Entwicklungsbonus wie gameBonus Trainingswochen (ohne Form und Zufall), in Playoff-
## und internationalen Spielen × gameBonusMult.
func _apply_game(team_a: SeasonTeam, team_b: SeasonTeam, game: MatchResult, pressure: bool = false) -> void:
	var bonus: float = float(opt.get("gameBonus", 0.0))
	if bonus > 0.0 and (pressure or bool(opt.get("international", false))):
		bonus *= float(opt.get("gameBonusMult", 1.0))
	var relative: Dictionary = _relative_grades(game) if float(opt.get("formSpan", 0.0)) > 0.0 else {}
	for side: String in ["A", "B"]:
		var t: SeasonTeam = team_a if side == "A" else team_b
		var mot: int = t.team.coach.motivation if t.team.coach != null else 30
		for r: MatchResult.PlayerRating in game.ratings[side]:
			var sp: SeasonPlayer = t.record_of(r.player)
			var p: Player = sp.player
			var target: float = _c["formCenter"] + _c["formAmp"] * (r.grade - _c["formCenter"])
			if not relative.is_empty():
				target = _c["formCenter"] + PlayerGenerator.param("sf_form_amp", 2.0) * float(relative[r])
			if target < p.form:
				target = p.form - (p.form - target) * (1 - 0.4 * mot / 100.0)
			p.form = clampf((1 - _c["formWeight"]) * p.form + _c["formWeight"] * target, 25.0, 99.0)
			sp.games += 1
			if bonus > 0.0:
				_game_development(t, sp, bonus)
			sp.grade_sum += r.grade
			sp.kills += r.kills
			sp.deaths += r.deaths
			sp.assists += r.assists
			sp.gold += r.gold
			sp.grades.append(r.grade)
			if r.name == game.mvp:
				sp.mvps += 1


## Saisonform (Welt): Note relativ zur Erwartung je Spieler. Erwartete Note = Note der
## Bewertungsformel ohne Sieg, KDA und Zufall bei diesem Gegner (OVR gegen den Gegner
## derselben Rolle); der Sieg-Anteil wird herausgerechnet, damit die Form die eigene
## Leistung misst und das Teamergebnis in die Moral geht. Danach wird der Schnitt
## aller zehn Spieler abgezogen. Ergebnis: PlayerRating -> Abweichung in Notenpunkten.
func _relative_grades(game: MatchResult) -> Dictionary:
	var raw: Dictionary = {}
	var total: float = 0.0
	var n: int = 0
	var compress: float = _c["ratingCompress"]
	for side: String in ["A", "B"]:
		var other: String = "B" if side == "A" else "A"
		var won: bool = game.winner == side
		for r: MatchResult.PlayerRating in game.ratings[side]:
			var opp_ovr: float = r.player.overall()
			for o: MatchResult.PlayerRating in game.ratings[other]:
				if o.role == r.role:
					opp_ovr = o.player.overall()
			var base: float = clampf(_c["ratingBase"] + 0.4 * (r.player.overall() - opp_ovr), 0.0, 100.0)
			var expected: float = 100.0 - (100.0 - base) * compress
			var value: float = r.grade - expected - compress * 5.0 * (1.0 if won else -1.0)
			raw[r] = value
			total += value
			n += 1
	var mean: float = total / maxi(1, n)
	for key: Variant in raw:
		raw[key] = float(raw[key]) - mean
	return raw


## Team mit dem höchsten Ø Saisonform-Zuschlag seiner Starter (leer ohne Saisonform).
func _best_season_form() -> String:
	var span: float = float(opt.get("formSpan", 0.0))
	if span <= 0.0:
		return ""
	var best: String = ""
	var best_avg: float = -INF
	for t: SeasonTeam in teams:
		var total: float = 0.0
		for p: Player in t.team.starters():
			total += season_form_bonus(p, t.team.morale, span)
		if total / 5.0 > best_avg:
			best_avg = total / 5.0
			best = t.short()
	return best


## Saisonform-Zuschlag eines Spielers in OVR (Welt): Spanne × (sf_gewicht_form ×
## Spielerform + sf_gewicht_moral × Team-Moral), begrenzt auf ±Spanne. Spielerform =
## (Form − 71) / sf_form_div, begrenzt ±1. Negative Team-Moral wirkt × Trait-Faktor
## (niederlage_form, z. B. Tilt-Proof). Ersetzt die frühere Formwirkung (±4).
static func season_form_bonus(p: Player, morale: float, span: float) -> float:
	var form_part: float = 0.0
	if p.has_form():
		form_part = clampf((p.form - 71.0) / maxf(1.0, PlayerGenerator.param("sf_form_div", 15)), -1.0, 1.0)
	var morale_part: float = morale
	if morale < 0.0:
		morale_part *= TraitRules.defeat_morale_factor(p)
	var raw: float = PlayerGenerator.param("sf_gewicht_form", 0.5) * form_part \
			+ PlayerGenerator.param("sf_gewicht_moral", 0.5) * morale_part
	return clampf(raw, -1.0, 1.0) * span


## Spielbonus (Welt): wie eine Trainingswoche × bonus, ohne Form, Traits und Zufall.
func _game_development(t: SeasonTeam, sp: SeasonPlayer, bonus: float) -> void:
	var p: Player = sp.player
	var coach: Coach = t.team.coach if t.team.coach != null else Coach.fallback()
	var mdev: float = 0.6 + 0.8 * coach.development / 100.0
	var ovr: float = p.overall()
	var d: float = _c["trainBase"] * _age_factor(TraitRules.training_age(p)) * mdev \
			* maxf(0.0, (p.potential - ovr) / 20.0) * bonus * _region_scale(t)
	if d <= 0.0:
		return
	var old: Array[float] = p.stats()
	var new_stats: Array[float] = []
	for i: int in old.size():
		new_stats.append(clampf(old[i] + (d if i == FOCUS[p.role] else 0.3 * d), 20.0, 99.0))
	p.mechanics = new_stats[0]
	p.laning = new_stats[1]
	p.macro = new_stats[2]
	p.teamwork = new_stats[3]
	p.mental = new_stats[4]
	sp.game_gain += p.overall() - ovr


## Entwicklungsumfeld der Region, in der das Team spielt (opt "regionScale": Kürzel -> Faktor,
## von der Welt gesetzt); ohne Angabe 1.
func _region_scale(t: SeasonTeam) -> float:
	return float((opt.get("regionScale", {}) as Dictionary).get(t.short(), 1.0))


## Moral nach einer Serie (seriesMorale): Sieg hebt die Form, Niederlage drückt sie,
## Serien verstärken das. Niederlagen kosten Chemistry, Man-Management fängt das ab.
func _series_morale(w_team: SeasonTeam, l_team: SeasonTeam, pressure: bool = false) -> void:
	w_team.streak = w_team.streak + 1 if w_team.streak > 0 else 1
	l_team.streak = l_team.streak - 1 if l_team.streak < 0 else -1
	if float(opt.get("formSpan", 0.0)) > 0.0:
		_team_morale(w_team, l_team, pressure or bool(opt.get("international", false)))
		return
	# Form durch Moral nur für die, die gespielt haben (Starter)
	for p: Player in w_team.team.starters():
		p.form = clampf(p.form + _c["morale"] + (1 if w_team.streak >= 3 else 0), 25.0, 99.0)
	for p: Player in l_team.team.starters():
		# Trait-Baustein niederlage_form (z. B. Tilt-Proof, Perfektionist)
		var streak_loss: float = 1.0 if l_team.streak <= -3 else 0.0
		p.form = clampf(TraitRules.form_after_defeat(p, p.form, _c["morale"], streak_loss), 25.0, 99.0)
	var man_l: int = l_team.team.coach.management if l_team.team.coach != null else 30
	var chem_l: float = l_team.team.chemistry
	# unter 50 Chemistry bröckelt es langsamer
	l_team.team.chemistry = clampf(chem_l - _c["chemLoss"] * (1 - 0.4 * man_l / 100.0)
			* (1.3 if l_team.streak <= -3 else 1.0) * minf(1.0, chem_l / 50.0), 15.0, 100.0)
	w_team.team.chemistry = clampf(w_team.team.chemistry + _c["chemWin"], 0.0, 100.0)


## Team-Moral nach einer Serie (Saisonform, Welt): Sieger + sf_moral_sieg × (1 − Moral),
## Verlierer − sf_moral_niederlage × (1 + Moral) (abnehmend nahe ±1), in Playoffs und
## international × sf_moral_druck. Verluste gedämpft durch Chemistry (sf_chem_puffer) und
## Traits (moral_team). Ab sf_moral_serie Siegen in Folge einmal Peak (+sf_moral_peak),
## ab so vielen Niederlagen einmal Crashout (−sf_moral_crash). Traits mit
## niederlage_form/wert verändern die Form der Verlierer weiter direkt.
func _team_morale(w_team: SeasonTeam, l_team: SeasonTeam, important: bool) -> void:
	var imp: float = PlayerGenerator.param("sf_moral_druck", 1.5) if important else 1.0
	var serie: int = int(PlayerGenerator.param("sf_moral_serie", 3))
	var w: Team = w_team.team
	var gain: float = PlayerGenerator.param("sf_moral_sieg", 0.06) * imp
	if w_team.streak == serie:
		gain += PlayerGenerator.param("sf_moral_peak", 0.12)
		w_team.peaks += 1
	w.morale = clampf(w.morale + gain * (1.0 - maxf(0.0, w.morale)), -1.0, 1.0)
	var l: Team = l_team.team
	var loss: float = PlayerGenerator.param("sf_moral_niederlage", 0.06) * imp
	if l_team.streak == -serie:
		loss += PlayerGenerator.param("sf_moral_crash", 0.2)
		l_team.crashouts += 1
	loss *= (1.0 - PlayerGenerator.param("sf_chem_puffer", 0.4) * l.chemistry / 100.0) \
			* TraitRules.team_morale_loss_factor(l.starters())
	l.morale = clampf(l.morale - loss * (1.0 - maxf(0.0, -l.morale)), -1.0, 1.0)
	for p: Player in l.starters():
		p.form = clampf(TraitRules.form_after_defeat(p, p.form, 0.0, 0.0), 25.0, 99.0)
	# Chemistry wie bisher
	var man_l: int = l.coach.management if l.coach != null else 30
	var chem_l: float = l.chemistry
	l.chemistry = clampf(chem_l - _c["chemLoss"] * (1 - 0.4 * man_l / 100.0)
			* (1.3 if l_team.streak <= -3 else 1.0) * minf(1.0, chem_l / 50.0), 15.0, 100.0)
	w.chemistry = clampf(w.chemistry + _c["chemWin"], 0.0, 100.0)


# --- Training und Entwicklung -----------------------------------------------

## Altersfaktor fürs Training (AGEF): junge Spieler entwickeln sich schneller.
static func _age_factor(age: int) -> float:
	if age <= 19:
		return 1.3
	if age <= 22:
		return 1.0
	if age <= 25:
		return 0.6
	if age <= 28:
		return 0.2
	return 0.1


## opt "trainScale" (Welt, seit 05.12.2026): Faktor auf das Training, damit jede Liga
## so viel trainiert, als würde in jeder Woche des Splits trainiert (siehe World._start_split).
## Wöchentliche Entwicklung aller Teams (weeklyDevelopment): Training,
## zufällige Formschwankung, Chemistry-Wachstum und Englisch-Lernen.
func _weekly_development() -> void:
	for t: SeasonTeam in teams:
		var coach: Coach = t.team.coach if t.team.coach != null else Coach.fallback()
		var mdev: float = 0.6 + 0.8 * coach.development / 100.0
		var focus: Dictionary = training.get(t.short(), {})  # Wochenfokus (GM2), leer = ausgewogen
		var env: float = _region_scale(t)
		for sp: SeasonPlayer in t.players:
			var p: Player = sp.player
			var ovr: float = p.overall()
			# Trait-Bausteine mentor (Team) und training (eigene Traits)
			var boost: float = 1.0
			var mentor: float = TraitRules.mentor_bonus(t.team.players, p)
			if mentor > 0.0:
				boost += mentor
			boost = TraitRules.training_bonus(p, boost)
			boost *= 1 + (p.form - _c["formCenter"]) / 60.0  # gute Form trainiert besser
			var age: int = TraitRules.training_age(p)  # Trait-Baustein spaetstarter
			var d: float = _c["trainBase"] * _age_factor(age) * mdev * boost * maxf(0.0, (p.potential - ovr) / 20.0) \
					* float(opt.get("trainScale", 1.0)) * env
			# Wochenschwankung: Tagesform im Training, Selbstvertrauen, kleine Rückschläge
			var old: Array[float] = p.stats()
			# Weiche Obergrenze nur in der Welt (wie die Saisonform): über dem Potential zählen
			# Gewinne weniger, auch zufällige; Verluste zählen voll
			var damp: float = PlayerGenerator.over_potential_factor(ovr, p.potential) \
					if float(opt.get("formSpan", 0.0)) > 0.0 else 1.0
			var new_stats: Array[float] = []
			for i: int in old.size():
				var gain: float = d if i == FOCUS[p.role] else 0.3 * d
				if not focus.is_empty():
					gain *= float(focus["werte"][i])
				var change: float = gain + _rng.gauss() * _c["statNoise"]
				if change > 0.0 and damp != 1.0:
					change *= damp
				new_stats.append(clampf(old[i] + change, 20.0, 99.0))
			p.mechanics = new_stats[0]
			p.laning = new_stats[1]
			p.macro = new_stats[2]
			p.teamwork = new_stats[3]
			p.mental = new_stats[4]
			sp.train_gain += p.overall() - ovr
			# Form driftet zufällig: kleine Krisen und Höhenflüge. Nur bei Startern;
			# Ersatzspieler trainieren mit, ihre Form bewegt sich erst, wenn sie spielen.
			if t.team.is_starter(p):
				p.form = clampf(p.form + _rng.gauss() * _c["formDrift"], 25.0, 99.0)
			sp.history.append({"week": (dev_count if bool(opt.get("worldDev", false)) else week) + 1,
					"form": p.form, "ovr": p.overall()})

		# Saisonform (Welt): wöchentlicher Zug zur Mitte für Form und Team-Moral
		if float(opt.get("formSpan", 0.0)) > 0.0:
			var pull: float = PlayerGenerator.param("sf_form_zug", 0.1)
			for q: Player in t.team.players:
				if q.has_form():
					q.form += (_c["formCenter"] - q.form) * pull
			t.team.morale *= 1.0 - PlayerGenerator.param("sf_moral_zug", 0.08)
		# Pause: Formtiefs und schlechte Team-Moral erholen sich schneller
		var recovery: float = float(focus.get("erholung", 0.0))
		if recovery > 0.0:
			for q: Player in t.team.players:
				if q.has_form() and q.form < _c["formCenter"]:
					q.form += (_c["formCenter"] - q.form) * recovery
			if t.team.morale < 0.0:
				t.team.morale *= 1.0 - recovery

		# Chemistry wächst über alle Paare der Starter
		var ps: Array[Player] = t.team.starters()
		var total: float = 0.0
		var n: int = 0
		for i: int in ps.size():
			for j: int in range(i + 1, ps.size()):
				var a: Player = ps[i]
				var b: Player = ps[j]
				var shared: bool = false
				for lang: String in a.languages:
					if b.languages.has(lang):
						shared = true
						break
				var kmin: float = 100.0 if shared else minf(RiftSim.comm_k(a, t.team.language), RiftSim.comm_k(b, t.team.language))
				var l: float = 0.5 + 0.5 * kmin / 100.0
				var f: float = 1.0
				for p: Player in [a, b]:
					f = TraitRules.chemistry_factor(p, f)  # Trait-Baustein chemie
				total += _c["chemGrowth"] * (0.5 + (a.charisma + b.charisma) / 200.0) * l \
						* (0.8 + 0.4 * coach.management / 100.0) * f
				n += 1
		if not focus.is_empty():
			total *= float(focus["chemie"])
		var chem: float = t.team.chemistry
		t.team.chemistry = clampf(chem + total / maxi(1, n) * (1 - chem / 110.0), 0.0, 100.0)
		# Trait-Baustein chemie_woche (z. B. Hot-Headed bei schwacher Form, zwei Shotcaller)
		var trait_change: float = TraitRules.weekly_chemistry_change(t.team.starters())
		if trait_change != 0.0:
			t.team.chemistry = clampf(t.team.chemistry + trait_change, 0.0, 100.0)

		# Englisch lernen, wenn die Teamsprache Englisch ist
		for p: Player in t.team.players:
			if not p.languages.has(t.team.language) and t.team.language == "en":
				p.english = minf(100.0, p.english + (2.5 if p.age <= 21 else 1.5) * TraitRules.language_factor(p) \
						* PlayerGenerator.pro_language_factor(p))


# --- Hilfsfunktionen --------------------------------------------------------

## Vergleich für die Tabelle wie im Original: negativ = x steht vor y.
func _standings_compare(x: SeasonTeam, y: SeasonTeam) -> float:
	var by_group: int = x.group_rank() - y.group_rank()
	if by_group != 0:
		return by_group
	var by_wins: int = y.wins - x.wins
	if by_wins != 0:
		return by_wins
	var by_maps: int = (y.maps_won - y.maps_lost) - (x.maps_won - x.maps_lost)
	if by_maps != 0:
		return by_maps
	return y.team.overall() - x.team.overall()


## Spieler mit der besten Durchschnittsnote; bei Gleichstand der erste.
static func _best_average(candidates: Array) -> SeasonPlayer:
	var best: SeasonPlayer = null
	for sp: SeasonPlayer in candidates:
		if best == null or sp.average_grade() > best.average_grade():
			best = sp
	return best
