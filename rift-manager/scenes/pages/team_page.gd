class_name TeamPage
extends VBoxContainer
## Teamseite (Adresse team/<Kürzel>, GDD 15.3, Plan UI2): Kopf mit Wappen, Liga, Vorstand,
## Budget und Reputation; Kader mit Startern und Ersatz, Chemistry, Coach, Saisonbilanz
## und Titel. Liest nur (WorldQuery).

const ROLE_ORDER: Array[String] = ["TOP", "JGL", "MID", "ADC", "SUP"]


func _init() -> void:
	add_theme_constant_override("separation", 16)


## Baut die Seite. Gibt den Titel zurück.
func open(world: World, short: String) -> String:
	var team: Team = WorldQuery.current_team(world, short)
	if team == null:
		add_child(UiBuild.label("Team „%s“ nicht gefunden." % short, &"MutedLabel"))
		return short
	var wl: World.WorldLeague = WorldQuery.league_of(world, short)
	_add_header(world, team, wl)
	var row := UiBuild.hbox(16)
	add_child(row)
	_add_season(row, world, team)
	_add_coach(row, team)
	_add_titles(row, world, team)
	var box: VBoxContainer = UiBuild.tile_box(self, "Kader (%d Spieler)" % team.players.size())
	box.add_child(squad_table(world, team))
	return team.name


func _add_header(world: World, team: Team, wl: World.WorldLeague) -> void:
	var head := UiBuild.hbox(24)
	var crest := TeamCrest.new()
	crest.setup(team.short, team.name, 96)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(crest)
	var info := UiBuild.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(info)
	var title := UiBuild.label(team.name, &"PageTitleLabel")
	info.add_child(title)
	var parts: PackedStringArray = [team.short, team.league, "Teamsprache " + UiBuild.language_name(team.language)]
	if team.short == App.state().user_team():
		parts.append("dein Team")
	info.add_child(UiBuild.label(" · ".join(parts), &"MutedLabel"))
	var grid: GridContainer = UiBuild.kv_grid()
	grid.columns = 4
	info.add_child(grid)
	PlayerPage.kv_tip(grid, "Vorstand", MarketRules.board_name(team.board) if not team.board.is_empty() else "–",
			"vorstand:" + team.board if Lexikon.has("vorstand:" + team.board) else "vorstand")
	PlayerPage.kv_tip(grid, "Budget", UiFormat.money_full(team.budget) if team.budget >= 0 else "–", "budget",
			("Das Konto ist im Minus: Der [[vorstand|Vorstand]] gleicht aus, und das Team muss sparen."
			if team.budget < 0 else "Der Kontostand des Teams. Sponsoren und Preisgeld kommen einmal im Jahr dazu, "
			+ "Gehälter gehen ab.") + " Wie viel für Gehälter da ist, sagt der [[gehaltsrahmen|Gehaltsrahmen]].")
	PlayerPage.kv_tip(grid, "Reputation", str(team.reputation) if team.reputation >= 0 else "–", "wert:REP",
			"Der Ruf von %s: %s. Er wächst mit guten Platzierungen und Titeln und lockt Sponsoren." % [
			team.short, TipText.reputation(team.reputation)],
			"Team-Reputation: nähert sich jedes Jahr um 30 % der Leistung an (Split-Platzierungen, Titel).")
	var tea_factor: float = TipText.chemistry_factor(team.chemistry)
	var tea_word: String = "verstärkt" if tea_factor > 1.02 else ("geschwächt" if tea_factor < 0.98 else "voll")
	PlayerPage.kv_tip(grid, "Chemistry", "%.0f" % team.chemistry, "chemistry",
			"%s ist %s: [[wert:TEA|Teamwork]] kommt im Fight %s an." % [team.short, TipText.chemistry(team.chemistry),
			tea_word] + " Ein neues Line-up braucht lange, um zusammenzuwachsen.",
			TipText.chemistry_calc(team.chemistry))
	PlayerPage.kv_tip(grid, "Team-Moral", "%+.2f" % team.morale, "team_moral", PlayerPage.morale_words(team),
			"Moral %+.2f zählt mit 0,5 in den [[zuschlag|Saisonform-Zuschlag]] jedes Spielers." % team.morale)
	var place: int = WorldQuery.table_place(world, team.short)
	UiBuild.kv(grid, "Tabellenplatz", "%d. von %d" % [place, wl.teams.size()] if place > 0 and wl != null else "–")

	var ovr_box := UiBuild.vbox(2)
	ovr_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ovr := UiBuild.label("%.1f" % team.overall())
	ovr.add_theme_font_size_override("font_size", 56)
	ovr.add_theme_color_override("font_color", StatBar.tier_color(team.overall()))
	if UiTheme.bold_font() != null:
		ovr.add_theme_font_override("font", UiTheme.bold_font())
	ovr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ovr_box.add_child(ovr)
	var caption := UiBuild.label("Team-OVR (Starter)", &"SmallMutedLabel")
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ovr_box.add_child(caption)
	var starters: PackedStringArray = []
	var best: Player = null
	var worst: Player = null
	for p: Player in team.starters():
		starters.append("%s %s" % [p.role, UiFormat.decimal(p.overall(), 1)])
		if best == null or p.overall() > best.overall():
			best = p
		if worst == null or p.overall() < worst.overall():
			worst = p
	var ovr_here: String = "Der Schnitt der fünf Starter."
	if best != null and worst != null:
		ovr_here += " Stärkster Starter ist %s (%s), am schwächsten besetzt ist %s mit %s." % [
				Lexikon.escape(best.display_name()), WorldQuery.ROLE_NAMES.get(best.role, best.role),
				WorldQuery.ROLE_NAMES.get(worst.role, worst.role), Lexikon.escape(worst.display_name())]
	Tooltips.attach_entry(ovr_box, "ovr", ovr_here, "Team-OVR = (%s) / 5 = %s" % [
			" + ".join(starters), UiFormat.decimal(team.overall(), 1)])
	head.add_child(ovr_box)
	add_child(UiBuild.panel(&"Tile", head))


