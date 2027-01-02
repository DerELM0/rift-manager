class_name MatchShow
extends RefCounted
## Ablaufplan einer Übertragung (PLAN_MATCH 3.3, M1): macht aus den Ereignissen einer Map eine
## Liste von Momenten mit Zeitpunkt, Spieluhr, Kommentar, Stand der Anzeigetafel, Effekt und
## Sound. Reine Logik ohne Nodes. Spielt nur ab und ändert nie das Spiel; gleiches Match =
## gleiche Übertragung (die Auswahl hängt nur am gespeicherten Seed).
##
##   var shows: Array[MatchShow] = MatchShow.for_series(series, MatchShow.context_for(world, series))

## Zieldauer einer Map bei 1x in Sekunden: kurze Maps 3, lange 4 Minuten (F1).
const SHOW_MIN: float = 180.0
const SHOW_MAX: float = 239.0
## Spieldauer in Minuten, ab der die lange Zieldauer gilt, und die für die kurze.
const GAME_SHORT: float = 26.0
const GAME_LONG: float = 42.0
## Kommentarzeilen je Map (F3).
const LINES_MIN: int = 45
const LINES_MAX: int = 60
## Reserve beim Auffüllen, weil später noch einzelne Momente entfallen können.
const SPARE_LINES: int = 6
## Dauer der Highlights je Map (F2).
const HIGHLIGHT_MIN: float = 60.0
const HIGHLIGHT_MAX: float = 90.0

const START_GOLD: int = 2500
## Ab wann ein Spieler Rookie, Routinier oder Star ist (nur für die Kommentare).
const ROOKIE_AGE: int = 19
const VETERAN_AGE: int = 29
const STAR_OVR: float = 82.0
const ROLE_TEXT: Array[String] = ["in der Toplane", "im Jungle", "in der Midlane", "in der Botlane", "auf der Support-Position"]
## Mindestabstand zweier Tode desselben Spielers im Laning, in Sekunden der Spieluhr.
const RESPAWN: int = 60
const MULTI_NAMES: Dictionary = {2: "Double Kill", 3: "Triple Kill", 4: "Quadra Kill", 5: "Pentakill"}


## Ein Moment der Übertragung: eine Kommentarzeile mit dem Stand danach.
class Beat extends RefCounted:
	## Beginn in Sekunden der Übertragung (bei 1x) und Dauer.
	var second: float = 0.0
	var duration: float = 0.0
	## Spieluhr in Sekunden.
	var clock: int = 0
	var occasion: String = ""
	var speaker: String = ""
	var text: String = ""
	## Die Zeile aus commentary.csv, aus der der Text entstand.
	var template: String = ""
	## Nummern der Ereignisse (MatchResult.events), die mit diesem Moment passieren.
	var events: Array[int] = []
	## "A", "B" oder "": wem der Moment gehört (Farbe).
	var side: String = ""
	## Abschnitt (ein Teamfight, ein Objective …); Highlights nehmen ganze Abschnitte.
	var segment: int = 0
	var highlight: bool = false
	## Einblendung, z. B. "titan", "ace", "penta" (leer = keine), und Sound (Kennung aus PLAN_MATCH 5).
	var effect: String = ""
	var sound: String = ""
	## Stand nach dem Moment.
	var gold: Dictionary = {"A": 0, "B": 0}
	var gold_diff: int = 0
	var kills: Dictionary = {"A": 0, "B": 0}
	var towers: Dictionary = {"A": 0, "B": 0}
	var drakes: Dictionary = {"A": 0, "B": 0}
	## Je Seite fünf Einträge [Kills, Tode, Assists] in Rollenreihenfolge.
	var kda: Dictionary = {}

	func clock_text() -> String:
		return "%d:%02d" % [clock / 60, clock % 60]

	func second_text() -> String:
		return "%d:%02d" % [int(second) / 60, int(second) % 60]


var beats: Array[Beat] = []
## Gesamtdauer und Dauer der Highlights in Sekunden bei 1x.
var duration: float = 0.0
var highlight_duration: float = 0.0

var _game: MatchResult = null
var _ctx: Dictionary = {}
var _used: Dictionary = {}
var _segment: int = 0
## Rang je Abschnitt für die Highlights (0 = nie von selbst).
var _ranks: Dictionary = {}
# Laufender Stand
var _kills: Dictionary = {"A": 0, "B": 0}
var _towers: Dictionary = {"A": 0, "B": 0}
var _drakes: Dictionary = {"A": 0, "B": 0}
var _kda: Dictionary = {}
var _diff: int = 0
var _gold_a: float = START_GOLD
var _gold_minute: float = 0.0
var _laning: bool = true
var _lane_diff: float = 0.0
var _lane_gold_a: float = 0.0
var _ended: bool = false
## Letzter Tod je Spieler in einem Teamfight (Seite + Rolle -> Minute).
var _last_death: Dictionary = {}
var _told_again: bool = false
## Zeilen, die trotz allem doppelt kamen, und Kills ohne eigene Zeile (für die Prüfung).
var repeats: int = 0
var silent_kills: int = 0


# --- Aufbau ------------------------------------------------------------------

## Übertragungen aller Maps einer Serie. Leer, wenn die Spiele keine Ereignisse haben
## (Spielstände bis Format 25).
static func for_series(series: Season.Series, ctx: Dictionary = {}) -> Array[MatchShow]:
	var result: Array[MatchShow] = []
	var used: Dictionary = {}
	var wins: Dictionary = {"A": 0, "B": 0}
	var facts: Array = (ctx.get("facts", []) as Array).duplicate()
	for i: int in series.games.size():
		if not series.games[i].has_events():
			return []
		var c: Dictionary = ctx.duplicate()
		c["map"] = i + 1
		c["bestof"] = series.best_of
		c["wins_a"] = wins["A"]
		c["wins_b"] = wins["B"]
		c["facts"] = facts  # wird gemeinsam verbraucht: jeder Fakt einmal je Serie
		if i > 0:
			var last: MatchResult = series.games[i - 1]
			c["last_mvp"] = {"thema": "vorige_map", "spieler": last.mvp, "spieler_team": last.winner_team().name}
		result.append(for_game(series.games[i], c, used))
		wins[series.games[i].winner] += 1
	return result


