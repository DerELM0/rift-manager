class_name PlayerGenerator
extends RefCounted
## Spieler-Regeln der Offseason: Alterung, Rücktrittschance und der Rookie-Generator
## (Werte, Potential, Charisma, Traits, Sprache, Namen). Reine Logik.
##
## Alle Stellschrauben sind Daten in data/default/ (lädt die Database, register()):
##   generator.csv      Parameter (Rookie-Werte, Spielerinnen, Rücktritte, Namensmuster)
##   aging.csv          Alterstabelle (Veränderung pro Saison je Altersstufe)
##   regions.csv        Sprachen und Englischwerte je Region
##   names.csv          Vornamen, Nachnamen, Kulturbegriffe je Sprache; Lehnwörter und
##                      englische Wörter für alle ("*")
##   rookie_traits.csv  Start-Traits mit Gewicht, eigener Chance und Bedingung
## Trait-Wirkungen auf die Alterung (z. B. Langlebig) kommen über TraitRules
## (Baustein "alterung"), Trait-Namen stehen nicht im Code.
##
## Zufall: Werte und Traits ziehen aus einem Generator, Namen aus einem eigenen.
## So ändern andere Namen nie Werte oder Ergebnisse.

static var _params: Dictionary = {}
## Je Zeile: {"von", "bis", "mec_min", "mec_max", "lan_min", "lan_max", "reife_min", "reife_max"}.
static var _aging: Array[Dictionary] = []
## Region -> {"sprachen": [[Code, Gewicht], …], "en_min", "en_max", "en_anteil", "rest_min", "rest_max"}.
static var _regions: Dictionary = {}
## "sprache|art|geschlecht" -> PackedStringArray (geschlecht nur bei Vornamen, sonst "").
static var _names: Dictionary = {}
## Je Zeile: {"trait", "gewicht", "chance", "bedingungen": [{"art": "rolle", "rollen": […]} oder
## {"art": "wert", "wert": "mac", "op": ">=", "zahl": 70}]}.
static var _trait_rules: Array[Dictionary] = []

## Silben-Anhänge für Namen aus dem Realnamen (z. B. "Haobro").
const NAME_SUFFIXES: Array[String] = ["bro", "x", "y", "o", "z"]
## Sprachen, in denen der Nachname vorn steht.
const FAMILY_FIRST: Array[String] = ["ko", "zh", "vi"]


static func register(params: Dictionary, aging: Array[Dictionary], regions: Dictionary,
		names: Dictionary, trait_rules: Array[Dictionary]) -> void:
	_params = params
	_aging = aging
	_regions = regions
	_names = names
	_trait_rules = trait_rules


static func is_ready() -> bool:
	return not _params.is_empty() and not _aging.is_empty() and not _regions.is_empty()


static func param(key: String, fallback: float = 0.0) -> float:
	return float(_params.get(key, fallback))


## Regionen aus regions.csv.
static func has_region(region: String) -> bool:
	return _regions.has(region)


## Rookie-Grenzen einer Region laut regions.csv (V8a): [Mindestzahl, Höchstzahl] je
## Offseason; −1 = keine Grenze.
static func rookie_limits(region: String) -> Array[int]:
	var info: Dictionary = _regions.get(region, {})
	return [roundi(float(info.get("rookie_min", -1.0))), roundi(float(info.get("rookie_max", -1.0)))]


## Regionaler Unterschied laut regions.csv: rookie_ovr_delta, rookie_pot_delta, start_pot_delta
## (neutral 0) oder entwicklung (neutral 1). regional = false (Einstellung Regionale
## Entwicklung „gleich“): immer der neutrale Wert.
static func region_value(region: String, key: String, regional: bool = true) -> float:
	var neutral: float = 1.0 if key == "entwicklung" else 0.0
	if not regional:
		return neutral
	return float((_regions.get(region, {}) as Dictionary).get(key, neutral))


