class_name InboxPage
extends VBoxContainer
## Posteingang (Adresse portal/nachrichten/<filter>, GM1): Nachrichten aus World.inbox.
## Oben offene Pflicht-Entscheidungen, darunter die übrigen, neueste zuerst. Filter: alle,
## ungelesen, Pflicht und je Nachrichtentyp (GmRules.NACHRICHT_NAMEN). Eine Nachricht
## klappt beim Klick auf und gilt dann als gelesen (GameState.mark_read); Links öffnen
## Teamseite, Spielerakte oder eine Seite des Spielrahmens.
##
## Links einer Nachricht: "team:<Kürzel>", "spieler:<Gamertag>", "seite:<Adresse>".

const FILTERS: Array[Array] = [["alle", "Alle"], ["ungelesen", "Ungelesen"], ["pflicht", "Pflicht"]]

var _world: World = null


func _init() -> void:
	add_theme_constant_override("separation", 14)


func open(world: World, filter: String) -> void:
	_world = world
	if filter.is_empty():
		filter = "alle"
	var state := App.state()
	var head := UiBuild.hbox(12)
	head.add_child(UiBuild.label("Nachrichten", &"PageTitleLabel"))
	var counts := UiBuild.label("%d Nachrichten · %d ungelesen" % [world.inbox.size(), state.unread_count()], &"MutedLabel")
	counts.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(counts)
	head.add_child(UiBuild.spacer())
	var all_read := UiBuild.button("Alle als gelesen markieren", &"", func() -> void:
		state.mark_all_read()
		UiBuild.clear(self)
		open(world, filter))
	all_read.disabled = state.unread_count() == 0
	head.add_child(all_read)
	add_child(head)
	add_child(_filter_row(filter))

	var open_ids: Array[int] = world.open_mandatory()
	var shown: int = 0
	if not open_ids.is_empty() and (filter == "alle" or filter == "pflicht" or filter == "ungelesen"):
		add_child(UiBuild.label("Offene Pflicht-Entscheidungen", &"SectionLabel"))
		add_child(UiBuild.label("Solange eine offen ist, hält „Weiter bis Phasenende“ an (Einstellung). Nach der "
				+ "Frist entscheidet der Autopilot.", &"SmallMutedLabel", true))
		for i: int in open_ids:
			add_child(_message_row(i, true))
			shown += 1
	var rest: Array[int] = []
	for i: int in range(world.inbox.size() - 1, -1, -1):
		if open_ids.has(i):
			continue
		var msg: Dictionary = world.inbox[i]
		var ok: bool = true
		match filter:
			"ungelesen":
				ok = not bool(msg.get("gelesen", false))
			"pflicht":
				ok = bool(msg.get("pflicht", false))
			"alle":
				ok = true
			_:
				ok = str(msg.get("typ", "")) == filter
		if ok:
			rest.append(i)
	if not rest.is_empty():
		if shown > 0:
			add_child(UiBuild.label("Weitere Nachrichten", &"SectionLabel"))
		for i: int in rest:
			add_child(_message_row(i, false))
			shown += 1
	if shown == 0:
		add_child(UiBuild.panel(&"Tile", UiBuild.label("Keine Nachrichten für diesen Filter.", &"MutedLabel")))


func _filter_row(filter: String) -> HBoxContainer:
	var row := UiBuild.hbox(4)
	var group := ButtonGroup.new()
	var entries: Array[Array] = FILTERS.duplicate()
	var types: Array[String] = []
	for msg: Dictionary in _world.inbox:
		var typ: String = str(msg.get("typ", ""))
		if not types.has(typ):
			types.append(typ)
	for typ: String in GmRules.NACHRICHT_NAMEN:
		if types.has(typ):
			entries.append([typ, GmRules.NACHRICHT_NAMEN[typ]])
	for typ: String in types:
		if not GmRules.NACHRICHT_NAMEN.has(typ):
			entries.append([typ, typ])
	for e: Array in entries:
		var b := UiBuild.button(str(e[1]), &"SubTab")
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.set_pressed_no_signal(e[0] == filter)
		b.pressed.connect(App.open.bind("portal/nachrichten/" + str(e[0])))
		row.add_child(b)
	return row


