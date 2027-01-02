class_name CompetitionPages
extends RefCounted
## Wettbewerbe › Übersicht (Plan UI2b): je Liga und je internationales Turnier eine
## Kachel zum Anklicken statt aller Tabellen untereinander. Liest nur.


static func overview(parent: Control, world: World) -> void:
	var own: World.WorldLeague = WorldQuery.league_of(world, world.user_team)
	var tiers: Array[int] = []
	for wl: World.WorldLeague in world.leagues:
		if not tiers.has(wl.league.tier):
			tiers.append(wl.league.tier)
	tiers.sort()
	for tier: int in tiers:
		parent.add_child(UiBuild.label("Ligen · Tier %d" % tier, &"SectionLabel"))
		var flow := _flow()
		parent.add_child(flow)
		for wl: World.WorldLeague in world.leagues:
			if wl.league.tier == tier:
				flow.add_child(_league_tile(world, wl, wl == own))
	parent.add_child(UiBuild.label("Internationale Turniere %d" % world.year, &"SectionLabel"))
	var flow := _flow()
	parent.add_child(flow)
	for phase: Dictionary in World.PHASES:
		if phase.has("tournament"):
			flow.add_child(_tournament_tile(world, phase))


static func _flow() -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 14)
	flow.add_theme_constant_override("v_separation", 14)
	return flow


static func _league_tile(world: World, wl: World.WorldLeague, own: bool) -> PanelContainer:
	var lines: Array[String] = ["%s · %d Teams" % [wl.league.region, wl.teams.size()]]
	var phase: Dictionary = world.current_phase()
	var split: int = int(phase.get("split", 0))
	if split > 0 and wl.season != null:
		var leader: Array[SeasonTeam] = wl.season.standings()
		lines.append("%s läuft · Woche %d" % [phase["name"], world.week_in_phase() + 1])
		if not leader.is_empty() and leader[0].wins + leader[0].losses > 0:
			lines.append("Tabellenführer: %s" % leader[0].team.name)
	var last: World.SplitRecord = null
	for rec: World.SplitRecord in wl.records:
		if rec.year == world.year:
			last = rec
	if last != null:
		lines.append("Meister Split %d: %s" % [last.split, last.champion_name])
	if own:
		lines.append("Dein Team spielt hier")
	var title: String = wl.league.id if wl.league.name == wl.league.id else "%s · %s" % [wl.league.id, wl.league.name]
	return click_tile(title, lines, App.league_route(wl.id()), own, wl.id())


static func _tournament_tile(world: World, phase: Dictionary) -> PanelContainer:
	var t: Tournament = world.get_tournament(world.year, phase["tournament"])
	var lines: Array[String] = []
	if t == null:
		lines.append("Noch nicht begonnen")
		return click_tile(str(phase["name"]), lines, "", false, str(phase["tournament"]))
	lines.append("%d Teams" % t.entries.size())
	lines.append(t.status_text())
	return click_tile(str(phase["name"]), lines, "wettbewerbe/international/" + str(phase["tournament"]), false,
			str(phase["tournament"]))


## Kachel, die bei Klick eine Adresse öffnet (route leer = nicht klickbar, gedämpft).
## logo_id: Liga oder Turnier für das Logo links (leer = ohne).
static func click_tile(title: String, lines: Array[String], route: String, highlight: bool,
		logo_id: String = "") -> PanelContainer:
	var box := UiBuild.vbox(4)
	var head := UiBuild.label(title, &"SectionLabel")
	box.add_child(head)
	for line: String in lines:
		box.add_child(UiBuild.label(line, &"MutedLabel", true))
	var content: Control = box
	if not logo_id.is_empty():
		var row := UiBuild.hbox(14)
		var logo := LeagueLogo.create(logo_id, 72)
		logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(logo)
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(box)
		content = row
	var tile: PanelContainer = UiBuild.panel(&"Tile", content)
	tile.custom_minimum_size = Vector2(260 if logo_id.is_empty() else 340, 120)
	if highlight:
		UiBuild.accent_border(tile)
	if route.is_empty():
		tile.modulate = Color(1, 1, 1, 0.55)
		return tile
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	tile.tooltip_text = "Öffnen"
	tile.mouse_entered.connect(func() -> void: head.add_theme_color_override("font_color", UiPalette.ACCENT))
	tile.mouse_exited.connect(func() -> void: head.remove_theme_color_override("font_color"))
	tile.gui_input.connect(func(event: InputEvent) -> void:
		var mb := event as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			App.open(route))
	return tile


