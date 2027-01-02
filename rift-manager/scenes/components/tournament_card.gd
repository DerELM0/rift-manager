class_name TournamentCard
extends PanelContainer
## Karte eines internationalen Turniers im Welt-Bildschirm: Teilnehmer, jede Stufe
## (Gruppen nebeneinander, K.-o.-Baum) und der Sieger. Klick auf eine gespielte
## Paarung meldet sich über series_pressed.
## Layout in tournament_card.tscn, Farben im Theme.
## setup() erst aufrufen, wenn die Karte im Szenenbaum hängt (die Paarungs-Boxen
## brauchen ihr _ready).

signal series_pressed(tournament: Tournament, series: Season.Series, label: String)

@onready var _title_label: Label = %TitleLabel
@onready var _status_chip: Label = %StatusChip
@onready var _format_label: Label = %FormatLabel
@onready var _entries_label: Label = %EntriesLabel
@onready var _stages_box: VBoxContainer = %StagesBox
@onready var _champion_label: Label = %ChampionLabel

var _tournament: Tournament = null


func setup(t: Tournament) -> void:
	_tournament = t
	_title_label.text = "%s %d" % [t.name, t.year]
	_status_chip.text = t.status_text()
	_format_label.text = str(t.preset.get("note", ""))
	# Steigen manche später ein (Mid-Year Masters, World Championship), die Teilnehmer nach Einstiegsstufe zeigen.
	var configs: Array = t.preset.get("stages", [])
	var lines: PackedStringArray = []
	for index: int in configs.size():
		var entries: PackedStringArray = []
		for e: Tournament.Entry in t.entries:
			if e.stage == index:
				entries.append("%s (%s)" % [e.name, e.label])
		if entries.is_empty():
			continue
		var stage_name: String = str((configs[index] as Dictionary).get("name", ""))
		var prefix: String = "Teilnehmer" if index == 0 and lines.is_empty() and entries.size() == t.entries.size() \
				else "Ab %s" % stage_name
		lines.append("%s: %s" % [prefix, ", ".join(entries)])
	_entries_label.text = "\n".join(lines)

	for child: Node in _stages_box.get_children():
		_stages_box.remove_child(child)
		child.queue_free()
	for stage: TournamentStage in t.stages:
		var title := Label.new()
		title.text = stage.name
		title.theme_type_variation = &"SectionLabel"
		_stages_box.add_child(title)
		if stage is GroupStage:
			var flow := HFlowContainer.new()
			flow.add_theme_constant_override("h_separation", 32)
			flow.add_theme_constant_override("v_separation", 16)
			_stages_box.add_child(flow)
			for g: TournamentStage in (stage as GroupStage).groups:
				var box := VBoxContainer.new()
				var group_title := Label.new()
				var advancing: Array[String] = g.advancing()
				group_title.text = g.name
				if not advancing.is_empty():
					var names: PackedStringArray = []
					for short: String in advancing:
						var team: Team = t.get_team(short)
						names.append(team.name if team != null else short)
					group_title.text += " · weiter: " + ", ".join(names)
				group_title.theme_type_variation = &"GroupLabel"
				flow.add_child(box)
				box.add_child(group_title)
				_add_view(g, box)
		else:
			_add_view(stage, _stages_box)

	if t.done:
		var text: String = "Sieger: %s (%s) · Finalist: %s (%s)" % [_team_name(t.champion), t.champion_region(),
				_team_name(t.runner_up()), t.runner_up_region()]
		var semis: Array[String] = t.semifinalists()
		if t.id == "worlds" and not semis.is_empty():
			var names: PackedStringArray = []
			for short: String in semis:
				names.append(_team_name(short))
			text += " · Halbfinale: " + ", ".join(names)
		_champion_label.text = text
		_champion_label.visible = true
	else:
		_champion_label.visible = false


func _team_name(short: String) -> String:
	var team: Team = _tournament.get_team(short)
	return team.name if team != null else short


## Hängt eine BracketView für die Stufe an parent (erst einhängen, dann füllen).
func _add_view(stage: TournamentStage, parent: Control) -> void:
	var view := BracketView.new()
	view.add_theme_constant_override("separation", 8)
	parent.add_child(view)
	view.setup(stage, _tournament)
	view.series_pressed.connect(_on_series_pressed.bind(stage))


func _on_series_pressed(series: Season.Series, label: String, stage: TournamentStage) -> void:
	series_pressed.emit(_tournament, series, "%s · %s" % [stage.name, label])
