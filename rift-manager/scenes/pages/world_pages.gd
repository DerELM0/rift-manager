class_name WorldPages
extends RefCounted
## Welt-Seiten und Neuigkeiten (Plan UI4, Teil B): Historie je Jahr, ewige Bestenlisten,
## Hall of Fame (Platzhalter mit Kriterien) und die Neuigkeiten der Woche für das Portal.
## Alles aus der Chronik (YearRecord, SplitRecord, Turniere); nur Anzeige.

const TOURNAMENT_IDS: Array[String] = ["opener", "mym", "worlds"]
## Große Titel wie beim Legendenstatus (World Championship zählt dort doppelt).
const BIG_TITLES: Array[String] = ["liga_titel", "opener", "mym", "worlds"]


# --- Hilfen ---------------------------------------------------------------------------

## "Name (KÜRZEL)" aus den Auszeichnungen -> ["Name", "KÜRZEL"].
static func split_award(text: String) -> Array[String]:
	var open: int = text.rfind(" (")
	if open < 0 or not text.ends_with(")"):
		return [text, ""]
	return [text.substr(0, open), text.substr(open + 2, text.length() - open - 3)]


## Erfolge eines zurückgetretenen Spielers aus der Chronik ("schlüssel=anzahl;…").
static func retired_honors(entry: Dictionary) -> Dictionary:
	var result: Dictionary = {}
	for part: String in str(entry.get("titel", "")).split(";", false):
		var kv: PackedStringArray = part.split("=")
		if kv.size() == 2:
			result[kv[0]] = kv[1].to_int()
	return result


## Große Titel mit Einsatz (Split-Titel, Season Opener, Mid-Year Masters, World Championship; ohne Gewichtung).
static func big_titles(honors: Dictionary) -> int:
	var n: int = 0
	for key: String in BIG_TITLES:
		n += int(honors.get(key, 0))
	return n


## Punkte für den Legendenstatus (World Championship doppelt), wie MarketRules.is_legend.
static func legend_points(honors: Dictionary) -> int:
	return big_titles(honors) + int(honors.get("worlds", 0))


