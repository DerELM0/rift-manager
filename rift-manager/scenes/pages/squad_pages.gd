class_name SquadPages
extends RefCounted
## Kader › Aufstellung (seit GM2 bedienbar, wenn der Autopilot Aufstellung aus ist; Änderungen
## über GameState.set_lineup_player) und Portal › Kalender (nur Anzeige).


# --- Kader › Aufstellung ----------------------------------------------------------

static func lineup(parent: Control, world: World) -> void:
	var content := UiBuild.vbox(16)
	parent.add_child(content)
	_fill_lineup(content, world)


static func _fill_lineup(parent: Control, world: World) -> void:
	UiBuild.clear(parent)
	var team: Team = WorldQuery.current_team(world, world.user_team)
	if team == null:
		parent.add_child(UiBuild.label("Kein Team gewählt.", &"MutedLabel"))
		return
	var wl: World.WorldLeague = WorldQuery.league_of(world, team.short)
	var region: String = wl.league.region if wl != null else ""
	var import_max: int = wl.league.import_max if wl != null else 5
	var editable: bool = world.user_controls("aufstellung")
	var planned: Dictionary = world.planned_lineup()

	# Kopf: Team-OVR, Chemistry, Importplätze
	var info := UiBuild.hbox(16)
	parent.add_child(info)
	var head: VBoxContainer = UiBuild.tile_box(info, "Line-up", 380)
	head.add_child(GameLink.team_with_crest(team, 28))
	var grid: GridContainer = UiBuild.kv_grid()
	head.add_child(grid)
	PlayerPage.kv_tip(grid, "Team-OVR", UiFormat.decimal(team.overall(), 1), "ovr", "Der Schnitt der fünf Starter.")
	var factor: float = TipText.chemistry_factor(team.chemistry)
	PlayerPage.kv_tip(grid, "Chemistry", "%.0f (%s)" % [team.chemistry, TipText.chemistry(team.chemistry)], "chemistry",
			"Wie gut die fünf Starter eingespielt sind: [[wert:TEA|Teamwork]] kommt im Fight mit × %s an. "
			% UiFormat.decimal(factor, 2) + "Jeder neue Starter nach der Offseason kostet Chemistry, in jeder Offseason geht sie "
			+ "etwas zurück.", TipText.chemistry_calc(team.chemistry))
	var imports: Array[Player] = []
	for role: String in RiftSim.ROLES:
		var p: Player = _planned_player(team, planned, role)
		if p != null and not MarketRules.counts_as_resident(p, region):
			imports.append(p)
	var import_label := UiBuild.label("%d von %d belegt" % [imports.size(), import_max])
	import_label.add_theme_color_override("font_color", UiPalette.BAD if imports.size() > import_max
			else (UiPalette.WARN if imports.size() == import_max else UiPalette.TEXT))
	var ik := UiBuild.label("Importplätze", &"MutedLabel")
	grid.add_child(ik)
	grid.add_child(import_label)
	var names: PackedStringArray = []
	for p: Player in imports:
		names.append(Lexikon.escape(p.display_name()))
	for c: Label in [ik, import_label]:
		Tooltips.attach_entry(c, "importregel", "In der %s dürfen höchstens %d Starter Importspieler sein (ohne "
				% [team.league, import_max] + "[[residenz|Residenz]] in der Region). %s" % ("Importe im Line-up: "
				+ ", ".join(names) + "." if not names.is_empty() else "Das Line-up hat keine Importe."))
	var note: VBoxContainer = UiBuild.tile_box(info, "Wer stellt auf?", 420)
	if editable:
		note.add_child(UiBuild.label("Du. Deine Aufstellung gilt, bis du sie änderst, auch mitten in der Saison. Wer weniger "
				+ "spielt, wird mit der Zeit unzufriedener. Ist sie vor einer Serie ungültig, springt die KI für diese Serie "
				+ "ein und meldet sich im Posteingang.", &"MutedLabel", true))
		var problem: String = GmRules.lineup_problem(team, planned, region, import_max)
		if not problem.is_empty():
			var warn := UiBuild.label("⚠ " + problem, &"", true)
			warn.add_theme_color_override("font_color", UiPalette.BAD)
			note.add_child(warn)
	else:
		note.add_child(UiBuild.label("Die KI, weil der Autopilot Aufstellung an ist: vor jeder Serie je Rolle der stärkste "
				+ "Spieler nach Form und Overall, mit Rücksicht auf die Importregel. Zum Selbst-Aufstellen den Autopiloten "
				+ "ausschalten.", &"MutedLabel", true))
		note.add_child(GameLink.page("→ Einstellungen", "einstellungen"))

	# Je Rolle: Starter und Ersatz
	var roles := HFlowContainer.new()
	roles.add_theme_constant_override("h_separation", 12)
	roles.add_theme_constant_override("v_separation", 12)
	parent.add_child(roles)
	for role: String in RiftSim.ROLES:
		var box := UiBuild.vbox(6)
		var tile: PanelContainer = UiBuild.panel(&"Tile", box)
		tile.custom_minimum_size = Vector2(300, 0)
		roles.add_child(tile)
		var title := UiBuild.hbox(8)
		var badge := RoleBadge.new()
		badge.setup(role)
		title.add_child(badge)
		title.add_child(UiBuild.label(WorldQuery.ROLE_NAMES.get(role, role), &"SectionLabel"))
		box.add_child(title)
		var starter: Player = _planned_player(team, planned, role)
		if starter != null:
			box.add_child(_player_line(starter, team, region, true))
		else:
			var empty := UiBuild.label("unbesetzt")
			empty.add_theme_color_override("font_color", UiPalette.BAD)
			box.add_child(empty)
		var bench: Array[Player] = []
		for p: Player in team.players:
			if p.role == role and p != starter:
				bench.append(p)
		bench.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall())
		box.add_child(UiBuild.label("Ersatz", &"SmallMutedLabel"))
		if bench.is_empty():
			box.add_child(UiBuild.label("–", &"MutedLabel"))
		for p: Player in bench:
			box.add_child(_player_line(p, team, region, false))
			if editable:
				var put := UiBuild.button("%s aufstellen" % p.display_name(), &"", func() -> void:
					if App.state().set_lineup_player(role, p.nickname):
						_fill_lineup(parent, world))
				put.focus_mode = Control.FOCUS_NONE
				box.add_child(put)


