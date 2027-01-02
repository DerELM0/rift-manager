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
## Nur Messung (V8, 12.12.2026): 10 Jahre Weltentwicklung für mehrere Welt-Seeds, ohne
## Sollwerte und ohne Speichern/Laden (Szene debug_world_seeds.tscn). Seeds über die
## Kommandozeile: -- seeds=1,2,3 (Standard 1,2,3,4,5). Auswertung über die Info-Zeilen.
@export var seed_run: bool = false

## Zählt Abweichungen und Fehler in der Ausgabe für den Exit-Code (headless).
class CheckLog extends Logger:
	var deviations: int = 0
	var errors: int = 0
	var _mutex: Mutex = Mutex.new()

	func _log_message(message: String, _error: bool) -> void:
		if message.contains("[ABWEICHUNG") or message.contains("[NEU:") or message.contains("[NEUER SOLLWERT"):
			_mutex.lock()
			deviations += 1
			_mutex.unlock()

	func _log_error(_function: String, _file: String, _line: int, _code: String, _rationale: String,
			_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type != ERROR_TYPE_WARNING:
			_mutex.lock()
			errors += 1
			_mutex.unlock()


var _log: CheckLog = CheckLog.new()
var _section_ms: int = 0
var _sections: PackedStringArray = []

@onready var _summary_label: Label = %SummaryLabel
@onready var _league_tree: Tree = %LeagueTree


func _ready() -> void:
	var start_ms: int = Time.get_ticks_msec()
	OS.add_logger(_log)
	if seed_run:
		_world_seeds_run()
		print("=== Mehr-Seed-Messung fertig in %.1f s ===" % ((Time.get_ticks_msec() - start_ms) / 1000.0))
		_finish()
		return
	print("=== Prüfung: %s ===" % ("voll" if full_check else "schnell (volle Prüfung: full_check im Inspector)"))
	_section_ms = Time.get_ticks_msec()
	_print_rng_check()
	_print_name_check()
	_print_match_check()
	_print_season_check()
	_print_playoff_rounds_check()
	_section("Sollwerte Match/Saison")
	if full_check:
		_print_plausibility_check()
		_section("Plausibilität")
	var reference: World = _print_world_check()
	_section("Welt-Jahr")
	_print_tournament_checks()
	_section("Turniere")
	_print_save_check(reference)
	_section("Speichern/Laden")
	_print_money_scale_check(WorldSave.world_json(reference), 1)
	_section("Geldfaktor")
	_print_gm_checks()
	_section("GM-Grundlagen")
	_print_pause_check(reference)
	_section("Anhalten (GM2)")
	_print_market_check(reference)
	_section("Markt/Moral")
	if full_check:
		_print_offseason_check()
		_section("10 Jahre Weltentwicklung")
	print("Laufzeit je Abschnitt: " + ", ".join(_sections))
	print("=== Prüfung %s fertig in %.1f s, Abweichungen %d, Fehler %d ===" % ["voll" if full_check else "schnell",
			(Time.get_ticks_msec() - start_ms) / 1000.0, _log.deviations, _log.errors])
	if _finish():
		return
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


## Merkt die Laufzeit des Abschnitts seit dem letzten Aufruf (Zeile „Laufzeit je Abschnitt“).
func _section(label: String) -> void:
	var now: int = Time.get_ticks_msec()
	_sections.append("%s %.1f s" % [label, (now - _section_ms) / 1000.0])
	_section_ms = now


## Headless (Kommandozeile) beendet sich die Prüfung selbst: Exit-Code 0 = alles OK,
## 1 = Abweichung oder Fehler. Im Editor (F6) bleibt das Fenster offen. Gibt true zurück,
## wenn beendet wird.
func _finish() -> bool:
	OS.remove_logger(_log)
	if DisplayServer.get_name() != "headless":
		return false
	get_tree().quit(1 if _log.deviations > 0 or _log.errors > 0 else 0)
	return true


## Geldfaktor (GM0, 19.12.2026): Dieselbe Welt (Seed 1) mit Geldfaktor 1 muss bis auf Geld
## gleich sein wie die Welt mit dem Faktor aus market.csv: gleiche Ergebnisse, Kader, Werte,
## Wechsel; jeder Geldbetrag × Faktor (bis auf Rundung). want_json = Welt mit dem Faktor aus
## market.csv nach years Jahren.
func _print_money_scale_check(want_json: String, years: int) -> void:
	var factor: float = Database.money_factor
	if is_equal_approx(factor, 1.0):
		print("Geldfaktor 1: Prüfung „Welt gleich bis auf Geld × Faktor“ entfällt  [OK]")
		return
	var want: Dictionary = JSON.parse_string(want_json)
	Database.set_money_factor(1.0)
	var plain: World = _new_world(1)
	plain.user_team = str(want.get("user_team", ""))
	plain.gm_settings = GmRules.normalize(want.get("gm_settings", {}))
	while plain.year < World.START_YEAR + years:
		plain.advance_week()
	var plain_save: String = WorldSave.to_json(plain)
	Database.set_money_factor(-1.0)
	var stats: Dictionary = {"money": 0, "max_dev": 0.0, "bad": PackedStringArray()}
	_money_walk(JSON.parse_string(WorldSave.world_json(plain)), want, factor, "", stats)
	var bad: PackedStringArray = stats["bad"]
	print("Geldfaktor %s: Welt nach %d Jahr(en) gleich bis auf Geld × Faktor (%d Geldwerte, größte Rundungsabweichung %.0f €; %d Kommazahlen mit Rundungsrest unter 0,01 %%)  [%s]" % [
		str(factor), years, int(stats["money"]), float(stats["max_dev"]), int(stats.get("rest", 0)),
		"OK" if bad.is_empty() else "ABWEICHUNG: %d Stellen, z. B. %s" % [bad.size(), " | ".join(bad.slice(0, 3))]])
	if years != 1:
		return
	# Alter Spielstand (Format 20, Geld ohne Faktor, ohne GM-Daten): Beim Laden wird das Geld
	# umgerechnet und alle Autopiloten sind an. Ergebnis gleich der Welt mit Faktor, bis auf
	# Rundung (Vergleich mit Faktor 1), die GM-Einstellungen und den Posteingang (GM1: Nachricht
	# mit den Saisonzielen zum Jahreswechsel). Die Saisonziele (Format 22) entstehen beim Laden
	# neu aus dem Kader und müssen gleich sein.
	var old: Dictionary = JSON.parse_string(plain_save)
	old["version"] = 20
	for key: String in ["money_factor", "gm_settings", "orders", "inbox", "gm_name", "board_goals"]:
		(old["world"] as Dictionary).erase(key)
	var migrated: WorldSave.LoadResult = WorldSave.from_json(JSON.stringify(old))
	var stats_old: Dictionary = {"money": 0, "max_dev": 0.0, "bad": PackedStringArray()}
	var gm_ok: bool = false
	if migrated.ok():
		gm_ok = migrated.world.gm_settings == GmRules.defaults_all_autopilot()
		var got: Dictionary = JSON.parse_string(WorldSave.world_json(migrated.world))
		got.erase("gm_settings")
		got.erase("inbox")
		var want_cmp: Dictionary = want.duplicate(true)
		want_cmp.erase("gm_settings")
		want_cmp.erase("inbox")
		# Format 23 (Welt-Standards): Alte Welten spielen einheitlich mit 16 CEL-Teams weiter.
		var got_settings: Dictionary = got.get("settings", {})
		gm_ok = gm_ok and migrated.world.settings.formate == GameSettings.Formate.EINHEITLICH \
				and migrated.world.settings.cel_16_teams
		for key: String in ["formate", "cel_16_teams"]:
			(want_cmp["settings"] as Dictionary)[key] = got_settings.get(key)
		_money_walk(got, want_cmp, 1.0, "", stats_old)
	else:
		(stats_old["bad"] as PackedStringArray).append(migrated.error)
	var bad_old: PackedStringArray = stats_old["bad"]
	print("Alter Spielstand (Format 20) mit Geldfaktor 1: beim Laden umgerechnet, gleich bis auf Rundung (größte Abweichung %.0f €), Autopilot überall und Formate einheitlich mit 16 CEL-Teams %s  [%s]" % [
		float(stats_old["max_dev"]), _yes_no(gm_ok),
		"OK" if bad_old.is_empty() and gm_ok else "ABWEICHUNG: %d Stellen, z. B. %s" % [bad_old.size(), " | ".join(bad_old.slice(0, 3))]])


## Vergleicht zwei Welt-JSONs: Zahlen gleich (bis auf Rechenrest) oder × factor (Geld, bis auf
## Rundung: höchstens 20 € oder 0,1 %, z. B. Entnahme = Differenz zweier gerundeter Beträge);
## Texte gleich, Zahlen darin wie oben.
func _money_walk(a: Variant, b: Variant, factor: float, path: String, stats: Dictionary) -> void:
	var bad: PackedStringArray = stats["bad"]
	if bad.size() > 20:
		return
	a = _tagged_float(a)
	b = _tagged_float(b)
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		if (a as Dictionary).size() != (b as Dictionary).size():
			bad.append(path + " (Schlüssel)")
			return
		for k: Variant in a:
			if not (b as Dictionary).has(k):
				bad.append(path + "/" + str(k))
				continue
			_money_walk(a[k], b[k], factor, path + "/" + str(k), stats)
		return
	if typeof(a) == TYPE_ARRAY and typeof(b) == TYPE_ARRAY:
		if (a as Array).size() != (b as Array).size():
			bad.append(path + " (Länge)")
			return
		for i: int in (a as Array).size():
			_money_walk(a[i], b[i], factor, "%s/%d" % [path, i], stats)
		return
	if typeof(a) == TYPE_STRING and typeof(b) == TYPE_STRING:
		if a == b:
			return
		var ta: PackedStringArray = _split_numbers(a)
		var tb: PackedStringArray = _split_numbers(b)
		if ta.size() != tb.size():
			bad.append(path)
			return
		for i: int in ta.size():
			if ta[i] == tb[i]:
				continue
			if not (ta[i].is_valid_float() and tb[i].is_valid_float() and _money_pair(ta[i].to_float(), tb[i].to_float(), factor, stats)):
				bad.append(path)
				return
		return
	var na: bool = typeof(a) == TYPE_INT or typeof(a) == TYPE_FLOAT
	var nb: bool = typeof(b) == TYPE_INT or typeof(b) == TYPE_FLOAT
	if na and nb:
		if not _money_pair(float(a), float(b), factor, stats):
			bad.append("%s (%s gegen %s)" % [path, str(a), str(b)])
		return
	if typeof(a) != typeof(b) or a != b:
		bad.append(path)


## Zwei Zahlen gleich oder b = a × factor bis auf Rundung (zählt als Geldwert). Kommazahlen,
## die aus Geld-Verhältnissen entstehen (Zufriedenheit: Gehalt / Forderung), weichen durch
## die Rundung der Beträge leicht ab und sammeln das über Jahre an (20.12.2026 nach drei
## Jahren bis 1,5e-5); bis 1e-4 zählen sie als „Rundungsrest“.
func _money_pair(a: float, b: float, factor: float, stats: Dictionary) -> bool:
	if absf(a - b) <= 1e-9 * maxf(1.0, absf(a)):
		return true
	if absf(a - b) <= 1e-4 * maxf(1.0, absf(a)):
		stats["rest"] = int(stats.get("rest", 0)) + 1
		return true
	var dev: float = absf(b - a * factor)
	if dev <= maxf(20.0, absf(a * factor) * 0.001):
		stats["money"] = int(stats["money"]) + 1
		stats["max_dev"] = maxf(float(stats["max_dev"]), dev)
		return true
	return false


## Kommazahl, die der Spielstand als Bitmuster speichert ("f64:…"), wieder als Zahl.
static func _tagged_float(v: Variant) -> Variant:
	if typeof(v) == TYPE_STRING and str(v).begins_with(WorldSave.FLOAT_TAG):
		return str(v).substr(WorldSave.FLOAT_TAG.length()).hex_decode().decode_double(0)
	return v


## Zerlegt einen Text in Zahlen und den Rest dazwischen.
static func _split_numbers(text: String) -> PackedStringArray:
	var parts: PackedStringArray = []
	var regex: RegEx = RegEx.create_from_string("-?\\d+(\\.\\d+)?")
	var last: int = 0
	for m: RegExMatch in regex.search_all(text):
		parts.append(text.substr(last, m.get_start() - last))
		parts.append(m.get_string())
		last = m.get_end()
	parts.append(text.substr(last))
	return parts


## Gibt die ersten 5 Zufallszahlen für Seed 12345 aus, zum Vergleich mit
## RiftSim.makeRng(12345) im Web-Simulator.
func _print_rng_check() -> void:
	var rng: RiftSim.Rng = RiftSim.make_rng(12345)
	var numbers: PackedStringArray = []
	for _i: int in 5:
		numbers.append("%.17f" % rng.next_float())
	print("RNG Seed 12345: ", ", ".join(numbers))


## Eigenes Universum (02.01.2027): Kein alter Name mehr in Texten, CSVs und Dateinamen, im
## Projekt und im Repo (docs, tools, CLAUDE.md). Ausgenommen: legacy_names.gd (Umstellung alter
## Spielstände), Weblinks, Mess-Protokolle, web-sim und die alte Projektkopie.
func _print_name_check() -> void:
	var roots: Array[String] = ["res://"]
	var repo: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	if FileAccess.file_exists(repo.path_join("CLAUDE.md")):
		roots.append_array([repo.path_join("docs"), repo.path_join("tools"), repo.path_join("CLAUDE.md")])
	var words := RegEx.create_from_string(LegacyNames.FORBIDDEN)
	var ids := RegEx.create_from_string(LegacyNames.FORBIDDEN_IDS)
	var urls := RegEx.create_from_string("https?://[^\\s)>\"]+")
	var files: Array[String] = []
	for root: String in roots:
		_collect_text_files(root, files)
	var hits: PackedStringArray = []
	for path: String in files:
		var file_name: String = path.get_file()
		if words.search(file_name) != null or ids.search(file_name) != null:
			hits.append("Dateiname " + path)
		if not path.get_extension() in ["gd", "csv", "tscn", "tres", "md", "py", "txt", "svg", "godot", "cfg"]:
			continue
		var lines: PackedStringArray = FileAccess.get_file_as_string(path).split("\n")
		for i: int in lines.size():
			var line: String = urls.sub(lines[i], "", true) if lines[i].contains("http") else lines[i]
			var m: RegExMatch = words.search(line)
			if m == null:
				m = ids.search(line)
			if m != null:
				hits.append("%s:%d „%s“" % [path, i + 1, m.get_string()])
	var ok: bool = hits.is_empty() and files.size() > 200
	print("Keine alten Namen: %d Dateien durchsucht, %d Treffer  [%s]%s" % [files.size(), hits.size(),
			"OK" if ok else "ABWEICHUNG", "" if hits.is_empty() else "\n  " + "\n  ".join(hits.slice(0, 30))])
	var missing: PackedStringArray = []
	for league: League in Database.get_all_league_defs():
		if league.tier == 1 and (Terms.name_of(league.id) != league.name or not Terms.has(league.id)):
			missing.append("begriffe.csv passt nicht zu leagues.csv: " + league.id)
	for art: String in ["liga", "turnier"]:
		for id: String in Terms.ids(art):
			if LeagueLogo.texture_of(id) == null:
				missing.append("Logo fehlt: " + id)
	# Godot zeichnet <text> in SVGs nicht, Schrift muss als Pfad drinstehen (tools/crests/textpath.py)
	var svg_files: Array[String] = []
	_collect_text_files("res://assets", svg_files)
	var svg_count: int = 0
	for path: String in svg_files:
		if path.get_extension() == "svg":
			svg_count += 1
			if FileAccess.get_file_as_string(path).contains("<text"):
				missing.append("SVG mit <text>: " + path.get_file())
	print("Namen und Logos der Ligen und Turniere vollständig, %d SVGs ohne <text>  [%s]%s" % [svg_count, "OK" if missing.is_empty() else "ABWEICHUNG",
			"" if missing.is_empty() else " " + ", ".join(missing)])


func _collect_text_files(path: String, files: Array[String]) -> void:
	if FileAccess.file_exists(path):
		files.append(path)
		return
	for sub: String in DirAccess.get_directories_at(path):
		if not sub.begins_with(".") and not sub.begins_with("logs") and sub not in ["_tmp", "flags", "__pycache__", "referenz UI"]:
			_collect_text_files(path.path_join(sub), files)
	for file_name: String in DirAccess.get_files_at(path):
		if file_name != "legacy_names.gd" and not file_name.ends_with(".uid") and not file_name.ends_with(".zip"):
			files.append(path.path_join(file_name))


## Sollwerte der Match-Simulation (consts = DEFAULTS). Seit dem Trait-Abgleich
## (27.11.2026) ist der Godot-Stand die Referenz, nicht mehr der Web-Simulator.
## Neu erzeugt nach der Match-Kalibrierung (fightDiv 80 -> 90, 12.12.2026).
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
			"OK" if wins == 315 else "ABWEICHUNG, erwartet: 315/1000"])


