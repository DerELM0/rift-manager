class_name PlayoffBracket
extends ScrollContainer
## Turnierbaum der Liga-Playoffs (Top 6 im Bo5) aus den vorhandenen Bausteinen
## BracketMatch und BracketLines, wie im Saison-Bildschirm: Viertelfinale (Platz 3
## gegen 6, 4 gegen 5), Halbfinale (Platz 1 gegen den schwächer gesetzten
## Viertelfinal-Sieger, Platz 2 gegen den anderen), Finale und Meister. Gespielte
## Paarungen sind klickbar und melden sich über series_pressed.
##
##   var bracket := PlayoffBracket.new()
##   bracket.setup(season)          # vor oder nach dem Einhängen
##   bracket.series_pressed.connect(...)

signal series_pressed(series: Season.Series, round_name: String)

const BRACKET_MATCH: PackedScene = preload("res://scenes/components/bracket_match.tscn")

var _season: Season = null
var _team_lookup: Callable = Callable()
var _lines: BracketLines = null
var _columns: HBoxContainer = null


func _init() -> void:
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var bracket := MarginContainer.new()
	bracket.add_theme_constant_override("margin_top", 4)
	bracket.add_theme_constant_override("margin_bottom", 8)
	add_child(bracket)
	_lines = BracketLines.new()
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bracket.add_child(_lines)
	_columns = HBoxContainer.new()
	_columns.add_theme_constant_override("separation", 48)
	_columns.sort_children.connect(_lines.queue_redraw)
	bracket.add_child(_columns)


## season: Liga-Saison. team_lookup(short) -> Team liefert die Teams zur Anzeige
## (leer = aus der Saison).
func setup(season: Season, team_lookup: Callable = Callable()) -> void:
	_season = season
	_team_lookup = team_lookup
	if is_node_ready():
		_build()


func _ready() -> void:
	if _season != null:
		_build()


func _build() -> void:
	UiBuild.clear(_columns)
	var seeds: Array[String] = _season.playoff_seeds()
	if seeds.size() < 6:
		return
	var played: int = 0 if _season.playoffs == null else _season.playoffs.rounds.size()
	var qf_winners: Array[String] = _season.semifinal_opponents()
	var quarters: Array[BracketMatch] = _column("Viertelfinale", 2)
	var semis: Array[BracketMatch] = _column("Halbfinale", 2)
	var finals: Array[BracketMatch] = _column("Finale", 1)
	_fill(quarters[0], seeds, seeds[2], seeds[5], "", "", _played(0, 0), "Viertelfinale")
	_fill(quarters[1], seeds, seeds[3], seeds[4], "", "", _played(0, 1), "Viertelfinale")
	_fill(semis[0], seeds, seeds[0], qf_winners[1] if qf_winners.size() == 2 else "", "",
			"Schwächerer VF-Sieger", _played(1, 0), "Halbfinale")
	_fill(semis[1], seeds, seeds[1], qf_winners[0] if qf_winners.size() == 2 else "", "",
			"Stärkerer VF-Sieger", _played(1, 1), "Halbfinale")
	var sf_1: Season.Series = _played(1, 0)
	var sf_2: Season.Series = _played(1, 1)
	_fill(finals[0], seeds, sf_1.winner if sf_1 != null else "", sf_2.winner if sf_2 != null else "",
			"Sieger HF 1", "Sieger HF 2", _played(2, 0), "Finale")
	var champion_box: PanelContainer = _champion_box(seeds)

	var connections: Array = []
	if played >= 1 and qf_winners.size() == 2:
		for i: int in 2:
			var semi: BracketMatch = semis[0] if _played(0, i).winner == qf_winners[1] else semis[1]
			connections.append([quarters[i], semi, true])
	else:
		for q: BracketMatch in quarters:
			for semi: BracketMatch in semis:
				connections.append([q, semi, false])
	for semi: BracketMatch in semis:
		connections.append([semi, finals[0], played >= 2])
	connections.append([finals[0], champion_box, played >= 3])
	_lines.set_connections(connections)


## Spalte mit Titel und count Paarungs-Boxen (eingehängt, damit sie ihr _ready haben).
func _column(title: String, count: int) -> Array[BracketMatch]:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_columns.add_child(column)
	column.add_child(UiBuild.label(title, &"MutedLabel"))
	var matches := VBoxContainer.new()
	matches.add_theme_constant_override("separation", 40)
	matches.alignment = BoxContainer.ALIGNMENT_CENTER
	matches.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(matches)
	var result: Array[BracketMatch] = []
	for i: int in count:
		var box: BracketMatch = BRACKET_MATCH.instantiate()
		matches.add_child(box)
		result.append(box)
	return result


func _champion_box(seeds: Array[String]) -> PanelContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_columns.add_child(column)
	column.add_child(UiBuild.label("Meister", &"MutedLabel"))
	var holder := VBoxContainer.new()
	holder.alignment = BoxContainer.ALIGNMENT_CENTER
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(holder)
	var box := PanelContainer.new()
	box.theme_type_variation = &"ChampionBox"
	box.custom_minimum_size = Vector2(180, 0)
	holder.add_child(box)
	var rows := UiBuild.vbox(2)
	box.add_child(rows)
	var champion: String = _season.playoffs.champion if _season.playoffs != null else ""
	var team: Team = _team(champion)
	rows.add_child(UiBuild.label(team.name if team != null else "?", &"ChampionLabel"))
	rows.add_child(UiBuild.label("#%d der Tabelle" % (seeds.find(champion) + 1) if team != null else "Noch offen",
			&"MutedLabel"))
	return box


func _played(round_index: int, series_index: int) -> Season.Series:
	var playoffs: Season.Playoffs = _season.playoffs
	if playoffs == null or round_index >= playoffs.rounds.size():
		return null
	var series: Array[Season.Series] = playoffs.rounds[round_index].series
	return series[series_index] if series_index < series.size() else null


func _fill(box: BracketMatch, seeds: Array[String], short_a: String, short_b: String,
		placeholder_a: String, placeholder_b: String, series: Season.Series, round_name: String) -> void:
	box.set_slot(false, seeds.find(short_a) + 1, _team(short_a), placeholder_a)
	box.set_slot(true, seeds.find(short_b) + 1, _team(short_b), placeholder_b)
	box.set_result(series)
	box.pressed.connect(func(s: Season.Series) -> void: series_pressed.emit(s, round_name))


func _team(short: String) -> Team:
	if short.is_empty():
		return null
	if _team_lookup.is_valid():
		var t: Team = _team_lookup.call(short)
		if t != null:
			return t
	var st: SeasonTeam = _season.get_team(short)
	return st.team if st != null else null
