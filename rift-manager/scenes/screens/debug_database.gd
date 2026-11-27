extends Control
## Testscreen: zeigt, was das Autoload "Database" geladen hat, und gibt die Prüfungen
## mit Sollwerten in der Ausgabe aus ([OK] / [ABWEICHUNG]).
## Alle Ligen (nach Tier sortiert) mit ihren Teams, absteigend nach Overall.
##
## Zwei Varianten:
## - Schnelle Prüfung (Standard): alle Sollwerte, ein Welt-Jahr, Speichern/Laden im
##   Speicher an mehreren Stellen dieses Jahres und über den Jahreswechsel.
## - Volle Prüfung (full_check im Inspector an, oder Szene debug_database_full.tscn):
##   dazu Plausibilität (2000 Spiele), wochenweise = am Stück, Speichern/Laden über
##   Dateien an weiteren Stellen, Spielstandgröße, 10 Jahre Weltentwicklung und
##   Speichern/Laden über zwei Jahre.

## Volle Prüfung mit allen langen Läufen (siehe oben). Standard: aus.
@export var full_check: bool = false

@onready var _summary_label: Label = %SummaryLabel
@onready var _league_tree: Tree = %LeagueTree


func _ready() -> void:
	var start_ms: int = Time.get_ticks_msec()
	print("=== Prüfung: %s ===" % ("voll" if full_check else "schnell (volle Prüfung: full_check im Inspector)"))
	_print_rng_check()
	_print_match_check()
	_print_season_check()
	_print_playoff_rounds_check()
	if full_check:
		_print_plausibility_check()
	var reference: World = _print_world_check()
	_print_tournament_checks()
	_print_save_check(reference)
	if full_check:
		_print_offseason_check()
	print("=== Prüfung %s fertig in %.1f s ===" % ["voll" if full_check else "schnell",
			(Time.get_ticks_msec() - start_ms) / 1000.0])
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
## Festgehaltene Spielstände aus dem Referenz-Jahr: Bezeichnung -> {"json", "state", "where"}.
var _captures: Dictionary = {}


