class_name Commentary
extends RefCounted
## Kommentarzeilen der Übertragung aus data/default/commentary.csv (PLAN_MATCH 3.4, M1).
## Ohne Nodes. MatchShow fragt je Moment (Anlass) eine Zeile an und gibt dazu Werte mit.
##
## Bedingungen: mehrere mit ";" getrennt, alle müssen stimmen. Ein Wort allein ("playoffs")
## heißt "trifft zu", sonst Vergleich mit =, >=, <= , > oder < ("vorsprung>=3000").

const PATH: String = "res://data/default/commentary.csv"
const CASTERS_PATH: String = "res://data/default/casters.csv"
const SPEAKERS: Array[String] = ["Kommentator", "Experte"]
## Wendungen über die Zukunft oder den Ausgang: Kommentare wissen nur, was bisher geschah.
const FORBIDDEN: Array[String] = ["bis zum ende", "bis zum schluss", "gewesen sein", "spiel entscheiden",
	"entscheidet das spiel", "spiel gelaufen", "spiel ist durch", "vorentscheidung", "nicht mehr zu nehmen",
	"noch aufhalten", "kaum zu schlagen", "nicht mehr zu schlagen", "wird gewinnen", "gewinnt das hier", "dürfte",
	"kommt bestimmt", "zahlt sich später", "später aus", "gleich knallt", "gleich geht", "gleich fällt", "öffnet gleich",
	"heute auf.", "gibt heute", "wird es eng", "wird das", "wird sich", "werden wir", "das spiel kosten", "sicherer sieg",
	"der sieg ist", "sieht nach sieg"]
## Nur erlaubt, wenn die Base schon gefallen ist.
const FORBIDDEN_BEFORE_BASE: Array[String] = ["das war es", "das war's", "aus, vorbei", "ist vorbei!", "gewinnt map", "gewinnt die serie"]
const AFTER_BASE: Array[String] = ["base", "fazit", "zwischenstand", "serie_ende"]

## Alle Anlässe, die MatchShow benutzt.
const OCCASIONS: Array[String] = ["begruessung", "vorgeschichte", "map_start", "map_analyse", "draft",
	"hintergrund",
	"ruhe_laning", "first_blood", "kill_lane", "gank", "gank_hilfe", "laning_ende", "laning_analyse", "waechter", "drache",
	"turm", "scharmuetzel", "ruhe", "aufbau", "fight_erster", "fight_kill", "fight_gegenkill", "doppelter_tod",
	"multikill", "ace", "fight_kurz", "titan", "drachenmutter", "fight_turm", "tuerme_fallen", "fight_analyse",
	"comeback", "throw", "fuehrungswechsel", "endsturm", "base", "fazit", "zwischenstand", "serie_ende"]
## Werte, nach denen Bedingungen fragen dürfen.
## "trait:<Name>" geht immer und meint die Hauptperson der Zeile (Killer, Held, MVP …).
const CONDITIONS: Array[String] = ["playoffs", "international", "druck", "rookie", "thema", "siegesserie", "pleitenserie",
	"alter", "mvp_art", "serie",
	"matchball", "entscheidung", "map", "gleicher_plan", "kills", "gank", "killer_kills", "opfer_tode",
	"vorsprung", "drachen", "minute", "objective", "mehrfach", "kampf_knapp", "kampf_plus", "kampf_minus", "held_kills",
	"rueckstand", "knapp_gewonnen", "klar_gewonnen", "ausgleich", "zu_null"]
## Platzhalter, die in jeder Zeile gehen.
const COMMON: Array[String] = ["team_a", "team_b", "bestof", "map", "serie", "minute", "stand", "vorsprung",
	"fuehrer", "verfolger", "kommentator", "experte"]
