class_name ClubPages
extends RefCounted
## Verein-Seiten des Spielrahmens (Plan UI4, Teil A): Finanzen, Vorstand, Coach deines
## Teams. Nur Anzeige; Aktionen kommen mit dem GM-Modus. Liest nur aus der Welt.


# --- Verein › Finanzen --------------------------------------------------------------

static func finances(parent: Control, world: World) -> void:
	var team: Team = WorldQuery.current_team(world, world.user_team)
	if team == null:
		parent.add_child(UiBuild.label("Kein Team gewählt.", &"MutedLabel"))
		return
	var last: World.YearRecord = last_finance_record(world, team.short)
	var row := UiBuild.hbox(16)
	parent.add_child(row)

	# Kontostand und Gehaltsrahmen
	var money: VBoxContainer = UiBuild.tile_box(row, "Kontostand und Gehaltsrahmen", 420)
	var grid: GridContainer = UiBuild.kv_grid()
	money.add_child(grid)
	PlayerPage.kv_tip(grid, "Budget", UiFormat.money_full(team.budget), "budget",
			"Der Kontostand von %s. Sponsoren und Preisgeld kommen einmal im Jahr in der Offseason dazu, Gehälter "
			% team.short + "und Staff gehen ab. Ablösen buchen sofort beim Wechsel.")
	var payroll: int = 0
	var committed: int = 0
	for p: Player in team.players:
		if p.contract != null:
			payroll += p.contract.salary
			if p.contract.end_year > world.year:
				committed += p.contract.salary
	PlayerPage.kv_tip(grid, "Gehaltssumme", UiFormat.money_full(payroll) + " pro Jahr", "gehalt",
			"Alle Gehälter des Kaders zusammen, so wie sie in der nächsten Bilanz abgehen.")
	var limit: int = world._payroll_limit(team, last) if last != null else -1
	if limit >= 0:
		var free: int = maxi(0, limit - committed)
		PlayerPage.kv_tip(grid, "Gehaltsrahmen", UiFormat.money_full(limit), "gehaltsrahmen",
				"So viel darf %s in der nächsten Transferphase für alle Gehälter zusammen ausgeben. Er richtet sich " % team.short
				+ "nach den Einnahmen des letzten Jahres und einem Teil des Kontostands.",
				"Rahmen = (Einnahmen − Staff) × %s + Budget × %s%s" % [
				UiFormat.decimal(MarketRules.param("gehalt_budget_anteil", 0.8), 2),
				UiFormat.decimal(MarketRules.param("gehalt_ruecklage_anteil", 0.15), 2),
				" × %s (Zuschuss im Jahr, muss sparen)" % UiFormat.decimal(MarketRules.param("spar_faktor_zuschuss", 0.85), 2)
				if int((last.finances[team.short] as Dictionary).get("zuschuss", 0)) > 0 else ""])
		PlayerPage.kv_tip(grid, "  für nächste Saison gebunden", UiFormat.money_full(committed), "vertrag",
				"So viel Gehalt ist für die nächste Saison schon fest vergeben: Diese Spieler haben Verträge über "
				+ "das Jahr %d hinaus. Wer jetzt ausläuft, zählt nicht mit, weil sein Vertrag in der Offseason neu " % world.year
				+ "verhandelt wird oder endet.")
		var free_label := UiBuild.label(UiFormat.money_full(free))
		free_label.add_theme_color_override("font_color", UiPalette.GOOD if free > 0 else UiPalette.BAD)
		UiBuild.kv(grid, "  frei", free_label)
		Tooltips.attach_entry(free_label, "gehaltsrahmen",
				"Was im Rahmen noch frei ist. Neue Verträge und Verlängerungen müssen hier hineinpassen; "
				+ "nur ein Star-Angebot darf je nach [[vorstand|Vorstand]] etwas darüber gehen.")
		money.add_child(_usage_bar(committed, limit))
	else:
		money.add_child(UiBuild.label("Der Gehaltsrahmen entsteht mit der ersten Bilanz in der Offseason (Woche 1).",
				&"SmallMutedLabel", true))

	# Bilanz des letzten Jahres
	var sheet: VBoxContainer = UiBuild.tile_box(row, "Bilanz %d" % last.year if last != null else "Bilanz", 420)
	if last == null:
		sheet.add_child(UiBuild.label("Noch keine Bilanz: Sie wird einmal im Jahr in Offseason-Woche 1 gebucht.",
				&"MutedLabel", true))
	else:
		_balance_sheet(sheet, world, team, last)

	# Salary Cap (V9)
	_cap_tile(parent, world, team, last)

	# Verlauf
	var chart_box: VBoxContainer = UiBuild.tile_box(parent, "Verlauf")
	var years: Array = []
	var budget: Array = []
	var income: Array = []
	var costs: Array = []
	for r: World.YearRecord in world.year_records:
		var f: Dictionary = r.finances.get(team.short, {})
		if f.is_empty():
			continue
		years.append(r.year)
		budget.append(float(f["nachher"]))
		income.append(float(int(f["sponsoren"]) + int(f["preisgeld"])))
		costs.append(float(int(f["gehaelter"]) + int(f["staff"])))
	if years.is_empty():
		chart_box.add_child(UiBuild.label("Der Verlauf beginnt mit der ersten Bilanz.", &"MutedLabel"))
	elif years.size() == 1:
		chart_box.add_child(UiBuild.label("Erst eine Bilanz (%d). Ab dem zweiten Jahr erscheint hier der Verlauf als "
				% years[0] + "Diagramm.", &"MutedLabel", true))
		var top: float = maxf(1.0, maxf(budget[0], maxf(income[0], costs[0])))
		var bars := GridContainer.new()
		bars.columns = 3
		bars.add_theme_constant_override("h_separation", 12)
		bars.add_theme_constant_override("v_separation", 6)
		for item: Array in [["Budget nach der Bilanz", budget[0], UiPalette.ACCENT],
				["Einnahmen (Sponsoren + Preisgeld)", income[0], UiPalette.GOOD],
				["Ausgaben (Gehälter + Staff)", costs[0], UiPalette.BAD]]:
			bars.add_child(UiBuild.label(item[0], &"MutedLabel"))
			var holder := Control.new()
			holder.custom_minimum_size = Vector2(360, 14)
			holder.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			var fill := ColorRect.new()
			fill.color = item[2]
			fill.size = Vector2(360.0 * float(item[1]) / top, 14)
			holder.add_child(fill)
			bars.add_child(holder)
			var value := UiBuild.label(UiFormat.money_short(roundi(item[1])))
			value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			value.custom_minimum_size.x = 80
			bars.add_child(value)
		chart_box.add_child(bars)
	else:
		var chart := LineChart.new()
		chart.custom_minimum_size = Vector2(760, 240)
		var series: Array[Dictionary] = [
			{"name": "Budget nach der Bilanz", "color": UiPalette.ACCENT, "values": budget},
			{"name": "Einnahmen (Sponsoren + Preisgeld)", "color": UiPalette.GOOD, "values": income},
			{"name": "Ausgaben (Gehälter + Staff)", "color": UiPalette.BAD, "values": costs},
		]
		chart.setup(years, series)
		var lines: PackedStringArray = []
		for i: int in years.size():
			lines.append("%d: Budget %s, Einnahmen %s, Ausgaben %s" % [years[i], UiFormat.money_short(roundi(budget[i])),
					UiFormat.money_short(roundi(income[i])), UiFormat.money_short(roundi(costs[i]))])
		Tooltips.attach(chart, {"title": "Verlauf der Bilanzen", "text": "\n".join(lines),
				"entry": "budget"})
		chart_box.add_child(chart)

	# Gehaltsliste
	var list_box: VBoxContainer = UiBuild.tile_box(parent, "Gehaltsliste")
	list_box.add_child(salary_table(world, team))