func _print_world_check() -> World:
	var expected: Dictionary = {
		# Split 3 seit Teil 4b (MSI): Die MSI-Teams kommen mit anderer Form, Chemistry
		# und Entwicklung in Split 3 zurück, deshalb neue Meister in LCK, LPL, LEC, LCS.
		"LCK": "S1 GSS, S2 BYN, S3 BYN",
		"LPL": "S1 HPT, S2 HPT, S3 HPT",
		"LEC": "S1 BPS, S2 ALB, S3 ALB",
		"LCS": "S1 C7, S2 COLA, S3 C7",
		"CBLOL": "S1 COPA, S2 TAI, S3 TAI",
		"LCP": "S1 PHO, S2 PHO, S3 PSS",
	}
	var database_before: String = _database_fingerprint()

	# Referenz-Jahr Woche für Woche. Dabei wird an drei Stellen der Zustand im
	# Speicher als Spielstand festgehalten (für _print_save_check, ohne Extra-Läufe).
	# Gemessen wird nur die Simulation (advance_week), aufgeteilt nach Phasenart; die
	# Spielstände für die Prüfung werden extra gemessen.
	var sim_us: Dictionary = {"Splits": 0, "Turniere": 0, "Offseason": 0, "leere Wochen": 0}
	var capture_us: int = 0
	var at_once: World = _new_world(1)
	_captures.clear()
	var stops: Array = [["mitten in Playoffs", _stop_in_playoffs], ["mitten in der Worlds-Swiss-Stage", _stop_in_worlds_swiss],
		["vor der Offseason", _stop_before_offseason]]
	while at_once.year == World.START_YEAR:
		for stop: Array in stops:
			var label: String = stop[0]
			if not _captures.has(label) and (stop[1] as Callable).call(at_once):
				var capture_start: int = Time.get_ticks_usec()
				_captures[label] = {"json": WorldSave.to_json(at_once), "state": WorldSave.world_json(at_once),
					"where": "Woche %d, %s" % [at_once.week + 1, at_once.current_phase()["name"]]}
				capture_us += Time.get_ticks_usec() - capture_start
		var phase: Dictionary = at_once.current_phase()
		var kind: String = "Splits" if int(phase["split"]) > 0 else ("Turniere" if phase.has("tournament")
				else ("Offseason" if phase.has("offseason") and at_once.week_in_phase() == 0 else "leere Wochen"))
		var week_start: int = Time.get_ticks_usec()
		at_once.advance_week()
		sim_us[kind] = int(sim_us[kind]) + Time.get_ticks_usec() - week_start
	var sim_total: int = 0
	var breakdown: PackedStringArray = []
	for kind: String in sim_us:
		sim_total += int(sim_us[kind])
		breakdown.append("%s %.2f s" % [kind, int(sim_us[kind]) / 1000000.0])
	var seconds: float = sim_total / 1000000.0

	for wl: World.WorldLeague in at_once.leagues:
		var parts: PackedStringArray = []
		for r: World.SplitRecord in wl.records:
			parts.append("S%d %s" % [r.split, r.champion])
		var got: String = ", ".join(parts)
		var want: String = expected.get(wl.id(), "?")
		print("Welt Seed 1, Jahr %d, %s: %s  [%s]" % [World.START_YEAR, wl.id(), got,
				"OK" if got == want else "ABWEICHUNG, erwartet: " + want])
	var fs: Tournament = at_once.get_tournament(World.START_YEAR, "first_stand")
	var fs_got: String = _first_stand_text(fs) if fs != null else "(kein First Stand)"
	var fs_want: String = "Teilnehmer GSS (LCK 1), HPT (LPL 1), BPS (LEC 1), C7 (LCS 1), COPA (CBLOL 1), PHO (LCP 1), DTS (LCK 2), LTD (LPL 2) | Gruppe A HPT, C7, COPA, DTS -> DTS, HPT | Gruppe B GSS, BPS, PHO, LTD -> GSS, LTD | K.-o. DTS 3:0 LTD, GSS 1:3 HPT, DTS 3:2 HPT | Sieger DTS (Korea)"
	print("Welt Seed 1, First Stand %d: %s  [%s]" % [World.START_YEAR, fs_got,
			"OK" if fs_got == fs_want else "ABWEICHUNG, erwartet: " + fs_want])
	var msi: Tournament = at_once.get_tournament(World.START_YEAR, "msi")
	var msi_got: String = _msi_text(msi) if msi != null else "(kein MSI)"
	var msi_want: String = "Direkt BYN, HPT, ALB, COLA, TAI, PHO, GSS (LCK 2 (First-Stand-Bonus)) | Play-In LTD, LUM, C7, NMK -> LTD | Sieger HPT (China), Finalist LTD (China)"
	print("Welt Seed 1, MSI %d: %s  [%s]" % [World.START_YEAR, msi_got,
			"OK" if msi_got == msi_want else "ABWEICHUNG, erwartet: " + msi_want])
	var worlds: Tournament = at_once.get_tournament(World.START_YEAR, "worlds")
	var worlds_got: String = _worlds_text(worlds) if worlds != null else "(keine Worlds)"
	var worlds_want: String = "MSI-Sieger HPT | Play-In SBD, FJH, GGG, PHO -> FJH | Zusatzplatz TCW (China) | Swiss weiter HPT, TCW, BYN, C7, LTD, DTS, TOR, FJH | Viertelfinale HPT-DTS, C7-LTD, TCW-FJH, BYN-TOR | Sieger BYN (Korea), Finalist DTS (Korea), Halbfinalisten LTD, FJH"
	print("Welt Seed 1, Worlds %d: %s  [%s]" % [World.START_YEAR, worlds_got,
			"OK" if worlds_got == worlds_want else "ABWEICHUNG, erwartet: " + worlds_want])
	if worlds != null and worlds.stages.size() > 1 and worlds.stages[1] is SwissStage:
		_print_swiss_rules("Welt Seed 1, Worlds Swiss Stage", worlds, worlds.stages[1] as SwissStage)
	print("Welt: Jahr %d gespielt in %.2f s, nur Simulation (%d Ligen, %d Wochen; %s). Dazu %.2f s für die Prüf-Spielstände (nicht Teil der Simulation)." % [
		World.START_YEAR, seconds, at_once.leagues.size(), World.weeks_per_year(), ", ".join(breakdown),
		capture_us / 1000000.0])

	if full_check:
		var in_one: World = _new_world(1)
		in_one.advance_to_year_end()
		var same: bool = _world_fingerprint(in_one) == _world_fingerprint(at_once) \
				and WorldSave.world_json(in_one) == WorldSave.world_json(at_once)
		print("Welt Seed 1: wochenweise (%d Wochen) = bis Jahresende am Stück  [%s]" % [World.weeks_per_year(),
				"OK" if same else "ABWEICHUNG"])

	print("Database nach dem Welt-Jahr unverändert  [%s]" % (
			"OK" if _database_fingerprint() == database_before else "ABWEICHUNG, Database wurde verändert"))
	return at_once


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
	for t: Tournament in world.tournaments:
		parts.append(_tournament_fingerprint(t))
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			parts.append("frei %s: %s" % [region, _player_fingerprint(p)])
	for r: World.YearRecord in world.year_records:
		parts.append("Jahr %d: vorher %d, Rücktritte %s, Rookies %s, Nachrücker %s, Meister %s, Turniere %s, Schnappschuss %s" % [
			r.year, r.players_before, str(r.retired), str(r.rookies), str(r.promoted), str(r.champions),
			str(r.tournament_winners), str(r.snapshot)])
	return "\n".join(parts)