## Alle Erfolge in Worten, auch Titel ohne Einsatz (für Tooltips).
static func honors_full(honors: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in WorldQuery.HONOR_NAMES:
		for suffix: String in ["", WorldQuery.NO_PLAY]:
			var count: int = int(honors.get(key + suffix, 0))
			if count > 0:
				parts.append("%d× %s%s" % [count, WorldQuery.HONOR_NAMES[key], " (ohne Einsatz)" if not suffix.is_empty() else ""])
	return ", ".join(parts) if not parts.is_empty() else "Keine Erfolge."


static func honors_line(honors: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key: String in WorldQuery.HONOR_NAMES:
		var count: int = int(honors.get(key, 0))
		if count > 0:
			parts.append("%d× %s" % [count, WorldQuery.HONOR_NAMES[key]])
	return ", ".join(parts) if not parts.is_empty() else "–"


static func tournament_name(id: String) -> String:
	for phase: Dictionary in World.PHASES:
		if str(phase.get("tournament", "")) == id:
			return str(phase["name"])
	return id


static func record_of_year(world: World, year: int) -> World.YearRecord:
	for r: World.YearRecord in world.year_records:
		if r.year == year:
			return r
	return null


## Alle Jahre mit Daten, neuestes zuerst (das laufende Jahr steht vorn).
static func years_with_data(world: World) -> Array[int]:
	var years: Array[int] = [world.year]
	for i: int in range(world.year_records.size() - 1, -1, -1):
		if not years.has(world.year_records[i].year):
			years.append(world.year_records[i].year)
	return years


## Meister eines Splits: aus dem SplitRecord, sonst aus der Chronik des Jahres.
static func split_champion(world: World, wl: World.WorldLeague, year: int, split: int) -> String:
	var rec: World.SplitRecord = wl.record_for(year, split)
	if rec != null and not rec.champion.is_empty():
		return rec.champion
	var yr: World.YearRecord = record_of_year(world, year)
	if yr != null and yr.champions.has(wl.id()):
		var champs: Array = yr.champions[wl.id()]
		if split - 1 < champs.size():
			return str(champs[split - 1])
	return ""


## Turniersieger eines Jahres: Turnier-Id -> Kürzel ("" = noch offen).
static func tournament_champions(world: World, year: int) -> Dictionary:
	var result: Dictionary = {}
	var yr: World.YearRecord = record_of_year(world, year)
	if yr != null:
		for id: Variant in yr.tournament_winners:
			result[str(id)] = str(yr.tournament_winners[id])
	for t: Tournament in world.tournaments:
		if t.year == year and t.done and not t.champion.is_empty():
			result[t.id] = t.champion
	return result


static func _team_cell(world: World, short: String) -> Control:
	if short.is_empty():
		return UiBuild.label("–", &"MutedLabel")
	var team: Team = WorldQuery.current_team(world, short)
	if team == null:
		return UiBuild.label(short)
	return GameLink.team_badge(team)


static func _player_cell(world: World, name: String, team_short: String = "") -> Control:
	var found: Dictionary = WorldQuery.find_player(world, name)
	var p: Player = found.get("player") as Player
	var box := UiBuild.hbox(6)
	if p != null:
		box.add_child(GameLink.player(p, found.get("team") as Team))
	else:
		var l := UiBuild.label(name)
		l.mouse_filter = Control.MOUSE_FILTER_PASS
		l.tooltip_text = "Nicht mehr aktiv (zurückgetreten)."
		box.add_child(l)
	if not team_short.is_empty():
		box.add_child(UiBuild.label(team_short, &"SmallMutedLabel"))
	return box


# --- Welt › Historie ------------------------------------------------------------------

static func history(parent: Control, world: World) -> void:
	var years: Array[int] = years_with_data(world)
	var bar := UiBuild.hbox(10)
	parent.add_child(bar)
	var pick := OptionButton.new()
	for y: int in years:
		pick.add_item("%d%s" % [y, " (laufend)" if y == world.year else ""])
	# Vorauswahl: das letzte abgeschlossene Jahr, falls im laufenden noch nichts entschieden ist
	var first: int = 0
	if years.size() > 1 and _year_is_empty(world, world.year):
		first = 1
	pick.select(first)
	bar.add_child(pick)
	bar.add_child(UiBuild.label("Meister, Auszeichnungen, Rücktritte und große Transfers eines Jahres.",
			&"MutedLabel"))
	var body := UiBuild.vbox(16)
	parent.add_child(body)
	var rebuild := func(i: int) -> void:
		UiBuild.clear(body)
		_history_year(body, world, years[i])
	pick.item_selected.connect(rebuild)
	rebuild.call(first)


static func _year_is_empty(world: World, year: int) -> bool:
	for wl: World.WorldLeague in world.leagues:
		if not split_champion(world, wl, year, 1).is_empty():
			return false
	return tournament_champions(world, year).is_empty()


static func _history_year(body: VBoxContainer, world: World, year: int) -> void:
	var yr: World.YearRecord = record_of_year(world, year)
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", 16)
	top.add_theme_constant_override("v_separation", 16)
	body.add_child(top)

	# Internationale Turniere
	var intl: VBoxContainer = UiBuild.tile_box(top, "Internationale Turniere", 300)
	var champs: Dictionary = tournament_champions(world, year)
	var tgrid: GridContainer = UiBuild.kv_grid()
	intl.add_child(tgrid)
	for id: String in TOURNAMENT_IDS:
		var k := UiBuild.label(tournament_name(id), &"MutedLabel")
		tgrid.add_child(k)
		tgrid.add_child(_team_cell(world, str(champs.get(id, ""))) if champs.has(id)
				else UiBuild.label("noch offen" if year == world.year else "–", &"MutedLabel"))
		Tooltips.attach_entry(k, id if Lexikon.has(id) else "jahr", "Sieger von %s %d." % [tournament_name(id), year])

	# Meister je Liga
	var leagues_box: VBoxContainer = UiBuild.tile_box(top, "Meister der Ligen", 520)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 6)
	leagues_box.add_child(grid)
	for title: String in ["Liga", "Split 1", "Split 2", "Split 3"]:
		grid.add_child(UiBuild.label(title, &"SmallMutedLabel"))
	for wl: World.WorldLeague in world.leagues:
		var link := LinkButton.new()
		link.text = wl.id()
		link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
		link.focus_mode = Control.FOCUS_NONE
		link.pressed.connect(App.open.bind(App.league_route(wl.id())))
		grid.add_child(link)
		for split: int in range(1, 4):
			grid.add_child(_team_cell(world, split_champion(world, wl, year, split)))

	# Auszeichnungen je Liga und Split
	var awards_box: VBoxContainer = UiBuild.tile_box(body, "Auszeichnungen")
	var rows: Array[Dictionary] = []
	for wl: World.WorldLeague in world.leagues:
		for split: int in range(1, 4):
			var rec: World.SplitRecord = wl.record_for(year, split)
			if rec == null or rec.awards.is_empty():
				continue
			var mvp: Array[String] = split_award(str(rec.awards.get("mvp", "")))
			var rookie: Array[String] = split_award(str(rec.awards.get("rookie", "")))
			var pros: PackedStringArray = []
			for a: Variant in rec.awards.get("all_pro", []):
				pros.append(split_award(str(a))[0])
			rows.append({"league": wl.id(), "split": "Split %d" % split, "_sort_split": split,
				"mvp": "%s (%s)" % mvp if not mvp[0].is_empty() else "–",
				"rookie": "%s (%s)" % rookie if not rookie[0].is_empty() else "–",
				"all_pro": ", ".join(pros) if not pros.is_empty() else "–"})
	if rows.is_empty():
		awards_box.add_child(UiBuild.label("In diesem Jahr ist noch kein Split abgeschlossen.", &"MutedLabel"))
	else:
		var table := SortTable.new()
		var columns: Array[Dictionary] = SortTable.cols([
			["league", "Liga", 70, "left", ""],
			["split", "Split", 70, "left", ""],
			["mvp", "MVP", 200, "left", ""],
			["rookie", "Rookie des Splits", 200, "left", ""],
			["all_pro", "All-Pro (Top bis Support)", 0, "left", ""],
		])
		columns[2]["tip_id"] = "mvp"
		columns[4]["tip_id"] = "all_pro"
		columns[4]["width"] = 520
		table.setup(columns, rows, "league", true)
		awards_box.add_child(table)

	var lower := HFlowContainer.new()
	lower.add_theme_constant_override("h_separation", 16)
	lower.add_theme_constant_override("v_separation", 16)
	body.add_child(lower)

	# Rücktritte bekannter Spieler
	var ret_box: VBoxContainer = UiBuild.tile_box(lower, "Rücktritte bekannter Spieler", 560)
	if yr == null:
		ret_box.add_child(UiBuild.label("Rücktritte kommen in der Offseason (Woche 1 und Woche 6).", &"MutedLabel", true))
	else:
		var known: Array[Dictionary] = []
		for e: Dictionary in yr.retired:
			var honors: Dictionary = retired_honors(e)
			if float(e["ovr"]) >= 75.0 or big_titles(honors) > 0 or int(e.get("rep", -1)) >= 60:
				known.append(e)
		known.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ta: int = legend_points(retired_honors(a))
			var tb: int = legend_points(retired_honors(b))
			return ta > tb if ta != tb else float(a["ovr"]) > float(b["ovr"]))
		ret_box.add_child(UiBuild.label("%d Rücktritte insgesamt, davon %d bekannte Spieler (OVR ab 75, ein großer Titel "
				% [yr.retired.size(), known.size()] + "oder Reputation ab 60).", &"SmallMutedLabel", true))
		for e: Dictionary in known.slice(0, 15):
			var line := UiBuild.hbox(8)
			var name := UiBuild.label(str(e["name"]))
			name.custom_minimum_size.x = 120
			line.add_child(name)
			var badge := RoleBadge.new()
			badge.setup(str(e["role"]))
			line.add_child(badge)
			line.add_child(UiBuild.label("%s · %d J. · OVR %s" % [str(e["team"]) if not str(e["team"]).is_empty()
					else "vereinslos", int(e["age"]), UiFormat.decimal(float(e["ovr"]), 1)], &"MutedLabel"))
			var honors_text: String = honors_line(retired_honors(e))
			if honors_text != "–":
				line.add_child(UiBuild.label(honors_text, &"SmallMutedLabel"))
			line.mouse_filter = Control.MOUSE_FILTER_PASS
			Tooltips.attach(line, {"title": str(e["name"]), "text": "Grund: %s. %s" % [_retire_reason(str(e["grund"])),
					"Erfolge: " + honors_text if honors_text != "–" else "Ohne großen Titel."]})
			ret_box.add_child(line)
		var back: Array[Dictionary] = comebacks_of(yr.transfers)
		if not back.is_empty():
			var head := UiBuild.label("Comebacks %d" % yr.year, &"SectionLabel")
			head.mouse_filter = Control.MOUSE_FILTER_PASS
			Tooltips.attach_entry(head, "comeback")
			ret_box.add_child(head)
			for c: Dictionary in back:
				var line := UiBuild.hbox(8)
				var cell := _player_cell(world, str(c["name"]))
				cell.custom_minimum_size.x = 120
				line.add_child(cell)
				var badge := RoleBadge.new()
				badge.setup(str(c["role"]))
				line.add_child(badge)
				line.add_child(UiBuild.label("%d J. · Rücktritt %d · OVR %s → %s" % [int(c["age"]), int(c["ret_year"]),
						UiFormat.decimal(float(c["ovr_ret"]), 1), UiFormat.decimal(float(c["ovr"]), 1)], &"MutedLabel"))
				ret_box.add_child(line)

	# Große Transfers
	var tr_box: VBoxContainer = UiBuild.tile_box(lower, "Große Transfers", 560)
	var transfers: Dictionary = yr.transfers if yr != null else world.window_stats
	var entries: Array[Dictionary] = TransferLog.entries_of(transfers)
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["fee"]) > int(b["fee"]) if int(a["fee"]) != int(b["fee"]) else float(a["ovr"]) > float(b["ovr"]))
	if entries.is_empty():
		tr_box.add_child(UiBuild.label("Keine Wechsel aufgezeichnet.", &"MutedLabel"))
	for e: Dictionary in entries.slice(0, 10):
		var line := UiBuild.hbox(8)
		var name := _player_cell(world, str(e["name"]))
		name.custom_minimum_size.x = 120
		line.add_child(name)
		line.add_child(UiBuild.label("OVR %s" % UiFormat.decimal(float(e["ovr"]), 1), &"MutedLabel"))
		line.add_child(_team_cell(world, str(e["from"])) if not str(e["from"]).is_empty()
				else UiBuild.label("vereinslos", &"MutedLabel"))
		line.add_child(UiBuild.label("→", &"MutedLabel"))
		line.add_child(_team_cell(world, str(e["to"])))
		line.add_child(UiBuild.label(UiFormat.money_short(int(e["fee"])) if int(e["fee"]) > 0 else "ablösefrei",
				&"SmallMutedLabel"))
		tr_box.add_child(line)