## Spieler, der laut geplanter Aufstellung auf dieser Rolle startet, oder null.
static func _planned_player(team: Team, planned: Dictionary, role: String) -> Player:
	for p: Player in team.players:
		if p.role == role and p.nickname == str(planned.get(role, "")):
			return p
	return null


static func _player_line(p: Player, team: Team, region: String, starter: bool) -> HBoxContainer:
	var line := UiBuild.hbox(8)
	var link: GameLink = GameLink.player(p, team)
	link.custom_minimum_size.x = 130
	if starter and UiTheme.bold_font() != null:
		link.add_theme_font_override("font", UiTheme.bold_font())
	line.add_child(link)
	var ovr := UiBuild.label(UiFormat.decimal(p.overall(), 1))
	ovr.add_theme_color_override("font_color", StatBar.tier_color(p.overall()))
	ovr.custom_minimum_size.x = 40
	ovr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	line.add_child(ovr)
	var form := UiBuild.label("Form " + UiFormat.form(p), &"SmallMutedLabel")
	line.add_child(form)
	if not MarketRules.counts_as_resident(p, region):
		var imp := UiBuild.label("Import", &"SmallMutedLabel")
		imp.add_theme_color_override("font_color", UiPalette.WARN)
		imp.mouse_filter = Control.MOUSE_FILTER_PASS
		Tooltips.attach_entry(imp, "importregel", "%s zählt in dieser Region als Importspieler." % Lexikon.escape(
				p.display_name()))
		line.add_child(imp)
	return line


# --- Portal › Kalender ------------------------------------------------------------

## Wochen der Transferfenster im Jahr (0-basiert): {Woche: Name}.
static func transfer_weeks() -> Dictionary:
	var result: Dictionary = {}
	var start: int = 0
	for phase: Dictionary in World.PHASES:
		var weeks: int = int(phase["weeks"])
		match str(phase["id"]):
			"opener":
				result[start] = Terms.fill("kleines Transferfenster ({opener})")
			"mym":
				result[start + weeks - 1] = Terms.fill("kleines Transferfenster ({mym})")
			"offseason":
				for i: int in range(1, mini(5, weeks)):
					result[start + i] = "Hauptfenster, Transferrunde %d" % i
		start += weeks
	return result


