class_name MatchResult
extends RefCounted
## Ergebnis eines simulierten Spiels (Rückgabe von MatchSim.simulate_game).
## Entspricht dem Rückgabeobjekt von simulateGame in web-sim/sim.js.
##
## "A" ist immer das erste, "B" das zweite übergebene Team.
## Dictionaries mit den Schlüsseln "A" und "B" enthalten den Wert je Team.


## Ein Eintrag im Spielverlauf (log): eine Zeile Text für die Anzeige.
class LogEntry extends RefCounted:
	## Spielminute.
	var minute: int = 0
	## Text für die Anzeige, z. B. "First Blood! Thanos tötet Crest (Top)".
	var text: String = ""
	## "A", "B" oder "" (betrifft beide Teams, z. B. Draft).
	var side: String = ""
	## Art des Ereignisses: "draft", "plan", "kill", "phase", "obj", "fight", "big", "end".
	var kind: String = ""

	func _init(p_minute: int, p_text: String, p_side: String, p_kind: String) -> void:
		minute = p_minute
		text = p_text
		side = p_side
		kind = p_kind


## Statistik und Bewertung eines Spielers für dieses Spiel (ratings).
class PlayerRating extends RefCounted:
	var player: Player = null
	## Anzeigename (tag im Original).
	var name: String = ""
	var role: String = ""
	var kills: int = 0
	var deaths: int = 0
	var assists: int = 0
	## (Kills + Assists) / Tode, mindestens durch 1 geteilt.
	var kda: float = 0.0
	## Spielnote 0–100 (g im Original).
	var grade: int = 0
	## Kommunikationswert K mit der Teamsprache (100, Englischwert oder 10).
	var comm: float = 0.0
	## Gold am Spielende.
	var gold: int = 0


## Siegerseite: "A" oder "B".
var winner: String = ""
## Spieldauer in Minuten (dur).
var duration: int = 0
## Golddifferenz A − B pro Minute, Index = Minute (0 bis Dauer, höchstens 60).
var gold: Array[int] = []
## Golddifferenz A − B nach dem Laning (Minute 14).
var gold14: int = 0
## Wer nach Minute 14 vorne lag: "A", "B" oder "" bei Gleichstand.
var leader14: String = ""
## Alle Ereignisse in Spielreihenfolge (M0). Leer nur bei Spielen aus Spielständen bis Format 25.
## Sie werden erst beim ersten Lesen fertiggestellt: Die meisten Spiele sieht sich nie jemand an.
var events: Array[MatchEvent]:
	get:
		if _events.is_empty() and not _code.is_empty():
			_events = MatchEvent.decode(_code, game_seed)
			_complete = true
		if not _complete:
			MatchEvent.complete(_events, game_seed)
			_complete = true
		return _events
## Seed dieses Spiels, −1 = unbekannt (Spielstände bis Format 25).
var game_seed: int = -1
## Fertiger Textverlauf alter Spielstände ohne Ereignisse.
var old_log: Array[LogEntry] = []
## Spielverlauf als Text, zeitlich sortiert (log im Original; "log" ist in GDScript schon der
## Name der Logarithmus-Funktion). Entsteht beim Lesen aus den Ereignissen.
var game_log: Array[LogEntry]:
	get:
		return old_log if not has_events() else _log_from_events()
## Draft je Seite: {"A": {"arch": "Engage", "score": 3}, "B": {...}}.
## arch = gewählter Comp-Archetyp, score = Comp-Qualität 0–5.
var draft: Dictionary = {}
## Jungle-Plan je Seite: "Top", "Mid", "Bot" oder "Objectives".
var plans: Dictionary = {}
## Spielerbewertungen je Seite, in Rollenreihenfolge TOP bis SUP.
var ratings: Dictionary = {}
## Name des besten Spielers im Siegerteam.
var mvp: String = ""
## Geholte Drachen je Seite.
var drakes: Dictionary = {}
## Anzahl Teamfights.
var fights: int = 0
## Gesamtgold je Seite am Spielende.
var team_gold: Dictionary = {}
## Kills je Seite.
var kills: Dictionary = {}

var _events: Array[MatchEvent] = []
var _complete: bool = false
## Ereignisse als Text für den Spielstand (MatchEvent.encode), leer = noch nicht gebraucht.
var _code: String = ""

## Die beiden Teams (nicht im Original, aber praktisch für die Anzeige).
var team_a: Team = null
var team_b: Team = null


func has_events() -> bool:
	return not _events.is_empty() or not _code.is_empty()


## Ereignisse frisch aus der Simulation (noch nicht fertiggestellt).
func set_events(list: Array[MatchEvent]) -> void:
	_events = list
	_complete = false
	_code = ""