## Comebacks eines Jahres aus den Transfer-Zahlen der Chronik (V8e): {"name", "role",
## "region", "age", "ovr_ret", "ovr", "ret_year", "team"}.
static func comebacks_of(transfers: Dictionary) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for e: Variant in transfers.get("comebacks", []):
		var parts: PackedStringArray = str(e).split("|")
		if parts.size() < 8:
			continue
		result.append({"name": parts[0], "role": parts[1], "region": parts[2], "age": int(parts[3]),
			"ovr_ret": float(parts[4]), "ovr": float(parts[5]), "ret_year": int(parts[6]), "team": parts[7]})
	return result


## Rücktritte und Comebacks eines Spielers aus der Chronik, als Zeilen in Worten.
static func career_events(world: World, tag: String) -> Array[String]:
	var lines: Array[String] = []
	for yr: World.YearRecord in world.year_records:
		for e: Dictionary in yr.retired:
			if str(e["name"]) == tag:
				lines.append("Rücktritt %d (%s, %d Jahre, OVR %s)" % [yr.year, _retire_reason(str(e["grund"])),
						int(e["age"]), UiFormat.decimal(float(e["ovr"]), 1)])
		for c: Dictionary in comebacks_of(yr.transfers):
			if str(c["name"]) == tag:
				lines.append("Comeback %d nach %d Jahr%s Pause (OVR %s → %s)" % [yr.year, yr.year - int(c["ret_year"]),
						"" if yr.year - int(c["ret_year"]) == 1 else "en", UiFormat.decimal(float(c["ovr_ret"]), 1),
						UiFormat.decimal(float(c["ovr"]), 1)])
	return lines


