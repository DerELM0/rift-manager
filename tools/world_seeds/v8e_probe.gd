extends SceneTree
## Mess-Szene V8e (nur Messung): je Jahr nach Offseason-Woche 6 vereinslose Stars,
## Rookies, Pool-Größe, Ø Kaderalter, Budgets (Ø je Liga und reichstes Team je Liga),
## Comebacks (mit Vertrag ja/nein) und Rücktritte je Grund. Zum Ausführen in einen
## Ordner unter rift-manager/ kopieren, z. B. rift-manager/_tmp/, dann (Git Bash, Repo-Root):
##   PSEED=1 godot --path rift-manager --headless --script res://_tmp/v8e_probe.gd > out/probe_1.txt
## Auswerter: tools/world_seeds/agg_v8e.py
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
			var stars: int = 0
			var stars85: int = 0
			var pool: int = 0
			for region: String in world.regions():
				for p: Player in world.free_agents_in(region):
					pool += 1
					if p.overall() >= 80.0:
						stars += 1
					if p.overall() >= 85.0:
						stars85 += 1
			var team_of: Dictionary = {}
			var age_sum: float = 0.0
			var age_n: int = 0
			var budgets: PackedStringArray = []
			for wl: World.WorldLeague in world.leagues:
				var top: int = 0
				var sum: int = 0
				for team: Team in wl.teams:
					top = maxi(top, team.budget)
					sum += team.budget
					for p: Player in team.players:
						team_of[p.display_name()] = team.short
						age_sum += p.age
						age_n += 1
				budgets.append("%s:%d:%d" % [wl.id(), sum / maxi(1, wl.teams.size()), top])
			print("JAHR|%d|%d|%d|%d|%d|%d|%.2f|%s|%d" % [seed, r.year, stars, stars85, r.rookies.size(), pool,
					age_sum / maxi(1, age_n), ",".join(budgets), world.retired_pool.size()])
			for e: Variant in r.transfers.get("comebacks", []):
				var parts: PackedStringArray = str(e).split("|")
				print("COMEBACK|%d|%d|%s|%s" % [seed, r.year, str(e), str(team_of.get(parts[0], ""))])
			# Comebacks des Vorjahres: OVR am Ende ihrer ersten Saison (Schnappschuss vor der Alterung)
			var prev: World.YearRecord = world.get_year_record(r.year - 1)
			if prev != null:
				var snap: Dictionary = {}
				for row: Array in r.snapshot:
					snap[str(row[0])] = float(row[5])
				for e: Variant in prev.transfers.get("comebacks", []):
					var parts: PackedStringArray = str(e).split("|")
					print("AUFHOLEN|%d|%d|%s|%s|%s" % [seed, r.year - 1, parts[0], parts[5],
							("%.1f" % float(snap[parts[0]])) if snap.has(parts[0]) else "-"])
			for e: Dictionary in r.retired:
				print("RET|%d|%d|%s|%.1f|%d|%d|%s" % [seed, r.year, str(e.get("grund", "")), float(e["ovr"]), int(e["age"]),
						int(e.get("rep", -1)), str(e["name"])])
	print("FERTIG")
	quit()
