class_name LeaguePage
extends VBoxContainer
## Liga-Seite (Adresse wettbewerbe/liga/<id>/<reiter>/<split>, Plan UI2b) mit Reitern
## Übersicht, Tabelle, Playoffs, Statistiken und Split-Auswahl (Split 1–3 des laufenden
## Jahres). Vorbild: Liga-Seiten von Games of Legends. Zeigt nur, was die Simulation
## wirklich erfasst (Kills, Tode, Assists, Gold, Noten, MVPs, Spieldauer, Drachen);
## was fehlt, steht im GDD-Backlog. Liest nur.

const TABS: Array[Array] = [["uebersicht", "Übersicht"], ["tabelle", "Tabelle"], ["playoffs", "Playoffs"],
		["statistiken", "Statistiken"]]

var _world: World = null
var _wl: World.WorldLeague = null
var _split: int = 0


func _init() -> void:
	add_theme_constant_override("separation", 16)


## Baut die Seite. split 0 = laufender bzw. zuletzt gespielter Split. Gibt den Titel zurück.
func open(world: World, league_id: String, tab: String, split: int) -> String:
	_world = world
	for wl: World.WorldLeague in world.leagues:
		if wl.id() == league_id:
			_wl = wl
	if _wl == null:
		add_child(UiBuild.label("Liga „%s“ nicht gefunden." % league_id, &"MutedLabel"))
		return league_id
	_split = split if split > 0 else _default_split()
	if not TABS.any(func(t: Array) -> bool: return t[0] == tab):
		tab = "uebersicht"
	_add_header(tab)
	var s: Season = _season(_split)
	if s == null:
		add_child(UiBuild.panel(&"Tile", UiBuild.label("Split %d wurde %d noch nicht gespielt." % [_split, world.year],
				&"MutedLabel")))
		return _wl.id()
	var label: String = "%s Split %d" % [_wl.id(), _split]
	match tab:
		"tabelle":
			_add_table(s)
		"playoffs":
			_add_playoffs(s, label)
		"statistiken":
			_add_stats(s)
		_:
			_add_overview(s, label)
	return _wl.id()


# --- Kopf, Reiter, Split -------------------------------------------------------------

func _add_header(tab: String) -> void:
	var title := UiBuild.hbox(12)
	title.add_child(UiBuild.label(_wl.league.name, &"PageTitleLabel"))
	var info := UiBuild.label("%s · Tier %d · %d Teams · %d" % [_wl.league.region, _wl.league.tier, _wl.teams.size(),
			_world.year], &"MutedLabel")
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_child(info)
	add_child(title)
	var row := UiBuild.hbox(4)
	var tabs := ButtonGroup.new()
	for t: Array in TABS:
		row.add_child(_tab_button(str(t[1]), t[0] == tab, tabs,
				App.league_route(_wl.id(), str(t[0]), _split)))
	row.add_child(UiBuild.spacer())
	row.add_child(UiBuild.label("Split", &"MutedLabel"))
	var splits := ButtonGroup.new()
	for k: int in range(1, 4):
		var b: Button = _tab_button(str(k), k == _split, splits, App.league_route(_wl.id(), tab, k))
		if _season(k) == null:
			b.disabled = true
			b.tooltip_text = "Split %d noch nicht gespielt" % k
			b.mouse_filter = Control.MOUSE_FILTER_PASS
		row.add_child(b)
	add_child(row)


static func _tab_button(text: String, pressed: bool, group: ButtonGroup, route: String) -> Button:
	var b := UiBuild.button(text, &"SubTab")
	b.toggle_mode = true
	b.button_group = group
	b.focus_mode = Control.FOCUS_NONE
	b.set_pressed_no_signal(pressed)
	b.pressed.connect(App.open.bind(route))
	return b


## Saison eines Splits im laufenden Jahr: gespeichert im Split-Ergebnis oder die laufende.
func _season(split: int) -> Season:
	var rec: World.SplitRecord = _wl.record_for(_world.year, split)
	if rec != null and rec.season != null:
		return rec.season
	if _wl.season != null and int(_world.current_phase().get("split", 0)) == split:
		return _wl.season
	return null