## Potential als weiche Obergrenze (01.01.2027): Faktor auf Gewinne der Wochenentwicklung, wenn
## der OVR über dem Potential liegt: pot_ueber_faktor, ab pot_ueber_grenze darüber 0. Verluste
## bleiben unverändert. Mit Faktor 1 ist die Dämpfung aus.
static func over_potential_factor(ovr: float, potential: float) -> float:
	var factor: float = param("pot_ueber_faktor", 1.0)
	if factor >= 1.0 or ovr <= potential:
		return 1.0
	return factor if ovr - potential < param("pot_ueber_grenze", 3.0) else 0.0


## Sprachen einer Region laut regions.csv (Muttersprachen der Region).
static func region_languages(region: String) -> PackedStringArray:
	var result: PackedStringArray = []
	for pair: Array in (_regions.get(region, {}) as Dictionary).get("sprachen", []):
		result.append(str(pair[0]))
	return result


# --- Alterung und Rücktritt -------------------------------------------------

## Saisonveränderung nach der Alterstabelle, danach Alter + 1. Die Stufe richtet sich
## nach dem Alter in der abgelaufenen Saison (Langlebig: um die Trait-Jahre jünger).
## MEC und LAN verlieren (Langlebig: Faktor), MAC, TEA und MEN wachsen, aber nie über
## das Potential. Zieht immer genau 5 Zufallszahlen (MEC, LAN, MAC, TEA, MEN).
## growth: Anteil der altersbedingten Zuwächse bei MAC, TEA und MEN (Vereinslose
## bekommen weniger, siehe free_agent_decline); die Zufallszahlen bleiben gleich.
static func age_player(p: Player, rng: RiftSim.Rng, growth: float = 1.0) -> void:
	var r: Array[float] = []
	for i: int in 5:
		r.append(rng.next_float())
	var row: Dictionary = _aging_row(p.age - TraitRules.aging_delay(p))
	if not row.is_empty():
		var loss: float = TraitRules.aging_loss_factor(p)
		p.mechanics = clampf(p.mechanics + _aging_delta(_between(row, "mec", r[0]) * loss, p), 20.0, 99.0)
		p.laning = clampf(p.laning + _aging_delta(_between(row, "lan", r[1]) * loss, p), 20.0, 99.0)
		p.macro = _grow(p.macro, _between(row, "reife", r[2]) * growth, p.potential)
		p.teamwork = _grow(p.teamwork, _between(row, "reife", r[3]) * growth, p.potential)
		p.mental = _grow(p.mental, _between(row, "reife", r[4]) * growth, p.potential)
	p.age += 1


## Verluste der Alterung mit Professionalität (V7); Zuwächse bleiben unverändert.
static func _aging_delta(delta: float, p: Player) -> float:
	return delta * pro_aging_factor(p) if delta < 0.0 else delta


## Professionalität (V7, GDD 4): PRO 50 ist neutral. Ohne Wert (PRO < 0) Faktor 1.
## Alterungsverluste × (1,25 − 0,5 × PRO/100).
static func pro_aging_factor(p: Player) -> float:
	if p.professionalism < 0:
		return 1.0
	return param("pro_alterung_basis", 1.25) - param("pro_alterung_je_pro", 0.5) * p.professionalism / 100.0


## Rücktrittschance × (1,3 − 0,6 × PRO/100).
static func pro_retire_factor(p: Player) -> float:
	if p.professionalism < 0:
		return 1.0
	return param("pro_ruecktritt_basis", 1.3) - param("pro_ruecktritt_je_pro", 0.6) * p.professionalism / 100.0


## Sprachenlernen (Englisch im Spiel, Abbau des Sprachabzugs im Markt) × (0,8 + 0,4 × PRO/100).
static func pro_language_factor(p: Player) -> float:
	if p.professionalism < 0:
		return 1.0
	return param("pro_sprache_basis", 0.8) + param("pro_sprache_je_pro", 0.4) * p.professionalism / 100.0


