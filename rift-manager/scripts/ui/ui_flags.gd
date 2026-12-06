class_name UiFlags
extends RefCounted
## Herkunft -> Flagge (Plan UI2b). Die Zuordnung steht als Daten in
## data/default/flags.csv (Spalten sprache, region, flagge, land): Muttersprache des
## Spielers und, wenn nötig, seine Region (z. B. Englisch in Nordamerika -> us,
## sonst gb). Leere Region = gilt überall. Die Bilder liegen in res://assets/flags/
## (flag-icons, MIT-Lizenz, siehe LICENSE.txt dort). Fehlt eine Flagge, zeigt
## FlagIcon einen neutralen Platzhalter.

const PATH: String = "res://data/default/flags.csv"
const FLAG_DIR: String = "res://assets/flags/"

## [{sprache, region, flagge, land}] in der Reihenfolge der CSV.
static var _rows: Array[Dictionary] = []
static var _loaded: bool = false
static var _textures: Dictionary = {}


## Zeile für Sprache und Region: erst die passende Region, dann die ohne Region.
static func lookup(language: String, region: String = "") -> Dictionary:
	_load()
	var fallback: Dictionary = {}
	for row: Dictionary in _rows:
		if row["sprache"] != language:
			continue
		if row["region"] == region and not region.is_empty():
			return row
		if row["region"].is_empty() and fallback.is_empty():
			fallback = row
	return fallback


## Flaggenbild oder null (dann Platzhalter).
static func texture(language: String, region: String = "") -> Texture2D:
	var row: Dictionary = lookup(language, region)
	if row.is_empty():
		return null
	var code: String = row["flagge"]
	if not _textures.has(code):
		var path: String = FLAG_DIR + code + ".svg"
		_textures[code] = load(path) as Texture2D if ResourceLoader.exists(path) else null
	return _textures[code]


## Land zur Flagge (für Tooltips), sonst "".
static func country(language: String, region: String = "") -> String:
	return lookup(language, region).get("land", "")


static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists(PATH):
		push_warning("UiFlags: Datei fehlt: %s" % PATH)
		return
	var text: String = FileAccess.get_file_as_string(PATH)
	if text.begins_with(char(0xFEFF)):
		text = text.substr(1)
	var rows: Array[PackedStringArray] = Database.parse_csv_text(text)
	if rows.is_empty():
		return
	var header: PackedStringArray = rows[0]
	for i: int in range(1, rows.size()):
		var cells: PackedStringArray = rows[i]
		if cells.size() != header.size():
			continue
		var row: Dictionary = {}
		for c: int in header.size():
			row[header[c].strip_edges()] = cells[c].strip_edges()
		_rows.append(row)