static func for_game(game: MatchResult, ctx: Dictionary, used: Dictionary = {}) -> MatchShow:
	var show := MatchShow.new()
	show._game = game
	show._ctx = ctx
	show._used = used
	show._build()
	return show


## Was die Kommentatoren über die Serie wissen: Wettbewerb und eine Liste von Fakten
## ("facts", je {"thema": …, Werte}). Nur Spiele VOR dieser Serie, damit nichts verraten wird.
## Team-Fakten stehen vorn, Spieler-Fakten dahinter in fester, je Serie anderer Reihenfolge.
static func context_for(world: World, series: Season.Series) -> Dictionary:
	var ctx: Dictionary = {"playoffs": false, "international": false, "facts": []}
	var team_facts: Array = []
	var player_facts: Array = []
	var first: MatchResult = series.games[0]
	var names: Dictionary = {series.a: first.team_a.name, series.b: first.team_b.name}
	for short: String in [series.a, series.b]:
		var run: int = 0
		var mvps: Dictionary = {}
		for item: Dictionary in WorldQuery.team_series_of_year(world, short):
			var ser: Season.Series = item["series"]
			if ser == series:
				ctx["stage"] = item["stage"]
				ctx["label"] = item["label"]
				ctx["playoffs"] = not str(item["stage"]).begins_with("Woche")
				for id: String in Terms.ids("turnier"):
					if item["label"] == Terms.name_of(id):
						ctx["international"] = true
						ctx["playoffs"] = false
				break
			var won: bool = ser.winner == short
			run = (maxi(run, 0) + 1) if won else (mini(run, 0) - 1)
			for g: MatchResult in ser.games:
				mvps[g.mvp] = int(mvps.get(g.mvp, 0)) + 1
			if short == series.a and (ser.a == series.b or ser.b == series.b):
				ctx["last"] = {"thema": "revanche", "letzter_sieger": names[ser.winner],
						"letzter_verlierer": names[series.b if ser.winner == series.a else series.a],
						"letztes_ergebnis": "%d:%d" % [maxi(ser.wins_a, ser.wins_b), mini(ser.wins_a, ser.wins_b)]}
		if run >= 3:
			team_facts.append({"thema": "siegesserie", "siegesserie": run, "serien_team": names[short]})
		elif run <= -3:
			team_facts.append({"thema": "pleitenserie", "pleitenserie": -run, "pleiten_team": names[short]})
		for r: MatchResult.PlayerRating in first.ratings["A" if short == series.a else "B"]:
			if int(mvps.get(r.name, 0)) >= 5:
				player_facts.append({"thema": "mvp", "spieler": r.name, "spieler_team": names[short], "mvp_zahl": mvps[r.name]})
			if r.player == null:
				continue
			var person: Dictionary = {"spieler": r.name, "spieler_team": names[short], "alter": r.player.age}
			if r.player.age <= ROOKIE_AGE:
				player_facts.append(person.merged({"thema": "rookie"}))
			elif r.player.age >= VETERAN_AGE:
				player_facts.append(person.merged({"thema": "veteran"}))
			for trait_name: String in r.player.traits:
				player_facts.append(person.merged({"thema": "trait", "trait:" + trait_name: true}))
	if ctx.has("last"):
		team_facts.push_front(ctx["last"])
	_add_table_facts(world, series, names, team_facts)
	_add_star_fact(first, team_facts)
	player_facts = _shuffled(player_facts, first.game_seed)
	ctx["facts"] = team_facts + player_facts
	return ctx


## Bilanz, Spitzenreiter und Spitzenspiel in der regulären Saison, Stand vor dieser Serie.
static func _add_table_facts(world: World, series: Season.Series, names: Dictionary, facts: Array) -> void:
	for entry: Dictionary in WorldQuery.seasons_of_year(world, series.a):
		if entry.get("tournament") != null:
			continue
		var wins: Dictionary = {}
		var losses: Dictionary = {}
		for item: Dictionary in WorldQuery.competition_series(entry["season"]):
			var ser: Season.Series = item["series"]
			if ser == series:
				var played: int = mini(int(wins.get(series.a, 0)) + int(losses.get(series.a, 0)),
						int(wins.get(series.b, 0)) + int(losses.get(series.b, 0)))
				if played < 3 or not str(item["stage"]).begins_with("Woche"):
					return
				var wa: int = int(wins.get(series.a, 0))
				var wb: int = int(wins.get(series.b, 0))
				var ahead: int = 0
				var best: int = 0
				for team: String in wins:
					best = maxi(best, wins[team])
					ahead += 1 if wins[team] > mini(wa, wb) else 0
				var at_top: int = wins.values().count(best)
				if ahead <= 2:
					facts.push_front({"thema": "spitzenspiel"})
				elif maxi(wa, wb) == best and at_top == 1:
					facts.push_front({"thema": "spitze", "spitzenteam": names[series.a if wa > wb else series.b]})
				facts.append({"thema": "bilanz", "bilanz_a": "%d:%d" % [wa, losses.get(series.a, 0)],
						"bilanz_b": "%d:%d" % [wb, losses.get(series.b, 0)]})
				return
			var loser: String = ser.b if ser.winner == ser.a else ser.a
			wins[ser.winner] = int(wins.get(ser.winner, 0)) + 1
			losses[loser] = int(losses.get(loser, 0)) + 1


## Duell der Stars: die Rolle, auf der beide Teams am stärksten besetzt sind.
static func _add_star_fact(game: MatchResult, facts: Array) -> void:
	var best: float = STAR_OVR
	var fact: Dictionary = {}
	for r: int in 5:
		var a: MatchResult.PlayerRating = game.ratings["A"][r]
		var b: MatchResult.PlayerRating = game.ratings["B"][r]
		if a.player != null and b.player != null and minf(a.player.overall(), b.player.overall()) >= best:
			best = minf(a.player.overall(), b.player.overall())
			fact = {"thema": "stars", "star_a": a.name, "star_b": b.name, "rolle": ROLE_TEXT[r]}
	if not fact.is_empty():
		facts.append(fact)


