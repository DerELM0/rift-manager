class_name TipText
extends RefCounted
## Formulierungen für Tooltips in Worten (Entscheidung 06.12.2026, GDD 15.5): Was ein
## Wert hier bedeutet, ohne Formeln. Rechenwege stehen im aufklappbaren Teil
## „So wird gerechnet“. Ohne Pronomen (Spielerinnen und Spieler).


## Einordnung gegen die Liga-Mitte: "über der Liga-Mitte" / "in der Liga-Mitte" /
## "unter der Liga-Mitte", "" ohne Band.
static func band(value: float, low: float, high: float) -> String:
	if low < 0.0 or high < 0.0:
		return ""
	if value > high:
		return "über der Liga-Mitte"
	if value < low:
		return "unter der Liga-Mitte"
	return "in der Liga-Mitte"


## Bedeutung eines Leistungswerts für die Rolle (Rang des Gewichts).
static func weight_rank(weights: Array, index: int, role_name: String) -> String:
	if weights.size() != 5:
		return ""
	var w: float = float(weights[index])
	var higher: int = 0
	var lower: int = 0
	for other: Variant in weights:
		if float(other) > w + 0.0001:
			higher += 1
		elif float(other) < w - 0.0001:
			lower += 1
	if higher <= 1:
		return "Einer der wichtigsten Werte für %s." % role_name
	if lower == 0:
		return "Für %s der unwichtigste Wert." % role_name
	return "Für %s mittel wichtig." % role_name


## Die zwei stärksten Leistungswerte: "Mechanics und Laning".
static func strongest(p: Player) -> String:
	var stats: Array[float] = p.stats()
	var order: Array[int] = [0, 1, 2, 3, 4]
	order.sort_custom(func(a: int, b: int) -> bool: return stats[a] > stats[b])
	return "%s und %s" % [WorldQuery.STAT_NAMES[order[0]], WorldQuery.STAT_NAMES[order[1]]]


## Potential-Sterne in Worten.
static func stars(value: float) -> String:
	var text: String = "Wenig Luft nach oben."
	if value >= 4.5:
		text = "Weltklasse-Potential."
	elif value >= 3.5:
		text = "Kann ein starker Spieler werden."
	elif value >= 2.5:
		text = "Solides Potential."
	return "Geschätzt %s von 5 Sternen: %s Die Sterne sind nur eine Schätzung; genauer wird es später über Scouting." % [
			UiFormat.decimal(value, 1), text]


## Reputation in Worten.
static func reputation(rep: int) -> String:
	if rep < 0:
		return "noch keine Einschätzung"
	if rep >= 80:
		return "ein Star der Szene"
	if rep >= 60:
		return "bekannt"
	if rep >= 40:
		return "solide bekannt"
	return "noch wenig bekannt"


## Formanteil (−1 bis +1) in Worten: "etwas besser als erwartet".
static func form(form_part: float) -> String:
	if form_part > 0.33:
		return "deutlich besser als erwartet"
	if form_part > 0.07:
		return "etwas besser als erwartet"
	if form_part >= -0.07:
		return "etwa wie erwartet"
	if form_part >= -0.33:
		return "etwas schwächer als erwartet"
	return "deutlich schwächer als erwartet"


## Team-Moral in Worten.
static func morale(value: float) -> String:
	if value > 0.4:
		return "sehr gut"
	if value > 0.1:
		return "gut"
	if value >= -0.1:
		return "ausgeglichen"
	if value >= -0.4:
		return "gedrückt"
	return "am Boden"


## Teamwork-Faktor der Chemistry im Match (V8b: über chem_knie wirkt jeder Punkt nur
## × chem_oben_faktor), wie in MatchSim._prep_team.
static func chemistry_factor(value: float) -> float:
	var knee: float = PlayerGenerator.param("chem_knie", 100.0)
	var eff: float = value
	if eff > knee:
		eff = knee + (eff - knee) * PlayerGenerator.param("chem_oben_faktor", 1.0)
	return 0.80 + 0.40 * eff / 100.0


## Rechenweg zum Chemistry-Faktor (für „So wird gerechnet“).
static func chemistry_calc(value: float) -> String:
	var knee: float = PlayerGenerator.param("chem_knie", 100.0)
	var factor: float = chemistry_factor(value)
	if value > knee:
		return "Über %s zählt jeder Punkt nur × %s: wirksam %s. Im Match: Teamwork × (0,80 + 0,40 × %s / 100) = × %s" % [
				UiFormat.decimal(knee, 0), UiFormat.decimal(PlayerGenerator.param("chem_oben_faktor", 1.0), 2),
				UiFormat.decimal((factor - 0.80) / 0.40 * 100.0, 1), UiFormat.decimal((factor - 0.80) / 0.40 * 100.0, 1),
				UiFormat.decimal(factor, 2)]
	return "Im Match: Teamwork × (0,80 + 0,40 × %s / 100) = × %s" % [UiFormat.decimal(value, 0), UiFormat.decimal(factor, 2)]


## Chemistry in Worten.
static func chemistry(value: float) -> String:
	if value >= 75.0:
		return "sehr gut eingespielt"
	if value >= 55.0:
		return "gut eingespielt"
	if value >= 40.0:
		return "noch nicht ganz eingespielt"
	return "kaum eingespielt"


## Stufe eines Coach-Werts.
static func coach_level(value: int) -> String:
	if value >= 75:
		return "stark"
	if value >= 55:
		return "ordentlich"
	return "schwach"


## Saisonform-Zuschlag in Sätzen (Beispiel im GDD 15.5): wie stark über oder unter dem
## OVR, woher (Form, Moral) und wie sich die Spanne entwickelt.
static func season_bonus(name: String, bonus: float, span: float, form_part: float, has_form: bool,
		morale_value: float) -> String:
	var ratio: float = bonus / maxf(0.01, span)
	var how: String = "etwa auf Höhe des eigenen OVR"
	if ratio > 0.5:
		how = "deutlich besser als der eigene OVR"
	elif ratio > 0.05:
		how = "etwas besser als der eigene OVR"
	elif ratio < -0.5:
		how = "deutlich schwächer als der eigene OVR"
	elif ratio < -0.05:
		how = "etwas schwächer als der eigene OVR"
	var form_word: String = "noch offen"
	var form_sign: int = 0
	if has_form:
		form_word = "über dem Schnitt" if form_part > 0.07 else ("unter dem Schnitt" if form_part < -0.07 else "im Schnitt")
		form_sign = 1 if form_part > 0.07 else (-1 if form_part < -0.07 else 0)
	var morale_word: String = "hoch" if morale_value > 0.1 else ("niedrig" if morale_value < -0.1 else "ausgeglichen")
	var morale_sign: int = 1 if morale_value > 0.1 else (-1 if morale_value < -0.1 else 0)
	var joiner: String = "aber" if form_sign * morale_sign < 0 else "und"
	var end: String = ("Gegen Saisonende wird dieser Effekt größer." if span < 3.0
			else "Jetzt zum Saisonende wirkt dieser Effekt am stärksten.")
	return "%s spielt gerade %s. Die eigene [[spielerform|Form]] ist %s, %s die [[team_moral|Team-Moral]] ist %s. %s" % [
			Lexikon.escape(name), how, form_word, joiner, morale_word, end]
