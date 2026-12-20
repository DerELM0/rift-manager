class_name WorldLeagueCard
extends PanelContainer
## Kompakte Karte einer Liga im Welt-Bildschirm: aktueller Split, Top der Tabelle,
## Meister der bisherigen Splits. Der Button meldet über open_requested, dass die
## Liga im Saison-Bildschirm gezeigt werden soll.
## Layout und Texte in world_league_card.tscn, Farben im Theme.

signal open_requested(league_id: String)

## Wie viele Tabellenplätze die Karte zeigt (die Playoff-Plätze).
const TABLE_ROWS: int = 6

@onready var _name_label: Label = %NameLabel
@onready var _region_chip: Label = %RegionChip
@onready var _status_label: Label = %StatusLabel
@onready var _table_rows: VBoxContainer = %TableRows
@onready var _champions_label: Label = %ChampionsLabel
@onready var _open_button: Button = %OpenButton
@onready var _budget_label: Label = %BudgetLabel

var _league_id: String = ""
var _has_season: bool = false
var _locked: bool = false


func setup(world: World, wl: World.WorldLeague) -> void:
	_league_id = wl.id()
	_name_label.text = wl.league.name
	_region_chip.text = wl.league.region
	_status_label.text = _status_text(world, wl)

	for child: Node in _table_rows.get_children():
		_table_rows.remove_child(child)
		child.queue_free()
	var season: Season = wl.latest_season()
	if season == null:
		_add_table_line("Noch kein Split gespielt (%d Teams)." % wl.teams.size(), true)
	else:
		var table: Array[SeasonTeam] = season.standings()
		for i: int in mini(TABLE_ROWS, table.size()):
			var t: SeasonTeam = table[i]
			_add_table_line("%d.  %s  %d-%d  (%d:%d)" % [i + 1, t.team.name, t.wins, t.losses,
					t.maps_won, t.maps_lost], false)

	var champions: PackedStringArray = []
	for split: int in range(1, 4):
		var r: World.SplitRecord = wl.record_for(world.year, split)
		champions.append("S%d %s" % [split, r.champion_name if r != null else "–"])
	var text: String = "Meister %d: %s" % [world.year, " · ".join(champions)]
	# Im neuen Jahr (noch kein Split gespielt) auch die Meister des Vorjahres zeigen
	if wl.record_for(world.year, 1) == null and wl.record_for(world.year - 1, 3) != null:
		var last_year: PackedStringArray = []
		for split: int in range(1, 4):
			var r: World.SplitRecord = wl.record_for(world.year - 1, split)
			last_year.append("S%d %s" % [split, r.champion_name if r != null else "–"])
		text += "\nMeister %d: %s" % [world.year - 1, " · ".join(last_year)]
	_champions_label.text = text
	var budgets: PackedStringArray = []
	for team: Team in wl.teams:
		if team.budget >= 0:
			budgets.append("%s %s" % [team.short, SeasonFormat.money(team.budget)])
	_budget_label.text = ("Budget: " + " · ".join(budgets)) if not budgets.is_empty() else ""
	_budget_label.visible = not budgets.is_empty()
	_has_season = season != null
	_open_button.disabled = _locked or not _has_season


## Sperrt den Button, solange die Welt im Hintergrund rechnet.
func set_locked(locked: bool) -> void:
	_locked = locked
	_open_button.disabled = _locked or not _has_season


func _status_text(world: World, wl: World.WorldLeague) -> String:
	var s: Season = wl.season
	if s == null:
		var split: int = int(world.current_phase()["split"])
		if split > 0 and wl.record_for(world.year, split) != null:
			return "Split %d abgeschlossen, Meister %s" % [split, wl.record_for(world.year, split).champion_name]
		return "Pause (%s)" % world.current_phase()["name"]
	var split_text: String = "Split %d · %s · Bo%d" % [int(world.current_phase()["split"]),
			wl.format.get("name", ""), int(wl.format.get("bestOf", 1))]
	if s.is_format_mode():
		split_text = "Split %d · %s" % [int(world.current_phase()["split"]), wl.format.get("name", "")]
	if not s.regular_done():
		return "%s · Spielwoche %d von %d" % [split_text, s.week, s.total_weeks()]
	if s.is_format_mode():
		if s.bracket == null or s.bracket.stages.is_empty():
			return "%s · %s steht an" % [split_text, str((s.format().get("stages", [{}]) as Array)[0].get("name", "Playoffs"))]
		return "%s · %s läuft" % [split_text, s.bracket.stages[s.bracket.stage_index].name]
	var next_round: int = s.next_playoff_round()
	if next_round >= 0:
		return "%s · Playoffs: %s steht an" % [split_text, Season.PLAYOFF_ROUND_NAMES[next_round]]
	return split_text


func _add_table_line(text: String, muted: bool) -> void:
	var label := Label.new()
	label.text = text
	if muted:
		label.theme_type_variation = &"MutedLabel"
	_table_rows.add_child(label)


func _on_open_button_pressed() -> void:
	open_requested.emit(_league_id)
