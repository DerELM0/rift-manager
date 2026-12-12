class_name TeamPicker
extends VBoxContainer
## Auswahl von „dein Team“: je Tier-1-Liga eine Zeile mit Teamkarten (Wappen-Platzhalter,
## Name, Team-OVR, Teamsprache, Coach). Genau eine Karte ist gewählt.
## Benutzt im Hauptmenü (Neues Spiel) und nach dem Laden eines alten Spielstands ohne Team.
##
##   picker.show_teams(Database.get_all_teams())     # neues Spiel
##   picker.show_teams(teams_der_welt)                # geladene Welt
##   picker.team_selected.connect(...)

signal team_selected(short: String)

const CARD_SIZE: Vector2 = Vector2(320, 70)

var _group: ButtonGroup = null
var _selected: String = ""


func _init() -> void:
	add_theme_constant_override("separation", 18)


## Kürzel des gewählten Teams (leer = noch keins).
func selected() -> String:
	return _selected


## Baut die Liste aus Teams (nur Tier 1), gruppiert nach Liga in der Reihenfolge aus
## leagues.csv.
func show_teams(teams: Array[Team]) -> void:
	UiBuild.clear(self)
	_group = ButtonGroup.new()
	_selected = ""
	var by_league: Dictionary[String, Array] = {}
	for team: Team in teams:
		if team.tier != 1:
			continue
		if not by_league.has(team.league):
			by_league[team.league] = []
		by_league[team.league].append(team)
	var order: Array[String] = []
	for league_def: League in Database.get_all_league_defs():
		if by_league.has(league_def.id) and not order.has(league_def.id):
			order.append(league_def.id)
	for league_id: String in by_league:
		if not order.has(league_id):
			order.append(league_id)
	for league_id: String in order:
		var league_teams: Array = by_league[league_id]
		league_teams.sort_custom(func(a: Team, b: Team) -> bool: return a.overall() > b.overall())
		add_child(UiBuild.label("%s · %d Teams" % [league_id, league_teams.size()], &"SectionLabel"))
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 10)
		flow.add_theme_constant_override("v_separation", 10)
		add_child(flow)
		for team: Team in league_teams:
			flow.add_child(_card(team))


func _card(team: Team) -> Button:
	var card := Button.new()
	card.toggle_mode = true
	card.button_group = _group
	card.custom_minimum_size = CARD_SIZE
	card.tooltip_text = "%s (%s), %s" % [team.name, team.short, team.league]
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 10)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var row := UiBuild.hbox(12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(row)
	var crest := TeamCrest.new()
	crest.setup(team.short, team.name, 46)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crest)
	var text := UiBuild.vbox(2)
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(text)
	var name_label := UiBuild.label(team.name)
	if UiTheme.bold_font() != null:
		name_label.add_theme_font_override("font", UiTheme.bold_font())
	text.add_child(name_label)
	var details: PackedStringArray = ["OVR %.1f" % team.overall(), UiBuild.language_name(team.language)]
	if team.coach != null:
		details.append("Coach " + team.coach.name)
	text.add_child(UiBuild.label(" · ".join(details), &"SmallMutedLabel"))
	for child: Node in [name_label, text.get_child(1)]:
		(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.toggled.connect(func(on: bool) -> void:
		if on:
			_selected = team.short
			team_selected.emit(team.short))
	return card