static func calendar(parent: Control, world: World) -> void:
	var phase_colors: Dictionary = {"split": UiPalette.BG_HOVER, "tournament": UiPalette.accent_soft(0.35),
		"offseason": UiPalette.BORDER_STRONG}
	var windows: Dictionary = transfer_weeks()
	var box: VBoxContainer = UiBuild.tile_box(parent, "Jahr %d · Woche %d von %d" % [world.year, world.week + 1,
			World.weeks_per_year()])
	# Phasen als Leiste (Breite nach Wochen)
	var phases := HBoxContainer.new()
	phases.add_theme_constant_override("separation", 2)
	phases.custom_minimum_size = Vector2(1100, 44)
	box.add_child(phases)
	var current: int = world.phase_index()
	var start: int = 0
	for i: int in World.PHASES.size():
		var phase: Dictionary = World.PHASES[i]
		var kind: String = "offseason" if phase.get("offseason", false) else ("tournament" if phase.has("tournament")
				else "split")
		var cell := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = phase_colors[kind]
		style.set_corner_radius_all(4)
		if i == current:
			style.border_color = UiPalette.ACCENT
			style.set_border_width_all(2)
		cell.add_theme_stylebox_override("panel", style)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.size_flags_stretch_ratio = float(phase["weeks"])
		var label := UiBuild.label("%s\n%d %s" % [Terms.short_of(str(phase["id"])) if kind == "tournament" else phase["name"], phase["weeks"],
				"Wo." if int(phase["weeks"]) <= 2 else "Wochen"], &"SmallMutedLabel")
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		if kind == "tournament":
			# Turnier: Logo; bei wenigen Wochen ist für Text daneben kein Platz
			var mark := UiBuild.hbox(6)
			mark.alignment = BoxContainer.ALIGNMENT_CENTER
			var logo := LeagueLogo.create(str(phase["id"]), 24 if int(phase["weeks"]) < 2 else 36)
			logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mark.add_child(logo)
			if int(phase["weeks"]) >= 4:
				label.clip_text = false
				label.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
				mark.add_child(label)
			mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cell.add_child(mark)
		else:
			cell.add_child(label)
		cell.mouse_filter = Control.MOUSE_FILTER_PASS
		Tooltips.attach(cell, {"title": str(phase["name"]), "text": _phase_text(phase, start),
				"entry": _phase_entry(phase)})
		phases.add_child(cell)
		start += int(phase["weeks"])
	# Wochen als Kästchen
	var weeks := HBoxContainer.new()
	weeks.add_theme_constant_override("separation", 2)
	box.add_child(weeks)
	var w: int = 0
	for phase: Dictionary in World.PHASES:
		for k: int in int(phase["weeks"]):
			var cell := ColorRect.new()
			cell.custom_minimum_size = Vector2(0, 14)
			cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cell.color = UiPalette.ACCENT if w == world.week else (UiPalette.WARN if windows.has(w)
					else (UiPalette.BG_HOVER if w > world.week else Color(UiPalette.TEXT_MUTED, 0.45)))
			cell.mouse_filter = Control.MOUSE_FILTER_PASS
			var text: String = "Woche %d des Jahres: %s, Woche %d von %d.%s%s" % [w + 1, phase["name"], k + 1,
					int(phase["weeks"]), (" " + str(windows[w]) + ".") if windows.has(w) else "",
					" Diese Woche wird als Nächstes gespielt." if w == world.week else ""]
			Tooltips.attach(cell, {"text": text, "entry": "transferfenster" if windows.has(w) else "jahr"})
			weeks.add_child(cell)
			w += 1
	var legend := UiBuild.hbox(16)
	box.add_child(legend)
	for item: Array in [[UiPalette.ACCENT, "nächste Woche"], [UiPalette.WARN, "Transferfenster"],
			[Color(UiPalette.TEXT_MUTED, 0.45), "gespielt"], [UiPalette.BG_HOVER, "kommt noch"]]:
		var sw := ColorRect.new()
		sw.color = item[0]
		sw.custom_minimum_size = Vector2(12, 12)
		sw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pair := UiBuild.hbox(6)
		pair.add_child(sw)
		pair.add_child(UiBuild.label(item[1], &"SmallMutedLabel"))
		legend.add_child(pair)

	# Spielplan deines Teams: restliche Liga-Spiele und bisherige Ergebnisse des Jahres
	var row := UiBuild.hbox(16)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	parent.add_child(row)
	var games: VBoxContainer = UiBuild.tile_box(row, "Restlicher Spielplan", 560)
	games.get_parent().size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	for line: Control in upcoming_lines(world, world.user_team, 40):
		games.add_child(line)
	var played: VBoxContainer = UiBuild.tile_box(row, "Ergebnisse %d" % world.year, 560)
	for line: Control in result_lines(world, world.user_team):
		played.add_child(line)


