class_name MarketPages
extends RefCounted
## Markt-Seiten des Spielrahmens (Plan UI4, Teil A): Verträge deines Teams und die
## Wechsel der Transferfenster. Nur Anzeige; Angebote kommen mit dem GM-Modus.


# --- Markt › Verträge ---------------------------------------------------------------

static func contracts(parent: Control, world: World) -> void:
	var team: Team = WorldQuery.current_team(world, world.user_team)
	if team == null:
		parent.add_child(UiBuild.label("Kein Team gewählt.", &"MutedLabel"))
		return
	var perf: Dictionary = world._season_performance()
	var games: Dictionary = world._season_games()
	var willing_from: float = MarketRules.param("wechselwillig_ab", 0.05)
	var wl: World.WorldLeague = WorldQuery.league_of(world, team.short)
	var region: String = wl.league.region if wl != null else ""
	var rule: Dictionary = SalaryRules.rule(region)
	var star_rule: bool = float(rule.get("star_rabatt", 0.0)) > 0.0 and int(rule.get("star_punkte", 0)) > 0
	# Star-Rabatt gilt für die bestbezahlten Stars, höchstens star_rabatt_max (wie SalaryRules.cap_sum)
	var discounted: Array[Player] = []
	if star_rule:
		var stars: Array[Player] = []
		for p: Player in team.players:
			if p.contract != null and SalaryRules.is_cap_star(p, region, world.year):
				stars.append(p)
		stars.sort_custom(func(a: Player, b: Player) -> bool: return a.contract.salary > b.contract.salary)
		discounted = stars.slice(0, int(rule.get("star_rabatt_max", 0)))
	var rows: Array[Dictionary] = []
	var expiring: int = 0
	var willing: int = 0
	for p: Player in team.players:
		if p.contract == null:
			continue
		var pf: float = float(perf.get(p.display_name(), 0.5))
		var demand: int = roundi(MarketRules.demand_with_reputation(p, pf, 1.0, region))
		var salary: int = p.contract.salary
		var ends: bool = p.contract.end_year <= world.year
		var discontent: float = world._discontent(p, team, games, pf)
		var is_willing: bool = discontent >= willing_from or not p.transfer_wish.is_empty()
		expiring += 1 if ends else 0
		willing += 1 if is_willing else 0
		var notes: PackedStringArray = []
		var note_tip: PackedStringArray = []
		if ends:
			notes.append("läuft aus")
			note_tip.append("Der Vertrag endet mit dieser Saison. In Offseason-Woche 1 entscheidet das Team, ob es "
					+ "verlängert; der Spieler kann auch ablehnen.")
		if is_willing:
			notes.append("wechselwillig")
			var why: PackedStringArray = []
			if demand > salary:
				why.append("fühlt sich unterbezahlt")
			if world._discontent(p, team, games, pf, false) > 0.0:
				why.append("spielt zu selten")
			if not p.transfer_wish.is_empty():
				why.append("Wechselwunsch: " + str(MoraleText.GRUENDE.get(p.transfer_wish, p.transfer_wish)))
			note_tip.append("Unzufrieden (%s): Er hört sich Angebote anderer Teams eher an." % (" und ".join(why)
					if not why.is_empty() else "mehrere Gründe"))
		var ratio: float = float(salary) / maxf(1.0, demand)
		var row: Dictionary = {
			"_player": p, "_team": team,
			"name": p.display_name(), "role": p.role,
			"status": "Starter" if team.is_starter(p) else "Ersatz",
			"ovr": p.overall(), "age": p.age,
			"salary": salary, "demand": demand,
			"ratio": "%d %%" % roundi(ratio * 100.0), "_sort_ratio": ratio,
			"_color_ratio": UiPalette.BAD if ratio < 0.85 else (UiPalette.GOOD if ratio >= 1.0 else UiPalette.TEXT),
			"_tip_ratio": {"text": "Gehalt im Verhältnis zur aktuellen Forderung. Unter 100 % fühlt sich ein Spieler "
					+ "unterbezahlt; je größer die Lücke, desto eher will er wechseln.", "entry": "gehalt"},
			"end": p.contract.end_year,
			"buyout": p.contract.buyout,
			"note": ", ".join(notes) if not notes.is_empty() else "–",
			"star": "–", "_sort_star": 0,
			"_sort_note": (2 if ends else 0) + (1 if is_willing else 0),
		}
		if star_rule:
			var points: int = SalaryRules.title_points(p, world.year, int(rule.get("star_jahre", 3)))
			var is_star: bool = points >= int(rule.get("star_punkte", 0))
			if discounted.has(p):
				row["star"] = "ja (%d P.)" % points
				row["_color_star"] = UiPalette.GOOD
			elif is_star:
				row["star"] = "Star, kein Platz"
				row["_color_star"] = UiPalette.WARN
			else:
				row["star"] = "%d / %d P." % [points, int(rule.get("star_punkte", 0))]
			row["_sort_star"] = points
			row["_tip_star"] = {"text": "Titelpunkte der letzten %d Jahre. Ab %d Punkten zählt sein Gehalt für den " % [
					int(rule.get("star_jahre", 3)), int(rule.get("star_punkte", 0))]
					+ "Salary Cap nur zur Hälfte, höchstens bei %d Spielern je Team (den bestbezahlten Stars); " % int(rule.get("star_rabatt_max", 0))
					+ "„Star, kein Platz“: erfüllt das Kriterium, aber die Plätze sind schon vergeben.",
					"entry": "star_rabatt"}
		if ends:
			row["_color_end"] = UiPalette.WARN
		if not notes.is_empty():
			row["_color_note"] = UiPalette.BAD if is_willing else UiPalette.WARN
			row["_tip_note"] = {"text": " ".join(note_tip), "entry": "vertrag"}
		rows.append(row)
	var head := UiBuild.hbox(12)
	head.add_child(GameLink.team_with_crest(team, 28))
	head.add_child(UiBuild.label("· %d Verträge · %d laufen mit dieser Saison aus · %d wechselwillig" % [rows.size(),
			expiring, willing], &"MutedLabel"))
	var min_label := UiBuild.label("· Mindestgehalt %s" % UiFormat.money_full(SalaryRules.min_salary(region)), &"MutedLabel")
	head.add_child(min_label)
	Tooltips.attach_entry(min_label, "mindestgehalt", "Kein Vertrag in der Region %s darf darunter liegen." % region)
	parent.add_child(head)
	var table := SortTable.new()
	var columns: Array[Dictionary] = SortTable.cols([
		["name", "Spieler", 0, "left", "", "player"],
		["role", "Rolle", 56, "center", "", "role"],
		["status", "Status", 70, "left", ""],
		["ovr", "OVR", 56, "right", "%.1f"],
		["age", "Alter", 50, "right", ""],
		["salary", "Gehalt", 96, "right", "", "money"],
		["demand", "Forderung", 96, "right", "", "money"],
		["ratio", "Gehalt/Ford.", 96, "right", ""],
		["end", "Vertrag bis", 90, "right", ""],
		["buyout", "Buyout", 96, "right", "", "money"],
		["note", "Hinweis", 190, "left", ""],
	])
	columns[8]["tip_id"] = "vertrag"
	columns[9]["tip_id"] = "buyout"
	if star_rule:
		var star_col: Array[Dictionary] = SortTable.cols([["star", "Star-Rabatt", 130, "right", ""]])
		star_col[0]["tip_id"] = "star_rabatt"
		columns.insert(10, star_col[0])
	table.setup(columns, rows, "end", true)
	parent.add_child(table)
	parent.add_child(UiBuild.label("Sortiert nach Vertragsende. Forderung = was der Spieler heute verlangen würde "
			+ "(mit Reputation und Leistung der Saison). Gelb: Vertrag läuft aus; rot: wechselwillig bzw. deutlich "
			+ "unterbezahlt. Verhandeln kommt mit dem GM-Modus.", &"SmallMutedLabel", true))


