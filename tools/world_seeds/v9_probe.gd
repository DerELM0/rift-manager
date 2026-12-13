extends SceneTree
## Mess-Szene V9 (nur Messung): je Jahr nach Offseason-Woche 6 und je Liga Gehälter
## (Ø, Median, Top-5-Summe Ø und Max, Gehaltssumme Ø), Budgets, Luxussteuer und
## Umverteilung (aus der Bilanz, ab V9), Teams über der Schwelle, vereinslose Stars.
## Zum Ausführen in einen Ordner unter rift-manager/ kopieren, z. B. rift-manager/_tmp/:
##   PSEED=1 godot --path rift-manager --headless --script res://_tmp/v9_probe.gd > out/probe_1.txt
## Auswerter: tools/world_seeds/agg_v9.py
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var seed: int = int(OS.get_environment("PSEED")) if OS.get_environment("PSEED") != "" else 1
	var db: Node = root.get_node("Database")
	var world: World = World.create(db.get_all_teams(), db.get_all_league_defs(), GameSettings.current(), seed)
	var seen: Dictionary = {}
	for w: int in 10 * World.weeks_per_year():
		world.advance_week()
		for r: World.YearRecord in world.year_records:
			if seen.has(r.year) or int(r.transfers.get("ruecktritt_w6", 0)) != 1:
				continue
			seen[r.year] = true
			var s80: int = 0
			var s85: int = 0
			for region: String in world.regions():
				for p: Player in world.free_agents_in(region):
					if p.overall() >= 80.0:
						s80 += 1
					if p.overall() >= 85.0:
						s85 += 1
			print("FREI|%d|%d|%d|%d" % [seed, r.year, s80, s85])
			# Spieler mit Gehaltsaufschlag nach Erfolgen (V9b): alle / davon mit Titel der Saison
			var with_extra: int = 0
			var with_title: int = 0
			var all_players: int = 0
			var everyone: Array[Player] = []
			for wl: World.WorldLeague in world.leagues:
				for team: Team in wl.teams:
					everyone.append_array(team.players)
			for region: String in world.regions():
				everyone.append_array(world.free_agents_in(region))
			for p: Player in everyone:
				all_players += 1
				if MarketRules.success_factor(p) > 1.0:
					with_extra += 1
					if not p.season_honors.is_empty():
						with_title += 1
			print("AUFSCHLAG|%d|%d|%d|%d|%d" % [seed, r.year, with_extra, with_title, all_players])
			for wl: World.WorldLeague in world.leagues:
				var sal: Array[int] = []
				var top5: Array[int] = []
				var payroll: int = 0
				var budgets: Array[int] = []
				var tax: int = 0
				var redis: int = 0
				var over: int = 0
				for team: Team in wl.teams:
					var own: Array[int] = []
					for p: Player in team.players:
						if p.contract != null and p.contract.end_year > r.year:
							own.append(p.contract.salary)
							sal.append(p.contract.salary)
							payroll += p.contract.salary
					own.sort()
					own.reverse()
					var t5: int = 0
					for i: int in mini(5, own.size()):
						t5 += own[i]
					top5.append(t5)
					budgets.append(team.budget)
					var f: Dictionary = r.finances.get(team.short, {})
					tax += int(f.get("steuer", 0))
					redis += int(f.get("umverteilung", 0))
					if int(f.get("steuer", 0)) > 0:
						over += 1
				sal.sort()
				top5.sort()
				budgets.sort()
				var n: int = maxi(1, wl.teams.size())
				var sal_sum: int = 0
				for v: int in sal:
					sal_sum += v
				var t5_sum: int = 0
				for v: int in top5:
					t5_sum += v
				var b_sum: int = 0
				for v: int in budgets:
					b_sum += v
				print("LIGA|%d|%d|%s|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%d" % [seed, r.year, wl.id(), sal_sum / maxi(1, sal.size()),
						sal[sal.size() / 2] if not sal.is_empty() else 0, t5_sum / n, top5[top5.size() - 1], payroll / n,
						b_sum / n, budgets[budgets.size() - 1], tax, redis, over, sal[0] if not sal.is_empty() else 0,
						sal[sal.size() - 1] if not sal.is_empty() else 0])
	print("FERTIG")
	quit()