static func _retire_reason(code: String) -> String:
	match code:
		"alter":
			return "Alter"
		"kein_angebot":
			return "kein Vertragsangebot"
		"nur_bank":
			return "nur Angebote als Ersatz"
		"lange_vereinslos":
			return "lange vereinslos"
	return code


# --- Welt › Statistiken: ewige Bestenlisten ---------------------------------------------

static func all_time(parent: Control, world: World) -> void:
	parent.add_child(UiBuild.label("Ewige Bestenlisten aus der Chronik aller gespielten Jahre. Spieler-Titel zählen bis "
			+ "zur letzten gebuchten Saison (Offseason-Woche 1); Ligaspiele und MVPs schließen das laufende Jahr ein.",
			&"MutedLabel", true))
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 16)
	flow.add_theme_constant_override("v_separation", 16)
	parent.add_child(flow)

	# Spieler: Titel (aktive aus honors, Zurückgetretene aus der Chronik)
	var titles: Dictionary = {}
	var info: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		for team: Team in WorldQuery.current_teams(world, wl):
			for p: Player in team.players:
				titles[p.display_name()] = p.honors
				info[p.display_name()] = {"team": team.short, "role": p.role, "active": true}
	for region: String in world.regions():
		for p: Player in world.free_agents_in(region):
			titles[p.display_name()] = p.honors
			info[p.display_name()] = {"team": "", "role": p.role, "active": true}
	for yr: World.YearRecord in world.year_records:
		for e: Dictionary in yr.retired:
			titles[str(e["name"])] = retired_honors(e)
			info[str(e["name"])] = {"team": str(e["team"]), "role": str(e["role"]), "active": false}
	var title_rows: Array[Dictionary] = []
	for name: String in titles:
		var h: Dictionary = titles[name]
		var n: int = big_titles(h)
		if n > 0:
			title_rows.append(_rank_row(world, name, info[name], n, honors_full(h)))
	_rank_tile(flow, "Meiste Titel (Spieler)", title_rows, "Titel",
			Terms.fill("Große Titel mit Einsatz: Split-Titel, {opener}, {mym}, {worlds}."))

	# MVPs aus den Auszeichnungen aller Splits
	var mvps: Dictionary = {}
	for wl: World.WorldLeague in world.leagues:
		for rec: World.SplitRecord in wl.records:
			var a: Array[String] = split_award(str(rec.awards.get("mvp", "")))
			if not a[0].is_empty():
				mvps[a[0]] = int(mvps.get(a[0], 0)) + 1
				if not info.has(a[0]):
					info[a[0]] = {"team": a[1], "role": "", "active": false}
	var mvp_rows: Array[Dictionary] = []
	for name: String in mvps:
		mvp_rows.append(_rank_row(world, name, info.get(name, {}), int(mvps[name]), ""))
	_rank_tile(flow, "Meiste MVPs", mvp_rows, "MVPs", "Split-MVP aller Ligen.")

	# Ligaspiele: Schnappschüsse der Chronik + laufendes Jahr
	var games: Dictionary = {}
	for yr: World.YearRecord in world.year_records:
		for row: Variant in yr.snapshot:
			var r: Array = row
			if r.size() >= 12 and int(r[11]) > 0:
				games[str(r[0])] = int(games.get(str(r[0]), 0)) + int(r[11])
	if record_of_year(world, world.year) == null:
		var now: Dictionary = world._season_games()
		for name: Variant in now:
			games[str(name)] = int(games.get(str(name), 0)) + int(now[name])
	var game_rows: Array[Dictionary] = []
	for name: String in games:
		game_rows.append(_rank_row(world, name, info.get(name, {}), int(games[name]), ""))
	_rank_tile(flow, "Meiste Ligaspiele", game_rows, "Maps",
			"Gespielte Maps in der Liga inklusive Playoffs; Turniere zählen noch nicht. Erfasst ab UI4 (12.12.2026).")

	# Teams: Liga-Titel und internationale Titel
	var team_titles: Dictionary = {}
	var team_intl: Dictionary = {}
	for year: int in years_with_data(world):
		for wl: World.WorldLeague in world.leagues:
			for split: int in range(1, 4):
				var c: String = split_champion(world, wl, year, split)
				if not c.is_empty():
					team_titles[c] = int(team_titles.get(c, 0)) + 1
		var tc: Dictionary = tournament_champions(world, year)
		for id: Variant in tc:
			team_intl[tc[id]] = int(team_intl.get(tc[id], 0)) + 1
	var team_rows: Array[Dictionary] = []
	for short: Variant in team_titles.keys() + team_intl.keys():
		var s: String = str(short)
		if team_rows.any(func(r: Dictionary) -> bool: return r["short"] == s):
			continue
		var team: Team = WorldQuery.current_team(world, s)
		var total: int = int(team_titles.get(s, 0)) + int(team_intl.get(s, 0))
		team_rows.append({"short": s, "_team": team, "team": s, "value": total, "liga": int(team_titles.get(s, 0)),
			"intl": int(team_intl.get(s, 0)), "_sort_value": total * 100 + int(team_intl.get(s, 0))})
	var tbox: VBoxContainer = UiBuild.tile_box(flow, "Meiste Titel (Teams)", 420)
	if team_rows.is_empty():
		tbox.add_child(UiBuild.label("Noch keine Titel vergeben.", &"MutedLabel"))
	else:
		var table := SortTable.new()
		table.setup(SortTable.cols([
			["team", "Team", 150, "left", "", "team_badge"],
			["liga", "Liga", 60, "right", ""],
			["intl", "International", 100, "right", ""],
			["value", "Gesamt", 70, "right", ""],
		]), _top(team_rows, 15), "value", false)
		tbox.add_child(table)


