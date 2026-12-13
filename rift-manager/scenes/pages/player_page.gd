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
	_add_header(world, p, team, found["region"], wl)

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
	_add_contract(left, world, p, found["region"])
	_add_season_form(right, world, p, team, wl)
	_add_morale(right, world, p, team)
	_add_recent(right, world, p, team)
	_add_season_stats(self, world, p, team)
	_add_career(world, tag, p, team)
	_add_debug(p)
	return p.display_name()


# --- Kopf -----------------------------------------------------------------------

func _add_header(world: World, p: Player, team: Team, region: String, wl: World.WorldLeague) -> void:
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
	if p.comeback_year > 0:
		who.append("Comeback %d" % p.comeback_year)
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
	Tooltips.attach_entry(ovr_box, "ovr", _ovr_words(world, p, wl), ovr_formula(p))
	head.add_child(ovr_box)

	var side := UiBuild.vbox(6)
	side.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var stars := Stars.new()
	var star_value: float = WorldQuery.potential_stars(p.potential)
	stars.setup(star_value)
	Tooltips.attach_entry(stars, "wert:POT", TipText.stars(star_value))
	side.add_child(UiBuild.label("Potential", &"SmallMutedLabel"))
	side.add_child(stars)
	side.add_child(UiBuild.label("Schätzung, Scouting kommt später", &"SmallMutedLabel"))
	var rep := UiBuild.label("Reputation %d" % p.reputation if p.reputation >= 0 else "Reputation –")
	Tooltips.attach_entry(rep, "wert:REP", "%s ist %s. Reputation wirkt auf [[marktwert|Marktwert]], [[gehalt|Gehalt]] und Sponsoren, nicht im Match. Titel steigern sie, wenn der Spieler im Wettbewerb gespielt hat." % [
			Lexikon.escape(p.display_name()), TipText.reputation(p.reputation)])
	side.add_child(rep)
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
		var where: String = TipText.band(stats[i], float(b[0]), float(b[1]))
		var here: String = "%s %s%s. %s" % [WorldQuery.STAT_NAMES[i], UiFormat.decimal(stats[i], 1),
				" liegt " + where + " der " + _role_plural(p.role) if not where.is_empty() else "",
				TipText.weight_rank(weights, i, WorldQuery.ROLE_NAMES.get(p.role, p.role))]
		var calc: PackedStringArray = []
		if float(b[0]) >= 0.0:
			calc.append("Liga-Mitte (mittlere 50 %% der Starter dieser Rolle): %s–%s." % [
					UiFormat.decimal(float(b[0]), 1), UiFormat.decimal(float(b[1]), 1)])
		if weight >= 0.0:
			calc.append("Gewicht im OVR als %s: %s × %s = %s OVR-Punkte." % [WorldQuery.ROLE_NAMES.get(p.role, p.role),
					UiFormat.decimal(weight, 2), UiFormat.decimal(stats[i], 1), UiFormat.decimal(weight * stats[i], 1)])
		Tooltips.attach_entry(bar, "wert:" + key, here, "\n".join(calc))
		box.add_child(bar)
	var ovr_bar := StatBar.new()
	var ob: Array = band.get("OVR", [-1.0, -1.0])
	ovr_bar.reserve_weight = weights.size() == 5
	ovr_bar.setup("Overall", p.overall(), float(ob[0]), float(ob[1]))
	var ovr_calc: String = ovr_formula(p)
	if float(ob[0]) >= 0.0:
		ovr_calc = "Liga-Mitte (mittlere 50 %% der Starter dieser Rolle): %s–%s.\n%s" % [
				UiFormat.decimal(float(ob[0]), 1), UiFormat.decimal(float(ob[1]), 1), ovr_calc]
	Tooltips.attach_entry(ovr_bar, "ovr", _ovr_words(world, p, wl), ovr_calc)
	box.add_child(ovr_bar)
	var league_name: String = wl.league.id if wl != null else "–"
	box.add_child(UiBuild.label("Fett mit Punkt: Schlüsselwerte für %s (die wichtigsten im OVR). " % WorldQuery.ROLE_NAMES.get(
			p.role, p.role) + "Graues Band: Liga-Mitte, die mittleren 50 %% der Starter auf %s in der %s." % [
			WorldQuery.ROLE_NAMES.get(p.role, p.role), league_name], &"SmallMutedLabel", true))