## Rücktritts-Zuschläge in Offseason-Woche 6 (V7) für einen Vereinslosen:
## {"kein_angebot", "nur_bank", "lange_vereinslos"} als Chancen (0 = trifft nicht zu).
## offered: hatte im Hauptfenster ein Angebot; starter_offer: davon eines als Starter;
## former_starter: war vor der Offseason Stammspieler in Tier 1; free_years: Jahre ohne
## Vertrag. Die Summe wird noch mit pro_retire_factor multipliziert.
## V8d (12.12.2026): „kein Angebot“ nur, wenn OVR unter rt_kein_angebot_ovr_max UND
## Reputation unter rt_kein_angebot_rep_max liegen (Stars warten weiter; fehlt der Wert,
## gibt es keine Grenze).
static func retire_surcharges(p: Player, offered: bool, starter_offer: bool, former_starter: bool,
		free_years: int) -> Dictionary:
	var result: Dictionary = {"kein_angebot": 0.0, "nur_bank": 0.0, "lange_vereinslos": 0.0}
	var below: bool = p.overall() < param("rt_kein_angebot_ovr_max", 999.0) \
			and float(p.reputation) < param("rt_kein_angebot_rep_max", 999.0)
	if not offered and below and p.age >= int(param("rt_kein_angebot_ab_alter", 20)):
		result["kein_angebot"] = param("rt_kein_angebot", 0.20)
	if offered and not starter_offer and (former_starter or p.reputation >= int(param("rt_nur_bank_rep", 60))):
		result["nur_bank"] = param("rt_nur_bank", 0.15)
	var from_year: int = int(param("rt_lange_frei_ab_jahren", 2))
	if free_years >= from_year:
		result["lange_vereinslos"] = param("rt_lange_frei_je_jahr", 0.10) * (free_years - from_year + 1)
	return result


## Reife-Schub (Offseason, Spieler im Team bis reife_schub_bis): alle fünf Werte steigen
## um reife_schub_anteil × (Potential − OVR), höchstens bis 99. Ohne Zufall.
static func youth_growth(p: Player) -> void:
	var delta: float = param("reife_schub_anteil", 0.15) * maxf(0.0, p.potential - p.overall())
	if delta <= 0.0:
		return
	p.mechanics = minf(99.0, p.mechanics + delta)
	p.laning = minf(99.0, p.laning + delta)
	p.macro = minf(99.0, p.macro + delta)
	p.teamwork = minf(99.0, p.teamwork + delta)
	p.mental = minf(99.0, p.mental + delta)


## SoloQ-Wachstum junger Vereinsloser (Offseason, bis fa_jung_bis): Mechanics und etwas
## Laning steigen um einen Anteil des Abstands zum Potential, die teamnahen Werte nicht.
static func soloq_growth(p: Player) -> void:
	var gap: float = maxf(0.0, p.potential - p.overall())
	p.mechanics = minf(99.0, p.mechanics + param("soloq_mec_anteil", 0.12) * gap)
	p.laning = minf(99.0, p.laning + param("soloq_lan_anteil", 0.06) * gap)


## Wertverlust eines Vereinslosen für ein Jahr ohne Team (Schritt V6, ohne Zufall):
## Teamwork am stärksten, dann Macro und Mental; Mechanics und Laning nur wenig (SoloQ).
## Der Verlust wächst mit den Jahren ohne Vertrag (fa_verlust_steigerung, bis
## fa_verlust_max). years < 1: kein Verlust.
static func free_agent_decline(p: Player, years: int) -> void:
	if years < 1:
		return
	var f: float = minf(param("fa_verlust_max", 2.0), 1.0 + param("fa_verlust_steigerung", 0.5) * (years - 1))
	p.teamwork = maxf(20.0, p.teamwork - param("fa_verlust_tea", 2.0) * f)
	p.macro = maxf(20.0, p.macro - param("fa_verlust_mac", 1.5) * f)
	p.mental = maxf(20.0, p.mental - param("fa_verlust_men", 1.0) * f)
	p.mechanics = maxf(20.0, p.mechanics - param("fa_verlust_mec", 0.3) * f)
	p.laning = maxf(20.0, p.laning - param("fa_verlust_lan", 0.3) * f)


