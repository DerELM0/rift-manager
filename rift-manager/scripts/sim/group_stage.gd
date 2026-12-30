class_name GroupStage
extends TournamentStage
## Gruppenphase: Die Teams werden in Gruppen gelost, jede Gruppe spielt einen
## eigenen Baustein (z. B. Double Elimination). Reine Logik.
##
## Konfiguration:
##   "groups": int             Anzahl Gruppen
##   "separate_regions": bool  Teams derselben Region möglichst in verschiedene Gruppen
##   "group": Dictionary       Baustein jeder Gruppe (z. B. {"type": "double_elim", ...})
##
## Auslosung (reproduzierbar mit dem Zufall der Stufe): Lostöpfe in Setzreihenfolge
## (Topf 1 = die besten so viele Teams, wie es Gruppen gibt). Jede Gruppe bekommt aus
## jedem Topf ein Team. Je Topf wird unter allen Zuteilungen eine mit möglichst
## wenig Teams derselben Region in einer Gruppe zufällig gewählt. Innerhalb einer
## Gruppe gilt die Topf-Reihenfolge als Setzliste.
##
## Weiter kommen zuerst alle Gruppenersten (A, B, …), dann alle Zweiten usw.

## Die Gruppen, je ein Baustein mit Namen "Gruppe A", "Gruppe B" …
var groups: Array[TournamentStage] = []


func setup(tournament: Tournament, index: int) -> void:
	var count: int = maxi(1, int(config.get("groups", 1)))
	var rng: RiftSim.Rng = RiftSim.make_rng(tournament.stage_seed(index))
	var assignment: Array = draw(seeds, count, bool(config.get("separate_regions", false)), tournament, rng)
	var group_config: Dictionary = config.get("group", {})
	for g: int in count:
		var group_seeds: Array[String] = []
		group_seeds.assign(assignment[g])
		var stage: TournamentStage = Tournament.make_stage(group_config, group_seeds, tournament, index * 10 + g + 1)
		stage.name = "Gruppe %s" % char(65 + g)
		groups.append(stage)


## Auslosung: Liste je Gruppe mit den Kürzeln in Setzreihenfolge.
static func draw(teams: Array[String], count: int, separate_regions: bool, tournament: Tournament,
		rng: RiftSim.Rng) -> Array:
	var result: Array = []
	for g: int in count:
		result.append([])
	for start: int in range(0, teams.size(), count):
		var pot: Array[String] = []
		for i: int in range(start, mini(start + count, teams.size())):
			pot.append(teams[i])
		var options: Array = []  # beste Zuteilungen: je Team im Topf der Gruppen-Index
		var best: int = -1
		for perm: Array in _assignments(pot.size(), count, result):
			var clashes: int = 0
			if separate_regions:
				for i: int in pot.size():
					for other: String in result[perm[i]]:
						if tournament.region_of(other) == tournament.region_of(pot[i]):
							clashes += 1
			if best < 0 or clashes < best:
				best = clashes
				options = [perm]
			elif clashes == best:
				options.append(perm)
		var chosen: Array = options[rng.int_range(0, options.size() - 1)]
		for i: int in pot.size():
			result[chosen[i]].append(pot[i])
	return result


## Alle Zuteilungen von k Teams auf verschiedene Gruppen (jede Gruppe höchstens ein
## Team dieses Topfs), Gruppen mit weniger Teams zuerst gefüllt. Reihenfolge fest:
## lexikografisch nach Gruppen-Index.
static func _assignments(k: int, count: int, current: Array) -> Array:
	var smallest: int = 1 << 30
	for g: int in count:
		smallest = mini(smallest, (current[g] as Array).size())
	var open: Array[int] = []
	for g: int in count:
		if (current[g] as Array).size() == smallest:
			open.append(g)
	if open.size() < k:  # mehr Teams als kleinste Gruppen: alle Gruppen erlauben
		open.clear()
		for g: int in count:
			open.append(g)
	var result: Array = []
	_permute(k, open, [], result)
	return result


static func _permute(k: int, open: Array[int], prefix: Array, result: Array) -> void:
	if prefix.size() == k:
		result.append(prefix.duplicate())
		return
	for g: int in open:
		if prefix.has(g):
			continue
		prefix.append(g)
		_permute(k, open, prefix, result)
		prefix.pop_back()


func play_step(tournament: Tournament) -> bool:
	# Angehalten (GM2): in der offenen Gruppe weiter, die Gruppen davor haben schon gespielt.
	var any: bool = open_step > 0
	for i: int in range(maxi(0, open_step), groups.size()):
		if groups[i].play_step(tournament):
			any = true
		if tournament.engine.is_waiting():
			open_step = i
			return false
	open_step = -1
	if any:
		steps_played += 1
	return any


func is_done() -> bool:
	for g: TournamentStage in groups:
		if not g.is_done():
			return false
	return true


func remaining_steps() -> int:
	var longest: int = 0
	for g: TournamentStage in groups:
		longest = maxi(longest, g.remaining_steps())
	return longest


func advancing() -> Array[String]:
	return _interleave(true)


func placements() -> Array[String]:
	return _interleave(false)


func all_matches() -> Array[TournamentMatch]:
	var result: Array[TournamentMatch] = []
	for g: TournamentStage in groups:
		result.append_array(g.all_matches())
	return result


## Gruppe eines Teams, oder null.
func group_of(short: String) -> TournamentStage:
	for g: TournamentStage in groups:
		if g.seeds.has(short):
			return g
	return null


## Platz 1 aller Gruppen, dann Platz 2 aller Gruppen usw.
func _interleave(only_advancing: bool) -> Array[String]:
	var result: Array[String] = []
	if only_advancing and not is_done():
		return result
	var lists: Array = []
	var longest: int = 0
	for g: TournamentStage in groups:
		var list: Array[String] = g.advancing() if only_advancing else g.placements()
		lists.append(list)
		longest = maxi(longest, list.size())
	for pos: int in longest:
		for list: Array in lists:
			if pos < list.size():
				result.append(list[pos])
	return result
