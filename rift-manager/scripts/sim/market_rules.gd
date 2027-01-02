class_name MarketRules
extends RefCounted
## Markt-Regeln: Marktwert, Gehaltsforderung, Buyout und die Startwerte für
## Reputation, Professionalität, Verträge, Budget und Vorstandsprofil. Reine Logik.
##
## Daten (lädt die Database, register()):
##   market.csv       Formel-Parameter (Schlüssel/Wert)
##   boards.csv       Vorstandsprofile mit Gewichten
##   prize_money.csv  Preisgeld je Wettbewerb und Platz (wird ab Schritt V2 verbucht)
##   leagues.csv      start_budget, sponsor_basis, import_max je Liga
##   generator.csv    pro_* für die Professionalität
##
## Schritt V1 (27.11.2026): Die Werte werden erzeugt und gespeichert, wirken aber
## noch nicht auf die Simulation. Erzeugt wird mit eigenem Zufall (fester Unter-Seed
## je Welt bzw. Offseason), damit sich bisherige Ergebnisse nicht ändern.

static var _params: Dictionary = {}
## Je Profil: {"id", "name", "gewicht", "bonus_hohe_rep", "bonus_kleines_budget",
## "bonus_einheitliche_sprache", "ovr_ziel_zuschlag", "unter_buyout_annahme"}.
static var _boards: Array[Dictionary] = []
## Je Zeile: {"wettbewerb", "von", "bis", "betrag"}.
static var _prizes: Array[Dictionary] = []
## Marktfaktor je Region (V9d, regions.csv Spalte marktfaktor): Forderung und Buyout × Faktor.
static var _region_factors: Dictionary = {}


static func register(params: Dictionary, boards: Array[Dictionary], prizes: Array[Dictionary]) -> void:
	_params = params
	_boards = boards
	_prizes = prizes


## Marktfaktoren je Region setzen (lädt die Database mit regions.csv).
static func set_region_factors(factors: Dictionary) -> void:
	_region_factors = factors


## Marktfaktor einer Region (V9d, 13.12.2026): Forderungen und Buyouts richten sich nach dem
## Geld der Region. "" oder unbekannte Region = 1.
static func region_factor(region: String) -> float:
	return float(_region_factors.get(region, 1.0))


static func is_ready() -> bool:
	return not _params.is_empty() and not _boards.is_empty()


static func param(key: String, fallback: float = 0.0) -> float:
	return float(_params.get(key, fallback))


static func board_ids() -> PackedStringArray:
	var ids: PackedStringArray = []
	for b: Dictionary in _boards:
		ids.append(b["id"])
	return ids


static func board_name(id: String) -> String:
	for b: Dictionary in _boards:
		if b["id"] == id:
			return b["name"]
	return id


## Preisgeld für einen Platz in einem Wettbewerb ("liga_split", "opener",
## "mym", "worlds"), 0 wenn nicht in der Tabelle.
static func prize(competition: String, place: int) -> int:
	for row: Dictionary in _prizes:
		if row["wettbewerb"] == competition and place >= int(row["von"]) and place <= int(row["bis"]):
			return int(row["betrag"])
	return 0


# --- Formeln aus dem GDD ----------------------------------------------------

## AltersMult (GDD): 1,3 bis 21 Jahre, 1,0 bis 25, danach −0,1 pro Jahr.
static func age_mult(age: int) -> float:
	if age <= int(param("alter_jung_bis", 21)):
		return param("alter_mult_jung", 1.3)
	var mid: int = int(param("alter_mult_mitte_bis", 25))
	if age <= mid:
		return 1.0
	return maxf(param("alter_mult_min", 0.3), 1.0 - param("alter_mult_abzug", 0.1) * (age - mid))


## Marktwert in € (GDD): 10 000 € · 1,12^(OVR − 50) · AltersMult · (0,8 + 0,4 · REP/100).
static func market_value(p: Player) -> float:
	var rep: float = maxf(0.0, float(p.reputation))
	return param("wert_basis", 10000) * pow(param("wert_faktor", 1.12), p.overall() - 50.0) \
			* age_mult(p.age) * (0.8 + 0.4 * rep / 100.0)


