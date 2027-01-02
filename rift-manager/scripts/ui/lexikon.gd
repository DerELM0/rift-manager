class_name Lexikon
extends RefCounted
## Begriffe des Spiels für Tooltips und die Seite Welt › Lexikon (Plan UI3, GDD 15.5).
##
## Jeder Eintrag ist zweistufig (Entscheidung 06.12.2026):
##   kurz     in Worten, ohne Formeln (wie ein Tooltip, für Spieler)
##   details  „So wird gerechnet“: Formeln, Zahlen, Rechenweg (aufklappbar)
## Freie Texte stehen in data/default/lexikon.csv (id, kategorie, titel, kurz, details).
## Im Text verlinkt [[id]] (Titel des Eintrags) oder [[id|Text]] auf einen anderen Eintrag.
## Automatisch aus den Daten entstehen:
##   trait:<Name>    aus traits.csv (Art, Tooltip)
##   wert:<Kürzel>   MEC, LAN, MAC, TEA, MEN mit den OVR-Gewichten je Rolle (RiftSim.W)
##   rolle:<Rolle>   TOP, JGL, MID, ADC, SUP mit Gewichten
##   vorstand:<id>   aus boards.csv (Name, Beschreibung, Gewichte)
##   liga:<id>       aus leagues.csv (Region, Stufe, Teams, Plätze, Importe, Budget)
## Steht eine automatische id auch in lexikon.csv, ersetzt der CSV-Text den Kurztext;
## die Zahlen aus den Daten (Gewichte, Plätze) kommen unter die Details.
##
##   Lexikon.tip_data("saisonform")     # Inhalt für einen Tooltip (Tooltips.attach)
##   Lexikon.to_bbcode("Siehe [[chemistry]].")

const CSV_PATH: String = "res://data/default/lexikon.csv"
const BOARDS_PATH: String = "res://data/default/boards.csv"
## Kategorien in der Reihenfolge der Seite.
const CATEGORIES: Array[String] = ["Werte", "Spieler", "Traits", "Teamwerte", "Match", "Markt", "Wettbewerbe"]
const ROLE_NAMES: Dictionary = {"TOP": "Top", "JGL": "Jungle", "MID": "Mid", "ADC": "ADC", "SUP": "Support"}
const STAT_KEYS: Array[String] = ["MEC", "LAN", "MAC", "TEA", "MEN"]
const STAT_NAMES: Dictionary = {"MEC": "Mechanics", "LAN": "Laning", "MAC": "Macro", "TEA": "Teamwork",
		"MEN": "Mental", "REP": "Reputation", "CHA": "Charisma", "POT": "Potential", "PRO": "Professionalität"}

## id -> {"id", "kategorie", "titel", "kurz", "details"}
static var _entries: Dictionary = {}
static var _order: Array[String] = []
static var _loaded: bool = false


## Lädt beim ersten Zugriff (CSV und automatische Einträge). reload = neu einlesen.
static func ensure_loaded(reload: bool = false) -> void:
	if _loaded and not reload:
		return
	_loaded = true
	_entries.clear()
	_order.clear()
	var free: Dictionary = _read_csv()
	_add_auto_entries(free)
	for id: String in free:
		if not _entries.has(id):
			_add(free[id])
	_order.sort_custom(func(a: String, b: String) -> bool:
		return str(_entries[a]["titel"]).to_lower() < str(_entries[b]["titel"]).to_lower())


static func has(id: String) -> bool:
	ensure_loaded()
	return _entries.has(id)


## Eintrag oder {} (Schlüssel id, kategorie, titel, kurz, details).
static func entry(id: String) -> Dictionary:
	ensure_loaded()
	return _entries.get(id, {})


## Alle Einträge, alphabetisch nach Titel.
static func all() -> Array[Dictionary]:
	ensure_loaded()
	var result: Array[Dictionary] = []
	for id: String in _order:
		result.append(_entries[id])
	return result


static func title(id: String) -> String:
	var e: Dictionary = entry(id)
	return str(e.get("titel", id))


## Kurztext des Eintrags (in Worten) als BBCode.
static func body(id: String) -> String:
	var e: Dictionary = entry(id)
	if e.is_empty():
		return "Kein Eintrag „%s“." % escape(id)
	return to_bbcode(str(e["kurz"]))


## Details „So wird gerechnet“ als BBCode ("" = keine).
static func details(id: String) -> String:
	return to_bbcode(str(entry(id).get("details", "")))