func _default_split() -> int:
	var current: int = int(_world.current_phase().get("split", 0))
	if current > 0 and _wl.season != null:
		return current
	for k: int in range(3, 0, -1):
		if _season(k) != null:
			return k
	return 1


# --- Übersicht ----------------------------------------------------------------------

func _add_overview(s: Season, label: String) -> void:
	var row := UiBuild.hbox(16)
	add_child(row)
	var box: VBoxContainer = UiBuild.tile_box(row, "Split %d" % _split, 340, true)
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	var champion: String = s.champion()
	if not champion.is_empty():
		grid.add_child(UiBuild.label("Meister", &"MutedLabel"))
		grid.add_child(_team_link(champion))
		var st: SeasonTeam = s.get_team(champion)
		if st != null:
			UiBuild.kv(grid, "Bilanz Meister", "%d–%d Serien · %d–%d Maps (reguläre Saison)" % [st.wins, st.losses,
					st.maps_won, st.maps_lost])
	else:
		UiBuild.kv(grid, "Meister", "noch offen")
	var table: Array[SeasonTeam] = s.standings()
	if not table.is_empty():
		grid.add_child(UiBuild.label("Tabellenerster", &"MutedLabel"))
		grid.add_child(_team_link(table[0].short()))
	var rec: World.SplitRecord = _wl.record_for(_world.year, _split)
	if rec != null and not str(rec.awards.get("mvp", "")).is_empty():
		UiBuild.kv(grid, "Split-MVP", str(rec.awards["mvp"]))
	var fmt: Dictionary = rec.format if rec != null else _wl.format
	if not fmt.is_empty():
		UiBuild.kv(grid, "Format", str(fmt.get("name", "")))
		var note := UiBuild.label(str(fmt.get("note", "")), &"SmallMutedLabel", true)
		note.custom_minimum_size.x = 300
		box.add_child(note)

	var games: Array[Dictionary] = _games(s, label)
	var facts: VBoxContainer = UiBuild.tile_box(row, "Zahlen", 420, true)
	if games.is_empty():
		facts.add_child(UiBuild.label("Noch keine Spiele.", &"MutedLabel"))
		return
	var minutes: float = 0.0
	var kills: int = 0
	var shortest: Dictionary = games[0]
	var longest: Dictionary = games[0]
	var bloodiest: Dictionary = games[0]
	for g: Dictionary in games:
		var m: MatchResult = g["game"]
		minutes += m.duration
		kills += _kills(m)
		if m.duration < (shortest["game"] as MatchResult).duration:
			shortest = g
		if m.duration > (longest["game"] as MatchResult).duration:
			longest = g
		if _kills(m) > _kills(bloodiest["game"]):
			bloodiest = g
	var fgrid: GridContainer = UiBuild.kv_grid()
	facts.add_child(fgrid)
	UiBuild.kv(fgrid, "Spiele", "%d" % games.size())
	UiBuild.kv(fgrid, "Ø Spieldauer", "%.1f min" % (minutes / games.size()))
	UiBuild.kv(fgrid, "Kills pro Spiel", "%.1f" % (float(kills) / games.size()))
	UiBuild.kv(fgrid, "Kürzestes Spiel", _game_link(shortest, "%d min" % (shortest["game"] as MatchResult).duration))
	UiBuild.kv(fgrid, "Längstes Spiel", _game_link(longest, "%d min" % (longest["game"] as MatchResult).duration))
	UiBuild.kv(fgrid, "Meiste Kills", _game_link(bloodiest, "%d Kills" % _kills(bloodiest["game"])))
	facts.add_child(UiBuild.label("Reguläre Saison und Playoffs. Klick öffnet das Match.", &"SmallMutedLabel"))


static func _kills(m: MatchResult) -> int:
	return int(m.kills.get("A", 0)) + int(m.kills.get("B", 0))


