class_name PrematchPage
extends VBoxContainer
## Vor-Spiel-Bildschirm (Adresse vorspiel, GM2): Vor jeder eigenen Serie hält „Weiter“ hier an
## (Einstellung „Vor eigenen Spielen anhalten“). Zeigt Wettbewerb, Stufe und Bo-Format, beide
## Teams mit Werten, die Aufstellungen Rolle gegen Rolle mit OVR und Form und Warnungen
## (GmRules.match_warnings). Die eigene Aufstellung ist hier direkt änderbar; „Spielen“ spielt
## die Serie und läuft bis zum nächsten Halt weiter (GameState.play_match).

const NAME_WIDTH: int = 230
const VALUE_WIDTH: int = 56

var _world: World = null


func _init() -> void:
	add_theme_constant_override("separation", 14)


func open(world: World) -> void:
	_world = world
	UiBuild.clear(self)
	var m: Dictionary = world.open_match()
	var own: Team = world.user_team_now()
	if m.is_empty() or own == null:
		add_child(UiBuild.label("Vor dem Spiel", &"PageTitleLabel"))
		add_child(UiBuild.label("Gerade wartet keine Serie deines Teams. „Weiter“ hält vor der nächsten an.", &"MutedLabel"))
		return
	var opponent: Team = WorldQuery.current_team(world, str(m["b"]) if m["a"] == world.user_team else str(m["a"]))
	add_child(_header(m, own, opponent))
	var row := UiBuild.hbox(14)
	add_child(row)
	row.add_child(_lineups(own, opponent, int(m["import_max"])))
	var side := UiBuild.vbox(14)
	row.add_child(side)
	_add_warnings(side, int(m["import_max"]))
	_add_week(side)
	_add_actions(side)


## Kopf: eigenes Team, Wettbewerb und Format, Gegner.
func _header(m: Dictionary, own: Team, opponent: Team) -> Control:
	var line := UiBuild.hbox(24)
	line.alignment = BoxContainer.ALIGNMENT_CENTER
	line.add_child(_team_head(own, true))
	var center := UiBuild.vbox(2)
	center.custom_minimum_size.x = 340
	center.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for part: Array in [["%s" % m["wettbewerb"], &"SectionLabel"], ["Best of %d" % int(m["bo"]), &"PageTitleLabel"],
			[str(m["stufe"]), &"MutedLabel"]]:
		var l := UiBuild.label(part[0], part[1])
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		center.add_child(l)
	line.add_child(center)
	line.add_child(_team_head(opponent, false))
	return UiBuild.panel(&"Tile", line)


func _team_head(t: Team, own: bool) -> Control:
	var text := UiBuild.vbox(2)
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var link: GameLink = GameLink.team(t)
	link.add_theme_font_size_override("font_size", 19)
	link.size_flags_horizontal = Control.SIZE_SHRINK_END if own else Control.SIZE_SHRINK_BEGIN
	text.add_child(link)
	var place: int = WorldQuery.table_place(_world, t.short)
	var bits: PackedStringArray = []
	var st: SeasonTeam = WorldQuery.season_team(_world, t.short)
	if place > 0 and st != null and st.wins + st.losses > 0:
		bits.append("%d. der %s" % [place, t.league])
	bits.append("OVR " + UiFormat.decimal(t.overall(), 1))
	if own:
		bits.append("Chemistry %.0f" % t.chemistry)
	var info := UiBuild.label(" · ".join(bits), &"MutedLabel")
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if own else HORIZONTAL_ALIGNMENT_LEFT
	info.mouse_filter = Control.MOUSE_FILTER_PASS
	Tooltips.attach_entry(info, "chemistry" if own else "ovr", "Dein Team ist %s (Chemistry %.0f)." % [
			TipText.chemistry(t.chemistry), t.chemistry] if own else "Der Schnitt der fünf Starter von %s."
			% Lexikon.escape(t.name))
	text.add_child(info)
	var crest := TeamCrest.new()
	crest.setup(t.short, t.name, 72)
	var line := UiBuild.hbox(14)
	line.custom_minimum_size.x = 420
	line.alignment = BoxContainer.ALIGNMENT_END if own else BoxContainer.ALIGNMENT_BEGIN
	for c: Control in ([text, crest] if own else [crest, text]):
		line.add_child(c)
	return line