static func _shuffled(list: Array, seed_value: int) -> Array:
	var rest: Array = list.duplicate()
	var result: Array = []
	while not rest.is_empty():
		result.append(rest.pop_at(MatchEvent.derive(seed_value, 5000 + rest.size(), rest.size())))
	return result


func _build() -> void:
	for side: String in ["A", "B"]:
		var rows: Array = []
		for i: int in 5:
			rows.append([0, 0, 0])
		_kda[side] = rows
	_prepare_lane_gold()
	_add_intro()
	var groups: Dictionary = {}
	for i: int in _game.events.size():
		var g: int = _game.events[i].group
		if g > 0:
			if not groups.has(g):
				groups[g] = []
			(groups[g] as Array).append(i)
	var short_fights: Dictionary = _fights_to_shorten(groups)
	var done: Dictionary = {}
	for i: int in _game.events.size():
		var e: MatchEvent = _game.events[i]
		if e.group > 0:
			if not done.has(e.group):
				done[e.group] = true
				var list: Array = groups[e.group]
				if _game.events[list[-1]].kind == MatchEvent.Kind.TEAMFIGHT:
					_add_fight(list, short_fights.has(e.group))
				else:
					_add_objective(list)
		elif e.kind == MatchEvent.Kind.KILL:
			_add_lane_kill(i)
		elif e.kind == MatchEvent.Kind.PHASE:
			_add_laning_end(i)
		elif e.kind == MatchEvent.Kind.END:
			_add_end(i)
	_drop_surplus()
	_set_clocks()
	_add_quiet_moments()
	_place_facts()
	_write_texts()
	_time_beats()
	_choose_highlights()


# --- Momente -----------------------------------------------------------------

## Neuer Moment; wendet die Ereignisse auf den Stand an und hält ihn fest.
func _beat(occasion: String, minute: int, side: String, events: Array[int], vars: Dictionary = {}) -> Beat:
	var b := Beat.new()
	b.occasion = occasion
	b.clock = minute * 60
	b.side = side
	b.events = events
	b.segment = _segment
	for i: int in events:
		_apply(i)
	if events.is_empty():
		_flow_to(float(minute))
	_snapshot(b)
	b.set_meta("vars", _vars(b, minute, side, events, vars))
	beats.append(b)
	return b


func _snapshot(b: Beat) -> void:
	b.gold_diff = _diff
	b.gold = {"A": roundi(_gold_a), "B": roundi(_gold_a) - _diff}
	if _ended:
		b.gold = {"A": int(_game.team_gold["A"]), "B": int(_game.team_gold["B"])}
	b.kills = _kills.duplicate()
	b.towers = _towers.duplicate()
	b.drakes = _drakes.duplicate()
	b.kda = _kda.duplicate(true)


func _apply(i: int) -> void:
	var e: MatchEvent = _game.events[i]
	_flow_to(float(e.minute))
	if e.kind == MatchEvent.Kind.KILL:
		var other: String = _other(e.side)
		_kills[e.side] += 1
		_kda[e.side][e.killer][0] += 1
		_kda[other][e.victim][1] += 1
		for r: int in e.assist_roles():
			_kda[e.side][r][2] += 1
		_diff += MatchEvent.KILL_GOLD if e.side == "A" else -MatchEvent.KILL_GOLD
		_gold_a += MatchEvent.KILL_GOLD if e.side == "A" else 0
		return
	# Abschlüsse tragen den genauen Goldstand
	_diff = e.gold_diff
	_gold_a = e.gold_a
	if e.kind == MatchEvent.Kind.PHASE:
		_laning = false
	elif e.kind == MatchEvent.Kind.END:
		_ended = true
	if e.objective == "drake":
		_drakes[e.side] += 1


## Gold, das ohne Ereignis dazukommt: Farm für beide Teams, im Laning auch der stetig
## wachsende Lane-Vorsprung. Gold aus Ereignissen springt erst mit dem Ereignis.
func _flow_to(minute: float) -> void:
	var step: float = maxf(0.0, minute - _gold_minute)
	_gold_a += MatchEvent.FARM_PER_MINUTE * step
	_gold_minute = maxf(_gold_minute, minute)
	if _laning:
		var m: float = minf(minute, 14.0)
		_diff = roundi(_lane_diff * m / 14.0) + (int(_kills["A"]) - int(_kills["B"])) * MatchEvent.KILL_GOLD
		_gold_a = START_GOLD + MatchEvent.FARM_PER_MINUTE * minute + _lane_gold_a * m / 14.0 \
				+ int(_kills["A"]) * MatchEvent.KILL_GOLD


func _prepare_lane_gold() -> void:
	var ka: int = 0
	var kb: int = 0
	for e: MatchEvent in _game.events:
		if e.kind == MatchEvent.Kind.KILL:
			ka += 1 if e.side == "A" else 0
			kb += 1 if e.side == "B" else 0
		elif e.kind == MatchEvent.Kind.PHASE:
			_lane_diff = e.gold_diff - (ka - kb) * MatchEvent.KILL_GOLD
			_lane_gold_a = e.gold_a - START_GOLD - 14 * MatchEvent.FARM_PER_MINUTE - ka * MatchEvent.KILL_GOLD
			return


func _add_intro() -> void:
	var map: int = int(_ctx.get("map", 1))
	var wa: int = int(_ctx.get("wins_a", 0))
	var wb: int = int(_ctx.get("wins_b", 0))
	var need: int = ceili(int(_ctx.get("bestof", 1)) / 2.0)
	_segment += 1
	if map == 1:
		_beat("begruessung", 0, "", []).sound = "fanfare"
		_beat("vorgeschichte", 0, "", [])
	else:
		var v: Dictionary = {"entscheidung": wa == need - 1 and wb == need - 1,
				"matchball": maxi(wa, wb) == need - 1 and wa != wb}
		if wa != wb:
			v["fuehrt_serie"] = _name("A" if wa > wb else "B")
			v["muss_serie"] = _name("B" if wa > wb else "A")
		_beat("map_start", 0, "", [], v).sound = "fanfare"
		_beat("map_analyse", 0, "", [], v)
	var arch_a: String = _game.draft["A"]["arch"]
	var arch_b: String = _game.draft["B"]["arch"]
	_beat("draft", 0, "", [0, 1], {"arch_a": arch_a, "arch_b": arch_b, "gleicher_plan": arch_a == arch_b})


