class_name TrainingPages
extends RefCounted
## Kader › Training (GM2): Wochenfokus für „dein Team“ wählen (Werte aus training.csv, Änderung
## über GameState.set_training_focus) und Kader › Taktik (Platzhalter, ausgegraut).

const STAT_SHORT: Array[String] = ["Mechanics", "Laning", "Macro", "Teamwork", "Mental"]
## Taktik-Felder aus dem Ausblick (GDD 16.5); nur Anzeige.
const TACTICS: Array[Array] = [["Lane-Fokus", "Ausgeglichen"], ["Jungle-Stil", "Ausgeglichen"],
	["Objectives", "Nach Lage"], ["Siege", "Nach Lage"], ["Closing Out", "Nach Lage"]]


static func training(parent: Control, world: World) -> void:
	var content := UiBuild.vbox(16)
	parent.add_child(content)
	_fill_training(content, world)


## autopilot_off: Der Autopilot wurde gerade durch die Wahl ausgeschaltet (Hinweis zeigen).
static func _fill_training(parent: Control, world: World, autopilot_off: bool = false) -> void:
	UiBuild.clear(parent)
	var team: Team = WorldQuery.current_team(world, world.user_team)
	if team == null:
		parent.add_child(UiBuild.label("Kein Team gewählt.", &"MutedLabel"))
		return
	var editable: bool = world.user_controls("training")
	var current: String = world.training_focus()
	if autopilot_off:
		var notice := UiBuild.hbox(10)
		var notice_text := UiBuild.label("Autopilot Training ist jetzt aus. Dein Fokus gilt, bis du ihn änderst.")
		notice_text.add_theme_color_override("font_color", UiPalette.GOOD)
		notice.add_child(notice_text)
		notice.add_child(GameLink.page("→ Einstellungen", "einstellungen"))
		parent.add_child(notice)
	if editable:
		parent.add_child(UiBuild.label("Wähle, womit dein Team seine Trainingswochen verbringt. Der Wochenfokus gilt, bis du ihn "
				+ "änderst, und wirkt in jeder Woche, in der dein Team in einem Wettbewerb steht. Die Wirkung ist bewusst klein.",
				&"MutedLabel", true))
	else:
		var hint := UiBuild.hbox(10)
		hint.add_child(UiBuild.label("Autopilot Training ist an: Dein Team trainiert ausgewogen wie die KI-Teams. Wählst du "
				+ "einen Fokus, geht er automatisch aus.", &"MutedLabel"))
		hint.add_child(GameLink.page("→ Einstellungen", "einstellungen"))
		parent.add_child(hint)
	var cards := HFlowContainer.new()
	cards.add_theme_constant_override("h_separation", 12)
	cards.add_theme_constant_override("v_separation", 12)
	parent.add_child(cards)
	for def: Dictionary in TrainingRules.definitions():
		var chosen: bool = def["id"] == current
		var box := UiBuild.vbox(8)
		var tile: PanelContainer = UiBuild.panel(&"Tile", box)
		tile.custom_minimum_size = Vector2(300, 0)
		if chosen:
			UiBuild.accent_border(tile)
		cards.add_child(tile)
		box.add_child(UiBuild.label(str(def["name"]), &"SectionLabel"))
		var text := UiBuild.label(str(def["beschreibung"]), &"MutedLabel", true)
		text.custom_minimum_size = Vector2(270, 84)
		box.add_child(text)
		for line: Array in _effects(def):
			var l := UiBuild.label(line[0])
			l.add_theme_color_override("font_color", line[1])
			box.add_child(l)
		box.add_child(UiBuild.spacer())
		var pick := UiBuild.button("Aktueller Fokus" if chosen else "Wählen", &"", func() -> void:
			if App.state().set_training_focus(def["id"]):
				_fill_training(parent, world, not editable))
		pick.disabled = chosen
		pick.focus_mode = Control.FOCUS_NONE
		box.add_child(pick)
	_add_progress(parent, world, team)


## Wirkung eines Fokus in Worten: [[Text, Farbe], …].
static func _effects(def: Dictionary) -> Array[Array]:
	var up: PackedStringArray = []
	var down: PackedStringArray = []
	for i: int in STAT_SHORT.size():
		var f: float = float((def["werte"] as Array)[i])
		if f > 1.0:
			up.append(STAT_SHORT[i])
		elif f < 1.0:
			down.append(STAT_SHORT[i])
	var chem: float = float(def["chemie"])
	if chem > 1.0:
		up.append("Chemistry")
	elif chem < 1.0:
		down.append("Chemistry")
	var out: Array[Array] = []
	if float(def["erholung"]) > 0.0:
		out.append(["▲ Erholung von Formtiefs", UiPalette.GOOD])
	if not up.is_empty():
		out.append(["▲ " + ", ".join(up), UiPalette.GOOD])
	if down.size() >= 6:
		out.append(["▼ alles andere", UiPalette.BAD])
	elif not down.is_empty():
		out.append(["▼ " + ", ".join(down), UiPalette.BAD])
	if out.is_empty():
		out.append(["● keine Schwerpunkte", UiPalette.TEXT_MUTED])
	return out


## Entwicklung der Spieler seit Beginn des laufenden (oder letzten) Splits.
static func _add_progress(parent: Control, world: World, team: Team) -> void:
	var st: SeasonTeam = WorldQuery.season_team(world, team.short)
	var box: VBoxContainer = UiBuild.tile_box(parent, "Entwicklung im Split")
	if st == null:
		box.add_child(UiBuild.label("Noch kein Split gespielt.", &"MutedLabel"))
		return
	var rows: Array[Dictionary] = []
	for sp: SeasonPlayer in st.players:
		var p: Player = sp.player
		var gain: float = sp.ovr_gain()
		rows.append({"_player": p, "_team": team, "name": p.display_name(), "role": p.role, "age": p.age,
			"ovr": p.overall(), "gain": "%+.2f" % gain, "_sort_gain": gain,
			"_color_gain": UiPalette.GOOD if gain >= 0.05 else (UiPalette.BAD if gain <= -0.05 else UiPalette.TEXT_MUTED)})
	var table := SortTable.new()
	table.setup(SortTable.cols([["role", "Rolle", 60, "center", "", "role"], ["name", "Spieler", 0, "left", "", "player"],
		["age", "Alter", 60, "right", ""], ["ovr", "OVR", 60, "right", "%.1f"], ["gain", "Veränderung", 110, "right", ""]]),
		rows, "role", true)
	box.add_child(table)


## Taktik: Platzhalter ohne Wirkung.
static func tactics(parent: Control, _world: World) -> void:
	parent.add_child(UiBuild.label("Kommt später. Die Taktik hat noch keinen Einfluss auf die Spiele; dein Coach bereitet das "
			+ "Team vor. Hier legst du später fest, wie dein Team spielen soll.", &"MutedLabel", true))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 12)
	for entry: Array in TACTICS:
		grid.add_child(UiBuild.label(entry[0]))
		var pick := OptionButton.new()
		pick.add_item(entry[1])
		pick.disabled = true
		pick.focus_mode = Control.FOCUS_NONE
		pick.custom_minimum_size.x = 240
		grid.add_child(pick)
	var tile: PanelContainer = UiBuild.panel(&"Tile", grid)
	tile.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tile.modulate.a = 0.5
	parent.add_child(tile)