## Gehaltsforderung pro Jahr in € (GDD): 0,25 · Marktwert, seit V9 × Erfolgsfaktor, seit V9d ×
## Marktfaktor der Region, in der der Spieler spielt bzw. spielen würde ("" = ohne Faktor).
static func salary_demand(p: Player, region: String = "") -> float:
	return param("gehalt_anteil", 0.25) * market_value(p) * success_factor(p) * region_factor(region)


## Gehaltsanstieg nach Erfolgen (V9, 13.12.2026): 1 + Aufschläge für die Erfolge der letzten
## Saison (Liga-Titel, Season Opener, Mid-Year Masters, World Championship, MVP, All-Pro, je Stück) + REP-Zuwachs je
## Punkt (ab erfolg_rep_ab Punkten), höchstens 1 + erfolg_max. Ohne Werte in market.csv 1 (wie vor V9).
static func success_factor(p: Player) -> float:
	if p.season_honors.is_empty() and p.rep_change <= 0:
		return 1.0
	var extra: float = 0.0
	for key: String in ["liga_titel", "opener", "mym", "worlds", "mvp", "all_pro"]:
		extra += int(p.season_honors.get(key, 0)) * param("erfolg_" + key, 0.0)
	# REP-Zuwachs zählt erst ab erfolg_rep_ab Punkten, dann voll (V9b, 13.12.2026)
	if p.rep_change >= int(param("erfolg_rep_ab", 0)):
		extra += maxi(0, p.rep_change) * param("erfolg_rep_je_punkt", 0.0)
	return 1.0 + clampf(extra, 0.0, param("erfolg_max", 0.0))


## Fester Buyout für einen neuen Vertrag: Marktwert × Faktor je Laufzeit (seit V9d × Marktfaktor
## der Region des Teams).
static func buyout_for(p: Player, years: int, region: String = "") -> int:
	var key: String = "buyout_faktor_%d" % clampi(years, 1, 3)
	return round_to(market_value(p) * param(key, 1.0) * region_factor(region), param("gehalt_runden", 1000))


## Neuer Vertrag zum geforderten Gehalt (ohne Zufall), z. B. für Nachrücker und den
## Behelf „Verlängerung“ bis Schritt V4.
static func contract_at_demand(p: Player, team_short: String, first_year: int, years: int,
		region: String = "") -> Contract:
	var step: float = param("gehalt_runden", 1000)
	return Contract.make(team_short, round_to(salary_demand(p, region), step), first_year, first_year + years - 1,
			buyout_for(p, years, region))


static func round_to(value: float, step: float) -> int:
	if step <= 0.0:
		return roundi(value)
	return int(roundf(value / step) * step)


## Resident für die Importregel: residenz_jahre in der Region, oder noch nie dort und
## Muttersprachler der Region.
static func counts_as_resident(p: Player, region: String) -> bool:
	if p.region_years.has(region):
		return is_resident(p, region)
	return is_native(p, region)


static func is_native(p: Player, region: String) -> bool:
	var natives: PackedStringArray = PlayerGenerator.region_languages(region)
	for language: String in p.languages:
		if natives.has(language):
			return true
	return false