## Zusätzliche Platzhalter je Anlass. {siegesserie} und Ähnliches nur mit passender Bedingung.
const PLACEHOLDERS: Dictionary = {
	"hintergrund": ["serien_team", "siegesserie", "pleiten_team", "pleitenserie", "letztes_ergebnis",
		"letzter_sieger", "letzter_verlierer", "bilanz_a", "bilanz_b", "spitzenteam", "spieler", "spieler_team",
		"alter", "mvp_zahl", "star_a", "star_b", "rolle"],
	"gank_hilfe": ["killer", "opfer", "ganker", "ort", "team", "gegner"],
	"map_start": ["fuehrt_serie", "muss_serie"], "map_analyse": ["fuehrt_serie", "muss_serie"],
	"draft": ["arch_a", "arch_b"],
	"first_blood": ["killer", "opfer", "ort", "team", "gegner"],
	"kill_lane": ["killer", "opfer", "ort", "team", "gegner", "killer_kills", "opfer_tode"],
	"gank": ["killer", "opfer", "ort", "team", "gegner"],
	"waechter": ["team", "gegner", "ort"], "drache": ["team", "gegner", "ort", "drachen"],
	"turm": ["team", "gegner", "ort", "tuerme"],
	"scharmuetzel": ["killer", "opfer", "ort", "team", "gegner"],
	"ruhe": ["gegner_ruhe"],
	"aufbau": ["ort"],
	"fight_erster": ["killer", "opfer", "team", "gegner", "ort"], "fight_kill": ["killer", "opfer", "team", "gegner", "ort"],
	"fight_gegenkill": ["killer", "opfer", "team", "gegner", "ort"], "doppelter_tod": ["killer", "opfer", "team", "gegner", "ort"],
	"multikill": ["killer", "opfer", "team", "gegner", "ort", "mehrfach"],
	"ace": ["team", "gegner"], "fight_kurz": ["team", "gegner", "ort", "kampf"],
	"titan": ["team", "gegner", "ort"], "drachenmutter": ["team", "gegner", "ort"], "fight_turm": ["team", "gegner", "ort", "tuerme"],
	"tuerme_fallen": ["team", "gegner", "tuerme"], "fight_analyse": ["team", "gegner", "held", "held_kills"],
	"comeback": ["team", "gegner", "rueckstand"], "throw": ["team", "gegner", "rueckstand"],
	"fuehrungswechsel": ["team", "gegner"], "endsturm": ["team", "gegner"], "base": ["team", "gegner"],
	"fazit": ["team", "gegner", "mvp", "mvp_kda", "mvp_kills", "mvp_tode", "mvp_assists"], "zwischenstand": ["team", "gegner"], "serie_ende": ["team", "gegner"],
}

static var _lines: Dictionary = {}
static var _errors: PackedStringArray = []
static var _casters: Dictionary = {}
static var _caster_roles: Dictionary = {}


## Eine Zeile aus commentary.csv.
class Line extends RefCounted:
	var occasion: String = ""
	var conditions: PackedStringArray = []
	var speaker: String = ""
	var weight: float = 1.0
	var text: String = ""


## Alle Zeilen eines Anlasses.
static func lines_for(occasion: String) -> Array:
	_ensure()
	return _lines.get(occasion, [])


## Fehler in der Datei (unbekannte Anlässe, Bedingungen, Platzhalter …), leer = alles gut.
static func problems() -> PackedStringArray:
	_ensure()
	return _errors


static func count() -> int:
	_ensure()
	var n: int = 0
	for occasion: String in _lines:
		n += (_lines[occasion] as Array).size()
	return n


## Namen der beiden Sprecher, z. B. {"kommentator": "…", "experte": "…"} (casters.csv, aktiv = 1).
static func casters() -> Dictionary:
	_ensure()
	return _casters


## Name zum Sprecher einer Zeile.
static func caster_name(speaker: String) -> String:
	return str(casters().get(speaker.to_lower(), speaker))