## Letzte Chronik mit einer Bilanz des Teams, oder null.
static func last_finance_record(world: World, short: String) -> World.YearRecord:
	for i: int in range(world.year_records.size() - 1, -1, -1):
		if world.year_records[i].finances.has(short):
			return world.year_records[i]
	return null


static func _balance_sheet(sheet: VBoxContainer, world: World, team: Team, rec: World.YearRecord) -> void:
	var f: Dictionary = rec.finances[team.short]
	var grid: GridContainer = UiBuild.kv_grid()
	sheet.add_child(grid)
	var rows: Array = [
		["Kontostand vorher", int(f["vorher"]), "budget", ""],
		["+ Sponsoren", int(f["sponsoren"]), "budget",
			"Sponsoren zahlen nach Liga und Ruf des Teams ([[wert:REP|Team-Reputation]])."],
		["+ Preisgeld", int(f["preisgeld"]), "budget", "Preisgeld für die Liga-Plätze der drei Splits und die Turniere."],
		["− Gehälter", -int(f["gehaelter"]), "gehalt", "Alle Spielergehälter des Jahres."],
		["− Staff", -int(f["staff"]), "coach", "Kosten für den Head Coach; ein besserer Coach kostet mehr."],
		["+ Zuschuss", int(f["zuschuss"]), "vorstand",
			"Fällt das Konto unter 0, gleicht der Vorstand bis 0 aus. Danach muss das Team sparen (kleinerer Rahmen)."],
		["− Entnahme", -int(f["entnahme"]), "vorstand",
			"Liegt das Konto über der Rücklage-Obergrenze des [[vorstand|Vorstands]], nimmt er den Rest als Gewinn heraus."],
		["Kontostand nachher", int(f["nachher"]), "budget", ""],
	]
	for r: Array in rows:
		var value: int = r[1]
		var v := UiBuild.label(UiFormat.money_full(absi(value)) if not str(r[0]).begins_with("Kontostand")
				else UiFormat.money_full(value))
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		if str(r[0]).begins_with("+") and value > 0:
			v.add_theme_color_override("font_color", UiPalette.GOOD)
		elif str(r[0]).begins_with("−") and value < 0:
			v.add_theme_color_override("font_color", UiPalette.BAD)
		var k := UiBuild.label(r[0], &"MutedLabel")
		grid.add_child(k)
		grid.add_child(v)
		if not str(r[3]).is_empty():
			for c: Label in [k, v]:
				Tooltips.attach_entry(c, r[2], r[3])
	# Ablösen aus der Wechselliste (Transferphase nach der Bilanz und kleine Fenster)
	var fees_in: int = 0
	var fees_out: int = 0
	var known: bool = false
	for e: Dictionary in TransferLog.entries_of(rec.transfers):
		known = true
		if e["from"] == team.short:
			fees_in += int(e["fee"])
		if e["to"] == team.short:
			fees_out += int(e["fee"])
	var fee_text: String = "+%s / −%s" % [UiFormat.money_full(fees_in), UiFormat.money_full(fees_out)] if known else "–"
	var fk := UiBuild.label("Ablösen (ein / aus)", &"MutedLabel")
	var fv := UiBuild.label(fee_text)
	fv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(fk)
	grid.add_child(fv)
	for c: Label in [fk, fv]:
		Tooltips.attach_entry(c, "buyout", "Ablösen buchen sofort beim Wechsel aufs Konto, nicht in der Bilanz. "
				+ "Gezählt sind die kleinen Fenster des Jahres und die Transferphase danach."
				+ ("" if known else " Für dieses Jahr gibt es noch keine Wechselliste (älterer Spielstand)."))