## Importregel im Line-up (Schritt V6): Stehen mehr als import_max Nicht-Residenten in
## der Aufstellung, wird Schritt für Schritt der Import ersetzt, dessen bester
## residenter Ersatz derselben Rolle am wenigsten Spielstärke kostet (score: Spieler ->
## Wert, z. B. OVR + Formwirkung). Gibt es keinen residenten Ersatz mehr, bleibt es so.
static func enforce_import_rule(team: Team, region: String, import_max: int, score: Callable) -> void:
	while true:
		var imports: Array[String] = []
		for role: String in RiftSim.ROLES:
			var s: Player = team.get_player(role)
			if s != null and not counts_as_resident(s, region):
				imports.append(role)
		if imports.size() <= import_max:
			return
		var best_role: String = ""
		var best_alt: Player = null
		var best_loss: float = INF
		for role: String in imports:
			var current: Player = team.get_player(role)
			for q: Player in team.players:
				if q.role == role and q != current and counts_as_resident(q, region):
					var loss: float = float(score.call(current)) - float(score.call(q))
					if loss < best_loss:
						best_loss = loss
						best_alt = q
						best_role = role
		if best_alt == null:
			return
		team.lineup[best_role] = best_alt


## Resident in einer Region: so viele Jahre dort wie market.csv residenz_jahre.
static func is_resident(p: Player, region: String) -> bool:
	return int(p.region_years.get(region, 0)) >= int(param("residenz_jahre", 4))


# --- Finanzen und Reputation (Schritt V2) -----------------------------------------

## Sponsoreinnahmen eines Teams pro Jahr (Entscheidung 5): Sponsor-Basis der Liga ×
## (0,6 + 0,8 × Team-REP/100), dazu Trait-Baustein sponsor (z. B. Fan Favorite +5 %)
## je Spieler im Kader.
static func sponsor_income(team: Team, league: League) -> int:
	var value: float = league.sponsor_basis * (param("sponsor_rep_min", 0.6) + param("sponsor_rep_faktor", 0.8)
			* maxi(0, team.reputation) / 100.0)
	for p: Player in team.players:
		value *= TraitRules.sponsor_factor(p)
	return roundi(value)


## Preisgeld für einen Liga-Platz: Tabelle × Sponsor-Basis der Liga / Referenz.
static func league_prize(league: League, place: int) -> int:
	var reference: float = param("preisgeld_referenz_sponsor", 480000)
	var scale: float = league.sponsor_basis / reference if reference > 0.0 and league.sponsor_basis > 0 else 1.0
	return roundi(prize("liga_split", place) * scale)


# --- Vertragsende und Verlängerung (Schritt V4) -----------------------------------

## Wert einer Spalte aus boards.csv für ein Profil.
static func board_value(board_id: String, column: String, fallback: float) -> float:
	for b: Dictionary in _boards:
		if b["id"] == board_id:
			return float(b.get(column, fallback))
	return fallback


## Gehaltsforderung mit Reputations- und Leistungsaufschlag: Spieler mit hoher
## Reputation fordern mehr (linear ab rep_forderung_ab bis rep_forderung_aufschlag bei
## REP 100); eine starke Saison (Leistung über 0,5) hebt die Forderung, eine schwache
## senkt sie (bis ± leistung_forderung).
static func demand_with_reputation(p: Player, performance: float = 0.5, factor: float = 1.0,
		region: String = "") -> float:
	var start: float = param("rep_forderung_ab", 60)
	var extra: float = 0.0
	if p.reputation > start:
		extra = param("rep_forderung_aufschlag", 0.25) * (p.reputation - start) / maxf(1.0, 100.0 - start)
	extra += param("leistung_forderung", 0.15) * 2.0 * (clampf(performance, 0.0, 1.0) - 0.5)
	return salary_demand(p, region) * maxf(0.1, 1.0 + extra) * factor


## Faktor auf die Forderung eines Vereinslosen: je Jahr ohne Vertrag × (1 −
## fa_abschlag_jahr), je Transferrunde ohne Vertrag × (1 − fa_abschlag_runde), nicht
## unter fa_forderung_min.
static func free_agent_factor(years: int, rounds: int) -> float:
	var f: float = pow(1.0 - param("fa_abschlag_jahr", 0.2), maxi(0, years)) \
			* pow(1.0 - param("fa_abschlag_runde", 0.08), maxi(0, rounds))
	return maxf(param("fa_forderung_min", 0.4), f)