static func _rank_row(world: World, name: String, data: Dictionary, value: int, detail: String) -> Dictionary:
	var row: Dictionary = {"name": name, "value": value, "_sort_value": value, "role": str(data.get("role", "")),
		"team": (str(data["team"]) if not str(data.get("team", "")).is_empty() else "vereinslos")
				if data.get("active", false) else "(zurückgetreten)",
		"detail": detail}
	if data.get("active", false):
		var found: Dictionary = WorldQuery.find_player(world, name)
		if found.get("player") is Player:
			row["_player"] = found["player"]
			row["_team"] = found.get("team") as Team
	return row


static func _top(rows: Array[Dictionary], n: int) -> Array[Dictionary]:
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["_sort_value"]) != int(b["_sort_value"]):
			return int(a["_sort_value"]) > int(b["_sort_value"])
		return str(a.get("name", a.get("short", ""))) < str(b.get("name", b.get("short", ""))))
	return rows.slice(0, n)


static func _rank_tile(flow: Control, title: String, rows: Array[Dictionary], value_title: String, note: String) -> void:
	var box: VBoxContainer = UiBuild.tile_box(flow, title, 480)
	box.add_child(UiBuild.label(note, &"SmallMutedLabel", true))
	if rows.is_empty():
		box.add_child(UiBuild.label("Noch keine Daten.", &"MutedLabel"))
		return
	var top: Array[Dictionary] = _top(rows, 15)
	for i: int in top.size():
		top[i]["rank"] = i + 1
		if not str(top[i]["detail"]).is_empty():
			top[i]["_tip_value"] = {"text": str(top[i]["detail"])}
	var table := SortTable.new()
	table.setup(SortTable.cols([
		["rank", "#", 34, "right", ""],
		["name", "Spieler", 0, "left", "", "player"],
		["role", "Rolle", 56, "center", "", "role"],
		["team", "Team", 120, "left", ""],
		["value", value_title, 64, "right", ""],
	]), top, "value", false)
	box.add_child(table)