## Alle Spiele der Saison: [{"game", "series", "index", "stage", "label"}].
static func _games(s: Season, label: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for item: Dictionary in WorldQuery.competition_series(s):
		var ser: Season.Series = item["series"]
		for i: int in ser.games.size():
			result.append({"game": ser.games[i], "series": ser, "index": i, "stage": item["stage"],
					"label": "%s · %s" % [label, item["stage"]]})
	return result


## Link aufs Match: "C7 vs GFB · Woche 3 · Spiel 2 · 21 min".
func _game_link(g: Dictionary, value: String) -> Control:
	var ser: Season.Series = g["series"]
	var link := LinkButton.new()
	link.text = "%s · %s vs %s · %s · Spiel %d" % [value, ser.a, ser.b, g["stage"], int(g["index"]) + 1]
	link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	link.focus_mode = Control.FOCUS_NONE
	link.tooltip_text = "Match öffnen"
	link.pressed.connect(App.open_match.bind(ser, str(g["label"]), int(g["index"])))
	return link


func _team_link(short: String) -> Control:
	var t: Team = WorldQuery.current_team(_world, short)
	return GameLink.team_with_crest(t, 22) if t != null else UiBuild.label(short)


# --- Tabelle ------------------------------------------------------------------------

func _add_table(s: Season) -> void:
	var box: VBoxContainer = UiBuild.tile_box(self, "Tabelle Split %d (reguläre Saison)" % _split, 0, true)
	var rows: Array[Dictionary] = []
	var table_rows: Array[SeasonTeam] = s.standings()
	var has_groups: bool = table_rows.any(func(x: SeasonTeam) -> bool: return not x.group.is_empty())
	for i: int in table_rows.size():
		var st: SeasonTeam = table_rows[i]
		var current: Team = WorldQuery.current_team(_world, st.short())
		var t: Team = current if current != null else st.team
		rows.append({
			"_team": t, "_highlight": st.short() == _world.user_team,
			"place": i + 1, "team": t.name, "group": st.group,
			"w": st.wins, "l": st.losses, "mw": st.maps_won, "ml": st.maps_lost,
			"maps": st.maps_won - st.maps_lost,
			"ovr": t.overall(),
		})
	var columns: Array = [
		["place", "Platz", 50, "right", ""],
		["team", "Team", 0, "left", "", "team"],
	]
	if has_groups:
		columns.append(["group", "Gruppe", 90, "left", ""])
	columns.append_array([
		["w", "S", 44, "right", ""],
		["l", "N", 44, "right", ""],
		["mw", "Maps +", 64, "right", ""],
		["ml", "Maps −", 64, "right", ""],
		["maps", "Diff.", 56, "right", "%+d"],
		["ovr", "OVR", 56, "right", "%.1f"],
	])
	var table := SortTable.new()
	table.setup(SortTable.cols(columns), rows, "place", true)
	box.add_child(table)
	var text: String = "S/N = gewonnene/verlorene Serien. OVR = aktueller Team-OVR."
	if s.playoffs != null and not s.playoffs.seeds.is_empty():
		text += " Die ersten %d kamen in die Playoffs." % s.playoffs.seeds.size()
	elif s.is_format_mode():
		text += " " + str(s.format().get("note", ""))
		if s.weeks.is_empty():
			text += " (Keine reguläre Saison: Die Tabelle bleibt leer, gespielt wird nur in den Stufen.)"
	box.add_child(UiBuild.label(text, &"SmallMutedLabel", true))


# --- Playoffs -----------------------------------------------------------------------

func _add_playoffs(s: Season, label: String) -> void:
	if s.is_format_mode():
		_format_stages(s, label)
		return
	if not s.regular_done():
		add_child(UiBuild.panel(&"Tile", UiBuild.label("Die Playoffs beginnen nach der regulären Saison (Top 6 im Bo5).",
				&"MutedLabel")))
		return
	CompetitionPages.switchable(self, func(content: VBoxContainer, mode: String) -> void:
		if mode == "liste":
			_playoff_list(content, s, label)
		else:
			_playoff_tree(content, s, label))


func _playoff_tree(content: VBoxContainer, s: Season, label: String) -> void:
	var box: VBoxContainer = UiBuild.tile_box(content, "Playoffs Split %d" % _split, 0, true)
	(box.get_child(0) as Control).size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	Tooltips.attach_entry(box.get_child(0) as Control, "playoffs", "Die besten sechs Teams der Tabelle spielen den Meister aus, alle Serien im Bo5. "
			+ "Platz 1 und 2 steigen erst im Halbfinale ein.")
	var bracket := PlayoffBracket.new()
	bracket.setup(s, func(short: String) -> Team: return WorldQuery.current_team(_world, short))
	bracket.series_pressed.connect(func(series: Season.Series, round_name: String) -> void:
		App.open_match(series, "%s · Playoffs · %s" % [label, round_name]))
	box.add_child(bracket)
	box.add_child(UiBuild.label("Top 6 im Bo5. Platz 1 und 2 steigen im Halbfinale ein: Platz 1 gegen den schwächer "
			+ "gesetzten Viertelfinal-Sieger. Klick auf eine gespielte Paarung öffnet das Match.", &"SmallMutedLabel", true))


## Originalgetreue Formate: je Stufe (Play-In, Playoffs, Swiss) ein Turnierbaum wie bei
## First Stand, MSI und Worlds (BracketView), oder als Liste.
func _format_stages(s: Season, label: String) -> void:
	if s.bracket == null:
		var names: PackedStringArray = []
		for c: Dictionary in s.format().get("stages", []):
			names.append(str(c.get("name", "")))
		add_child(UiBuild.panel(&"Tile", UiBuild.label("Nach der regulären Saison: %s. %s" % [" und ".join(names),
				str(s.format().get("note", ""))], &"MutedLabel", true)))
		return
	CompetitionPages.switchable(self, func(content: VBoxContainer, mode: String) -> void:
		var champion: String = s.champion()
		if not champion.is_empty():
			var champ := UiBuild.hbox(8)
			champ.add_child(UiBuild.label("Meister", &"MutedLabel"))
			champ.add_child(_team_link(champion))
			content.add_child(champ)
		for i: int in range(s.bracket.stages.size() - 1, -1, -1):
			var st: TournamentStage = s.bracket.stages[i]
			var box: VBoxContainer = UiBuild.tile_box(content, "%s · Split %d" % [st.name, _split], 0, true)
			if mode == "liste":
				for m: TournamentMatch in st.all_matches():
					if m.series != null:
						box.add_child(CompetitionPages.series_row(_world, m.series, "%s · %s · %s" % [label, st.name, m.label]))
			else:
				CompetitionPages.stage_view(box, s.bracket, st, "%s · %s" % [label, st.name])
		content.add_child(UiBuild.label(str(s.format().get("note", "")) + " Klick auf eine gespielte Paarung öffnet das Match.",
				&"SmallMutedLabel", true)))


func _playoff_list(content: VBoxContainer, s: Season, label: String) -> void:
	if s.playoffs == null or s.playoffs.rounds.is_empty():
		content.add_child(UiBuild.panel(&"Tile", UiBuild.label("Die Playoffs haben noch nicht begonnen.", &"MutedLabel")))
		return
	if not s.playoffs.champion.is_empty():
		var champ := UiBuild.hbox(8)
		champ.add_child(UiBuild.label("Meister", &"MutedLabel"))
		champ.add_child(_team_link(s.playoffs.champion))
		content.add_child(champ)
	for r: Season.PlayoffRound in s.playoffs.rounds:
		var box: VBoxContainer = UiBuild.tile_box(content, r.name, 0, true)
		for ser: Season.Series in r.series:
			box.add_child(CompetitionPages.series_row(_world, ser, "%s · Playoffs · %s" % [label, r.name]))


# --- Statistiken --------------------------------------------------------------------

## Bestenlisten (Top 5) und Spielertabelle mit Filter „mindestens X Spiele“.
## Standard: halbe Spielzahl des Splits (das Team mit den meisten Spielen zählt).
func _add_player_stats(rows: Array[Dictionary], default_min: int) -> void:
	var bar := UiBuild.hbox(8)
	bar.add_child(UiBuild.label("Spieler", &"SectionLabel"))
	bar.add_child(UiBuild.spacer())
	bar.add_child(UiBuild.label("mindestens", &"MutedLabel"))
	var spin := SpinBox.new()
	spin.min_value = 0
	spin.max_value = 200
	spin.value = default_min
	spin.custom_minimum_size.x = 90
	bar.add_child(spin)
	bar.add_child(UiBuild.label("Spiele", &"MutedLabel"))
	add_child(bar)
	var content := UiBuild.vbox(16)
	add_child(content)
	var build := func(min_games: float) -> void:
		UiBuild.clear(content)
		var filtered: Array[Dictionary] = []
		for r: Dictionary in rows:
			if int(r["games"]) >= int(min_games):
				filtered.append(r)
		_add_leaders(content, filtered)
		var box: VBoxContainer = UiBuild.tile_box(content, "Alle Spieler (%d)" % filtered.size(), 0, true)
		var table := SortTable.new()
		table.setup(SortTable.cols([
			["name", "Spieler", 0, "left", "", "player"],
			["team", "Team", 80, "left", "", "team_badge"],
			["role", "Rolle", 56, "center", "", "role"],
			["games", "Spiele", 56, "right", ""],
			["mvps", "MVPs", 50, "right", ""],
			["kda", "KDA", 56, "right", "%.2f"],
			["kpg", "Kills/Spiel", 84, "right", "%.1f"],
			["kp", "Kill-Bet. %", 90, "right", "%.0f"],
			["gpm", "Gold/Min", 74, "right", "%.0f"],
			["grade", "Ø Note", 64, "right", "%.1f"],
		]), filtered.duplicate(), "mvps", false)
		box.add_child(table)
		box.add_child(UiBuild.label("KDA = (Kills + Assists) / Tode. Kill-Beteiligung = (Kills + Assists) / Kills "
				+ "des eigenen Teams. Reguläre Saison und Playoffs.", &"SmallMutedLabel", true))
	spin.value_changed.connect(build)
	build.call(spin.value)


const LEADERS: Array[Array] = [["mvps", "MVPs", "%d"], ["kda", "KDA", "%.2f"], ["kp", "Kill-Beteiligung", "%.0f %%"],
		["gpm", "Gold pro Minute", "%.0f"], ["grade", "Ø Note", "%.1f"]]


func _add_leaders(parent: Control, rows: Array[Dictionary]) -> void:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 14)
	parent.add_child(flow)
	for spec: Array in LEADERS:
		var key: String = spec[0]
		var sorted: Array[Dictionary] = rows.duplicate()
		sorted.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return float(x[key]) > float(y[key]))
		var box: VBoxContainer = UiBuild.tile_box(flow, "Top 5 · " + str(spec[1]), 250)
		if sorted.is_empty():
			box.add_child(UiBuild.label("–", &"MutedLabel"))
		for i: int in mini(5, sorted.size()):
			var r: Dictionary = sorted[i]
			var line := UiBuild.hbox(6)
			var rank := UiBuild.label("%d." % (i + 1), &"MutedLabel")
			rank.custom_minimum_size.x = 22
			line.add_child(rank)
			if r["_player"] is Player:
				line.add_child(GameLink.player(r["_player"], r["_team"] as Team))
			else:
				line.add_child(UiBuild.label(str(r["name"])))
			line.add_child(UiBuild.label(str(r["team"]), &"SmallMutedLabel"))
			line.add_child(UiBuild.spacer())
			var value := UiBuild.label(str(spec[2]) % (r[key] if key != "mvps" else int(r[key])))
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			line.add_child(value)
			box.add_child(line)