## Saisonleistung 0–1 (0,5 = wie für den OVR erwartet) aus den Ligaspielen des Jahres.
## agg: {"games", "grade_sum", "expected_sum", "mvps", "form_sum", "form_n"}; zu wenige
## Spiele = 0,5. Note: Notenschnitt gegen die Erwartung; MVP: MVP-Quote gegen den
## Schnitt; Form: Ø-Form im Jahr gegen die Formmitte.
static func season_performance(agg: Dictionary, form_center: float) -> float:
	var games: int = int(agg.get("games", 0))
	if games < int(param("leistung_min_spiele", 6)):
		return 0.5
	var diff: float = (float(agg["grade_sum"]) - float(agg["expected_sum"])) / games
	var grade: float = _centered(diff, param("leistung_note_spanne", 5))
	var mvp: float = _centered(float(agg["mvps"]) / games - param("leistung_mvp_schnitt", 0.1),
			param("leistung_mvp_spanne", 0.15))
	var form: float = 0.5
	if int(agg.get("form_n", 0)) > 0:
		form = _centered(float(agg["form_sum"]) / int(agg["form_n"]) - form_center, param("leistung_form_spanne", 10))
	var w_g: float = param("leistung_w_note", 0.6)
	var w_m: float = param("leistung_w_mvp", 0.2)
	var w_f: float = param("leistung_w_form", 0.2)
	return (w_g * grade + w_m * mvp + w_f * form) / maxf(0.001, w_g + w_m + w_f)


## 0,5 + Abweichung / (2 · Spanne), begrenzt 0–1.
static func _centered(deviation: float, span: float) -> float:
	return clampf(0.5 + deviation / (2.0 * maxf(0.001, span)), 0.0, 1.0)


## Spielerwert 0–1 aus Sicht eines Vorstands: OVR, Saisonleistung, Reputation und
## Zukunft (Potential über OVR, ab spielerwert_alter_ab abnehmend), gewichtet nach
## boards.csv (wert_ovr, wert_leistung, wert_rep, wert_zukunft).
static func player_value(p: Player, performance: float, board_id: String) -> float:
	return value_from_parts(value_parts(p), performance, board_id)


## Vorstandsunabhängige Teile des Spielerwerts: [OVR-Anteil, REP-Anteil, Zukunft].
static func value_parts(p: Player) -> Array[float]:
	var ovr: float = clampf((p.overall() - param("spielerwert_ovr_null", 50)) / maxf(1.0, param("spielerwert_ovr_spanne", 40)), 0.0, 1.0)
	var rep: float = clampf(maxf(0.0, float(p.reputation)) / 100.0, 0.0, 1.0)
	var future: float = (p.potential - p.overall()) / maxf(1.0, param("spielerwert_pot_spanne", 15)) \
			- maxf(0.0, p.age - param("spielerwert_alter_ab", 27)) * param("spielerwert_alter_abzug", 0.1)
	return [ovr, rep, clampf(future, 0.0, 1.0)]


## Spielerwert aus value_parts, Saisonleistung und den Gewichten des Vorstands.
static func value_from_parts(parts: Array[float], performance: float, board_id: String) -> float:
	var ovr: float = parts[0]
	var rep: float = parts[1]
	var future: float = parts[2]
	var w_o: float = board_value(board_id, "wert_ovr", 0.4)
	var w_l: float = board_value(board_id, "wert_leistung", 0.25)
	var w_r: float = board_value(board_id, "wert_rep", 0.15)
	var w_z: float = board_value(board_id, "wert_zukunft", 0.2)
	return (w_o * ovr + w_l * clampf(performance, 0.0, 1.0) + w_r * rep + w_z * future) / maxf(0.001, w_o + w_l + w_r + w_z)