static func _aging_row(age: int) -> Dictionary:
	for row: Dictionary in _aging:
		if age >= int(row["von"]) and age <= int(row["bis"]):
			return row
	return {}


## Wert zwischen key_min und key_max, x von 0 bis 1.
static func _between(row: Dictionary, key: String, x: float) -> float:
	var lo: float = float(row[key + "_min"])
	var hi: float = float(row[key + "_max"])
	return lo + x * (hi - lo)


## Wachstum bis höchstens zum Potential; liegt der Wert schon darüber, bleibt er.
static func _grow(value: float, delta: float, potential: int) -> float:
	if delta <= 0.0:
		return value
	return maxf(value, minf(value + delta, float(potential)))


## Rücktrittschance nach Alter in dieser Offseason (Alter nach der Alterung). GDD: ab 27
## Jahren 4 % pro Jahr über 26. Professionalität wirkt in World._retires
## (pro_retire_factor).
static func retire_chance(age: int) -> float:
	var start: int = int(param("ruecktritt_ab", 27))
	if age < start:
		return 0.0
	return param("ruecktritt_je_jahr", 0.04) * (age - (start - 1))


# --- Rookies ----------------------------------------------------------------

## Ein neues Talent einer Region auf einer Rolle. force_female: sicher eine Spielerin
## (Mindestzahl je Rolle); allow_female: Einstellung Spielerinnen. used: schon
## vergebene Gamertags (kleingeschrieben), wird ergänzt. regional: siehe region_value.
static func make_rookie(region: String, role: String, force_female: bool, allow_female: bool,
		rng: RiftSim.Rng, name_rng: RiftSim.Rng, used: Dictionary, regional: bool = true) -> Player:
	var p := Player.new()
	p.role = role
	var female: bool = force_female
	if not force_female and allow_female:
		female = rng.next_float() < param("spielerinnen_anteil", 0.08)
	p.gender = "f" if female else "m"

	var info: Dictionary = _regions.get(region, {})
	var language: String = _pick_weighted(info.get("sprachen", [["en", 1.0]]), rng)
	p.languages = PackedStringArray([language])
	var share_roll: float = rng.next_float()
	var value_roll: float = rng.next_float()
	if language == "en":
		p.english = 100.0
	elif share_roll < float(info.get("en_anteil", 1.0)):
		p.english = roundi(float(info.get("en_min", 30)) + value_roll * (float(info.get("en_max", 70)) - float(info.get("en_min", 30))))
	else:
		p.english = roundi(float(info.get("rest_min", 30)) + value_roll * (float(info.get("rest_max", 70)) - float(info.get("rest_min", 30))))

	# Rookie-Stärke je Region (V8a, regions.csv): Zuschlag bzw. Abschlag auf Potential und
	# Ziel-Overall, damit Talente zum Niveau ihrer Liga passen.
	p.potential = clampi(_rookie_potential(rng) + roundi(region_value(region, "rookie_pot_delta", regional)),
			int(param("rookie_pot_min", 60)), int(param("rookie_pot_max", 99)))
	var target: float = clampf(param("rookie_ovr_mittel", 64) + region_value(region, "rookie_ovr_delta", regional)
			+ rng.gauss() * param("rookie_ovr_streuung", 5),
			param("rookie_ovr_min", 50), param("rookie_ovr_max", 76))
	target = minf(target, p.potential - param("rookie_pot_abstand", 8))
	var focus: int = int(Season.FOCUS[role])
	var stats: Array[float] = []
	for i: int in 5:
		var bonus: float = param("rookie_fokus_bonus", 3) if i == focus else 0.0
		stats.append(float(clampi(roundi(target + rng.gauss() * param("rookie_wert_streuung", 4) + bonus), 20, 99)))
	p.mechanics = stats[0]
	p.laning = stats[1]
	p.macro = stats[2]
	p.teamwork = stats[3]
	p.mental = stats[4]
	p.charisma = clampi(roundi(param("rookie_cha_mittel", 55) + rng.gauss() * param("rookie_cha_streuung", 15)),
			int(param("rookie_cha_min", 15)), int(param("rookie_cha_max", 95)))
	p.age = rng.int_range(int(param("rookie_alter_min", 16)), int(param("rookie_alter_max", 17)))
	p.traits = _rookie_traits(p, rng)
	_make_names(p, language, female, name_rng, used)
	return p


