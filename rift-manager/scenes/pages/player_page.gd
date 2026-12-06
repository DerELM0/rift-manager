class_name PlayerPage
extends VBoxContainer
## Spielerakte (Adresse spieler/<Gamertag>, GDD 15.3, Plan UI2): Kopf, Werte mit
## Liga-Mitte, Traits, Saisonform, Form der letzten 5, Saisonstatistik, Vertrag,
## Karriere und verdeckte Werte als Debug-Info. Liest nur (WorldQuery).


func _init() -> void:
	add_theme_constant_override("separation", 16)


## Baut die Seite für einen Gamertag. Gibt den Titel für die Oberleiste zurück.
func open(world: World, tag: String) -> String:
	var found: Dictionary = WorldQuery.find_player(world, tag)
	if found.is_empty():
		add_child(UiBuild.label("Spieler „%s“ nicht gefunden (zurückgetreten?)." % tag, &"MutedLabel"))
		_add_career(world, tag)
		return tag
	var p: Player = found["player"]
	var team: Team = found["team"]
	var wl: World.WorldLeague = found["league"]
	_add_header(world, p, team, found["region"])

	var row := UiBuild.hbox(16)
	add_child(row)
	var left := UiBuild.vbox(16)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(left)
	var right := UiBuild.vbox(16)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(right)
	_add_stats(left, world, p, wl)
	_add_traits(left, p)
	_add_contract(left, p)
	_add_season_form(right, world, p, team, wl)
	_add_recent(right, world, p, team)
	_add_season_stats(self, world, p, team)
	_add_career(world, tag, p, team)
	_add_debug(p)
	return p.display_name()


# --- Kopf -----------------------------------------------------------------------

func _add_header(world: World, p: Player, team: Team, region: String) -> void:
	var head := UiBuild.hbox(24)
	var color: Color = UiPalette.team_color(team.short, team.name) if team != null else UiPalette.BG_HOVER
	var portrait := TeamCrest.new()
	portrait.setup_custom(UiPalette.initials(p.display_name(), 2), color, 96, "Porträt folgt später")
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(portrait)

	var info := UiBuild.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	info.add_child(UiBuild.label(p.display_name(), &"PageTitleLabel"))
	var who: PackedStringArray = []
	if not p.real_name.is_empty():
		who.append(p.real_name)
	who.append("%d Jahre" % p.age)
	who.append(WorldQuery.status(p, team))
	var who_row := UiBuild.hbox(8)
	var badge := RoleBadge.new()
	badge.setup(p.role)
	who_row.add_child(badge)
	who_row.add_child(UiBuild.label(" · ".join(who), &"MutedLabel"))
	info.add_child(who_row)
	var team_row := UiBuild.hbox(10)
	if team != null:
		team_row.add_child(GameLink.team_with_crest(team, 24))
		team_row.add_child(UiBuild.label(team.league, &"MutedLabel"))
	else:
		team_row.add_child(UiBuild.label("Vereinslos", &"MutedLabel"))
	info.add_child(team_row)
	var langs: PackedStringArray = []
	for code: String in p.languages:
		langs.append(UiBuild.language_name(code))
	var origin := UiBuild.hbox(8)
	var native: String = p.languages[0] if not p.languages.is_empty() else ""
	var flag := FlagIcon.new()
	flag.setup(native, region)
	origin.add_child(flag)
	var land: String = UiFlags.country(native, region)
	origin.add_child(UiBuild.label("%s · Sprachen %s · Englisch %.0f" % [land if not land.is_empty() else region,
			", ".join(langs), p.english], &"MutedLabel"))
	info.add_child(origin)

	var ovr_box := UiBuild.vbox(2)
	ovr_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ovr := UiBuild.label("%.1f" % p.overall())
	ovr.add_theme_font_size_override("font_size", 56)
	ovr.add_theme_color_override("font_color", StatBar.tier_color(p.overall()))
	if UiTheme.bold_font() != null:
		ovr.add_theme_font_override("font", UiTheme.bold_font())
	ovr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ovr_box.add_child(ovr)
	var ovr_caption := UiBuild.label("OVR (%s)" % WorldQuery.ROLE_NAMES.get(p.role, p.role), &"SmallMutedLabel")
	ovr_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ovr_box.add_child(ovr_caption)
	head.add_child(ovr_box)

	var side := UiBuild.vbox(6)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var stars := Stars.new()
	stars.setup(WorldQuery.potential_stars(p.potential), "Schätzung, Scouting kommt später")
	side.add_child(UiBuild.label("Potential", &"SmallMutedLabel"))
	side.add_child(stars)
	side.add_child(UiBuild.label("Schätzung, Scouting kommt später", &"SmallMutedLabel"))
	side.add_child(UiBuild.label("Reputation %d" % p.reputation if p.reputation >= 0 else "Reputation –"))
	head.add_child(side)
	add_child(UiBuild.panel(&"Tile", head))


