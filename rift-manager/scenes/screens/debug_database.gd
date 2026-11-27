extends Control
## Testscreen: zeigt, was das Autoload "Database" geladen hat.
## Alle Ligen (nach Tier sortiert) mit ihren Teams, absteigend nach Overall.

@onready var _summary_label: Label = %SummaryLabel
@onready var _league_tree: Tree = %LeagueTree


func _ready() -> void:
	_print_rng_check()
	_print_match_check()
	_print_season_check()
	_print_playoff_rounds_check()
	_print_plausibility_check()
	_print_world_check()
	_print_save_check()
	_summary_label.text = "%d Teams, %d Spieler geladen" % [
		Database.get_team_count(), Database.get_player_count()]

	_league_tree.set_column_title(0, "Team")
	_league_tree.set_column_title(1, "Overall")
	_league_tree.set_column_expand(1, false)
	_league_tree.set_column_custom_minimum_width(1, 100)

	var root: TreeItem = _league_tree.create_item()
	for league: String in Database.get_leagues():
		var teams: Array[Team] = Database.get_teams_in_league(league)
		teams.sort_custom(func(a: Team, b: Team) -> bool: return a.overall() > b.overall())

		var league_item: TreeItem = _league_tree.create_item(root)
		league_item.set_text(0, "%s  (Tier %d, %d Teams)" % [league, teams[0].tier, teams.size()])
		league_item.set_selectable(0, false)
		league_item.set_selectable(1, false)

		for team: Team in teams:
			var team_item: TreeItem = _league_tree.create_item(league_item)
			team_item.set_text(0, "%s – %s" % [team.short, team.name])
			team_item.set_text(1, "%.1f" % team.overall())
			team_item.set_text_alignment(1, HORIZONTAL_ALIGNMENT_RIGHT)


## Gibt die ersten 5 Zufallszahlen für Seed 12345 aus, zum Vergleich mit
## RiftSim.makeRng(12345) im Web-Simulator.
func _print_rng_check() -> void:
	var rng: RiftSim.Rng = RiftSim.make_rng(12345)
	var numbers: PackedStringArray = []
	for _i: int in 5:
		numbers.append("%.17f" % rng.next_float())
	print("RNG Seed 12345: ", ", ".join(numbers))


## Sollwerte der Match-Simulation (consts = DEFAULTS). Seit dem Trait-Abgleich
## (27.11.2026) ist der Godot-Stand die Referenz, nicht mehr der Web-Simulator.
## Jede Zeile zeigt Godot-Ergebnis und Erwartung.
func _print_match_check() -> void:
	var cases: Array = [
		["C7", "BYN", 1, "Sieger BYN, Dauer 34, Kills 14:16, MVP Zeph, Gold@14 2733"],
		["C7", "BYN", 42, "Sieger BYN, Dauer 32, Kills 9:13, MVP Crest, Gold@14 598"],
		["TAI", "DTS", 12345, "Sieger DTS, Dauer 35, Kills 10:23, MVP Gasi, Gold@14 -3481"],
	]
	for check: Array in cases:
		var team_a: Team = Database.get_team(check[0])
		var team_b: Team = Database.get_team(check[1])
		var result: MatchResult = MatchSim.simulate_game(team_a, team_b, {}, check[2])
		var got: String = result.summary() if result != null else "(nicht simuliert)"
		print("Match %s vs %s, Seed %d: %s  [%s]" % [check[0], check[1], check[2], got,
				"OK" if got == check[3] else "ABWEICHUNG, erwartet: " + check[3]])

	var c7: Team = Database.get_team("C7")
	var byn: Team = Database.get_team("BYN")
	var wins: int = 0
	for seed_value: int in 1000:
		if MatchSim.simulate_game(c7, byn, {}, seed_value).winner == "A":
			wins += 1
	print("Match C7 vs BYN, Seeds 0-999: C7 gewinnt %d/1000  [%s]" % [wins,
			"OK" if wins == 301 else "ABWEICHUNG, erwartet: 301/1000"])


