class_name MoraleRules
extends RefCounted
## Moral v1 (Schritt V9d, 13.12.2026): Stimmung, Zufriedenheit und Wechselwunsch. Reine
## Logik, Werte aus data/default/morale.csv (lädt die Database, register()).
##
## Zwei Ebenen:
## - Stimmung (kurzfristig, nur Anzeige): aus der Team-Moral (Team.morale, klingt nach
##   Siegen und Niederlagen von selbst ab), der eigenen Form und dem Bankplatz. Wird nicht
##   gespeichert und löst nie einen Wechselwunsch aus.
## - Zufriedenheit 0–100 (langfristig, Player.satisfaction): alle update_wochen Wochen
##   bewegt sie sich um anpassung × Abstand auf den Zielwert zu (Trägheit). Zielwert =
##   basis + Summe der Faktoren (TEILE). Traits ändern die Gewichte (Bausteine
##   zufriedenheit und zufriedenheit_traegheit in traits.csv).
## - Wechselwunsch: Zufriedenheit wunsch_updates Updates in Folge unter wunsch_schwelle;
##   endet ab wunsch_ende oder mit dem Wechsel. Grund = der Faktor mit dem größten Abzug.
##
## Die Welt liefert die Eingaben (World.satisfaction_inputs); hier wird nur gerechnet.

## Faktoren der Zufriedenheit in fester Reihenfolge (Schlüssel = teil im Trait-Baustein).
const TEILE: Array[String] = ["rolle", "gehalt", "erfolg", "chemie", "heimat"]
## Anzeigenamen der Faktoren.
const NAMEN: Dictionary = {"rolle": "Rolle und Spielzeit", "gehalt": "Gehalt", "erfolg": "Erfolg gegen Anspruch",
	"chemie": "Team-Chemistry", "heimat": "Heimat und Sprache"}

static var _params: Dictionary = {}


static func register(params: Dictionary) -> void:
	_params = params


static func is_ready() -> bool:
	return not _params.is_empty()


static func param(key: String, fallback: float = 0.0) -> float:
	return float(_params.get(key, fallback))


## Gebrochenes Versprechen (GM-Modus F5, 19.12.2026; wird ab GM3 angewendet): Abzug an
## Zufriedenheit (versprechen_bruch × Trait-Faktor), ob sofort ein Wechselwunsch entsteht, und
## wie viele Jahre der Spieler danach keine neuen Versprechen annimmt.
static func promise_break(p: Player) -> Dictionary:
	return {"abzug": param("versprechen_bruch", 25.0) * TraitRules.promise_break_factor(p),
		"wunsch": TraitRules.promise_break_wish(p),
		"sperre_jahre": TraitRules.promise_block_years(p, param("versprechen_sperre_jahre", 1.0))}


## Anspruch 0–1 aus OVR und Reputation; Rookies (bis anspruch_rookie_alter) halb so hoch.
static func ambition(p: Player) -> float:
	var lo: float = param("anspruch_ovr_von", 65)
	var hi: float = maxf(lo + 1.0, param("anspruch_ovr_bis", 90))
	var a: float = param("anspruch_ovr_anteil", 0.6) * clampf((p.overall() - lo) / (hi - lo), 0.0, 1.0) \
			+ param("anspruch_rep_anteil", 0.4) * clampf(maxf(0.0, float(p.reputation)) / 100.0, 0.0, 1.0)
	if p.age <= int(param("anspruch_rookie_alter", 19)):
		a *= 0.5
	return clampf(a, 0.0, 1.0)