## OVR in Worten: Einordnung gegen die Liga-Mitte und die stärksten Werte.
static func _ovr_words(world: World, p: Player, wl: World.WorldLeague) -> String:
	var ob: Array = WorldQuery.league_band(world, wl, p.role).get("OVR", [-1.0, -1.0])
	var where: String = TipText.band(p.overall(), float(ob[0]), float(ob[1]))
	var text: String = "Der Overall fasst die fünf Werte für die Rolle %s zusammen." % WorldQuery.ROLE_NAMES.get(p.role, p.role)
	if not where.is_empty():
		text += " Damit liegt %s %s der %s." % [Lexikon.escape(p.display_name()), where, _role_plural(p.role)]
	return text + " Stärkste Werte: %s." % TipText.strongest(p)


## "Tops", "Jungler", "Mids", "ADCs", "Supports" (für "Liga-Mitte der …").
static func _role_plural(role: String) -> String:
	return {"TOP": "Tops", "JGL": "Jungler", "MID": "Mids", "ADC": "ADCs", "SUP": "Supports"}.get(role, role)


## Woraus der OVR besteht: "OVR als Mid = 0,30 × MEC 85,0 + … = 77,0" (BBCode).
static func ovr_formula(p: Player) -> String:
	var weights: Array = RiftSim.W.get(p.role, [])
	if weights.size() != 5:
		return "OVR %s" % UiFormat.decimal(p.overall(), 1)
	var stats: Array[float] = p.stats()
	var parts: PackedStringArray = []
	for i: int in 5:
		parts.append("%s × %s %s" % [UiFormat.decimal(float(weights[i]), 2), WorldQuery.STAT_KEYS[i],
				UiFormat.decimal(stats[i], 1)])
	return "OVR als %s = %s = [b]%s[/b]" % [WorldQuery.ROLE_NAMES.get(p.role, p.role), " + ".join(parts),
			UiFormat.decimal(p.overall(), 1)]


## Schlüssel-Wert-Zeile mit Tooltip auf beiden Seiten (Lexikon-Eintrag; here: Sätze in
## Worten, calc: Rechenweg mit den aktuellen Zahlen, siehe Tooltips.attach_entry).
static func kv_tip(grid: GridContainer, key: String, value: String, entry: String, here: String = "",
		calc: String = "") -> void:
	var k := UiBuild.label(key, &"MutedLabel")
	var v := UiBuild.label(value)
	v.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if value.contains("\n") else TextServer.AUTOWRAP_OFF
	grid.add_child(k)
	grid.add_child(v)
	for c: Label in [k, v]:
		Tooltips.attach_entry(c, entry, here, calc)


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


func _add_contract(parent: Control, world: World, p: Player, region: String = "") -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Vertrag")
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	var tag: String = Lexikon.escape(p.display_name())
	if p.contract != null:
		var ends: String = ("Der Vertrag läuft in dieser [[offseason|Offseason]] aus." if p.contract.end_year <= world.year
				else "Der Vertrag läuft bis zur [[offseason|Offseason]] %d." % p.contract.end_year)
		kv_tip(grid, "Gehalt", UiFormat.money_full(p.contract.salary) + " / Jahr", "vertrag",
				"Festes Gehalt pro Jahr. " + ends)
		kv_tip(grid, "Laufzeit", "%d–%d" % [p.contract.start_year, p.contract.end_year], "vertrag",
				ends + " Danach wird verlängert, oder %s sucht ein neues Team." % tag)
		kv_tip(grid, "Buyout", UiFormat.money_full(p.contract.buyout), "buyout",
				"Zahlt ein anderes Team diese Summe, muss %s den Spieler ziehen lassen; darunter wird verhandelt." % (
				p.contract.team if not p.contract.team.is_empty() else "das Team"))
	else:
		kv_tip(grid, "Vertrag", "keiner (vereinslos)", "vereinslos")
	var age_text: String = "Mit %d Jahren ist ein Spieler noch mehr wert." % p.age if p.age <= 21 else (
			"Ab Mitte 20 sinkt der Wert mit jedem Jahr." if p.age >= 26 else "Im besten Alter für den Markt.")
	kv_tip(grid, "Marktwert", UiFormat.money_full(int(MarketRules.market_value(p))), "marktwert",
			"Vor allem der OVR bestimmt den Wert, dazu Alter und [[wert:REP|Reputation]]. " + age_text,
			"Hier: OVR %s, Alter %d, REP %s." % [UiFormat.decimal(p.overall(), 1), p.age,
			str(p.reputation) if p.reputation >= 0 else "–"])
	var factor: float = MarketRules.region_factor(region)
	kv_tip(grid, "Forderung", UiFormat.money_full(int(MarketRules.salary_demand(p, region))) + " / Jahr", "gehalt",
			"So viel würde %s bei einer Verlängerung oder einem Wechsel in %s pro Jahr verlangen. " % [tag, region]
			+ "In einer anderen Region richtet sich die Forderung nach deren [[marktfaktor|Marktfaktor]].",
			"Marktfaktor %s: × %s." % [region, UiFormat.decimal(factor, 2)] if not region.is_empty() else "")
	var current: Dictionary = WorldQuery.current_achievements(world, p.display_name())
	var honors_tip: Dictionary = {"title": "Erfolge",
			"text": "Titel mit dem Team, dazu [[mvp|MVP]] und [[all_pro|All-Pro]]. Wer zum Kader gehörte, aber kein Spiel "
			+ "gemacht hat, bekommt den Titel mit „ohne Einsatz“. [[wert:REP|Reputation]] bringt nur ein Titel mit Einsatz.",
			"details": "Es zählt der Kader zum Zeitpunkt des Titels (Entscheidung 06.12.2026). Titel des laufenden Jahres "
			+ "stehen hier, sobald der Wettbewerb entschieden ist; in der [[offseason|Offseason]] bucht die Chronik sie "
			+ "in die Karriere. Für den Legendenstatus zählen nur Titel mit Einsatz."}
	var k := UiBuild.label("Erfolge", &"MutedLabel")
	var v := UiBuild.label(WorldQuery.honors_text(p, current["counts"]))
	grid.add_child(k)
	grid.add_child(v)
	for c: Label in [k, v]:
		Tooltips.attach(c, honors_tip)
	var items: Array = current["items"]
	if not items.is_empty():
		var list := UiBuild.label("\n".join(PackedStringArray(items)))
		list.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.custom_minimum_size.x = 240
		UiBuild.kv(grid, "%d" % world.year, list)