## Ergebnis eines Turniers als Text: alle Paarungen mit Einzelspielen, Platzierung
## und der Stand der Turnier-Teams.
func _tournament_fingerprint(t: Tournament) -> String:
	var parts: PackedStringArray = ["%s %d: Sieger %s, Platzierung %s" % [t.id, t.year, t.champion,
		",".join(PackedStringArray(t.placements()))]]
	for m: TournamentMatch in t.all_matches():
		if m.series == null:
			parts.append("%s %s-%s offen" % [m.label, m.team_a, m.team_b])
			continue
		var games: PackedStringArray = []
		for g: MatchResult in m.series.games:
			games.append("%s%d/%d" % [g.winner, g.duration, g.gold14])
		parts.append("%s %s %d:%d %s [%s]" % [m.label, m.team_a, m.series.wins_a, m.series.wins_b, m.team_b, ",".join(games)])
	for team: Team in t.teams():
		parts.append(_team_fingerprint(team))
	return "\n".join(parts)


## MSI kurz: Direkteinsteiger, Play-In mit Sieger, Sieger und Finalist mit Region.
func _msi_text(t: Tournament) -> String:
	var direct: PackedStringArray = []
	var play_in: PackedStringArray = []
	for e: Tournament.Entry in t.entries:
		if e.stage == 1:
			direct.append(e.short if e.label.ends_with(" 1") else "%s (%s)" % [e.short, e.label])
		else:
			play_in.append(e.short)
	var pi_winner: String = ", ".join(PackedStringArray(t.stages[0].advancing())) if t.stages.size() > 0 else ""
	return "Direkt %s | Play-In %s -> %s | Sieger %s (%s), Finalist %s (%s)" % [", ".join(direct),
		", ".join(play_in), pi_winner, t.champion, t.champion_region(), t.runner_up(), t.runner_up_region()]


## Worlds kurz: MSI-Sieger, Play-In, Zusatzplatz, Swiss-Weitergekommene, Viertelfinale,
## Sieger, Finalist und Halbfinalisten.
func _worlds_text(t: Tournament) -> String:
	var msi_winner: String = ""
	var extra: String = ""
	var play_in: PackedStringArray = []
	for e: Tournament.Entry in t.entries:
		if e.label.begins_with("MSI-Sieger"):
			msi_winner = e.short
		elif e.label.ends_with("(MSI-Zusatzplatz)"):
			extra = "%s (%s)" % [e.short, e.region]
		elif e.stage == 0:
			play_in.append(e.short)
	var parts: PackedStringArray = ["MSI-Sieger " + msi_winner]
	if t.stages.size() > 0:
		parts.append("Play-In %s -> %s" % [", ".join(play_in), ", ".join(PackedStringArray(t.stages[0].advancing()))])
	parts.append("Zusatzplatz " + extra)
	if t.stages.size() > 1:
		parts.append("Swiss weiter " + ", ".join(PackedStringArray(t.stages[1].advancing())))
	if t.stages.size() > 2:
		var qf: PackedStringArray = []
		for m: TournamentMatch in t.stages[2].all_matches():
			if m.round_number == 1:
				qf.append("%s-%s" % [m.team_a, m.team_b])
		parts.append("Viertelfinale " + ", ".join(qf))
	parts.append("Sieger %s (%s), Finalist %s (%s), Halbfinalisten %s" % [t.champion, t.champion_region(),
		t.runner_up(), t.runner_up_region(), ", ".join(PackedStringArray(t.semifinalists()))])
	return " | ".join(parts)