## Potential eines Rookies: Grundwert gleichverteilt zwischen rookie_pot_basis_min
## und _max, dazu gleichverteilt ± rookie_pot_streuung. Mit rookie_genie_chance ein
## Generational Talent: Potential gleichverteilt zwischen rookie_genie_pot_min und
## _max. Zieht immer genau 3 Zufallszahlen.
static func _rookie_potential(rng: RiftSim.Rng) -> int:
	var genie_roll: float = rng.next_float()
	var a: float = rng.next_float()
	var b: float = rng.next_float()
	var value: float
	if genie_roll < param("rookie_genie_chance", 0.015):
		value = param("rookie_genie_pot_min", 88) + a * (param("rookie_genie_pot_max", 99) - param("rookie_genie_pot_min", 88))
	else:
		var spread: float = param("rookie_pot_streuung", 6)
		value = param("rookie_pot_basis_min", 72) + a * (param("rookie_pot_basis_max", 80) - param("rookie_pot_basis_min", 72)) \
				+ (-spread + b * 2.0 * spread)
	return clampi(roundi(value), int(param("rookie_pot_min", 60)), int(param("rookie_pot_max", 99)))


## Start-Traits: 1 oder 2 (traits_zwei_chance). Zuerst wird für jeden Trait mit
## eigener Chance (z. B. Langlebig 5 %) gewürfelt, dann gewichtet unter den Traits
## gezogen, deren Bedingung passt (z. B. Shotcaller nur bei MAC ≥ 70 und CHA ≥ 60).
static func _rookie_traits(p: Player, rng: RiftSim.Rng) -> PackedStringArray:
	var count: int = 2 if rng.next_float() < param("traits_zwei_chance", 0.4) else 1
	var traits: PackedStringArray = []
	for rule: Dictionary in _trait_rules:
		if float(rule["chance"]) > 0.0:
			var hit: bool = rng.next_float() < float(rule["chance"])
			if hit and traits.size() < count:
				traits.append(rule["trait"])
	while traits.size() < count:
		var options: Array = []
		for rule: Dictionary in _trait_rules:
			if float(rule["gewicht"]) > 0.0 and not traits.has(rule["trait"]) and _conditions_met(rule, p):
				options.append([rule["trait"], float(rule["gewicht"])])
		if options.is_empty():
			break
		traits.append(_pick_weighted(options, rng))
	return traits


static func _conditions_met(rule: Dictionary, p: Player) -> bool:
	for c: Dictionary in rule["bedingungen"]:
		if c["art"] == "rolle":
			if not (c["rollen"] as Array).has(p.role):
				return false
		else:
			var v: float = _stat_of(p, str(c["wert"]))
			var limit: float = float(c["zahl"])
			if (c["op"] == ">=" and v < limit) or (c["op"] == "<=" and v > limit):
				return false
	return true


static func _stat_of(p: Player, key: String) -> float:
	match key:
		"mec":
			return p.mechanics
		"lan":
			return p.laning
		"mac":
			return p.macro
		"tea":
			return p.teamwork
		"men":
			return p.mental
		"cha":
			return p.charisma
		"pot":
			return p.potential
	return 0.0


## Gewichtete Auswahl aus [[Wert, Gewicht], …].
static func _pick_weighted(options: Array, rng: RiftSim.Rng) -> Variant:
	var total: float = 0.0
	for o: Array in options:
		total += float(o[1])
	var x: float = rng.next_float() * total
	for o: Array in options:
		x -= float(o[1])
		if x < 0.0:
			return o[0]
	return options[options.size() - 1][0]


