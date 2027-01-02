class_name MatchEvent
extends RefCounted
## Ein Ereignis eines Spiels mit festen Feldern (PLAN_MATCH 3.1, Schritt M0). Die Simulation
## schreibt nur mit, was sie ohnehin auswürfelt; Anzeigenamen kommen aus begriffe.csv (Terms)
## und map_areas.csv. Spieler stehen als Rolle (Index in RiftSim.ROLES).
##
## Zusammengehörige Ereignisse (Kills und Abschluss eines Teamfights, Scharmützel und
## Objective) tragen dieselbe Nummer in group, der Abschluss steht zuletzt.

enum Kind {DRAFT, PLAN, KILL, PHASE, OBJECTIVE, TEAMFIGHT, END}

## Kennungen in fester Reihenfolge (Spielstände speichern den Index): nur hinten anhängen.
const OBJECTIVES: Array[String] = ["tower", "drake", "drake_mother", "titan", "guardian", "base"]
const AREAS: Array[String] = ["top_blue", "top_mid", "top_red", "mid_blue", "mid_mid", "mid_red",
	"bot_blue", "bot_mid", "bot_red", "jungle_blue_top", "jungle_blue_bot", "jungle_red_top",
	"jungle_red_bot", "river_top", "river_bot", "titan_pit", "drake_pit", "base_blue", "base_red"]

## Stellen rund um Gruben und Türme, an denen die Kills eines Fights fallen.
const NEAR: Dictionary = {
	"titan_pit": ["titan_pit", "titan_pit", "river_top", "jungle_red_top", "jungle_blue_top"],
	"drake_pit": ["drake_pit", "drake_pit", "river_bot", "jungle_blue_bot", "jungle_red_bot"],
	"top_blue": ["top_blue", "top_blue", "jungle_blue_top"], "top_red": ["top_red", "top_red", "jungle_red_top"],
	"mid_blue": ["mid_blue", "mid_blue", "jungle_blue_top", "jungle_blue_bot"],
	"mid_red": ["mid_red", "mid_red", "jungle_red_top", "jungle_red_bot"],
	"bot_blue": ["bot_blue", "bot_blue", "jungle_blue_bot"], "bot_red": ["bot_red", "bot_red", "jungle_red_bot"],
}

## Marken (Bits in marks).
const FIRST_BLOOD: int = 1
const GANK: int = 2
const THROW: int = 4
const COMEBACK: int = 8
const LEAD_CHANGE: int = 16

## Ziffern des Codes im Spielstand (Wert 0 bis 61 je Zeichen).
const DIGITS: String = "0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"
## Farm aller fünf Rollen eines Teams pro Minute (Summe aus MatchSim.FARM).
const FARM_PER_MINUTE: int = 1520
## Gold je Kill (wie "kill" in RiftSim.DEFAULTS).
const KILL_GOLD: int = 400

static var _digit_values: Dictionary = {}

var kind: Kind = Kind.DRAFT
var minute: int = 0
## "A", "B" oder "" (betrifft beide).
var side: String = ""
## Rollen-Index, −1 = keiner. Der Killer gehört zu side, das Opfer zur anderen Seite.
var killer: int = -1
var victim: int = -1
## Assists als Bits (Rolle i = 1 << i).
var assists: int = 0
## Kennung aus OBJECTIVES oder "".
var objective: String = ""
## Kartenbereich aus AREAS oder "".
var area: String = ""
## Golddifferenz A − B nach dem Ereignis.
var gold_diff: int = 0
## Gold von Team A nach dem Ereignis.
var gold_a: int = 0
## Nummer des Teamfights oder Scharmützels, 0 = keins.
var group: int = 0
var marks: int = 0
## Rückstand in Gold, aus dem ein Comeback-Fight gewonnen wurde, sonst 0.
var deficit: int = 0


## Gold von Team B (wegen Rundung bis auf wenige Gold genau).
func gold_b() -> int:
	return gold_a - gold_diff