## Swiss-Regeln an einer gespielten Swiss-Stufe: jedes Team bei 3 Siegen oder 3
## Niederlagen, keine doppelten Paarungen, Duelle derselben Region nur in Runden, in
## denen die Paarung die Regionsregel lockern musste, Bo1/Bo3 und Ausscheiden richtig,
## erste Runde obere gegen untere Hälfte der Setzliste.
func _print_swiss_rules(label: String, t: Tournament, stage: SwissStage) -> void:
	var ends_ok: bool = true
	for short: String in stage.seeds:
		var rec: Array = stage.records[short]
		ends_ok = ends_ok and (int(rec[0]) == 3) != (int(rec[1]) == 3)
	var seen: Dictionary = {}
	var duplicates: int = 0
	var region_duels: PackedStringArray = []
	var region_ok: bool = true
	var bo_ok: bool = true
	var pots_ok: bool = true
	var wins: Dictionary = {}
	var lost: Dictionary = {}
	var half: int = stage.seeds.size() / 2
	for m: TournamentMatch in stage.matches:
		var key: String = SwissStage._key(m.team_a, m.team_b)
		if seen.has(key):
			duplicates += 1
		seen[key] = true
		if t.region_of(m.team_a) == t.region_of(m.team_b):
			region_duels.append("R%d %s-%s" % [m.round_number, m.team_a, m.team_b])
			var level: int = stage.pairing_levels[m.round_number - 1] if m.round_number <= stage.pairing_levels.size() else 0
			region_ok = region_ok and level >= 1
		if m.round_number == 1:
			pots_ok = pots_ok and stage.seeds.find(m.team_a) < half and stage.seeds.find(m.team_b) >= half
		var wa: int = int(wins.get(m.team_a, 0))
		var la: int = int(lost.get(m.team_a, 0))
		var wb: int = int(wins.get(m.team_b, 0))
		var lb: int = int(lost.get(m.team_b, 0))
		var decider: bool = wa == 2 or la == 2 or wb == 2 or lb == 2
		bo_ok = bo_ok and m.best_of == (3 if decider else 1) and m.elimination == (la == 2 or lb == 2)
		wins[m.winner] = int(wins.get(m.winner, 0)) + 1
		lost[m.loser] = int(lost.get(m.loser, 0)) + 1
	var ok: bool = ends_ok and duplicates == 0 and region_ok and bo_ok and pots_ok and stage.qualified.size() == 8
	print("%s: %d Runden, %d Serien, Lockerung je Runde %s; alle bei 3 Siegen oder 3 Niederlagen %s, doppelte Paarungen %d, Duelle derselben Region %s, Bo1/Bo3 und Ausscheiden richtig %s, Runde 1 nach Lostöpfen %s  [%s]" % [
		label, stage.steps_played, stage.matches.size(), str(stage.pairing_levels), "ja" if ends_ok else "NEIN",
		duplicates, ", ".join(region_duels) if not region_duels.is_empty() else "keine",
		"ja" if bo_ok else "NEIN", "ja" if pots_ok else "NEIN", "OK" if ok else "ABWEICHUNG"])


## First Stand kurz: Teilnehmer, Gruppen, K.-o.-Ergebnisse, Sieger.
func _first_stand_text(t: Tournament) -> String:
	var entries: PackedStringArray = []
	for e: Tournament.Entry in t.entries:
		entries.append("%s (%s)" % [e.short, e.label])
	var parts: PackedStringArray = ["Teilnehmer " + ", ".join(entries)]
	if t.stages.size() > 0 and t.stages[0] is GroupStage:
		for g: TournamentStage in (t.stages[0] as GroupStage).groups:
			parts.append("%s %s -> %s" % [g.name, ", ".join(PackedStringArray(g.seeds)),
				", ".join(PackedStringArray(g.advancing()))])
	if t.stages.size() > 1:
		var ko: PackedStringArray = []
		for m: TournamentMatch in t.stages[1].all_matches():
			if m.series != null:
				ko.append("%s %d:%d %s" % [m.team_a, m.series.wins_a, m.series.wins_b, m.team_b])
		parts.append("K.-o. " + ", ".join(ko))
	parts.append("Sieger %s (%s)" % [t.champion, t.champion_region()])
	return " | ".join(parts)


## Stand aller Teams in der Database als Text.
func _database_fingerprint() -> String:
	var parts: PackedStringArray = []
	for team: Team in Database.get_all_teams():
		parts.append(_team_fingerprint(team))
	return "\n".join(parts)


func _team_fingerprint(team: Team) -> String:
	var players: PackedStringArray = []
	for p: Player in team.players:
		players.append(_player_fingerprint(p))
	return "%s %.6f %s" % [team.short, team.chemistry, "; ".join(players)]


## Spielstände (Teil 3): Welt Seed 1 an zwei Stellen speichern, in eine neue Welt
## laden und bis Jahresende weiterspielen. Muss exakt dasselbe ergeben wie ohne
## Speichern. Dazu Dateigröße, Speicher- und Ladezeit und die Fehlerfälle.
const DEBUG_SAVE_ID: String = "_debug_pruefung"