## Bewertung eines Spielers zu einem Gehalt (Preis-Leistung): Spielerwert − preis_gewicht
## des Vorstands × Gehalt / Preis-Maßstab (seit 05.12.2026 ein Kaderplatz-Anteil am
## Gehaltsrahmen des Teams, siehe World._price_scale) − k_abzug × (1 − K/100) mit dem
## Kommunikationswert K in der Teamsprache (leer = ohne Sprachabzug).
static func deal_score(p: Player, performance: float, board_id: String, salary: float, price_scale: float,
		team_language: String = "", region: String = "") -> float:
	var score: float = player_value(p, performance, board_id) \
			- board_value(board_id, "preis_gewicht", 0.06) * salary / maxf(1.0, price_scale)
	if not team_language.is_empty():
		score -= language_penalty(p, team_language, region)
	return score


## Sprachabzug der KI (nur Markt): k_abzug × (1 − K/100), sinkt je Jahr, das der Spieler
## in der Region des Teams verbracht hat, um sprach_abbau_jahr (nach 4 Jahren 0).
## Zählung: region_years (dieselben Jahre wie für die Residenz). Professionalität
## beschleunigt den Abbau (PlayerGenerator.pro_language_factor, V7).
static func language_penalty(p: Player, team_language: String, region: String) -> float:
	var years: int = int(p.region_years.get(region, 0)) if not region.is_empty() else 0
	var learned: float = maxf(0.0, 1.0 - param("sprach_abbau_jahr", 0.25) * years * PlayerGenerator.pro_language_factor(p))
	return param("k_abzug", 0.15) * (1.0 - RiftSim.comm_k(p, team_language) / 100.0) * learned


## Laufzeit einer Verlängerung nach Alter: jung 3, alt 1, sonst 2 Jahre.
static func extension_years(p: Player) -> int:
	if p.age <= int(param("laufzeit_jung_bis", 22)):
		return 3
	if p.age >= int(param("laufzeit_alt_ab", 28)):
		return 1
	return 2


## Gehaltsangebot eines Teams: Grundforderung × Angebotsfaktor des Vorstands.
static func offer_salary(p: Player, board_id: String, region: String = "") -> int:
	return round_to(salary_demand(p, region) * board_value(board_id, "angebot_faktor", 1.0), param("gehalt_runden", 1000))


## Nutzen U eines Angebots (GDD, Normierung Entscheidung 8), 0 bis etwa 1:
## U = w_g · Gehalt + w_t · Teamstärke + w_s · Spielzeit + w_h · Heimat (+ Treue).
## Gehalt = min(u_gehalt_max, Angebot / Forderung mit Reputations- und Leistungsaufschlag); Teamstärke =
## (Team-OVR − 60) / 30; Spielzeit 1 als Starter, sonst u_bank_spielzeit; Heimat 1
## (Region passt und Teamsprache ist Muttersprache), 0,5 (Region passt), 0. Junge
## gewichten Spielzeit doppelt, Ältere Heimat und Gehalt stärker; die Gewichte werden
## danach wieder auf 1 gebracht.
static func offer_utility(p: Player, team: Team, region: String, salary: int, starter: bool,
		current_team: bool, performance: float = 0.5, demand_factor: float = 1.0) -> float:
	var w_g: float = param("u_gehalt", 0.35)
	var w_t: float = param("u_team", 0.30)
	var w_s: float = param("u_spielzeit", 0.20)
	var w_h: float = param("u_heimat", 0.15)
	if p.age <= int(param("u_jung_bis", 21)):
		w_s *= 2.0
	if p.age >= int(param("u_alt_ab", 28)):
		w_h *= param("u_alt_faktor", 1.5)
		w_g *= param("u_alt_faktor", 1.5)
	var total: float = w_g + w_t + w_s + w_h
	# Forderung im Markt der Region des Angebots (V9d: Marktfaktor der neuen Region)
	var demand: float = maxf(1.0, demand_with_reputation(p, performance, demand_factor, region))
	var pay: float = minf(param("u_gehalt_max", 1.3), salary / demand)
	var strength: float = clampf((team.overall() - param("u_team_null", 60)) / maxf(1.0, param("u_team_spanne", 30)), 0.0, 1.0)
	var playtime: float = 1.0 if starter else param("u_bank_spielzeit", 0.3)
	var home: float = 0.0
	var natives: PackedStringArray = PlayerGenerator.region_languages(region)
	for language: String in p.languages:
		if natives.has(language):
			home = maxf(home, 0.5)
		if language == team.language and natives.has(language):
			home = 1.0
	var u: float = (w_g * pay + w_t * strength + w_s * playtime + w_h * home) / total
	if current_team:
		u += param("u_treue", 0.05)
	return u