## Aufstellungen Rolle gegen Rolle: links du (Auswahl, wenn es Ersatz gibt), rechts der Gegner.
func _lineups(own: Team, opponent: Team, import_max: int) -> Control:
	var box := UiBuild.vbox(8)
	box.add_child(UiBuild.label("Aufstellungen", &"SectionLabel"))
	var editable: bool = _world.user_controls("aufstellung")
	var planned: Dictionary = _world.planned_lineup()
	var region: String = _world.region_of_user()
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for head: Array in [[own.short, HORIZONTAL_ALIGNMENT_LEFT], ["OVR", HORIZONTAL_ALIGNMENT_RIGHT],
			["Form", HORIZONTAL_ALIGNMENT_RIGHT], ["", HORIZONTAL_ALIGNMENT_CENTER], ["Form", HORIZONTAL_ALIGNMENT_LEFT],
			["OVR", HORIZONTAL_ALIGNMENT_LEFT], [opponent.short, HORIZONTAL_ALIGNMENT_LEFT]]:
		var l := UiBuild.label(head[0], &"SmallMutedLabel")
		l.horizontal_alignment = head[1]
		grid.add_child(l)
	for role: String in RiftSim.ROLES:
		var p: Player = SquadPages._planned_player(own, planned, role)
		var q: Player = opponent.get_player(role)
		grid.add_child(_own_cell(own, role, p, region, import_max, editable))
		grid.add_child(_ovr(p, HORIZONTAL_ALIGNMENT_RIGHT))
		grid.add_child(_form(p, HORIZONTAL_ALIGNMENT_RIGHT))
		var badge := RoleBadge.new()
		badge.setup(role)
		badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		grid.add_child(badge)
		grid.add_child(_form(q, HORIZONTAL_ALIGNMENT_LEFT))
		grid.add_child(_ovr(q, HORIZONTAL_ALIGNMENT_LEFT))
		if q != null:
			var link: GameLink = GameLink.player(q, opponent)
			link.custom_minimum_size.x = 170
			link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			grid.add_child(link)
		else:
			grid.add_child(UiBuild.label("–", &"MutedLabel"))
	var note: String = "Änderungen gelten ab dieser Serie, bis du sie wieder änderst." if editable \
			else "Autopilot Aufstellung ist an: Die KI stellt für dich auf."
	box.add_child(UiBuild.label(note, &"SmallMutedLabel"))
	return UiBuild.panel(&"Tile", box)


## Eigener Spieler: mit Ersatz auf der Rolle eine Auswahl, sonst der Name als Link.
func _own_cell(own: Team, role: String, starter: Player, region: String, import_max: int, editable: bool) -> Control:
	var options: Array[Player] = []
	for p: Player in own.players:
		if p.role == role:
			options.append(p)
	if not editable or (options.size() < 2 and starter != null):
		if starter == null:
			return UiBuild.label("unbesetzt", &"MutedLabel")
		var link: GameLink = GameLink.player(starter, own)
		link.custom_minimum_size.x = NAME_WIDTH
		return link
	options.sort_custom(func(a: Player, b: Player) -> bool: return a.overall() > b.overall())
	var pick := OptionButton.new()
	pick.custom_minimum_size.x = NAME_WIDTH
	pick.focus_mode = Control.FOCUS_NONE
	pick.fit_to_longest_item = false
	if starter == null:
		pick.add_item("unbesetzt")
		pick.set_item_metadata(0, "")
	for p: Player in options:
		var text: String = "%s · OVR %s · Form %s" % [p.display_name(), UiFormat.decimal(p.overall(), 1), UiFormat.form(p)]
		if import_max >= 0 and not MarketRules.counts_as_resident(p, region):
			text += " · Import"
		pick.add_item(p.display_name() if p == starter else text)
		pick.set_item_metadata(pick.item_count - 1, p.nickname)
		if p == starter:
			pick.select(pick.item_count - 1)
	pick.item_selected.connect(func(index: int) -> void:
		if App.state().set_lineup_player(role, str(pick.get_item_metadata(index))):
			open.call_deferred(_world))
	return pick