## Speichern/Laden. Schnell: die im Referenz-Jahr festgehaltenen Stände laden, bis
## Jahresende weiterspielen und mit der Referenz vergleichen (Fingerabdruck und der
## komplette Weltzustand als JSON, also auch Vereinslose, Chronik und Turniere);
## dazu die Referenz nach dem Jahreswechsel über eine Datei. Voll: zusätzlich
## Datei-Spielstände an weiteren Stellen und Größe des größten Stands im Jahr.
func _print_save_check(reference: World) -> void:
	var want: String = _world_fingerprint(reference)
	var want_state: String = WorldSave.world_json(reference)
	for label: String in _captures:
		var capture: Dictionary = _captures[label]
		var loaded: WorldSave.LoadResult = WorldSave.from_json(capture["json"])
		if not loaded.ok():
			print("Speichern/Laden %s: Laden fehlgeschlagen: %s  [ABWEICHUNG]" % [label, loaded.error])
			continue
		var same_state: bool = WorldSave.world_json(loaded.world) == capture["state"]
		loaded.world.advance_to_year_end()
		var same_end: bool = _world_fingerprint(loaded.world) == want and WorldSave.world_json(loaded.world) == want_state
		print("Speichern/Laden %s (%s): Zustand gleich %s, bis Jahresende gleich wie ohne Speichern %s  [%s]" % [
			label, capture["where"], "ja" if same_state else "NEIN", "ja" if same_end else "NEIN",
			"OK" if same_state and same_end else "ABWEICHUNG"])

	# Nach dem Jahreswechsel über eine echte Datei (gzip, Infodatei)
	var saved: WorldSave.SaveResult = WorldSave.save(reference, "Debug-Prüfung", DEBUG_SAVE_ID)
	var loaded_file: WorldSave.LoadResult = WorldSave.load_save(DEBUG_SAVE_ID)
	WorldSave.delete_save(DEBUG_SAVE_ID)
	var file_ok: bool = saved.ok() and loaded_file.ok() and WorldSave.world_json(loaded_file.world) == want_state
	print("Speichern/Laden nach dem Jahreswechsel über Datei (Jahr %d, Woche %d): Datei %.1f KB (JSON %.1f KB), Zustand gleich %s  [%s]" % [
		reference.year, reference.week + 1, saved.file_bytes / 1024.0, saved.json_bytes / 1024.0,
		"ja" if file_ok else "NEIN", "OK" if file_ok else "ABWEICHUNG " + saved.error + loaded_file.error])

	if full_check:
		_save_load_case("Woche 20", want, _stop_at_week_20)
		_save_load_case("mitten in Playoffs (Datei)", want, _stop_in_playoffs)
		# Größter Stand im Jahr: letzte Woche der Offseason, alle drei Splits voll gespeichert
		var full: World = _new_world(1)
		while full.week < World.weeks_per_year() - 1:
			full.advance_week()
		var big: WorldSave.SaveResult = WorldSave.save(full, "Debug-Prüfung", DEBUG_SAVE_ID)
		WorldSave.delete_save(DEBUG_SAVE_ID)
		print("Spielstand Jahresende (3 volle Splits): Datei %.1f KB, JSON entpackt %.1f KB  [%s]" % [
			big.file_bytes / 1024.0, big.json_bytes / 1024.0, "OK" if big.ok() else big.error])

	_print_save_error_checks()


func _stop_at_week_20(world: World) -> bool:
	return world.week + 1 >= 20  # Anzeige "Woche 20" = 19 Wochen gespielt


func _stop_in_worlds_swiss(world: World) -> bool:
	var t: Tournament = world.get_tournament(world.year, "worlds")
	if t == null or t.done or t.stage_index != 1:
		return false
	var steps: int = t.stages[1].steps_played
	return steps > 0 and steps < 5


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
		print("Spielstand-Fehlerfall %s: „%s“  [%s]" % [case[0], result.error.replace("\n", " "),
				"OK" if handled else "ABWEICHUNG, Fehler nicht erkannt"])


## Turnier-Bausteine (Teil 4a) mit festen Seeds: Double Elimination (8 Teams, Sollwert
## aus dem Python-Spiegel), Swiss (16 Teams, Regeln), Single Elimination mit
## Freilosen (6 Teams) und Speichern/Laden mitten im Turnier.
func _print_tournament_checks() -> void:
	_check_double_elim()
	_check_swiss()
	_check_single_elim_byes()
	_check_tournament_save()


## Die ersten count Teams einer Liga in der Reihenfolge von teams.csv.
func _first_teams(league: String, count: int) -> Array[Team]:
	var result: Array[Team] = []
	for team: Team in Database.get_teams_in_league(league):
		if result.size() < count:
			result.append(team)
	return result


## Teilnehmer aus Database-Teams; Region aus leagues.csv.
func _entries_for(teams: Array[Team]) -> Array[Tournament.Entry]:
	var result: Array[Tournament.Entry] = []
	for team: Team in teams:
		var e := Tournament.Entry.new()
		e.short = team.short
		e.name = team.name
		var league: League = Database.get_league_def(team.league)
		e.region = league.region if league != null else team.league
		e.league_id = team.league
		e.label = team.league
		result.append(e)
	return result


func _check_double_elim() -> void:
	var teams: Array[Team] = _first_teams("LCK", 8)
	var t: Tournament = Tournament.create("test_de", 2026, 4711, teams, _entries_for(teams),
			{"stages": [{"type": "double_elim", "best_of": 3, "best_of_final": 5}]})
	while t.play_step():
		pass
	var stage: BracketStage = t.stages[0]
	var played: int = 0
	var losses: Dictionary = {}
	for m: TournamentMatch in stage.matches:
		if m.series != null:
			played += 1
			losses[m.loser] = int(losses.get(m.loser, 0)) + 1
	var final_match: TournamentMatch = stage.matches[stage.matches.size() - 1]
	var rules_ok: bool = t.done and played == 14 and t.placements().size() == 8
	for team: Team in teams:
		var n: int = int(losses.get(team.short, 0))
		if team.short == t.champion:
			rules_ok = rules_ok and n <= 1
		elif team.short == final_match.loser:
			rules_ok = rules_ok and (n == 1 or n == 2)
		else:
			rules_ok = rules_ok and n == 2
	var got: String = "Sieger %s, %d Serien, Grand Final %s %d:%d %s" % [t.champion, played,
		final_match.team_a, final_match.series.wins_a, final_match.series.wins_b, final_match.team_b]
	var want: String = "Sieger BYN, 14 Serien, Grand Final BYN 3:1 DTS"
	print("Turnier Double Elimination 8 Teams, Seed 4711: %s, Regeln %s  [%s]" % [got,
		"ok" if rules_ok else "VERLETZT", "OK" if rules_ok and got == want else "ABWEICHUNG, erwartet: " + want])