## Sollwerte des Saison-Loops (consts = DEFAULTS), Godot-Stand seit dem
## Trait-Abgleich (27.11.2026). Kontrollspieler: Top-Laner des Tabellenersten,
## OVR und Form nach den Playoffs. Prüft danach, dass die Database unverändert ist.
func _print_season_check() -> void:
	var gasi: Player = Database.get_team("DTS").get_player("TOP")
	var gasi_ovr_before: float = gasi.overall()
	var gasi_form_before: float = gasi.form
	var dts_chem_before: float = Database.get_team("DTS").chemistry

	var checks: Array = [
		["LCK", "lck", 1, "Tabelle BYN 24-2, DTS 18-8, ALS 16-10 | Meister DTS | MVP Onyx | Wochen 14 | Crest OVR 79.97, Form 74.30"],
		["LEC", "single3", 7, "Tabelle ALB 7-2, NRD 7-2, FJH 6-3 | Meister ALB | MVP Hailstorm | Wochen 5 | Hailstorm OVR 82.04, Form 88.98"],
		["LPL", "lpl", 42, "Tabelle HPT 12-2, LTD 11-3, KER 8-6 | Meister TQP | MVP Lotus | Wochen 7 | Windmill OVR 82.18, Form 63.55"],
	]
	for check: Array in checks:
		var season: Season = Season.create(Database.get_teams_in_league(check[0]),
				{"seed": check[2], "preset": check[1], "bestOf": 3})
		while season.play_week():
			pass
		var table: Array[SeasonTeam] = season.standings()
		var top3: PackedStringArray = []
		for i: int in 3:
			top3.append("%s %d-%d" % [table[i].short(), table[i].wins, table[i].losses])
		season.start_playoffs()
		var awards: Season.Awards = season.awards()
		var top: Player = table[0].team.get_player("TOP")
		var got: String = "Tabelle %s | Meister %s | MVP %s | Wochen %d | %s OVR %.2f, Form %.2f" % [
			", ".join(top3), season.playoffs.champion, awards.mvp.player.display_name(),
			season.week, top.display_name(), top.overall(), top.form]
		print("Saison %s, preset %s, Seed %d: %s  [%s]" % [check[0], check[1], check[2], got,
				"OK" if got == check[3] else "ABWEICHUNG, erwartet: " + check[3]])

	var unchanged: bool = gasi.overall() == gasi_ovr_before and gasi.form == gasi_form_before \
			and Database.get_team("DTS").chemistry == dts_chem_before
	print("Database nach den Saisons: Gasi OVR %.2f (vorher %.2f), Form %.1f, DTS Chemistry %.1f  [%s]" % [
		gasi.overall(), gasi_ovr_before, gasi.form, Database.get_team("DTS").chemistry,
		"OK" if unchanged else "ABWEICHUNG, Database wurde verändert"])


## Drei Wege durch die Playoffs müssen bei gleichem Seed exakt dasselbe Bracket
## ergeben: am Stück (start_playoffs), rundenweise (play_playoff_round) und eine
## Runde plus Rest (play_playoff_round, dann play_remaining_playoffs).
## Außerdem müssen die Seeds der Tabelle nach der regulären Saison entsprechen
## (Platz 1–6, wie playoffSeeds im Web-Simulator).
func _print_playoff_rounds_check() -> void:
	var checks: Array = [["LCK", "lck", 1], ["LEC", "single3", 7], ["LPL", "lpl", 42]]
	for check: Array in checks:
		var opt: Dictionary = {"seed": check[2], "preset": check[1], "bestOf": 3}

		var at_once: Season = _regular_season(check[0], opt)
		var table_seeds: PackedStringArray = []
		for t: SeasonTeam in at_once.standings().slice(0, 6):
			table_seeds.append(t.short())
		at_once.start_playoffs()

		var by_round: Season = _regular_season(check[0], opt)
		var rounds_played: int = 0
		while by_round.play_playoff_round():
			rounds_played += 1

		var mixed: Season = _regular_season(check[0], opt)
		mixed.play_playoff_round()
		mixed.play_remaining_playoffs()

		var a: String = _bracket_text(at_once)
		var seeds_ok: bool = PackedStringArray(at_once.playoffs.seeds) == table_seeds
		var ok: bool = seeds_ok and rounds_played == 3 and a == _bracket_text(by_round) \
				and a == _bracket_text(mixed) and at_once.done and by_round.done and mixed.done
		print("Playoffs %s Seed %d: Seeds %s, Meister %s, am Stück = rundenweise = 1 Runde + Rest  [%s]" % [
			check[0], check[2], ", ".join(table_seeds), at_once.playoffs.champion,
			"OK" if ok else "ABWEICHUNG"])
		if not ok:
			print("  am Stück:   %s" % a)
			print("  rundenweise: %s" % _bracket_text(by_round))
			print("  gemischt:   %s" % _bracket_text(mixed))


func _regular_season(league: String, opt: Dictionary) -> Season:
	var season: Season = Season.create(Database.get_teams_in_league(league), opt)
	while season.play_week():
		pass
	return season