# --- Internationale Turniere -----------------------------------------------------

## Wettbewerbe › Internationale Turniere: Reiter je Turnier des Jahres, darunter das
## gewählte Turnier als Baum oder Liste. tournament_id leer = laufendes bzw. letztes.
static func tournament(parent: Control, world: World, tournament_id: String) -> void:
	var available: Array[Tournament] = []
	for phase: Dictionary in World.PHASES:
		if phase.has("tournament"):
			var t: Tournament = world.get_tournament(world.year, phase["tournament"])
			if t != null:
				available.append(t)
	if available.is_empty():
		parent.add_child(UiBuild.label("In diesem Jahr gab es noch kein internationales Turnier.", &"MutedLabel"))
		return
	var chosen: Tournament = available[-1]
	for t: Tournament in available:
		if t.id == tournament_id:
			chosen = t
	var tabs := UiBuild.hbox(4)
	var group := ButtonGroup.new()
	for phase: Dictionary in World.PHASES:
		if not phase.has("tournament"):
			continue
		var t: Tournament = world.get_tournament(world.year, phase["tournament"])
		var b := UiBuild.button(str(phase["name"]), &"SubTab")
		b.icon = LeagueLogo.texture_of(str(phase["tournament"]))
		b.add_theme_constant_override("icon_max_width", 22)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.set_pressed_no_signal(t == chosen)
		if t == null:
			b.disabled = true
			b.tooltip_text = "Noch nicht begonnen"
			b.mouse_filter = Control.MOUSE_FILTER_PASS
		else:
			b.pressed.connect(App.open.bind("wettbewerbe/international/" + t.id))
		tabs.add_child(b)
	parent.add_child(tabs)

	var info := UiBuild.vbox(4)
	info.add_child(UiBuild.label("%s %d · %s" % [chosen.name, chosen.year, chosen.status_text()], &"SectionLabel"))
	var note: String = str(chosen.preset.get("note", ""))
	if not note.is_empty():
		info.add_child(UiBuild.label(note, &"MutedLabel", true))
	if chosen.done:
		var champ := UiBuild.hbox(8)
		champ.add_child(UiBuild.label("Sieger", &"MutedLabel"))
		champ.add_child(team_link(world, chosen.champion))
		champ.add_child(UiBuild.label("Finalist", &"MutedLabel"))
		champ.add_child(team_link(world, chosen.runner_up()))
		info.add_child(champ)
	var head := UiBuild.hbox(18)
	head.add_child(LeagueLogo.create(chosen.id, 88))
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(info)
	parent.add_child(UiBuild.panel(&"Tile", head))
	switchable(parent, func(content: VBoxContainer, mode: String) -> void:
		if mode == "liste":
			_tournament_list(content, world, chosen)
		else:
			_tournament_tree(content, world, chosen))