## Sollwerte des Saison-Loops (consts = DEFAULTS), Godot-Stand seit dem
## Trait-Abgleich (27.11.2026), neu erzeugt nach fightDiv 90 (12.12.2026). Kontrollspieler: Top-Laner des Tabellenersten,
## OVR und Form nach den Playoffs. Prüft danach, dass die Database unverändert ist.
func _print_season_check() -> void:
	var gasi: Player = Database.get_team("DTS").get_player("TOP")
	var gasi_ovr_before: float = gasi.overall()
	var gasi_form_before: float = gasi.form
	var dts_chem_before: float = Database.get_team("DTS").chemistry

	var checks: Array = [
		["KEL", "kel", 1, "Tabelle BYN 21-5, DTS 18-8, ALS 15-11 | Meister DTS | MVP Zeph | Wochen 14 | Crest OVR 79.97, Form 69.73"],
		["EPL", "single3", 7, "Tabelle NRD 8-1, FJH 6-3, ALB 6-3 | Meister ALB | MVP Hailstorm | Wochen 5 | Kettle OVR 80.55, Form 73.51"],
		["CEL", "cel", 42, "Tabelle LTD 11-3, HPT 10-4, KER 8-6 | Meister TCW | MVP Lotus | Wochen 7 | Taishan OVR 76.91, Form 69.74"],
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
	var checks: Array = [["KEL", "kel", 1], ["EPL", "single3", 7], ["CEL", "cel", 42]]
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


## Plausibilität (Regressionstest): 1000 Spiele (Seeds 0–999) zwischen zwei gleich starken
## Tier-1-Teams und zwischen zwei Tier-1-Teams mit 5 OVR Unterschied. Ausgewählt wird
## automatisch das Paar mit dem kleinsten Abstand bzw. dem Abstand am nächsten an 5.
## Ein einzelnes Paar streut je nach Traits, Chemistry, Coach und Verteilung des
## Vorsprungs auf die Rollen um einige Prozent; deshalb ohne Bezug zum GDD-Ziel, nur
## Sollwert. Das Ziel prüft _print_balance_pairs über viele Paare.
func _print_plausibility_check() -> void:
	var tier1: Array[Team] = _tier1_teams()
	var equal_pair: Array = []
	var five_pair: Array = []
	for i: int in tier1.size():
		for j: int in range(i + 1, tier1.size()):
			var diff: float = absf(tier1[i].overall() - tier1[j].overall())
			if equal_pair.is_empty() or diff < equal_pair[2]:
				equal_pair = [tier1[i], tier1[j], diff]
			if five_pair.is_empty() or absf(diff - 5.0) < absf(float(five_pair[2]) - 5.0):
				five_pair = [tier1[i], tier1[j], diff]
	var checks: Array = [["gleich stark", equal_pair, 570], ["5 OVR", five_pair, 597]]
	for check: Array in checks:
		var pair: Array = check[1]
		var fav: Team = pair[0] if pair[0].overall() >= pair[1].overall() else pair[1]
		var und: Team = pair[1] if fav == pair[0] else pair[0]
		var wins: int = 0
		for seed_value: int in 1000:
			if MatchSim.simulate_game(fav, und, {}, seed_value).winner == "A":
				wins += 1
		print("Plausibilität (ein Paar, Regressionstest) %s: %s (%.2f) gegen %s (%.2f), Abstand %.2f: Favorit gewinnt %d/1000  [%s]" % [
			check[0], fav.short, fav.overall(), und.short, und.overall(), pair[2], wins,
			"OK" if wins == check[2] else "ABWEICHUNG, erwartet: %d/1000" % check[2]])
	_print_balance_pairs(tier1)


func _tier1_teams() -> Array[Team]:
	var tier1: Array[Team] = []
	for team: Team in Database.get_all_teams():  # Reihenfolge wie in teams.csv
		if team.tier == 1:
			tier1.append(team)
	return tier1


## Balance über viele Paare (Match-Kalibrierung, 12.12.2026): je Abstand (0 und 5 OVR,
## jeweils ±0,5) bis zu 40 Tier-1-Paare der Datenbank (ohne Saisonform), gleichmäßig aus
## allen passenden Paaren gewählt, je 100 Bo1 (Seeds 0–99). Mittelwert als Info gegen
## das GDD-Ziel (50 % bzw. 65 %), Summe der Siege als fester Sollwert.
func _print_balance_pairs(tier1: Array[Team]) -> void:
	var expected: Dictionary = {0.0: 1967, 5.0: 2568}  # Summe der Favoritensiege (fightDiv 90, 12.12.2026); -1 = neu festzulegen
	var goals: Dictionary = {0.0: 50.0, 5.0: 65.0}
	for target: float in [0.0, 5.0]:
		var all: Array = []
		for i: int in tier1.size():
			for j: int in range(i + 1, tier1.size()):
				var a: Team = tier1[i]
				var b: Team = tier1[j]
				if absf(absf(a.overall() - b.overall()) - target) <= 0.5:
					var fav: Team = a if a.overall() >= b.overall() else b
					all.append([fav, b if fav == a else a])
		var pairs: Array = []
		var step: float = maxf(1.0, float(all.size()) / 40.0)
		var x: float = 0.0
		while int(x) < all.size() and pairs.size() < 40:
			pairs.append(all[int(x)])
			x += step
		var wins: int = 0
		for pr: Array in pairs:
			for seed_value: int in 100:
				if MatchSim.simulate_game(pr[0], pr[1], {}, seed_value).winner == "A":
					wins += 1
		var games: int = pairs.size() * 100
		var exp: int = int(expected[target])
		print("Balance %.0f OVR (±0,5): %d von %d Paaren, je 100 Bo1: Favorit gewinnt %d/%d = %.1f %% (GDD-Ziel %.0f %%, Info)  [%s]" % [
			target, pairs.size(), all.size(), wins, games, 100.0 * wins / maxi(1, games), goals[target],
			"OK" if wins == exp else ("NEU: %d (Sollwert eintragen)" % wins if exp < 0 else "ABWEICHUNG, erwartet: %d" % exp)])


## Chemistry-Messung (V8b, nur Info): Wie viel OVR ist Chemistry wert? Dieselben Paare
## wie die Balance-Prüfung mit 0 OVR Abstand, beide Seiten getauscht, je Paar und Seite
## 50 Bo1. Erst die Siegquote bei +1 … +5 OVR auf allen Werten (beide Chemistry 50),
## dann Chemistry 70 / 85 / 100 gegen 50; umgerechnet über die OVR-Kurve.
func _print_chem_value(tier1: Array[Team]) -> void:
	var all: Array = []
	for i: int in tier1.size():
		for j: int in range(i + 1, tier1.size()):
			if absf(tier1[i].overall() - tier1[j].overall()) <= 0.5:
				all.append([tier1[i], tier1[j]])
	var pairs: Array = []
	var step: float = maxf(1.0, float(all.size()) / 40.0)
	var x: float = 0.0
	while int(x) < all.size() and pairs.size() < 40:
		pairs.append(all[int(x)])
		x += step
	var curve: Array = []  # [OVR-Vorteil, Siegquote]
	for bonus: float in [0.0, 1.0, 2.0, 3.0, 4.0, 5.0]:
		var rate: float = _chem_rate(pairs, 50.0, bonus)
		curve.append([bonus, rate])
		print("Chemistry-Info: OVR +%.0f (beide Chemistry 50): Siegquote %.1f %%" % [bonus, rate])
	for chem: float in [70.0, 85.0, 100.0]:
		var rate: float = _chem_rate(pairs, chem, 0.0)
		var worth: float = 5.0
		for k: int in range(1, curve.size()):
			if rate <= float(curve[k][1]):
				var lo: Array = curve[k - 1]
				var hi: Array = curve[k]
				worth = float(lo[0]) + (rate - float(lo[1])) / maxf(0.01, float(hi[1]) - float(lo[1]))
				break
		print("Chemistry-Info: Chemistry %.0f gegen 50: Siegquote %.1f %%, entspricht etwa %s%.1f OVR" % [
			chem, rate, ">" if rate > float(curve[-1][1]) else "", worth])


## Siegquote der Seite mit chem und OVR-Bonus gegen Chemistry 50 (Paare, beide Seiten).
func _chem_rate(pairs: Array, chem: float, bonus: float) -> float:
	var wins: int = 0
	var games: int = 0
	for pr: Array in pairs:
		for side: int in 2:
			var a: Team = (pr[side] as Team).copy()
			var b: Team = (pr[1 - side] as Team).copy()
			a.chemistry = chem
			b.chemistry = 50.0
			for q: Player in a.players:
				q.mechanics += bonus
				q.laning += bonus
				q.macro += bonus
				q.teamwork += bonus
				q.mental += bonus
			for seed_value: int in 50:
				if MatchSim.simulate_game(a, b, {}, seed_value).winner == "A":
					wins += 1
				games += 1
	return 100.0 * wins / maxi(1, games)


## Gegendruck nach Titeln (V8c, nur Info): Vor der Offseason alle Tier-1-Starter merken
## (Meister = mindestens ein Ligatitel im Jahr) und in World.watch beobachten lassen.
func _title_watch_start(world: World, year: int) -> Dictionary:
	var perf: Dictionary = world._season_performance()
	var champs: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		for split: int in range(1, 4):
			var r: World.SplitRecord = wl.record_for(year, split)
			if r != null and not r.champion.is_empty():
				champs[r.champion] = true
	var snap: Dictionary = {}
	world.watch = {}
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for role: String in RiftSim.ROLES:
				var q: Player = team.get_player(role)
				if q == null or q.contract == null:
					continue
				var pf: float = float(perf.get(q.display_name(), 0.5))
				snap[q.display_name()] = {"p": q, "team": team.short, "meister": champs.has(team.short), "perf": pf,
					"rep": q.reputation, "forderung": MarketRules.demand_with_reputation(q, pf),
					"gehalt": q.contract.salary, "ende": q.contract.end_year, "kader": team.players.size()}
				world.watch[q.display_name()] = {}
	return snap


func _title_watch_end(world: World, rec: World.YearRecord, snap: Dictionary) -> String:
	var retired: Dictionary = {}
	if rec != null:
		for e: Dictionary in rec.retired:
			retired[str(e["name"])] = true
	var reason_re := RegEx.create_from_string("(Starter stark genug|Kader voll|Importplatz|Gehaltsrahmen|Bewertung|anderer Bedarf|Angebot) (\\d+)")
	var parts: PackedStringArray = []
	for group: bool in [true, false]:
		var n: int = 0
		var a: Dictionary = {}
		var reasons: Dictionary = {}
		for tag: Variant in snap:
			var e: Dictionary = snap[tag]
			if bool(e["meister"]) != group:
				continue
			var q: Player = e["p"]
			var w: Dictionary = world.watch.get(tag, {})
			n += 1
			_count_to(a, "rep_vor", float(e["rep"]))
			_count_to(a, "rep_nach", float(q.reputation))
			_count_to(a, "ford_vor", float(e["forderung"]))
			_count_to(a, "ford_nach", MarketRules.demand_with_reputation(q, float(e["perf"])))
			var expiring: bool = int(e["ende"]) <= rec.year if rec != null else false
			var outcome: String
			if retired.has(tag):
				outcome = "rücktritt"
			elif q.team_short.is_empty():
				outcome = "vereinslos"
			elif q.team_short != str(e["team"]):
				outcome = "gewechselt"
			else:
				outcome = "verlängert" if expiring else "geblieben"
			_count_to(a, ("aus|" if expiring else "lauf|") + outcome, 1.0)
			if expiring:
				_count_to(a, "aus", 1.0)
				if outcome == "verlängert" and q.contract != null:
					_count_to(a, "verl_n", 1.0)
					_count_to(a, "verl_alt", float(e["gehalt"]))
					_count_to(a, "verl_neu", float(q.contract.salary))
					_count_to(a, "verl_ford", float(e["forderung"]))
				continue
			_count_to(a, "lauf", 1.0)
			if int(e["kader"]) <= int(MarketRules.param("kader_min", 6)) or int(w.get("kein_kandidat_kader|1", 0)) > 0:
				_count_to(a, "kein_kandidat", 1.0)
			if int(w.get("kandidat|1", 0)) > 0 or int(w.get("kandidat|2", 0)) > 0:
				_count_to(a, "kandidat", 1.0)
			if int(w.get("angebote", 0)) > 0:
				_count_to(a, "mit_angebot", 1.0)
				_count_to(a, "angebote", float(w["angebote"]))
			_count_to(a, "verkauf_abgelehnt", float(w.get("verkauf_abgelehnt", 0)))
			for key: String in ["gewechselt", "geblieben_treue", "geblieben"]:
				_count_to(a, "ent|" + key, float(w.get("entscheidung|" + key, 0)))
			if int(w.get("entscheidung|gewechselt", 0)) + int(w.get("entscheidung|geblieben_treue", 0)) + int(w.get("entscheidung|geblieben", 0)) > 0:
				_count_to(a, "ang_gehalt", float(w.get("gehalt_angebot", 0)))
				_count_to(a, "ang_alt", float(w.get("gehalt_alt", 0)))
			if w.has("gruende") and int(w.get("angebote", 0)) == 0:
				for m: RegExMatch in reason_re.search_all(str(w["gruende"])):
					reasons[m.get_string(1)] = int(reasons.get(m.get_string(1), 0)) + int(m.get_string(2))
		var reason_parts: PackedStringArray = []
		for key: Variant in reasons:
			if str(key) != "Angebot":
				reason_parts.append("%s %d" % [key, reasons[key]])
		var aus: float = maxf(1.0, float(a.get("aus", 0.0)))
		var lauf: float = maxf(1.0, float(a.get("lauf", 0.0)))
		parts.append("%s %d: REP Ø %.1f -> %.1f, Forderung Ø %d -> %d Tsd. € | Vertrag läuft aus %d: verlängert %d (Gehalt Ø %d -> %d, Forderung vorher Ø %d), gewechselt %d, vereinslos %d, Rücktritt %d | unter Vertrag %d: kein Kandidat (Kader ≤ kader_min) %d, Kandidat %d, mit Angebot %d (Angebote %d, Verkauf abgelehnt %d), gewechselt %d, geblieben wegen Treue/Hürde %d, geblieben sonst %d, bestes Angebot/Gehalt alt %s; Gründe ohne Angebot (Teams, Runde 1): %s" % [
			"Meister-Starter" if group else "andere Starter", n,
			float(a.get("rep_vor", 0.0)) / maxi(1, n), float(a.get("rep_nach", 0.0)) / maxi(1, n),
			roundi(float(a.get("ford_vor", 0.0)) / maxi(1, n) / 1000.0), roundi(float(a.get("ford_nach", 0.0)) / maxi(1, n) / 1000.0),
			int(a.get("aus", 0.0)), int(a.get("aus|verlängert", 0.0)),
			roundi(float(a.get("verl_alt", 0.0)) / maxf(1.0, float(a.get("verl_n", 0.0))) / 1000.0),
			roundi(float(a.get("verl_neu", 0.0)) / maxf(1.0, float(a.get("verl_n", 0.0))) / 1000.0),
			roundi(float(a.get("verl_ford", 0.0)) / maxf(1.0, float(a.get("verl_n", 0.0))) / 1000.0),
			int(a.get("aus|gewechselt", 0.0)), int(a.get("aus|vereinslos", 0.0)), int(a.get("aus|rücktritt", 0.0)),
			int(a.get("lauf", 0.0)), int(a.get("kein_kandidat", 0.0)), int(a.get("kandidat", 0.0)), int(a.get("mit_angebot", 0.0)),
			int(a.get("angebote", 0.0)), int(a.get("verkauf_abgelehnt", 0.0)), int(a.get("ent|gewechselt", 0.0)),
			int(a.get("ent|geblieben_treue", 0.0)), int(a.get("ent|geblieben", 0.0)),
			("%.2f" % (float(a["ang_gehalt"]) / maxf(1.0, float(a["ang_alt"])))) if a.has("ang_gehalt") else "-",
			", ".join(reason_parts) if not reason_parts.is_empty() else "-"])
	world.watch = {}
	return " || ".join(parts)


static func _count_to(d: Dictionary, key: String, v: float) -> void:
	d[key] = float(d.get(key, 0.0)) + v


## Geldflüsse je Liga (V8c, nur Info), Mittel je Team in Tsd. €: Buchung des Jahres
## (Sponsoren, Preisgeld, Gehälter, Staff, Zuschuss, Entnahme), Ablöse-Saldo seit der
## letzten Buchung (Budgetänderung zwischen zwei Buchungen), Gehaltsrahmen fürs nächste
## Jahr (Formel wie _payroll_limit mit dem Budget nach der Buchung) gegen die Gehaltssumme
## am Jahresende, Gehalt/Forderung aller Spieler unter Vertrag, bester Spieler der Liga:
## Forderung im Verhältnis zur höchsten Gehaltssumme der Liga.
func _money_flow_info(world: World, rec: World.YearRecord, last_budget: Dictionary) -> String:
	if rec == null or rec.finances.is_empty():
		return "-"
	var parts: PackedStringArray = []
	for wl: World.WorldLeague in world.leagues:
		var a: Dictionary = {}
		var n: int = 0
		var over: int = 0
		var top_payroll: float = 0.0
		var best: Player = null
		for team: Team in wl.teams:
			var f: Dictionary = rec.finances.get(team.short, {})
			if f.is_empty():
				continue
			n += 1
			for key: String in ["sponsoren", "preisgeld", "gehaelter", "staff", "zuschuss", "entnahme", "vorher", "nachher"]:
				_count_to(a, key, float(f[key]))
			_count_to(a, "abloese", float(int(f["vorher"]) - int(last_budget.get(team.short, int(f["vorher"])))))
			last_budget[team.short] = int(f["nachher"])
			var limit: float = (int(f["sponsoren"]) + int(f["preisgeld"]) - int(f["staff"])) * MarketRules.param("gehalt_budget_anteil", 0.8) \
					+ maxi(0, int(f["nachher"])) * MarketRules.param("gehalt_ruecklage_anteil", 0.15)
			if int(f["zuschuss"]) > 0:
				limit *= MarketRules.param("spar_faktor_zuschuss", 0.85)
			var payroll: float = 0.0
			for q: Player in team.players:
				if q.contract != null:
					payroll += q.contract.salary
					_count_to(a, "lohn", float(q.contract.salary))
					_count_to(a, "ford", MarketRules.salary_demand(q))
				if best == null or q.overall() > best.overall():
					best = q
			_count_to(a, "rahmen", limit)
			_count_to(a, "lohnsumme", payroll)
			_count_to(a, "kassenmax", MarketRules.reserve_factor(team.board) * (int(f["gehaelter"]) + int(f["staff"])))
			if payroll > limit:
				over += 1
			top_payroll = maxf(top_payroll, payroll)
		var k: float = 1000.0 * maxi(1, n)
		var op: float = (a["sponsoren"] + a["preisgeld"] - a["gehaelter"] - a["staff"]) / k
		parts.append("%s Sponsoren %d, Preisgeld %d, Gehälter %d, Staff %d, Ergebnis %+d, Zuschuss %d, Entnahme %d, Ablöse-Saldo %+d, Budget %d -> %d (Rücklage-Obergrenze %d); Rahmen %d, Gehaltssumme Jahresende %d (über Rahmen %d/%d); Gehalt/Forderung %.2f; Bester %s %.1f Forderung %d = %d %% der höchsten Gehaltssumme %d" % [
			wl.id(), roundi(a["sponsoren"] / k), roundi(a["preisgeld"] / k), roundi(a["gehaelter"] / k), roundi(a["staff"] / k),
			roundi(op), roundi(a["zuschuss"] / k), roundi(a["entnahme"] / k), roundi(a["abloese"] / k),
			roundi(a["vorher"] / k), roundi(a["nachher"] / k), roundi(a["kassenmax"] / k), roundi(a["rahmen"] / k),
			roundi(a["lohnsumme"] / k), over, n, float(a.get("lohn", 0.0)) / maxf(1.0, float(a.get("ford", 1.0))),
			best.display_name() if best != null else "-", best.overall() if best != null else 0.0,
			roundi(MarketRules.demand_with_reputation(best) / 1000.0) if best != null else 0,
			roundi(100.0 * MarketRules.demand_with_reputation(best) / maxf(1.0, top_payroll)) if best != null else 0,
			roundi(top_payroll / 1000.0)])
	return " | ".join(parts)


## Weltkalender (Teil 2): Welt Seed 1, ein ganzes Jahr mit allen Tier-1-Ligen.
## Sollwerte = Meister jeder Liga in Split 1, 2 und 3 (Godot-Stand seit 27.11.2026,
## aus dem Python-Spiegel berechnet; neu aus dem ersten Lauf nach fightDiv 90 und nach V8a
## Rookie-Stärke je Region, beide 12.12.2026). Dazu drei Prüfungen:
## wochenweise gespielt = "bis Jahresende" am Stück, Database danach unverändert,
## und die Laufzeit eines Jahres.
## Festgehaltene Spielstände aus dem Referenz-Jahr: Bezeichnung -> {"json", "state", "where"}.
var _captures: Dictionary = {}


func _print_world_check() -> World:
	var expected: Dictionary = {
		# Seit Schritt V3 (Kader 6–8): Jedes Team hat einen Ersatzspieler, der mittrainiert.
		# Das verschiebt den Zufall der Wochenentwicklung, deshalb neue Sollwerte, übernommen
		# aus dem ersten Godot-Lauf (Entscheidung 12, 27.11.2026). Leer = neu festzulegen.
		# 19.12.2026 neu (KEL, EPL, NAPL, Season Opener, Mid-Year Masters, World Championship): neuer Rookie-Trait Loyal
		# (rookie_traits.csv) verschiebt den Zufall des Generators; ohne Loyal alles wie vorher.
		# 20.12.2026 neu (alle): Welt-Standards CEL mit 14 Teams und originalgetreue Formate;
		# CEL, PPC und die Turniere nach Schritt B (CEL/PPC-Formate, Championship Points)
		# (KEL, EPL, NAPL, LBR; CEL und PPC bis Schritt B einheitlich). „Einheitlich“ mit 16
		# CEL-Teams hat eigene Sollwerte (UNIFORM_WANT, _print_uniform_check).
		# 01.01.2027 neu (alle): Regionale Entwicklung „realistisch“ (A Mittelweg, regions.csv) und
		# Potential als weiche Obergrenze (generator.csv pot_ueber_*).
		# 02.01.2027 neu (CEL, EPL, LBR, PPC, Turniere, drei Saisons, „Einheitlich“): Im Teamfight fällt
		# jeder höchstens einmal. Sieger, Kills und Gold eines Spiels bleiben, Tode und Noten ändern sich.
		"KEL": "S1 DTS, S2 DTS, S3 BYN",
		"CEL": "S1 LTD, S2 LTD, S3 HPT",
		"EPL": "S1 HUS, S2 ALB, S3 TOR",
		"NAPL": "S1 BAB, S2 COLA, S3 BAB",
		"LBR": "S1 COPA, S2 MTA, S3 TAI",
		"PPC": "S1 NKG, S2 NMK, S3 NKG",
	}
	var database_before: String = _database_fingerprint()

	# Referenz-Jahr Woche für Woche. Dabei wird an drei Stellen der Zustand im
	# Speicher als Spielstand festgehalten (für _print_save_check, ohne Extra-Läufe).
	# Gemessen wird nur die Simulation (advance_week), aufgeteilt nach Phasenart; die
	# Spielstände für die Prüfung werden extra gemessen.
	var sim_us: Dictionary = {"Splits": 0, "Turniere": 0, "Offseason": 0, "leere Wochen": 0}
	var capture_us: int = 0
	var at_once: World = _new_world(1)
	# GM0: Die Referenzwelt hat „dein Team“ mit Autopilot überall. Alle Sollwerte unverändert
	# = Autopilot verhält sich genau wie die Welt ohne GM-Modus (PLAN_GM, Leitlinie 3).
	at_once.user_team = GM_TEST_TEAM
	at_once.gm_settings = GmRules.defaults_all_autopilot()
	_captures.clear()
	var stops: Array = [["mitten in Playoffs", _stop_in_playoffs], ["mitten in der Swiss Stage der World Championship", _stop_in_worlds_swiss],
		["vor der Offseason", _stop_before_offseason]]
	while at_once.year == World.START_YEAR:
		for stop: Array in stops:
			var label: String = stop[0]
			if not _captures.has(label) and (stop[1] as Callable).call(at_once):
				if label == "vor der Offseason":
					print("Kader-Info %d: %s" % [at_once.year, _bench_usage(at_once)])
					_format_check_line = _format_check(at_once)
				var capture_start: int = Time.get_ticks_usec()
				_captures[label] = {"json": WorldSave.to_json(at_once), "state": WorldSave.world_json(at_once),
					"where": "Woche %d, %s" % [at_once.week + 1, at_once.current_phase()["name"]]}
				capture_us += Time.get_ticks_usec() - capture_start
		var phase: Dictionary = at_once.current_phase()
		# Größter Stand im Jahr (volle Prüfung): letzte Offseason-Woche, aus dem Referenzlauf
		# statt aus einer eigenen Welt (spart ein Welt-Jahr).
		if full_check and _big_save == null and at_once.week == World.weeks_per_year() - 1:
			var big_start: int = Time.get_ticks_usec()
			_big_save = WorldSave.save(at_once, "Debug-Prüfung", DEBUG_SAVE_ID)
			WorldSave.delete_save(DEBUG_SAVE_ID)
			capture_us += Time.get_ticks_usec() - big_start
		var kind: String = "Splits" if int(phase["split"]) > 0 else ("Turniere" if phase.has("tournament")
				else ("Offseason" if phase.has("offseason") else "leere Wochen"))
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
				_verdict(got, want)])
	var fs: Tournament = at_once.get_tournament(World.START_YEAR, "opener")
	var fs_got: String = _opener_text(fs) if fs != null else "(kein Season Opener)"
	var fs_want: String = "Teilnehmer DTS (KEL 1), LTD (CEL 1), HUS (EPL 1), BAB (NAPL 1), COPA (LBR 1), NKG (PPC 1), BYN (KEL 2), HPT (CEL 2) | Gruppe A LTD, BAB, COPA, BYN -> BYN, LTD | Gruppe B DTS, HUS, NKG, HPT -> DTS, NKG | K.-o. BYN 3:0 NKG, DTS 3:2 LTD, BYN 1:3 DTS | Sieger DTS (Korea)"
	print("Welt Seed 1, Season Opener %d: %s  [%s]" % [World.START_YEAR, fs_got,
			_verdict(fs_got, fs_want)])
	var mym: Tournament = at_once.get_tournament(World.START_YEAR, "mym")
	var mym_got: String = _mym_text(mym) if mym != null else "(keine Mid-Year Masters)"
	var mym_want: String = "Direkt DTS, LTD, ALB, COLA, MTA, NMK, BYN (KEL 2 (Season-Opener-Bonus)) | Play-In HPT, TOR, BAB, PHO -> HPT | Sieger BYN (Korea), Finalist DTS (Korea)"
	print("Welt Seed 1, Mid-Year Masters %d: %s  [%s]" % [World.START_YEAR, mym_got,
			_verdict(mym_got, mym_want)])
	var worlds: Tournament = at_once.get_tournament(World.START_YEAR, "worlds")
	var worlds_got: String = _worlds_text(worlds) if worlds != null else "(keine World Championship)"
	var worlds_want: String = "Mid-Year-Masters-Sieger BYN | Play-In CRC, LUM, COLA, PHO -> PHO | Zusatzplatz CMC (Korea) | Swiss weiter LTD, GSS, DTS, HPT, BPS, BYN, TAI, TQP | Viertelfinale LTD-BYN, HPT-BPS, GSS-TQP, DTS-TAI | Sieger DTS (Korea), Finalist HPT (China), Halbfinalisten LTD, TQP"
	print("Welt Seed 1, World Championship %d: %s  [%s]" % [World.START_YEAR, worlds_got,
			_verdict(worlds_got, worlds_want)])
	if worlds != null and worlds.stages.size() > 1 and worlds.stages[1] is SwissStage:
		_print_swiss_rules("Welt Seed 1, World Championship Swiss Stage", worlds, worlds.stages[1] as SwissStage)
	print(_format_check_line)
	print("Welt: Jahr %d gespielt in %.2f s, nur Simulation (%d Ligen, %d Wochen; %s). Dazu %.2f s für die Prüf-Spielstände (nicht Teil der Simulation)." % [
		World.START_YEAR, seconds, at_once.leagues.size(), World.weeks_per_year(), ", ".join(breakdown),
		capture_us / 1000000.0])

	if full_check:
		var in_one: World = _new_world(1)
		in_one.user_team = at_once.user_team
		in_one.gm_settings = at_once.gm_settings.duplicate()
		in_one.advance_to_year_end()
		var same: bool = _world_fingerprint(in_one) == _world_fingerprint(at_once) \
				and WorldSave.world_json(in_one) == WorldSave.world_json(at_once)
		print("Welt Seed 1: wochenweise (%d Wochen) = bis Jahresende am Stück  [%s]" % [World.weeks_per_year(),
				"OK" if same else "ABWEICHUNG"])

	print("Database nach dem Welt-Jahr unverändert  [%s]" % (
			"OK" if _database_fingerprint() == database_before else "ABWEICHUNG, Database wurde verändert"))
	return at_once