func _add_season(parent: Control, world: World, team: Team) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Saisonbilanz", 300, true)
	var st: SeasonTeam = WorldQuery.season_team(world, team.short)
	if st == null:
		box.add_child(UiBuild.label("Noch keine Saison gespielt.", &"MutedLabel"))
		return
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	UiBuild.kv(grid, "Serien", "%d–%d" % [st.wins, st.losses])
	UiBuild.kv(grid, "Maps", "%d–%d" % [st.maps_won, st.maps_lost])
	var last: PackedStringArray = []
	for i: int in range(maxi(0, st.last.size() - 5), st.last.size()):
		last.append(st.last[i])
	UiBuild.kv(grid, "Letzte Serien", " ".join(last) if not last.is_empty() else "–")
	UiBuild.kv(grid, "Peaks / Crashouts", "%d / %d" % [st.peaks, st.crashouts])
	box.add_child(UiBuild.label("Laufende bzw. letzte Liga-Saison, reguläre Saison.", &"SmallMutedLabel"))


func _add_coach(parent: Control, team: Team) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Coach", 260, true)
	if team.coach == null:
		box.add_child(UiBuild.label("Kein Coach.", &"MutedLabel"))
		return
	box.add_child(UiBuild.label(team.coach.name))
	var grid: GridContainer = UiBuild.kv_grid()
	grid.columns = 4
	box.add_child(grid)
	var c: Coach = team.coach
	PlayerPage.kv_tip(grid, "DRA", str(c.drafting), "coach",
			"Drafting %d (%s): wie oft das Team im [[draft|Draft]] den besten Counter findet." % [c.drafting,
			TipText.coach_level(c.drafting)],
			"Counter-Chance im Draft 0,30 + 0,50 × %d / 100 = %s" % [c.drafting,
			UiFormat.decimal(0.30 + 0.50 * c.drafting / 100.0, 2)])
	PlayerPage.kv_tip(grid, "DEV", str(c.development), "coach",
			"Development %d (%s): wie schnell sich die Spieler im [[training|Training]] verbessern." % [c.development,
			TipText.coach_level(c.development)],
			"Training × (0,6 + 0,8 × %d / 100) = × %s" % [c.development,
			UiFormat.decimal(0.6 + 0.8 * c.development / 100.0, 2)])
	PlayerPage.kv_tip(grid, "MOT", str(c.motivation), "coach",
			"Motivation %d (%s): fängt Formeinbrüche ab, wenn es nicht läuft." % [c.motivation,
			TipText.coach_level(c.motivation)],
			"Formeinbrüche × (1 − 0,4 × %d / 100) = × %s" % [c.motivation,
			UiFormat.decimal(1.0 - 0.4 * c.motivation / 100.0, 2)])
	PlayerPage.kv_tip(grid, "TAC", str(c.tactics), "coach",
			"Tactics %d (%s): hilft dem Team im Midgame beim [[wert:MAC|Macro]]." % [c.tactics,
			TipText.coach_level(c.tactics)],
			"Team-Macro + (%d − 50) / 10 = %s" % [c.tactics, UiFormat.decimal((c.tactics - 50) / 10.0, 1)])
	PlayerPage.kv_tip(grid, "MAN", str(c.management), "coach",
			"Man-Management %d (%s): wie schnell das Team zusammenwächst ([[chemistry|Chemistry]])." % [c.management,
			TipText.coach_level(c.management)],
			"Chemistry-Wachstum × (0,8 + 0,4 × %d / 100) = × %s" % [c.management,
			UiFormat.decimal(0.8 + 0.4 * c.management / 100.0, 2)])