## Beiträge der Faktoren zum Zielwert (Teil -> Punkte, schon mit Trait-Faktoren).
## inputs (World.satisfaction_inputs): "share" (Spielanteil 0–1, −1 = zu wenige Spiele),
## "starter" (bool), "pay" (Gehalt / Forderung, −1 = ohne Vertrag), "success" (Platz-Wert
## 0–1, −1 = noch kein Split), "chemistry" (0–100), "native" (bool), "years" (Jahre in der
## Region), "team_language" (bool: spricht die Teamsprache), "english" (0–100).
static func target_parts(p: Player, inputs: Dictionary) -> Dictionary:
	var parts: Dictionary = {}
	var a: float = ambition(p)
	# Rolle und Spielzeit (stärkster Faktor)
	var share: float = float(inputs.get("share", -1.0))
	if share < 0.0:
		share = 1.0 if bool(inputs.get("starter", false)) else param("rolle_bank_annahme", 0.25)
	var full: float = maxf(0.01, param("rolle_voll", 0.8))
	var plus: float = param("rolle_plus", 8)
	var role: float = plus
	if share < full:
		var low: float = param("rolle_min", -40) * lerpf(param("rolle_anspruch_min", 0.4), 1.0, a)
		role = lerpf(low, plus, share / full)
	parts["rolle"] = role
	# Gehalt im Vergleich zur Forderung
	var pay: float = float(inputs.get("pay", -1.0))
	var money: float = 0.0
	if pay >= 0.0:
		if pay < param("gehalt_ok", 0.85):
			money = maxf(param("gehalt_min", -20), (pay - param("gehalt_ok", 0.85)) * param("gehalt_gewicht", 60))
		elif pay > 1.0:
			money = minf(param("gehalt_plus", 5), (pay - 1.0) * param("gehalt_plus_gewicht", 30))
	parts["gehalt"] = money
	# Erfolg gegen Anspruch
	var success: float = float(inputs.get("success", -1.0))
	var result: float = 0.0
	if success >= 0.0:
		result = clampf(param("erfolg_gewicht", 25) * (success - a), param("erfolg_min", -20), param("erfolg_plus", 10))
	parts["erfolg"] = result
	# Team-Chemistry (nur Chemistry -> Zufriedenheit, keine Rückkopplung)
	parts["chemie"] = param("chemie_gewicht", 8) * (float(inputs.get("chemistry", 50.0)) - 50.0) / 50.0
	# Heimat und Sprache (Importe, Spieler ohne Teamsprache)
	var home: float = 0.0
	if not bool(inputs.get("native", true)):
		home -= param("heimat_import", 8) * maxf(0.0, 1.0 - float(inputs.get("years", 0)) / maxf(1.0, param("heimat_jahre", 3)))
	if not bool(inputs.get("team_language", true)):
		home -= param("sprache", 6) * clampf(1.0 - float(inputs.get("english", 0.0)) / 100.0, 0.0, 1.0)
	parts["heimat"] = home
	for key: String in TEILE:
		parts[key] = float(parts[key]) * TraitRules.satisfaction_factor(p, key)
	# Erfolg auch mit Traits in den Grenzen: Eine Niederlagenserie allein darf keinen
	# Wechselwunsch auslösen (basis + erfolg_min bleibt über wunsch_schwelle).
	parts["erfolg"] = clampf(float(parts["erfolg"]), param("erfolg_min", -20), param("erfolg_plus", 10))
	return parts


## Zielwert 0–100 aus den Beiträgen.
static func target_of(parts: Dictionary) -> float:
	var total: float = param("basis", 60)
	for key: String in TEILE:
		total += float(parts.get(key, 0.0))
	return clampf(total, 0.0, 100.0)


## Ein Update: Zufriedenheit Richtung Ziel (Trägheit, Traits), Wechselwunsch prüfen.
## Gibt den Grund zurück, wenn in diesem Update ein Wechselwunsch neu entsteht, sonst "".
static func step(p: Player, parts: Dictionary) -> String:
	if p.satisfaction < 0.0:
		p.satisfaction = param("start", 65)
	var rate: float = clampf(param("anpassung", 0.35) * TraitRules.satisfaction_inertia(p), 0.0, 1.0)
	p.satisfaction = clampf(p.satisfaction + (target_of(parts) - p.satisfaction) * rate, 0.0, 100.0)
	if p.satisfaction < param("wunsch_schwelle", 35):
		p.satisfaction_low += 1
	else:
		p.satisfaction_low = 0
	if not p.transfer_wish.is_empty():
		if p.satisfaction >= param("wunsch_ende", 45):
			p.transfer_wish = ""
		return ""
	if p.satisfaction_low >= TraitRules.wish_updates(p, int(param("wunsch_updates", 2))):
		p.transfer_wish = main_reason(parts)
		return p.transfer_wish
	return ""


## Faktor mit dem größten Abzug (Hauptgrund), "rolle" wenn keiner negativ ist.
static func main_reason(parts: Dictionary) -> String:
	var worst: String = "rolle"
	var worst_value: float = INF
	for key: String in TEILE:
		if float(parts.get(key, 0.0)) < worst_value:
			worst_value = float(parts.get(key, 0.0))
			worst = key
	return worst


## Neues Team: Zufriedenheit auf den Startwert, kein Wechselwunsch.
static func reset_for_new_team(p: Player) -> void:
	p.satisfaction = param("start", 65) if is_ready() else -1.0
	p.satisfaction_low = 0
	p.transfer_wish = ""


## Stimmung −1 bis 1 (nur Anzeige): Team-Moral, eigene Form, Bankplatz.
static func mood(p: Player, team_morale: float, starter: bool) -> float:
	var form_part: float = 0.0
	if p.has_form():
		form_part = (p.form - float(RiftSim.DEFAULTS["formCenter"])) / 15.0
	var value: float = param("stimmung_team", 1.0) * team_morale + param("stimmung_form", 0.5) * form_part
	if not starter:
		value -= param("stimmung_bank", 0.3)
	return clampf(value, -1.0, 1.0)


## Wirkung des Wechselwunschs auf das U der Verlängerung (0 ohne Wunsch).
static func extension_malus(p: Player) -> float:
	return param("wunsch_verlaengerung", 0.15) if not p.transfer_wish.is_empty() else 0.0


## Wirkung des Wechselwunschs auf die Hürde für Angebote anderer Teams (0 ohne Wunsch).
static func transfer_bonus(p: Player) -> float:
	return param("wunsch_wechsel", 0.1) if not p.transfer_wish.is_empty() else 0.0