## „Dein Team“ in den GM-Prüfungen (KEL).
const GM_TEST_TEAM: String = "DTS"


## GM0: Aufträge, Autopilot, Rückfallregel und Posteingang (PLAN_GM, GM0).
## 1. Aufstellungs-Auftrag: Ein Ersatzspieler wird Starter; das eigene Team spielt so, andere
##    Ligen bleiben gleich wie ohne Auftrag.
## 2. Rückfall: Ein ungültiger Auftrag (Spieler gibt es nicht) → die KI stellt auf, eine
##    Nachricht im Posteingang, der Auftrag ist danach die Aufstellung der KI.
## 3. Einstellungen, Aufträge und Posteingang überstehen Speichern/Laden.
func _print_gm_checks() -> void:
	var plain: World = _new_world(1)
	var gm: World = _new_world(1)
	gm.user_team = GM_TEST_TEAM
	gm.gm_settings = GmRules.defaults_all_autopilot()
	gm.gm_settings["autopilot_aufstellung"] = false
	var team: Team = null
	var league_index: int = -1
	for i: int in gm.leagues.size():
		for t: Team in gm.leagues[i].teams:
			if t.short == GM_TEST_TEAM:
				team = t
				league_index = i
	if team == null:
		print("GM-Prüfung: Team %s fehlt  [ABWEICHUNG]" % GM_TEST_TEAM)
		return
	var order: Dictionary = {}
	var swapped: String = ""
	for role: String in RiftSim.ROLES:
		var starter: Player = team.get_player(role)
		order[role] = starter.nickname
		if swapped.is_empty():
			for p: Player in team.players:
				if p.role == role and p != starter:
					order[role] = p.nickname
					swapped = "%s %s statt %s" % [role, p.nickname, starter.nickname]
					break
	gm.set_lineup_order(GM_TEST_TEAM, order)
	plain.advance_week()
	gm.advance_week()
	var played: Team = gm.leagues[league_index].season.get_team(GM_TEST_TEAM).team
	var applied: bool = true
	for role: String in RiftSim.ROLES:
		applied = applied and played.get_player(role) != null and played.get_player(role).nickname == order[role]
	var others_same: bool = true
	for i: int in gm.leagues.size():
		if i != league_index:
			others_same = others_same and _season_results(gm.leagues[i].season) == _season_results(plain.leagues[i].season)
	var own_differs: bool = _season_results(gm.leagues[league_index].season) != _season_results(plain.leagues[league_index].season) \
			or _team_state(played) != _team_state(plain.leagues[league_index].season.get_team(GM_TEST_TEAM).team)
	print("GM-Auftrag Aufstellung (%s): gilt in der Serie %s, eigene Liga anders %s, andere Ligen gleich %s  [%s]" % [
		swapped, _yes_no(applied), _yes_no(own_differs), _yes_no(others_same),
		"OK" if applied and own_differs and others_same and _messages_of(gm, GmRules.NACHRICHT_RUECKFALL).is_empty() else "ABWEICHUNG"])

	# Rückfall: ungültiger Auftrag
	var broken: Dictionary = order.duplicate()
	broken["MID"] = "GibtEsNicht"
	gm.set_lineup_order(GM_TEST_TEAM, broken)
	gm.advance_week()
	var after: Dictionary = gm.get_order("aufstellung", GM_TEST_TEAM).get("aufstellung", {})
	var played_after: Team = gm.leagues[league_index].season.get_team(GM_TEST_TEAM).team
	var valid_after: bool = true
	for role: String in RiftSim.ROLES:
		valid_after = valid_after and played_after.get_player(role) != null and played_after.get_player(role).nickname == str(after.get(role, ""))
	var fallbacks: Array[Dictionary] = _messages_of(gm, GmRules.NACHRICHT_RUECKFALL)
	var msg_ok: bool = fallbacks.size() == 1
	print("GM-Rückfall bei ungültiger Aufstellung: %d Nachricht(en)%s, Auftrag jetzt die Aufstellung der KI %s  [%s]" % [
		fallbacks.size(), (" („%s“)" % fallbacks[0]["text"]) if msg_ok else "", _yes_no(valid_after),
		"OK" if msg_ok and valid_after and str(after.get("MID", "")) != "GibtEsNicht" else "ABWEICHUNG"])

	# Speichern/Laden
	var loaded: WorldSave.LoadResult = WorldSave.from_json(WorldSave.to_json(gm))
	var same: bool = loaded.ok() and WorldSave.world_json(loaded.world) == WorldSave.world_json(gm)
	if same:
		gm.advance_week()
		loaded.world.advance_week()
		same = WorldSave.world_json(loaded.world) == WorldSave.world_json(gm)
	print("GM-Daten im Spielstand (Einstellungen, %d Auftrag, %d Nachricht): nach dem Laden gleich und spielt gleich weiter  [%s]" % [
		gm.orders.size(), gm.inbox.size(), "OK" if same else "ABWEICHUNG"])
	_print_gm1_checks()
	_print_cel_size_check()
	_print_uniform_check()
	_print_gm2_checks()


## Ergebnis von _format_check, festgehalten vor der Offseason des Referenz-Jahres.
var _format_check_line: String = "Originalgetreue Formate: nicht geprüft  [ABWEICHUNG]"

## Sollwerte Welt Seed 1, Jahr 2026, mit „Einheitlich“ und 16 CEL-Teams: Meister je Split und Turniere. Bis 01.01.2027 die
## Werte von vor den Welt-Standards, seitdem neu (Regionale Entwicklung, Potential-Obergrenze).
const UNIFORM_WANT: Dictionary = {
	"KEL": "S1 DTS, S2 BYN, S3 DTS",
	"CEL": "S1 HPT, S2 TQP, S3 TQP",
	"EPL": "S1 BPS, S2 ALB, S3 FJH",
	"NAPL": "S1 COLA, S2 COLA, S3 BAB",
	"LBR": "S1 TAI, S2 ONC, S3 TAI",
	"PPC": "S1 PHO, S2 NMK, S3 PHO",
	"opener": "Teilnehmer DTS (KEL 1), HPT (CEL 1), BPS (EPL 1), COLA (NAPL 1), TAI (LBR 1), PHO (PPC 1), HSH (KEL 2), PTE (CEL 2) | Gruppe A HPT, COLA, TAI, HSH -> HPT, COLA | Gruppe B DTS, BPS, PHO, PTE -> BPS, DTS | K.-o. HPT 2:3 DTS, BPS 3:2 COLA, DTS 3:1 BPS | Sieger DTS (Korea)",
	"mym": "Direkt BYN, TQP, ALB, COLA, ONC, NMK, DTS (KEL 2 (Season-Opener-Bonus)) | Play-In LTD, TOR, C7, HLB -> TOR | Sieger BYN (Korea), Finalist DTS (Korea)",
	"worlds": "Mid-Year-Masters-Sieger BYN | Play-In CPV, BPS, GGG, NMK -> GGG | Zusatzplatz GSS (Korea) | Swiss weiter TQP, HPT, BYN, FJH, ALB, DTS, COLA, GSS | Viertelfinale TQP-DTS, FJH-ALB, HPT-GSS, BYN-COLA | Sieger TQP (China), Finalist GSS (Korea), Halbfinalisten FJH, COLA",
}

## CEL mit 14 oder 16 Teams (19.12.2026): Standard 14, DDY und GKG spielen nicht, ihre
## Spieler sind vereinslos in China (ohne Vertrag, mit Markt-Werten); mit der Einstellung 16.
func _print_cel_size_check() -> void:
	var w14: World = _new_world(1)
	var settings16: GameSettings = GameSettings.current().duplicate() as GameSettings
	settings16.cel_16_teams = true
	var w16: World = World.create(Database.get_all_teams(), Database.get_all_league_defs(), settings16, 1)
	var sizes: PackedStringArray = []
	var ok: bool = true
	for pair: Array in [[w14, 14], [w16, 16]]:
		var w: World = pair[0]
		var cel: World.WorldLeague = w.get_league("CEL")
		var shorts: PackedStringArray = []
		for t: Team in cel.teams:
			shorts.append(t.short)
		sizes.append("%d Teams" % cel.teams.size())
		ok = ok and cel.teams.size() == int(pair[1]) and (shorts.has("DDY") == (int(pair[1]) == 16)) \
				and shorts.has("GKG") == (int(pair[1]) == 16)
	var pool_shorts: Dictionary = {}
	for short: String in ["DDY", "GKG"]:
		for p: Player in Database.get_team(short).players:
			pool_shorts[p.display_name()] = true
	var found: int = 0
	for p: Player in w14.free_agents_in("China"):
		if pool_shorts.has(p.display_name()):
			found += 1
			ok = ok and p.contract == null and p.team_short.is_empty() and p.reputation >= 0
	ok = ok and found == pool_shorts.size()
	print("CEL-Größe: Standard %s, Einstellung 16 %s, Spieler von DDY und GKG vereinslos %d von %d  [%s]" % [
		sizes[0], sizes[1], found, pool_shorts.size(), "OK" if ok else "ABWEICHUNG"])


## GM1: Spielstart (Saisonziele, Begrüßung, GM-Name), Saisonziele aller Tier-1-Teams,
## Anhalten bei Pflicht-Entscheidungen und GM-Name/Saisonziele im Spielstand.
func _print_gm1_checks() -> void:
	var w: World = _new_world(1)
	w.gm_settings = GmRules.defaults_all_autopilot()
	w.start_gm(GM_TEST_TEAM, "  Testname ")
	var goals: Dictionary = w.board_goals
	var start_ok: bool = w.gm_name == "Testname" and w.inbox.size() == 2 \
			and w.inbox[0]["typ"] == GmRules.NACHRICHT_WILLKOMMEN and w.inbox[1]["typ"] == GmRules.NACHRICHT_VORSTAND \
			and not str(goals.get("erwartung", "")).is_empty() and int(goals.get("jahr", 0)) == w.year
	var titles: PackedStringArray = []
	for g: Dictionary in goals.get("ziele", []):
		titles.append(str(g["titel"]))
	print("GM1-Spielstart %s: Rang %d von %d, Erwartung %s, Ziele %s, %d Nachrichten  [%s]" % [GM_TEST_TEAM,
		int(goals.get("rang", 0)), int(goals.get("teams", 0)), goals.get("erwartung", ""), ", ".join(titles),
		w.inbox.size(), "OK" if start_ok else "ABWEICHUNG"])

	# Alle Tier-1-Teams: genau ein Liga-Ziel, die Erwartung passt zum Rang (1–2, 3–5, Rest).
	var counts: Dictionary = {}
	var all_ok: bool = true
	for wl: World.WorldLeague in w.leagues:
		if wl.league.tier != 1:
			continue
		for t: Team in wl.teams:
			var g: Dictionary = GmRules.season_goals(w, t.short)
			var rank: int = int(g.get("rang", 0))
			var want: String = "Titelkandidat" if rank <= 2 else ("Playoffs" if rank <= 5 else "Mittelfeld")
			var liga_goals: int = 0
			for goal: Dictionary in g.get("ziele", []):
				if ["titel", "playoffs", "mittelfeld"].has(str(goal["id"])):
					liga_goals += 1
			all_ok = all_ok and str(g.get("erwartung", "")) == want and liga_goals == 1
			counts[want] = int(counts.get(want, 0)) + 1
	print("GM1-Saisonziele aller Tier-1-Teams: %s, je Team genau ein Liga-Ziel  [%s]" % [
		", ".join(counts.keys().map(func(k: Variant) -> String: return "%s %d" % [k, counts[k]])),
		"OK" if all_ok else "ABWEICHUNG"])

	# Anhalten bei Pflicht-Entscheidungen
	var stop_none: bool = w.should_stop_for_decisions()
	w.add_message(GmRules.message("test", w.year, w.week, "Testentscheidung", "", [], true,
			GmRules.absolute_week(w.year, w.week) + 1))
	var test_msg: Dictionary = w.inbox[-1]
	var stop_open: bool = w.should_stop_for_decisions()
	w.gm_settings["weiter_stopp"] = false
	var stop_off: bool = w.should_stop_for_decisions()
	w.gm_settings["weiter_stopp"] = true
	w.advance_week()
	var stop_in_time: bool = w.should_stop_for_decisions()
	w.advance_week()
	var stop_expired: bool = w.should_stop_for_decisions()
	test_msg["frist"] = -1
	var stop_no_deadline: bool = w.should_stop_for_decisions()
	(test_msg["antworten"] as Array).append("ja")
	var stop_answered: bool = w.should_stop_for_decisions()
	var stop_ok: bool = not stop_none and stop_open and not stop_off and stop_in_time and not stop_expired \
			and stop_no_deadline and not stop_answered
	print("GM1-Weiter hält bei Pflicht-Entscheidung: ohne %s, offen %s, Einstellung aus %s, in der Frist %s, Frist abgelaufen %s, beantwortet %s  [%s]" % [
		_yes_no(stop_none), _yes_no(stop_open), _yes_no(stop_off), _yes_no(stop_in_time), _yes_no(stop_expired),
		_yes_no(stop_answered), "OK" if stop_ok else "ABWEICHUNG"])

	# Spielstand: GM-Name und Saisonziele, Infodatei mit GM-Name und verdeckten Werten
	w.gm_settings["verdeckte_werte"] = true
	var loaded: WorldSave.LoadResult = WorldSave.from_json(WorldSave.to_json(w, WorldSave._meta_for(w, "x")))
	var meta: Dictionary = WorldSave._meta_for(w, "x")
	var save_ok: bool = loaded.ok() and loaded.world.gm_name == "Testname" \
			and WorldSave.world_json(loaded.world) == WorldSave.world_json(w) \
			and meta.get("gm_name") == "Testname" and meta.get("verdeckte_werte") == true
	print("GM1-Spielstand: GM-Name, Saisonziele und Posteingang gleich nach dem Laden, Infodatei mit GM-Name und verdeckten Werten  [%s]" % [
		"OK" if save_ok else "ABWEICHUNG"])

	# Einstellungs-Seite: jede Zeile hat Gruppe, Name, Tooltip, Kennzeichnung; Auswahl-Werte passen
	# zu den Namen; Welt-Werte lassen sich setzen und zurücklesen.
	var defs: Array[Dictionary] = GmRules.page_definitions()
	var per_group: Dictionary = {}
	var later: int = 0
	var page_ok: bool = defs.size() == GmRules.definitions().size() + 10
	var gs: GameSettings = GameSettings.defaults()
	for def: Dictionary in defs:
		per_group[def["gruppe"]] = int(per_group.get(def["gruppe"], 0)) + 1
		page_ok = page_ok and not str(def["tooltip"]).is_empty() and ["start", "laufend"].has(def["aenderbar"])
		if def["art"] == "auswahl":
			page_ok = page_ok and (def["werte_namen"] as PackedStringArray).size() == (def["werte"] as PackedStringArray).size()
		if not GmRules.is_available(def):
			later += 1
		if def["ort"] == "welt" and def["art"] != "zahl":
			var werte: PackedStringArray = def["werte"]
			var last: String = werte[-1] if not werte.is_empty() else "1"
			var before: Variant = gs.get(def["schluessel"])
			gs.set(def["schluessel"], GmRules.convert_page_value(def, last, gs))
			page_ok = page_ok and typeof(gs.get(def["schluessel"])) == typeof(before) \
					and SettingsForm._as_text(gs.get(def["schluessel"])) == (last if def["art"] == "auswahl" else "1")
	page_ok = page_ok and per_group.size() == GmRules.GRUPPEN.size()
	print("GM1-Einstellungs-Seite: %d Einstellungen (%s), davon %d „kommt später“, Werte und Tooltips vollständig  [%s]" % [
		defs.size(), ", ".join(per_group.keys().map(func(k: Variant) -> String: return "%s %d" % [k, per_group[k]])),
		later, "OK" if page_ok else "ABWEICHUNG"])