## Bracket als Text inklusive Einzelspiel-Ergebnissen, MVP und Form der Spieler,
## damit auch kleinste Unterschiede auffallen.
func _bracket_text(season: Season) -> String:
	var parts: PackedStringArray = []
	for r: Season.PlayoffRound in season.playoffs.rounds:
		for s: Season.Series in r.series:
			var games: PackedStringArray = []
			for g: MatchResult in s.games:
				games.append("%s%d/%d" % [g.winner, g.duration, g.gold14])
			parts.append("%s %s %d:%d %s [%s]" % [r.name, s.a, s.wins_a, s.wins_b, s.b, ",".join(games)])
	parts.append("Meister %s" % season.playoffs.champion)
	parts.append("MVP %s" % season.awards().mvp.player.display_name())
	var form_sum: float = 0.0
	for t: SeasonTeam in season.teams:
		for sp: SeasonPlayer in t.players:
			form_sum += sp.player.form
	parts.append("Formsumme %.6f" % form_sum)
	return " | ".join(parts)


## Plausibilität der Balance: 1000 Spiele (Seeds 0–999) zwischen zwei gleich starken
## Tier-1-Teams und zwischen zwei Tier-1-Teams mit 5 OVR Unterschied. Ausgewählt wird
## automatisch das Paar mit dem kleinsten Abstand bzw. dem Abstand am nächsten an 5.
## Kalibrierungsziel im GDD: gleich stark 50 %, 5 OVR rund 65 % für den Favoriten.
## Ein einzelnes Paar streut je nach Traits, Chemistry und Coach um einige Prozent.
func _print_plausibility_check() -> void:
	var tier1: Array[Team] = []
	for team: Team in Database.get_all_teams():  # Reihenfolge wie in teams.csv
		if team.tier == 1:
			tier1.append(team)
	var equal_pair: Array = []
	var five_pair: Array = []
	for i: int in tier1.size():
		for j: int in range(i + 1, tier1.size()):
			var diff: float = absf(tier1[i].overall() - tier1[j].overall())
			if equal_pair.is_empty() or diff < equal_pair[2]:
				equal_pair = [tier1[i], tier1[j], diff]
			if five_pair.is_empty() or absf(diff - 5.0) < absf(float(five_pair[2]) - 5.0):
				five_pair = [tier1[i], tier1[j], diff]
	var checks: Array = [["gleich stark", equal_pair, 577], ["5 OVR", five_pair, 606]]
	for check: Array in checks:
		var pair: Array = check[1]
		var fav: Team = pair[0] if pair[0].overall() >= pair[1].overall() else pair[1]
		var und: Team = pair[1] if fav == pair[0] else pair[0]
		var wins: int = 0
		for seed_value: int in 1000:
			if MatchSim.simulate_game(fav, und, {}, seed_value).winner == "A":
				wins += 1
		print("Plausibilität %s: %s (%.2f) gegen %s (%.2f), Abstand %.2f: Favorit gewinnt %d/1000 = %.1f %%  [%s]" % [
			check[0], fav.short, fav.overall(), und.short, und.overall(), pair[2], wins, wins / 10.0,
			"OK" if wins == check[2] else "ABWEICHUNG, erwartet: %d/1000" % check[2]])


