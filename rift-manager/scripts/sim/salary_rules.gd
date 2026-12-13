class_name SalaryRules
extends RefCounted
## Gehaltsregeln je Region (Schritt V9, 13.12.2026): Mindestgehalt, Salary Cap (weich, mit
## Luxussteuer), Star-Rabatt und Einzel-Obergrenze nach Spieler-Stufe. Reine Logik,
## Daten aus data/default/salary_rules.csv (eine Zeile je Region, lädt die Database).
##
## Cap-Summe eines Teams = Summe der top_n höchsten Gehälter; bis star_rabatt_max Spieler,
## die das Star-Kriterium erfüllen (Titelpunkte der letzten Jahre), zählen nur mit
## (1 − star_rabatt). Luxussteuer: progressiv in Stufen über der Schwelle (in Prozent der
## Schwelle, z. B. "100-150:25" = 25 % auf den Teil zwischen 100 % und 150 %); die
## Toleranz verschiebt den Beginn (Schwelle × (1 + Toleranz)).

## Region -> {"cap_typ", "schwelle", "untergrenze", "top_n", "stufen" ([[von, bis, satz]]),
## "toleranz", "mindestgehalt", "star_rabatt", "star_rabatt_max", "star_punkte",
## "star_jahre", "einzel" ({"S": Anteil, …}), "quelle"}.
static var _rules: Dictionary = {}


static func register(rules: Dictionary) -> void:
	_rules = rules


static func is_ready() -> bool:
	return not _rules.is_empty()


static func rule(region: String) -> Dictionary:
	return _rules.get(region, {})


## Hat die Region einen Cap (weich)?
static func has_cap(region: String) -> bool:
	return str(rule(region).get("cap_typ", "keiner")) == "soft" and int(rule(region).get("schwelle", 0)) > 0


static func threshold(region: String) -> int:
	return int(rule(region).get("schwelle", 0))


static func floor_value(region: String) -> int:
	return int(rule(region).get("untergrenze", 0))


## Mindestgehalt pro Jahr in € (0 = keins).
static func min_salary(region: String) -> int:
	return int(rule(region).get("mindestgehalt", 0))


## Stufe eines Spielers für die Einzel-Obergrenze: "S", "A" oder "B" (Werte in market.csv).
static func tier_of(p: Player) -> String:
	if p.reputation >= MarketRules.param("stufe_s_rep", 85) or p.overall() >= MarketRules.param("stufe_s_ovr", 88):
		return "S"
	if p.reputation >= MarketRules.param("stufe_a_rep", 70) or p.overall() >= MarketRules.param("stufe_a_ovr", 82):
		return "A"
	return "B"


## Einzel-Obergrenze in € für den Spieler in der Region (−1 = keine).
static func individual_cap(p: Player, region: String) -> int:
	var shares: Dictionary = rule(region).get("einzel", {})
	if shares.is_empty() or threshold(region) <= 0:
		return -1
	return roundi(float(shares.get(tier_of(p), 0.0)) * threshold(region))


## Gehalt nach den Regeln der Region: mindestens das Mindestgehalt, höchstens die
## Einzel-Obergrenze (gerundet wie die Gehälter).
static func clamp_salary(p: Player, region: String, salary: int) -> int:
	var result: int = salary
	var top: int = individual_cap(p, region)
	if top >= 0:
		result = mini(result, top)
	return maxi(result, min_salary(region))


## Titelpunkte eines Spielers in den letzten star_jahre Jahren bis einschließlich year.
static func title_points(p: Player, year: int, years: int) -> int:
	var total: int = 0
	for key: Variant in p.title_points:
		var y: int = int(key)
		if y <= year and y > year - years:
			total += int(p.title_points[key])
	return total


## Punkte für die Titel einer Saison (Erfolge mit Einsatz, Werte in market.csv).
static func points_for(honors: Dictionary) -> int:
	return int(honors.get("liga_titel", 0)) * int(MarketRules.param("titelpunkte_liga", 2)) \
			+ int(honors.get("first_stand", 0)) * int(MarketRules.param("titelpunkte_first_stand", 3)) \
			+ int(honors.get("msi", 0)) * int(MarketRules.param("titelpunkte_msi", 4)) \
			+ int(honors.get("worlds", 0)) * int(MarketRules.param("titelpunkte_worlds", 6))


## Erfüllt der Spieler das Star-Kriterium der Region (für den Star-Rabatt)?
static func is_cap_star(p: Player, region: String, year: int) -> bool:
	var r: Dictionary = rule(region)
	if float(r.get("star_rabatt", 0.0)) <= 0.0 or int(r.get("star_punkte", 0)) <= 0:
		return false
	return title_points(p, year, int(r.get("star_jahre", 3))) >= int(r.get("star_punkte", 0))


## Cap-Summe: entries = [[Player, Gehalt], …]. Star-Rabatt für die bestbezahlten Stars
## (höchstens star_rabatt_max), dann die top_n höchsten (rabattierten) Gehälter.
static func cap_sum(entries: Array, region: String, year: int) -> int:
	var r: Dictionary = rule(region)
	var discount: float = float(r.get("star_rabatt", 0.0))
	var stars_left: int = int(r.get("star_rabatt_max", 0))
	var sorted: Array = entries.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return int(a[1]) > int(b[1]))
	var values: Array[int] = []
	for e: Array in sorted:
		var salary: int = int(e[1])
		if stars_left > 0 and discount > 0.0 and e[0] != null and is_cap_star(e[0], region, year):
			salary = roundi(salary * (1.0 - discount))
			stars_left -= 1
		values.append(salary)
	values.sort()
	values.reverse()
	var total: int = 0
	for i: int in mini(int(r.get("top_n", 5)), values.size()):
		total += values[i]
	return total


## Schwelle, ab der Steuer anfällt (mit Toleranz).
static func tax_start(region: String) -> int:
	return roundi(threshold(region) * (1.0 + float(rule(region).get("toleranz", 0.0))))


## Luxussteuer in € für eine Cap-Summe (progressiv in Stufen, Prozent der Schwelle).
static func tax_for(region: String, total: int) -> int:
	if not has_cap(region):
		return 0
	var base: float = threshold(region)
	var start: float = tax_start(region)
	if total <= start:
		return 0
	var tax: float = 0.0
	for stage: Array in rule(region).get("stufen", []):
		var low: float = maxf(start, base * float(stage[0]) / 100.0)
		var high: float = base * float(stage[1]) / 100.0 if float(stage[1]) > 0.0 else INF
		if total > low:
			tax += (minf(total, high) - low) * float(stage[2]) / 100.0
	return roundi(tax)


## Steuerstufen aus "100-150:25;150-200:35;250+:60" -> [[100, 150, 25], …, [250, 0, 60]]
## (bis 0 = ohne Ende).
static func parse_stages(text: String) -> Array:
	var stages: Array = []
	for part: String in text.split(";", false):
		var bits: PackedStringArray = part.strip_edges().split(":")
		if bits.size() != 2:
			continue
		var range_text: String = bits[0].strip_edges()
		var low: float = 0.0
		var high: float = 0.0
		if range_text.ends_with("+"):
			low = range_text.trim_suffix("+").to_float()
		else:
			var r: PackedStringArray = range_text.split("-")
			low = r[0].to_float()
			high = r[1].to_float() if r.size() > 1 else 0.0
		stages.append([low, high, bits[1].strip_edges().to_float()])
	return stages
