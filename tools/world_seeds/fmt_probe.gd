extends SceneTree
## Mess-Skript Welt-Standards (CEL 14/16, originalgetreue Formate, 19.12.2026; nur Messung).
## 10 Jahre mit den Standard-Einstellungen (GameSettings.current()), Seed aus PSEED.
## Ausgabe (je Zeile, Trenner |):
##   CHAMP|seed|jahr|liga|m1|m2|m3                Meister je Split
##   GAMES|seed|jahr|liga|split|teams|serien|spiele Serien und Spiele eines Splits (Saison + Playoffs)
##   AVG|seed|jahr|liga|teams|schnitt_ovr_starter   vor der Offseason
##   INTL|seed|jahr|turnier|sieger|region|finalist|region
##   WSLOT|seed|jahr|region|plätze                  World-Championship-Teilnehmer je Region (Schritt B, 20.12.2026)
## Ausführen: python tools/checks/run_godot.py probe tools/world_seeds/fmt_probe.gd 1-20 --out <ordner>
## Mit PUNIFORM=1: einheitliche Formate und CEL 16 (Vorher-Stand vor den Welt-Standards).
## Auswerter: tools/world_seeds/agg_fmt.py

var world: World
var seed: int = 1


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	seed = int(OS.get_environment("PSEED")) if OS.get_environment("PSEED") != "" else 1
	var db: Node = root.get_node("Database")
	var settings: GameSettings = GameSettings.current()
	if OS.get_environment("PUNIFORM") == "1":
		# Vorher-Stand nachstellen: einheitliche Formate, CEL mit 16 Teams
		settings = settings.duplicate() as GameSettings
		settings.formate = GameSettings.Formate.EINHEITLICH
		settings.cel_16_teams = true
	world = World.create(db.get_all_teams(), db.get_all_league_defs(), settings, seed)
	var counted: Dictionary = {}
	for w: int in 10 * World.weeks_per_year():
		var phase: Dictionary = world.current_phase()
		if phase.has("offseason") and world.week_in_phase() == 0:
			_year_end(counted)
		world.advance_week()
	print("FERTIG")
	quit()


func _year_end(counted: Dictionary) -> void:
	if counted.has(world.year):
		return
	counted[world.year] = true
	for wl: World.WorldLeague in world.leagues:
		if wl.league.tier != 1:
			continue
		var champs: PackedStringArray = []
		for r: World.SplitRecord in wl.records:
			if r.year != world.year:
				continue
			champs.append(r.champion)
			if r.season != null:
				var series: int = 0
				var games: int = 0
				for week: Season.Week in r.season.results:
					for day: Array in week.days:
						for sr: Season.Series in day:
							series += 1
							games += sr.wins_a + sr.wins_b
				if r.season.bracket != null:  # originalgetreue Formate: Stufen nach der Saison
					for stg: TournamentStage in r.season.bracket.stages:
						for m: TournamentMatch in stg.all_matches():
							if m.series != null:
								series += 1
								games += m.series.wins_a + m.series.wins_b
				if r.season.playoffs != null:
					for pr: Variant in r.season.playoffs.rounds:
						for sr: Season.Series in pr.series:
							series += 1
							games += sr.wins_a + sr.wins_b
				print("GAMES|%d|%d|%s|%d|%d|%d|%d" % [seed, world.year, wl.id(), r.split, r.season.teams.size(), series, games])
		print("CHAMP|%d|%d|%s|%s" % [seed, world.year, wl.id(), "|".join(champs)])
		var total: float = 0.0
		var n: int = 0
		for team: Team in wl.teams:
			for p: Player in team.starters():
				total += p.overall()
				n += 1
		print("AVG|%d|%d|%s|%d|%.2f" % [seed, world.year, wl.id(), wl.teams.size(), total / maxi(1, n)])
	for t: Tournament in world.tournaments:
		if t.year == world.year and t.done:
			print("INTL|%d|%d|%s|%s|%s|%s|%s" % [seed, world.year, t.id, t.champion, t.champion_region(),
				t.runner_up(), t.runner_up_region()])
			if t.id == "worlds":
				var slots: Dictionary = {}
				for e: Tournament.Entry in t.entries:
					slots[e.region] = int(slots.get(e.region, 0)) + 1
				for region: String in slots:
					print("WSLOT|%d|%d|%s|%d" % [seed, world.year, region, slots[region]])