## Weltkalender (Teil 2): Welt Seed 1, ein ganzes Jahr mit allen Tier-1-Ligen.
## Sollwerte = Meister jeder Liga in Split 1, 2 und 3 (Godot-Stand seit 27.11.2026,
## aus dem Python-Spiegel berechnet). Dazu drei Prüfungen:
## wochenweise gespielt = "bis Jahresende" am Stück, Database danach unverändert,
## und die Laufzeit eines Jahres.
func _print_world_check() -> void:
	var expected: Dictionary = {
		"LCK": "S1 GSS, S2 BYN, S3 DTS",
		"LPL": "S1 HPT, S2 TQP, S3 HPT",
		"LEC": "S1 BPS, S2 ALB, S3 BOS",
		"LCS": "S1 C7, S2 COLA, S3 COLA",
		"CBLOL": "S1 COPA, S2 TAI, S3 ONC",
		"LCP": "S1 PHO, S2 PSS, S3 PSS",
	}
	var database_before: String = _database_fingerprint()

	var start_ms: int = Time.get_ticks_msec()
	var at_once: World = _new_world(1)
	at_once.advance_to_year_end()
	var seconds: float = (Time.get_ticks_msec() - start_ms) / 1000.0

	for wl: World.WorldLeague in at_once.leagues:
		var parts: PackedStringArray = []
		for r: World.SplitRecord in wl.records:
			parts.append("S%d %s" % [r.split, r.champion])
		var got: String = ", ".join(parts)
		var want: String = expected.get(wl.id(), "?")
		print("Welt Seed 1, Jahr %d, %s: %s  [%s]" % [World.START_YEAR, wl.id(), got,
				"OK" if got == want else "ABWEICHUNG, erwartet: " + want])
	print("Welt: Jahr %d gespielt in %.2f s (%d Ligen, %d Wochen)" % [
		World.START_YEAR, seconds, at_once.leagues.size(), World.weeks_per_year()])

	var weekly: World = _new_world(1)
	var weeks_played: int = 0
	while weekly.year == World.START_YEAR:
		weekly.advance_week()
		weeks_played += 1
	var same: bool = _world_fingerprint(weekly) == _world_fingerprint(at_once) and weeks_played == World.weeks_per_year()
	print("Welt Seed 1: wochenweise (%d Wochen) = bis Jahresende am Stück  [%s]" % [weeks_played,
			"OK" if same else "ABWEICHUNG"])

	print("Database nach dem Welt-Jahr unverändert  [%s]" % (
			"OK" if _database_fingerprint() == database_before else "ABWEICHUNG, Database wurde verändert"))


func _new_world(seed_value: int) -> World:
	return World.create(Database.get_all_teams(), Database.get_all_league_defs(), GameSettings.current(), seed_value)


## Alles, was die Welt nach einem Jahr ausmacht, als Text: Ergebnisse jedes Splits
## und der Stand aller Teams und Spieler.
func _world_fingerprint(world: World) -> String:
	var parts: PackedStringArray = ["%d/%d" % [world.year, world.week]]
	for wl: World.WorldLeague in world.leagues:
		for r: World.SplitRecord in wl.records:
			var table: PackedStringArray = []
			for row: Dictionary in r.table:
				table.append("%s %d-%d %d:%d" % [row["short"], row["wins"], row["losses"], row["maps_won"], row["maps_lost"]])
			parts.append("%s S%d %s/%s [%s] %s" % [wl.id(), r.split, r.champion, r.runner_up, ",".join(table), str(r.awards)])
		for team: Team in wl.teams:
			parts.append(_team_fingerprint(team))
	return "
".join(parts)


## Stand aller Teams in der Database als Text.
func _database_fingerprint() -> String:
	var parts: PackedStringArray = []
	for team: Team in Database.get_all_teams():
		parts.append(_team_fingerprint(team))
	return "
".join(parts)


func _team_fingerprint(team: Team) -> String:
	var players: PackedStringArray = []
	for p: Player in team.players:
		players.append("%s %s %.6f %.6f" % [p.display_name(), str(p.stats()), p.form, p.english])
	return "%s %.6f %s" % [team.short, team.chemistry, "; ".join(players)]


## Spielstände (Teil 3): Welt Seed 1 an zwei Stellen speichern, in eine neue Welt
## laden und bis Jahresende weiterspielen. Muss exakt dasselbe ergeben wie ohne
## Speichern. Dazu Dateigröße, Speicher- und Ladezeit und die Fehlerfälle.
const DEBUG_SAVE_ID: String = "_debug_pruefung"


func _print_save_check() -> void:
	var reference: World = _new_world(1)
	reference.advance_to_year_end()
	var want: String = _world_fingerprint(reference)
	_save_load_case("Woche 20", want, _stop_at_week_20)
	_save_load_case("mitten in Playoffs", want, _stop_in_playoffs)

	# Größter Stand im Jahr: letzte Woche der Offseason, alle drei Splits voll gespeichert
	var full: World = _new_world(1)
	while full.week < World.weeks_per_year() - 1:
		full.advance_week()
	var saved: WorldSave.SaveResult = WorldSave.save(full, "Debug-Prüfung", DEBUG_SAVE_ID)
	WorldSave.delete_save(DEBUG_SAVE_ID)
	print("Spielstand Jahresende (3 volle Splits): Datei %.1f KB, JSON entpackt %.1f KB  [%s]" % [
		saved.file_bytes / 1024.0, saved.json_bytes / 1024.0, "OK" if saved.ok() else saved.error])
	var new_year: WorldSave.SaveResult = WorldSave.save(reference, "Debug-Prüfung", DEBUG_SAVE_ID)
	WorldSave.delete_save(DEBUG_SAVE_ID)
	print("Spielstand neues Jahr (nur Zusammenfassungen): Datei %.1f KB, JSON entpackt %.1f KB  [%s]" % [
		new_year.file_bytes / 1024.0, new_year.json_bytes / 1024.0, "OK" if new_year.ok() else new_year.error])

	_print_save_error_checks()


