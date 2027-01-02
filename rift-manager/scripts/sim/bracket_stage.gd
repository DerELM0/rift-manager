class_name BracketStage
extends TournamentStage
## Turnierbaum: Single Elimination ("single_elim") oder Double Elimination
## ("double_elim"). Reine Logik.
##
## Konfiguration:
##   "best_of": int        Spiele pro Serie (Standard 1)
##   "best_of_final": int  Finale bzw. Grand Final (Standard wie best_of)
##   "best_of_early": int, "early_rounds": int  Upper- und Lower-Runden bis early_rounds
##                         im Bo best_of_early (z. B. EPL Versus: Runde 1–2 Bo3)
##   "advance": int        nur Double Elimination: 1 = mit Grand Final, ein Sieger;
##                         2 = Gruppenmodus ohne Grand Final: Sieger des Upper-Finales
##                         und Sieger des Lower-Finales kommen weiter
##
## Setzliste: Standard-Bracket (1 gegen letzten, 2 gegen vorletzten …, so verteilt,
## dass 1 und 2 sich erst im Finale treffen). Fehlende Plätze bis zur nächsten
## Zweierpotenz sind Freilose für die Besten.
##
## Double Elimination: Wer im Upper Bracket verliert, fällt ins Lower Bracket. Lower
## Runde 1: Verlierer der Upper Runde 1. Danach abwechselnd eine Runde mit den
## Verlierern der nächsten Upper-Runde (über Kreuz, gegen frühe Wiederholungen) und
## eine Runde unter den Lower-Siegern. Grand Final ohne Bracket-Reset (Annahme).
##
## Ausscheiden (Verlierer fliegt raus, also Druck und Playoffs): alle K.-o.-Serien,
## alle Lower-Serien, Grand Final. Upper-Serien nicht.

## Alle Paarungen, Index = TournamentMatch.id.
var matches: Array[TournamentMatch] = []
## Paarungen, deren Sieger weiterkommen (in Setzreihenfolge).
var advance_from: Array[int] = []
## Kürzel -> Schritt, in dem das Team ausgeschieden ist.
var out_step: Dictionary = {}


## Setzplätze (ab 1) in Bracket-Reihenfolge, z. B. 8: [1, 8, 4, 5, 2, 7, 3, 6].
## Paarungen der ersten Runde: [0] gegen [1], [2] gegen [3] usw.
static func bracket_order(size: int) -> Array[int]:
	var order: Array[int] = [1]
	while order.size() < size:
		var next: Array[int] = []
		var total: int = order.size() * 2 + 1
		for x: int in order:
			next.append(x)
			next.append(total - x)
		order = next
	return order


func setup(_tournament: Tournament, _index: int) -> void:
	var rounds: int = rounds_for(seeds.size())
	var size: int = 1 << rounds
	var best_of: int = int(config.get("best_of", 1))
	var best_of_final: int = int(config.get("best_of_final", best_of))
	var double: bool = str(config.get("type", "")) == "double_elim"
	var advance: int = int(config.get("advance", 1)) if double else 1

	# Upper Bracket (bei Single Elimination der ganze Baum)
	var order: Array[int] = bracket_order(size)
	var upper: Array = []  # je Runde die ids
	for r: int in range(1, rounds + 1):
		var ids: Array[int] = []
		var count: int = size >> r
		for i: int in count:
			var src_a: Dictionary
			var src_b: Dictionary
			if r == 1:
				src_a = {"kind": "seed", "ref": order[2 * i] - 1}
				src_b = {"kind": "seed", "ref": order[2 * i + 1] - 1}
			else:
				src_a = {"kind": "winner", "ref": upper[r - 2][2 * i]}
				src_b = {"kind": "winner", "ref": upper[r - 2][2 * i + 1]}
			var last: bool = r == rounds
			var label: String
			var bo: int = _early_bo(r, best_of)  # im Double Elimination bekommt nur das Grand Final best_of_final
			if double:
				label = "Upper-Finale" if last else "Upper Runde %d" % r
			else:
				label = _ko_round_name(size >> (r - 1), r)
				if last:
					bo = best_of_final
			ids.append(_add("upper" if double else "ko", r, label, src_a, src_b, bo, not double))
		upper.append(ids)

	if not double:
		advance_from = [upper[rounds - 1][0]]
		_resolve()
		return

	# Lower Bracket
	var lower_round: int = 0
	var prev: Array[int] = []
	if rounds >= 2:
		lower_round += 1
		var first: Array[int] = []
		var losers_r1: Array = upper[0]
		for i: int in losers_r1.size() / 2:
			first.append(_add("lower", lower_round, "", {"kind": "loser", "ref": losers_r1[2 * i]},
					{"kind": "loser", "ref": losers_r1[2 * i + 1]}, _early_bo(lower_round, best_of), true))
		prev = first
		for k: int in range(2, rounds + 1):
			# Verlierer der Upper-Runde k steigen ein (über Kreuz)
			lower_round += 1
			var drop: Array[int] = []
			var upper_k: Array = upper[k - 1]
			var count: int = upper_k.size()
			for i: int in count:
				drop.append(_add("lower", lower_round, "", {"kind": "winner", "ref": prev[i]},
						{"kind": "loser", "ref": upper_k[count - 1 - i]}, _early_bo(lower_round, best_of), true))
			prev = drop
			if k < rounds:
				lower_round += 1
				var inner: Array[int] = []
				for i: int in prev.size() / 2:
					inner.append(_add("lower", lower_round, "", {"kind": "winner", "ref": prev[2 * i]},
							{"kind": "winner", "ref": prev[2 * i + 1]}, _early_bo(lower_round, best_of), true))
				prev = inner
	for m: TournamentMatch in matches:
		if m.bracket == "lower":
			m.label = "Lower-Finale" if m.round_number == lower_round else "Lower Runde %d" % m.round_number
	var upper_final: int = upper[rounds - 1][0]
	var lower_final: int = prev[0] if not prev.is_empty() else -1
	if advance == 2 or lower_final < 0:
		advance_from = [upper_final]
		if lower_final >= 0:
			advance_from.append(lower_final)
		_resolve()
		return
	var grand_final: int = _add("final", 1, "Grand Final", {"kind": "winner", "ref": upper_final},
			{"kind": "winner", "ref": lower_final}, best_of_final, true)
	advance_from = [grand_final]
	_resolve()