## Kachel Salary Cap (V9): Cap-Summe gegen Untergrenze, Schwelle und Steuerstufen,
## erwartete Luxussteuer, gezahlte Steuer und erhaltene Umverteilung der letzten Bilanz.
static func _cap_tile(parent: Control, world: World, team: Team, last: World.YearRecord) -> void:
	var wl: World.WorldLeague = WorldQuery.league_of(world, team.short)
	if wl == null or not SalaryRules.is_ready():
		return
	var region: String = wl.league.region
	var box: VBoxContainer = UiBuild.tile_box(parent, "Salary Cap (%s)" % wl.league.name)
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	PlayerPage.kv_tip(grid, "Mindestgehalt", UiFormat.money_full(SalaryRules.min_salary(region)) + " pro Jahr",
			"mindestgehalt", "Kein Vertrag in dieser Region darf darunter liegen.")
	if not SalaryRules.has_cap(region):
		box.add_child(UiBuild.label("In dieser Region gibt es keinen Salary Cap und keine Luxussteuer.",
				&"SmallMutedLabel", true))
		return
	var entries: Array = world._cap_entries(team, false)
	var total: int = SalaryRules.cap_sum(entries, region, world.year)
	var threshold: int = SalaryRules.threshold(region)
	var floor_value: int = SalaryRules.floor_value(region)
	var tax: int = SalaryRules.tax_for(region, total)
	var r: Dictionary = SalaryRules.rule(region)
	PlayerPage.kv_tip(grid, "Cap-Summe", UiFormat.money_full(total), "salary_cap",
			"Die %d höchsten Gehälter des Kaders zusammen%s. Sie wird mit der Schwelle verglichen." % [int(r.get("top_n", 5)),
			", Stars mit [[star_rabatt|Star-Rabatt]] zählen weniger" if float(r.get("star_rabatt", 0.0)) > 0.0 else ""])
	PlayerPage.kv_tip(grid, "Schwelle / Untergrenze", "%s / %s" % [UiFormat.money_full(threshold),
			UiFormat.money_full(floor_value)], "salary_cap",
			"Über der Schwelle%s zahlt das Team [[luxussteuer|Luxussteuer]]. Teams zwischen Untergrenze und Schwelle bekommen "
			% (" (mit %d %% Toleranz)" % roundi(100.0 * float(r.get("toleranz", 0.0))) if float(r.get("toleranz", 0.0)) > 0.0 else "")
			+ "die Steuer der Liga zu gleichen Teilen; wer unter der Untergrenze liegt, bekommt nichts.")
	var tax_label := UiBuild.label(UiFormat.money_full(tax))
	tax_label.add_theme_color_override("font_color", UiPalette.BAD if tax > 0 else UiPalette.GOOD)
	UiBuild.kv(grid, "Erwartete Steuer", tax_label)
	Tooltips.attach_entry(tax_label, "luxussteuer", "So viel Luxussteuer ginge am Saisonende ab, wenn die Verträge so "
			+ "bleiben. Gebucht wird sie in der Bilanz (Offseason-Woche 1) mit den Verträgen der gespielten Saison.")
	if last != null:
		var f: Dictionary = last.finances.get(team.short, {})
		PlayerPage.kv_tip(grid, "Bilanz %d: Steuer / Umverteilung" % last.year, "−%s / +%s" % [
				UiFormat.money_full(int(f.get("steuer", 0))), UiFormat.money_full(int(f.get("umverteilung", 0)))],
				"luxussteuer", "Was das Team in der letzten Bilanz an Luxussteuer gezahlt und aus der Umverteilung bekommen hat.")
	box.add_child(_cap_bar(total, floor_value, threshold, SalaryRules.tax_start(region), r.get("stufen", [])))