# --- Saison -------------------------------------------------------------------------

func _add_season_form(parent: Control, world: World, p: Player, team: Team, wl: World.WorldLeague) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Saisonform")
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	var form_div: float = maxf(1.0, PlayerGenerator.param("sf_form_div", 15))
	var form_part: float = clampf((p.form - 71.0) / form_div, -1.0, 1.0) if p.has_form() else 0.0
	var tag: String = Lexikon.escape(p.display_name())
	kv_tip(grid, "Spielerform", "%.1f (Mitte 71)" % p.form if p.has_form() else UiFormat.NONE + " (noch kein Spiel)",
			"spielerform", "%s spielt zuletzt %s. Die Form vergleicht die [[note|Noten]] mit dem, was man nach dem OVR erwarten würde." % [
			tag, TipText.form(form_part)] if p.has_form()
			else "%s hat in diesem Jahr noch kein Spiel gemacht, deshalb gibt es noch keine Form." % tag,
			"Formanteil = (Form − 71) / %s = (%s − 71) / %s = %s, begrenzt auf ±1." % [UiFormat.decimal(form_div, 0),
			UiFormat.decimal(p.form, 1), UiFormat.decimal(form_div, 0), _signed(form_part)] if p.has_form()
			else "Noch kein Spiel: Formanteil 0.")
	if team == null:
		kv_tip(grid, "Team-Moral", "–", "team_moral", "Ohne Team gibt es keine Team-Moral.")
		return
	kv_tip(grid, "Team-Moral", "%+.2f" % team.morale, "team_moral", morale_words(team),
			"Moral %s zählt mit 0,5 in den [[zuschlag|Zuschlag]] jedes Spielers." % _signed(team.morale))
	var span: float = 0.0
	var t: Tournament = WorldQuery.running_tournament(world)
	if wl != null and wl.season != null:
		span = float(wl.season.opt.get("formSpan", 0.0))
	elif t != null and t.engine != null and t.engine.get_team(team.short) != null:
		span = float(t.engine.opt.get("formSpan", 0.0))
	if span > 0.0:
		var bonus: float = Season.season_form_bonus(p, team.morale, span)
		kv_tip(grid, "Zuschlag", "%+.2f OVR (Spanne ±%.1f)" % [bonus, span], "zuschlag",
				TipText.season_bonus(p.display_name(), bonus, span, form_part, p.has_form(), team.morale),
				_bonus_formula(p, team.morale, span, form_part, bonus))
	else:
		kv_tip(grid, "Zuschlag", "– (gerade kein Wettbewerb)", "zuschlag",
				"Gerade läuft für dieses Team kein Wettbewerb, deshalb gibt es keinen Zuschlag.")


