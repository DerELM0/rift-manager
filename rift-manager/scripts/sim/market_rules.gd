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


static func register(params: Dictionary, boards: Array[Dictionary], prizes: Array[Dictionary]) -> void:
	_params = params
	_boards = boards
	_prizes = prizes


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


## Preisgeld für einen Platz in einem Wettbewerb ("liga_split", "first_stand",
## "msi", "worlds"), 0 wenn nicht in der Tabelle.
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


## Gehaltsforderung pro Jahr in € (GDD): 0,25 · Marktwert.
static func salary_demand(p: Player) -> float:
	return param("gehalt_anteil", 0.25) * market_value(p)


## Fester Buyout für einen neuen Vertrag: Marktwert × Faktor je Laufzeit.
static func buyout_for(p: Player, years: int) -> int:
	var key: String = "buyout_faktor_%d" % clampi(years, 1, 3)
	return round_to(market_value(p) * param(key, 1.0), param("gehalt_runden", 1000))


## Neuer Vertrag zum geforderten Gehalt (ohne Zufall), z. B. für Nachrücker und den
## Behelf „Verlängerung“ bis Schritt V4.
static func contract_at_demand(p: Player, team_short: String, first_year: int, years: int) -> Contract:
	var step: float = param("gehalt_runden", 1000)
	return Contract.make(team_short, round_to(salary_demand(p), step), first_year, first_year + years - 1,
			buyout_for(p, years))


static func round_to(value: float, step: float) -> int:
	if step <= 0.0:
		return roundi(value)
	return int(roundf(value / step) * step)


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


## Legendenstatus (Vorschlag): genug große Titel (Worlds zählt doppelt).
static func is_legend(p: Player) -> bool:
	var titles: int = int(p.honors.get("liga_titel", 0)) + int(p.honors.get("first_stand", 0)) \
			+ int(p.honors.get("msi", 0)) + 2 * int(p.honors.get("worlds", 0))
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
	return clampi(roundi(PlayerGenerator.param("pro_mittel", 60) + rng.gauss() * PlayerGenerator.param("pro_streuung", 15)),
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
static func initial_contract(p: Player, team_short: String, first_year: int, years: int, rng: RiftSim.Rng) -> Contract:
	var spread: float = param("gehalt_streuung", 0.1)
	var factor: float = 1.0 - spread + rng.next_float() * 2.0 * spread
	var step: float = param("gehalt_runden", 1000)
	return Contract.make(team_short, round_to(salary_demand(p) * factor, step), first_year,
			first_year + years - 1, buyout_for(p, years))