func _stop_at_week_20(world: World) -> bool:
	return world.week + 1 >= 20  # Anzeige "Woche 20" = 19 Wochen gespielt


func _stop_in_playoffs(world: World) -> bool:
	for wl: World.WorldLeague in world.leagues:
		if wl.season != null and wl.season.playoffs != null and not wl.season.done:
			return true
	return false


func _save_load_case(label: String, want: String, stop_at: Callable) -> void:
	var world: World = _new_world(1)
	while world.year == World.START_YEAR and not stop_at.call(world):
		world.advance_week()
	var where: String = "Woche %d, %s" % [world.week + 1, world.current_phase()["name"]]
	for wl: World.WorldLeague in world.leagues:
		if wl.season != null and wl.season.playoffs != null and not wl.season.done:
			where += ", %s nach %d Playoff-Runde(n)" % [wl.id(), wl.season.playoffs.rounds.size()]
			break

	var start_us: int = Time.get_ticks_usec()
	var saved: WorldSave.SaveResult = WorldSave.save(world, "Debug-Prüfung", DEBUG_SAVE_ID)
	var save_ms: float = (Time.get_ticks_usec() - start_us) / 1000.0
	if not saved.ok():
		print("Speichern/Laden %s: Speichern fehlgeschlagen: %s  [ABWEICHUNG]" % [label, saved.error])
		return
	start_us = Time.get_ticks_usec()
	var loaded: WorldSave.LoadResult = WorldSave.load_save(DEBUG_SAVE_ID)
	var load_ms: float = (Time.get_ticks_usec() - start_us) / 1000.0
	WorldSave.delete_save(DEBUG_SAVE_ID)
	if not loaded.ok():
		print("Speichern/Laden %s: Laden fehlgeschlagen: %s  [ABWEICHUNG]" % [label, loaded.error])
		return

	var same_state: bool = WorldSave.world_json(loaded.world) == WorldSave.world_json(world)
	loaded.world.advance_to_year_end()
	var same_end: bool = _world_fingerprint(loaded.world) == want
	print("Speichern/Laden %s (%s): Datei %.1f KB (JSON %.1f KB), Speichern %.0f ms, Laden %.0f ms, Zustand gleich %s, bis Jahresende gleich wie ohne Speichern %s  [%s]" % [
		label, where, saved.file_bytes / 1024.0, saved.json_bytes / 1024.0, save_ms, load_ms,
		"ja" if same_state else "NEIN", "ja" if same_end else "NEIN",
		"OK" if same_state and same_end else "ABWEICHUNG"])


## Kaputte, fremde und zu neue Dateien müssen eine Meldung ergeben, keinen Absturz.
func _print_save_error_checks() -> void:
	var cases: Array = [
		["kein JSON", WorldSave.from_json("{kaputt")],
		["fremde Datei", WorldSave.from_json("{\"hallo\": 1}")],
		["zu neue Version", WorldSave.from_json("{\"format\": \"%s\", \"version\": 99, \"world\": {}}" % WorldSave.FORMAT_ID)],
		["Feld fehlt", WorldSave.from_json("{\"format\": \"%s\", \"version\": 1, \"world\": {\"year\": 2026}}" % WorldSave.FORMAT_ID)],
		["fehlender Spielstand", WorldSave.load_save("_gibt_es_nicht")],
	]
	# Datei mit Müll statt gzip
	DirAccess.make_dir_recursive_absolute(WorldSave.SAVE_DIR)
	var file := FileAccess.open(WorldSave.data_path(DEBUG_SAVE_ID), FileAccess.WRITE)
	if file != null:
		file.store_string("das ist kein Spielstand")
		file.close()
	cases.append(["nicht entpackbar", WorldSave.load_save(DEBUG_SAVE_ID)])
	WorldSave.delete_save(DEBUG_SAVE_ID)

	for case: Array in cases:
		var result: WorldSave.LoadResult = case[1]
		var handled: bool = not result.ok() and not result.error.is_empty()
		print("Spielstand-Fehlerfall %s: „%s“  [%s]" % [case[0], result.error.replace("
", " "),
				"OK" if handled else "ABWEICHUNG, Fehler nicht erkannt"])