func _add_lane_kill(i: int) -> void:
	_segment += 1
	var e: MatchEvent = _game.events[i]
	var first: bool = e.has_mark(MatchEvent.FIRST_BLOOD)
	var gank: bool = e.has_mark(MatchEvent.GANK)
	var helped: bool = not gank and e.assist_roles().has(1)
	var b: Beat = _beat("first_blood" if first else ("gank" if gank else ("gank_hilfe" if helped else "kill_lane")),
			e.minute, e.side, [i], {"gank": gank, "ganker": _game.name_by_role(e.side, 1)})
	b.sound = "jubel_klein"
	b.effect = "first_blood" if first else "kill"
	_ranks[_segment] = 60 if first else 12


func _add_laning_end(i: int) -> void:
	_segment += 1
	var e: MatchEvent = _game.events[i]
	_beat("laning_ende", e.minute, e.side, [i])
	_beat("laning_analyse", e.minute, "", [])


func _add_objective(list: Array) -> void:
	_segment += 1
	var close: MatchEvent = _game.events[list[-1]]
	for i: int in list.slice(0, -1):
		var kill: MatchEvent = _game.events[i]
		var first: bool = kill.has_mark(MatchEvent.FIRST_BLOOD)
		var k: Beat = _beat("first_blood" if first else "scharmuetzel", kill.minute, kill.side, [i])
		k.sound = "schwert"
		k.effect = "first_blood" if first else "kill"
		if first:
			_ranks[_segment] = 60
	if close.objective == "tower":
		_towers[close.side] += 1
	var occasion: String = {"tower": "turm", "drake": "drache", "guardian": "waechter"}[close.objective]
	var b: Beat = _beat(occasion, close.minute, close.side, [int(list[-1])])
	b.sound = "jubel_klein"
	b.effect = close.objective
	if not _ranks.has(_segment):
		_ranks[_segment] = 10 + list.size()


## Ein Teamfight: Aufbau, Kills einzeln (kurz: in einem Satz), Abschluss, Einordnung.
func _add_fight(list: Array, short: bool) -> void:
	_segment += 1
	var close_index: int = int(list[-1])
	var close: MatchEvent = _game.events[close_index]
	var final: bool = close_index + 1 < _game.events.size() and _game.events[close_index + 1].kind == MatchEvent.Kind.END
	var order: Array[int] = _kill_order(list.slice(0, -1))
	var big: bool = close.objective == "titan" or close.objective == "drake_mother"
	if not short:
		var build: Beat = _beat("aufbau", close.minute, "", [], {"objective": close.objective, "ort": Commentary.area_text(close.area)})
		build.sound = "raunen"
	var per_killer: Dictionary = {}
	var dead: Dictionary = {"A": {}, "B": {}}
	var won: int = 0
	for i: int in order:
		won += 1 if _game.events[i].side == close.side else 0
		var key: String = _game.events[i].side + str(_game.events[i].killer)
		per_killer[key] = int(per_killer.get(key, 0)) + 1
	var lost: int = order.size() - won
	if short:
		var kb: Beat = _beat("fight_kurz", close.minute, close.side, order, {"kampf": "%d:%d" % [won, lost],
				"kampf_knapp": won - lost <= 1 and won >= lost and lost > 0, "kampf_plus": won > lost, "kampf_minus": won < lost,
				"team": _name(close.side), "gegner": _name(_other(close.side)), "ort": Commentary.area_text(close.area)})
		kb.sound = "schwert"
		kb.effect = "fight"
		for i: int in order:
			dead[_other(_game.events[i].side)][_game.events[i].victim] = true
		for side: String in [_other(close.side), close.side]:
			if (dead[_other(side)] as Dictionary).size() == 5:
				_add_ace(close.minute, side)
	else:
		var so_far: Dictionary = {}
		for n: int in order.size():
			var i: int = order[n]
			var e: MatchEvent = _game.events[i]
			var key: String = e.side + str(e.killer)
			so_far[key] = int(so_far.get(key, 0)) + 1
			# Derselbe Spieler fiel schon im Kampf kurz davor (höchstens einmal je Map erzählt)
			var who: String = _other(e.side) + str(e.victim)
			var again: bool = not _told_again and close.minute - int(_last_death.get(who, -99)) <= 2
			dead[_other(e.side)][e.victim] = true
			var occasion: String = "fight_kill"
			if e.has_mark(MatchEvent.FIRST_BLOOD):
				occasion = "first_blood"
			elif so_far[key] >= 3 or (so_far[key] == 2 and per_killer[key] == 2):
				occasion = "multikill"
			elif again:
				occasion = "doppelter_tod"
				_told_again = true
			elif n == 0:
				occasion = "fight_erster"
			elif e.side != _game.events[order[n - 1]].side:
				occasion = "fight_gegenkill"
			var k: Beat = _beat(occasion, close.minute, e.side, [i], {"mehrfach": int(so_far[key]) if occasion == "multikill" else 0})
			k.sound = "schwert" if n % 2 == 0 else "magie"
			k.effect = "kill"
			if occasion == "multikill" and so_far[key] >= 3:
				k.effect = {3: "triple", 4: "quadra", 5: "penta"}[so_far[key]]
				k.sound = "jubel_gross"
			if (dead[_other(e.side)] as Dictionary).size() == 5:
				_add_ace(close.minute, e.side)
	for side: String in dead:
		for victim: int in dead[side]:
			_last_death[side + str(victim)] = close.minute
	var closing: String = {"tower": "fight_turm", "titan": "titan", "drake_mother": "drachenmutter"}[close.objective]
	if close.objective == "tower":
		_towers[close.side] += 1
	var b: Beat = _beat(closing, close.minute, close.side, [close_index])
	b.sound = "schlag" if big else "jubel_klein"
	b.effect = close.objective
	# Türme aus dem Base-Druck (F8): Titan 2, Drachenmutter 3; der Endsturm zählt den Rest
	var falling: int = {"tower": 0, "titan": 2, "drake_mother": 3}[close.objective]
	var before: int = _diff_before(list)
	var turned: bool = signi(before) != 0 and signi(close.gold_diff) != 0 and signi(before) != signi(close.gold_diff)
	if final:
		pass
	elif falling > 0:
		_towers[close.side] = mini(9, int(_towers[close.side]) + falling)
		_beat("tuerme_fallen", close.minute, close.side, []).sound = "jubel_klein"
	if close.has_mark(MatchEvent.THROW):
		var tb: Beat = _beat("throw", close.minute, close.side, [], {"rueckstand": close.deficit})
		tb.sound = "aufstoehnen"
		tb.effect = "throw"
	elif close.deficit >= 3000:
		var cb: Beat = _beat("comeback", close.minute, close.side, [], {"rueckstand": close.deficit})
		cb.sound = "jubel_gross"
		cb.effect = "comeback"
	elif turned and not final:
		_beat("fuehrungswechsel", close.minute, close.side, []).effect = "fuehrung"
	elif not final and not short and not big:
		var hero: String = ""
		var best: int = 0
		for key: String in per_killer:
			if key.begins_with(close.side) and per_killer[key] > best:
				best = per_killer[key]
				hero = key
		var v: Dictionary = {}
		if best > 0:
			var rating: MatchResult.PlayerRating = _game.ratings[close.side][int(hero.substr(1))]
			v = {"held": rating.name, "held_kills": best}
			v.merge(_person(rating))
		_beat("fight_analyse", close.minute, close.side, [], v)
	# Rang für die Highlights
	var rank: int = 15 + order.size()
	if order.size() >= 4:
		rank = maxi(rank, 30 + order.size())
	if turned and close.minute > 20:
		rank = maxi(rank, 45)
	if big:
		rank = maxi(rank, 50 if close.objective == "titan" else 65)
	if close.deficit >= 3000:
		rank = maxi(rank, 70)
	for key: String in per_killer:
		if per_killer[key] >= 3:
			rank = maxi(rank, 55 + 10 * int(per_killer[key]))
	if close.has_mark(MatchEvent.THROW):
		rank = maxi(rank, 90)
	if final:
		rank = maxi(rank, 95)
	_ranks[_segment] = rank