# --- Hall of Fame (Platzhalter) ---------------------------------------------------------

static func hall_of_fame(parent: Control, world: World) -> void:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 16)
	row.add_theme_constant_override("v_separation", 16)
	parent.add_child(row)
	var rules: VBoxContainer = UiBuild.tile_box(row, "Kriterien (Entwurf)", 460)
	rules.add_child(UiBuild.label("Die Hall of Fame ist noch nicht entschieden. Bis dahin gilt als Maßstab der "
			+ Terms.fill("Legendenstatus aus dem GDD: mindestens %d große Titel (Split-Titel, {opener}, {mym}, {worlds}; {worlds} zählt ")
			% int(MarketRules.param("rep_legende_titel", 3)) + "doppelt), nur mit Einsatz. Legenden verlieren "
			+ "Reputation nur halb so schnell.", &"", true))
	rules.add_child(UiBuild.label("Offen für die Entscheidung: Aufnahme erst nach dem Rücktritt? Weitere Kriterien wie "
			+ "MVPs, All-Pro, Ligaspiele oder Reputation? Eigene Hall of Fame je Region?", &"MutedLabel", true))
	var cand: VBoxContainer = UiBuild.tile_box(row, "Kandidaten nach Legendenstatus", 560)
	var rows: Array[Dictionary] = []
	for wl: World.WorldLeague in world.leagues:
		for team: Team in WorldQuery.current_teams(world, wl):
			for p: Player in team.players:
				if legend_points(p.honors) >= int(MarketRules.param("rep_legende_titel", 3)):
					rows.append({"name": p.display_name(), "_player": p, "_team": team, "role": p.role,
						"status": "aktiv (%s)" % team.short, "points": legend_points(p.honors),
						"titles": honors_line(p.honors), "_tip_titles": {"title": p.display_name(),
						"text": honors_full(p.honors)}})
	for yr: World.YearRecord in world.year_records:
		for e: Dictionary in yr.retired:
			var h: Dictionary = retired_honors(e)
			if legend_points(h) >= int(MarketRules.param("rep_legende_titel", 3)):
				rows.append({"name": str(e["name"]), "role": str(e["role"]), "status": "Rücktritt %d" % yr.year,
					"points": legend_points(h), "titles": honors_line(h), "_tip_titles": {"title": str(e["name"]),
					"text": honors_full(h)}})
	if rows.is_empty():
		cand.add_child(UiBuild.label("Noch niemand erfüllt die Kriterien. Nach ein paar Jahren erscheinen hier die "
				+ "ersten Kandidaten.", &"MutedLabel", true))
		return
	var table := SortTable.new()
	var columns: Array[Dictionary] = SortTable.cols([
		["name", "Spieler", 0, "left", "", "player"],
		["role", "Rolle", 56, "center", "", "role"],
		["status", "Status", 130, "left", ""],
		["points", "Punkte", 64, "right", ""],
		["titles", "Erfolge", 440, "left", ""],
	])
	columns[3]["tip"] = Terms.fill("Punkte für den Legendenstatus: große Titel mit Einsatz, {worlds} zählt doppelt.")
	table.setup(columns, rows, "points", false)
	cand.add_child(table)


