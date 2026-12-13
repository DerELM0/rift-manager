class_name ListPages
extends RefCounted
## Listen-Seiten des Spielrahmens (Plan UI2): Kader deines Teams und Vereinslose
## (Wettbewerbe: CompetitionPages und LeaguePage). Jede Funktion baut die Seite in einen
## Container und liest nur. Spieler- und Teamnamen sind Links.


## Kader › Kader: sortierbare Tabelle deines Teams.
static func squad(parent: Control, world: World) -> void:
	var short: String = world.user_team
	var team: Team = WorldQuery.current_team(world, short)
	if team == null:
		parent.add_child(UiBuild.label("Kein Team gewählt.", &"MutedLabel"))
		return
	var head := UiBuild.hbox(12)
	head.add_child(GameLink.team_with_crest(team, 28))
	head.add_child(UiBuild.label("· %d Spieler · Team-OVR %.1f · Chemistry %.0f" % [team.players.size(),
			team.overall(), team.chemistry], &"MutedLabel"))
	parent.add_child(head)
	parent.add_child(TeamPage.squad_table(world, team))
	parent.add_child(UiBuild.label("Klick auf eine Spalte sortiert; Klick auf einen Namen öffnet die Spielerakte. "
			+ "Potential ist eine Schätzung (Scouting kommt später). Sprachen: Herkunft, Muttersprache, Englisch.",
			&"SmallMutedLabel", true))


## Markt › Vereinslose: Pool je Region mit Auswahl, sortierbar.
static func free_agents(parent: Control, world: World, region: String) -> void:
	var regions: Array[String] = world.regions()
	if regions.is_empty():
		parent.add_child(UiBuild.label("Keine Vereinslosen.", &"MutedLabel"))
		return
	if region.is_empty() or not regions.has(region):
		var own: World.WorldLeague = WorldQuery.league_of(world, world.user_team)
		region = own.league.region if own != null and regions.has(own.league.region) else regions[0]
	var tabs := UiBuild.hbox(4)
	var group := ButtonGroup.new()
	for r: String in regions:
		var b := UiBuild.button("%s (%d)" % [r, world.free_agents_in(r).size()], &"SubTab")
		b.toggle_mode = true
		b.button_group = group
		b.focus_mode = Control.FOCUS_NONE
		b.set_pressed_no_signal(r == region)
		b.pressed.connect(App.open.bind("markt/vereinslose/" + r))
		tabs.add_child(b)
	parent.add_child(tabs)
	var rows: Array[Dictionary] = []
	for p: Player in world.free_agents_in(region):
		rows.append({
			"_player": p, "_team": null, "_region": region,
			"name": p.display_name(),
			"role": p.role,
			"age": p.age,
			"ovr": p.overall(),
			"pot": WorldQuery.potential_stars(p.potential),
			"rep": p.reputation,
			"lang": p.languages[0] if not p.languages.is_empty() else "",
			"_sort_lang": p.english,
			"since": p.free_since,
			"demand": int(MarketRules.salary_demand(p, region)),
		})
	var table := SortTable.new()
	table.setup(SortTable.cols([
		["name", "Spieler", 0, "left", "", "player"],
		["role", "Rolle", 56, "center", "", "role"],
		["age", "Alter", 50, "right", ""],
		["ovr", "OVR", 56, "right", "%.1f"],
		["pot", "Potential", 90, "center", "", "stars"],
		["rep", "REP", 50, "right", ""],
		["lang", "Sprachen", 120, "center", "", "lang"],
		["since", "vereinslos seit", 120, "right", ""],
		["demand", "Forderung", 100, "right", "", "money"],
	]), rows, "ovr", false)
	parent.add_child(table)
	parent.add_child(UiBuild.label("%d Vereinslose in %s. Forderung = Gehaltsforderung pro Jahr ohne Abschlag für Jahre ohne Vertrag."
			% [rows.size(), region], &"SmallMutedLabel", true))