## Nachrichten eines Typs im Posteingang.
static func _messages_of(w: World, typ: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for msg: Dictionary in w.inbox:
		if msg["typ"] == typ:
			out.append(msg)
	return out


## Potential als weiche Obergrenze (01.01.2027), Mechanik mit Testwerten 0,2 und 3: Wer zu
## Wochenbeginn mehr als 3 über dem Potential liegt, gewinnt in keinem Wert; Verluste bleiben.
func _print_potential_checks() -> void:
	var saved: Dictionary = PlayerGenerator._params
	PlayerGenerator._params = saved.merged({"pot_ueber_faktor": 0.2, "pot_ueber_grenze": 3.0}, true)
	var ok: bool = PlayerGenerator.over_potential_factor(80.0, 80.0) == 1.0 \
			and is_equal_approx(PlayerGenerator.over_potential_factor(82.0, 80.0), 0.2) \
			and PlayerGenerator.over_potential_factor(83.0, 80.0) == 0.0
	var w: World = _new_world(1)
	var over: Array[Player] = []
	w.advance_week()  # danach läuft die Saison mit eigenen Kopien der Teams
	for st: SeasonTeam in w.get_league("KEL").season.teams:
		for p: Player in st.team.starters():
			p.potential = roundi(p.overall()) - 30
			over.append(p)
	var before: Array = over.map(func(p: Player) -> Array: return p.stats())
	w.advance_week()
	var lost: int = 0
	for i: int in over.size():
		for k: int in 5:
			ok = ok and over[i].stats()[k] <= before[i][k]
			lost += int(over[i].stats()[k] < before[i][k])
	PlayerGenerator._params = saved
	print("Potential als weiche Obergrenze: über dem Potential kein Gewinn, Verluste bleiben (%d von %d Werten gefallen)  [%s]" % [
		lost, over.size() * 5, "OK" if ok and lost > over.size() else "ABWEICHUNG"])


## Regionale Entwicklung (01.01.2027): Mechanik mit Testwerten (nicht den Werten aus regions.csv).
## „gleich“ und „realistisch“ starten mit denselben Spielerwerten, das Start-Potential und der
## Nachwuchs unterscheiden sich nur bei „realistisch“, und der Entwicklungsfaktor folgt der Region
## des Teams, auch international und nach dem Laden.
func _print_region_checks() -> void:
	var saved: Dictionary = PlayerGenerator._regions
	PlayerGenerator._regions = saved.duplicate(true)
	for region: String in PlayerGenerator._regions:
		PlayerGenerator._regions[region].merge({"start_pot_delta": 0.0, "rookie_ovr_delta": 0.0,
				"rookie_pot_delta": 0.0, "entwicklung": 1.0}, true)
	var neutral: World = _new_world(1)
	PlayerGenerator._regions["Nordamerika"].merge({"start_pot_delta": -4.0, "rookie_ovr_delta": -5.0,
			"rookie_pot_delta": -5.0, "entwicklung": 0.9}, true)
	PlayerGenerator._regions["Korea"]["entwicklung"] = 1.1
	var real: World = _new_world(1)
	var gs: GameSettings = GameSettings.current().duplicate() as GameSettings
	gs.regionale_entwicklung = GameSettings.RegionaleEntwicklung.GLEICH
	var equal: World = World.create(Database.get_all_teams(), Database.get_all_league_defs(), gs, 1)
	var start_ok: bool = true
	var lower: int = 0
	for i: int in real.leagues.size():
		for j: int in real.leagues[i].teams.size():
			for k: int in 5:  # die Starter aus players.csv; aufgefüllte Ersatzspieler sind schon Nachwuchs
				var a: Player = real.leagues[i].teams[j].players[k]
				var b: Player = equal.leagues[i].teams[j].players[k]
				var n: Player = neutral.leagues[i].teams[j].players[k]
				start_ok = start_ok and a.nickname == b.nickname and a.stats() == b.stats() and b.potential == n.potential
				if real.leagues[i].league.region == "Nordamerika":
					start_ok = start_ok and a.potential <= b.potential and a.potential >= mini(b.potential, roundi(a.overall()))
					lower += int(a.potential < b.potential)
				else:
					start_ok = start_ok and a.potential == b.potential
	var rookies: Array[Player] = []
	for regional: bool in [true, false]:
		rookies.append(PlayerGenerator.make_rookie("Nordamerika", RiftSim.ROLES[2], false, false, RiftSim.make_rng(5), RiftSim.make_rng(6), {}, regional))
	var rookie_ok: bool = rookies[1].potential - rookies[0].potential == 5 and rookies[1].overall() > rookies[0].overall()
	real.advance_week()
	var kel: Season = real.get_league("KEL").season
	var league_ok: bool = kel != null and is_equal_approx(kel._region_scale(kel.teams[0]), 1.1)
	for w: World in [real, equal]:
		while w.tournaments.is_empty():
			w.advance_week()
	var env: Dictionary = real.tournaments[0].engine.opt.get("regionScale", {})
	var env_ok: bool = not equal.tournaments[0].engine.opt.has("regionScale") and not env.is_empty() and league_ok
	for e: Tournament.Entry in real.tournaments[0].entries:
		env_ok = env_ok and is_equal_approx(float(env.get(e.short, 1.0)),
				{"Korea": 1.1, "Nordamerika": 0.9}.get(e.region, 1.0))
	var loaded: WorldSave.LoadResult = WorldSave.from_json(WorldSave.to_json(real, WorldSave._meta_for(real, "x")))
	var save_ok: bool = loaded.ok() and WorldSave.world_json(loaded.world) == WorldSave.world_json(real)
	if save_ok:
		for w: World in [real, loaded.world]:
			for i: int in 3:
				w.advance_week()
		save_ok = WorldSave.world_json(loaded.world) == WorldSave.world_json(real)
	var equal_loaded: WorldSave.LoadResult = WorldSave.from_json(WorldSave.to_json(equal, WorldSave._meta_for(equal, "x")))
	save_ok = save_ok and equal_loaded.ok() and equal_loaded.world.settings.regionale_entwicklung == GameSettings.RegionaleEntwicklung.GLEICH
	PlayerGenerator._regions = saved
	print("Regionale Entwicklung: gleiche Startstärke, Potential und Nachwuchs nur bei „realistisch“ je Region (%d NAPL-Spieler tiefer)  [%s]" % [
		lower, "OK" if start_ok and lower > 0 and rookie_ok else "ABWEICHUNG"])
	print("Regionale Entwicklung: Faktor nach Region des Teams (Liga und Season Opener), Speichern/Laden gleich  [%s]" % [
		"OK" if env_ok and save_ok else "ABWEICHUNG"])


## GM2: Ein Jahr mit Anhalten vor jeder eigenen Serie (Autopilot überall) muss Zeichen für
## Zeichen dieselbe Welt ergeben wie das Referenz-Jahr ohne Anhalten. In jeder Turnierart wird
## dabei einmal mit offener Vor-Spiel-Entscheidung gespeichert und mit dem geladenen Stand
## weitergespielt.
func _print_pause_check(reference: World) -> void:
	var w: World = _new_world(1)
	w.user_team = GM_TEST_TEAM
	w.gm_settings = GmRules.defaults_all_autopilot()
	var pauses: int = 0
	var saved: PackedStringArray = []
	var saves_ok: bool = true
	var own_ok: bool = true
	while w.year == World.START_YEAR:
		if w.advance_week(true):
			continue
		pauses += 1
		var m: Dictionary = w.open_match()
		own_ok = own_ok and (m.get("a", "") == GM_TEST_TEAM or m.get("b", "") == GM_TEST_TEAM)
		var kind: String = "%s %s" % [m.get("wettbewerb", ""), str(m.get("stufe", "")).get_slice(" ", 0)]
		if not saved.has(kind):
			# Alle Arten einmal; jede Liga-Phase nur in Split 1 (gleicher Code)
			if kind.begins_with("KEL Split 2") or kind.begins_with("KEL Split 3"):
				continue
			saved.append(kind)
			var loaded: WorldSave.LoadResult = WorldSave.from_json(WorldSave.to_json(w))
			if not loaded.ok() or WorldSave.world_json(loaded.world) != WorldSave.world_json(w):
				saves_ok = false
				print("  offener Stand %s: nach dem Laden anders. %s" % [kind, loaded.error])
			else:
				w = loaded.world
	var same: bool = WorldSave.world_json(w) == WorldSave.world_json(reference)
	print("GM2-Anhalten: %d Serien, jede eigene %s, Jahr gleich wie ohne Anhalten %s, Speichern/Laden mit offener Vor-Spiel-Entscheidung gleich %s (%s)  [%s]" % [
		pauses, _yes_no(own_ok), _yes_no(same), _yes_no(saves_ok), ", ".join(saved),
		"OK" if pauses > 0 and own_ok and same and saves_ok else "ABWEICHUNG"])

	# Alte Top-6-Playoffs („Einheitlich“): Runde angehalten und fortgesetzt
	var texts: PackedStringArray = []
	var stops: int = 0
	for pausing: bool in [false, true]:
		var s: Season = _regular_season("KEL", {"seed": 1, "preset": "double1", "bestOf": 1})
		s.pause_team = s.playoff_seeds()[2] if pausing else ""
		while not s.done:
			s.play_playoff_round()
			if s.is_waiting():
				stops += 1
				s.waiting = {}
				s.cleared = true
		texts.append(_bracket_text(s))
	print("GM2-Anhalten in den alten Top-6-Playoffs: %d Halt(e), Ergebnis gleich  [%s]" % [stops,
		"OK" if stops > 0 and texts[0] == texts[1] else "ABWEICHUNG"])


## Test-Aufträge für GM2: feste Regeln, damit zwei Läufe dieselben Entscheidungen treffen.
## Beim zweiten Halt kommt der Ersatzspieler ins Team, ab Halt 6 wechselt der Wochenfokus.
func _gm2_run(weeks: int, reload_at: int) -> World:
	var w: World = _new_world(1)
	w.user_team = GM_TEST_TEAM
	w.gm_settings = GmRules.defaults_all_autopilot()
	w.gm_settings["autopilot_aufstellung"] = false
	w.gm_settings["autopilot_training"] = false
	w.set_training_order("scrims")
	var stops: int = 0
	var start: int = w.week
	while w.week < start + weeks:
		if w.advance_week(true):
			continue
		stops += 1
		if stops == 2:
			w.set_user_lineup(_swap_bench(w))
		if stops == 6:
			w.set_training_order("vod_review")
		if stops == reload_at:
			w = WorldSave.from_json(WorldSave.to_json(w)).world
	return w


## Aufstellung mit dem ersten Ersatzspieler statt seines Starters.
func _swap_bench(w: World) -> Dictionary:
	var names: Dictionary = w.planned_lineup()
	var bench: Array[Player] = w.user_team_now().bench()
	if not bench.is_empty():
		names[bench[0].role] = bench[0].nickname
	return names


## GM2: Aufstellung beim Halt ändern, Reproduzierbarkeit, Rückfall, Training, Nachrichten.
func _print_gm2_checks() -> void:
	_print_region_checks()
	_print_potential_checks()
	# 0. Fokus wählen schaltet den Autopiloten Training aus (01.01.2027)
	var fw: World = _new_world(1)
	fw.user_team = GM_TEST_TEAM
	fw.gm_settings = GmRules.defaults_all_autopilot()
	var first: bool = fw.choose_training_focus("scrims")
	var second: bool = fw.choose_training_focus("vod_review")
	print("GM2-Training: Fokus wählen schaltet den Autopiloten aus, andere bleiben an  [%s]" % [
		"OK" if first and not second and fw.user_controls("training") and not fw.user_controls("aufstellung")
		and fw.training_focus() == "vod_review" else "ABWEICHUNG"])
	# 1. Beim Halt geänderte Aufstellung gilt in genau dieser Serie, nur im eigenen Team
	var w: World = _new_world(1)
	w.user_team = GM_TEST_TEAM
	w.gm_settings = GmRules.defaults_all_autopilot()
	w.gm_settings["autopilot_aufstellung"] = false
	w.advance_week(true)
	var match_open: Dictionary = w.open_match()
	var opponent: String = str(match_open["b"] if match_open["a"] == GM_TEST_TEAM else match_open["a"])
	var names: Dictionary = _swap_bench(w)
	var engine: Season = w.get_league("KEL").season
	var opponent_before: Dictionary = GmRules.lineup_names(engine.get_team(opponent).team)
	w.set_user_lineup(names)
	w.advance_week(true)
	var last: Dictionary = {}
	for item: Dictionary in WorldQuery.team_series_of_year(w, GM_TEST_TEAM):
		last = item
	var played: Dictionary = {}
	var played_opponent: Dictionary = {}
	for side: String in ["A", "B"]:
		for pr: MatchResult.PlayerRating in (last["series"] as Season.Series).games[0].ratings[side]:
			if side == last["side"]:
				played[pr.role] = pr.player.nickname
			else:
				played_opponent[pr.role] = pr.player.nickname
	var lineup_ok: bool = played.size() == 5 and played_opponent.size() == 5
	for role: String in RiftSim.ROLES:
		lineup_ok = lineup_ok and played.get(role) == names[role] and played_opponent.get(role) == opponent_before[role]
	print("GM2-Aufstellung beim Halt geändert: gilt in dieser Serie, Gegner %s wie angezeigt  [%s]" % [opponent,
		"OK" if lineup_ok else "ABWEICHUNG"])

	# 2. Feste Test-Aufträge: zweimal gleich, auch mit Speichern/Laden beim Halt; andere Ligen unberührt
	var run_a: World = _gm2_run(6, -1)
	var run_b: World = _gm2_run(6, 4)
	var plain: World = _new_world(1)
	for i: int in 6:
		plain.advance_week()
	var others: bool = true
	for i: int in plain.leagues.size():
		if plain.leagues[i].id() != "KEL":
			for t: Team in plain.leagues[i].teams:
				others = others and _team_state(WorldQuery.current_team(plain, t.short)) == _team_state(WorldQuery.current_team(run_a, t.short))
	var repro: bool = WorldSave.world_json(run_a) == WorldSave.world_json(run_b)
	var differs: bool = _team_state(WorldQuery.current_team(plain, GM_TEST_TEAM)) != _team_state(WorldQuery.current_team(run_a, GM_TEST_TEAM))
	print("GM2-Test-Aufträge (Aufstellung, Training) 6 Wochen: reproduzierbar mit Speichern/Laden beim Halt %s, eigenes Team anders %s, andere Ligen gleich %s  [%s]" % [
		_yes_no(repro), _yes_no(differs), _yes_no(others), "OK" if repro and differs and others else "ABWEICHUNG"])
	var results: Array[Dictionary] = _messages_of(run_a, GmRules.NACHRICHT_ERGEBNIS)
	var lines: int = 0
	for msg: Dictionary in results:
		lines += str(msg["text"]).count("•")
	var series_count: int = WorldQuery.team_series_of_year(run_a, GM_TEST_TEAM).size()
	print("GM2-Wochennachrichten: %d Ergebnis-Nachrichten mit %d Serien, gespielt %d  [%s]" % [results.size(), lines,
		series_count, "OK" if lines == series_count and lines > 0 else "ABWEICHUNG"])

	# 3. Importregel: ungültige Aufstellung erkannt, vor der Serie springt die KI ein
	var team: Team = w.user_team_now()
	var problem: String = GmRules.lineup_problem(team, GmRules.lineup_names(team), "Nirgendwo", 2)
	var empty_role: Dictionary = GmRules.lineup_names(team)
	empty_role["SUP"] = ""
	var missing: String = GmRules.lineup_problem(team, empty_role, "Korea", 2)
	w.set_lineup_order(GM_TEST_TEAM, empty_role)
	w.advance_week()
	var fallback: int = _messages_of(w, GmRules.NACHRICHT_RUECKFALL).size()
	print("GM2-Prüfung der Aufstellung: „%s“, „%s“, Rückfall mit %d Nachricht  [%s]" % [problem, missing, fallback,
		"OK" if problem.begins_with("Zu viele Import") and missing.begins_with("Für SUP") and fallback == 1 else "ABWEICHUNG"])

	# 4. Wochenfokus: kleine Wirkung in die richtige Richtung (Split 1, 8 Wochen, gleiche Spiele)
	var chem: Dictionary = {}
	var stats: Dictionary = {}
	for def: Dictionary in TrainingRules.definitions():
		var s: Season = Season.create(Database.get_teams_in_league("KEL"), {"seed": 1, "preset": "tournament",
			"keepForm": true, "formSpan": 1.0, "trainScale": 0.8})
		var effect: Dictionary = TrainingRules.effect(def["id"])
		if not effect.is_empty():
			s.training[GM_TEST_TEAM] = effect
		for i: int in 8:
			s.develop_week()
		var t: Team = s.get_team(GM_TEST_TEAM).team
		chem[def["id"]] = t.chemistry
		var sums: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
		for p: Player in t.players:
			for i: int in 5:
				sums[i] += p.stats()[i] / t.players.size()
		stats[def["id"]] = sums
	var base: Array[float] = stats["ausgewogen"]
	var info: PackedStringArray = []
	for id: String in stats:
		var v: Array[float] = stats[id]
		info.append("%s Chemistry %+.1f, MEC %+.2f, MAC %+.2f" % [id, float(chem[id]) - float(chem["ausgewogen"]),
			v[0] - base[0], v[2] - base[2]])
	var training_ok: bool = float(chem["scrims"]) > float(chem["ausgewogen"]) and float(chem["pause"]) < float(chem["ausgewogen"]) \
			and (stats["solo_queue"] as Array)[0] > base[0] and (stats["vod_review"] as Array)[2] > base[2] \
			and (stats["pause"] as Array)[0] < base[0]
	print("GM2-Wochenfokus nach 8 Wochen gegen ausgewogen: %s  [%s]" % ["; ".join(info), "OK" if training_ok else "ABWEICHUNG"])


static func _yes_no(v: bool) -> String:
	return "ja" if v else "nein"


## Ergebnisse einer Saison als Text (alle gespielten Serien).
static func _season_results(s: Season) -> String:
	if s == null:
		return ""
	var parts: PackedStringArray = []
	for w: Season.Week in s.results:
		for day: Array in w.days:
			for sr: Season.Series in day:
				parts.append("%s-%s %d:%d" % [sr.a, sr.b, sr.wins_a, sr.wins_b])
	return " ".join(parts)


## Form und Werte der Spieler eines Teams als Text.
static func _team_state(t: Team) -> String:
	var parts: PackedStringArray = []
	for p: Player in t.players:
		parts.append("%s %.6f %.6f" % [p.nickname, p.form, p.overall()])
	return " ".join(parts)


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
		parts.append("Jahr %d: vorher %d, Rücktritte %s, Rookies %s, Nachrücker %s, Meister %s, Turniere %s, Transfers %s, Schnappschuss %s" % [
			r.year, r.players_before, str(r.retired), str(r.rookies), str(r.promoted), str(r.champions),
			str(r.tournament_winners), str(r.transfers), str(r.snapshot)])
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


## Mid-Year Masters kurz: Direkteinsteiger, Play-In mit Sieger, Sieger und Finalist mit Region.
func _mym_text(t: Tournament) -> String:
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


## World Championship kurz: Mid-Year-Masters-Sieger, Play-In, Zusatzplatz, Swiss-Weitergekommene, Viertelfinale,
## Sieger, Finalist und Halbfinalisten.
func _worlds_text(t: Tournament) -> String:
	var mym_winner: String = ""
	var extra: String = ""
	var play_in: PackedStringArray = []
	for e: Tournament.Entry in t.entries:
		if e.label.begins_with("Mid-Year-Masters-Sieger"):
			mym_winner = e.short
		elif e.label.ends_with("(Mid-Year-Masters-Zusatzplatz)"):
			extra = "%s (%s)" % [e.short, e.region]
		elif e.stage == 0:
			play_in.append(e.short)
	var parts: PackedStringArray = ["Mid-Year-Masters-Sieger " + mym_winner]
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


## Season Opener kurz: Teilnehmer, Gruppen, K.-o.-Ergebnisse, Sieger.
func _opener_text(t: Tournament) -> String:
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
## Spielstand Jahresende aus dem Referenzlauf (volle Prüfung).
var _big_save: WorldSave.SaveResult = null
## Spielstände für Speichern/Laden über zwei Jahre, angelegt im 10-Jahres-Lauf (volle Prüfung).
var _two_year_saves: Array[Dictionary] = []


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

	var label_old: String = _captures.keys()[-1]
	var old_world: World = WorldSave.from_json(_captures[label_old]["json"]).world
	_print_event_check(old_world)
	_print_show_check(old_world)
	# Alter Stand aus der Zeit vor dem eigenen Universum (Format 25): alte Namen und Kennungen,
	# Spiele mit fertigem Text statt Ereignissen
	for g: MatchResult in _all_games(old_world):
		g.old_log = g.game_log
		g.set_events_code("")
		g.game_seed = -1
	var old_state: String = WorldSave.world_json(old_world)
	var old_text: String = LegacyNames.to_old(WorldSave.to_json(old_world))
	old_text = old_text.replace("\"version\":%d" % WorldSave.VERSION, "\"version\":25")
	var had_old: bool = RegEx.create_from_string(LegacyNames.FORBIDDEN).search(old_text) != null
	var loaded_old: WorldSave.LoadResult = WorldSave.from_json(old_text)
	var old_ok: bool = had_old and loaded_old.ok() and loaded_old.version == 25 \
			and WorldSave.world_json(loaded_old.world) == old_state
	print("Alter Spielstand mit alten Namen (%s, Format 25): lädt mit den neuen Namen, Zustand gleich  [%s]" % [
			label_old, "OK" if old_ok else "ABWEICHUNG " + loaded_old.error])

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
		# (gespeichert im Referenzlauf, _print_world_check)
		var big: WorldSave.SaveResult = _big_save
		print("Spielstand Jahresende (3 volle Splits): Datei %.1f KB, JSON entpackt %.1f KB  [%s]" % [
			big.file_bytes / 1024.0, big.json_bytes / 1024.0, "OK" if big.ok() else big.error])

	_print_save_error_checks()


## Alle Spiele des laufenden Jahres (Ligen und Turniere).
func _all_games(world: World) -> Array[MatchResult]:
	var result: Array[MatchResult] = []
	var items: Array[Dictionary] = []
	for wl: World.WorldLeague in world.leagues:
		for r: World.SplitRecord in wl.records:
			items.append_array(WorldQuery.competition_series(r.season))
		if wl.season != null:
			items.append_array(WorldQuery.competition_series(wl.season))
	for t: Tournament in world.tournaments:
		items.append_array(WorldQuery.competition_series(t.engine, t))
	for item: Dictionary in items:
		result.append_array((item["series"] as Season.Series).games)
	return result


## Ablaufplan und Kommentare der Übertragung (M1, PLAN_MATCH 9).
func _print_show_check(world: World) -> void:
	var problems: PackedStringArray = Commentary.problems()
	print("Kommentare: %d Zeilen für %d Anlässe, je Anlass eine ohne Bedingung, Platzhalter und Bedingungen bekannt  [%s]" % [
			Commentary.count(), Commentary.OCCASIONS.size(), "OK" if problems.is_empty() else "ABWEICHUNG " + ", ".join(problems)])

	var before: String = WorldSave.world_json(world)
	var list: Array[Season.Series] = []
	for wl: World.WorldLeague in world.leagues:
		for r: World.SplitRecord in wl.records:
			for item: Dictionary in WorldQuery.competition_series(r.season):
				list.append(item["series"])
	for t: Tournament in world.tournaments:
		for item: Dictionary in WorldQuery.competition_series(t.engine, t):
			list.append(item["series"])
	var bad: Dictionary = {}
	var maps: int = 0
	var seconds: float = 0.0
	var highlights: float = 0.0
	var lines: int = 0
	var doubles: int = 0
	# Schnelle Prüfung: jede vierte Serie, volle Prüfung: alle
	for i: int in range(0, list.size(), 1 if full_check else 4):
		var ctx: Dictionary = MatchShow.context_for(world, list[i]) if i % 40 == 0 else {}
		var shows: Array[MatchShow] = MatchShow.for_series(list[i], ctx)
		if shows.size() != list[i].games.size():
			bad["Map fehlt"] = int(bad.get("Map fehlt", 0)) + 1
		doubles += _double_lines(shows)
		for g: int in shows.size():
			maps += 1
			seconds += shows[g].duration
			highlights += shows[g].highlight_duration
			lines += shows[g].beats.size()
			var problem: String = _show_problem(shows[g], list[i].games[g])
			if not problem.is_empty():
				bad[problem] = int(bad.get(problem, 0)) + 1
		if i % 40 == 0:
			var again: Array[MatchShow] = MatchShow.for_series(list[i], MatchShow.context_for(world, list[i]))
			for g: int in shows.size():
				if again[g].to_text() != shows[g].to_text():
					bad["nicht gleich"] = int(bad.get("nicht gleich", 0)) + 1
	# Bo5 zwischen starken Teams, damit auch die häufigsten Anlässe ausgereizt werden
	var bo5: int = 0
	var bo5_maps: int = 0
	var silent: int = 0
	var seconds_seen: Dictionary = {}
	var clocks: int = 0
	var tier1: Array[Team] = Database.get_all_teams().filter(func(t: Team) -> bool: return t.tier == 1)
	for i: int in 400 if full_check else 120:
		var a: Team = tier1[i % tier1.size()]
		var b: Team = tier1[(i * 7 + 3) % tier1.size()]
		if a == b:
			continue
		var ser := Season.Series.new()
		ser.a = a.short
		ser.b = b.short
		ser.best_of = 5
		ser.games = MatchSim.simulate_series(a, b, 5, {}, 1000 + i).games
		if ser.games.size() < 5:
			continue
		var shows: Array[MatchShow] = MatchShow.for_series(ser)
		bo5 += 1
		doubles += _double_lines(shows)
		for g: int in shows.size():
			bo5_maps += 1
			silent += shows[g].silent_kills
			var problem: String = _show_problem(shows[g], ser.games[g])
			if not problem.is_empty():
				bad[problem] = int(bad.get(problem, 0)) + 1
			for bt: MatchShow.Beat in shows[g].beats:
				if bt.clock >= 180 and not bt.events.is_empty():
					clocks += 1
					seconds_seen[bt.clock % 60] = int(seconds_seen.get(bt.clock % 60, 0)) + 1
	print("Keine Zeile doppelt in einer Serie: %d volle Bo5 und alle Serien oben, dabei %.2f Kills je Map ohne eigene Zeile  [%s]" % [
			bo5, float(silent) / maxi(1, bo5_maps), "OK" if doubles == 0 and bo5 > 20 else "ABWEICHUNG, %d doppelt" % doubles])
	var busiest: float = 100.0 * int(seconds_seen.values().max()) / maxi(1, clocks)
	print("Spieluhr gestreut: häufigste Sekunde bei %.1f %% der Ereignisse (Grenze 5 %%)  [%s]" % [busiest, "OK" if busiest <= 5.0 else "ABWEICHUNG"])
	var n: float = maxi(1, maps)
	print("Übertragung: %d Maps, im Schnitt %d s, Highlights %d s, %.1f Zeilen; gleiches Match = gleiche Übertragung, letzter Stand = Ergebnis, Gold und Kills nie vor dem Ereignis, Dauer im Zielbereich, Ganks nur mit Jungler, kein doppelter Tod im Teamfight, im Laning mindestens 60 s dazwischen  [%s]" % [
			maps, roundi(seconds / n), roundi(highlights / n), lines / n, "OK" if maps > 500 and bad.is_empty() else "ABWEICHUNG " + str(bad)])
	print("Ansehen ändert nichts: Welt vor und nach den Übertragungen gleich  [%s]" % (
			"OK" if WorldSave.world_json(world) == before else "ABWEICHUNG"))


## Wie viele Zeilen in den Maps einer Serie mehrfach vorkommen.
func _double_lines(shows: Array[MatchShow]) -> int:
	var seen: Dictionary = {}
	var doubles: int = 0
	for show: MatchShow in shows:
		for b: MatchShow.Beat in show.beats:
			doubles += 1 if seen.has(b.template) else 0
			seen[b.template] = true
	return doubles


## Was an einer Übertragung nicht stimmt ("" = alles gut). Zählt unabhängig vom Ablaufplan mit.
func _show_problem(show: MatchShow, game: MatchResult) -> String:
	var seen: Dictionary = {}
	var kills: Dictionary = {"A": 0, "B": 0}
	var last: MatchShow.Beat = null
	var lane_deaths: Dictionary = {}
	var fight_deaths: Dictionary = {}
	for b: MatchShow.Beat in show.beats:
		if b.text.is_empty() or b.text.contains("{"):
			return "Text " + b.occasion
		if last != null and (b.clock < last.clock or b.second <= last.second):
			return "Reihenfolge"
		var kill_gold: int = 0
		var closing: MatchEvent = null
		for i: int in b.events:
			var e: MatchEvent = game.events[i]
			if seen.has(i) or b.clock < e.minute * 60:
				return "Ereignis doppelt oder zu früh"
			seen[i] = true
			if e.kind == MatchEvent.Kind.KILL:
				var who: String = e.side + str(e.victim)
				if e.minute < 14:
					if b.clock - int(lane_deaths.get(who, -99)) < 60:
						return "Tod im Laning zu schnell"
					lane_deaths[who] = b.clock
					if (b.occasion == "gank" and e.killer != 1) or (b.occasion == "gank_hilfe" and not e.assist_roles().has(1)):
						return "Gank ohne Jungler"
				if e.group > 0:
					if fight_deaths.has([e.group, who]):
						return "Doppelter Tod im Kampf"
					fight_deaths[[e.group, who]] = true
				kills[e.side] += 1
				kill_gold += MatchEvent.KILL_GOLD if e.side == "A" else -MatchEvent.KILL_GOLD
			else:
				closing = e
		if b.kills != kills:
			return "Kills vor dem Ereignis"
		if closing != null and closing.minute >= 14 and b.gold_diff != closing.gold_diff:
			return "Gold am Ereignis"
		# Nach dem Laning ändert sich der Abstand nur durch Ereignisse
		if closing == null and last != null and last.clock >= 14 * 60 and b.gold_diff != last.gold_diff + kill_gold:
			return "Gold vor dem Ereignis"
		if last != null and (b.gold["A"] < last.gold["A"] - 900 or b.gold["B"] < last.gold["B"] - 900):
			return "Gold sinkt"
		last = b
	if seen.size() != game.events.size():
		return "Ereignis fehlt"
	if last.gold != {"A": int(game.team_gold["A"]), "B": int(game.team_gold["B"])} or int(last.towers[game.winner]) < 5:
		return "Endstand Gold oder Türme"
	for side: String in ["A", "B"]:
		if last.kills[side] != int(game.kills[side]) or last.drakes[side] != int(game.drakes[side]):
			return "Endstand Kills oder Drachen"
		for r: int in 5:
			var p: MatchResult.PlayerRating = game.ratings[side][r]
			if last.kda[side][r] != [p.kills, p.deaths, p.assists]:
				return "Endstand Spieler"
	if show.duration < 180.0 or show.duration > 240.0:
		return "Dauer"
	if show.highlight_duration < MatchShow.HIGHLIGHT_MIN or show.highlight_duration > MatchShow.HIGHLIGHT_MAX:
		return "Dauer Highlights"
	if show.beats.size() < MatchShow.LINES_MIN or show.beats.size() > MatchShow.LINES_MAX:
		return "Zeilenzahl"
	return ""


## Match-Ereignisse (M0): aus den Ereignissen gezählt = Endstatistik, für alle Spiele des
## Jahres; Archiv der Finals und eigenen Serien; Orte vollständig.
func _print_event_check(world: World) -> void:
	var games: Array[MatchResult] = _all_games(world)
	var bad: Dictionary = {}
	var event_count: int = 0
	var marks: Dictionary = {}
	for g: MatchResult in games:
		event_count += g.events.size()
		# Code im Spielstand: hin und zurück gleich
		var again := MatchResult.new()
		again.game_seed = g.game_seed
		again.set_events_code(MatchEvent.encode(g.events))
		if _event_numbers(again) != _event_numbers(g):
			bad["Code"] = int(bad.get("Code", 0)) + 1
		var problem: String = _event_problem(g)
		if not problem.is_empty():
			bad[problem] = int(bad.get(problem, 0)) + 1
		for e: MatchEvent in g.events:
			for m: int in [MatchEvent.FIRST_BLOOD, MatchEvent.GANK, MatchEvent.THROW, MatchEvent.COMEBACK, MatchEvent.LEAD_CHANGE]:
				if e.has_mark(m):
					marks[m] = int(marks.get(m, 0)) + 1
	var n: float = maxi(1, games.size())
	print("Match-Ereignisse: %d Spiele, %.1f Ereignisse je Spiel; je Spiel First Blood %.2f, Ganks %.2f, Throws %.2f, Comeback-Fights %.2f, Führungswechsel %.2f; Kills, Tode, Assists, Drachen, Gold und Sieger wie in der Endstatistik  [%s]" % [
			games.size(), event_count / n, marks.get(MatchEvent.FIRST_BLOOD, 0) / n, marks.get(MatchEvent.GANK, 0) / n,
			marks.get(MatchEvent.THROW, 0) / n, marks.get(MatchEvent.COMEBACK, 0) / n, marks.get(MatchEvent.LEAD_CHANGE, 0) / n,
			"OK" if games.size() > 1000 and bad.is_empty() else "ABWEICHUNG " + str(bad)])

	# Nachspielen: gleiche Teams und der gespeicherte Seed ergeben dieselben Ereignisse
	var team_a: Team = Database.get_team("BYN")
	var team_b: Team = Database.get_team("DTS")
	var replay_ok: bool = true
	for s: SeriesResult in [MatchSim.simulate_series(team_a, team_b, 5, {}, 4711), MatchSim.simulate_series(team_b, team_a, 5, {}, 99)]:
		for i: int in s.games.size():
			var g: MatchResult = s.games[i]
			var again: MatchResult = MatchSim.simulate_game(g.team_a, g.team_b, {"pressure": i == 4}, g.game_seed)
			replay_ok = replay_ok and _event_numbers(again) == _event_numbers(g) and again.winner == g.winner
	print("Match nachspielen: gleiche Teams und gespeicherter Seed ergeben dieselben Ereignisse  [%s]" % (
			"OK" if replay_ok else "ABWEICHUNG"))

	# Archiv: 3 Finals je Liga, dazu alle eigenen Liga-Serien
	var own_before: String = world.user_team
	world.user_team = "BYN"
	world.archive_league_matches(world.year)
	var want_own: int = 0
	var want_finals: int = 0
	for wl: World.WorldLeague in world.leagues:
		want_finals += wl.records.size()
		for r: World.SplitRecord in wl.records:
			for item: Dictionary in WorldQuery.competition_series(r.season):
				var ser: Season.Series = item["series"]
				want_own += 1 if ser.a == "BYN" or ser.b == "BYN" else 0
	var finals: int = 0
	var own: int = 0
	var archive_ok: bool = true
	for entry: World.ArchivedSeries in world.match_archive:
		finals += 1 if entry.is_final else 0
		own += 1 if entry.series.a == "BYN" or entry.series.b == "BYN" else 0
		if entry.is_final:
			for wl: World.WorldLeague in world.leagues:
				if wl.id() == entry.league_id:
					archive_ok = archive_ok and wl.record_for(entry.year, entry.split).champion == entry.series.winner
	var state: String = WorldSave.world_json(world)
	var loaded: WorldSave.LoadResult = WorldSave.from_json(WorldSave.to_json(world))
	archive_ok = archive_ok and finals == want_finals and own == want_own and finals > 0 \
			and loaded.ok() and WorldSave.world_json(loaded.world) == state
	print("Match-Archiv: %d Split-Finals (Sieger = Meister), %d Serien von BYN, speichern und laden gleich  [%s]" % [
			finals, own, "OK" if archive_ok else "ABWEICHUNG " + loaded.error])
	world.match_archive.clear()
	world.user_team = own_before

	var area_ids: Array[String] = []
	for row: PackedStringArray in Database.parse_csv_text(FileAccess.get_file_as_string("res://data/default/map_areas.csv")).slice(1):
		area_ids.append(row[0])
	var names_ok: bool = area_ids == MatchEvent.AREAS
	var farm: int = 0
	for role: String in RiftSim.ROLES:
		farm += int(MatchSim.FARM[role])
	names_ok = names_ok and farm == MatchEvent.FARM_PER_MINUTE and int(RiftSim.DEFAULTS["kill"]) == MatchEvent.KILL_GOLD
	for id: String in MatchEvent.OBJECTIVES:
		names_ok = names_ok and Terms.has(id)
	print("Kartenbereiche und Objectives der Ereignisse stehen in map_areas.csv und begriffe.csv, Gold je Kill und Farm wie in der Simulation  [%s]" % (
			"OK" if names_ok else "ABWEICHUNG"))


func _event_numbers(g: MatchResult) -> Array:
	var out: Array = []
	for e: MatchEvent in g.events:
		out.append(e.numbers())
	return out


## "" oder was an den Ereignissen eines Spiels nicht zur Endstatistik passt.
func _event_problem(g: MatchResult) -> String:
	if g.events.is_empty():
		return "keine Ereignisse"
	var kills: Dictionary = {"A": [0, 0, 0, 0, 0], "B": [0, 0, 0, 0, 0]}
	var deaths: Dictionary = {"A": [0, 0, 0, 0, 0], "B": [0, 0, 0, 0, 0]}
	var assists: Dictionary = {"A": [0, 0, 0, 0, 0], "B": [0, 0, 0, 0, 0]}
	var drakes: Dictionary = {"A": 0, "B": 0}
	var fights: int = 0
	var minute: int = 0
	for e: MatchEvent in g.events:
		if e.minute < minute:
			return "Reihenfolge"
		minute = e.minute
		if e.kind == MatchEvent.Kind.KILL:
			var other: String = "B" if e.side == "A" else "A"
			kills[e.side][e.killer] += 1
			deaths[other][e.victim] += 1
			for i: int in e.assist_roles():
				assists[e.side][i] += 1
		if e.kind >= MatchEvent.Kind.OBJECTIVE or e.kind == MatchEvent.Kind.KILL:
			if e.area.is_empty():
				return "Ort fehlt"
		if e.kind == MatchEvent.Kind.OBJECTIVE and e.objective == "drake":
			drakes[e.side] += 1
		if e.kind == MatchEvent.Kind.TEAMFIGHT:
			fights += 1
		if e.kind == MatchEvent.Kind.PHASE and e.gold_diff != g.gold14:
			return "Gold nach dem Laning"
	for side: String in ["A", "B"]:
		for i: int in 5:
			var r: MatchResult.PlayerRating = g.ratings[side][i]
			if kills[side][i] != r.kills or deaths[side][i] != r.deaths or assists[side][i] != r.assists:
				return "K/D/A"
	var last: MatchEvent = g.events[-1]
	if last.kind != MatchEvent.Kind.END or last.side != g.winner:
		return "Sieger"
	if drakes != g.drakes or fights != g.fights:
		return "Drachen oder Teamfights"
	if last.gold_diff != g.gold[-1] or last.gold_a != g.team_gold["A"] or absi(last.gold_b() - int(g.team_gold["B"])) > 15:
		return "Endgold"
	return ""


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
		# Originalgetreue Formate (20.12.2026): mitten in den Stufen nach der regulären Saison
		if wl.season != null and wl.season.bracket != null and not wl.season.done \
				and wl.season.bracket.stages.size() > 1:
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
	var teams: Array[Team] = _first_teams("KEL", 8)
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
	for pair: Array in [["KEL", 3], ["CEL", 3], ["EPL", 3], ["NAPL", 3], ["LBR", 2], ["PPC", 2]]:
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
	var teams: Array[Team] = _first_teams("EPL", 6)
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


## Speichern/Laden mitten im Turnier: Season-Opener-Format mit den Tier-1-Teams, nach
## zwei Schritten (mitten in der Gruppenphase) als JSON gespeichert und geladen.
## Beide spielen zu Ende; das Ergebnis muss gleich sein.
func _check_tournament_save() -> void:
	var teams: Array[Team] = []
	for league: String in ["KEL", "CEL", "EPL", "NAPL", "LBR", "PPC", "KEL", "CEL"]:
		for team: Team in Database.get_teams_in_league(league):
			if not teams.has(team):
				teams.append(team)
				break
	var original: Tournament = Tournament.create("opener", 2026, 12345, teams, _entries_for(teams))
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


## Rücktritte eines Jahres (Info, Schritt V7): nach Grund (Alter in Woche 1; kein
## Angebot, nur Bankangebote, lange vereinslos in Woche 6), Quote, Ø Alter der Starter,
## Ø PRO aller aktiven Spieler und der Zurückgetretenen, ältester aktiver Spieler (Teams
## und vereinslos), Starter ab 30, Chemistry-Abzug durch neue Starter.
func _retirement_info(world: World, rec: World.YearRecord) -> String:
	if rec == null:
		return "keine Chronik"
	var reasons: Dictionary = {"alter": 0, "kein_angebot": 0, "nur_bank": 0, "lange_vereinslos": 0}
	var pro_sum: float = 0.0
	var pro_n: int = 0
	var with_team: int = 0
	for e: Dictionary in rec.retired:
		if not str(e.get("team", "")).is_empty():
			with_team += 1
		var reason: String = str(e.get("grund", "alter"))
		reasons[reason] = int(reasons.get(reason, 0)) + 1
		if int(e.get("pro", -1)) >= 0:
			pro_sum += int(e["pro"])
			pro_n += 1
	var starter_age: float = 0.0
	var starter_n: int = 0
	var starters_30: int = 0
	var all_pro: float = 0.0
	var all_n: int = 0
	var oldest: Player = null
	var oldest_where: String = ""
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				if p.professionalism >= 0:
					all_pro += p.professionalism
					all_n += 1
				if oldest == null or p.age > oldest.age:
					oldest = p
					oldest_where = team.short
				if team.is_starter(p):
					starter_age += p.age
					starter_n += 1
					if p.age >= 30:
						starters_30 += 1
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			if p.professionalism >= 0:
				all_pro += p.professionalism
				all_n += 1
			if oldest == null or p.age > oldest.age:
				oldest = p
				oldest_where = "vereinslos " + region
	return "mit Team %d, aus dem Pool %d, Rookies %d; nach Grund Alter %d, kein Angebot %d, nur Bankangebote %d, lange vereinslos %d; Quote %.1f %%; Ø Alter Starter %.1f; Ø PRO alle %.1f, Zurückgetretene %.1f; ältester aktiver Spieler %s (%s, %d); Starter ab 30: %d; Chemistry-Abzug neue Starter gesamt %.0f" % [
		with_team, rec.retired.size() - with_team, rec.rookies.size(),
		int(reasons["alter"]), int(reasons["kein_angebot"]), int(reasons["nur_bank"]), int(reasons["lange_vereinslos"]),
		100.0 * rec.retired.size() / maxi(1, rec.players_before), starter_age / maxi(1, starter_n),
		all_pro / maxi(1, all_n), pro_sum / maxi(1, pro_n), oldest.display_name() if oldest != null else "-",
		oldest_where, oldest.age if oldest != null else 0, starters_30,
		int(rec.transfers.get("chem_abzug10", 0)) / 10.0]


## Offseason (Teil 5) und Prüfung aus dem GDD-Abschnitt Weltentwicklung: Welt Seed 1
## über 10 Jahre. Pro Jahr Liga-Schnitt OVR, Rücktritte, Rookies, Weltmeister,
## ältester Stammspieler und Stammspieler ab 30. Ziele aus dem GDD: Liga-Schnitt
## bleibt innerhalb von ±2 OVR, rund 8 % Rücktritte pro Jahr (geprüft: Schnitt 6–10 %).
## Dazu: keine doppelten Gamertags, Spielerinnen je Rolle und Region (Info), Speichern/Laden
## über den Jahreswechsel, Laufzeit und Spielstandgröße nach 10 Jahren.
## Mehr-Seed-Messung (siehe seed_run).
func _world_seeds_run() -> void:
	var seeds: Array[int] = [1, 2, 3, 4, 5]
	# Datenwerte für Varianten überschreiben: -- set=chem_knie:70,chem_oben_faktor:0.5
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("set="):
			for part: String in arg.substr(4).split(",", false):
				var kv: PackedStringArray = part.split(":")
				var target: Dictionary = MarketRules._params if MarketRules._params.has(kv[0]) else PlayerGenerator._params
				target[kv[0]] = kv[1].to_float()
				print("Variante: %s = %s" % [kv[0], kv[1]])
	if OS.get_cmdline_user_args().has("chemtest"):
		_print_balance_pairs(_tier1_teams())
		_print_chem_value(_tier1_teams())
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("seeds="):
			seeds.clear()
			for part: String in arg.substr(6).split(","):
				seeds.append(int(part))
	for seed_value: int in seeds:
		print("=== Welt-Seed %d ===" % seed_value)
		_print_offseason_check(seed_value, true)


func _print_offseason_check(seed_value: int = 1, measure_only: bool = false) -> void:
	_youth_years.clear()
	var world: World = _new_world(seed_value)
	var base: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		base[wl.id()] = _league_average(wl)
	var parts: PackedStringArray = []
	for wl: World.WorldLeague in world.leagues:
		parts.append("%s %.1f" % [wl.id(), base[wl.id()]])
	print("Weltentwicklung Start: Liga-Schnitt OVR %s" % ", ".join(parts))
	var finance_start: Dictionary = _league_money(world)
	var subsidy_streak: Dictionary = {}  # Kürzel -> Jahre in Folge mit Zuschuss
	var long_deficit: Dictionary = {}  # Kürzel -> längste Serie (ab 3)
	var deficit_notes: Dictionary = {}  # Kürzel -> Array[String] (Bilanz der Jahre mit Zuschuss)
	var starter_changes: int = 0  # Starterwechsel aller Teams über alle Jahre
	var team_years: int = 0

	var start_ms: int = Time.get_ticks_msec()
	var max_dev: float = 0.0
	var rates: Array[float] = []
	var after_two_years: String = ""
	var after_two_years_state: String = ""
	var money_three_years: String = ""  # Stand nach drei Jahren für die Geldfaktor-Prüfung
	var split_seen: Dictionary = {}  # Liga -> Anzahl Split-Ergebnisse (Dynastie-Info)
	var last_budget: Dictionary = {}  # Kürzel -> Budget nach der letzten Buchung (Geldfluss-Info)
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			last_budget[team.short] = team.budget
	_two_year_saves.clear()
	for i: int in 10:
		var year: int = world.year
		if i == 1 and not measure_only:
			_two_year_snapshot("nach dem Jahreswechsel", world)
		while world.year == year and not _stop_before_offseason(world):
			world.advance_week()
			_print_split_ends(world, split_seen)
		if i == 0 and not measure_only:
			_two_year_snapshot("vor der Offseason", world)
		print("Kader-Info %d: %s" % [year, _bench_usage(world)])
		print("Trainings-Info %d: %s" % [year, _training_info(world)])
		print("Entwicklungs-Info %d: %s" % [year, _development_info(world)])
		print("Saisonform-Info %d: %s" % [year, _season_form_info(world)])
		var title_watch: Dictionary = _title_watch_start(world, year)
		if i == 0 and not measure_only:
			# Wochenweise bis zum Transferfenster (gleiches Ergebnis wie am Stück, siehe
			# Prüfung „wochenweise = am Stück“), dort Spielstand für die Zwei-Jahres-Prüfung.
			while world.year == year and not _stop_in_transfer_window(world):
				world.advance_week()
			_two_year_snapshot("mitten im Transferfenster", world)
		world.advance_to_year_end()
		var rec: World.YearRecord = world.get_year_record(year)
		print("Titel-Gegendruck-Info %d: %s" % [year, _title_watch_end(world, rec, title_watch)])
		print("Geldfluss-Info %d: %s" % [year, _money_flow_info(world, rec, last_budget)])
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
		print("Rücktritte-Info %d: %s" % [year, _retirement_info(world, rec)])
		var money: Dictionary = _league_money(world)
		var money_parts: PackedStringArray = []
		for wl: World.WorldLeague in world.leagues:
			var m: Dictionary = money[wl.id()]
			money_parts.append("%s Budget Ø %s, Gehalt Ø %s, Spieler-REP Ø %.1f, Team-REP Ø %.1f" % [wl.id(),
				SeasonFormat.money(int(m["budget"])), SeasonFormat.money(int(m["salary"])), m["player_rep"], m["team_rep"]])
		print("Finanzen %d: %s" % [year, " | ".join(money_parts)])
		print("Verträge-Info %d: %s" % [year, _contract_info(world, year)])
		print("Transfer-Info %d: %s" % [year, _transfer_info(world, year)])
		print("Ablöse-Info %d: %s" % [year, _fee_info(world, year)])
		print("Vereinslose-Info %d: %s" % [year, _free_agent_aging_info(world, year)])
		print("Star-Info %d: %s" % [year, _star_info(world, year)])
		print("Alters-Info %d: %s" % [year, _age_info(world)])
		print("Nachwuchs-Info %d: %s" % [year, _youth_info(world, year)])
		if rec != null:
			for line: Variant in rec.transfers.get("diagnose", []):
				print("Diagnose %d: %s" % [year, line])
		print("Wechsel-Info %d: %s" % [year, _move_matrix(world, year)])
		print("Talent-Info %d: %s" % [year, _talent_info(world, year)])
		print("Meister-Info %d: %s" % [year, _champions_info(world, year)])
		print("Star-Dauer-Info %d: %s" % [year, _free_star_info(world)])
		if rec != null and rec.transfers.has("starterwechsel"):
			starter_changes += int(rec.transfers["starterwechsel"])
			for wl: World.WorldLeague in world.leagues:
				team_years += wl.teams.size()
		if rec != null:
			for short: Variant in rec.finances:
				if int(rec.finances[short]["zuschuss"]) > 0:
					subsidy_streak[short] = int(subsidy_streak.get(short, 0)) + 1
					var f: Dictionary = rec.finances[short]
					var poked: bool = false
					for e: Variant in rec.transfers.get("pokern", []):
						if str(e).begins_with(str(short) + "|"):
							poked = true
					if not deficit_notes.has(short):
						deficit_notes[short] = []
					(deficit_notes[short] as Array).append("%d: Einnahmen %s, Gehälter %s, Staff %s, Zuschuss %s, Pokern %s" % [
						year, SeasonFormat.money(int(f["sponsoren"]) + int(f["preisgeld"])), SeasonFormat.money(int(f["gehaelter"])),
						SeasonFormat.money(int(f["staff"])), SeasonFormat.money(int(f["zuschuss"])), "ja" if poked else "nein"])
					if int(subsidy_streak[short]) >= 3:
						long_deficit[short] = maxi(int(long_deficit.get(short, 0)), int(subsidy_streak[short]))
				else:
					subsidy_streak[short] = 0
		if i == 1:
			after_two_years = _world_fingerprint(world)
			after_two_years_state = WorldSave.world_json(world)
		if i == 2 and not measure_only:
			money_three_years = WorldSave.world_json(world)
	var seconds: float = (Time.get_ticks_msec() - start_ms) / 1000.0
	var finance_end: Dictionary = _league_money(world)
	var runaway: PackedStringArray = []
	for league: Variant in finance_start:
		var ratio: float = float(finance_end[league]["budget"]) / maxf(1.0, float(finance_start[league]["budget"]))
		if ratio >= 2.0 or ratio <= 0.5:
			runaway.append("%s ×%.2f" % [league, ratio])
	print("Finanzen nach 10 Jahren: Liga-Budgets laufen davon (Ø verdoppelt oder halbiert)  [%s]" % (
		"WARNUNG: " + ", ".join(runaway) if not runaway.is_empty() else "keine Auffälligkeit"))
	var deficit_parts: PackedStringArray = []
	for short: Variant in long_deficit:
		deficit_parts.append("%s (%d Jahre in Folge)" % [short, long_deficit[short]])
		var board: String = ""
		for wl: World.WorldLeague in world.leagues:
			for team: Team in wl.teams:
				if team.short == str(short):
					board = team.board
		print("Defizit-Info %s (Vorstand %s): %s" % [short, board, " | ".join(PackedStringArray(deficit_notes.get(short, [])))])
	print("Finanzen nach 10 Jahren: Teams mindestens 3 Jahre in Folge im Defizit  [%s]" % (
		"WARNUNG: " + ", ".join(deficit_parts) if not deficit_parts.is_empty() else "keine Auffälligkeit"))
	var avg_rate: float = 0.0
	for r: float in rates:
		avg_rate += r
	avg_rate /= rates.size()
	print("Weltentwicklung Ziel Liga-Schnitt ±2 OVR: größte Abweichung %.2f  [%s]" % [max_dev,
		"OK" if max_dev <= 2.0 else "ZIEL VERFEHLT"])
	# Prüfband 5–10 % seit V8e (12.12.2026): Die mit V8d weggefallenen Rücktritte waren
	# unrealistische Rücktritte junger Stars ohne Angebot (GDD, Rücktritts-Zuschläge).
	print("Weltentwicklung Ziel 5–10 %% Rücktritte pro Jahr: Schnitt %.1f %%  [%s]" % [avg_rate * 100.0,
		"OK" if avg_rate >= 0.05 and avg_rate <= 0.10 else "ZIEL VERFEHLT"])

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

	# Spielerinnen: nur Info (keine Quote), Anzahl je Region und Rolle (Teams und vereinslos)
	var women_parts: PackedStringArray = []
	var women_total: int = 0
	for region: String in world.regions():
		var counts: PackedStringArray = []
		for role: String in RiftSim.ROLES:
			var n: int = world._count_women(region, role)
			women_total += n
			counts.append(str(n))
		women_parts.append("%s %s" % [region, "/".join(counts)])
	print("Weltentwicklung Info: Spielerinnen je Region (TOP/JGL/MID/ADC/SUP) nach 10 Jahren: %s; gesamt %d" % [
		", ".join(women_parts), women_total])

	# Importanteil je Liga nach 10 Jahren (Analyse Regionen-Drift)
	print("Weltentwicklung Info: %s" % _import_share(world))

	_print_title_runs(world)

	var per_team: float = float(starter_changes) / maxi(1, team_years)
	print("Weltentwicklung Ziel 1–2 Starterwechsel je Team und Jahr: Schnitt %.2f  [Info: %s]" % [per_team,
		"im Ziel" if per_team >= 1.0 and per_team <= 2.0 else ("darunter" if per_team < 1.0 else "darüber")])
	_check_rosters("Kader nach 10 Jahren", world)
	_check_unique_players("Spieler nach 10 Jahren", world)
	_check_import_rule("Importregel im Line-up nach 10 Jahren", world)
	print("Weltentwicklung: 10 Jahre in %.1f s" % seconds)
	var saved: WorldSave.SaveResult = WorldSave.save(world, "Debug-Prüfung", DEBUG_SAVE_ID)
	WorldSave.delete_save(DEBUG_SAVE_ID)
	print("Weltentwicklung: Spielstand nach 10 Jahren %.1f KB (JSON %.1f KB)  [%s]" % [
		saved.file_bytes / 1024.0, saved.json_bytes / 1024.0, "OK" if saved.ok() else saved.error])

	if measure_only:
		return
	for label: String in ["vor der Offseason", "mitten im Transferfenster", "nach dem Jahreswechsel"]:
		for snap: Dictionary in _two_year_saves:
			if snap["label"] == label:
				_save_load_two_years(snap, after_two_years, after_two_years_state)
	_two_year_saves.clear()
	_print_money_scale_check(money_three_years, 3)


## Dynastie-Info (V8a, nur Info): für jeden gerade beendeten Split einer Liga der Meister
## mit Team-OVR-Vorsprung vor dem stärksten und zweitstärksten anderen Team (negativ =
## schwächer), OVR-Rang, Chemistry gegenüber dem Liga-Schnitt, Starter, die schon vor der
## letzten Offseason Starter dieses Teams waren, Gehaltssumme und Budget gegenüber dem
## Liga-Schnitt. Stand: Teams am Ende des Splits (inkl. Playoffs).
func _print_split_ends(world: World, seen: Dictionary) -> void:
	for wl: World.WorldLeague in world.leagues:
		var n: int = wl.records.size()
		if n == int(seen.get(wl.id(), 0)):
			continue
		seen[wl.id()] = n
		var r: World.SplitRecord = wl.records[n - 1]
		var champ: Team = null
		var others: Array[float] = []
		var chem_sum: float = 0.0
		var pay_sum: float = 0.0
		var budget_sum: float = 0.0
		var pays: Dictionary = {}
		for team: Team in wl.teams:
			var pay: float = 0.0
			for p: Player in team.players:
				if p.contract != null:
					pay += p.contract.salary
			pays[team.short] = pay
			pay_sum += pay
			budget_sum += maxi(0, team.budget)
			chem_sum += team.chemistry
			if team.short == r.champion:
				champ = team
			else:
				others.append(team.overall())
		if champ == null:
			continue
		others.sort()
		others.reverse()
		var count: int = wl.teams.size()
		var rank: int = 1
		for o: float in others:
			if o > champ.overall():
				rank += 1
		var kept: String = "-"
		var prev: World.YearRecord = world.get_year_record(r.year - 1)
		if prev != null:
			var before: Dictionary = {}
			for e: Variant in prev.transfers.get("starter_vorher", []):
				var parts: PackedStringArray = str(e).split("|")
				if parts.size() == 3 and parts[0] == champ.short:
					before[parts[2]] = true
			var k: int = 0
			for role: String in RiftSim.ROLES:
				var p: Player = champ.get_player(role)
				if p != null and before.has(p.display_name()):
					k += 1
			kept = "%d/5" % k
		print("Dynastie-Info %d S%d %s: Meister %s, OVR-Rang %d, Vorsprung %+.1f / %+.1f, Chemistry %.0f (Liga Ø %.0f), Starter aus dem Vorjahr %s, Gehaltssumme ×%.2f, Budget ×%.2f" % [
			r.year, r.split, wl.id(), champ.short, rank, champ.overall() - others[0], champ.overall() - others[1],
			champ.chemistry, chem_sum / count, kept, float(pays[champ.short]) / maxf(1.0, pay_sum / count),
			float(maxi(0, champ.budget)) / maxf(1.0, budget_sum / count)])


## Titelserien je Liga über alle gespielten Splits (V8a): längste Serie und Titelanteil
## des erfolgreichsten Teams. GDD-Ziel (12.12.2026): längste Serie meist höchstens 4–5
## Splits, kein Team mehr als etwa 40 % der Titel einer Liga in 10 Jahren. Nur Info.
func _print_title_runs(world: World) -> void:
	var parts: PackedStringArray = []
	var over_streak: int = 0
	var over_share: int = 0
	for wl: World.WorldLeague in world.leagues:
		var counts: Dictionary = {}
		var best_run: int = 0
		var best_team: String = ""
		var run: int = 0
		var last: String = ""
		for r: World.SplitRecord in wl.records:
			counts[r.champion] = int(counts.get(r.champion, 0)) + 1
			run = run + 1 if r.champion == last else 1
			last = r.champion
			if run > best_run:
				best_run = run
				best_team = r.champion
		var top: String = ""
		for short: Variant in counts:
			if top.is_empty() or int(counts[short]) > int(counts[top]):
				top = str(short)
		var share: float = float(counts.get(top, 0)) / maxi(1, wl.records.size())
		if best_run > 5:
			over_streak += 1
		if share > 0.4:
			over_share += 1
		parts.append("%s längste Serie %d (%s), Titelanteil %s %.0f %%" % [wl.id(), best_run, best_team, top, share * 100.0])
	print("Titel-Info: %s" % " | ".join(parts))
	print("Weltentwicklung Ziel Titelserien (Serie ≤ 5, Titelanteil ≤ 40 %%): Ligen mit längerer Serie %d, mit höherem Anteil %d  [Info]" % [
		over_streak, over_share])


## Meister je Liga und Split eines Jahres (Info, für Titelserien): "KEL BYN/DTS/BYN | …".
func _champions_info(world: World, for_year: int) -> String:
	var parts: PackedStringArray = []
	for wl: World.WorldLeague in world.leagues:
		var champs: PackedStringArray = []
		for r: World.SplitRecord in wl.records:
			if r.year == for_year:
				champs.append(r.champion)
		parts.append("%s %s" % [wl.id(), "/".join(champs)])
	return " | ".join(parts)


## Vereinslose ab OVR 88 nach der Offseason (Info): Anzahl 88+ und 90+, je Spieler
## OVR und Jahre ohne Vertrag; längste Dauer.
func _free_star_info(world: World) -> String:
	var stars: PackedStringArray = []
	var n88: int = 0
	var n90: int = 0
	var longest: int = 0
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			if p.overall() < 88.0:
				continue
			n88 += 1
			if p.overall() >= 90.0:
				n90 += 1
			var years: int = world.year - p.free_since if p.free_since > 0 else 0
			longest = maxi(longest, years)
			stars.append("%s %.1f %dJ" % [p.display_name(), p.overall(), years])
	return "88+: %d, 90+: %d, längste Dauer ohne Vertrag %d Jahre; %s" % [n88, n90, longest,
		", ".join(stars) if not stars.is_empty() else "-"]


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


## Nach der zweiten Transferrunde (Offseason-Woche 4).
func _stop_in_transfer_window(world: World) -> bool:
	return world.current_phase().has("offseason") and world.week_in_phase() == 3


## Spielstand für die Zwei-Jahres-Prüfung an der aktuellen Stelle des 10-Jahres-Laufs
## (Datei, wie ein echter Spielstand). Vorher lief dafür jedes Mal eine eigene Welt bis
## zu dieser Stelle (Änderung 13.12.2026, gleiche Prüfung, etwa 3 Welt-Jahre weniger).
func _two_year_snapshot(label: String, world: World) -> void:
	var id: String = "%s_%d" % [DEBUG_SAVE_ID, _two_year_saves.size()]
	_two_year_saves.append({"label": label, "id": id, "state": WorldSave.world_json(world),
		"where": "Jahr %d, Woche %d, %s" % [world.year, world.week + 1, world.current_phase()["name"]],
		"saved": WorldSave.save(world, "Debug-Prüfung", id)})


## Spielstand aus dem 10-Jahres-Lauf laden, bis Ende des zweiten Jahres weiterspielen;
## muss dem Lauf ohne Speichern entsprechen.
func _save_load_two_years(snap: Dictionary, want: String, want_state: String) -> void:
	var saved: WorldSave.SaveResult = snap["saved"]
	var loaded: WorldSave.LoadResult = WorldSave.load_save(str(snap["id"]))
	WorldSave.delete_save(str(snap["id"]))
	if not saved.ok() or not loaded.ok():
		print("Speichern/Laden %s: fehlgeschlagen: %s%s  [ABWEICHUNG]" % [snap["label"], saved.error, loaded.error])
		return
	var same_state: bool = WorldSave.world_json(loaded.world) == str(snap["state"])
	while loaded.world.year < World.START_YEAR + 2:
		loaded.world.advance_week()
	var same_end: bool = _world_fingerprint(loaded.world) == want and WorldSave.world_json(loaded.world) == want_state
	print("Speichern/Laden %s (%s): Zustand gleich %s, nach zwei Jahren gleich wie ohne Speichern %s  [%s]" % [
		snap["label"], snap["where"], "ja" if same_state else "NEIN", "ja" if same_end else "NEIN",
		"OK" if same_state and same_end else "ABWEICHUNG"])


# --- Verträge und Markt (Schritt V1) -------------------------------------------

## Schritt V1: Jeder Spieler hat einen gültigen Vertrag (beim Start und nach dem
## ersten Jahr), Vertragsenden sind gestaffelt, jedes Team hat ein Vorstandsprofil,
## neue Spieler haben REP, PRO und Residenz, alte Spielstände (Version 4) bekommen
## die Werte beim Laden. Dazu Info-Ausgaben je Liga (nicht bewertet).
func _print_market_check(after_year: World) -> void:
	var start: World = _new_world(1)
	_check_contracts("Verträge beim Start", start)
	_check_contracts("Verträge nach dem ersten Jahr (Offseason mit Nachrückern und Verlängerung)", after_year)

	var ends: Dictionary = {}
	var unstaggered: PackedStringArray = []
	var boards_ok: bool = true
	for wl: World.WorldLeague in start.leagues:
		for team: Team in wl.teams:
			var team_ends: Dictionary = {}
			for p: Player in team.players:
				ends[p.contract.end_year] = int(ends.get(p.contract.end_year, 0)) + 1
				team_ends[p.contract.end_year] = true
			if team_ends.size() < 2:
				unstaggered.append(team.short)
			boards_ok = boards_ok and MarketRules.board_ids().has(team.board)
	var end_parts: PackedStringArray = []
	var years: Array = ends.keys()
	years.sort()
	for y: Variant in years:
		end_parts.append("%d: %d" % [y, ends[y]])
	print("Markt: Vertragsenden beim Start %s; jedes Team mit mindestens 2 verschiedenen Enden  [%s]" % [
		", ".join(end_parts), "OK" if unstaggered.is_empty() else "ABWEICHUNG: " + ", ".join(unstaggered)])
	print("Markt: jedes Team hat ein gültiges Vorstandsprofil  [%s]" % ("OK" if boards_ok else "ABWEICHUNG"))

	# Neue Spieler (Rookies, Vereinslose) nach dem ersten Jahr
	var missing: int = 0
	var pool: int = 0
	for region: String in after_year.regions():
		for p: Player in after_year.free_agents_in(region):
			pool += 1
			if p.reputation < 0 or p.professionalism < 0 or p.region_years.is_empty():
				missing += 1
	print("Markt: Vereinslose nach dem ersten Jahr haben REP, PRO und Residenz (%d Spieler)  [%s]" % [pool,
		"OK" if missing == 0 else "ABWEICHUNG: %d ohne Werte" % missing])

	_check_old_save_migration(start)
	_print_finance_year(after_year, World.START_YEAR)
	_check_rosters("Kader beim Start", start)
	_check_rosters("Kader nach dem ersten Jahr", after_year)
	print("Verträge-Info %d: %s" % [World.START_YEAR, _contract_info(after_year, World.START_YEAR)])
	print("Transfer-Info %d: %s" % [World.START_YEAR, _transfer_info(after_year, World.START_YEAR)])
	print("Ablöse-Info %d: %s" % [World.START_YEAR, _fee_info(after_year, World.START_YEAR)])
	_check_import_rule("Importregel im Line-up nach dem ersten Jahr", after_year)
	_check_unique_players("Spieler nach dem ersten Jahr", after_year)
	_check_morale(after_year)

	# Info je Liga (nicht bewertet)
	var all_pro: Array[int] = []
	for wl: World.WorldLeague in start.leagues:
		var payrolls: Array[float] = []
		var budgets: Array[float] = []
		var ratios: Array[float] = []
		var rep_sum: float = 0.0
		var players: int = 0
		var team_rep_sum: float = 0.0
		var boards: Dictionary = {}
		for team: Team in wl.teams:
			var payroll: int = 0
			for p: Player in team.players:
				payroll += p.contract.salary
				rep_sum += p.reputation
				players += 1
				all_pro.append(p.professionalism)
			payrolls.append(payroll)
			budgets.append(team.budget)
			ratios.append(float(payroll) / maxi(1, team.budget))
			team_rep_sum += team.reputation
			boards[MarketRules.board_name(team.board)] = int(boards.get(MarketRules.board_name(team.board), 0)) + 1
		var board_parts: PackedStringArray = []
		for name_text: Variant in boards:
			board_parts.append("%s %d" % [name_text, boards[name_text]])
		print("Markt-Info %s: Gehaltssumme %s | Budget %s | Gehalt/Budget %s | Spieler-REP Ø %.1f, Team-REP Ø %.1f | Vorstand %s" % [
			wl.id(), _spread_money(payrolls), _spread_money(budgets), _spread_ratio(ratios),
			rep_sum / maxi(1, players), team_rep_sum / maxi(1, wl.teams.size()), ", ".join(board_parts)])
	var low: int = 0
	var high: int = 0
	var total: float = 0.0
	for v: int in all_pro:
		total += v
		if v < 40:
			low += 1
		elif v >= 80:
			high += 1
	all_pro.sort()
	print("Markt-Info Professionalität (Stammspieler): min %d, Ø %.1f, max %d; unter 40: %d, 40–79: %d, ab 80: %d" % [
		all_pro[0], total / all_pro.size(), all_pro[all_pro.size() - 1], low, all_pro.size() - low - high, high])


func _check_contracts(label: String, world: World) -> void:
	var bad: PackedStringArray = []
	var count: int = 0
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				count += 1
				var c: Contract = p.contract
				if c == null or c.team != team.short or c.end_year < world.year or c.start_year > world.year \
						or c.salary <= 0 or c.buyout <= 0 or p.reputation < 0 or p.professionalism < 0 \
						or p.region_years.is_empty():
					bad.append("%s (%s)" % [p.display_name(), team.short])
	print("Markt: %s: %d Spieler mit gültigem Vertrag, REP, PRO und Residenz  [%s]" % [label, count - bad.size(),
		"OK" if bad.is_empty() else "ABWEICHUNG: " + ", ".join(bad.slice(0, 8))])


## Moral v1 (V9d): (1) Eine Niederlagenserie allein löst keinen Wechselwunsch aus: Nur der
## Erfolg auf dem schlechtesten Wert (auch mit Trait-Faktor), alles andere neutral, zehn
## Updates lang. (2) Stimmung wirkt nicht auf die Zufriedenheit: Team-Moral −1 und Form 25
## für alle ändern nach zwei Updates nichts. (3) Nach dem ersten Jahr haben alle
## Kaderspieler eine Zufriedenheit 0–100. Info: Ø, Anteil mit Wechselwunsch, Gründe.
func _check_morale(after_year: World) -> void:
	var worst: PackedStringArray = []
	for trait_def: TraitDef in TraitRules.all_traits():
		var p := Player.new()
		p.role = "MID"
		p.age = 25
		p.reputation = 95
		p.mechanics = 95.0
		p.laning = 95.0
		p.macro = 95.0
		p.teamwork = 95.0
		p.mental = 95.0
		p.traits = PackedStringArray([trait_def.name])
		p.satisfaction = MoraleRules.param("start", 65)
		var inputs: Dictionary = {"share": 1.0, "starter": true, "pay": 0.9, "success": 0.0, "chemistry": 50.0,
			"native": true, "years": 5, "team_language": true, "english": 100.0}
		for i: int in 10:
			var parts: Dictionary = MoraleRules.target_parts(p, inputs)
			parts["rolle"] = 0.0
			MoraleRules.step(p, parts)
		if not p.transfer_wish.is_empty():
			worst.append(trait_def.name)
	print("Moral: Niederlagenserie allein (Erfolg am schlechtesten, sonst neutral, 10 Updates, jeder Trait) "
			+ "löst keinen Wechselwunsch aus  [%s]" % ("OK" if worst.is_empty() else "ABWEICHUNG: " + ", ".join(worst)))
	var a: World = WorldSave.from_json(WorldSave.to_json(after_year)).world
	var b: World = WorldSave.from_json(WorldSave.to_json(after_year)).world
	for wl: World.WorldLeague in b.leagues:
		for team: Team in wl.teams:
			team.morale = -1.0
			for p: Player in team.players:
				p.form = 25.0
	for w: World in [a, b]:
		w._update_morale()
		w._update_morale()
	var same: bool = true
	var values: Array[float] = []
	var wishes: int = 0
	var reasons: Dictionary = {}
	for i: int in a.leagues.size():
		for j: int in a.leagues[i].teams.size():
			var ta: Team = a.leagues[i].teams[j]
			var tb: Team = b.leagues[i].teams[j]
			for k: int in ta.players.size():
				same = same and is_equal_approx(ta.players[k].satisfaction, tb.players[k].satisfaction) \
						and ta.players[k].transfer_wish == tb.players[k].transfer_wish
	var missing: int = 0
	for wl: World.WorldLeague in after_year.leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				if p.satisfaction < 0.0 or p.satisfaction > 100.0:
					missing += 1
					continue
				values.append(p.satisfaction)
				if not p.transfer_wish.is_empty():
					wishes += 1
					reasons[p.transfer_wish] = int(reasons.get(p.transfer_wish, 0)) + 1
	print("Moral: Stimmung (Team-Moral −1, Form 25) ändert Zufriedenheit und Wechselwunsch nicht  [%s]" % (
			"OK" if same else "ABWEICHUNG"))
	var mean: float = 0.0
	for v: float in values:
		mean += v
	mean /= maxf(1.0, values.size())
	print("Moral: Kaderspieler nach dem ersten Jahr mit Zufriedenheit 0–100 (%d)  [%s]" % [values.size(),
			"OK" if missing == 0 else "ABWEICHUNG: %d ohne Wert" % missing])
	print("Moral-Info %d: Zufriedenheit Ø %.1f, Wechselwunsch %d (%.1f %%), Gründe %s" % [World.START_YEAR, mean, wishes,
			100.0 * wishes / maxf(1.0, values.size()), str(reasons)])


## Spielstand Version 4 (ohne Markt-Werte) laden: Die Werte müssen erzeugt werden.
func _check_old_save_migration(world: World) -> void:
	var data: Variant = JSON.parse_string(WorldSave.to_json(world))
	data["version"] = 4
	_strip_market_fields(data["world"])
	var loaded: WorldSave.LoadResult = WorldSave.from_json(JSON.stringify(data))
	var ok: bool = loaded.ok()
	if ok:
		for wl: World.WorldLeague in loaded.world.leagues:
			for team: Team in wl.teams:
				ok = ok and team.budget > 0 and not team.board.is_empty()
				for p: Player in team.players:
					ok = ok and p.contract != null and p.reputation >= 0 and p.professionalism >= 0
	print("Markt: Spielstand Version 4 ohne Markt-Werte laden erzeugt Verträge, REP, PRO, Budget und Vorstand  [%s]" % (
		"OK" if ok else "ABWEICHUNG " + loaded.error))


static func _strip_market_fields(v: Variant) -> void:
	if v is Dictionary:
		for key: String in ["contract", "reputation", "professionalism", "region_years", "budget", "board",
				"start_budget", "sponsor_basis", "import_max"]:
			(v as Dictionary).erase(key)
		for key: Variant in v:
			_strip_market_fields(v[key])
	elif v is Array:
		for item: Variant in v:
			_strip_market_fields(item)


static func _spread_money(values: Array[float]) -> String:
	var lo: float = values.min()
	var hi: float = values.max()
	var sum: float = 0.0
	for v: float in values:
		sum += v
	return "%s / %s / %s" % [SeasonFormat.money(int(lo)), SeasonFormat.money(int(sum / values.size())),
		SeasonFormat.money(int(hi))]


static func _spread_ratio(values: Array[float]) -> String:
	var sum: float = 0.0
	for v: float in values:
		sum += v
	return "%.2f / %.2f / %.2f" % [values.min(), sum / values.size(), values.max()]


## Bilanz eines Jahres je Liga als Info (nicht bewertet): Einnahmen (Sponsoren +
## Preisgeld), Ausgaben (Gehälter + Staff), Budget nach der Buchung, Zuschüsse.
func _print_finance_year(world: World, for_year: int) -> void:
	var rec: World.YearRecord = world.get_year_record(for_year)
	if rec == null or rec.finances.is_empty():
		print("Finanzen %d: keine Bilanz gefunden  [ABWEICHUNG]" % for_year)
		return
	for wl: World.WorldLeague in world.leagues:
		var income: Array[float] = []
		var costs: Array[float] = []
		var budgets: Array[float] = []
		var subsidies: int = 0
		var withdrawals: int = 0
		for team: Team in wl.teams:
			var f: Dictionary = rec.finances.get(team.short, {})
			if f.is_empty():
				continue
			if int(f.get("entnahme", 0)) > 0:
				withdrawals += 1
			income.append(int(f["sponsoren"]) + int(f["preisgeld"]))
			costs.append(int(f["gehaelter"]) + int(f["staff"]))
			budgets.append(int(f["nachher"]))
			if int(f["zuschuss"]) > 0:
				subsidies += 1
		if budgets.is_empty():
			continue
		print("Finanzen-Info %d %s: Einnahmen %s | Ausgaben %s | Budget danach %s | Teams mit Zuschuss %d, mit Entnahme %d" % [
			for_year, wl.id(), _spread_money(income), _spread_money(costs), _spread_money(budgets), subsidies, withdrawals])


## Je Liga: Budget-Schnitt, Spieler-REP-Schnitt, Team-REP-Schnitt.
func _league_money(world: World) -> Dictionary:
	var result: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		var budget: float = 0.0
		var team_rep: float = 0.0
		var player_rep: float = 0.0
		var salary: float = 0.0
		var players: int = 0
		for team: Team in wl.teams:
			budget += team.budget
			team_rep += team.reputation
			for p: Player in team.players:
				player_rep += p.reputation
				salary += p.contract.salary if p.contract != null else 0
				players += 1
		var n: int = maxi(1, wl.teams.size())
		result[wl.id()] = {"budget": budget / n, "team_rep": team_rep / n, "player_rep": player_rep / maxi(1, players),
			"salary": salary / maxi(1, players)}
	return result


## Ergebnis einer Sollwert-Prüfung. Leerer Sollwert: neu, aus diesem Lauf übernehmen.
static func _verdict(got: String, want: String) -> String:
	if want.is_empty():
		return "NEUER SOLLWERT, aus diesem Lauf übernehmen"
	return "OK" if got == want else "ABWEICHUNG, erwartet: " + want


# --- Kader (Schritt V3) -------------------------------------------------------

## Jedes Team hat 6 bis 8 Spieler, je Rolle einen Starter aus dem eigenen Kader, und
## jeder Spieler gehört zum Team (team_short).
func _check_rosters(label: String, world: World) -> void:
	var minimum: int = int(MarketRules.param("kader_min", 6))
	var maximum: int = int(MarketRules.param("kader_max", 8))
	var bad: PackedStringArray = []
	var sizes: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			var n: int = team.players.size()
			sizes[n] = int(sizes.get(n, 0)) + 1
			var ok: bool = n >= minimum and n <= maximum
			for role: String in RiftSim.ROLES:
				var starter: Player = team.get_player(role)
				ok = ok and starter != null and starter.role == role and team.players.has(starter)
			for p: Player in team.players:
				ok = ok and p.team_short == team.short
			if not ok:
				bad.append("%s (%d)" % [team.short, n])
	var size_parts: PackedStringArray = []
	var keys: Array = sizes.keys()
	keys.sort()
	for k: Variant in keys:
		size_parts.append("%d Spieler: %d Teams" % [k, sizes[k]])
	print("Kader: %s: %s; alle mit %d–%d Spielern und je Rolle einem Starter  [%s]" % [label, ", ".join(size_parts),
		minimum, maximum, "OK" if bad.is_empty() else "ABWEICHUNG: " + ", ".join(bad)])


## Info: Wie oft spielen Ersatzspieler? Aus den Saisons und Turnieren des laufenden
## Jahres: je Team die fünf Spieler mit den meisten Spielen gelten als Stammspieler,
## die Spiele aller anderen sind Ersatz-Einsätze.
func _bench_usage(world: World) -> String:
	var bench_games: int = 0
	var all_games: int = 0
	var teams_with_bench: Dictionary = {}
	var top: int = 0
	var top_name: String = ""
	var seasons: Array[Season] = []
	for wl: World.WorldLeague in world.leagues:
		for r: World.SplitRecord in wl.records:
			if r.year == world.year and r.season != null:
				seasons.append(r.season)
	for t: Tournament in world.tournaments:
		if t.year == world.year:
			seasons.append(t.engine)
	for s: Season in seasons:
		for st: SeasonTeam in s.teams:
			var by_games: Array = RiftSim.stable_sort(st.players, func(x: SeasonPlayer, y: SeasonPlayer) -> bool:
				return x.games > y.games)
			for i: int in by_games.size():
				var sp: SeasonPlayer = by_games[i]
				all_games += sp.games
				if i >= 5 and sp.games > 0:
					bench_games += sp.games
					teams_with_bench[st.short()] = true
					if sp.games > top:
						top = sp.games
						top_name = "%s (%s)" % [sp.player.display_name(), st.short()]
	return "Ersatz-Einsätze %d von %d Spieler-Spielen (%.1f %%), %d Teams mit Ersatz-Einsatz, meiste Ersatz-Spiele in einem Wettbewerb: %s" % [
		bench_games, all_games, 100.0 * bench_games / maxi(1, all_games), teams_with_bench.size(),
		("%d, %s" % [top, top_name]) if top > 0 else "keine"]


## Vertragsende eines Jahres (Schritt V4) als Info: auslaufende Verträge,
## Verlängerungen, kein Angebot (Team), durch Vereinslose ersetzt (davon Starter, davon
## mit schwacher Saison), abgelehnt (Spieler), neu vereinslos und die Nachrücker (aus
## dem eigenen Kader bzw. verpflichtet).
func _contract_info(world: World, for_year: int) -> String:
	var rec: World.YearRecord = world.get_year_record(for_year)
	if rec == null or rec.contracts.is_empty():
		return "keine Vertragsdaten"
	var from_squad: int = 0
	var signed: int = 0
	for e: Dictionary in rec.promoted:
		if str(e.get("aus", "")) == "Kader":
			from_squad += 1
		else:
			signed += 1
	var released: Array = rec.contracts.get("frei", [])
	return "auslaufend %d, verlängert %d, kein Angebot (Team) %d, abgegeben für einen besseren Vereinslosen %d (davon Starter %d, davon Starter mit schwacher Saison %d), abgelehnt (Spieler) %d, neu vereinslos %d; Nachrücker aus dem Kader %d, verpflichtet (Runden und Notfall) %d; Rücktritte %d" % [
		int(rec.contracts.get("auslaufend", 0)), int(rec.contracts.get("verlaengert", 0)),
		int(rec.contracts.get("kein_angebot", 0)), int(rec.contracts.get("ersetzt", 0)),
		int(rec.contracts.get("starter_ersetzt", 0)), int(rec.contracts.get("starter_schwach", 0)),
		int(rec.contracts.get("abgelehnt", 0)), released.size(), from_squad, signed, rec.retired.size()]


## Transferfenster eines Jahres (Schritt V5) als Info: Angebote je verpflichtetem
## Spieler, Bieterwettbewerbe, Gehalt zur Forderung, Upgrades, Importe, Talente,
## gewartet, Notfall, Starterwechsel je Team, Pool am Ende und wie viele davon schon
## vor der Offseason vereinslos waren, Teams über dem Gehaltsrahmen.
func _transfer_info(world: World, for_year: int) -> String:
	var rec: World.YearRecord = world.get_year_record(for_year)
	if rec == null or not rec.transfers.has("geschlossen"):
		return "keine Transferdaten"
	var t: Dictionary = rec.transfers
	var signed: int = int(t.get("verpflichtet", 0))
	var teams: int = 0
	for wl: World.WorldLeague in world.leagues:
		teams += wl.teams.size()
	return "Angebote %d, verpflichtet %d (Ø %.2f Angebote je Verpflichtung), Bieterwettbewerbe %d, Gehalt/Forderung %.2f, Upgrades %d, Star-Angebote über den Rahmen %d (verdrängte Starter verkauft %d, aufgelöst %d), Importe %d, Talente %d, gewartet %d, Notfall %d; Starterwechsel %d (Ø %.2f je Team); Pool am Ende %d (davon schon vorher vereinslos %d); Teams über dem Gehaltsrahmen %d" % [
		int(t.get("angebote", 0)), signed, float(t.get("angebote_verpflichtete", 0)) / maxi(1, signed),
		int(t.get("bieterwettbewerbe", 0)),
		float(t.get("gehalt_summe", 0)) / maxf(1.0, float(t.get("forderung_summe", 0))),
		int(t.get("upgrades", 0)), int(t.get("stars", 0)), int(t.get("verkauft", 0)), int(t.get("aufgeloest", 0)), int(t.get("importe", 0)), int(t.get("talente", 0)), int(t.get("gewartet", 0)),
		int(t.get("notfall", 0)), int(t.get("starterwechsel", 0)), float(t.get("starterwechsel", 0)) / maxi(1, teams),
		int(t.get("pool_ende", 0)), int(t.get("pool_vorjahr", 0)), int(t.get("ueber_rahmen", 0))]


## Keine doppelte Verpflichtung: Jeder Spieler steht genau einmal in einem Kader oder
## im Pool, Kaderspieler haben einen gültigen Vertrag ihres Teams, Vereinslose keinen.
func _check_unique_players(label: String, world: World) -> void:
	var seen: Dictionary = {}
	var bad: PackedStringArray = []
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				if seen.has(p):
					bad.append(p.display_name())
				seen[p] = true
				if p.contract == null or p.contract.team != team.short or p.contract.end_year <= world.year - 1:
					bad.append("%s (Vertrag)" % p.display_name())
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			if seen.has(p):
				bad.append(p.display_name())
			seen[p] = true
			if p.contract != null or not p.team_short.is_empty():
				bad.append("%s (vereinslos mit Team/Vertrag)" % p.display_name())
	print("Transfers: %s: jeder Spieler genau einmal, Verträge passend (%d Spieler)  [%s]" % [label, seen.size(),
		"OK" if bad.is_empty() else "ABWEICHUNG: " + ", ".join(bad.slice(0, 10))])


## Verpflichtungen eines Jahres als Matrix „von Region -> nach Region“ (Pool, aus dem
## der Spieler kam -> Region des Teams) mit Anzahl und Ø OVR beim Wechsel. Zuerst die
## Wechsel zwischen Regionen, dann je Region die Verpflichtungen aus dem eigenen Pool.
func _move_matrix(world: World, for_year: int) -> String:
	var rec: World.YearRecord = world.get_year_record(for_year)
	if rec == null:
		return "keine Daten"
	var cross: PackedStringArray = []
	var own: PackedStringArray = []
	for key: Variant in rec.transfers:
		var k: String = str(key)
		if not k.begins_with("wechsel|"):
			continue
		var parts: PackedStringArray = k.split("|")
		var n: int = int(rec.transfers[k])
		var ovr: float = float(rec.transfers.get("wechsel_ovr10|%s|%s" % [parts[1], parts[2]], 0)) / 10.0 / maxi(1, n)
		if parts[1] == parts[2]:
			own.append("%s %d (Ø %.1f)" % [parts[1], n, ovr])
		else:
			cross.append("%s -> %s %d (Ø %.1f)" % [parts[1], parts[2], n, ovr])
	cross.sort()
	own.sort()
	return "zwischen Regionen: %s | aus dem eigenen Pool: %s" % [
		", ".join(cross) if not cross.is_empty() else "keine", ", ".join(own) if not own.is_empty() else "keine"]


## Ø OVR der Rookies des Jahres (beim Erzeugen) und des Vereinslosen-Pools (jetzt) je Region,
## dazu der beste Vereinslose mit Jahren ohne Vertrag (bis zur nächsten Offseason) und
## seiner Forderung zu Beginn des nächsten Fensters (mit und ohne Abschlag).
func _talent_info(world: World, for_year: int) -> String:
	var rec: World.YearRecord = world.get_year_record(for_year)
	var parts: PackedStringArray = []
	for region: String in world.regions():
		var n: int = int(rec.transfers.get("rookie_n|" + region, 0)) if rec != null else 0
		var rookie_ovr: float = float(rec.transfers.get("rookie_ovr10|" + region, 0)) / 10.0 / maxi(1, n) if rec != null else 0.0
		var pool: Array[Player] = world.free_agents_in(region)
		var pool_ovr: float = 0.0
		var best: Player = null
		for p: Player in pool:
			pool_ovr += p.overall()
			if best == null or p.overall() > best.overall():
				best = p
		var best_text: String = "-"
		if best != null:
			var years: int = world.year - best.free_since if best.free_since > 0 else 0
			best_text = "%s %.1f, %d J., %d Jahre ohne Vertrag, Forderung %s (ohne Abschlag %s)" % [
				best.display_name(), best.overall(), best.age, years,
				SeasonFormat.money(roundi(MarketRules.demand_with_reputation(best, 0.5, world._fa_factor(best, 1)))),
				SeasonFormat.money(roundi(MarketRules.demand_with_reputation(best, 0.5)))]
		parts.append("%s Rookies %d (Ø %.1f), Pool %d (Ø %.1f), bester Vereinsloser: %s" % [region, n, rookie_ovr,
			pool.size(), pool_ovr / maxi(1, pool.size()), best_text])
	return " | ".join(parts)


## Importe im Kader je Liga: Spieler ohne Muttersprache der Region (Ausländer) und
## Nicht-Residenten (zählen gegen import_max), jeweils Anzahl/Kader und Ø OVR.
func _import_share(world: World) -> String:
	var parts: PackedStringArray = []
	for wl: World.WorldLeague in world.leagues:
		var region: String = wl.league.region
		var total: int = 0
		var foreign: int = 0
		var foreign_ovr: float = 0.0
		var non_res: int = 0
		var foreign_starters: int = 0
		for team: Team in wl.teams:
			for p: Player in team.players:
				total += 1
				if not World._is_native(p, region):
					foreign += 1
					foreign_ovr += p.overall()
					if team.is_starter(p):
						foreign_starters += 1
				if not World._counts_as_resident(p, region):
					non_res += 1
		parts.append("%s Ausländer %d/%d (%.0f %%, Ø OVR %.1f, davon Starter %d), Nicht-Residenten %d" % [wl.id(), foreign,
			total, 100.0 * foreign / maxi(1, total), foreign_ovr / maxi(1, foreign), foreign_starters, non_res])
	return "Importe im Kader nach 10 Jahren: " + " | ".join(parts)


## Wechsel zwischen Teams eines Jahres (Schritt V6) als Info: Wechsel mit Ablöse
## (Anzahl, Summe, Ø Ablöse im Verhältnis zum Buyout), Buyout-Zahlungen, abgelehnte
## Angebote unter dem Buyout, Spieler, die trotz Angebot blieben, Einnahmen aus
## Verkäufen je Liga, kleine Fenster (Wechsel, wechselwillige Spieler) und
## wechselwillige Spieler im Hauptfenster.
func _fee_info(world: World, for_year: int) -> String:
	var rec: World.YearRecord = world.get_year_record(for_year)
	if rec == null:
		return "keine Daten"
	var t: Dictionary = rec.transfers
	var n: int = int(t.get("ablose_n", 0))
	var income: PackedStringArray = []
	for wl: World.WorldLeague in world.leagues:
		income.append("%s %s" % [wl.id(), SeasonFormat.money(int(t.get("verkauf_ein|" + wl.id(), 0)))])
	return "Wechsel mit Ablöse %d, Summe %s, Ablöse/Buyout Ø %.2f, Buyout bezahlt %d, unter Buyout abgelehnt %d, trotz Angebot geblieben %d | Einnahmen aus Verkäufen: %s | kleines Fenster Season Opener: Wechsel %d, wechselwillig %d; Mid-Year Masters: Wechsel %d, wechselwillig %d | wechselwillig im Hauptfenster %d" % [
		n, SeasonFormat.money(int(t.get("ablose_summe", 0))),
		float(t.get("ablose_summe", 0)) / maxf(1.0, float(t.get("ablose_buyout", 0))),
		int(t.get("buyout_zahlungen", 0)), int(t.get("verkauf_abgelehnt", 0)), int(t.get("geblieben", 0)),
		", ".join(income), int(t.get("fenster_wechsel|opener", 0)), int(t.get("wechselwillig|opener", 0)),
		int(t.get("fenster_wechsel|mym", 0)), int(t.get("wechselwillig|mym", 0)), int(t.get("wechselwillig", 0))]


## Importregel im Line-up: Kein Team hat mehr Nicht-Residenten in der Aufstellung als
## import_max seiner Liga, außer es hat für keinen davon einen residenten Ersatz.
func _check_import_rule(label: String, world: World) -> void:
	var bad: PackedStringArray = []
	var total: int = 0
	for wl: World.WorldLeague in world.leagues:
		var region: String = wl.league.region
		for team: Team in wl.teams:
			var imports: Array[Player] = []
			for s: Player in team.starters():
				if not MarketRules.counts_as_resident(s, region):
					imports.append(s)
			total += imports.size()
			if imports.size() <= wl.league.import_max:
				continue
			for s: Player in imports:
				for q: Player in team.players:
					if q.role == s.role and q != s and MarketRules.counts_as_resident(q, region):
						bad.append("%s (%d Importe)" % [team.short, imports.size()])
						break
	print("Transfers: %s: höchstens import_max Nicht-Residenten je Aufstellung (%d Importe als Starter)  [%s]" % [
		label, total, "OK" if bad.is_empty() else "ABWEICHUNG: " + ", ".join(bad)])


## Wertverlust der Vereinslosen in der Offseason eines Jahres (Alterung mit weniger
## Reife plus Verlust ohne Team), Ø OVR-Veränderung je Jahre ohne Vertrag (0, 1, 2,
## 3 und mehr), im Vergleich zur Ø Veränderung der Teamspieler durch die Alterung.
func _free_agent_aging_info(world: World, for_year: int) -> String:
	var rec: World.YearRecord = world.get_year_record(for_year)
	if rec == null:
		return "keine Daten"
	var t: Dictionary = rec.transfers
	var parts: PackedStringArray = []
	for group: String in ["0", "1", "2", "3"]:
		var n: int = int(t.get("alterung_frei_n|" + group, 0))
		if n == 0:
			continue
		parts.append("%s Jahre ohne Vertrag: %d Spieler, Ø OVR %+.2f" % [group + ("+" if group == "3" else ""), n,
			float(t.get("alterung_frei_ovr10|" + group, 0)) / 10.0 / n])
	var team_n: int = int(t.get("alterung_team_n", 0))
	return "%s | Teamspieler: %d, Ø OVR %+.2f" % [" | ".join(parts) if not parts.is_empty() else "keine Vereinslosen",
		team_n, float(t.get("alterung_team_ovr10", 0)) / 10.0 / maxi(1, team_n)]


## Stars und Pokern eines Jahres (V6b) als Info: Pokern-Fälle (Wunsch-Star bekommen,
## eigenen Spieler zurückgeholt, beide verloren), Verpflichtungen und Verlängerungen mit
## Ambitions-Rabatt, Vereinslose ab OVR 88 und 90 am Ende der Offseason, bester
## Vereinsloser und Stammspieler-Wechsel je Team (Anzahl Teams mit 0, 1, 2, 3+ Wechseln).
func _star_info(world: World, for_year: int) -> String:
	var rec: World.YearRecord = world.get_year_record(for_year)
	if rec == null:
		return "keine Daten"
	var t: Dictionary = rec.transfers
	var best: Array = t.get("bester_vereinsloser", [])
	var dist: PackedStringArray = []
	for k: int in 4:
		dist.append("%s: %d" % [str(k) + ("+" if k == 3 else ""), int(t.get("starterwechsel_teams|%d" % k, 0))])
	var stars: int = int(t.get("pokern_stars", 0))
	return "Pokern %d (Star bekommen %d, eigenen zurückgeholt %d, verloren %d; Pokern je Star max %d, Ø %.1f Teams bei %d Stars) | Ambitions-Rabatt: Verpflichtungen %d, Verlängerungen %d | Vereinslose OVR 88+: %d, 90+: %d | bester Vereinsloser: %s | Starterwechsel je Team (Teams mit 0/1/2/3+): %s" % [
		int(rec.contracts.get("pokern", 0)), int(t.get("pokern_erfolg", 0)), int(t.get("pokern_zurueck", 0)),
		int(t.get("pokern_verloren", 0)), int(t.get("pokern_je_star_max", 0)),
		float(rec.contracts.get("pokern", 0)) / maxi(1, stars), stars, int(t.get("ambitions_rabatt", 0)), int(t.get("ambitions_rabatt_verlaengert", 0)),
		int(t.get("frei_88", 0)), int(t.get("frei_90", 0)), str(best[0]) if not best.is_empty() else "-", ", ".join(dist)]


## Stammspieler nach Alter (Stand nach der Offseason): Anzahl und Ø OVR ab 30 und unter
## 30, Ø Alter aller Stammspieler; dazu Ø OVR der Vereinslosen unter 22 (Nachwuchs).
func _age_info(world: World) -> String:
	var old_n: int = 0
	var old_ovr: float = 0.0
	var young_n: int = 0
	var young_ovr: float = 0.0
	var age_sum: int = 0
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for s: Player in team.starters():
				age_sum += s.age
				if s.age >= 30:
					old_n += 1
					old_ovr += s.overall()
				else:
					young_n += 1
					young_ovr += s.overall()
	var pool_n: int = 0
	var pool_ovr: float = 0.0
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			if p.age < 22:
				pool_n += 1
				pool_ovr += p.overall()
	return "Stammspieler ab 30: %d (Ø OVR %.1f), unter 30: %d (Ø OVR %.1f), Ø Alter %.1f | Vereinslose unter 22: %d (Ø OVR %.1f)" % [
		old_n, old_ovr / maxi(1, old_n), young_n, young_ovr / maxi(1, young_n),
		float(age_sum) / maxi(1, old_n + young_n), pool_n, pool_ovr / maxi(1, pool_n)]


## Jahrgänge, deren Rookies die Nachwuchs-Info über die Jahre verfolgt.
const YOUTH_COHORTS: Array[int] = [2027, 2029, 2031]
## Je Gamertag eines verfolgten Rookies: [Jahresenden im Team, Jahresenden vereinslos].
var _youth_years: Dictionary = {}


## Nachwuchs (Info): die Rookies dieses Jahres (Anzahl, Ø OVR beim Eintritt, Ø
## Potential) und die verfolgten Jahrgänge YOUTH_COHORTS, sobald sie mindestens eine
## Saison gespielt haben: noch aktiv, Ø OVR, Ø Potential, wie viele in Teams und wie
## viele Stammspieler sind, bester Spieler des Jahrgangs. Gezählt wird nach dem
## Jahresende (Jahre = Saisons seit der Offseason des Jahrgangs).
func _youth_info(world: World, for_year: int) -> String:
	var where: Dictionary = {}  # Gamertag -> [Player, Team oder null]
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			for p: Player in team.players:
				where[p.display_name()] = [p, team]
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			where[p.display_name()] = [p, null]
	var parts: PackedStringArray = []
	var rec: World.YearRecord = world.get_year_record(for_year)
	if rec != null:
		parts.append("Rookies %d: %s" % [for_year, _cohort_text(rec.rookies, where, false)])
	for cohort: int in YOUTH_COHORTS:
		var years: int = for_year - cohort
		var crec: World.YearRecord = world.get_year_record(cohort)
		if years < 0 or crec == null:
			continue
		# Jahresende zählen: im Team oder vereinslos (gilt für die kommende Saison)
		for name_text: String in crec.rookies:
			if where.has(name_text):
				var counts: Array = _youth_years.get(name_text, [0, 0])
				counts[0 if where[name_text][1] != null else 1] += 1
				_youth_years[name_text] = counts
		if years < 1:
			continue
		var entry_n: int = 0
		var entry_sum: float = 0.0
		for key: Variant in crec.transfers:
			if str(key).begins_with("rookie_n|"):
				entry_n += int(crec.transfers[key])
			elif str(key).begins_with("rookie_ovr10|"):
				entry_sum += float(crec.transfers[key]) / 10.0
		parts.append("Jahrgang %d nach %d %s (Eintritt %d, Ø OVR %.1f): %s" % [cohort, years,
			"Jahr" if years == 1 else "Jahren", entry_n, entry_sum / maxi(1, entry_n),
			_cohort_text(crec.rookies, where, true)])
	return " | ".join(parts)


func _cohort_text(names: Array[String], where: Dictionary, detail: bool) -> String:
	var n: int = 0
	var ovr: float = 0.0
	var pot: float = 0.0
	var in_team: int = 0
	var starters: int = 0
	var best: Player = null
	var best_team: String = "vereinslos"
	for name_text: String in names:
		if not where.has(name_text):
			continue
		var p: Player = where[name_text][0]
		var team: Team = where[name_text][1]
		n += 1
		ovr += p.overall()
		pot += p.potential
		if team != null:
			in_team += 1
			if team.is_starter(p):
				starters += 1
		if best == null or p.overall() > best.overall():
			best = p
			best_team = team.short if team != null else "vereinslos"
	if n == 0:
		return "keine aktiven Spieler"
	var text: String = "%d aktiv, Ø OVR %.1f, Ø Potential %.1f" % [n, ovr / n, pot / n]
	if detail:
		text += ", in Teams %d, Stammspieler %d, bester %s %.1f (Pot %d, %s)" % [in_team, starters,
			best.display_name(), best.overall(), best.potential, best_team]
		# Getrennt: durchgehend im Team (jedes Jahresende) vs. mit Jahren ohne Team
		var groups: Array = [[0, 0.0, 0.0], [0, 0.0, 0.0]]  # [Anzahl, Summe OVR, Summe Potential]
		var team_years: int = 0
		var free_years: int = 0
		for name_text: String in names:
			if not where.has(name_text):
				continue
			var p: Player = where[name_text][0]
			var counts: Array = _youth_years.get(name_text, [0, 0])
			team_years += int(counts[0])
			free_years += int(counts[1])
			var g: Array = groups[0 if int(counts[1]) == 0 else 1]
			g[0] += 1
			g[1] += p.overall()
			g[2] += p.potential
		text += "; durchgehend im Team %d (Ø OVR %.1f, Pot %.1f), mit Jahren ohne Team %d (Ø OVR %.1f, Pot %.1f); Anteil Jahre ohne Team %.0f %%" % [
			groups[0][0], groups[0][1] / maxi(1, groups[0][0]), groups[0][2] / maxi(1, groups[0][0]),
			groups[1][0], groups[1][1] / maxi(1, groups[1][0]), groups[1][2] / maxi(1, groups[1][0]),
			100.0 * free_years / maxi(1, team_years + free_years)]
	return text


## Training im laufenden Jahr (vor der Offseason, die Saisons sind noch da): je Liga
## die Trainingswochen der Ligasaisons (3 Splits), dazu im Schnitt je Team die Wochen
## internationaler Turniere; Ø Coach-Faktor (0,6 + 0,8 × Development/100) und für junge
## Spieler (bis 22) die tatsächlich trainierten Wochen und der Ø Form-Faktor
## (1 + (Form − 71)/60) aus dem Wochenverlauf; dazu Reife-Schub und SoloQ der letzten
## Offseason.
func _training_info(world: World) -> String:
	var parts: PackedStringArray = []
	var coach_sum: float = 0.0
	var teams: int = 0
	var young_weeks: int = 0
	var young_n: Dictionary = {}
	var form_sum: float = 0.0
	var form_n: int = 0
	for wl: World.WorldLeague in world.leagues:
		var weeks: int = 0
		for r: World.SplitRecord in wl.records:
			if r.year != world.year or r.season == null:
				continue
			weeks += r.season.weeks.size()
			var center: float = float(r.season._c["formCenter"])
			for t: SeasonTeam in r.season.teams:
				for sp: SeasonPlayer in t.players:
					if sp.player.age > 22:
						continue
					young_n[sp.player.display_name()] = true
					young_weeks += sp.history.size() - 1
					for h: Dictionary in sp.history.slice(1):
						form_sum += 1.0 + (float(h["form"]) - center) / 60.0
						form_n += 1
		var t_weeks: int = 0
		for t: Tournament in world.tournaments:
			if t.year != world.year:
				continue
			for team: Team in t.teams():
				if team.league == wl.id():
					t_weeks += t.weeks_played
		parts.append("%s %d (+ Turniere Ø %.1f)" % [wl.id(), weeks, float(t_weeks) / maxi(1, wl.teams.size())])
		for team: Team in wl.teams:
			var coach: Coach = team.coach if team.coach != null else Coach.fallback()
			coach_sum += 0.6 + 0.8 * coach.development / 100.0
			teams += 1
	var rec: World.YearRecord = world.get_year_record(world.year - 1)
	var growth: String = ""
	if rec != null:
		growth = " | letzte Offseason: Reife-Schub %d Spieler (Ø %+.2f OVR inkl. Alterung), SoloQ %d Vereinslose (Ø %+.2f)" % [
			int(rec.transfers.get("reife_n", 0)), float(rec.transfers.get("reife_ovr10", 0)) / 10.0 / maxi(1, int(rec.transfers.get("reife_n", 0))),
			int(rec.transfers.get("soloq_n", 0)), float(rec.transfers.get("soloq_ovr10", 0)) / 10.0 / maxi(1, int(rec.transfers.get("soloq_n", 0)))]
	return "Trainingswochen Liga je Jahr: %s | Ø Coach-Faktor %.2f | junge Spieler (bis 22) in Ligasaisons: %d, Ø %.1f Trainingswochen, Ø Form-Faktor %.2f%s" % [
		", ".join(parts), coach_sum / maxi(1, teams), young_n.size(), float(young_weeks) / maxi(1, young_n.size()),
		form_sum / maxi(1, form_n), growth]


## Entwicklung junger Spieler (bis 22) im laufenden Jahr, aus allen Liga-Saisons und
## Turnieren: Ø OVR-Gewinn aus dem Training und aus dem Spielbonus, getrennt für junge
## Starter je Liga (mindestens die Hälfte der Spiele des meisteingesetzten Mitspielers)
## und junge Ersatzspieler (höchstens ein Zehntel). Ohne Reife-Schub der Offseason.
## Faire Kennzahl: Entwicklung in Prozent des Abstands zum Potential zu Jahresbeginn
## (Summe der Gewinne / Summe der Abstände), weil das Training am Abstand hängt.
func _development_info(world: World) -> String:
	var seasons: Array[Season] = []
	for wl: World.WorldLeague in world.leagues:
		for r: World.SplitRecord in wl.records:
			if r.year == world.year and r.season != null:
				seasons.append(r.season)
	for t: Tournament in world.tournaments:
		if t.year == world.year and t.engine != null:
			seasons.append(t.engine)
	var per: Dictionary = {}  # Gamertag -> {"train", "game", "games", "team", "age"}
	for s: Season in seasons:
		for t: SeasonTeam in s.teams:
			for sp: SeasonPlayer in t.players:
				var key: String = sp.player.display_name()
				if not per.has(key):
					per[key] = {"train": 0.0, "game": 0.0, "games": 0, "team": t.short(), "age": sp.player.age,
						"gap": maxf(0.0, sp.player.potential - sp.start_ovr)}
				var e: Dictionary = per[key]
				e["train"] = float(e["train"]) + sp.train_gain
				e["game"] = float(e["game"]) + sp.game_gain
				e["games"] = int(e["games"]) + sp.games
	var most: Dictionary = {}  # Team -> meiste Spiele eines Spielers
	for key: Variant in per:
		var e: Dictionary = per[key]
		most[e["team"]] = maxi(int(most.get(e["team"], 0)), int(e["games"]))
	var league_of: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		for team: Team in wl.teams:
			league_of[team.short] = wl.id()
	var sums: Dictionary = {}  # Liga oder "Ersatz" -> [Anzahl, Training, Spiel, Spiele, Abstand]
	for key: Variant in per:
		var e: Dictionary = per[key]
		if int(e["age"]) > 22:
			continue
		var share: float = float(e["games"]) / maxi(1, int(most.get(e["team"], 0)))
		var group: String = ""
		if share >= 0.5:
			group = str(league_of.get(e["team"], "?"))
		elif share <= 0.1:
			group = "Ersatz"
		else:
			continue
		if not sums.has(group):
			sums[group] = [0, 0.0, 0.0, 0, 0.0]
		var g: Array = sums[group]
		g[0] += 1
		g[1] += float(e["train"])
		g[2] += float(e["game"])
		g[3] += int(e["games"])
		g[4] += float(e["gap"])
	var parts: PackedStringArray = []
	for wl: World.WorldLeague in world.leagues:
		if sums.has(wl.id()):
			var g: Array = sums[wl.id()]
			parts.append("%s %d Starter: Training %+.2f, Spielbonus %+.2f (Ø %.0f Spiele)%s" % [wl.id(), g[0],
				g[1] / g[0], g[2] / g[0], float(g[3]) / g[0], _gap_share(g)])
	if sums.has("Ersatz"):
		var g: Array = sums["Ersatz"]
		parts.append("junge Ersatzspieler %d: Training %+.2f, Spielbonus %+.2f%s" % [g[0], g[1] / g[0], g[2] / g[0],
			_gap_share(g)])
	return "junge Spieler (bis 22), Ø OVR je Jahr: " + " | ".join(parts)


## Entwicklung einer Gruppe in Prozent des Abstands zum Potential (g: [Anzahl, Training,
## Spiel, Spiele, Abstand]).
static func _gap_share(g: Array) -> String:
	var gap: float = maxf(0.001, float(g[4]))
	return "; in %% des Abstands (Ø %.1f): Training %.1f %%, Spiel %.1f %%, gesamt %.1f %%" % [
		float(g[4]) / maxi(1, int(g[0])), 100.0 * float(g[1]) / gap, 100.0 * float(g[2]) / gap,
		100.0 * (float(g[1]) + float(g[2])) / gap]


## Saisonform im laufenden Jahr (vor der Offseason): je Split die Verteilung des
## Zuschlags aller Starter am Split-Ende (min/Ø/max in OVR), Peaks und Crashouts (Ligen
## und Turniere), wie oft das Team mit der besten Saisonform am Ende der regulären Saison
## (vor den Playoffs, Season.form_leader) auch Meister wurde, und die Teams mit der höchsten und niedrigsten Moral am Ende von Split 3.
func _season_form_info(world: World) -> String:
	var parts: PackedStringArray = []
	var peaks: int = 0
	var crashes: int = 0
	var best_is_champion: int = 0
	var splits: int = 0
	var last_split: Array = []  # [Moral, Kürzel] am Ende von Split 3
	for split: int in range(1, 4):
		var lo: float = INF
		var hi: float = -INF
		var sum: float = 0.0
		var n: int = 0
		for wl: World.WorldLeague in world.leagues:
			var r: World.SplitRecord = wl.record_for(world.year, split)
			if r == null or r.season == null:
				continue
			var span: float = float(r.season.opt.get("formSpan", 0.0))
			for t: SeasonTeam in r.season.teams:
				peaks += t.peaks
				crashes += t.crashouts
				for p: Player in t.team.starters():
					var bonus: float = Season.season_form_bonus(p, t.team.morale, span)
					lo = minf(lo, bonus)
					hi = maxf(hi, bonus)
					sum += bonus
					n += 1
				if split == 3:
					last_split.append([t.team.morale, t.short()])
			if not r.season.form_leader.is_empty():
				splits += 1
				if r.season.form_leader == r.champion:
					best_is_champion += 1
		if n > 0:
			parts.append("Split %d: min %+.2f, Ø %+.2f, max %+.2f" % [split, lo, sum / n, hi])
	for t: Tournament in world.tournaments:
		if t.year == world.year and t.engine != null:
			for st: SeasonTeam in t.engine.teams:
				peaks += st.peaks
				crashes += st.crashouts
	last_split.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) > float(y[0]))
	var top: PackedStringArray = []
	var bottom: PackedStringArray = []
	for i: int in mini(3, last_split.size()):
		top.append("%s %+.2f" % [last_split[i][1], last_split[i][0]])
		var j: int = last_split.size() - 1 - i
		bottom.append("%s %+.2f" % [last_split[j][1], last_split[j][0]])
	return "Zuschlag je Split (OVR, Starter am Split-Ende): %s | Peaks %d, Crashouts %d | beste Saisonform vor den Playoffs = Meister: %d von %d | Moral Ende Split 3: Peak %s; Crashout %s" % [
		", ".join(parts), peaks, crashes, best_is_champion, splits, ", ".join(top), ", ".join(bottom)]