func _check_swiss() -> void:
	var teams: Array[Team] = []
	for pair: Array in [["LCK", 3], ["LPL", 3], ["LEC", 3], ["LCS", 3], ["CBLOL", 2], ["LCP", 2]]:
		teams.append_array(_first_teams(pair[0], pair[1]))
	var t: Tournament = Tournament.create("test_swiss", 2026, 99, teams, _entries_for(teams),
			{"stages": [{"type": "swiss", "wins": 3, "losses": 3, "best_of": 1, "best_of_decider": 3,
				"avoid_same_region": true}]})
	while t.play_step():
		pass
	var stage: SwissStage = t.stages[0]
	var ends_ok: bool = true
	for team: Team in teams:
		var rec: Array = stage.records[team.short]
		ends_ok = ends_ok and (int(rec[0]) == 3) != (int(rec[1]) == 3)
	var seen: Dictionary = {}
	var duplicates: int = 0
	var same_region: int = 0
	var bo_ok: bool = true
	var wins: Dictionary = {}
	var lost: Dictionary = {}
	for m: TournamentMatch in stage.matches:
		var key: String = SwissStage._key(m.team_a, m.team_b)
		if seen.has(key):
			duplicates += 1
		seen[key] = true
		if t.region_of(m.team_a) == t.region_of(m.team_b):
			same_region += 1
		var wa: int = int(wins.get(m.team_a, 0))
		var la: int = int(lost.get(m.team_a, 0))
		var wb: int = int(wins.get(m.team_b, 0))
		var lb: int = int(lost.get(m.team_b, 0))
		var decider: bool = wa == 2 or la == 2 or wb == 2 or lb == 2
		bo_ok = bo_ok and m.best_of == (3 if decider else 1) and m.elimination == (la == 2 or lb == 2)
		wins[m.winner] = int(wins.get(m.winner, 0)) + 1
		lost[m.loser] = int(lost.get(m.loser, 0)) + 1
	var got: String = "%d Runden, %d Serien, weiter %s" % [stage.steps_played, stage.matches.size(),
		", ".join(PackedStringArray(stage.qualified))]
	var want: String = "5 Runden, 33 Serien, weiter GSS, LTD, BYN, TQP, TAI, DTS, HPT, PSS"
	var ok: bool = t.done and ends_ok and duplicates == 0 and same_region == 0 and bo_ok \
			and stage.qualified.size() == 8 and stage.eliminated.size() == 8 and stage.steps_played <= 5
	print("Turnier Swiss 16 Teams, Seed 99: %s; alle bei 3 Siegen oder 3 Niederlagen %s, doppelte Paarungen %d, Duelle derselben Region %d, Bo1/Bo3 und Ausscheiden richtig %s  [%s]" % [
		got, "ja" if ends_ok else "NEIN", duplicates, same_region, "ja" if bo_ok else "NEIN",
		"OK" if ok and got == want else "ABWEICHUNG, erwartet: " + want])


func _check_single_elim_byes() -> void:
	var teams: Array[Team] = _first_teams("LEC", 6)
	var t: Tournament = Tournament.create("test_ko", 2026, 7, teams, _entries_for(teams),
			{"stages": [{"type": "single_elim", "best_of": 3}]})
	var first_round: PackedStringArray = []
	t.play_step()
	for m: TournamentMatch in t.stages[0].all_matches():
		if m.round_number == 1 and m.series != null:
			first_round.append("%s-%s" % [m.team_a, m.team_b])
	while t.play_step():
		pass
	var played: int = 0
	for m: TournamentMatch in t.stages[0].all_matches():
		if m.series != null:
			played += 1
	# Setzplatz 1 und 2 haben Freilose: In Runde 1 spielen nur 3-6 und 4-5.
	var s: Array[String] = t.stages[0].seeds
	var expected_r1: String = "%s-%s,%s-%s" % [s[3], s[4], s[2], s[5]]
	var ok: bool = t.done and played == 5 and ",".join(first_round) == expected_r1 and not t.champion.is_empty()
	print("Turnier K.-o. 6 Teams mit Freilosen: Runde 1 %s, %d Serien, Sieger %s  [%s]" % [
		",".join(first_round), played, t.champion, "OK" if ok else "ABWEICHUNG, Runde 1 erwartet: " + expected_r1])


