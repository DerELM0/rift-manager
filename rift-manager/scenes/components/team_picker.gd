class_name TeamPicker
extends VBoxContainer
## Auswahl von „dein Team“ (GM1): oben die Tier-1-Ligen als Reiter (Reihenfolge aus
## leagues.csv, mit Region), darunter die Teams der gewählten Liga als Karten mit Wappen,
## Name, Kader-OVR und Rang in der Liga, Vorstandsprofil, Budget und der Erwartung des
## Vorstands (GmRules.season_goals). Genau eine Karte ist gewählt.
## Benutzt im Hauptmenü (Neues Spiel, mit der Vorschau-Welt aus GameState) und nach dem Laden
## eines alten Spielstands ohne Team.
##
##   picker.show_world(world)
##   picker.team_selected.connect(...)

signal team_selected(short: String)

const CARD_SIZE: Vector2 = Vector2(350, 128)
const EXPECTATION_COLORS: Dictionary[String, Color] = {
	"Titelkandidat": UiPalette.WARN, "Playoffs": UiPalette.GOOD, "Mittelfeld": UiPalette.TEXT_MUTED,
}

var _world: World = null
var _group: ButtonGroup = null
var _league_group: ButtonGroup = null
var _selected: String = ""
var _league: String = ""
var _tabs: HFlowContainer = null
var _info: Label = null
var _cards: HFlowContainer = null


func _init() -> void:
	add_theme_constant_override("separation", 14)


## Kürzel des gewählten Teams (leer = noch keins).
func selected() -> String:
	return _selected


## Zeigt die Ligen einer Welt; die erste Liga ist offen, kein Team gewählt.
func show_world(world: World) -> void:
	UiBuild.clear(self)
	_world = world
	_selected = ""
	_league = ""
	_group = ButtonGroup.new()
	_league_group = ButtonGroup.new()
	if world == null:
		return
	add_child(UiBuild.label("Liga", &"SectionLabel"))
	_tabs = HFlowContainer.new()
	_tabs.add_theme_constant_override("h_separation", 6)
	_tabs.add_theme_constant_override("v_separation", 6)
	add_child(_tabs)
	var first: String = ""
	for wl: World.WorldLeague in world.leagues:
		if wl.league.tier != 1:
			continue
		var tab := UiBuild.button("%s · %s" % [wl.league.id, wl.league.region], &"AreaTab")
		tab.toggle_mode = true
		tab.icon = LeagueLogo.texture_of(wl.league.id)
		tab.add_theme_constant_override("icon_max_width", 26)
		tab.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		tab.button_group = _league_group
		tab.tooltip_text = "%s: %d Teams" % [wl.league.name, wl.teams.size()]
		tab.pressed.connect(_show_league.bind(wl.league.id))
		_tabs.add_child(tab)
		if first.is_empty():
			first = wl.league.id
			tab.button_pressed = true
	_info = UiBuild.label("", &"MutedLabel", true)
	add_child(_info)
	_cards = HFlowContainer.new()
	_cards.add_theme_constant_override("h_separation", 10)
	_cards.add_theme_constant_override("v_separation", 10)
	add_child(_cards)
	_show_league(first)


func _show_league(league_id: String) -> void:
	_league = league_id
	UiBuild.clear(_cards)
	var wl: World.WorldLeague = null
	for l: World.WorldLeague in _world.leagues:
		if l.league.id == league_id:
			wl = l
	if wl == null:
		return
	_info.text = ("%s · %d Teams, sortiert nach Kader-OVR. Die Erwartung des Vorstands folgt aus dem Rang "
			+ "des Kaders in der Liga; Vorstand und Budget sind die dieser Welt (Seed).") % [wl.league.name, wl.teams.size()]
	var teams: Array[Team] = wl.teams.duplicate()
	teams.sort_custom(func(a: Team, b: Team) -> bool: return a.overall() > b.overall())
	for team: Team in teams:
		_cards.add_child(_card(team))


func _card(team: Team) -> Button:
	var goals: Dictionary = GmRules.season_goals(_world, team.short)
	var card := Button.new()
	card.toggle_mode = true
	card.button_group = _group
	card.custom_minimum_size = CARD_SIZE
	card.button_pressed = team.short == _selected
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 12)
	card.add_child(margin)
	var row := UiBuild.hbox(14)
	margin.add_child(row)
	var crest := TeamCrest.new()
	crest.setup(team.short, team.name, 56)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crest)
	var text := UiBuild.vbox(3)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	var name_label := UiBuild.label(team.name)
	if UiTheme.bold_font() != null:
		name_label.add_theme_font_override("font", UiTheme.bold_font())
	name_label.add_theme_font_size_override("font_size", 16)
	# Name, rechts daneben klein das Liga-Logo mit Kürzel
	var name_row := UiBuild.hbox(6)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_row.add_child(name_label)
	name_row.add_child(LeagueLogo.create(team.league, 20))
	name_row.add_child(UiBuild.label(team.league, &"SmallMutedLabel"))
	text.add_child(name_row)
	text.add_child(UiBuild.label("Kader-OVR %s · Rang %d von %d" % [UiFormat.decimal(team.overall(), 1),
			int(goals.get("rang", 0)), int(goals.get("teams", 0))], &"SmallMutedLabel"))
	text.add_child(UiBuild.label("Vorstand: %s" % MarketRules.board_name(team.board), &"SmallMutedLabel"))
	text.add_child(UiBuild.label("Budget %s · %s" % [UiFormat.money_short(team.budget),
			UiBuild.language_name(team.language)], &"SmallMutedLabel"))
	var expectation: String = str(goals.get("erwartung", ""))
	var chip := UiBuild.label("Erwartung: " + expectation)
	chip.add_theme_color_override("font_color", EXPECTATION_COLORS.get(expectation, UiPalette.TEXT))
	text.add_child(chip)
	_ignore_mouse(margin)
	var tip: PackedStringArray = ["%s (%s), %s" % [team.name, team.short, team.league],
		"Vorstand %s: %s" % [MarketRules.board_name(team.board), " ".join(ClubPages.board_sentences(team.board).slice(0, 2))]]
	for g: Dictionary in goals.get("ziele", []):
		tip.append("Ziel %s: %s" % [g["titel"], g["text"]])
	card.tooltip_text = "\n".join(tip)
	card.toggled.connect(func(on: bool) -> void:
		if on:
			_selected = team.short
			team_selected.emit(team.short))
	return card


func _ignore_mouse(node: Node) -> void:
	if node is Control:
		(node as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for child: Node in node.get_children():
		_ignore_mouse(child)