## Einstellung „Einheitlich“ mit 16 CEL-Teams (20.12.2026): eigene Sollwerte
## UNIFORM_WANT.
func _print_uniform_check() -> void:
	var gs: GameSettings = GameSettings.current().duplicate() as GameSettings
	gs.formate = GameSettings.Formate.EINHEITLICH
	gs.cel_16_teams = true
	var w: World = World.create(Database.get_all_teams(), Database.get_all_league_defs(), gs, 1)
	# Mit Anhalten (GM2): Beim Halt mitten in einer angefangenen Runde der Top-6-Playoffs wird
	# gespeichert und geladen. Die Ergebnisse müssen trotzdem stimmen. Dafür ist „dein Team“ in
	# den Playoffs der KEL Platz 2 (spielt das zweite Halbfinale); mit Autopilot ändert das nichts.
	w.user_team = GM_TEST_TEAM
	w.gm_settings = GmRules.defaults_all_autopilot()
	var bad: PackedStringArray = []
	var reloads: int = 0
	while w.year == World.START_YEAR and not (w.phase_index() == World.PHASES.size() - 1 and w.week_in_phase() > 0):
		var kel: Season = w.get_league("KEL").season
		if w.open_week.is_empty() and kel != null and kel.regular_done() and not kel.done:
			w.user_team = kel.playoff_seeds()[1]
		if w.advance_week(true) or not str(w.open_match()["stufe"]).begins_with("Playoffs"):
			continue
		var open_round: Season.PlayoffRound = w.leagues[int(w.open_week["liga"])].season.open_round
		if open_round == null or open_round.series.is_empty():
			continue
		var before: String = WorldSave.world_json(w)
		var loaded: WorldSave.LoadResult = WorldSave.from_json(WorldSave.to_json(w))
		if not loaded.ok() or WorldSave.world_json(loaded.world) != before:
			bad.append("Speichern/Laden in den Playoffs " + loaded.error)
			break
		w = loaded.world
		reloads += 1
	if reloads == 0:
		bad.append("kein Halt mitten in einer Playoff-Runde")
	for wl: World.WorldLeague in w.leagues:
		var parts: PackedStringArray = []
		for r: World.SplitRecord in wl.records:
			if r.year == World.START_YEAR:
				parts.append("S%d %s" % [r.split, r.champion])
		if ", ".join(parts) != str(UNIFORM_WANT.get(wl.id(), "")):
			bad.append("%s %s" % [wl.id(), ", ".join(parts)])
	var texts: Dictionary = {
		"opener": _opener_text(w.get_tournament(World.START_YEAR, "opener")),
		"mym": _mym_text(w.get_tournament(World.START_YEAR, "mym")),
		"worlds": _worlds_text(w.get_tournament(World.START_YEAR, "worlds")),
	}
	for key: String in texts:
		if texts[key] != UNIFORM_WANT[key]:
			bad.append("%s \"%s\"" % [key, texts[key]])
	print("Einstellung Einheitlich mit 16 CEL-Teams: Meister aller Splits, Season Opener, Mid-Year Masters und World Championship wie Sollwerte, dabei %d-mal beim Halt mitten in einer Playoff-Runde gespeichert und geladen  [%s]" % [
		reloads,
		"OK" if bad.is_empty() else "ABWEICHUNG: " + " | ".join(bad)])


