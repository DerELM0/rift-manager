class_name ChampionshipPoints
extends RefCounted
## Championship Points (LPL, LCP; GDD 10.3). Punktetabellen aus
## data/default/championship_points.csv, registriert von Database. Reine Logik.
##
## Arten je Liga und Split:
##   platz    Platz im Split (Platzierung der Stufen bis zur Titel-Stufe, siehe
##            Season.bracket_ranking) -> Punkte
##   tabelle  Platz in der Tabelle der regulären Saison -> Punkte
##   maps     Faktor für die Map-Differenz der regulären Saison (Spielpunkte)
##   swiss    Bilanz in der Swiss Stage ("3-0", "2-3" …) -> Punkte
##   minimum  nach dem Split wird ein Gesamtstand darunter auf diesen Wert gesetzt

## Liga -> Split -> {"platz": {Platz: Punkte}, "tabelle": {…}, "maps": Faktor,
## "swiss": {Bilanz: Punkte}, "minimum": Wert (fehlt = keiner)}
static var _rules: Dictionary = {}


static func register(rules: Dictionary) -> void:
	_rules = rules


## true, wenn die Liga Championship Points vergibt.
static func has_league(league_id: String) -> bool:
	return _rules.has(league_id)


static func rules_for(league_id: String, split: int) -> Dictionary:
	return (_rules.get(league_id, {}) as Dictionary).get(split, {})


## Punkte eines Splits. ranking: Platz im Split (Kürzel), table: Tabelle der regulären
## Saison [{"short", "maps_won", "maps_lost"}, …] in Tabellenreihenfolge, swiss: Kürzel ->
## [Siege, Niederlagen] (leer ohne Swiss Stage). Ergebnis: Kürzel -> Punkte.
static func split_points(league_id: String, split: int, ranking: Array[String], table: Array,
		swiss: Dictionary) -> Dictionary:
	var r: Dictionary = rules_for(league_id, split)
	var result: Dictionary = {}
	if r.is_empty():
		return result
	var by_place: Dictionary = r.get("platz", {})
	for i: int in ranking.size():
		_add(result, ranking[i], int(by_place.get(i + 1, 0)))
	var by_table: Dictionary = r.get("tabelle", {})
	var factor: float = float(r.get("maps", 0.0))
	for i: int in table.size():
		var row: Dictionary = table[i]
		var short: String = str(row["short"])
		_add(result, short, int(by_table.get(i + 1, 0)))
		if factor != 0.0:
			_add(result, short, roundi(factor * (int(row["maps_won"]) - int(row["maps_lost"]))))
	var by_record: Dictionary = r.get("swiss", {})
	for short: String in swiss:
		var rec: Array = swiss[short]
		_add(result, short, int(by_record.get("%d-%d" % [int(rec[0]), int(rec[1])], 0)))
	return result


## Gesamtstand nach einem Split: Punkte addieren, dann die Untergrenze des Splits.
static func add_split(totals: Dictionary, league_id: String, split: int, points: Dictionary) -> void:
	for short: String in points:
		_add(totals, short, int(points[short]))
	var r: Dictionary = rules_for(league_id, split)
	if r.has("minimum"):
		for short: String in totals:
			totals[short] = maxi(int(totals[short]), int(r["minimum"]))


## Kürzel nach Punkten absteigend; Gleichstand nach der Reihenfolge in tie_order.
static func sorted_by_points(totals: Dictionary, tie_order: Array[String]) -> Array[String]:
	var shorts: Array[String] = []
	for short: String in tie_order:
		if not shorts.has(short):
			shorts.append(short)
	for short: String in totals:
		if not shorts.has(short):
			shorts.append(short)
	var sorted: Array = RiftSim.stable_sort(shorts, func(x: String, y: String) -> bool:
		return int(totals.get(x, 0)) > int(totals.get(y, 0)))
	var result: Array[String] = []
	result.assign(sorted)
	return result


static func _add(d: Dictionary, short: String, points: int) -> void:
	d[short] = int(d.get(short, 0)) + points