## Speichern/Laden mitten im Turnier: First-Stand-Format mit den Tier-1-Teams, nach
## zwei Schritten (mitten in der Gruppenphase) als JSON gespeichert und geladen.
## Beide spielen zu Ende; das Ergebnis muss gleich sein.
func _check_tournament_save() -> void:
	var teams: Array[Team] = []
	for league: String in ["LCK", "LPL", "LEC", "LCS", "CBLOL", "LCP", "LCK", "LPL"]:
		for team: Team in Database.get_teams_in_league(league):
			if not teams.has(team):
				teams.append(team)
				break
	var original: Tournament = Tournament.create("first_stand", 2026, 12345, teams, _entries_for(teams))
	original.play_step()
	original.play_step()
	var json: String = WorldSave.tournament_json(original)
	var errors: PackedStringArray = []
	var loaded: Tournament = WorldSave.tournament_from_json(json, errors)
	if loaded == null:
		print("Turnier speichern/laden: Laden fehlgeschlagen: %s  [ABWEICHUNG]" % "; ".join(errors))
		return
	var same_state: bool = WorldSave.tournament_json(loaded) == json
	original.advance_week(1)
	loaded.advance_week(1)
	var same_end: bool = _tournament_fingerprint(original) == _tournament_fingerprint(loaded)
	print("Turnier speichern/laden mitten in der Gruppenphase: Zustand gleich %s, zu Ende gespielt gleich %s, Sieger %s  [%s]" % [
		"ja" if same_state else "NEIN", "ja" if same_end else "NEIN", original.champion,
		"OK" if same_state and same_end else "ABWEICHUNG"])


func _player_fingerprint(p: Player) -> String:
	return "%s %d %s %.6f %.6f %d %d %s" % [p.display_name(), p.age, str(p.stats()), p.form, p.english,
		p.potential, p.charisma, ",".join(p.traits)]


## Offseason (Teil 5) und Prüfung aus dem GDD-Abschnitt Weltentwicklung: Welt Seed 1
## über 10 Jahre. Pro Jahr Liga-Schnitt OVR, Rücktritte, Rookies, Weltmeister,
## ältester Stammspieler und Stammspieler ab 30. Ziele aus dem GDD: Liga-Schnitt
## bleibt innerhalb von ±2 OVR, rund 8 % Rücktritte pro Jahr (geprüft: Schnitt 6–10 %).
## Dazu: keine doppelten Gamertags, Spielerinnen je Rolle und Region, Speichern/Laden
## über den Jahreswechsel, Laufzeit und Spielstandgröße nach 10 Jahren.
func _print_offseason_check() -> void:
	var world: World = _new_world(1)
	var base: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		base[wl.id()] = _league_average(wl)
	var parts: PackedStringArray = []
	for wl: World.WorldLeague in world.leagues:
		parts.append("%s %.1f" % [wl.id(), base[wl.id()]])
	print("Weltentwicklung Start: Liga-Schnitt OVR %s" % ", ".join(parts))

	var start_ms: int = Time.get_ticks_msec()
	var max_dev: float = 0.0
	var rates: Array[float] = []
	var after_two_years: String = ""
	var after_two_years_state: String = ""
	for i: int in 10:
		var year: int = world.year
		world.advance_to_year_end()
		var rec: World.YearRecord = world.get_year_record(year)
		var averages: PackedStringArray = []
		for wl: World.WorldLeague in world.leagues:
			var avg: float = _league_average(wl)
			max_dev = maxf(max_dev, absf(avg - float(base[wl.id()])))
			averages.append("%s %.1f" % [wl.id(), avg])
		var rate: float = float(rec.retired.size()) / maxi(1, rec.players_before) if rec != null else 0.0
		rates.append(rate)
		var oldest: Player = null
		var oldest_team: String = ""
		var over_30: int = 0
		for wl: World.WorldLeague in world.leagues:
			for team: Team in wl.teams:
				for p: Player in team.players:
					if p.age >= 30:
						over_30 += 1
					if oldest == null or p.age > oldest.age:
						oldest = p
						oldest_team = team.short
		var worlds: Tournament = world.get_tournament(year, "worlds")
		var pool: int = 0
		for region: String in world.regions():
			pool += world.free_agents_in(region).size()
		print("Weltentwicklung %d: %s | Rücktritte %d (%.1f %%), Rookies %d, Vereinslose %d | Weltmeister %s | ältester Stammspieler %s (%s, %d) | Stammspieler ab 30: %d" % [
			year, ", ".join(averages), rec.retired.size() if rec != null else 0, rate * 100.0,
			rec.rookies.size() if rec != null else 0, pool, worlds.champion if worlds != null else "-",
			oldest.display_name(), oldest_team, oldest.age, over_30])
		if i == 1:
			after_two_years = _world_fingerprint(world)
			after_two_years_state = WorldSave.world_json(world)
	var seconds: float = (Time.get_ticks_msec() - start_ms) / 1000.0
	var avg_rate: float = 0.0
	for r: float in rates:
		avg_rate += r
	avg_rate /= rates.size()
	print("Weltentwicklung Ziel Liga-Schnitt ±2 OVR: größte Abweichung %.2f  [%s]" % [max_dev,
		"OK" if max_dev <= 2.0 else "ABWEICHUNG"])
	print("Weltentwicklung Ziel rund 8 %% Rücktritte pro Jahr: Schnitt %.1f %%  [%s]" % [avg_rate * 100.0,
		"OK" if avg_rate >= 0.06 and avg_rate <= 0.10 else "ABWEICHUNG"])

	# Gamertags eindeutig (aktive Spieler und alle Schnappschüsse)
	var seen: Dictionary = {}
	var duplicates: PackedStringArray = []
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				_note_name(p.display_name(), seen, duplicates)
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			_note_name(p.display_name(), seen, duplicates)
	print("Weltentwicklung: Gamertags der aktiven Spieler eindeutig (%d Spieler)  [%s]" % [seen.size(),
		"OK" if duplicates.is_empty() else "ABWEICHUNG, doppelt: " + ", ".join(duplicates)])

	# Spielerinnen: mindestens spielerinnen_min_je_rolle je Rolle und Region
	var minimum: int = int(PlayerGenerator.param("spielerinnen_min_je_rolle", 3))
	var missing: PackedStringArray = []
	for region: String in world.regions():
		for role: String in RiftSim.ROLES:
			var n: int = world._count_women(region, role)
			if n < minimum:
				missing.append("%s %s %d" % [region, role, n])
	print("Weltentwicklung: mindestens %d Spielerinnen je Rolle und Region  [%s]" % [minimum,
		"OK" if missing.is_empty() else "ABWEICHUNG: " + ", ".join(missing)])

	print("Weltentwicklung: 10 Jahre in %.1f s" % seconds)
	var saved: WorldSave.SaveResult = WorldSave.save(world, "Debug-Prüfung", DEBUG_SAVE_ID)
	WorldSave.delete_save(DEBUG_SAVE_ID)
	print("Weltentwicklung: Spielstand nach 10 Jahren %.1f KB (JSON %.1f KB)  [%s]" % [
		saved.file_bytes / 1024.0, saved.json_bytes / 1024.0, "OK" if saved.ok() else saved.error])

	_save_load_two_years("vor der Offseason", after_two_years, after_two_years_state, _stop_before_offseason)
	_save_load_two_years("nach dem Jahreswechsel", after_two_years, after_two_years_state, _stop_after_new_year)