## Originalgetreue Formate (20.12.2026, Schritt A): Je Liga mit Format laufen alle Stufen
## zu Ende, der Meister ist Sieger der letzten Stufe und Platz 1 der Platzierung, alle
## Serien haben das Bo aus dem Format, die Teams der Stufen stimmen (Tabellenplätze, Top 6
## nach Swiss), KEL Runden 3–4 übernehmen die Bilanz aus Runden 1–2.
static func _sum_ints(a: Array) -> int:
	var total: int = 0
	for v: Variant in a:
		total += int(v)
	return total


func _format_check(w: World) -> String:
	var lines: PackedStringArray = []
	var bad: PackedStringArray = []
	for wl: World.WorldLeague in w.leagues:
		for r: World.SplitRecord in wl.records:
			if r.year != World.START_YEAR or not r.format.has("stages"):
				continue
			var s: Season = r.season
			var where: String = "%s S%d" % [wl.id(), r.split]
			if s.bracket == null or not s.bracket.done or s.champion() != r.champion \
					or r.final_ranking.is_empty() or r.final_ranking[0] != r.champion \
					or r.final_ranking.size() != s.teams.size():
				bad.append(where + " Ergebnis")
				continue
			var configs: Array = r.format["stages"]
			if s.bracket.stages.size() != configs.size():
				bad.append(where + " Stufen")
				continue
			var series: int = 0
			for i: int in configs.size():
				var c: Dictionary = configs[i]
				var st: TournamentStage = s.bracket.stages[i]
				var want_seeds: int = 0
				if (c.get("from_table", {}) as Dictionary).has("places"):
					var pl: Array = c["from_table"]["places"]
					want_seeds += int(pl[1]) - int(pl[0]) + 1
				elif (c.get("from_table", {}) as Dictionary).has("group_places"):
					var gp: Array = c["from_table"]["group_places"]
					want_seeds += (int(gp[1]) - int(gp[0]) + 1) * 2
				elif (c.get("from_table", {}) as Dictionary).has("places_list"):
					for pl: Array in c["from_table"]["places_list"]:
						want_seeds += int(pl[1]) - int(pl[0]) + 1
				elif bool((c.get("from_table", {}) as Dictionary).get("all", false)):
					want_seeds += s.teams.size()
				if c.has("from_points"):
					want_seeds = int(c["from_points"])
				if c.has("take"):
					want_seeds += int(c["take"])
				if i > 0 and not c.has("take") and not c.has("from_points") and str((configs[i - 1] as Dictionary).get("type", "")) == "double_elim":
					want_seeds += int((configs[i - 1] as Dictionary).get("advance", 1))
				if st.seeds.size() != want_seeds:
					bad.append("%s %s: %d Teams statt %d" % [where, st.name, st.seeds.size(), want_seeds])
				for m: TournamentMatch in st.all_matches():
					if m.series == null:
						continue
					series += 1
					var bo: int = int(c.get("best_of", 1))
					if m.bracket != "final" and c.has("best_of_early") and m.round_number <= int(c.get("early_rounds", 0)):
						bo = int(c["best_of_early"])
					if m.series.best_of != bo:
						bad.append("%s %s: %s Bo%d statt Bo%d" % [where, st.name, m.label, m.series.best_of, bo])
			if str((r.format.get("regular", {}) as Dictionary).get("type", "")) == "carry_groups":
				var prev: World.SplitRecord = wl.record_for(World.START_YEAR, r.split - 1)
				for t: SeasonTeam in s.teams:
					var before: int = 0
					for row: Dictionary in prev.table:
						if row["short"] == t.short():
							before = int(row["wins"]) + int(row["losses"])
					if t.wins + t.losses != before + 8:
						bad.append("%s Bilanz %s" % [where, t.short()])
			var regular: Dictionary = r.format.get("regular", {})
			if str(regular.get("type", "")) == "ranked_groups":
				var sizes: Array = regular["sizes"]
				var names: Array = regular["groups"]
				for g: int in names.size():
					var n: int = s.teams.filter(func(t: SeasonTeam) -> bool: return t.group == names[g]).size()
					var want: int = int(sizes[g]) if g < names.size() - 1 else s.teams.size() - _sum_ints(sizes.slice(0, g))
					if n != want:
						bad.append("%s Gruppe %s: %d statt %d" % [where, names[g], n, want])
			# Championship Points: Gesamtstand = voriger Stand + dieser Split (Untergrenze),
			# Qualifikation nach Format (Meister zuerst, "cp" = Punktbester der Übrigen).
			if ChampionshipPoints.has_league(wl.id()):
				var prev_total: Dictionary = {}
				var prev_rec: World.SplitRecord = wl.record_for(World.START_YEAR, r.split - 1)
				if prev_rec != null:
					prev_total = prev_rec.points_total
				var want_total: Dictionary = prev_total.duplicate()
				ChampionshipPoints.add_split(want_total, wl.id(), r.split, r.points)
				if r.points.is_empty() or want_total != r.points_total:
					bad.append(where + " Punkte")
				var rules: Array = r.format.get("qualification", [])
				for k: int in rules.size():
					if r.qualification.size() <= k:
						bad.append(where + " Qualifikation fehlt")
						break
					var q: String = r.qualification[k]
					var rule: String = str(rules[k])
					var ok: bool = true
					if rule == "platz1":
						ok = q == r.champion
					elif rule == "cp":
						for other: String in r.points_total:
							if not r.qualification.slice(0, k).has(other) \
									and int(r.points_total[other]) > int(r.points_total[q]):
								ok = false
					elif rule == "stufe1":
						ok = q == s.bracket.stages[s.bracket.stages.size() - 1].placements()[0]
					if not ok:
						bad.append("%s Qualifikation %s (%s)" % [where, rule, q])
			lines.append("%s %s: %d Serien, Meister %s" % [where, r.format["id"], series, r.champion])
	return "Originalgetreue Formate Seed 1, %d: %s  [%s]" % [World.START_YEAR, "; ".join(lines),
		"OK" if bad.is_empty() and lines.size() == 18 else "ABWEICHUNG: " + " | ".join(bad.slice(0, 5))]
