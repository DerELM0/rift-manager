class_name Terms
extends RefCounted
## Namen des eigenen Universums (Entscheidung 02.01.2027): Ligen, Turniere, Karte und
## Objectives aus data/default/begriffe.csv. Code und Spielstand kennen nur die Kennungen
## ("KEL", "worlds", "titan" …); wer einen Namen anzeigt, fragt hier. Ohne Nodes.
##
##   Terms.name_of("titan")            -> "Titan"
##   Terms.accusative("base")          -> "die Base"
##   Terms.fill("… {worlds} …")        Platzhalter {id} im Text durch den Namen ersetzen
##   Terms.logo("worlds")              Name der Logo-Datei unter assets/leagues/

const PATH: String = "res://data/default/begriffe.csv"

static var _entries: Dictionary = {}


static func _ensure() -> void:
	if not _entries.is_empty():
		return
	var loaded: Dictionary = {}
	var file := FileAccess.open(PATH, FileAccess.READ)
	if file == null:
		push_error("Terms: %s lässt sich nicht öffnen." % PATH)
		return
	var header: PackedStringArray = file.get_csv_line()
	while not file.eof_reached():
		var row: PackedStringArray = file.get_csv_line()
		if row.size() < header.size():
			continue
		var entry: Dictionary = {}
		for i: int in header.size():
			entry[header[i]] = row[i].strip_edges()
		loaded[entry["id"]] = entry
	_entries = loaded


static func has(id: String) -> bool:
	_ensure()
	return _entries.has(id)


static func ids(art: String) -> Array[String]:
	_ensure()
	var result: Array[String] = []
	for id: String in _entries:
		if _entries[id]["art"] == art:
			result.append(id)
	return result


static func _field(id: String, field: String) -> String:
	_ensure()
	var entry: Dictionary = _entries.get(id, {})
	var text: String = str(entry.get(field, ""))
	return text if not text.is_empty() else str(entry.get("name", id))


## Anzeigename, z. B. "World Championship". Unbekannte Kennung: die Kennung selbst.
static func name_of(id: String) -> String:
	return _field(id, "name")


## Kurzform für enge Stellen, z. B. "MYM".
static func short_of(id: String) -> String:
	return _field(id, "kurz")


## Mit Artikel im Akkusativ, z. B. "die Base" ("Team zerstört die Base").
static func accusative(id: String) -> String:
	return _field(id, "akkusativ")


## Voller Name, z. B. "Korea Esport League".
static func full_name(id: String) -> String:
	return _field(id, "voller_name")


## Dateiname des Logos ohne Endung (assets/leagues/<logo>.svg), leer ohne Logo.
static func logo(id: String) -> String:
	_ensure()
	return str((_entries.get(id, {}) as Dictionary).get("logo", ""))


## Ersetzt {id} durch den Namen, z. B. "Sieger {worlds}".
static func fill(text: String) -> String:
	if not text.contains("{"):
		return text
	_ensure()
	for id: String in _entries:
		var entry_name: String = _entries[id]["name"]
		# Zusammensetzung: "{worlds}-Sieger" -> "World-Championship-Sieger"
		text = text.replace("{" + id + "}-", entry_name.replace(" ", "-") + "-")
		text = text.replace("{" + id + "}", entry_name)
	return text


## Wie fill, für alle Texte in Dictionaries und Listen (Formate und Phasen als Daten).
static func fill_all(value: Variant) -> Variant:
	if value is String:
		return fill(value)
	if value is Dictionary:
		for key: Variant in value:
			value[key] = fill_all(value[key])
	elif value is Array:
		for i: int in value.size():
			value[i] = fill_all(value[i])
	return value
