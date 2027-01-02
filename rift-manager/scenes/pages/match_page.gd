class_name MatchPage
extends VBoxContainer
## Match-Seite im Spielrahmen (Adresse match/<nr>/<spiel>, Plan UI2c): Kopf mit dem
## echten Wettbewerb (z. B. "World Championship · Swiss Stage · Runde 2 · 1-0 · Bo1"), Teams als
## Links und Serienstand; darunter je Spiel eine aufklappbare Karte mit Kennzahlen,
## Goldverlauf pro Minute, Spielverlauf und Bewertungen (Spieler als Links).
## Zurück geht über den Rahmen. Der alte Match-Bildschirm bleibt unter „Entwicklung“.
## Liest nur.

const LOG_ENTRY_ROW: PackedScene = preload("res://scenes/components/log_entry_row.tscn")

var _world: World = null


func _init() -> void:
	add_theme_constant_override("separation", 16)


## Baut die Seite. Gibt den Titel zurück.
func open(world: World, series: Season.Series, label: String, expand_game: int) -> String:
	_world = world
	var team_a: Team = series.games[0].team_a if not series.games.is_empty() else null
	var team_b: Team = series.games[0].team_b if not series.games.is_empty() else null
	_add_header(series, label, team_a, team_b)
	for i: int in series.games.size():
		add_child(_game_card(series.games[i], i + 1, i == expand_game))
	return label


func _add_header(series: Season.Series, label: String, team_a: Team, team_b: Team) -> void:
	var box := UiBuild.vbox(10)
	box.add_child(UiBuild.label("%s · Bo%d" % [label, series.best_of], &"MutedLabel"))
	var row := UiBuild.hbox(24)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(_team_side(series.a, team_a, false, series.winner == series.a))
	var score := UiBuild.label("%d : %d" % [series.wins_a, series.wins_b])
	score.add_theme_font_size_override("font_size", 44)
	if UiTheme.bold_font() != null:
		score.add_theme_font_override("font", UiTheme.bold_font())
	row.add_child(score)
	row.add_child(_team_side(series.b, team_b, true, series.winner == series.b))
	box.add_child(row)
	var winner: Team = WorldQuery.current_team(_world, series.winner)
	var won := UiBuild.label("Sieger: %s" % (winner.name if winner != null else series.winner), &"MutedLabel")
	won.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(won)
	add_child(UiBuild.panel(&"Tile", box))


## Wappen und Name als Link; rechts gespiegelt. Farbe der Seite (A blau, B rot).
func _team_side(short: String, fallback: Team, mirrored: bool, winner: bool) -> Control:
	var t: Team = WorldQuery.current_team(_world, short)
	if t == null:
		t = fallback
	var side := UiBuild.hbox(12)
	side.custom_minimum_size.x = 340
	side.alignment = BoxContainer.ALIGNMENT_BEGIN if mirrored else BoxContainer.ALIGNMENT_END
	var crest := TeamCrest.new()
	crest.setup(t.short, t.name, 48)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var link: GameLink = GameLink.team(t)
	link.add_theme_font_size_override("font_size", 24)
	link.add_theme_color_override("font_color", get_theme_color("font_color",
			&"TeamBLabel" if mirrored else &"TeamALabel") if is_inside_tree() else (UiPalette.BAD if mirrored else UiPalette.ACCENT))
	if not winner:
		link.modulate = Color(1, 1, 1, 0.7)
	link.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if mirrored:
		side.add_child(crest)
		side.add_child(link)
	else:
		side.add_child(link)
		side.add_child(crest)
	return side


# --- Spiel-Karte ------------------------------------------------------------------

func _game_card(game: MatchResult, number: int, expanded: bool) -> PanelContainer:
	var box := UiBuild.vbox(12)
	var head := Button.new()
	head.flat = true
	head.toggle_mode = true
	head.focus_mode = Control.FOCUS_NONE
	head.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(head)
	var details := UiBuild.vbox(14)
	box.add_child(details)
	var built: Array[bool] = [false]
	var apply := func(on: bool) -> void:
		head.text = "%s  Spiel %d · Sieger %s · %d Min. · Kills %d : %d" % ["▾" if on else "▸", number,
				game.winner_team().short, game.duration, game.kills["A"], game.kills["B"]]
		details.visible = on
		if on and not built[0] and details.is_inside_tree():
			built[0] = true
			_fill_details(details, game)
	head.toggled.connect(apply)
	head.set_pressed_no_signal(expanded)
	var card: PanelContainer = UiBuild.panel(&"Tile", box)
	# Inhalt erst im Szenenbaum bauen (Log-Zeilen und Theme-Farben brauchen ihn)
	card.ready.connect(func() -> void: apply.call(head.button_pressed), CONNECT_ONE_SHOT)
	return card


