class_name BracketView
extends VBoxContainer
## Zeigt eine Turnier-Stufe (BracketStage oder SwissStage) als Spalten je Runde.
## Double Elimination getrennt nach Upper Bracket, Lower Bracket und Grand Final,
## Swiss als Spalten je Runde, darin nach Bilanz gruppiert (Plan UI2c). Gespielte Paarungen sind klickbar
## (BracketMatch) und melden sich über series_pressed.
## Wiederverwendbar für alle Bausteine; Look über die Theme-Varianten von
## BracketMatch ("BracketBox") und die Label-Varianten GroupLabel / MutedLabel.

signal series_pressed(series: Season.Series, label: String)

const BRACKET_MATCH: PackedScene = preload("res://scenes/components/bracket_match.tscn")
## Überschriften der Bereiche in Spielreihenfolge.
const SECTIONS: Array[Array] = [
	["ko", ""], ["upper", "Upper Bracket"], ["lower", "Lower Bracket"], ["final", "Grand Final"],
	["swiss", ""],
]

var _labels: Dictionary = {}  # Season.Series -> Anzeigename der Paarung


## Baut die Ansicht neu auf. tournament liefert die Teams (Namen) zur Anzeige.
## Die Ansicht muss dabei schon im Szenenbaum hängen.
func setup(stage: TournamentStage, tournament: Tournament) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	_labels.clear()
	var matches: Array[TournamentMatch] = stage.all_matches()
	for section: Array in SECTIONS:
		var in_section: Array[TournamentMatch] = []
		for m: TournamentMatch in matches:
			if m.bracket == section[0] and not m.is_bye():
				in_section.append(m)
		if in_section.is_empty():
			continue
		if not str(section[1]).is_empty():
			var title := Label.new()
			title.text = section[1]
			title.theme_type_variation = &"GroupLabel"
			add_child(title)
		_add_columns(in_section, stage, tournament)


## Eine Zeile mit einer Spalte je Runde. Alles wird zuerst eingehängt und dann
## gefüllt, weil die Paarungs-Boxen (BracketMatch) ihr _ready brauchen.
func _add_columns(matches: Array[TournamentMatch], stage: TournamentStage, tournament: Tournament) -> void:
	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	scroll.add_child(row)
	var rounds: Array[int] = []
	for m: TournamentMatch in matches:
		if not rounds.has(m.round_number):
			rounds.append(m.round_number)
	rounds.sort()
	for r: int in rounds:
		var column := VBoxContainer.new()
		column.add_theme_constant_override("separation", 8)
		column.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(column)
		var header := Label.new()
		header.theme_type_variation = &"MutedLabel"
		column.add_child(header)
		var in_round: Array[TournamentMatch] = []
		for m: TournamentMatch in matches:
			if m.round_number == r:
				in_round.append(m)
		# Swiss: nach Bilanz gruppiert (beste zuerst), je Gruppe eine kleine Überschrift
		var swiss: bool = not in_round.is_empty() and in_round[0].bracket == "swiss"
		if swiss:
			in_round.sort_custom(func(x: TournamentMatch, y: TournamentMatch) -> bool:
				var rx: Vector2i = _record(x)
				var ry: Vector2i = _record(y)
				return rx.x > ry.x or (rx.x == ry.x and (rx.y < ry.y or (rx.y == ry.y and x.id < y.id))))
		var last_record: String = ""
		for m: TournamentMatch in in_round:
			header.text = _round_title(m)
			if swiss:
				var rec: Vector2i = _record(m)
				var record_text: String = "Bilanz %d-%d" % [rec.x, rec.y]
				if record_text != last_record:
					last_record = record_text
					var group := Label.new()
					group.text = record_text
					group.theme_type_variation = &"GroupLabel"
					column.add_child(group)
			var box: BracketMatch = BRACKET_MATCH.instantiate()
			column.add_child(box)
			_fill(box, m, stage, tournament)
			if m.series != null:
				_labels[m.series] = m.label
			box.pressed.connect(_on_box_pressed)


## Bilanz einer Swiss-Paarung vor dem Spiel aus dem Namen ("Runde 3 · 1-1" -> (1, 1)).
static func _record(m: TournamentMatch) -> Vector2i:
	var text: String = m.label.get_slice("·", 1).strip_edges() if m.label.contains("·") else ""
	if not text.contains("-"):
		return Vector2i(0, 0)
	return Vector2i(int(text.get_slice("-", 0)), int(text.get_slice("-", 1)))


## Spaltentitel: Rundenname ohne Bilanz (Swiss: "Runde 2").
static func _round_title(m: TournamentMatch) -> String:
	if m.bracket == "swiss":
		return "Runde %d" % m.round_number
	return m.label


func _fill(box: BracketMatch, m: TournamentMatch, stage: TournamentStage, tournament: Tournament) -> void:
	for slot_b: bool in [false, true]:
		var short: String = m.team_b if slot_b else m.team_a
		var src: Dictionary = m.src_b if slot_b else m.src_a
		var team: Team = tournament.get_team(short) if not short.is_empty() and short != TournamentMatch.BYE else null
		box.set_slot(slot_b, stage.seeds.find(short) + 1 if team != null else 0, team,
				_placeholder(src, stage))
	box.set_result(m.series)
	if m.bracket == "swiss" and m.series == null:
		box.tooltip_text = m.label


## Text für ein noch offenes Team, z. B. "Sieger Upper Runde 1".
static func _placeholder(src: Dictionary, stage: TournamentStage) -> String:
	var kind: String = str(src.get("kind", ""))
	var ref: int = int(src.get("ref", -1))
	if kind == "seed":
		return "#%d" % (ref + 1)
	var matches: Array[TournamentMatch] = stage.all_matches()
	if ref < 0 or ref >= matches.size():
		return "offen"
	return ("Sieger " if kind == "winner" else "Verlierer ") + matches[ref].label


func _on_box_pressed(series: Season.Series) -> void:
	series_pressed.emit(series, str(_labels.get(series, "")))