func has_mark(mark: int) -> bool:
	return marks & mark != 0


func assist_roles() -> Array[int]:
	var result: Array[int] = []
	for i: int in 5:
		if assists & (1 << i):
			result.append(i)
	return result


## Alle Felder als Zahlen (zum Vergleichen in Prüfungen).
func numbers() -> Array[int]:
	return [minute, kind, 1 if side == "A" else (2 if side == "B" else 0), killer, victim, assists,
			OBJECTIVES.find(objective), AREAS.find(area), gold_diff, gold_a, group, marks, deficit]


# --- Ableiten ---------------------------------------------------------------

## Ergänzt, was aus den übrigen Feldern folgt: Nummer des Fights, Gold und Ort der Kills in
## Fights, Marken First Blood, Gank und Führungswechsel, Rückstand bei Comebacks. So schreibt
## die Simulation nur das Nötigste mit, und der Spielstand bleibt klein.
static func complete(events: Array[MatchEvent], game_seed: int) -> void:
	var laning: bool = true
	var had_kill: bool = false
	var current: int = 1
	var diff_before_group: int = 0
	var last_sign: int = 0
	var prev: MatchEvent = null
	var close_area: Array[String] = _closing_areas(events)
	for i: int in events.size():
		var e: MatchEvent = events[i]
		if e.kind == Kind.KILL:
			if not had_kill:
				had_kill = true
				e.marks |= FIRST_BLOOD
			if laning:
				if e.killer == 1:
					e.marks |= GANK
			else:
				e.group = current
				e.gold_diff = prev.gold_diff + (KILL_GOLD if e.side == "A" else -KILL_GOLD)
				e.gold_a = prev.gold_a + FARM_PER_MINUTE * (e.minute - prev.minute) + (KILL_GOLD if e.side == "A" else 0)
				if e.area.is_empty():
					var places: Array = NEAR[close_area[i]]
					e.area = places[derive(game_seed, i, places.size())]
		elif e.kind == Kind.OBJECTIVE or e.kind == Kind.TEAMFIGHT:
			e.group = current
			current += 1
			if e.has_mark(COMEBACK):
				e.deficit = absi(diff_before_group)
			diff_before_group = e.gold_diff
		elif e.kind == Kind.PHASE:
			laning = false
			diff_before_group = e.gold_diff
		var new_sign: int = signi(e.gold_diff)
		if new_sign != 0:
			if last_sign != 0 and new_sign != last_sign:
				e.marks |= LEAD_CHANGE
			last_sign = new_sign
		prev = e


## Ort des Abschlusses (Objective oder Teamfight), zu dem jedes Ereignis gehört.
static func _closing_areas(events: Array[MatchEvent]) -> Array[String]:
	var result: Array[String] = []
	result.resize(events.size())
	var area_now: String = ""
	for i: int in range(events.size() - 1, -1, -1):
		if events[i].kind == Kind.OBJECTIVE or events[i].kind == Kind.TEAMFIGHT:
			area_now = events[i].area
		result[i] = area_now
	return result


## Zahl 0 bis n − 1, fest je Spiel und Stelle, ohne den Zufall der Simulation anzufassen.
static func derive(game_seed: int, place: int, n: int) -> int:
	var h: int = (game_seed * 31 + place * 2654435761 + 40503) & 0xFFFFFFFF
	h ^= h >> 15
	h = (h * 739982445) & 0xFFFFFFFF
	h ^= h >> 12
	return h % n


# --- Code im Spielstand -----------------------------------------------------