func _fill_details(details: VBoxContainer, game: MatchResult) -> void:
	var a: Team = game.team_a
	var b: Team = game.team_b
	var facts := HFlowContainer.new()
	facts.add_theme_constant_override("h_separation", 8)
	facts.add_theme_constant_override("v_separation", 8)
	details.add_child(facts)
	for text: String in [
		"Sieg %s nach %d Minuten" % [game.winner_team().short, game.duration],
		"Kills %s %d : %d %s" % [a.short, game.kills["A"], game.kills["B"], b.short],
		"Gold @14: %s Vorsprung %s" % [UiFormat.thousands(absi(game.gold14)), (a if game.gold14 >= 0 else b).short],
		"MVP %s" % game.mvp,
		"Comps: %s %s (%d) · %s %s (%d)" % [a.short, game.draft["A"]["arch"], game.draft["A"]["score"],
				b.short, game.draft["B"]["arch"], game.draft["B"]["score"]],
		"Jungle: %s %s · %s %s" % [a.short, game.plans["A"], b.short, game.plans["B"]],
		"Drachen %d : %d" % [game.drakes["A"], game.drakes["B"]],
		"Gold %.1fk : %.1fk" % [game.team_gold["A"] / 1000.0, game.team_gold["B"] / 1000.0],
	]:
		facts.add_child(UiBuild.label(text, &"ChipLabel"))

	details.add_child(UiBuild.label("Goldverlauf", &"SectionLabel"))
	var graph := GoldGraph.new()
	graph.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	graph.setup(game.gold, a.short, b.short)
	details.add_child(graph)

	var columns := UiBuild.hbox(24)
	details.add_child(columns)
	var log_box := UiBuild.vbox(6)
	log_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_box.size_flags_stretch_ratio = 0.9
	log_box.add_child(UiBuild.label("Spielverlauf", &"SectionLabel"))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 380
	log_box.add_child(scroll)
	var log_list := UiBuild.vbox(2)
	log_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(log_list)
	columns.add_child(log_box)
	for entry: MatchResult.LogEntry in game.game_log:
		var row: LogEntryRow = LOG_ENTRY_ROW.instantiate()
		log_list.add_child(row)
		row.setup(entry)

	var ratings := UiBuild.vbox(12)
	ratings.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(ratings)
	_ratings(ratings, game, "A", a)
	_ratings(ratings, game, "B", b)


func _ratings(parent: VBoxContainer, game: MatchResult, side: String, team: Team) -> void:
	var current: Team = WorldQuery.current_team(_world, team.short)
	var title := UiBuild.hbox(8)
	title.add_child(GameLink.team_with_crest(current if current != null else team, 20))
	var tag := UiBuild.label("Seite %s" % ("blau" if side == "A" else "rot"), &"SmallMutedLabel")
	tag.add_theme_color_override("font_color", get_theme_color("font_color", &"TeamALabel" if side == "A" else &"TeamBLabel"))
	tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title.add_child(tag)
	parent.add_child(title)
	var rows: Array[Dictionary] = []
	var order: int = 0
	for r: MatchResult.PlayerRating in game.ratings.get(side, []):
		rows.append({
			"_player": r.player, "_team": current, "_highlight": r.name == game.mvp,
			"role": r.role, "_sort_role": order,
			"name": r.name + (" · MVP" if r.name == game.mvp else ""),
			"kda_text": "%d / %d / %d" % [r.kills, r.deaths, r.assists], "_sort_kda_text": r.kills,
			"kda": r.kda, "gold": "%.1fk" % (r.gold / 1000.0), "_sort_gold": r.gold, "grade": r.grade,
		})
		order += 1
	var table := SortTable.new()
	table.setup(SortTable.cols([
		["role", "Rolle", 56, "center", "", "role"],
		["name", "Spieler", 180, "left", "", "player"],
		["kda_text", "K / D / A", 90, "right", ""],
		["kda", "KDA", 56, "right", "%.1f"],
		["gold", "Gold", 64, "right", ""],
		["grade", "Note", 50, "right", ""],
	]), rows, "role", true)
	parent.add_child(table)
