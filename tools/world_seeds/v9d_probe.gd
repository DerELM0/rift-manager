extends SceneTree
## Mess-Szene V9d (nur Messung): wie v9c_probe.gd (Star-Forderungen, Offseason-Wege, Titel je
## Liga), dazu Ablöse-Wechsel und Moral v1. Läuft auch mit älteren Ständen (ohne Moral).
## Je Jahr:
##   vor Offseason-Woche 1: Stars (OVR >= 80) mit Team, Region, Vertrag, Starter je Team
##   nach Woche 1 (Vertragsende): Forderung (mit REP und Leistung) und Grundforderung
##   nach Woche 6: wo der Spieler gelandet ist (Team, Region, Gehalt) oder vereinslos/Rücktritt
## Ausgabe (je Zeile, Trenner |):
##   STAR|seed|jahr|name|ovr|rep|alter|region|team|auslaufend|gehalt_vorher|forderung|grundforderung|
##        schwelle|einzel_obergrenze|verlaengert_w1|ergebnis|region_nachher|team_nachher|gehalt_nachher|titel
##   LREF|seed|jahr|liga|schwelle|rahmen_max|rahmen_top3|budget_max|budget_top3
##   CHAMP|seed|jahr|liga|m1|m2|m3      MEISTERVERLUST|seed|jahr|liga|team|weg|bank
##   TAX|seed|jahr|liga|teams_mit_steuer   FREI|seed|jahr|region|ovr80|ovr85
##   ABL|seed|jahr|fenster|liga_verkaeufer|liga_kaeufer|ablose|ovr|verkaeufer|kaeufer   (Wechsel unter Vertrag)
##   BUDGET|seed|jahr|liga|team|kontostand|ablose_ein|ablose_aus   (nach der Offseason)
##   MORAL|seed|jahr|n|unter20|20-35|35-50|50-65|65-80|ab80|wunsch|mittel  (vor der Offseason)
##   WUNSCH|seed|jahr|grund|anzahl (bestehend vor der Offseason)  WNEU|seed|jahr|grund|anzahl (neu im Jahr)
## Zum Ausführen in einen Ordner unter rift-manager/ kopieren, z. B. rift-manager/_tmp/:
##   PSEED=1 godot --path rift-manager --headless --script res://_tmp/v9c_probe.gd > out/probe_1.txt
## Auswerter: tools/world_seeds/agg_v9d.py
const STAR_OVR: float = 80.0

var world: World
var seed: int = 1
var pre: Dictionary = {}       # Player -> {...}
var pre_lineup: Dictionary = {}  # Team-Kürzel -> Array[Player]
var mid: Dictionary = {}       # Player -> {"demand", "plain", "ext"}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	seed = int(OS.get_environment("PSEED")) if OS.get_environment("PSEED") != "" else 1
	var db: Node = root.get_node("Database")
	world = World.create(db.get_all_teams(), db.get_all_league_defs(), GameSettings.current(), seed)
	var seen: Dictionary = {}
	for w: int in 10 * World.weeks_per_year():
		var phase: Dictionary = world.current_phase()
		var offseason_start: bool = phase.has("offseason") and world.week_in_phase() == 0 \
				and world.get_year_record(world.year) == null
		if offseason_start:
			_before()
		world.advance_week()
		if offseason_start:
			_after_week1()
		for r: World.YearRecord in world.year_records:
			if seen.has(r.year) or int(r.transfers.get("ruecktritt_w6", 0)) != 1:
				continue
			seen[r.year] = true
			_after_window(r)
	print("FERTIG")
	quit()


func _where() -> Dictionary:
	var m: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				m[p] = [team.short, wl.league.region, wl.id()]
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			m[p] = ["", region, ""]
	return m