## Rücklage-Obergrenze als Vielfaches der Jahresausgaben (boards.csv
## ruecklage_faktor, Standard 1,5). Was darüber liegt, entnimmt der Vorstand.
static func reserve_factor(board_id: String) -> float:
	for b: Dictionary in _boards:
		if b["id"] == board_id:
			return float(b.get("ruecklage_faktor", 1.5))
	return 1.5


## Staff-Kosten pro Jahr für den Head Coach (GDD Mitarbeitermarkt):
## 20 000 € × 1,08^(Schnitt der Coach-Werte − 50). Ohne Coach 0.
static func coach_cost(coach: Coach) -> int:
	if coach == null:
		return 0
	var avg: float = (coach.drafting + coach.development + coach.motivation + coach.tactics + coach.management) / 5.0
	return roundi(param("coach_kosten_basis", 20000) * pow(param("coach_kosten_faktor", 1.08), avg - 50.0))


## Leistungs-REP ohne Erfolge: die Startformel ohne Zufall (OVR, Liga, Erfahrung).
static func base_reputation(p: Player, tier: int) -> float:
	var tier_bonus: float = param("rep_vereinslos", -10)
	if tier >= 1 and tier <= 3:
		tier_bonus = param("rep_tier%d" % tier, 0)
	var experience: float = minf(maxf(0.0, p.age - 17.0) * param("rep_je_jahr", 1), param("rep_erfahrung_max", 8))
	return param("rep_basis", 20) + (p.overall() - param("rep_ovr_null", 60)) * param("rep_je_ovr", 2) + tier_bonus + experience


## Legendenstatus (Vorschlag): genug große Titel (World Championship zählt doppelt).
static func is_legend(p: Player) -> bool:
	var titles: int = int(p.honors.get("liga_titel", 0)) + int(p.honors.get("opener", 0)) \
			+ int(p.honors.get("mym", 0)) + 2 * int(p.honors.get("worlds", 0))
	return titles >= int(param("rep_legende_titel", 3))


## Reputation eines Jahres fortschreiben (Entscheidung 6): Annäherung um
## rep_annaeherung an die Leistungs-REP. Wachstum × Trait-Baustein reputation
## (Fan Favorite), Verlust bei Legenden × rep_legende_faktor (Vorschlag).
static func next_reputation(current: int, target: float, growth_factor: float, legend: bool) -> int:
	var rate: float = param("rep_annaeherung", 0.3)
	if target > current:
		rate *= growth_factor
	elif legend:
		rate *= param("rep_legende_faktor", 0.5)
	return clampi(roundi(current + minf(1.0, rate) * (target - current)), 1, 99)


## Team-Leistungs-REP-Zuschlag für einen Platz in einem Split.
static func team_place_bonus(place: int) -> float:
	if place == 1:
		return param("team_rep_platz_1", 20)
	if place == 2:
		return param("team_rep_platz_2", 12)
	if place <= 4:
		return param("team_rep_platz_3_4", 6)
	if place <= 6:
		return param("team_rep_platz_5_6", 2)
	return param("team_rep_platz_rest", -6)


# --- Startwerte ----------------------------------------------------------------

