extends SceneTree
## Mess-Szene V8d (nur Messung): Rücktritte je Grund, vereinslose Stars nach jeder
## Offseason und die Star-Diagnose (World.diag_on). Zum Ausführen in einen Ordner unter
## rift-manager/ kopieren, z. B. rift-manager/_tmp/, dann (Git Bash, Repo-Root):
##   PSEED=1 godot --path rift-manager --headless --script res://_tmp/v8d_probe.gd > out/probe_1.txt
## PDIAG=0 schaltet die Diagnose aus (Kontrolle: gleiche RET/FREI-Zeilen).
func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var seed: int = int(OS.get_environment("PSEED")) if OS.get_environment("PSEED") != "" else 1
	var db: Node = root.get_node("Database")
	var world: World = World.create(db.get_all_teams(), db.get_all_league_defs(), GameSettings.current(), seed)
	World.diag_on = OS.get_environment("PDIAG") != "0"
	World.diag_log.clear()
	var seen: Dictionary = {}
	for w: int in 10 * World.weeks_per_year():
		world.advance_week()
		for r: World.YearRecord in world.year_records:
			if seen.has(r.year) or int(r.transfers.get("ruecktritt_w6", 0)) != 1:
				continue
			seen[r.year] = true
			var stars: int = 0
			var stars85: int = 0
			for region: String in world.regions():
				for p: Player in world.free_agents_in(region):
					if p.overall() >= 80.0:
						stars += 1
					if p.overall() >= 85.0:
						stars85 += 1
			print("FREI|%d|%d|%d|%d" % [seed, r.year, stars, stars85])
			var frei: Array = r.contracts.get("frei", [])
			for e: Dictionary in r.retired:
				print("RET|%d|%d|%s|%.1f|%d|%d|%s|%s" % [seed, r.year, str(e.get("grund", "")), float(e["ovr"]), int(e["age"]),
						int(e.get("rep", -1)), "frei_v4" if frei.has(str(e["name"])) else "", str(e["name"])])
	for d: Dictionary in World.diag_log:
		d["seed"] = seed
		print("DIAG|" + JSON.stringify(d))
	print("FERTIG")
	quit()