## Balken der Cap-Summe mit Marken für Untergrenze, Schwelle und Steuerstufen.
static func _cap_bar(total: int, floor_value: int, threshold: int, tax_start: int, stages: Array) -> Control:
	var top: float = threshold * 2.6
	var bar := Control.new()
	bar.custom_minimum_size = Vector2(560, 30)
	var first_rate: String = " (ab hier %d %% Steuer)" % roundi(float(stages[0][2])) if not stages.is_empty() else ""
	var marks: Array = [[floor_value, "Untergrenze"], [threshold, "Schwelle" + first_rate]]
	for s: Array in stages:
		if float(s[0]) > 100.0:
			marks.append([roundi(threshold * float(s[0]) / 100.0), "%d %%: %d %% Steuer" % [roundi(float(s[0])),
					roundi(float(s[2]))]])
	bar.draw.connect(func() -> void:
		var w: float = bar.size.x
		var h: float = 12.0
		bar.draw_rect(Rect2(0, 0, w, h), UiPalette.BG_HOVER)
		var fill_color: Color = UiPalette.BAD if total > tax_start else (UiPalette.GOOD if total >= floor_value
				else UiPalette.WARN)
		bar.draw_rect(Rect2(0, 0, w * minf(1.0, total / top), h), fill_color)
		var font: Font = bar.get_theme_default_font()
		for m: Array in marks:
			var x: float = w * minf(1.0, float(m[0]) / top)
			bar.draw_line(Vector2(x, -2), Vector2(x, h + 2), UiPalette.TEXT, 1.0)
			# Beschriftung rechts der Marke, am rechten Rand links davon (nicht abschneiden)
			var text_w: float = font.get_string_size(str(m[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11).x
			var tx: float = x + 2.0 if x + 2.0 + text_w <= w else x - 2.0 - text_w
			bar.draw_string(font, Vector2(tx, h + 14), str(m[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, UiPalette.TEXT_MUTED)
	)
	var lines: PackedStringArray = ["Cap-Summe %s" % UiFormat.money_full(total),
			"Untergrenze %s, Schwelle %s" % [UiFormat.money_full(floor_value), UiFormat.money_full(threshold)]]
	for s: Array in stages:
		lines.append("%s–%s der Schwelle: %d %% Steuer" % ["%d %%" % roundi(float(s[0])),
				"%d %%" % roundi(float(s[1])) if float(s[1]) > 0.0 else "", roundi(float(s[2]))])
	Tooltips.attach(bar, {"title": "Cap-Auslastung", "text": "\n".join(lines), "entry": "salary_cap"})
	return bar


## Balken: belegt gegen Rahmen.
static func _usage_bar(used: int, limit: int) -> Control:
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = maxi(1, limit)
	bar.value = mini(used, limit)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 10)
	Tooltips.attach(bar, {"text": "%d %% des Gehaltsrahmens sind für die nächste Saison schon gebunden."
			% roundi(100.0 * used / maxf(1.0, limit)), "entry": "gehaltsrahmen"})
	return bar


## Gehaltsliste eines Teams (auch für Markt › Verträge ohne Forderung).
static func salary_table(world: World, team: Team) -> SortTable:
	var rows: Array[Dictionary] = []
	var total: int = 0
	for p: Player in team.players:
		total += p.contract.salary if p.contract != null else 0
	for p: Player in team.players:
		var salary: int = p.contract.salary if p.contract != null else 0
		rows.append({
			"_player": p, "_team": team,
			"name": p.display_name(), "role": p.role, "ovr": p.overall(), "age": p.age,
			"status": "Starter" if team.is_starter(p) else "Ersatz",
			"salary": salary,
			"share": "%d %%" % roundi(100.0 * salary / maxf(1.0, total)), "_sort_share": salary,
			"end": p.contract.end_year if p.contract != null else 0,
			"buyout": p.contract.buyout if p.contract != null else 0,
		})
	var table := SortTable.new()
	table.setup(SortTable.cols([
		["name", "Spieler", 0, "left", "", "player"],
		["role", "Rolle", 56, "center", "", "role"],
		["status", "Status", 70, "left", ""],
		["ovr", "OVR", 56, "right", "%.1f"],
		["age", "Alter", 50, "right", ""],
		["salary", "Gehalt", 100, "right", "", "money"],
		["share", "Anteil", 64, "right", ""],
		["end", "Vertrag bis", 90, "right", ""],
		["buyout", "Buyout", 100, "right", "", "money"],
	]), rows, "salary", false)
	return table


# --- Verein › Vorstand ----------------------------------------------------------------

static func board(parent: Control, world: World) -> void:
	var team: Team = WorldQuery.current_team(world, world.user_team)
	if team == null:
		parent.add_child(UiBuild.label("Kein Team gewählt.", &"MutedLabel"))
		return
	var id: String = team.board
	var row := UiBuild.hbox(16)
	parent.add_child(row)
	var box: VBoxContainer = UiBuild.tile_box(row, "Profil des Vorstands", 520)
	var name_label := UiBuild.label(MarketRules.board_name(id))
	name_label.add_theme_font_size_override("font_size", 22)
	box.add_child(name_label)
	Tooltips.attach_entry(name_label, "vorstand:" + id if Lexikon.has("vorstand:" + id) else "vorstand")
	for line: String in board_sentences(id):
		var l := UiBuild.label("• " + line, &"", true)
		l.custom_minimum_size.x = 480
		box.add_child(l)
	box.add_child(UiBuild.label("Die Werte stehen in boards.csv; die genaue Rechnung im Lexikon.", &"SmallMutedLabel", true))

	row.add_child(UiBuild.panel(&"Tile", goals_box(world, 440)))


## Saisonziele des Vorstands für „dein Team“ (GM1: nur Anzeige; Bewertung, Zufriedenheit
## des Vorstands und Entlassung kommen in GM5). Für Vorstand-Seite und Portal-Übersicht.
static func goals_box(world: World, width: int) -> VBoxContainer:
	var box := UiBuild.vbox(8)
	box.custom_minimum_size.x = width
	var goals: Dictionary = world.board_goals
	box.add_child(UiBuild.label("Saisonziele %s" % (str(int(goals["jahr"])) if goals.has("jahr") else ""), &"SectionLabel"))
	if goals.is_empty():
		box.add_child(UiBuild.label("Kein Team gewählt.", &"MutedLabel"))
		return box
	var expectation := UiBuild.label("Erwartung: %s" % goals.get("erwartung", ""))
	expectation.add_theme_color_override("font_color", TeamPicker.EXPECTATION_COLORS.get(str(goals.get("erwartung", "")), UiPalette.TEXT))
	expectation.add_theme_font_size_override("font_size", 18)
	box.add_child(expectation)
	box.add_child(UiBuild.label("Kader zu Saisonbeginn auf Rang %d von %d der %s (Team-OVR)." % [int(goals.get("rang", 0)),
			int(goals.get("teams", 0)), goals.get("liga", "")], &"MutedLabel", true))
	for g: Dictionary in goals.get("ziele", []):
		var line := UiBuild.vbox(0)
		var title := UiBuild.label("• " + str(g["titel"]))
		if UiTheme.bold_font() != null:
			title.add_theme_font_override("font", UiTheme.bold_font())
		line.add_child(title)
		var text := UiBuild.label(str(g["text"]), &"MutedLabel", true)
		text.custom_minimum_size.x = width - 20
		line.add_child(text)
		box.add_child(line)
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	UiBuild.kv(grid, "Zufriedenheit des Vorstands", "kommt in GM5")
	box.add_child(UiBuild.label("Die Ziele werden zu Beginn jedes Jahres neu gesetzt (board_goals.csv). Ob du sie "
			+ "erreichst, bewertet der Vorstand ab GM5.", &"SmallMutedLabel", true))
	return box


## Was der Vorstand bevorzugt, in Worten (aus boards.csv).
static func board_sentences(id: String) -> Array[String]:
	var v := func(col: String, fb: float) -> float: return MarketRules.board_value(id, col, fb)
	var out: Array[String] = []
	var weights: Dictionary = {"der aktuellen Stärke (OVR)": v.call("wert_ovr", 0.4), "der Leistung der letzten Saison":
			v.call("wert_leistung", 0.25), "dem Ruf (Reputation)": v.call("wert_rep", 0.15),
			"der Zukunft (Alter und Potential)": v.call("wert_zukunft", 0.15)}
	var keys: Array = weights.keys()
	keys.sort_custom(func(a: Variant, b: Variant) -> bool: return float(weights[a]) > float(weights[b]))
	out.append("Bewertet Spieler vor allem nach %s, danach nach %s." % [keys[0], keys[1]])
	var price: float = v.call("preis_gewicht", 0.06)
	out.append("Achtet beim Preis %s." % ("sehr genau auf das Gehalt" if price >= 0.12
			else ("kaum auf das Gehalt" if price <= 0.04 else "normal auf das Gehalt")))
	var stretch: float = v.call("ueber_rahmen_anteil", 0.0)
	if stretch > 0.0:
		out.append("Darf für einen Star über den Gehaltsrahmen gehen (bis %d %% des Kontostands)." % roundi(stretch * 100.0))
	else:
		out.append("Bleibt immer im Gehaltsrahmen.")
	var sell: float = v.call("unter_buyout_annahme", 0.3)
	out.append("Verkauft Spieler unter dem Buyout %s." % ("nur sehr ungern" if sell <= 0.15
			else ("oft" if sell >= 0.6 else "manchmal")))
	if v.call("talent_platz", 0.0) > 0.0:
		out.append("Hält einen Kaderplatz für ein junges Talent frei.")
	if v.call("talent_bonus", 0.0) >= 0.05:
		out.append("Gibt jungen Spielern mit hohem Potential einen Bonus.")
	var reserve: float = v.call("ruecklage_faktor", 1.5)
	out.append("Hält höchstens das %s-Fache der Jahresausgaben als Rücklage; was darüber liegt, entnimmt er." %
			UiFormat.decimal(reserve, 1))
	var offer: float = v.call("angebot_faktor", 1.0)
	if absf(offer - 1.0) >= 0.03:
		out.append("Bietet bei Verhandlungen %s der Forderung." % ("etwas mehr als" if offer > 1.0 else "etwas weniger als"))
	return out


# --- Verein › Coach ----------------------------------------------------------------------

const COACH_VALUES: Array = [
	["drafting", "Drafting", "Wie oft das Team im [[draft|Draft]] den passenden Counter findet."],
	["development", "Development", "Wie schnell sich die Spieler im [[training|Training]] verbessern."],
	["motivation", "Motivation", "Fängt Formeinbrüche ab, wenn es nicht läuft ([[spielerform|Form]])."],
	["tactics", "Tactics", "Hilft dem Team im Midgame beim [[wert:MAC|Macro]]."],
	["management", "Man-Management", "Wie schnell das Team zusammenwächst ([[chemistry|Chemistry]]) und wie gut es Niederlagen wegsteckt."],
]


static func coach(parent: Control, world: World) -> void:
	var team: Team = WorldQuery.current_team(world, world.user_team)
	if team == null or team.coach == null:
		parent.add_child(UiBuild.label("Kein Coach.", &"MutedLabel"))
		return
	var c: Coach = team.coach
	var wl: World.WorldLeague = WorldQuery.league_of(world, team.short)
	var row := UiBuild.hbox(16)
	parent.add_child(row)
	var box: VBoxContainer = UiBuild.tile_box(row, "Head Coach", 560)
	var name_label := UiBuild.label(c.name)
	name_label.add_theme_font_size_override("font_size", 22)
	box.add_child(name_label)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for entry: Array in COACH_VALUES:
		var value: int = int(c.get(entry[0]))
		var league_avg: float = 0.0
		var n: int = 0
		if wl != null:
			for t: Team in wl.teams:
				if t.coach != null:
					league_avg += float(t.coach.get(entry[0]))
					n += 1
		league_avg /= maxf(1.0, n)
		var k := UiBuild.label(entry[1], &"MutedLabel")
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.value = value
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(220, 10)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var v := UiBuild.label(str(value))
		v.add_theme_color_override("font_color", StatBar.tier_color(value))
		var avg := UiBuild.label("Liga Ø %s" % UiFormat.decimal(league_avg, 0), &"SmallMutedLabel")
		for ctl: Control in [k, bar, v, avg]:
			grid.add_child(ctl)
			Tooltips.attach_entry(ctl, "coach", "%s %d (%s). %s Der Schnitt der Coaches in der %s liegt bei %s." % [
					entry[1], value, TipText.coach_level(value), entry[2], team.league, UiFormat.decimal(league_avg, 0)])
	var cost: int = MarketRules.coach_cost(c)
	var cost_grid: GridContainer = UiBuild.kv_grid()
	box.add_child(cost_grid)
	PlayerPage.kv_tip(cost_grid, "Kosten pro Jahr", UiFormat.money_full(cost), "coach",
			"Was der Coach das Team im Jahr kostet; geht in der Bilanz als Staff ab. Bessere Coaches kosten mehr.")
	var later: VBoxContainer = UiBuild.tile_box(row, "Vertrag", 320)
	later.add_child(UiBuild.label("Kommt mit dem Mitarbeitermarkt (V9): Vertragslaufzeit, Gehalt, Ablöse und "
			+ "Entlassung. Bis dahin bleibt jeder Coach bei seinem Team.", &"MutedLabel", true))
	var lg: GridContainer = UiBuild.kv_grid()
	later.add_child(lg)
	UiBuild.kv(lg, "Vertrag bis", "–")
	UiBuild.kv(lg, "Gehalt", UiFormat.money_full(cost) + " (Staff-Kosten)")