# --- Namen ------------------------------------------------------------------

## Realname und Gamertag. Gamertag nach einem der vier Muster aus dem GDD
## (Kulturbegriff, Lehnwort, Spielerei mit dem Realnamen, englisches Wort), nie
## doppelt (used, kleingeschrieben).
static func _make_names(p: Player, language: String, female: bool, rng: RiftSim.Rng, used: Dictionary) -> void:
	var given: String = _pick_name(language, "vorname", "f" if female else "m", rng)
	var family: String = _pick_name(language, "nachname", "", rng)
	p.real_name = ("%s %s" % [family, given]) if FAMILY_FIRST.has(language) else ("%s %s" % [given, family])
	var patterns: Array = [["kultur", param("name_kultur", 0.3)], ["lehnwort", param("name_lehnwort", 0.2)],
		["realname", param("name_realname", 0.25)], ["englisch", param("name_englisch", 0.25)]]
	var tag: String = ""
	for attempt: int in 40:
		var candidate: String = _tag(_pick_weighted(patterns, rng), language, given, family, rng)
		if not candidate.is_empty() and not used.has(candidate.to_lower()):
			tag = candidate
			break
	if tag.is_empty():  # Notlösung: Englisches Wort mit Zusatzbuchstaben
		var base: String = _tag("englisch", language, given, family, rng)
		var n: int = 1
		tag = base + "x"
		while used.has(tag.to_lower()):
			n += 1
			tag = base + "x".repeat(n)
	used[tag.to_lower()] = true
	p.nickname = tag


static func _pick_name(language: String, kind: String, sex: String, rng: RiftSim.Rng) -> String:
	var list: PackedStringArray = _names.get("%s|%s|%s" % [language, kind, sex], PackedStringArray())
	if list.is_empty():
		list = _names.get("en|%s|%s" % [kind, sex], PackedStringArray(["Alex"]))
	return list[rng.int_range(0, list.size() - 1)]


static func _tag(pattern: String, language: String, given: String, family: String, rng: RiftSim.Rng) -> String:
	match pattern:
		"kultur":
			var words: PackedStringArray = _names.get("%s|kultur|" % language, PackedStringArray())
			if not words.is_empty():
				return words[rng.int_range(0, words.size() - 1)]
		"lehnwort":
			var words: PackedStringArray = _names.get("*|lehnwort|", PackedStringArray())
			if not words.is_empty():
				return words[rng.int_range(0, words.size() - 1)]
		"realname":
			return _realname_tag(given, family, rng)
	var a: PackedStringArray = _names.get("*|englisch_a|", PackedStringArray(["Ash"]))
	var b: PackedStringArray = _names.get("*|englisch_b|", PackedStringArray(["fall"]))
	var w: PackedStringArray = _names.get("*|englisch_wort|", PackedStringArray(["Pebble"]))
	if rng.next_float() < 0.5:
		return a[rng.int_range(0, a.size() - 1)] + b[rng.int_range(0, b.size() - 1)]
	return w[rng.int_range(0, w.size() - 1)]


## Spielereien mit dem Realnamen: Verdopplung ("TaeTae"), Silbe plus Kürzel des
## Nachnamens ("MinJ"), angehängter Buchstabe ("Dohyunn"), Silbe plus Anhang ("Haobro").
static func _realname_tag(given: String, family: String, rng: RiftSim.Rng) -> String:
	var parts: PackedStringArray = given.replace(" ", "-").split("-", false)
	var first: String = parts[0] if not parts.is_empty() else given
	if parts.size() < 2 and first.length() > 4:
		first = first.substr(0, 3)  # westliche Namen: erste Silbe grob
	var joined: String = "".join(parts).to_lower().capitalize().replace(" ", "")
	match rng.int_range(0, 3):
		0:
			return first + first
		1:
			return first + family.substr(0, 1).to_upper()
		2:
			return joined + joined.substr(joined.length() - 1, 1)
	return first + NAME_SUFFIXES[rng.int_range(0, NAME_SUFFIXES.size() - 1)]