## Wählt eine Zeile. vars: Werte für Bedingungen und Platzhalter. used: schon benutzte Zeilen
## dieser Serie (Text -> laufende Nummer), wird ergänzt. Gleiche Eingaben = gleiche Zeile.
## Je mehr erfüllte Bedingungen, desto wahrscheinlicher. Sind alle passenden Zeilen verbraucht:
## null, mit allow_repeat die am längsten nicht gehörte.
static func pick(occasion: String, vars: Dictionary, used: Dictionary, seed_value: int, place: int,
		allow_repeat: bool = false) -> Line:
	var fresh: Array[Line] = []
	var oldest: Line = null
	for line: Line in lines_for(occasion):
		if not _fits(line, vars):
			continue
		if not used.has(line.text):
			fresh.append(line)
		elif oldest == null or int(used[line.text]) < int(used[oldest.text]):
			oldest = line
	var chosen: Line = oldest if allow_repeat else null
	if not fresh.is_empty():
		var total: float = 0.0
		for line: Line in fresh:
			total += _score(line)
		var roll: float = MatchEvent.derive(seed_value, place + 1000, 100000) / 100000.0 * total
		chosen = fresh[-1]
		for line: Line in fresh:
			roll -= _score(line)
			if roll < 0.0:
				chosen = line
				break
	if chosen != null:
		used[chosen.text] = used.size() + int(used.get("#", 0))
		used["#"] = int(used.get("#", 0)) + 1
	return chosen


static func fill(text: String, vars: Dictionary) -> String:
	# Ein Ort am Satzanfang wird großgeschrieben ("In der Toplane …")
	if vars.has("ort"):
		var upper: String = str(vars["ort"])
		upper = upper.substr(0, 1).to_upper() + upper.substr(1)
		if text.begins_with("{ort}"):
			text = upper + text.substr(5)
		for stop: String in [". ", "! ", "? "]:
			text = text.replace(stop + "{ort}", stop + upper)
	for key: String in vars:
		if text.contains("{"):
			text = text.replace("{" + key + "}", text_of(key, vars[key]))
	for id: String in Terms.ids("objective"):
		text = text.replace("{" + id + "_akk}", Terms.accusative(id))
	return Terms.fill(text)


## Goldbeträge auf Hunderter gerundet mit Tausenderpunkt ("3.200").
static func text_of(key: String, value: Variant) -> String:
	if key == "vorsprung" or key == "rueckstand":
		var n: int = maxi(100, roundi(float(value) / 100.0) * 100)
		return "%d.%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)
	return str(value)


static func _score(line: Line) -> float:
	return line.weight * (1.0 + 3.0 * line.conditions.size())


static func _fits(line: Line, vars: Dictionary) -> bool:
	for c: String in line.conditions:
		var parts: PackedStringArray = _split(c)
		var value: Variant = vars.get(parts[0], null)
		if value == null:
			return false
		match parts[1]:
			"":
				if not bool(value):
					return false
			"=":
				if str(value) != parts[2]:
					return false
			">=":
				if float(value) < float(parts[2]):
					return false
			"<=":
				if float(value) > float(parts[2]):
					return false
			">":
				if float(value) <= float(parts[2]):
					return false
			"<":
				if float(value) >= float(parts[2]):
					return false
	return true


## "vorsprung>=3000" -> ["vorsprung", ">=", "3000"]; "playoffs" -> ["playoffs", "", ""].
static func _split(condition: String) -> PackedStringArray:
	for op: String in [">=", "<=", "=", ">", "<"]:
		var at: int = condition.find(op)
		if at > 0:
			return [condition.substr(0, at), op, condition.substr(at + op.length())]
	return [condition, "", ""]