# --- Portal › Übersicht: Neuigkeiten der Woche ------------------------------------------

## Kachel mit den Neuigkeiten der Woche (Vorstufe zum Postfach).
static func news_tile(world: World, short: String) -> Control:
	var box := UiBuild.vbox(8)
	box.add_child(UiBuild.label("Neuigkeiten der Woche", &"SectionLabel"))
	var team: Team = WorldQuery.current_team(world, short)
	if team == null:
		box.add_child(UiBuild.label("Kein Team gewählt.", &"MutedLabel"))
		return UiBuild.panel(&"Tile", box)
	var items: Array[Control] = []
	# Ergebnisse der letzten gespielten Woche bzw. Serien
	var series: Array[Dictionary] = WorldQuery.team_series_of_year(world, short)
	if not series.is_empty():
		var last: Dictionary = series[series.size() - 1]
		var same: Array[Dictionary] = []
		for item: Dictionary in series:
			if item["label"] == last["label"] and item["stage"] == last["stage"]:
				same.append(item)
		for item: Dictionary in same:
			var ser: Season.Series = item["series"]
			var own_a: bool = item["side"] == "A"
			var won: bool = ser.winner == short
			var line := UiBuild.hbox(8)
			var tag := UiBuild.label("Sieg" if won else "Niederlage")
			tag.add_theme_color_override("font_color", UiPalette.GOOD if won else UiPalette.BAD)
			tag.custom_minimum_size.x = 82
			line.add_child(tag)
			line.add_child(UiBuild.label("%d:%d gegen" % [ser.wins_a if own_a else ser.wins_b,
					ser.wins_b if own_a else ser.wins_a]))
			line.add_child(_team_cell(world, str(item["opponent"])))
			line.add_child(UiBuild.label("· %s, %s" % [item["label"], item["stage"]], &"SmallMutedLabel"))
			var link := LinkButton.new()
			link.text = "Match"
			link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
			link.focus_mode = Control.FOCUS_NONE
			link.pressed.connect(App.open_match.bind(ser, "%s · %s" % [item["label"], item["stage"]], 0))
			line.add_child(link)
			items.append(line)
	# Tabellenplatz
	var place: int = WorldQuery.table_place(world, short)
	if place > 0:
		var wl: World.WorldLeague = WorldQuery.league_of(world, short)
		var line := UiBuild.hbox(8)
		line.add_child(UiBuild.label("Tabelle", &"MutedLabel"))
		line.get_child(0).custom_minimum_size.x = 82
		line.add_child(UiBuild.label("%d. Platz in der Tabelle der %s" % [place, wl.id() if wl != null else team.league]))
		items.append(line)
	# Nächste Gegner
	var next: Array[Control] = SquadPages.upcoming_lines(world, short, 2)
	for c: Control in next:
		if c is HBoxContainer:
			var line := UiBuild.hbox(8)
			line.add_child(UiBuild.label("Nächstes", &"MutedLabel"))
			line.get_child(0).custom_minimum_size.x = 82
			line.add_child(c)
			items.append(line)
	# Wechsel: eigenes Team und die größten der Woche bzw. des letzten Fensters
	var entries: Array[Dictionary] = TransferLog.entries_of(world.window_stats)
	if entries.is_empty() and not world.year_records.is_empty():
		entries = TransferLog.entries_of(world.year_records[world.year_records.size() - 1].transfers)
	var this_week: Array[Dictionary] = Array(entries.filter(func(e: Dictionary) -> bool: return int(e["week"]) == world.week),
			TYPE_DICTIONARY, &"", null)
	var pool: Array[Dictionary] = this_week.duplicate()
	var own: Array[Dictionary] = Array(entries.filter(func(e: Dictionary) -> bool:
		return (e["from"] == short or e["to"] == short) and (this_week.is_empty() or int(e["week"]) == world.week)),
			TYPE_DICTIONARY, &"", null)
	pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["fee"]) > int(b["fee"]) if int(a["fee"]) != int(b["fee"]) else float(a["ovr"]) > float(b["ovr"]))
	if this_week.is_empty() and not own.is_empty():
		var hint := UiBuild.label("Wechsel deines Teams im letzten Fenster:", &"SmallMutedLabel")
		items.append(hint)
	var shown: Array[Dictionary] = own.slice(0, 3)
	for e: Dictionary in pool.slice(0, 3):
		if not shown.has(e):
			shown.append(e)
	for e: Dictionary in shown:
		var line := UiBuild.hbox(8)
		line.add_child(UiBuild.label("Wechsel", &"MutedLabel"))
		line.get_child(0).custom_minimum_size.x = 82
		line.add_child(_player_cell(world, str(e["name"])))
		line.add_child(UiBuild.label("(OVR %s)" % UiFormat.decimal(float(e["ovr"]), 1), &"SmallMutedLabel"))
		line.add_child(_team_cell(world, str(e["from"])) if not str(e["from"]).is_empty()
				else UiBuild.label("vereinslos", &"MutedLabel"))
		line.add_child(UiBuild.label("→", &"MutedLabel"))
		line.add_child(_team_cell(world, str(e["to"])))
		if int(e["fee"]) > 0:
			line.add_child(UiBuild.label(UiFormat.money_short(int(e["fee"])), &"SmallMutedLabel"))
		items.append(line)
	# Comebacks der laufenden Offseason (V8e), stärkste zuerst
	var last_rec: World.YearRecord = world.get_year_record(world.year)
	if last_rec != null:
		var back: Array[Dictionary] = comebacks_of(last_rec.transfers)
		back.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["ovr"]) > float(b["ovr"]))
		for c: Dictionary in back.slice(0, 3):
			var line := UiBuild.hbox(8)
			var tag := UiBuild.label("Comeback", &"MutedLabel")
			tag.custom_minimum_size.x = 82
			tag.mouse_filter = Control.MOUSE_FILTER_PASS
			Tooltips.attach_entry(tag, "comeback")
			line.add_child(tag)
			line.add_child(_player_cell(world, str(c["name"])))
			line.add_child(UiBuild.label("(OVR %s, %d J.) kehrt nach dem Rücktritt %d zurück und sucht ein Team" % [
					UiFormat.decimal(float(c["ovr"]), 1), int(c["age"]), int(c["ret_year"])], &"SmallMutedLabel"))
			items.append(line)
	if items.is_empty():
		box.add_child(UiBuild.label("Noch nichts passiert. Mit „Weiter“ beginnt die Saison.", &"MutedLabel", true))
	for c: Control in items:
		box.add_child(c)
	box.add_child(UiBuild.label("Vorstufe zum Postfach: später als Nachrichten mit Verlauf.", &"SmallMutedLabel"))
	var tile := UiBuild.panel(&"Tile", box)
	tile.custom_minimum_size = Vector2(640, 0)
	return tile