# --- Markt › Transfers ----------------------------------------------------------------

## Jahre mit Wechseln, neuestes zuerst: [{"year", "label", "transfers"}]. Das laufende Jahr
## steht vor der Offseason in World.window_stats (kleine Fenster), danach in der Chronik.
static func transfer_years(world: World) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var has_current: bool = false
	for i: int in range(world.year_records.size() - 1, -1, -1):
		var r: World.YearRecord = world.year_records[i]
		if r.year == world.year:
			has_current = true
		result.append({"year": r.year, "label": "%d%s" % [r.year, " (laufend)" if r.year == world.year else ""],
				"transfers": r.transfers})
	if not has_current:
		result.push_front({"year": world.year, "label": "%d (laufend)" % world.year, "transfers": world.window_stats})
	return result


## Fenster-Gruppen für den Filter; Notfall-Verpflichtungen gehören zum Hauptfenster.
static var WINDOW_GROUPS: Array = Terms.fill_all([["", "Alle Fenster"], ["opener", "Fenster {opener}"], ["mym", "Fenster {mym}"],
	["haupt", "Hauptfenster (Offseason)"]])


static func _window_group(window: String) -> String:
	return "haupt" if window == "" or window == "notfall" else window


static func transfers(parent: Control, world: World) -> void:
	var years: Array[Dictionary] = transfer_years(world)
	var leagues: Array[String] = []
	for wl: World.WorldLeague in world.leagues:
		leagues.append(wl.id())
	# Vorauswahl: das letzte Fenster mit Wechseln (am Jahresanfang ist das laufende Jahr noch leer).
	var first: int = 0
	var first_window: String = ""
	for i: int in years.size():
		var entries: Array[Dictionary] = TransferLog.entries_of(years[i]["transfers"])
		if not entries.is_empty():
			first = i
			first_window = _window_group(str(entries[entries.size() - 1]["window"]))
			break
	var state: Dictionary = {"year": first, "window": first_window, "league": "", "mine": false}
	var bar := UiBuild.hbox(10)
	parent.add_child(bar)
	var year_pick := OptionButton.new()
	for y: Dictionary in years:
		year_pick.add_item("Transferjahr " + str(y["label"]))
	year_pick.select(first)
	bar.add_child(year_pick)
	Tooltips.attach(year_pick, {"text": Terms.fill("Ein Transferjahr umfasst die kleinen Fenster während der Saison ({opener}, "
			+ "{mym}) und das Hauptfenster in der Offseason danach."), "entry": "transferfenster"})
	var window_pick := OptionButton.new()
	for g: Array in WINDOW_GROUPS:
		window_pick.add_item(g[1])
		if g[0] == first_window:
			window_pick.select(window_pick.item_count - 1)
	bar.add_child(window_pick)
	var league_pick := OptionButton.new()
	league_pick.add_item("Alle Ligen")
	for id: String in leagues:
		league_pick.add_item(id)
	bar.add_child(league_pick)
	var mine := CheckBox.new()
	mine.text = "nur mein Team"
	mine.focus_mode = Control.FOCUS_NONE
	bar.add_child(mine)
	var body := UiBuild.vbox(10)
	parent.add_child(body)
	var rebuild := func() -> void:
		UiBuild.clear(body)
		_transfer_table(body, world, years[state["year"]], state["window"], state["league"], state["mine"])
	year_pick.item_selected.connect(func(i: int) -> void:
		state["year"] = i
		rebuild.call())
	window_pick.item_selected.connect(func(i: int) -> void:
		state["window"] = WINDOW_GROUPS[i][0]
		rebuild.call())
	league_pick.item_selected.connect(func(i: int) -> void:
		state["league"] = "" if i == 0 else leagues[i - 1]
		rebuild.call())
	mine.toggled.connect(func(on: bool) -> void:
		state["mine"] = on
		rebuild.call())
	rebuild.call()