# --- Werte ------------------------------------------------------------------------

func _add_stats(parent: Control, world: World, p: Player, wl: World.WorldLeague) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Werte")
	var band: Dictionary = WorldQuery.league_band(world, wl, p.role)
	var stats: Array[float] = p.stats()
	var weights: Array = RiftSim.W.get(p.role, [])
	var key_min: float = _second_largest(weights)
	for i: int in 5:
		var bar := StatBar.new()
		var key: String = WorldQuery.STAT_KEYS[i]
		var b: Array = band.get(key, [-1.0, -1.0])
		var weight: float = float(weights[i]) if weights.size() == 5 else -1.0
		bar.setup(WorldQuery.STAT_NAMES[i], stats[i], float(b[0]), float(b[1]), weight,
				weight >= 0.0 and weight >= key_min)
		box.add_child(bar)
	var ovr_bar := StatBar.new()
	var ob: Array = band.get("OVR", [-1.0, -1.0])
	ovr_bar.reserve_weight = weights.size() == 5
	ovr_bar.setup("Overall", p.overall(), float(ob[0]), float(ob[1]))
	box.add_child(ovr_bar)
	var league_name: String = wl.league.id if wl != null else "–"
	box.add_child(UiBuild.label("×: Gewicht des Werts im OVR als %s; hervorgehoben die zwei wichtigsten "
			% WorldQuery.ROLE_NAMES.get(p.role, p.role) + "(bei Gleichstand beide). Graues Band: Liga-Mitte, die "
			+ "mittleren 50 %% der Starter auf %s in der %s." % [WorldQuery.ROLE_NAMES.get(p.role, p.role), league_name],
			&"SmallMutedLabel", true))


## Zweitgrößtes Gewicht (Schwelle für die zwei wichtigsten Werte).
static func _second_largest(weights: Array) -> float:
	var sorted: Array = weights.duplicate()
	sorted.sort()
	return float(sorted[sorted.size() - 2]) if sorted.size() >= 2 else 0.0


func _add_traits(parent: Control, p: Player) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Traits")
	if p.traits.is_empty():
		box.add_child(UiBuild.label("Keine Traits.", &"MutedLabel"))
		return
	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	box.add_child(flow)
	for trait_name: String in p.traits:
		var chip := TraitChip.new()
		chip.setup(trait_name)
		flow.add_child(chip)
	box.add_child(TraitChip.legend())


func _add_contract(parent: Control, p: Player) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Vertrag")
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	if p.contract != null:
		UiBuild.kv(grid, "Gehalt", UiFormat.money_full(p.contract.salary) + " / Jahr")
		UiBuild.kv(grid, "Laufzeit", "%d–%d" % [p.contract.start_year, p.contract.end_year])
		UiBuild.kv(grid, "Buyout", UiFormat.money_full(p.contract.buyout))
	else:
		UiBuild.kv(grid, "Vertrag", "keiner (vereinslos)")
	UiBuild.kv(grid, "Marktwert", UiFormat.money_full(int(MarketRules.market_value(p))))
	UiBuild.kv(grid, "Forderung", UiFormat.money_full(int(MarketRules.salary_demand(p))) + " / Jahr")
	UiBuild.kv(grid, "Erfolge", WorldQuery.honors_text(p))


# --- Saison -------------------------------------------------------------------------