## Eine Nachricht: Kopfzeile (Punkt für ungelesen, Titel, Typ, Datum, Frist) zum Aufklappen,
## darunter Text und Links. Pflicht-Entscheidungen sind farbig umrandet und offen.
func _message_row(index: int, mandatory_open: bool) -> PanelContainer:
	var msg: Dictionary = _world.inbox[index]
	var unread: bool = not bool(msg.get("gelesen", false))
	var box := UiBuild.vbox(8)
	var panel := UiBuild.panel(&"Tile", box)
	if mandatory_open:
		UiBuild.accent_border(panel)
	var header := Button.new()
	header.flat = true
	header.focus_mode = Control.FOCUS_NONE
	header.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	header.custom_minimum_size.y = 30
	var hrow := UiBuild.hbox(10)
	hrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	header.add_child(hrow)
	var dot := UiBuild.label("●" if unread else "○")
	dot.add_theme_color_override("font_color", UiPalette.ACCENT if unread else UiPalette.TEXT_MUTED)
	hrow.add_child(dot)
	var title := UiBuild.label(str(msg.get("titel", "")))
	if unread and UiTheme.bold_font() != null:
		title.add_theme_font_override("font", UiTheme.bold_font())
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	hrow.add_child(title)
	# Logos der Ligen und Turniere, um die es geht (höchstens drei)
	for id: String in LeagueLogo.ids_in("%s\n%s" % [msg.get("titel", ""), msg.get("text", "")]).slice(0, 3):
		hrow.add_child(LeagueLogo.create(id, 24))
	var typ: String = str(msg.get("typ", ""))
	hrow.add_child(UiBuild.label(GmRules.NACHRICHT_NAMEN.get(typ, typ), &"SmallMutedLabel"))
	if bool(msg.get("pflicht", false)):
		var tag := UiBuild.label("Pflicht", &"SmallMutedLabel")
		tag.add_theme_color_override("font_color", UiPalette.WARN)
		hrow.add_child(tag)
	var deadline: int = int(msg.get("frist", -1))
	if mandatory_open and deadline >= 0:
		var left: int = deadline - GmRules.absolute_week(_world.year, _world.week)
		hrow.add_child(UiBuild.label("Frist: %s" % ("diese Woche" if left <= 0 else "%d Woche(n)" % left), &"SmallMutedLabel"))
	hrow.add_child(UiBuild.label("Woche %d · %d" % [int(msg.get("woche", 0)) + 1, int(msg.get("jahr", 0))], &"SmallMutedLabel"))
	for child: Node in hrow.get_children():
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(header)

	var details := UiBuild.vbox(8)
	details.visible = unread or mandatory_open
	box.add_child(details)
	var text := UiBuild.label(str(msg.get("text", "")), &"", true)
	text.custom_minimum_size.x = 640
	details.add_child(text)
	var links: Array = msg.get("links", [])
	if not links.is_empty():
		var lrow := UiBuild.hbox(16)
		for l: Variant in links:
			var link: Control = _link(str(l))
			if link != null:
				lrow.add_child(link)
		details.add_child(lrow)
	header.pressed.connect(func() -> void:
		details.visible = not details.visible
		if unread:
			App.state().mark_read(index)
			unread = false
			dot.text = "○"
			dot.add_theme_color_override("font_color", UiPalette.TEXT_MUTED)
			title.remove_theme_font_override("font"))
	return panel


func _link(spec: String) -> Control:
	var kind: String = spec.get_slice(":", 0)
	var value: String = spec.substr(kind.length() + 1)
	match kind:
		"team":
			var t: Team = WorldQuery.current_team(_world, value)
			return GameLink.team_with_crest(t, 22) if t != null else GameLink.team_short(value, value)
		"spieler":
			return GameLink.player_tag(value)
		"seite":
			return GameLink.page("→ " + _page_name(value), value)
	return null


static func _page_name(route: String) -> String:
	var names: Dictionary = {"verein/vorstand": "Vorstand", "portal/kalender": "Kalender",
		"kader/aufstellung": "Aufstellung", "kader/kader": "Kader", "kader/training": "Training", "verein/finanzen": "Finanzen"}
	return names.get(route, route)