func _add_titles(parent: Control, world: World, team: Team) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Titel", 260, true)
	var titles: Array[String] = WorldQuery.team_titles(world, team.short)
	if titles.is_empty():
		box.add_child(UiBuild.label("Noch keine Titel.", &"MutedLabel"))
		return
	for t: String in titles:
		box.add_child(UiBuild.label(t))


## Sortierbare Kadertabelle eines Teams (auch für Kader › Kader). Standard-Sortierung
## nach Rolle, je Rolle der Starter zuerst.
static func squad_table(world: World, team: Team) -> SortTable:
	var wl: World.WorldLeague = WorldQuery.league_of(world, team.short)
	var region: String = wl.league.region if wl != null else ""
	var rows: Array[Dictionary] = []
	var games: Dictionary = world._season_games()
	var performance: Dictionary = world._season_performance()
	for p: Player in team.players:
		var starter: bool = team.is_starter(p)
		var detail: Dictionary = world.satisfaction_detail(p, games, performance)
		rows.append({
			"_player": p, "_team": team, "_region": region,
			"name": p.display_name(),
			"role": p.role,
			"_sort_role": ROLE_ORDER.find(p.role) * 2 + (0 if starter else 1),
			"status": "Starter" if starter else "Ersatz",
			"age": p.age,
			"ovr": p.overall(),
			"form": UiFormat.form(p),
			"_sort_form": p.form if p.has_form() else -1.0,
			"pot": WorldQuery.potential_stars(p.potential),
			"rep": p.reputation,
			"lang": p.languages[0] if not p.languages.is_empty() else "",
			"_sort_lang": p.english,
			"salary": p.contract.salary if p.contract != null else 0,
			"end": p.contract.end_year if p.contract != null else 0,
			"sat": MoraleText.value_text(p), "_sort_sat": p.satisfaction,
			"_color_sat": MoraleText.color(p), "_tip_sat": MoraleText.tip(p, detail),
		})
	var table := SortTable.new()
	table.setup(SortTable.cols([
		["name", "Spieler", 0, "left", "", "player"],
		["role", "Rolle", 56, "center", "", "role"],
		["status", "Status", 70, "left", ""],
		["age", "Alter", 50, "right", ""],
		["ovr", "OVR", 56, "right", "%.1f"],
		["form", "Form", 56, "right", ""],
		["pot", "Potential", 90, "center", "", "stars"],
		["rep", "REP", 50, "right", ""],
		["lang", "Sprachen", 120, "center", "", "lang"],
		["salary", "Gehalt", 100, "right", "", "money"],
		["end", "Vertrag bis", 90, "right", ""],
		["sat", "Zufriedenheit", 116, "right", ""],
	]), rows, "role", true)
	return table