func _add_stats(s: Season) -> void:
	var players: Dictionary = {}
	var teams: Dictionary = {}
	for item: Dictionary in WorldQuery.competition_series(s):
		var ser: Season.Series = item["series"]
		for m: MatchResult in ser.games:
			for side: String in ["A", "B"]:
				var short: String = ser.a if side == "A" else ser.b
				var team_kills: int = int(m.kills.get(side, 0))
				var ts: Dictionary = teams.get_or_add(short, {"games": 0, "wins": 0, "kills": 0, "gold": 0.0,
						"minutes": 0.0, "drakes": 0})
				ts["games"] += 1
				ts["wins"] += 1 if m.winner == side else 0
				ts["kills"] += team_kills
				ts["gold"] += float(m.team_gold.get(side, 0))
				ts["minutes"] += float(m.duration)
				ts["drakes"] += int(m.drakes.get(side, 0))
				for r: MatchResult.PlayerRating in m.ratings.get(side, []):
					var key: String = r.name + "|" + short
					var ps: Dictionary = players.get_or_add(key, {"player": r.player, "short": short, "role": r.role,
							"games": 0, "k": 0, "d": 0, "a": 0, "team_kills": 0, "gold": 0.0, "minutes": 0.0,
							"grades": 0, "mvps": 0})
					ps["games"] += 1
					ps["k"] += r.kills
					ps["d"] += r.deaths
					ps["a"] += r.assists
					ps["team_kills"] += team_kills
					ps["gold"] += float(r.gold)
					ps["minutes"] += float(m.duration)
					ps["grades"] += r.grade
					ps["mvps"] += 1 if r.name == m.mvp else 0
	var prow: Array[Dictionary] = []
	var max_games: int = 0
	for key: String in players:
		var ps: Dictionary = players[key]
		var games: int = ps["games"]
		var team: Team = WorldQuery.current_team(_world, ps["short"])
		prow.append({
			"_player": ps["player"], "_team": team,
			"_highlight": ps["short"] == _world.user_team,
			"name": (ps["player"] as Player).display_name() if ps["player"] != null else key,
			"team": ps["short"], "role": ps["role"], "games": games, "mvps": ps["mvps"],
			"kda": float(ps["k"] + ps["a"]) / maxi(1, int(ps["d"])),
			"kpg": float(ps["k"]) / games,
			"kp": 100.0 * float(ps["k"] + ps["a"]) / maxi(1, int(ps["team_kills"])),
			"gpm": float(ps["gold"]) / maxf(1.0, float(ps["minutes"])),
			"grade": float(ps["grades"]) / games,
		})
	for short: String in teams:
		max_games = maxi(max_games, int(teams[short]["games"]))
	_add_player_stats(prow, ceili(max_games / 2.0))

	add_child(UiBuild.label("Teams", &"SectionLabel"))
	var tbox: VBoxContainer = UiBuild.tile_box(self, "", 0, true)
	var trow: Array[Dictionary] = []
	for short: String in teams:
		var ts: Dictionary = teams[short]
		var t: Team = WorldQuery.current_team(_world, short)
		trow.append({
			"_team": t, "_highlight": short == _world.user_team,
			"team": t.name if t != null else short,
			"games": ts["games"], "wins": ts["wins"],
			"rate": 100.0 * float(ts["wins"]) / maxi(1, int(ts["games"])),
			"kpg": float(ts["kills"]) / maxi(1, int(ts["games"])),
			"gpm": float(ts["gold"]) / maxf(1.0, float(ts["minutes"])),
			"len": float(ts["minutes"]) / maxi(1, int(ts["games"])),
			"drakes": float(ts["drakes"]) / maxi(1, int(ts["games"])),
		})
	var ttable := SortTable.new()
	ttable.setup(SortTable.cols([
		["team", "Team", 0, "left", "", "team"],
		["games", "Spiele", 56, "right", ""],
		["wins", "Siege", 56, "right", ""],
		["rate", "Siegquote %", 96, "right", "%.0f"],
		["kpg", "Kills/Spiel", 84, "right", "%.1f"],
		["gpm", "Gold/Min", 74, "right", "%.0f"],
		["drakes", "Drachen/Spiel", 104, "right", "%.1f"],
		["len", "Ø Dauer min", 96, "right", "%.1f"],
	]), trow, "rate", false)
	tbox.add_child(ttable)
	tbox.add_child(UiBuild.label("Nicht erfasst und deshalb nicht gezeigt: CS, Vision/Wards, Schaden, Türme und "
			+ "Inhibitoren als Zahl, Blue/Red-Side, Champions (Picks/Bans), First Blood (siehe GDD-Backlog).",
			&"SmallMutedLabel", true))
