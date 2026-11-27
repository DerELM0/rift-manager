class_name SwissStage
extends TournamentStage
## Swiss-Stufe: Teams mit gleicher Bilanz spielen gegeneinander, bis jedes Team
## genug Siege (weiter) oder Niederlagen (raus) hat. Reine Logik.
##
## Konfiguration:
##   "wins": int              Siege bis weiter (Standard 3)
##   "losses": int            Niederlagen bis raus (Standard 3)
##   "best_of": int           Spiele pro Serie (Standard 1)
##   "best_of_decider": int   Serien, in denen es um Weiterkommen oder Ausscheiden
##                            geht (ein Team bei wins-1 Siegen oder losses-1
##                            Niederlagen); Standard wie best_of
##   "avoid_same_region": bool  keine Duelle derselben Region, solange es anders geht
##
## Paarung je Runde: Teams nach Bilanz (Siege absteigend, Niederlagen aufsteigend,
## dann Setzplatz). In jeder Bilanzgruppe spielt die obere gegen die untere Hälfte
## (1 gegen n/2+1 …). Keine doppelten Paarungen. Geht es nicht anders, wird
## schrittweise gelockert: erst die Regionsregel, dann Paarungen über Bilanzgruppen
## hinweg, ganz zuletzt Wiederholungen.
##
## Ausscheiden: Serien, in denen ein Team bei losses-1 Niederlagen steht.

## Alle Paarungen in Spielreihenfolge.
var matches: Array[TournamentMatch] = []
## Kürzel -> [Siege, Niederlagen].
var records: Dictionary = {}
## Weitergekommen bzw. ausgeschieden, in der Reihenfolge (Runde, dann Setzplatz).
var qualified: Array[String] = []
var eliminated: Array[String] = []
## Kürzel -> Runde des Ausscheidens.
var out_step: Dictionary = {}

var _wins_needed: int = 3
var _losses_needed: int = 3


func setup(_tournament: Tournament, _index: int) -> void:
	_read_config()
	for short: String in seeds:
		records[short] = [0, 0]


func _read_config() -> void:
	_wins_needed = int(config.get("wins", 3))
	_losses_needed = int(config.get("losses", 3))


func play_step(tournament: Tournament) -> bool:
	_read_config()
	var active: Array[String] = _active_sorted()
	if active.size() < 2:
		return false
	steps_played += 1
	var pairs: Array = _pair(active, tournament)
	var best_of: int = int(config.get("best_of", 1))
	var best_of_decider: int = int(config.get("best_of_decider", best_of))
	var played_round: Array[TournamentMatch] = []
	for pair: Array in pairs:
		var a: String = pair[0]
		var b: String = pair[1]
		var rec_a: Array = records[a]
		var rec_b: Array = records[b]
		var decider: bool = int(rec_a[0]) == _wins_needed - 1 or int(rec_a[1]) == _losses_needed - 1 \
				or int(rec_b[0]) == _wins_needed - 1 or int(rec_b[1]) == _losses_needed - 1
		var m := TournamentMatch.new()
		m.id = matches.size()
		m.bracket = "swiss"
		m.round_number = steps_played
		m.label = "Runde %d · %d-%d" % [steps_played, int(rec_a[0]), int(rec_a[1])]
		m.team_a = a
		m.team_b = b
		m.best_of = best_of_decider if decider else best_of
		m.elimination = int(rec_a[1]) == _losses_needed - 1 or int(rec_b[1]) == _losses_needed - 1
		matches.append(m)
		_play_match(tournament, m)
		played_round.append(m)
	# Bilanzen erst nach der ganzen Runde fortschreiben
	var new_in: Array[String] = []
	var new_out: Array[String] = []
	for m: TournamentMatch in played_round:
		var rw: Array = records[m.winner]
		var rl: Array = records[m.loser]
		rw[0] = int(rw[0]) + 1
		rl[1] = int(rl[1]) + 1
		if int(rw[0]) >= _wins_needed:
			new_in.append(m.winner)
		if int(rl[1]) >= _losses_needed:
			new_out.append(m.loser)
	# Ungerade Teamzahl: das letzte Team der Sortierung hat spielfrei und bekommt einen Sieg
	if active.size() % 2 == 1:
		var free: String = active[active.size() - 1]
		var rf: Array = records[free]
		rf[0] = int(rf[0]) + 1
		if int(rf[0]) >= _wins_needed:
			new_in.append(free)
	qualified.append_array(_by_seed(new_in))
	for short: String in _by_seed(new_out):
		eliminated.append(short)
		out_step[short] = steps_played
	return true


func is_done() -> bool:
	return _active_sorted().size() < 2