## Ereignisse als Text für den Spielstand, "" ohne Ereignisse (alte Spielstände).
func events_code() -> String:
	if _code.is_empty() and not _events.is_empty():
		_code = MatchEvent.encode(events)
	return _code


func set_events_code(code: String) -> void:
	_events = []
	_complete = false
	_code = code


## Das Siegerteam als Team-Objekt.
func winner_team() -> Team:
	return team_a if winner == "A" else team_b


## Kurze Zusammenfassung, z. B. "Sieger BYN, Dauer 35, Kills 12:17, MVP Zeph, Gold@14 2333".
func summary() -> String:
	return "Sieger %s, Dauer %d, Kills %d:%d, MVP %s, Gold@14 %d" % [
		winner_team().short, duration, kills["A"], kills["B"], mvp, gold14]


## Textverlauf aus den Ereignissen. Kills in Teamfights und Scharmützeln haben keine eigene
## Zeile, der Teamfight nennt nur ihre Zahl.
func _log_from_events() -> Array[LogEntry]:
	var result: Array[LogEntry] = []
	var fight_kills: Dictionary = {"A": 0, "B": 0}
	for e: MatchEvent in events:
		var short: String = team_b.short if e.side == "B" else team_a.short
		match e.kind:
			MatchEvent.Kind.DRAFT:
				result.append(LogEntry.new(e.minute, "Draft: %s spielt %s (Comp %d), %s spielt %s (Comp %d)" % [
					team_a.short, draft["A"]["arch"], draft["A"]["score"],
					team_b.short, draft["B"]["arch"], draft["B"]["score"]], "", "draft"))
			MatchEvent.Kind.PLAN:
				result.append(LogEntry.new(e.minute, "Jungle-Plan: %s → %s, %s → %s" % [
					team_a.short, plans["A"], team_b.short, plans["B"]], "", "plan"))
			MatchEvent.Kind.KILL:
				if e.group > 0:
					fight_kills[e.side] += 1
					continue
				result.append(LogEntry.new(e.minute, "%s%s tötet %s (%s)" % [
					"First Blood! " if e.has_mark(MatchEvent.FIRST_BLOOD) else "", name_by_role(e.side, e.killer),
					name_by_role("B" if e.side == "A" else "A", e.victim), e.area.get_slice("_", 0).capitalize()],
					e.side, "kill"))
			MatchEvent.Kind.PHASE:
				result.append(LogEntry.new(e.minute, "Nach dem Laning: %s führt mit %d Gold" % [short, absi(e.gold_diff)],
						e.side, "phase"))
			MatchEvent.Kind.OBJECTIVE:
				result.append(LogEntry.new(e.minute, "%s sichert %s" % [short, Terms.name_of(e.objective)], e.side, "obj"))
			MatchEvent.Kind.TEAMFIGHT:
				var tag: String = ""
				if e.has_mark(MatchEvent.THROW):
					tag = "Throw! "
				elif e.has_mark(MatchEvent.COMEBACK):
					tag = "Comeback-Fight! "
				result.append(LogEntry.new(e.minute, "%s%s gewinnt den Teamfight %d:%d und holt %s" % [tag, short,
						fight_kills[e.side], fight_kills["B" if e.side == "A" else "A"], Terms.name_of(e.objective)],
						e.side, "big" if e.objective == "titan" or e.objective == "drake_mother" else "fight"))
			MatchEvent.Kind.END:
				result.append(LogEntry.new(e.minute, "%s zerstört %s" % [short, Terms.accusative("base")], e.side, "end"))
		fight_kills = {"A": 0, "B": 0}
	return result


func name_by_role(side: String, role_index: int) -> String:
	return (ratings[side][role_index] as PlayerRating).name


## Eigenständige Kopie für das Archiv: ohne Verweise auf Spieler und Kader der Saison.
func detached(stub_a: Team, stub_b: Team) -> MatchResult:
	var g := MatchResult.new()
	g.winner = winner
	g.duration = duration
	g.gold = gold
	g.gold14 = gold14
	g.leader14 = leader14
	g.game_seed = game_seed
	g.set_events_code(events_code())
	g.old_log = old_log
	g.draft = draft
	g.plans = plans
	g.mvp = mvp
	g.drakes = drakes
	g.fights = fights
	g.team_gold = team_gold
	g.kills = kills
	g.team_a = stub_a
	g.team_b = stub_b
	for side: String in ["A", "B"]:
		var list: Array[PlayerRating] = []
		for r: PlayerRating in ratings[side]:
			var c := PlayerRating.new()
			c.name = r.name
			c.role = r.role
			c.kills = r.kills
			c.deaths = r.deaths
			c.assists = r.assists
			c.kda = r.kda
			c.grade = r.grade
			c.comm = r.comm
			c.gold = r.gold
			list.append(c)
		g.ratings[side] = list
	return g