func _add_ace(minute: int, side: String) -> void:
	var ace: Beat = _beat("ace", minute, side, [])
	ace.effect = "ace"
	ace.sound = "jubel_gross"


func _add_end(i: int) -> void:
	var e: MatchEvent = _game.events[i]
	_segment += 1
	_ranks[_segment] = 1000
	# Bis zur Base müssen die drei Türme einer Lane und die beiden in der Base fallen
	_towers[e.side] = clampi(int(_towers[e.side]) + 1, 5, 11)
	_beat("endsturm", e.minute, e.side, []).sound = "raunen"
	var kills_gap: int = absi(int(_game.kills["A"]) - int(_game.kills["B"]))
	var v: Dictionary = {"knapp_gewonnen": e.minute >= 33 and (absi(e.gold_diff) < 6000),
			"klar_gewonnen": kills_gap >= 8 and absi(e.gold_diff) >= 10000}
	var b: Beat = _beat("base", e.minute, e.side, [i], v)
	b.sound = "schlussjubel"
	b.effect = "base"
	for r: int in 5:
		var rating: MatchResult.PlayerRating = _game.ratings[e.side][r]
		if rating.name == _game.mvp:
			v.merge({"mvp_kda": "%d/%d/%d" % [rating.kills, rating.deaths, rating.assists], "mvp_kills": rating.kills,
					"mvp_tode": rating.deaths, "mvp_assists": rating.assists, "mvp_art": _mvp_kind(rating)})
			v.merge(_person(rating))
	v["mvp"] = _game.mvp
	_segment += 1
	_beat("fazit", e.minute, e.side, [], v).sound = "fanfare"
	var wins: Dictionary = {"A": int(_ctx.get("wins_a", 0)), "B": int(_ctx.get("wins_b", 0))}
	wins[e.side] += 1
	var need: int = ceili(int(_ctx.get("bestof", 1)) / 2.0)
	if need <= 1:
		return
	if wins[e.side] >= need:
		_beat("serie_ende", e.minute, e.side, [], {"serie": "%d:%d" % [wins[e.side], wins[_other(e.side)]],
				"entscheidung": wins[_other(e.side)] == need - 1, "zu_null": wins[_other(e.side)] == 0}).sound = "schlussjubel"
	else:
		_beat("zwischenstand", e.minute, e.side, [], {"serie": "%d:%d" % [maxi(wins["A"], wins["B"]), mini(wins["A"], wins["B"])],
				"ausgleich": wins["A"] == wins["B"]})


# --- Reihenfolge und Länge ---------------------------------------------------

## Reihenfolge der Kills eines Fights. Die Simulation liefert erst alle Kills des Siegers; hier
## werden sie gemischt: möglichst niemand killt nach dem eigenen Tod, doppelte Tode spät, der
## letzte Kill gehört eher dem Sieger. Fest je Spiel.
func _kill_order(list: Array) -> Array[int]:
	var left: Array = list.duplicate()
	var result: Array[int] = []
	var dead: Dictionary = {}
	while not left.is_empty():
		var best: int = -1
		var best_cost: float = INF
		for i: int in left:
			var e: MatchEvent = _game.events[i]
			var victim: String = _other(e.side) + str(e.victim)
			var cost: float = MatchEvent.derive(_game.game_seed, i * 17 + result.size(), 100) / 50.0
			if dead.has(e.side + str(e.killer)):
				cost += 20.0
			if dead.has(victim):
				cost += 40.0
			for j: int in left:
				if _game.events[j].side + str(_game.events[j].killer) == victim:
					cost += 6.0
			if e.side != _game.events[list[0]].side:
				cost -= 0.6
			if cost < best_cost:
				best_cost = cost
				best = i
		left.erase(best)
		result.append(best)
		var fallen: MatchEvent = _game.events[best]
		dead[_other(fallen.side) + str(fallen.victim)] = true
	return result