static func _ensure() -> void:
	if not _lines.is_empty() or not _errors.is_empty():
		return
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		_errors.append("%s lässt sich nicht öffnen" % PATH)
		return
	_load_casters()
	var placeholder := RegEx.create_from_string("\\{([^}]*)\\}")
	var seen: Dictionary = {}
	var number: int = 1
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		number += 1
		if row.size() == 1 and row[0].strip_edges().is_empty():
			continue
		if row.size() != 5:
			_errors.append("Zeile %d hat %d statt 5 Felder" % [number, row.size()])
			continue
		var line := Line.new()
		line.occasion = row[0].strip_edges()
		line.conditions = row[1].strip_edges().split(";", false)
		line.speaker = row[2].strip_edges()
		line.weight = row[3].to_float()
		line.text = row[4].strip_edges()
		if not line.occasion in OCCASIONS:
			_errors.append("Zeile %d: unbekannter Anlass %s" % [number, line.occasion])
		# Sprecher: Rolle (gilt für jeden) oder Kennung aus casters.csv (Wendung nur für diese Person)
		if _caster_roles.has(line.speaker):
			if not _caster_roles[line.speaker][1]:
				continue
			line.speaker = _caster_roles[line.speaker][0]
		if not line.speaker in SPEAKERS:
			_errors.append("Zeile %d: unbekannter Sprecher %s" % [number, line.speaker])
		var lower: String = line.text.to_lower()
		for phrase: String in FORBIDDEN:
			if lower.contains(phrase):
				_errors.append("Zeile %d: Aussage über die Zukunft („%s“)" % [number, phrase])
		if not line.occasion in AFTER_BASE:
			for phrase: String in FORBIDDEN_BEFORE_BASE:
				if lower.contains(phrase):
					_errors.append("Zeile %d: klingt nach Spielende („%s“)" % [number, phrase])
		if line.weight <= 0.0 or line.text.is_empty():
			_errors.append("Zeile %d: Gewicht oder Text fehlt" % number)
		if seen.has(line.text):
			_errors.append("Zeile %d: Text doppelt" % number)
		seen[line.text] = true
		for c: String in line.conditions:
			if c.begins_with("trait:"):
				if TraitRules.is_loaded() and TraitRules.get_trait(c.substr(6)) == null:
					_errors.append("Zeile %d: unbekannter Trait %s" % [number, c.substr(6)])
			elif not _split(c)[0] in CONDITIONS:
				_errors.append("Zeile %d: unbekannte Bedingung %s" % [number, c])
		for m: RegExMatch in placeholder.search_all(line.text):
			var id: String = m.get_string(1)
			if not (id in COMMON or id in PLACEHOLDERS.get(line.occasion, []) or Terms.has(id) or Terms.has(id.trim_suffix("_akk"))):
				_errors.append("Zeile %d: unbekannter Platzhalter {%s}" % [number, id])
		if not _lines.has(line.occasion):
			_lines[line.occasion] = []
		(_lines[line.occasion] as Array).append(line)
	for occasion: String in OCCASIONS:
		# hintergrund hat immer ein Thema
		if occasion == "hintergrund":
			continue
		if not (_lines.get(occasion, []) as Array).any(func(l: Line) -> bool: return l.conditions.is_empty()):
			_errors.append("Anlass %s hat keine Zeile ohne Bedingung" % occasion)


## casters.csv: id, rolle, name, aktiv, stil. Je Rolle genau eine aktive Person.
static func _load_casters() -> void:
	var file := FileAccess.open(CASTERS_PATH, FileAccess.READ)
	if file == null:
		_errors.append("%s lässt sich nicht öffnen" % CASTERS_PATH)
		return
	file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < 4:
			continue
		var active: bool = row[3] == "1"
		_caster_roles[row[0]] = [row[1], active]
		if active:
			if _casters.has(row[1].to_lower()):
				_errors.append("casters.csv: zwei aktive Personen als %s" % row[1])
			_casters[row[1].to_lower()] = row[2]
	for speaker: String in SPEAKERS:
		if not _casters.has(speaker.to_lower()):
			_errors.append("casters.csv: niemand aktiv als %s" % speaker)


## Text eines Kartenbereichs aus map_areas.csv, z. B. "in der Toplane".
static var _areas: Dictionary = {}

static func area_text(id: String) -> String:
	if _areas.is_empty():
		var file := FileAccess.open("res://data/default/map_areas.csv", FileAccess.READ)
		file.get_csv_line()
		while not file.eof_reached():
			var row: PackedStringArray = file.get_csv_line()
			if row.size() >= 3:
				_areas[row[0]] = row[2]
	return str(_areas.get(id, id))