func _add_season_form(parent: Control, world: World, p: Player, team: Team, wl: World.WorldLeague) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Saisonform")
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	UiBuild.kv(grid, "Spielerform", "%.1f (Mitte 71)" % p.form if p.has_form() else UiFormat.NONE + " (noch kein Spiel)")
	if team == null:
		UiBuild.kv(grid, "Team-Moral", "–")
		return
	UiBuild.kv(grid, "Team-Moral", "%+.2f" % team.morale)
	var span: float = 0.0
	var t: Tournament = WorldQuery.running_tournament(world)
	if wl != null and wl.season != null:
		span = float(wl.season.opt.get("formSpan", 0.0))
	elif t != null and t.engine != null and t.engine.get_team(team.short) != null:
		span = float(t.engine.opt.get("formSpan", 0.0))
	if span > 0.0:
		UiBuild.kv(grid, "Zuschlag", "%+.2f OVR (Spanne ±%.1f)" % [Season.season_form_bonus(p, team.morale, span), span])
	else:
		UiBuild.kv(grid, "Zuschlag", "– (gerade kein Wettbewerb)")


func _add_recent(parent: Control, world: World, p: Player, team: Team) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Form der letzten 5 Spiele")
	var groups: Array[Dictionary] = []
	if team != null:
		groups = WorldQuery.recent_series(world, p.display_name(), team.short, 5)
	var grades: Array[int] = []
	var total: float = 0.0
	for group: Dictionary in groups:
		for g: Dictionary in group["games"]:
			grades.append(int(g["grade"]))
			total += float(g["grade"])
	var curve := FormCurve.new()
	curve.setup(grades)
	box.add_child(curve)
	if grades.is_empty():
		box.add_child(UiBuild.label("In diesem Jahr noch keine Spiele.", &"MutedLabel"))
		box.add_child(UiBuild.label("Spiele früherer Jahre sind nicht gespeichert (nur die Statistik).",
				&"SmallMutedLabel", true))
		return
	box.add_child(UiBuild.label("Ø Note %.1f · ältestes Spiel zuerst (wie die Kurve)" % (total / grades.size()),
			&"MutedLabel"))
	var list := UiBuild.vbox(10)
	box.add_child(list)
	# gleiche Reihenfolge wie die Kurve: ältestes Spiel zuerst
	for group: Dictionary in groups:
		list.add_child(_series_block(world, group))
	box.add_child(UiBuild.label("Klick auf ein Spiel öffnet das Match (Gold-Verlauf, Ereignisse, Bewertungen). "
			+ "Spiele früherer Jahre sind nicht gespeichert.", &"SmallMutedLabel", true))


## Eine Serie: Kopf "Playoffs · Finale vs GFB · 2:3 · Bo5", darunter die Spiele des Spielers.
func _series_block(world: World, group: Dictionary) -> VBoxContainer:
	var ser: Season.Series = group["series"]
	var side: String = group["side"]
	var own: int = ser.wins_a if side == "A" else ser.wins_b
	var other: int = ser.wins_b if side == "A" else ser.wins_a
	var block := UiBuild.vbox(2)
	var head := UiBuild.hbox(6)
	head.add_child(UiBuild.label("%s · %s vs" % [group["label"], group["stage"]], &"SmallMutedLabel"))
	var opp: Team = WorldQuery.current_team(world, str(group["opponent"]))
	head.add_child(GameLink.team(opp, false) if opp != null else UiBuild.label(str(group["opponent"])))
	var score := UiBuild.label("%d:%d" % [own, other])
	score.add_theme_color_override("font_color", UiPalette.GOOD if own > other else UiPalette.BAD)
	head.add_child(score)
	head.add_child(UiBuild.label("Bo%d" % ser.best_of, &"SmallMutedLabel"))
	block.add_child(head)
	var title: String = "%s · %s" % [group["label"], group["stage"]]
	for g: Dictionary in group["games"]:
		var line := UiBuild.hbox(8)
		var game_index: int = int(g["index"])
		var link := LinkButton.new()
		link.text = "Spiel %d" % (game_index + 1)
		link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
		link.focus_mode = Control.FOCUS_NONE
		link.tooltip_text = "Match öffnen"
		link.pressed.connect(App.open_match.bind(ser, title, game_index))
		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 14)
		margin.add_child(link)
		margin.custom_minimum_size.x = 84
		line.add_child(margin)
		var result := UiBuild.label("Sieg" if g["won"] else "Niederlage", &"SmallMutedLabel")
		result.add_theme_color_override("font_color", UiPalette.GOOD if g["won"] else UiPalette.BAD)
		result.custom_minimum_size.x = 90
		line.add_child(result)
		line.add_child(UiBuild.label("Note", &"SmallMutedLabel"))
		var grade := UiBuild.label(str(g["grade"]) + (" · MVP" if g.get("mvp", false) else ""))
		grade.add_theme_color_override("font_color", FormCurve.grade_color(float(g["grade"])))
		line.add_child(grade)
		block.add_child(line)
	return block