func _league_average(wl: World.WorldLeague) -> float:
	var total: float = 0.0
	var n: int = 0
	for team: Team in wl.teams:
		for p: Player in team.players:
			total += p.overall()
			n += 1
	return total / maxi(1, n)


static func _note_name(name_text: String, seen: Dictionary, duplicates: PackedStringArray) -> void:
	var key: String = name_text.to_lower()
	if seen.has(key):
		duplicates.append(name_text)
	seen[key] = true


func _stop_before_offseason(world: World) -> bool:
	return world.current_phase().has("offseason") and world.week_in_phase() == 0


func _stop_after_new_year(world: World) -> bool:
	return world.year > World.START_YEAR


## Speichern an einer Stelle im ersten Jahr (oder direkt danach), laden, bis Ende des
## zweiten Jahres weiterspielen; muss dem Lauf ohne Speichern entsprechen.
func _save_load_two_years(label: String, want: String, want_state: String, stop_at: Callable) -> void:
	var world: World = _new_world(1)
	while world.year <= World.START_YEAR and not stop_at.call(world):
		world.advance_week()
	var where: String = "Jahr %d, Woche %d, %s" % [world.year, world.week + 1, world.current_phase()["name"]]
	var saved: WorldSave.SaveResult = WorldSave.save(world, "Debug-Prüfung", DEBUG_SAVE_ID)
	var loaded: WorldSave.LoadResult = WorldSave.load_save(DEBUG_SAVE_ID)
	WorldSave.delete_save(DEBUG_SAVE_ID)
	if not saved.ok() or not loaded.ok():
		print("Speichern/Laden %s: fehlgeschlagen: %s%s  [ABWEICHUNG]" % [label, saved.error, loaded.error])
		return
	var same_state: bool = WorldSave.world_json(loaded.world) == WorldSave.world_json(world)
	while loaded.world.year < World.START_YEAR + 2:
		loaded.world.advance_week()
	var same_end: bool = _world_fingerprint(loaded.world) == want and WorldSave.world_json(loaded.world) == want_state
	print("Speichern/Laden %s (%s): Zustand gleich %s, nach zwei Jahren gleich wie ohne Speichern %s  [%s]" % [
		label, where, "ja" if same_state else "NEIN", "ja" if same_end else "NEIN",
		"OK" if same_state and same_end else "ABWEICHUNG"])