## Inhalt eines Tooltips für einen Eintrag (für Tooltips.attach):
## {"title", "text", "details", "entry"}. here: Sätze in Worten, was der Wert hier
## bedeutet (ersetzt den Kurztext); calc: Rechenweg mit den aktuellen Zahlen (steht
## vor den allgemeinen Details und ist nur aufgeklappt zu sehen).
static func tip_data(id: String, here: String = "", calc: String = "") -> Dictionary:
	if not has(id):
		return {"text": here if not here.is_empty() else escape(id), "details": calc}
	var e: Dictionary = entry(id)
	var parts: PackedStringArray = []
	for part: String in [calc, str(e.get("details", ""))]:
		if not part.is_empty():
			parts.append(part)
	return {"title": escape(title(id)), "text": here if not here.is_empty() else str(e["kurz"]),
			"details": "\n\n".join(parts), "entry": id}


## Link-Markup für Texte, die im Code entstehen: [[id|Text]].
static func link(id: String, text: String = "") -> String:
	return "[[%s|%s]]" % [id, text if not text.is_empty() else title(id)]


## [[id]] und [[id|Text]] als [url]-Links; alles andere bleibt (BBCode erlaubt).
## Links auf unbekannte Einträge werden zu einfachem Text.
static func to_bbcode(text: String) -> String:
	var out: String = ""
	var pos: int = 0
	while true:
		var start: int = text.find("[[", pos)
		if start < 0:
			break
		var stop: int = text.find("]]", start)
		if stop < 0:
			break
		out += text.substr(pos, start - pos)
		var inner: String = text.substr(start + 2, stop - start - 2)
		var id: String = inner.get_slice("|", 0).strip_edges()
		var shown: String = inner.get_slice("|", 1) if inner.contains("|") else title(id)
		if id.begins_with("open:") or has(id):
			out += "[url=%s][color=#%s]%s[/color][/url]" % [id, UiPalette.ACCENT.to_html(false), shown]
		else:
			out += shown
		pos = stop + 2
	return out + text.substr(pos)


## Eckige Klammern in einfachem Text unschädlich machen (für BBCode).
static func escape(text: String) -> String:
	return text.replace("[", "[lb]")


# --- Laden ------------------------------------------------------------------------

static func _add(e: Dictionary) -> void:
	var id: String = e["id"]
	if not _entries.has(id):
		_order.append(id)
	_entries[id] = e


static func _read_csv() -> Dictionary:
	var result: Dictionary = {}
	var rows: Array[Dictionary] = _csv_rows(CSV_PATH)
	for row: Dictionary in rows:
		var id: String = str(row.get("id", "")).strip_edges()
		if id.is_empty():
			continue
		var category: String = str(row.get("kategorie", ""))
		if not CATEGORIES.has(category):
			push_warning("lexikon.csv: Eintrag %s hat die unbekannte Kategorie „%s“." % [id, category])
		result[id] = {"id": id, "kategorie": category, "titel": str(row.get("titel", id)),
				"kurz": str(row.get("kurz", "")), "details": str(row.get("details", ""))}
	return result


## CSV als Liste von Zeilen (Spaltenname -> Wert).
static func _csv_rows(path: String) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("Lexikon: %s fehlt." % path)
		return rows
	var table: Array[PackedStringArray] = Database.parse_csv_text(file.get_as_text())
	if table.is_empty():
		return rows
	var header: PackedStringArray = table[0]
	for i: int in range(1, table.size()):
		var line: PackedStringArray = table[i]
		var row: Dictionary = {}
		for c: int in mini(header.size(), line.size()):
			row[header[c].strip_edges()] = line[c]
		rows.append(row)
	return rows


## Kurztext aus der CSV, sonst der automatische.
static func _text(free: Dictionary, id: String, fallback: String) -> String:
	return str(free[id]["kurz"]) if free.has(id) and not str(free[id]["kurz"]).is_empty() else fallback


## Details aus der CSV, dahinter die Zahlen aus den Daten.
static func _details(free: Dictionary, id: String, from_data: String) -> String:
	var parts: PackedStringArray = []
	for part: String in [str(free[id]["details"]) if free.has(id) else "", from_data]:
		if not part.is_empty():
			parts.append(part)
	return "\n\n".join(parts)


static func _title(free: Dictionary, id: String, fallback: String) -> String:
	return str(free[id]["titel"]) if free.has(id) else fallback