func _before() -> void:
	pre = {}
	pre_lineup = {}
	_moral()
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			var starters: Array = []
			for role: String in RiftSim.ROLES:
				var s: Player = team.get_player(role)
				if s != null:
					starters.append(s)
			pre_lineup[team.short] = starters
			for p: Player in team.players:
				if p.overall() >= STAR_OVR:
					pre[p] = {"team": team.short, "region": wl.league.region, "lg": wl.id(),
						"exp": p.contract == null or p.contract.end_year <= world.year,
						"salary": p.contract.salary if p.contract != null else 0, "ovr": p.overall()}
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			if p.overall() >= STAR_OVR:
				pre[p] = {"team": "", "region": region, "lg": "", "exp": true, "salary": 0, "ovr": p.overall()}


func _after_week1() -> void:
	mid = {}
	var perf: Dictionary = world._season_performance()
	var where: Dictionary = _where()
	var rec: World.YearRecord = world.get_year_record(world.year)
	for p: Player in pre:
		var d: Dictionary = pre[p]
		var ext: bool = bool(d["exp"]) and d["team"] != "" and where.has(p) and where[p][0] == d["team"] \
				and p.contract != null and p.contract.end_year > world.year
		mid[p] = {"demand": roundi(MarketRules.demand_with_reputation(p, float(perf.get(p.display_name(), 0.5)))),
			"plain": roundi(MarketRules.salary_demand(p)), "ext": ext}
	# Bezug je Liga: Schwelle, Gehaltsrahmen und Kontostand der reichsten Teams
	for wl: World.WorldLeague in world.leagues:
		var limits: Array[int] = []
		var budgets: Array[int] = []
		for team: Team in wl.teams:
			limits.append(world._payroll_limit(team, rec))
			budgets.append(team.budget)
		limits.sort()
		limits.reverse()
		budgets.sort()
		budgets.reverse()
		var thr: int = SalaryRules.threshold(wl.league.region) if SalaryRules.has_cap(wl.league.region) else -1
		print("LREF|%d|%d|%s|%d|%d|%d|%d|%d" % [seed, world.year, wl.id(), thr, limits[0],
				(limits[0] + limits[1] + limits[2]) / 3, budgets[0], (budgets[0] + budgets[1] + budgets[2]) / 3])


func _after_window(r: World.YearRecord) -> void:
	var where: Dictionary = _where()
	var retired: Dictionary = {}
	for e: Dictionary in r.retired:
		retired[str(e["name"])] = true
	for p: Player in pre:
		var d: Dictionary = pre[p]
		var m: Dictionary = mid.get(p, {"demand": 0, "plain": 0, "ext": false})
		var out: String
		var reg_after: String = ""
		var team_after: String = ""
		var sal_after: int = 0
		if not where.has(p):
			out = "ruecktritt" if retired.has(p.display_name()) else "weg"
		else:
			team_after = where[p][0]
			reg_after = where[p][1]
			sal_after = p.contract.salary if p.contract != null and team_after != "" else 0
			if team_after == "":
				out = "vereinslos"
			elif team_after == d["team"]:
				out = "verlaengert" if bool(m["ext"]) else ("geblieben" if not bool(d["exp"]) else "zurueck")
			else:
				out = "gewechselt"
		var region: String = d["region"]
		var thr: int = SalaryRules.threshold(region) if SalaryRules.has_cap(region) else -1
		var titles: int = 0
		for k: String in p.season_honors:
			titles += int(p.season_honors[k])
		print("STAR|%d|%d|%s|%.1f|%d|%d|%s|%s|%d|%d|%d|%d|%d|%d|%d|%s|%s|%s|%d|%s" % [seed, r.year, p.display_name(),
				float(d["ovr"]), p.reputation, p.age, region, d["team"], 1 if bool(d["exp"]) else 0, int(d["salary"]),
				int(m["demand"]), int(m["plain"]), thr, SalaryRules.individual_cap(p, region), 1 if bool(m["ext"]) else 0,
				out, reg_after, team_after, sal_after, ",".join(PackedStringArray(p.season_honors.keys()))])
	# Meister und ihre Starter
	for wl: World.WorldLeague in world.leagues:
		var champs: Array = r.champions.get(wl.id(), ["", "", ""])
		print("CHAMP|%d|%d|%s|%s|%s|%s" % [seed, r.year, wl.id(), champs[0], champs[1], champs[2]])
		var done: Dictionary = {}
		for c: Variant in champs:
			var short: String = str(c)
			if short == "" or done.has(short):
				continue
			done[short] = true
			var team: Team = null
			for t: Team in wl.teams:
				if t.short == short:
					team = t
			if team == null:
				continue
			var gone: int = 0
			var bench: int = 0
			for s: Player in pre_lineup.get(short, []):
				if not team.players.has(s):
					gone += 1
				elif not team.is_starter(s):
					bench += 1
			print("MEISTERVERLUST|%d|%d|%s|%s|%d|%d|%d" % [seed, r.year, wl.id(), short, gone, bench,
					1 if str(champs[2]) == short else 0])
		var over: int = 0
		for team: Team in wl.teams:
			if int(r.finances.get(team.short, {}).get("steuer", 0)) > 0:
				over += 1
		print("TAX|%d|%d|%s|%d" % [seed, r.year, wl.id(), over])
	_buyouts(r)
	for region: String in world.regions():
		var s80: int = 0
		var s85: int = 0
		for p: Player in world.free_agents_in(region):
			if p.overall() >= 80.0:
				s80 += 1
			if p.overall() >= 85.0:
				s85 += 1
		print("FREI|%d|%d|%s|%d|%d" % [seed, r.year, region, s80, s85])