## Bo einer Runde: best_of_early bis early_rounds, sonst best_of.
func _early_bo(round_number: int, best_of: int) -> int:
	if config.has("best_of_early") and round_number <= int(config.get("early_rounds", 0)):
		return int(config["best_of_early"])
	return best_of


func _add(bracket: String, round_number: int, label: String, src_a: Dictionary, src_b: Dictionary,
		best_of: int, elimination: bool) -> int:
	var m := TournamentMatch.new()
	m.id = matches.size()
	m.bracket = bracket
	m.round_number = round_number
	m.label = label
	m.src_a = src_a
	m.src_b = src_b
	m.best_of = best_of
	m.elimination = elimination
	matches.append(m)
	return m.id


static func _ko_round_name(teams_in_round: int, round_number: int) -> String:
	match teams_in_round:
		2:
			return "Finale"
		4:
			return "Halbfinale"
		8:
			return "Viertelfinale"
		16:
			return "Achtelfinale"
	return "Runde %d" % round_number


## Trägt Teams aus fertigen Quellen ein und erledigt Freilose.
func _resolve() -> void:
	var changed: bool = true
	while changed:
		changed = false
		for m: TournamentMatch in matches:
			if m.team_a.is_empty():
				m.team_a = _source_team(m.src_a)
				changed = changed or not m.team_a.is_empty()
			if m.team_b.is_empty():
				m.team_b = _source_team(m.src_b)
				changed = changed or not m.team_b.is_empty()
			if not m.is_decided() and not m.team_a.is_empty() and not m.team_b.is_empty() and m.is_bye():
				m.winner = m.team_b if m.team_a == TournamentMatch.BYE else m.team_a
				m.loser = TournamentMatch.BYE
				changed = true


func _source_team(src: Dictionary) -> String:
	var ref: int = int(src.get("ref", -1))
	match str(src.get("kind", "")):
		"seed":
			return seeds[ref] if ref >= 0 and ref < seeds.size() else TournamentMatch.BYE
		"winner":
			return matches[ref].winner
		"loser":
			return matches[ref].loser
	return ""


func play_step(tournament: Tournament) -> bool:
	if open_step < 0:
		_resolve()  # im angehaltenen Schritt nicht: neue Paarungen erst im nächsten Schritt
	var ready: Array[TournamentMatch] = []
	for m: TournamentMatch in matches:
		if m.is_ready():
			ready.append(m)
	if ready.is_empty():
		return false
	if open_step < 0:
		steps_played += 1
		open_step = 0
	for m: TournamentMatch in ready:
		if _pause_before(tournament, m):
			return false
		_play_match(tournament, m)
		if m.elimination:
			out_step[m.loser] = steps_played
	open_step = -1
	_resolve()
	return true


func is_done() -> bool:
	for m: TournamentMatch in matches:
		if not m.is_decided():
			return false
	return true


## Längste Kette offener Paarungen (jede Stufe der Kette ist ein Schritt).
func remaining_steps() -> int:
	var depth: Dictionary = {}
	var longest: int = 0
	for m: TournamentMatch in matches:  # Quellen haben immer kleinere ids
		if m.is_decided():
			depth[m.id] = 0
			continue
		var d: int = 1
		for src: Dictionary in [m.src_a, m.src_b]:
			if str(src.get("kind", "")) != "seed":
				d = maxi(d, 1 + int(depth.get(int(src["ref"]), 0)))
		depth[m.id] = d
		longest = maxi(longest, d)
	return longest


func advancing() -> Array[String]:
	var result: Array[String] = []
	if not is_done():
		return result
	for id: int in advance_from:
		var w: String = matches[id].winner
		if w != TournamentMatch.BYE:
			result.append(w)
	return result


func placements() -> Array[String]:
	var result: Array[String] = advancing()
	var rest: Array[String] = []
	for short: String in seeds:
		if not result.has(short):
			rest.append(short)
	result.append_array(_sort_by_elimination(rest, out_step))
	return result


func all_matches() -> Array[TournamentMatch]:
	return matches.duplicate()