static func _add_auto_entries(free: Dictionary) -> void:
	# Werte mit OVR-Gewichten je Rolle
	for i: int in STAT_KEYS.size():
		var key: String = STAT_KEYS[i]
		var id: String = "wert:" + key
		var weights: PackedStringArray = []
		for role: String in ROLE_NAMES:
			var w: Array = RiftSim.W.get(role, [])
			if w.size() == 5:
				weights.append("%s %s" % [link("rolle:" + role, ROLE_NAMES[role]), UiFormat.decimal(float(w[i]), 2)])
		_add({"id": id, "kategorie": "Werte", "titel": _title(free, id, "%s (%s)" % [STAT_NAMES[key], key]),
				"kurz": _text(free, id, "Leistungswert von 0 bis 100."),
				"details": _details(free, id, "Gewicht im [[ovr|OVR]] je Rolle: " + " · ".join(weights) + ".")})
	for key: String in ["REP", "CHA", "POT", "PRO"]:
		var id: String = "wert:" + key
		if free.has(id):
			var e: Dictionary = free[id]
			e["kategorie"] = "Werte"
			_add(e)
	# Rollen
	for role: String in ROLE_NAMES:
		var id: String = "rolle:" + role
		var w: Array = RiftSim.W.get(role, [])
		var parts: PackedStringArray = []
		var order: Array[int] = [0, 1, 2, 3, 4]
		order.sort_custom(func(a: int, b: int) -> bool: return float(w[a]) > float(w[b]))
		for i: int in order:
			parts.append("%s %s" % [link("wert:" + STAT_KEYS[i], STAT_KEYS[i]), UiFormat.decimal(float(w[i]), 2)])
		_add({"id": id, "kategorie": "Werte", "titel": _title(free, id, "Rolle " + str(ROLE_NAMES[role])),
				"kurz": _text(free, id, "Eine der fünf Positionen."),
				"details": _details(free, id, "[[ovr|OVR]]-Gewichte, wichtigste zuerst: " + " · ".join(parts) + ".")})
	# Traits
	for t: TraitDef in TraitRules.all_traits():
		var id: String = "trait:" + t.name
		var symbol: String = UiPalette.TRAIT_SYMBOLS.get(t.art, "")
		var desc: String = t.tooltip if not t.tooltip.is_empty() else "Noch keine Beschreibung."
		_add({"id": id, "kategorie": "Traits", "titel": t.name,
				"kurz": _text(free, id, escape(desc)) + "\n%s [[traits|Trait]], Art: [[trait_arten|%s]]." % [symbol, t.art],
				"details": _details(free, id, "")})
	# Vorstandsprofile
	for row: Dictionary in _csv_rows(BOARDS_PATH):
		var bid: String = str(row.get("id", ""))
		if bid.is_empty():
			continue
		var id: String = "vorstand:" + bid
		var extra: String = ("Spielerwert: OVR %s · Leistung %s · REP %s · Zukunft %s. Angebot × %s, "
				+ "verkauft unter [[buyout|Buyout]] mit Chance %s.") % [
				UiFormat.decimal(float(row.get("wert_ovr", "0")), 2), UiFormat.decimal(float(row.get("wert_leistung", "0")), 2),
				UiFormat.decimal(float(row.get("wert_rep", "0")), 2), UiFormat.decimal(float(row.get("wert_zukunft", "0")), 2),
				UiFormat.decimal(float(row.get("angebot_faktor", "1")), 2),
				UiFormat.decimal(float(row.get("unter_buyout_annahme", "0")), 1)]
		_add({"id": id, "kategorie": "Markt", "titel": _title(free, id, "Vorstand: " + str(row.get("name", bid))),
				"kurz": _text(free, id, escape(str(row.get("beschreibung", ""))) + ". Siehe [[vorstand]]."),
				"details": _details(free, id, extra)})
	# Ligen
	for league: League in Database.get_all_league_defs():
		var id: String = "liga:" + league.id
		var slots: PackedStringArray = []
		if league.slots_opener > 0:
			slots.append(Terms.fill("[[opener|{opener}]] %d") % league.slots_opener)
		if league.slots_mym > 0:
			slots.append(Terms.fill("[[mym|{mym}]] %d") % league.slots_mym)
		if league.slots_worlds > 0:
			slots.append(Terms.fill("[[worlds|{worlds}]] %d") % league.slots_worlds)
		var text: String = "%s, Region %s, Tier %d mit %d Teams. Gespielt wird in drei [[split|Splits]]. Internationale Plätze: %s." % [
				escape(league.name), escape(league.region), league.tier, league.team_count,
				", ".join(slots) if not slots.is_empty() else "keine"]
		var extra: String = "Höchstens %d [[importregel|Importe]] im Line-up. Startbudget %s, Sponsor-Basis %s." % [
				league.import_max, UiFormat.money_short(league.start_budget), UiFormat.money_short(league.sponsor_basis)]
		_add({"id": id, "kategorie": "Wettbewerbe", "titel": _title(free, id, "Liga " + league.id),
				"kurz": _text(free, id, text), "details": _details(free, id, extra)})