## Alle Ereignisse eines Spiels als kurzer Text, ein Wort je Ereignis: Art, Seite, Minuten
## seit dem vorigen, bei Kills Killer, Opfer und Assists, dann Ort, Objective und Marken
## (Throw, Comeback), je ein Zeichen aus DIGITS. Danach, außer bei Kills in Fights, die
## Änderung der Golddifferenz und mit "/" die Abweichung beim Gold von Team A.
static func encode(events: Array[MatchEvent]) -> String:
	var words: PackedStringArray = []
	var minute_before: int = 0
	var diff_before: int = 0
	var gold_before: int = 0
	var laning: bool = true
	for e: MatchEvent in events:
		var w: String = DIGITS[e.kind] + DIGITS[1 if e.side == "A" else (2 if e.side == "B" else 0)] \
				+ DIGITS[e.minute - minute_before]
		if e.kind == Kind.KILL:
			w += DIGITS[e.killer] + DIGITS[e.victim] + DIGITS[e.assists] + DIGITS[AREAS.find(e.area) + 1]
		elif e.kind >= Kind.OBJECTIVE:
			w += DIGITS[AREAS.find(e.area) + 1] + DIGITS[OBJECTIVES.find(e.objective) + 1] + DIGITS[e.marks & (THROW | COMEBACK)]
		if e.kind != Kind.KILL or laning:
			var change: int = e.gold_diff - diff_before
			var rest: int = e.gold_a - gold_before - FARM_PER_MINUTE * (e.minute - minute_before) - maxi(0, change)
			w += str(change) if rest == 0 else "%d/%d" % [change, rest]
		if e.kind == Kind.PHASE:
			laning = false
		minute_before = e.minute
		diff_before = e.gold_diff
		gold_before = e.gold_a
		words.append(w)
	return " ".join(words)


## Liest encode(). Leere Liste, wenn der Code ungültig ist.
static func decode(code: String, game_seed: int) -> Array[MatchEvent]:
	if _digit_values.is_empty():
		for i: int in DIGITS.length():
			_digit_values[DIGITS[i]] = i
	var result: Array[MatchEvent] = []
	var none: Array[MatchEvent] = []
	var minute_before: int = 0
	var diff_before: int = 0
	var gold_before: int = 0
	var laning: bool = true
	for w: String in code.split(" ", false):
		if w.length() < 3:
			return none
		var v: Array[int] = []
		var head: int = 7 if w[0] == str(Kind.KILL) else (6 if w.unicode_at(0) - 48 >= Kind.OBJECTIVE else 3)
		if w.length() < head:
			return none
		for i: int in head:
			v.append(int(_digit_values.get(w[i], -1)))
		if v.min() < 0 or v[0] > Kind.END or v[1] > 2:
			return none
		var e := MatchEvent.new()
		e.kind = v[0] as Kind
		e.side = ["", "A", "B"][v[1]]
		e.minute = minute_before + v[2]
		var place: int = 0
		if e.kind == Kind.KILL:
			if v[3] > 4 or v[4] > 4 or e.side.is_empty():
				return none
			e.killer = v[3]
			e.victim = v[4]
			e.assists = v[5]
			place = v[6]
		elif e.kind >= Kind.OBJECTIVE:
			place = v[3]
			if v[4] > OBJECTIVES.size() or v[4] < 1:
				return none
			e.objective = OBJECTIVES[v[4] - 1]
			e.marks = v[5]
		if place > AREAS.size():
			return none
		e.area = AREAS[place - 1] if place > 0 else ""
		if e.kind != Kind.KILL or laning:
			var change: int = int(w.substr(head).get_slice("/", 0))
			e.gold_diff = diff_before + change
			e.gold_a = gold_before + FARM_PER_MINUTE * v[2] + maxi(0, change) + (int(w.get_slice("/", 1)) if w.contains("/") else 0)
		else:
			# wie in complete(); hier nötig, weil das nächste Ereignis darauf aufbaut
			e.gold_diff = diff_before + (KILL_GOLD if e.side == "A" else -KILL_GOLD)
			e.gold_a = gold_before + FARM_PER_MINUTE * v[2] + (KILL_GOLD if e.side == "A" else 0)
		if e.kind == Kind.PHASE:
			laning = false
		minute_before = e.minute
		diff_before = e.gold_diff
		gold_before = e.gold_a
		result.append(e)
	if result.is_empty() or result[-1].kind != Kind.END:
		return none
	complete(result, game_seed)
	return result