func _add_season_stats(parent: Control, world: World, p: Player, team: Team) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Saisonstatistik %d" % world.year)
	var lines: Array[Dictionary] = []
	if team != null:
		lines = WorldQuery.season_lines(world, p.display_name(), team.short)
	if lines.is_empty():
		box.add_child(UiBuild.label("In diesem Jahr noch keine Spiele.", &"MutedLabel"))
		return
	var rows: Array[Dictionary] = []
	for l: Dictionary in lines:
		var kda: float = float(l["kills"] + l["assists"]) / maxi(1, int(l["deaths"]))
		rows.append({"label": l["label"], "games": l["games"], "k": l["kills"], "d": l["deaths"],
				"a": l["assists"], "kda": kda, "avg": l["avg"], "mvps": l["mvps"]})
	var table := SortTable.new()
	table.setup(SortTable.cols([["label", "Wettbewerb", 0, "left", ""], ["games", "Spiele", 80, "right", ""],
			["k", "K", 60, "right", ""], ["d", "D", 60, "right", ""], ["a", "A", 60, "right", ""],
			["kda", "KDA", 80, "right", "%.2f"], ["avg", "Ø Note", 90, "right", "%.1f"],
			["mvps", "MVPs", 70, "right", ""]]), rows)
	box.add_child(table)


# --- Karriere, Debug ----------------------------------------------------------------

func _add_career(world: World, tag: String, p: Player = null, team: Team = null) -> void:
	var box: VBoxContainer = UiBuild.tile_box(self, "Karriere")
	var career: Array[Dictionary] = WorldQuery.career(world, tag)
	if p != null:
		career.append({"year": world.year, "team": (team.short if team != null else "") + " (aktuell)",
				"age": p.age, "ovr": p.overall(), "stats": p.stats()})
	if career.is_empty():
		box.add_child(UiBuild.label("Noch keine abgeschlossene Saison (die Chronik entsteht in der Offseason).",
				&"MutedLabel", true))
		return
	var rows: Array[Dictionary] = []
	for c: Dictionary in career:
		var stats: Array = c["stats"]
		var team_text: String = str(c["team"])
		if team_text.is_empty() or team_text.begins_with(" "):
			team_text = "vereinslos" + team_text
		var row: Dictionary = {"year": c["year"], "team": team_text,
				"age": c["age"], "ovr": c["ovr"]}
		for i: int in 5:
			row[WorldQuery.STAT_KEYS[i]] = stats[i]
		rows.append(row)
	var spec: Array = [["year", "Jahr", 80, "left", ""], ["team", "Team", 0, "left", ""], ["age", "Alter", 70, "right", ""],
			["ovr", "OVR", 80, "right", "%.1f"]]
	for key: String in WorldQuery.STAT_KEYS:
		spec.append([key, key, 70, "right", "%.1f"])
	var table := SortTable.new()
	table.setup(SortTable.cols(spec), rows, "year", true)
	box.add_child(table)
	box.add_child(UiBuild.label("Werte vor der Alterung am Jahresende (Chronik); die letzte Zeile ist der aktuelle Stand.",
			&"SmallMutedLabel"))


func _add_debug(p: Player) -> void:
	var box: VBoxContainer = UiBuild.tile_box(self, "Debug: verdeckte Werte")
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	UiBuild.kv(grid, "Professionalität (PRO)", str(p.professionalism))
	UiBuild.kv(grid, "Charisma (CHA)", str(p.charisma))
	UiBuild.kv(grid, "Potential (genau)", str(p.potential))
	box.add_child(UiBuild.label("Nur zum Testen sichtbar; später über Scouting als Spanne.", &"SmallMutedLabel"))