static func _transfer_table(body: VBoxContainer, world: World, year_entry: Dictionary, window: String, league: String,
		mine: bool) -> void:
	var transfers: Dictionary = year_entry["transfers"]
	if not TransferLog.has_log(transfers):
		body.add_child(UiBuild.label("In diesem Transferjahr gab es noch keine Wechsel%s." % (
				"" if int(year_entry["year"]) == world.year else " (oder der Spielstand ist älter als die Wechselliste)"),
				&"MutedLabel", true))
		return
	var rows: Array[Dictionary] = []
	var user: String = world.user_team
	var fee_sum: int = 0
	for e: Dictionary in TransferLog.entries_of(transfers):
		if not window.is_empty() and _window_group(str(e["window"])) != window:
			continue
		var from_team: Team = WorldQuery.current_team(world, e["from"]) if not str(e["from"]).is_empty() else null
		var to_team: Team = WorldQuery.current_team(world, e["to"])
		var to_league: String = to_team.league if to_team != null else ""
		var from_league: String = from_team.league if from_team != null else ""
		if not league.is_empty() and to_league != league and from_league != league:
			continue
		if mine and e["from"] != user and e["to"] != user:
			continue
		var found: Dictionary = WorldQuery.find_player(world, e["name"])
		var p: Player = found.get("player") as Player
		fee_sum += int(e["fee"])
		var age: int = int(e["age"])
		var row: Dictionary = {
			"name": e["name"], "role": e["role"], "ovr": e["ovr"],
			"age": age if age >= 0 else (p.age if p != null else 0),
			"week": "Wo. %d" % int(e["week"]) if int(e["week"]) > 0 else "–",
			"_sort_week": int(e["week"]) * 10000 + int(e["index"]),
			"from": e["from"] if from_team != null else "vereinslos", "_sort_from": str(e["from"]),
			"to": e["to"], "league": to_league,
			"fee": int(e["fee"]), "salary": int(e["salary"]),
			"window": e["window_name"],
			"_highlight": e["from"] == user or e["to"] == user,
		}
		if p != null:
			row["_player"] = p
			row["_team"] = found.get("team") as Team
		row["_team_from"] = from_team
		row["_team_to"] = to_team
		rows.append(row)
	if rows.is_empty():
		body.add_child(UiBuild.label("Keine Wechsel für diese Auswahl.", &"MutedLabel"))
		return
	body.add_child(UiBuild.label("%d Wechsel · Ablösen zusammen %s" % [rows.size(), UiFormat.money_full(fee_sum)],
			&"MutedLabel"))
	var table := SortTable.new()
	var columns: Array[Dictionary] = SortTable.cols([
		["week", "Woche", 64, "right", ""],
		["name", "Spieler", 0, "left", "", "player"],
		["role", "Rolle", 56, "center", "", "role"],
		["age", "Alter", 50, "right", ""],
		["ovr", "OVR", 56, "right", "%.1f"],
		["from", "von", 110, "left", "", "team_badge"],
		["to", "nach", 110, "left", "", "team_badge"],
		["league", "Liga", 70, "left", ""],
		["fee", "Ablöse", 96, "right", "", "money"],
		["salary", "Gehalt", 96, "right", "", "money"],
		["window", "Fenster", 200, "left", ""],
	])
	columns[8]["tip_id"] = "buyout"
	columns[10]["tip_id"] = "transferfenster"
	table.setup(columns, rows, "week", false)
	body.add_child(table)
	body.add_child(UiBuild.label("Neueste Wechsel oben; ein Klick auf OVR oder Ablöse sortiert um. Alter und OVR beim Wechsel. Ablöse 0 = ablösefrei (vereinslos). „Notfall“ = in der letzten "
			+ "Offseason-Woche verpflichtet, damit jede Rolle besetzt ist. Zeilen deines Teams sind hervorgehoben.",
			&"SmallMutedLabel", true))