static func _ovr(p: Player, align: HorizontalAlignment) -> Label:
	var l := UiBuild.label(UiFormat.decimal(p.overall(), 1) if p != null else "–")
	if p != null:
		l.add_theme_color_override("font_color", StatBar.tier_color(p.overall()))
	l.custom_minimum_size.x = VALUE_WIDTH
	l.horizontal_alignment = align
	return l


static func _form(p: Player, align: HorizontalAlignment) -> Label:
	var l := UiBuild.label(UiFormat.form(p).replace(".", ",") if p != null else "–")
	if p != null and p.has_form() and p.form <= MoraleRules.param("warnung_form", 61.0):
		l.add_theme_color_override("font_color", UiPalette.BAD)
	l.custom_minimum_size.x = VALUE_WIDTH
	l.horizontal_alignment = align
	return l


func _add_warnings(parent: Control, import_max: int) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Warnungen", 420)
	var warnings: Array[Dictionary] = GmRules.match_warnings(_world, import_max)
	if warnings.is_empty():
		box.add_child(UiBuild.label("Keine. Das Team ist bereit.", &"MutedLabel"))
	for w: Dictionary in warnings:
		var line := UiBuild.hbox(6)
		var mark := UiBuild.label("⚠")
		mark.add_theme_color_override("font_color", UiPalette.WARN if w["art"] == "form" or w["art"] == "zufriedenheit"
				else UiPalette.BAD)
		mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		line.add_child(mark)
		if not str(w["spieler"]).is_empty():
			line.add_child(GameLink.player_tag(str(w["spieler"])))
			line.add_child(UiBuild.label(str(w["text"])))
		else:
			var text := UiBuild.label(str(w["text"]), &"", true)
			text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			line.add_child(text)
		box.add_child(line)


## Schon gespielte eigene Serien dieser Woche.
func _add_week(parent: Control) -> void:
	if _world.week_results.is_empty():
		return
	var box: VBoxContainer = UiBuild.tile_box(parent, "Diese Woche", 420)
	for r: Dictionary in _world.week_results:
		var won: bool = int(r["siege"]) > int(r["niederlagen"])
		var l := UiBuild.label("%s %d:%d gegen %s" % ["Sieg" if won else "Niederlage", int(r["siege"]),
				int(r["niederlagen"]), GmRules.team_name(_world, str(r["gegner"]))])
		l.add_theme_color_override("font_color", UiPalette.GOOD if won else UiPalette.BAD)
		box.add_child(l)


func _add_actions(parent: Control) -> void:
	var play := UiBuild.button("Spielen", &"WeiterButton", func() -> void: App.state().play_match())
	play.focus_mode = Control.FOCUS_NONE
	play.custom_minimum_size = Vector2(420, 48)
	parent.add_child(play)
	var rest := UiBuild.button("Rest der Woche ohne Halt", &"", func() -> void: App.state().play_match(false))
	rest.focus_mode = Control.FOCUS_NONE
	rest.tooltip_text = "Spielt alle Serien dieser Woche mit der aktuellen Aufstellung."
	parent.add_child(rest)
	var links := UiBuild.hbox(18)
	links.add_child(GameLink.page("→ Aufstellung", "kader/aufstellung"))
	links.add_child(GameLink.page("→ Training", "kader/training"))
	links.add_child(GameLink.page("→ Einstellungen", "einstellungen"))
	parent.add_child(links)