func _moral() -> void:
	var buckets: Array[int] = [0, 0, 0, 0, 0, 0]
	var n: int = 0
	var wish: int = 0
	var sum: float = 0.0
	var reasons: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				var sat: Variant = p.get("satisfaction")
				if sat == null or float(sat) < 0.0:
					continue
				var v: float = float(sat)
				n += 1
				sum += v
				var limits: Array[float] = [20.0, 35.0, 50.0, 65.0, 80.0]
				var b: int = 5
				for i: int in limits.size():
					if v < limits[i]:
						b = i
						break
				buckets[b] += 1
				var w: String = str(p.get("transfer_wish"))
				if not w.is_empty():
					wish += 1
					reasons[w] = int(reasons.get(w, 0)) + 1
	if n == 0:
		return
	print("MORAL|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%.1f" % [seed, world.year, n, buckets[0], buckets[1], buckets[2],
			buckets[3], buckets[4], buckets[5], wish, sum / n])
	for k: Variant in reasons:
		print("WUNSCH|%d|%d|%s|%d" % [seed, world.year, k, reasons[k]])


func _buyouts(r: World.YearRecord) -> void:
	var lg_of: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			lg_of[team.short] = wl.id()
	var fee_in: Dictionary = {}
	var fee_out: Dictionary = {}
	for e: Variant in r.transfers.get("wechsel_liste", []):
		var f: PackedStringArray = str(e).split("|")
		if f.size() < 8 or f[2].is_empty() or int(f[4]) <= 0:
			continue
		print("ABL|%d|%d|%s|%s|%s|%d|%s|%s|%s" % [seed, r.year, f[6] if not f[6].is_empty() else "haupt",
				lg_of.get(f[2], "?"), lg_of.get(f[3], "?"), int(f[4]), f[7], f[2], f[3]])
		fee_in[f[2]] = int(fee_in.get(f[2], 0)) + int(f[4])
		fee_out[f[3]] = int(fee_out.get(f[3], 0)) + int(f[4])
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			print("BUDGET|%d|%d|%s|%s|%d|%d|%d" % [seed, r.year, wl.id(), team.short, team.budget,
					int(fee_in.get(team.short, 0)), int(fee_out.get(team.short, 0))])
	for key: Variant in r.transfers:
		var k: String = str(key)
		if k.begins_with("wunsch_neu|"):
			print("WNEU|%d|%d|%s|%d" % [seed, r.year, k.split("|")[1], int(r.transfers[key])])