func remaining_steps() -> int:
	if is_done():
		return 0
	_read_config()
	return maxi(1, _wins_needed + _losses_needed - 1 - steps_played)


func advancing() -> Array[String]:
	var result: Array[String] = []
	if is_done():
		result.assign(qualified)
		# Bleibt ein Einzelner übrig (ungerade Zahl), zählt er als weitergekommen.
		for short: String in _active_sorted():
			result.append(short)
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


## Bilanz eines Teams als Text, z. B. "3-1".
func record_text(short: String) -> String:
	var rec: Array = records.get(short, [0, 0])
	return "%d-%d" % [int(rec[0]), int(rec[1])]


# --- Paarung ----------------------------------------------------------------

## Teams, die noch spielen, sortiert nach Bilanz und Setzplatz.
func _active_sorted() -> Array[String]:
	var active: Array[String] = []
	for short: String in seeds:
		if not qualified.has(short) and not eliminated.has(short):
			active.append(short)
	var sorted: Array = RiftSim.stable_sort(active, func(x: String, y: String) -> bool:
		var rx: Array = records[x]
		var ry: Array = records[y]
		if int(rx[0]) != int(ry[0]):
			return int(rx[0]) > int(ry[0])
		if int(rx[1]) != int(ry[1]):
			return int(rx[1]) < int(ry[1])
		return seeds.find(x) < seeds.find(y))
	var result: Array[String] = []
	result.assign(sorted)
	return result


func _by_seed(teams: Array[String]) -> Array[String]:
	var sorted: Array = RiftSim.stable_sort(teams, func(x: String, y: String) -> bool:
		return seeds.find(x) < seeds.find(y))
	var result: Array[String] = []
	result.assign(sorted)
	return result


## Paarungen für eine Runde. Stufen: 0 = gleiche Bilanz, keine Wiederholung,
## Regionsregel; 1 = ohne Regionsregel; 2 = auch über Bilanzgruppen, mit
## Regionsregel; 3 = über Bilanzgruppen ohne Regionsregel; 4 = alles erlaubt.
func _pair(active: Array[String], tournament: Tournament) -> Array:
	var teams: Array[String] = active.duplicate()
	if teams.size() % 2 == 1:
		teams.remove_at(teams.size() - 1)  # spielfrei (siehe play_step)
	var played: Dictionary = {}
	for m: TournamentMatch in matches:
		played[_key(m.team_a, m.team_b)] = true
	var avoid_region: bool = bool(config.get("avoid_same_region", false))
	for level: int in 5:
		if not avoid_region and (level == 0 or level == 2):
			continue
		var result: Array = []
		if _search(teams, level, played, tournament, result):
			return result
	return []  # nicht erreichbar: Stufe 4 findet immer eine Paarung


func _search(teams: Array[String], level: int, played: Dictionary, tournament: Tournament,
		result: Array) -> bool:
	if teams.is_empty():
		return true
	var first: String = teams[0]
	for partner: String in _candidates(teams, level):
		if level < 4 and played.has(_key(first, partner)):
			continue
		if (level == 0 or level == 2) and tournament.region_of(first) == tournament.region_of(partner):
			continue
		var rest: Array[String] = teams.duplicate()
		rest.erase(first)
		rest.erase(partner)
		result.append([first, partner])
		if _search(rest, level, played, tournament, result):
			return true
		result.pop_back()
	return false


## Mögliche Gegner für teams[0], bevorzugte zuerst: in der eigenen Bilanzgruppe das
## Team eine halbe Gruppe tiefer (1 gegen n/2+1), dann die übrigen nach Abstand zu
## dieser Stelle; ab Stufe 2 danach die anderen Gruppen nach Bilanz-Nähe.
func _candidates(teams: Array[String], level: int) -> Array[String]:
	var first: String = teams[0]
	var rec: Array = records[first]
	var group: Array[String] = []
	var others: Array[String] = []
	for i: int in range(1, teams.size()):
		var r: Array = records[teams[i]]
		if int(r[0]) == int(rec[0]) and int(r[1]) == int(rec[1]):
			group.append(teams[i])
		else:
			others.append(teams[i])
	# Gruppe inklusive first hat group.size() + 1 Teams; Ziel ist die halbe Gruppe tiefer
	var target: int = (group.size() + 1) / 2 - 1
	var indices: Array = range(group.size())
	var sorted: Array = RiftSim.stable_sort(indices, func(x: int, y: int) -> bool:
		return absi(x - target) < absi(y - target))
	var result: Array[String] = []
	for i: int in sorted:
		result.append(group[i])
	if level >= 2:
		result.append_array(others)  # schon nach Bilanz sortiert
	return result


static func _key(a: String, b: String) -> String:
	return a + "|" + b if a < b else b + "|" + a
