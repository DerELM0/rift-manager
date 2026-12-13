class_name MoraleText
extends RefCounted
## Texte und Tooltips für Moral v1 (V9d): Zufriedenheit mit Aufschlüsselung je Faktor (in
## Worten und Zahl, wie in Crusader Kings 3), Stimmung als Symbol, Wechselwunsch mit Grund.
## Liest nur; die Werte rechnen MoraleRules und World.satisfaction_detail.

## Hauptgrund eines Wechselwunschs in Worten.
const GRUENDE: Dictionary = {"rolle": "spielt zu selten", "gehalt": "fühlt sich unterbezahlt",
	"erfolg": "Team bleibt hinter seinem Anspruch", "chemie": "passt nicht ins Team",
	"heimat": "fühlt sich fremd (Heimat, Sprache)"}


## Kurztext für Tabellen: Wert, bei Wechselwunsch „· will weg“.
static func value_text(p: Player) -> String:
	if p.satisfaction < 0.0:
		return UiFormat.NONE
	return "%d%s" % [roundi(p.satisfaction), " · will weg" if not p.transfer_wish.is_empty() else ""]


static func color(p: Player) -> Color:
	if not p.transfer_wish.is_empty() or (p.satisfaction >= 0.0 and p.satisfaction < MoraleRules.param("wunsch_schwelle", 35)):
		return UiPalette.BAD
	if p.satisfaction >= 0.0 and p.satisfaction < 50.0:
		return UiPalette.WARN
	return UiPalette.TEXT


## Zufriedenheit in einem Wort.
static func word(value: float) -> String:
	if value < 0.0:
		return "noch ohne Wert"
	if value < 35.0:
		return "sehr unzufrieden"
	if value < 50.0:
		return "unzufrieden"
	if value < 65.0:
		return "zufrieden"
	if value < 80.0:
		return "sehr zufrieden"
	return "glücklich"


## Stimmung als Symbol (▲ gut, ● normal, ▼ schlecht) und in Worten.
static func mood_symbol(m: float) -> String:
	return "▲" if m > 0.25 else ("▼" if m < -0.25 else "●")


static func mood_word(m: float) -> String:
	return "gut gelaunt" if m > 0.25 else ("schlecht gelaunt" if m < -0.25 else "ausgeglichen")


## Tooltip zur Zufriedenheit: je Faktor Zahl und Satz, Zielwert, Wechselwunsch; Rechenweg im
## aufklappbaren Teil. detail aus World.satisfaction_detail.
static func tip(p: Player, detail: Dictionary) -> Dictionary:
	var name: String = Lexikon.escape(p.display_name())
	if detail.is_empty() or p.satisfaction < 0.0:
		return {"title": "Zufriedenheit", "entry": "zufriedenheit",
			"text": "%s hat noch keinen Wert (vereinslos oder gerade gewechselt; der erste Wert kommt mit dem nächsten "
			% name + "monatlichen Update)."}
	var parts: Dictionary = detail["parts"]
	var inputs: Dictionary = detail["inputs"]
	var target: float = float(detail["target"])
	var lines: PackedStringArray = []
	for key: String in MoraleRules.TEILE:
		var v: float = float(parts.get(key, 0.0))
		var color: String = (UiPalette.GOOD if v > 0.5 else (UiPalette.BAD if v < -0.5 else UiPalette.TEXT_MUTED)).to_html(false)
		lines.append("[color=%s]%+d[/color]  %s: %s" % [color, roundi(v), MoraleRules.NAMEN[key], _factor_words(p, key, inputs)])
	var text: String = "%s ist %s (%d). Der Wert folgt langsam dem Zielwert %d:\n%s" % [name, word(p.satisfaction),
			roundi(p.satisfaction), roundi(target), "\n".join(lines)]
	if not p.transfer_wish.is_empty():
		text += "\n[b]Wechselwunsch:[/b] %s. Er hört sich Angebote anderer Teams an und verlängert ungern." % \
				GRUENDE.get(p.transfer_wish, p.transfer_wish)
	elif p.satisfaction_low > 0:
		text += "\nSchon %d Update(s) unter %d; bleibt er dort, will er wechseln." % [p.satisfaction_low,
				roundi(MoraleRules.param("wunsch_schwelle", 35))]
	var details: String = ("Ziel = Grundwert %d + Summe der Faktoren = %d (begrenzt 0–100). Alle %d Wochen: neu = alt + %d %% × "
			+ "(Ziel − alt). Wechselwunsch nach %d Updates in Folge unter %d, er endet ab %d. Die Stimmung zählt nicht mit.") % [
			roundi(MoraleRules.param("basis", 60)), roundi(target), roundi(MoraleRules.param("update_wochen", 4)),
			roundi(100.0 * MoraleRules.param("anpassung", 0.35) * TraitRules.satisfaction_inertia(p)),
			roundi(MoraleRules.param("wunsch_updates", 2)), roundi(MoraleRules.param("wunsch_schwelle", 35)),
			roundi(MoraleRules.param("wunsch_ende", 45))]
	return {"title": "Zufriedenheit %d" % roundi(p.satisfaction), "text": text, "details": details, "entry": "zufriedenheit"}


static func _factor_words(p: Player, key: String, inputs: Dictionary) -> String:
	match key:
		"rolle":
			var share: float = float(inputs.get("share", -1.0))
			if share < 0.0:
				return "Stammspieler" if bool(inputs.get("starter", false)) else "Ersatzspieler (noch kaum Spiele im Jahr)"
			return "spielt %d %% der Spiele" % roundi(100.0 * share)
		"gehalt":
			var pay: float = float(inputs.get("pay", -1.0))
			if pay < 0.0:
				return "ohne Vertrag"
			return "Gehalt %d %% seiner Forderung" % roundi(100.0 * pay)
		"erfolg":
			var success: float = float(inputs.get("success", -1.0))
			if success < 0.0:
				return "noch kein Split gespielt"
			return "Team-Platzierung %d %%, Anspruch %d %%" % [roundi(100.0 * success), roundi(100.0 * MoraleRules.ambition(p))]
		"chemie":
			return "Chemistry %d" % roundi(float(inputs.get("chemistry", 50.0)))
		"heimat":
			var bits: PackedStringArray = []
			if not bool(inputs.get("native", true)):
				bits.append("Import, %d Jahr(e) in der Region" % int(inputs.get("years", 0)))
			if not bool(inputs.get("team_language", true)):
				bits.append("spricht die Teamsprache nicht (Englisch %d)" % roundi(float(inputs.get("english", 0.0))))
			return ", ".join(bits) if not bits.is_empty() else "zu Hause"
	return ""