## Moral v1 (V9d): Zufriedenheit mit Aufschlüsselung, Stimmung, Wechselwunsch.
func _add_morale(parent: Control, world: World, p: Player, team: Team) -> void:
	var box: VBoxContainer = UiBuild.tile_box(parent, "Zufriedenheit")
	var grid: GridContainer = UiBuild.kv_grid()
	box.add_child(grid)
	var tag: String = Lexikon.escape(p.display_name())
	if team == null:
		kv_tip(grid, "Zufriedenheit", UiFormat.NONE + " (vereinslos)", "zufriedenheit",
				"Vereinslose haben keine Zufriedenheit; sie beginnt beim nächsten Team mit dem Startwert.")
		return
	var detail: Dictionary = world.satisfaction_detail(p)
	var k := UiBuild.label("Zufriedenheit", &"MutedLabel")
	var v := UiBuild.label("%s (%s)" % [MoraleText.value_text(p), MoraleText.word(p.satisfaction)])
	v.add_theme_color_override("font_color", MoraleText.color(p))
	grid.add_child(k)
	grid.add_child(v)
	var tip: Dictionary = MoraleText.tip(p, detail)
	for c: Label in [k, v]:
		Tooltips.attach(c, tip)
	var m: float = MoraleRules.mood(p, team.morale, team.is_starter(p))
	kv_tip(grid, "Stimmung", "%s %s" % [MoraleText.mood_symbol(m), MoraleText.mood_word(m)], "stimmung",
			"Kurzfristig: %s ist gerade %s. Siege, gute Form und ein Stammplatz heben die Stimmung, sie klingt "
			% [tag, MoraleText.mood_word(m)] + "nach ein paar Wochen ab und löst nie einen Wechselwunsch aus.",
			"Stimmung = Team-Moral %s × %s + Formanteil × %s%s = %s (−1 bis 1)." % [_signed(team.morale),
			UiFormat.decimal(MoraleRules.param("stimmung_team", 1.0), 1), UiFormat.decimal(MoraleRules.param("stimmung_form", 0.5), 1),
			" − Bank %s" % UiFormat.decimal(MoraleRules.param("stimmung_bank", 0.3), 1) if not team.is_starter(p) else "",
			_signed(m)])
	if p.transfer_wish.is_empty():
		kv_tip(grid, "Wechselwunsch", "nein", "wechselwunsch",
				"%s will bleiben. Ein Wechselwunsch entsteht erst, wenn die Zufriedenheit länger unter %d bleibt." % [tag,
				roundi(MoraleRules.param("wunsch_schwelle", 35))])
	else:
		var w := UiBuild.label("ja: " + str(MoraleText.GRUENDE.get(p.transfer_wish, p.transfer_wish)))
		w.add_theme_color_override("font_color", UiPalette.BAD)
		var wk := UiBuild.label("Wechselwunsch", &"MutedLabel")
		grid.add_child(wk)
		grid.add_child(w)
		for c: Label in [wk, w]:
			Tooltips.attach_entry(c, "wechselwunsch", "%s will wechseln (Hauptgrund: %s). Angebote anderer Teams mit "
					% [tag, MoraleText.GRUENDE.get(p.transfer_wish, p.transfer_wish)]
					+ "[[buyout|Ablöse]] nimmt er eher an, und eine Verlängerung lehnt er eher ab.")


## Team-Moral in Worten (auch für die Teamseite).
static func morale_words(team: Team) -> String:
	return "Die Stimmung bei %s ist %s. Siege heben sie, Niederlagen drücken sie; hohe [[chemistry|Chemistry]] fängt Rückschläge ab." % [
			team.short, TipText.morale(team.morale)]


## Woraus der Zuschlag besteht, mit den echten Zahlen (wie Season.season_form_bonus).
static func _bonus_formula(p: Player, morale: float, span: float, form_part: float, bonus: float) -> String:
	var w_form: float = PlayerGenerator.param("sf_gewicht_form", 0.5)
	var w_morale: float = PlayerGenerator.param("sf_gewicht_moral", 0.5)
	var morale_part: float = morale
	var note: String = ""
	if morale < 0.0:
		var factor: float = TraitRules.defeat_morale_factor(p)
		morale_part *= factor
		if not is_equal_approx(factor, 1.0):
			note = "\nNegative Moral zählt × %s (Trait)." % UiFormat.decimal(factor, 2)
	return "Zuschlag = Spanne × (%s × Formanteil + %s × Moral)\n= %s × (%s × %s + %s × %s) = %s OVR%s" % [
			UiFormat.decimal(w_form, 1), UiFormat.decimal(w_morale, 1), UiFormat.decimal(span, 1),
			UiFormat.decimal(w_form, 1), _signed(form_part), UiFormat.decimal(w_morale, 1), _signed(morale_part),
			_signed(bonus), note]


static func _signed(v: float) -> String:
	return ("+" if v >= 0.0 else "−") + UiFormat.decimal(absf(v), 2)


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
	for line: String in WorldPages.career_events(world, tag):
		var event := UiBuild.label(line, &"MutedLabel")
		if line.begins_with("Comeback"):
			event.mouse_filter = Control.MOUSE_FILTER_PASS
			Tooltips.attach_entry(event, "comeback")
		box.add_child(event)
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