## Bisherige Serien eines Teams im laufenden Jahr, je Wettbewerb (neuester zuerst) mit
## Ergebnis aus Sicht des Teams und Link zur Match-Seite.
static func result_lines(world: World, short: String) -> Array[Control]:
	var out: Array[Control] = []
	var groups: Array[String] = []
	var by_label: Dictionary = {}
	for item: Dictionary in WorldQuery.team_series_of_year(world, short):
		var label: String = item["label"]
		if not by_label.has(label):
			by_label[label] = []
			groups.append(label)
		(by_label[label] as Array).append(item)
	if groups.is_empty():
		out.append(UiBuild.label("In diesem Jahr noch keine Spiele.", &"MutedLabel"))
		return out
	groups.reverse()
	for label: String in groups:
		var items: Array = by_label[label]
		var wins: int = 0
		for item: Dictionary in items:
			wins += 1 if (item["series"] as Season.Series).winner == short else 0
		var group_head := UiBuild.hbox(8)
		for id: String in LeagueLogo.ids_in(label):
			group_head.add_child(LeagueLogo.create(id, 28))
		group_head.add_child(UiBuild.label("%s · %d–%d" % [label, wins, items.size() - wins], &"SectionLabel"))
		out.append(group_head)
		for k: int in range(items.size() - 1, -1, -1):
			var item: Dictionary = items[k]
			var ser: Season.Series = item["series"]
			var own_a: bool = item["side"] == "A"
			var won: bool = ser.winner == short
			var line := UiBuild.hbox(10)
			var stage := UiBuild.label(str(item["stage"]), &"MutedLabel")
			stage.custom_minimum_size.x = 280
			stage.clip_text = true
			stage.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			stage.mouse_filter = Control.MOUSE_FILTER_PASS
			Tooltips.attach(stage, {"text": "%s · %s" % [label, item["stage"]]})
			line.add_child(stage)
			var res := UiBuild.label("S" if won else "N")
			res.add_theme_color_override("font_color", UiPalette.GOOD if won else UiPalette.BAD)
			res.custom_minimum_size.x = 14
			line.add_child(res)
			var score := UiBuild.label("%d:%d" % [ser.wins_a if own_a else ser.wins_b, ser.wins_b if own_a else ser.wins_a])
			score.custom_minimum_size.x = 34
			line.add_child(score)
			line.add_child(UiBuild.label("gegen", &"SmallMutedLabel"))
			var opp: Team = WorldQuery.current_team(world, str(item["opponent"]))
			if opp != null:
				var crest: HBoxContainer = GameLink.team_with_crest(opp, 22)
				crest.custom_minimum_size.x = 190
				line.add_child(crest)
			else:
				line.add_child(UiBuild.label(str(item["opponent"])))
			var link := LinkButton.new()
			link.text = "Match"
			link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
			link.focus_mode = Control.FOCUS_NONE
			link.pressed.connect(App.open_match.bind(ser, "%s · %s" % [label, item["stage"]], 0))
			line.add_child(link)
			out.append(line)
	return out