static func _tournament_tree(content: VBoxContainer, world: World, t: Tournament) -> void:
	for stage: TournamentStage in t.stages:
		var box: VBoxContainer = UiBuild.tile_box(content, stage.name, 0, true)
		var stage_title: Label = box.get_child(0) as Label
		stage_title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN  # Tooltip nur über dem Titel
		var entry: Array[String] = [""]
		var format: String = stage_format(stage, entry)
		Tooltips.attach(stage_title, {"title": Lexikon.escape(stage.name), "entry": entry[0],
				"text": format + " Format: " + Lexikon.link(entry[0]) + "."})
		if stage is GroupStage:
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 32)
			flow.add_theme_constant_override("v_separation", 16)
			box.add_child(flow)
			for g: TournamentStage in (stage as GroupStage).groups:
				var group_box := UiBuild.vbox(6)
				group_box.add_child(UiBuild.label(g.name, &"GroupLabel"))
				flow.add_child(group_box)
				_bracket_view(group_box, t, g, "%s · %s · %s" % [t.name, stage.name, g.name])
		else:
			_bracket_view(box, t, stage, "%s · %s" % [t.name, stage.name])
	if t.stages.is_empty():
		content.add_child(UiBuild.label("Noch keine Stufe gespielt.", &"MutedLabel"))
	content.add_child(UiBuild.label("Klick auf eine gespielte Paarung öffnet das Match. Swiss: je Runde nach Bilanz "
			+ "vor dem Spiel gruppiert.", &"SmallMutedLabel", true))


## Format einer Turnierstufe in Worten für den Tooltip (Plan UI3); entry[0] bekommt
## den passenden Lexikon-Eintrag (swiss, double_elimination, ko).
static func stage_format(stage: TournamentStage, entry: Array[String]) -> String:
	var c: Dictionary = stage.config
	if stage is SwissStage:
		entry[0] = "swiss"
		return "Swiss, Bo%d, Serien um Weiterkommen oder Aus im Bo%d; %d Siege weiter, %d Niederlagen raus." % [
				int(c.get("best_of", 1)), int(c.get("best_of_decider", c.get("best_of", 1))),
				int(c.get("wins", 3)), int(c.get("losses", 3))]
	if stage is GroupStage:
		var inner: Dictionary = c.get("group", {})
		var double: bool = str(inner.get("type", "")) == "double_elim"
		entry[0] = "double_elimination" if double else "ko"
		return "%d Gruppen, je %s im Bo%d; aus jeder Gruppe kommen %d weiter." % [int(c.get("groups", 1)),
				"Double Elimination" if double else "K.-o.", int(inner.get("best_of", 1)), int(inner.get("advance", 1))]
	var is_double: bool = str(c.get("type", "")) == "double_elim"
	entry[0] = "double_elimination" if is_double else "ko"
	var bo: int = int(c.get("best_of", 1))
	var text: String = "%s im Bo%d" % ["Double Elimination" if is_double else "K.-o.", bo]
	if int(c.get("best_of_final", bo)) != bo:
		text += ", Finale im Bo%d" % int(c.get("best_of_final", bo))
	if is_double:
		text += "; %d %s weiter" % [int(c.get("advance", 1)), "kommt" if int(c.get("advance", 1)) == 1 else "kommen"]
	return text + "."


## Turnierbaum einer Stufe (auch für Ligaformate, siehe LeaguePage).
static func stage_view(parent: Control, t: Tournament, stage: TournamentStage, prefix: String) -> void:
	_bracket_view(parent, t, stage, prefix)


## Vorhandener Baustein BracketView; er braucht beim Füllen den Szenenbaum.
static func _bracket_view(parent: Control, t: Tournament, stage: TournamentStage, prefix: String) -> void:
	var view := BracketView.new()
	view.add_theme_constant_override("separation", 8)
	view.ready.connect(view.setup.bind(stage, t), CONNECT_ONE_SHOT)
	view.series_pressed.connect(func(series: Season.Series, label: String) -> void:
		App.open_match(series, "%s · %s" % [prefix, label] if not label.is_empty() else prefix))
	parent.add_child(view)