## Spieler-REP am Start (Entscheidung 6): aus OVR, Alter und Liga (Tier), dazu
## Streuung. tier 0 = vereinslos.
static func initial_reputation(p: Player, tier: int, rng: RiftSim.Rng) -> int:
	var tier_bonus: float = param("rep_vereinslos", -10)
	if tier >= 1 and tier <= 3:
		tier_bonus = param("rep_tier%d" % tier, 0)
	var experience: float = minf(maxf(0.0, p.age - 17.0) * param("rep_je_jahr", 1), param("rep_erfahrung_max", 8))
	var value: float = param("rep_basis", 20) + (p.overall() - param("rep_ovr_null", 60)) * param("rep_je_ovr", 2) \
			+ tier_bonus + experience + rng.gauss() * param("rep_streuung", 5)
	return clampi(roundi(value), 1, 99)


## Professionalität am Start (Entscheidung 7): Normalverteilung aus generator.csv.
static func initial_professionalism(rng: RiftSim.Rng) -> int:
	return clampi(roundi(PlayerGenerator.param("pro_mittel", 50) + rng.gauss() * PlayerGenerator.param("pro_streuung", 15)),
			int(PlayerGenerator.param("pro_min", 10)), int(PlayerGenerator.param("pro_max", 95)))


## Team-REP am Start: Grundwert, Abstand des Team-OVR zum Liga-Schnitt, Tier-Zuschlag.
static func initial_team_reputation(team_ovr: float, league_avg: float, tier: int) -> int:
	var value: float = param("team_rep_basis", 50) + (team_ovr - league_avg) * param("team_rep_je_ovr", 3) \
			+ (param("team_rep_tier1", 10) if tier == 1 else 0.0)
	return clampi(roundi(value), 1, 99)


## Startbudget: Liga-Startbudget × (0,6 + 0,8 × Team-REP/100), gerundet. Fehlt das
## Liga-Startbudget (z. B. alter Spielstand), gilt start_budget_standard aus market.csv.
static func initial_budget(league: League, team_reputation: int) -> int:
	var base: float = league.start_budget if league.start_budget > 0 else param("start_budget_standard", 600000)
	var value: float = base * (param("budget_rep_min", 0.6) + param("budget_rep_faktor", 0.8) * team_reputation / 100.0)
	return round_to(value, param("budget_runden", 10000))


## Vorstandsprofil (Entscheidung 15): gewichtete Zufallswahl; Bonus für Titeljagd bei
## hoher Team-REP, für Sparkurs bei kleinem Budget, für Heimatverein bei einheitlicher
## Sprache (alle Spieler sprechen die Teamsprache als Muttersprache).
static func pick_board(team: Team, league_avg_budget: float, rng: RiftSim.Rng) -> String:
	var high_rep: bool = team.reputation >= int(param("vorstand_hohe_rep", 70))
	var small_budget: bool = team.budget < league_avg_budget * param("vorstand_kleines_budget", 0.8)
	var one_language: bool = not team.players.is_empty()
	for p: Player in team.players:
		if not p.languages.has(team.language):
			one_language = false
	var total: float = 0.0
	var weights: Array[float] = []
	for b: Dictionary in _boards:
		var w: float = float(b["gewicht"])
		if high_rep:
			w += float(b["bonus_hohe_rep"])
		if small_budget:
			w += float(b["bonus_kleines_budget"])
		if one_language:
			w += float(b["bonus_einheitliche_sprache"])
		weights.append(w)
		total += w
	var x: float = rng.next_float() * total
	for i: int in _boards.size():
		x -= weights[i]
		if x < 0.0:
			return _boards[i]["id"]
	return _boards[_boards.size() - 1]["id"]


## Startvertrag: Laufzeit years, Gehalt = Forderung × (1 ± gehalt_streuung), Buyout.
static func initial_contract(p: Player, team_short: String, first_year: int, years: int, rng: RiftSim.Rng,
		region: String = "") -> Contract:
	var spread: float = param("gehalt_streuung", 0.1)
	var factor: float = 1.0 - spread + rng.next_float() * 2.0 * spread
	var step: float = param("gehalt_runden", 1000)
	return Contract.make(team_short, round_to(salary_demand(p, region) * factor, step), first_year,
			first_year + years - 1, buyout_for(p, years, region))