## Text einer Phase für den Tooltip.
static func _phase_text(phase: Dictionary, start: int) -> String:
	var text: String = "Wochen %d–%d des Jahres." % [start + 1, start + int(phase["weeks"])]
	if phase.get("offseason", false):
		return text + " Woche 1: Bilanz, Alterung, Rücktritte, Verträge. Wochen 2–5: Hauptfenster mit einer " \
				+ "Transferrunde pro Woche. Woche 6: Fenster schließt, offene Rollen werden besetzt."
	if phase.has("tournament"):
		return text + " Internationales Turnier; die besten Teams der Ligen spielen, die anderen pausieren."
	return text + " Liga-Saison mit Playoffs am Ende."


static func _phase_entry(phase: Dictionary) -> String:
	if phase.get("offseason", false):
		return "offseason"
	if phase.has("tournament"):
		return str(phase["tournament"]) if Lexikon.has(str(phase["tournament"])) else "jahr"
	return "split"


## Kommende Spiele eines Teams aus dem Spielplan der laufenden Liga-Saison (Labels).
## Turnierspiele stehen erst nach der Auslosung fest und fehlen deshalb.
static func upcoming_lines(world: World, short: String, limit: int) -> Array[Control]:
	var out: Array[Control] = []
	var wl: World.WorldLeague = WorldQuery.league_of(world, short)
	if wl == null:
		out.append(UiBuild.label("Kein Team gewählt.", &"MutedLabel"))
		return out
	var s: Season = wl.season
	if s == null:
		var next: Dictionary = {}
		for i: int in range(world.phase_index() + 1, World.PHASES.size()):
			if int(World.PHASES[i].get("split", 0)) > 0:
				next = World.PHASES[i]
				break
		out.append(UiBuild.label("Gerade läuft keine Liga-Saison. %s" % ("Der Spielplan für %s erscheint zu Beginn des Splits."
				% next["name"] if not next.is_empty() else "Der nächste Split beginnt im neuen Jahr."), &"MutedLabel", true))
		return out
	var best_of: int = int(wl.format.get("bestOf", 1))
	var count: int = 0
	for i: int in range(s.week, s.weeks.size()):
		var week: Array = s.weeks[i]
		for day: Variant in week:
			for pair: Variant in day:
				var a: String = str(pair[0])
				var b: String = str(pair[1])
				if a != short and b != short:
					continue
				# Angehaltene Woche: schon gespielte Serien nicht noch einmal zeigen
				if i == s.week and s.week_open and _played_in_week(s.results[-1], a, b):
					continue
				var opponent: String = b if a == short else a
				var line := UiBuild.hbox(10)
				line.add_child(LeagueLogo.create(wl.id(), 22))
				line.add_child(UiBuild.label("%s · Woche %d" % [World.PHASES[world.phase_index()]["name"], i + 1],
						&"MutedLabel"))
				line.get_child(1).custom_minimum_size.x = 140
				line.add_child(UiBuild.label("gegen", &"SmallMutedLabel"))
				var opp: Team = WorldQuery.current_team(world, opponent)
				if opp != null:
					line.add_child(GameLink.team_with_crest(opp, 22))
					var place: int = WorldQuery.table_place(world, opponent)
					if place > 0:
						line.add_child(UiBuild.label("(%d. der Tabelle)" % place, &"SmallMutedLabel"))
				line.add_child(UiBuild.label("Bo%d" % best_of, &"SmallMutedLabel"))
				out.append(line)
				count += 1
				if count >= limit:
					return out
	if s.phase2_pending:
		out.append(UiBuild.label("Danach folgen die Runden 3–4 in Legend und Rise Group; die Paarungen stehen erst "
				+ "nach Runde 2 fest.", &"SmallMutedLabel", true))
	elif count == 0:
		out.append(UiBuild.label("Die reguläre Saison ist für %s vorbei. Playoff-Gegner stehen nach dem letzten Spieltag fest."
				% short, &"MutedLabel", true))
	else:
		out.append(UiBuild.label("Danach: Playoffs (Gegner stehen nach dem letzten Spieltag fest), dann Turniere nach "
				+ "der Auslosung.", &"SmallMutedLabel", true))
	return out


static func _played_in_week(week: Season.Week, a: String, b: String) -> bool:
	for day: Array in week.days:
		for sr: Season.Series in day:
			if sr.a == a and sr.b == b:
				return true
	return false