static func _tournament_list(content: VBoxContainer, world: World, t: Tournament) -> void:
	var box: VBoxContainer = UiBuild.tile_box(content, "Platzierung" if t.done else "Teilnehmer", 0, true)
	var rows: Array[Dictionary] = []
	var order: Array[String] = t.placements()
	for i: int in order.size():
		var short: String = order[i]
		var team: Team = WorldQuery.current_team(world, short)
		var entry: Tournament.Entry = t.entry_of(short)
		rows.append({
			"_team": team, "_highlight": short == world.user_team,
			"place": i + 1 if t.done else UiFormat.NONE,
			"team": team.name if team != null else short,
			"league": entry.league_id if entry != null else "",
			"via": entry.label if entry != null else "",
		})
	var table := SortTable.new()
	table.setup(SortTable.cols([
		["place", "Platz", 50, "right", ""],
		["team", "Team", 0, "left", "", "team"],
		["league", "Liga", 70, "left", ""],
		["via", "Qualifiziert als", 160, "left", ""],
	]), rows)
	box.add_child(table)
	var items: Array[Dictionary] = WorldQuery.competition_series(t.engine, t)
	if items.is_empty():
		return
	var series_box: VBoxContainer = UiBuild.tile_box(content, "Serien", 0, true)
	var last_stage: String = ""
	for item: Dictionary in items:
		var stage_name: String = str(item["stage"]).get_slice(" · ", 0)
		if stage_name != last_stage:
			last_stage = stage_name
			series_box.add_child(UiBuild.label(stage_name, &"GroupLabel"))
		var label: String = "%s · %s" % [t.name, item["stage"]]
		series_box.add_child(series_row(world, item["series"], label, str(item["stage"]).trim_prefix(stage_name + " · ")))


# --- Gemeinsame Bausteine ------------------------------------------------------

## Umschalter "Baum / Liste" oben rechts; build(content, mode) füllt den Bereich
## darunter. Die Wahl merkt sich das Spiel (UiSettings, user://ui.cfg).
static func switchable(parent: Control, build: Callable) -> void:
	var bar := UiBuild.hbox(4)
	bar.add_child(UiBuild.spacer())
	bar.add_child(UiBuild.label("Ansicht", &"MutedLabel"))
	var content := UiBuild.vbox(16)
	var group := ButtonGroup.new()
	var mode: String = UiSettings.get_text(UiSettings.BRACKET_VIEW, "baum")
	for entry: Array in [["baum", "Baum"], ["liste", "Liste"]]:
		var b := UiBuild.button(str(entry[1]), &"SubTab")
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.set_pressed_no_signal(entry[0] == mode)
		var key: String = entry[0]
		b.pressed.connect(func() -> void:
			UiSettings.set_text(UiSettings.BRACKET_VIEW, key)
			UiBuild.clear(content)
			build.call(content, key))
		bar.add_child(b)
	parent.add_child(bar)
	parent.add_child(content)
	build.call(content, mode)


## Eine Serie als Zeile: Team A, Stand, Team B, Bo, Rundenname, Link aufs Match.
static func series_row(world: World, ser: Season.Series, label: String, round_text: String = "") -> HBoxContainer:
	var line := UiBuild.hbox(10)
	if not round_text.is_empty():
		var r := UiBuild.label(round_text, &"SmallMutedLabel")
		r.custom_minimum_size.x = 170
		line.add_child(r)
	var a: Control = team_link(world, ser.a)
	a.custom_minimum_size.x = 200
	line.add_child(a)
	var score := UiBuild.label("%d:%d" % [ser.wins_a, ser.wins_b])
	score.custom_minimum_size.x = 40
	score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_child(score)
	var b: Control = team_link(world, ser.b)
	b.custom_minimum_size.x = 200
	line.add_child(b)
	line.add_child(UiBuild.label("Bo%d" % ser.best_of, &"SmallMutedLabel"))
	if not ser.games.is_empty():
		var link := LinkButton.new()
		link.text = "Match"
		link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
		link.focus_mode = Control.FOCUS_NONE
		link.pressed.connect(App.open_match.bind(ser, label, 0))
		line.add_child(link)
	return line


## Team-Link mit Wappen über das Kürzel (aktueller Stand des Teams).
static func team_link(world: World, short: String) -> Control:
	var t: Team = WorldQuery.current_team(world, short)
	return GameLink.team_with_crest(t, 22) if t != null else UiBuild.label(short)