## Hat eine Map zu viele Kämpfe für LINES_MAX Zeilen, werden die unwichtigsten kurz erzählt.
func _fights_to_shorten(groups: Dictionary) -> Dictionary:
	var lines: int = 8  # Begrüßung, Draft, Ende
	var fights: Array = []
	for e: MatchEvent in _game.events:
		if e.group == 0:
			lines += 1
	for g: int in groups:
		var list: Array = groups[g]
		var close: MatchEvent = _game.events[list[-1]]
		if close.kind != MatchEvent.Kind.TEAMFIGHT:
			lines += list.size()
			continue
		lines += list.size() + 3
		var fallen: Dictionary = {}
		var per: Dictionary = {}
		var value: float = list.size()
		for i: int in list.slice(0, -1):
			var key: String = _game.events[i].side + str(_game.events[i].killer)
			per[key] = int(per.get(key, 0)) + 1
			fallen[_other(_game.events[i].side) + str(_game.events[i].victim)] = true
			if per[key] >= 3:
				value += 5.0
			if _game.events[i].has_mark(MatchEvent.FIRST_BLOOD):
				value += 20.0
		for side: String in ["A", "B"]:
			if fallen.keys().filter(func(k: String) -> bool: return k.begins_with(side)).size() == 5:
				value += 4.0
		value += 2.0 if close.objective != "tower" else 0.0
		value += 10.0 if close.deficit >= 3000 or close.has_mark(MatchEvent.THROW) else 0.0
		value += close.minute / 20.0
		fights.append([value, g, list.size()])
	fights = RiftSim.stable_sort(fights, func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var result: Dictionary = {}
	for f: Array in fights:
		if lines <= LINES_MAX:
			break
		if int(f[2]) <= 2:
			continue
		result[f[1]] = true
		lines -= int(f[2]) - 1
	return result


## Ist die Map trotz kurzer Kämpfe zu voll, entfallen Einordnungen (Momente ohne Ereignis).
func _drop_surplus() -> void:
	for occasion: String in ["fight_analyse", "fuehrungswechsel", "tuerme_fallen", "laning_analyse"]:
		for i: int in range(beats.size() - 1, -1, -1):
			if beats.size() <= LINES_MAX:
				return
			if beats[i].occasion == occasion:
				beats.remove_at(i)


## Spieluhr: Die Simulation kennt nur Minuten, die Sekunden sind abgeleitet und fest je Spiel.
## Laning-Kills verteilen sich über die Minute, Kämpfe laufen mit ungleichen Abständen ab.
func _set_clocks() -> void:
	var deaths: Dictionary = {}
	var last_start: int = 0
	var last_minute: int = -9
	var i: int = 0
	while i < beats.size():
		var j: int = i
		while j < beats.size() and beats[j].clock == beats[i].clock:
			j += 1
		var base: int = beats[i].clock
		var minute: int = base / 60
		if minute == 0:
			for k: int in range(i, j):
				beats[k].clock = (k - i) * 3
		elif minute < 14:
			var places: Array[int] = []
			for k: int in range(i, j):
				places.append(MatchEvent.derive(_game.game_seed, 3000 + k, 48))
			places.sort()
			for k: int in range(i, j):
				var at: int = base + places[k - i]
				if k > i:
					at = maxi(at, beats[k - 1].clock + 4)
				var e: MatchEvent = _game.events[beats[k].events[0]]
				var who: String = _other(e.side) + str(e.victim)
				at = maxi(at, int(deaths.get(who, -RESPAWN)) + RESPAWN)
				deaths[who] = at
				beats[k].clock = at
		else:
			var gaps: Array[int] = [0]
			var total: int = 0
			for k: int in range(i + 1, j):
				var span: Array = GAP_SECONDS.get(beats[k].occasion, [3, 8])
				gaps.append(int(span[0]) + MatchEvent.derive(_game.game_seed, 3000 + k, int(span[1]) - int(span[0]) + 1))
				total += gaps[-1]
			# Folgt der Kampf direkt in der nächsten Minute, beginnt er nicht früher in der Minute
			var start: int = MatchEvent.derive(_game.game_seed, 2000 + i, clampi(58 - total, 1, 40))
			if minute == last_minute + 1:
				start = mini(maxi(start, last_start), 30)
			var scale: float = minf(1.0, (59.0 - start) / maxi(1, total))
			var sum: int = 0
			for k: int in range(i, j):
				sum += gaps[k - i]
				beats[k].clock = base + start + floori(sum * scale)
			last_start = start
			last_minute = minute
		i = j


## Sekunden vor einem Moment (mindestens, höchstens), wenn er derselben Minute angehört.
const GAP_SECONDS: Dictionary = {
	"fight_erster": [4, 11], "first_blood": [4, 11], "ace": [1, 2], "waechter": [9, 24], "drache": [9, 24], "turm": [8, 22],
	"fight_turm": [5, 13], "titan": [8, 17], "drachenmutter": [8, 17], "tuerme_fallen": [7, 15], "laning_analyse": [5, 12],
	"endsturm": [5, 11], "base": [7, 14], "fazit": [2, 4], "zwischenstand": [2, 4], "serie_ende": [2, 4],
}


## Füllt ruhige Strecken der Spieluhr mit Kommentaren, bis genug Zeilen da sind.
func _add_quiet_moments() -> void:
	while beats.size() < LINES_MAX:
		var best: int = -1
		var gap: int = 75 if beats.size() < LINES_MIN + SPARE_LINES else 150
		for i: int in beats.size() - 1:
			var space: int = beats[i + 1].clock - beats[i].clock
			if space > gap and beats[i + 1].occasion != "aufbau":
				gap = space
				best = i
			elif space > gap * 1.3 and beats[i + 1].occasion == "aufbau":
				gap = int(space / 1.3)
				best = i
		if best < 0:
			if beats.size() >= LINES_MIN + SPARE_LINES:
				return
			best = _widest_gap()
		var before: Beat = beats[best]
		var b := Beat.new()
		var room: int = beats[best + 1].clock - before.clock
		b.clock = before.clock + int(room * (36 + MatchEvent.derive(_game.game_seed, 4000 + beats.size(), 29)) / 100.0)
		var minute: float = b.clock / 60.0
		b.occasion = "ruhe_laning" if minute < 14.0 else "ruhe"
		b.segment = -1
		_copy_state(before, b)
		# Farm fließt weiter, alles andere bleibt beim Stand davor
		var from: float = before.clock / 60.0
		if minute < 14.0:
			from = 0.0
			var net: int = (int(b.kills["A"]) - int(b.kills["B"])) * MatchEvent.KILL_GOLD
			b.gold_diff = roundi(_lane_diff * minute / 14.0) + net
			b.gold["A"] = roundi(START_GOLD + MatchEvent.FARM_PER_MINUTE * minute + _lane_gold_a * minute / 14.0
					+ int(b.kills["A"]) * MatchEvent.KILL_GOLD)
		else:
			# Der Stand eines Ereignisses gilt für die volle Minute
			from = floorf(from)
			b.gold["A"] = int(before.gold["A"]) + roundi(MatchEvent.FARM_PER_MINUTE * (floorf(minute) - from))
		b.gold["B"] = int(b.gold["A"]) - b.gold_diff
		b.set_meta("vars", _vars(b, int(minute), "", [], {"gegner_ruhe": _name("B" if b.gold_diff >= 0 else "A")}))
		beats.insert(best + 1, b)


func _widest_gap() -> int:
	var best: int = 0
	for i: int in beats.size() - 1:
		if beats[i + 1].clock - beats[i].clock > beats[best + 1].clock - beats[best].clock:
			best = i
	return best


func _copy_state(from: Beat, to: Beat) -> void:
	to.gold = from.gold.duplicate()
	to.gold_diff = from.gold_diff
	to.kills = from.kills.duplicate()
	to.towers = from.towers.duplicate()
	to.drakes = from.drakes.duplicate()
	to.kda = from.kda.duplicate(true)


## Setzt Hintergrundwissen in ruhige Momente: je Map zu Beginn, zweimal im Laning, einmal
## danach. Jeder Fakt kommt in der Serie nur einmal.
func _place_facts() -> void:
	var facts: Array = _ctx.get("facts", [])
	var left: Dictionary = {"vorgeschichte": 1, "map_analyse": 1, "ruhe_laning": 2, "ruhe": 1}
	for b: Beat in beats:
		if int(left.get(b.occasion, 0)) <= 0:
			continue
		var fact: Dictionary = {}
		if b.occasion == "map_analyse":
			if MatchEvent.derive(_game.game_seed, 6000, 2) == 0:
				fact = _ctx.get("last_mvp", {})
		else:
			while not facts.is_empty() and fact.is_empty():
				fact = facts.pop_front()
				if not _has_line(fact):
					fact = {}
		if fact.is_empty():
			continue
		left[b.occasion] -= 1
		b.occasion = "hintergrund"
		(b.get_meta("vars") as Dictionary).merge(fact, true)


func _has_line(fact: Dictionary) -> bool:
	for line: Commentary.Line in Commentary.lines_for("hintergrund"):
		if not _used.has(line.text) and Commentary._fits(line, fact):
			return true
	return false


## Texte aussuchen, in Spielreihenfolge. Keine Zeile kommt in einer Serie zweimal: Ist ein
## Anlass verbraucht, hilft ein verwandter, sonst entfällt der Moment; ein Kill wandert dann
## auf die Anzeigetafel des nächsten Moments.
func _write_texts() -> void:
	var i: int = 0
	while i < beats.size():
		var b: Beat = beats[i]
		var vars: Dictionary = b.get_meta("vars")
		var line: Commentary.Line = Commentary.pick(b.occasion, vars, _used, _game.game_seed, i)
		if line == null and RELATED.has(b.occasion):
			line = Commentary.pick(RELATED[b.occasion], vars, _used, _game.game_seed, i)
		if line == null:
			if b.events.is_empty():
				beats.remove_at(i)
				continue
			if _game.events[b.events[-1]].kind == MatchEvent.Kind.KILL and i + 1 < beats.size() and beats[i + 1].segment == b.segment:
				beats[i + 1].events = b.events + beats[i + 1].events
				silent_kills += b.events.size()
				beats.remove_at(i)
				continue
			line = Commentary.pick(b.occasion, vars, _used, _game.game_seed, i, true)
			repeats += 1
		b.remove_meta("vars")
		b.speaker = line.speaker
		if vars.has("mehrfach"):
			vars["mehrfach"] = MULTI_NAMES.get(vars["mehrfach"], "")
		vars.merge(Commentary.casters())
		b.template = line.text
		b.text = Commentary.fill(line.text, vars)
		i += 1


## Verwandter Anlass, dessen Zeilen ebenfalls passen.
const RELATED: Dictionary = {"fight_gegenkill": "fight_kill", "multikill": "fight_kill", "doppelter_tod": "fight_kill",
	"fight_turm": "turm", "gank_hilfe": "kill_lane", "gank": "kill_lane"}


## Sekunden je Moment: Grunddauer nach Anlass, dann auf die Zieldauer gestreckt.
func _time_beats() -> void:
	var total: float = 0.0
	for b: Beat in beats:
		b.duration = BASE_SECONDS.get(b.occasion, 4.0)
		total += b.duration
	var share: float = clampf((_game.duration - GAME_SHORT) / (GAME_LONG - GAME_SHORT), 0.0, 1.0)
	var target: float = lerpf(SHOW_MIN + 5.0, SHOW_MAX - 5.0, share)
	# Volle Maps bekommen etwas mehr Zeit, leere etwas weniger, damit Zeilen lesbar bleiben
	target = clampf(lerpf(target, total, 0.35), SHOW_MIN, SHOW_MAX)
	var at: float = 0.0
	for b: Beat in beats:
		b.duration = snappedf(b.duration * target / total, 0.1)
		b.second = snappedf(at, 0.1)
		at += b.duration
	duration = snappedf(at, 0.1)


const BASE_SECONDS: Dictionary = {
	"begruessung": 5.5, "vorgeschichte": 5.5, "hintergrund": 5.5, "gank_hilfe": 4.2, "map_start": 5.0, "map_analyse": 5.0, "draft": 4.5,
	"first_blood": 5.0, "kill_lane": 3.8, "gank": 4.0, "laning_ende": 4.5, "laning_analyse": 5.0,
	"scharmuetzel": 3.5, "waechter": 4.0, "drache": 4.0, "turm": 3.8, "ruhe": 5.0, "ruhe_laning": 4.5,
	"aufbau": 4.0, "fight_erster": 3.0, "fight_kill": 2.4, "fight_gegenkill": 2.7, "doppelter_tod": 3.0,
	"multikill": 3.2, "ace": 3.5, "fight_kurz": 4.5, "titan": 4.2, "drachenmutter": 4.5, "fight_turm": 3.8,
	"tuerme_fallen": 4.0, "fight_analyse": 4.5, "comeback": 4.8, "throw": 5.0, "fuehrungswechsel": 4.0,
	"endsturm": 4.0, "base": 6.0, "fazit": 5.0, "zwischenstand": 4.0, "serie_ende": 5.5,
}


## Highlights: ganze Abschnitte nach Rang, bis HIGHLIGHT_MIN erreicht ist, höchstens HIGHLIGHT_MAX.
func _choose_highlights() -> void:
	var lengths: Dictionary = {}
	for b: Beat in beats:
		if _ranks.has(b.segment):
			lengths[b.segment] = float(lengths.get(b.segment, 0.0)) + b.duration
	var order: Array = lengths.keys()
	order = RiftSim.stable_sort(order, func(x: int, y: int) -> bool: return _ranks[x] > _ranks[y])
	var chosen: Dictionary = {}
	for s: int in order:
		if highlight_duration + lengths[s] > HIGHLIGHT_MAX:
			continue
		# Ab der Mindestdauer nur noch echte Höhepunkte (ab Fights mit 4 Kills)
		if highlight_duration >= HIGHLIGHT_MIN and _ranks[s] < 30:
			continue
		chosen[s] = true
		highlight_duration += lengths[s]
	highlight_duration = snappedf(highlight_duration, 0.1)
	for b: Beat in beats:
		b.highlight = chosen.has(b.segment)


# --- Werte für die Texte ------------------------------------------------------

func _vars(b: Beat, minute: int, side: String, events: Array[int], extra: Dictionary) -> Dictionary:
	var leader: String = "A" if b.gold_diff >= 0 else "B"
	var wa: int = int(_ctx.get("wins_a", 0))
	var wb: int = int(_ctx.get("wins_b", 0))
	var v: Dictionary = {
		"team_a": _name("A"), "team_b": _name("B"), "bestof": _ctx.get("bestof", 1), "map": _ctx.get("map", 1),
		"serie": "%d:%d" % [maxi(wa, wb), mini(wa, wb)], "minute": minute, "vorsprung": absi(b.gold_diff),
		"stand": "%d:%d" % [b.kills["A"], b.kills["B"]], "fuehrer": _name(leader), "verfolger": _name(_other(leader)),
		"kills": int(b.kills["A"]) + int(b.kills["B"]), "playoffs": _ctx.get("playoffs", false),
		"international": _ctx.get("international", false),
		"druck": bool(_ctx.get("playoffs", false)) or (wa == wb and wa > 0 and wa == ceili(int(_ctx.get("bestof", 1)) / 2.0) - 1),
	}
	if not side.is_empty():
		v["team"] = _name(side)
		v["gegner"] = _name(_other(side))
		v["tuerme"] = b.towers[side]
		v["drachen"] = b.drakes[side]
	if events.size() == 1:
		var e: MatchEvent = _game.events[events[0]]
		v["ort"] = Commentary.area_text(e.area)
		if e.kind == MatchEvent.Kind.KILL:
			v["killer"] = _game.name_by_role(e.side, e.killer)
			v["opfer"] = _game.name_by_role(_other(e.side), e.victim)
			v["killer_kills"] = b.kda[e.side][e.killer][0]
			v["opfer_tode"] = b.kda[_other(e.side)][e.victim][1]
			v.merge(_person(_game.ratings[e.side][e.killer]))
	v.merge(extra, true)
	return v


## Rookie und Traits der Hauptperson einer Zeile, für Bedingungen wie "trait:Carry".
static func _person(rating: MatchResult.PlayerRating) -> Dictionary:
	var v: Dictionary = {}
	if rating.player != null:
		v["rookie"] = rating.player.age <= ROOKIE_AGE
		for trait_name: String in rating.player.traits:
			v["trait:" + trait_name] = true
	return v


## Art der Leistung des MVP: "fehlerfrei" (kein Tod), "killer" (viele Kills), "teamplayer"
## (viel mehr Assists als Kills), sonst "rundum".
static func _mvp_kind(rating: MatchResult.PlayerRating) -> String:
	if rating.deaths == 0:
		return "fehlerfrei"
	if rating.assists >= 8 and rating.assists >= rating.kills * 3:
		return "teamplayer"
	if rating.kills >= 6:
		return "killer"
	return "rundum"


func _diff_before(list: Array) -> int:
	return _game.events[int(list[0]) - 1].gold_diff


func _name(side: String) -> String:
	return _game.team_a.name if side == "A" else _game.team_b.name


static func _other(side: String) -> String:
	return "B" if side == "A" else "A"


# --- Ausgabe als Text ----------------------------------------------------------

## Die Übertragung als Text (Zwischenergebnis M1): Sekunde der Show, Spieluhr, Sprecher, Zeile.
func to_text() -> String:
	var out: PackedStringArray = ["| Show | Uhr | | Wer | Kommentar | Kills | Türme | Gold |", "| --- | --- | --- | --- | --- | --- | --- | --- |"]
	for b: Beat in beats:
		var lead: String = "gleich"
		if absi(b.gold_diff) >= 50:
			lead = "%s +%.1fk" % [_game.team_a.short if b.gold_diff > 0 else _game.team_b.short, absi(b.gold_diff) / 1000.0]
		out.append("| %s | %s | %s | %s | %s | %d:%d | %d:%d | %s |" % [b.second_text(), b.clock_text(), "★" if b.highlight else "",
				"**K**" if b.speaker == "Kommentator" else "*E*", b.text, b.kills["A"], b.kills["B"],
				b.towers["A"], b.towers["B"], lead.replace(".", ",")])
	return "\n".join(out)
