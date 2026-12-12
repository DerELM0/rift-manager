class_name SortTable
extends VBoxContainer
## Tabelle mit Kopfzeile; Klick auf eine Spalte sortiert, noch ein Klick dreht die
## Richtung um. Spieler- und Teamnamen sind Links (GameLink). Zeilen deines Teams sind
## hervorgehoben. Stile aus dem Theme (TableHeaderRow, TableRow, TableRowOdd,
## TableRowSelected).
##
## Ausrichtung (Plan UI2b): Kopf- und Zeilenzellen werden gleich gebaut, mit derselben
## festen Breite und ohne Innenabstand, damit jeder Wert genau unter seinem Kopf steht.
## Zahlen rechtsbündig, Text linksbündig, Bausteine (Sterne, Sprachen) zentriert.
##
## Breite (Plan UI2c, wie im Football Manager): Alle Spalten haben eine feste Breite,
## die Namensspalte (width 0) NAME_WIDTH. Die Tabelle ist so breit wie ihre Spalten
## und darf schmaler als die Seite sein; Datenspalten stehen direkt neben dem Namen.
## Zu lange Namen werden abgeschnitten, damit keine Zeile breiter wird als der Kopf.
##
## Spalten: {"key", "title", "width" (0 = NAME_WIDTH), "align" ("left"/"right"/"center"),
##           "kind", "format" (z. B. "%.1f"), "tip"}
##   kind: "text" (Standard), "player", "team" (Links), "team_badge" (Wappen und
##         Kürzel als Link, braucht "_team"), "role" (Rollen-Badge),
##         "stars" (Wert 0..5 als Sterne), "money" (Euro kurz, z. B. "116k €"),
##         "lang" (Herkunftsflagge, Muttersprache, Englischwert; braucht "_player",
##         optional "_region").
## Zeilen:  Dictionary mit einem Wert je key (zum Anzeigen und Sortieren), dazu für
##          "player" die Einträge "_player" (Player) und "_team" (Team oder null), für
##          "team" den Eintrag "_team" (Team); "_highlight" = true hebt die Zeile hervor.
##          "_sort_<key>" ersetzt den Wert beim Sortieren (z. B. Form "–" -> -1).
##          "_team_<key>" (Team) gibt einer "team_badge"-Spalte ein eigenes Team (z. B. von/nach),
##          "_color_<key>" (Color) färbt eine Text-Zelle, "_tip_<key>" hängt einen Tooltip an.
##
##   table.setup(columns, rows, "ovr", false)   # nach OVR absteigend

const ROLE_ORDER: Array[String] = ["TOP", "JGL", "MID", "ADC", "SUP"]
## Breite der Namensspalte (width 0).
const NAME_WIDTH: int = 220
## Zeilenhöhe der Link-Zellen (sie werden abgeschnitten statt die Zeile zu verbreitern).
const LINK_HEIGHT: int = 26
const STAR_SIZE: float = 12.0
## Tooltips der Tabellenköpfe (Plan UI3): Spaltentitel -> Lexikon-Eintrag. Eine Spalte
## kann mit "tip_id" einen anderen Eintrag oder mit "tip" einen eigenen Text setzen.
const HEADER_ENTRIES: Dictionary = {
	"OVR": "ovr", "KDA": "kda", "Kill-Bet. %": "kill_beteiligung", "Gold/Min": "gold_min",
	"Form": "spielerform", "REP": "wert:REP", "Potential": "wert:POT", "Ø Note": "note", "Note": "note",
	"MVPs": "mvp", "Forderung": "gehalt", "Gehalt": "gehalt", "Vertrag bis": "vertrag", "Sprachen": "sprache",
	"MEC": "wert:MEC", "LAN": "wert:LAN", "MAC": "wert:MAC", "TEA": "wert:TEA", "MEN": "wert:MEN",
	"vereinslos seit": "vereinslos", "Qualifiziert als": "jahr",
}

var _columns: Array[Dictionary] = []
var _rows: Array[Dictionary] = []
var _sort_key: String = ""
var _ascending: bool = true
var _header: HBoxContainer = null
var _body: VBoxContainer = null


func _init() -> void:
	add_theme_constant_override("separation", 0)
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var header_panel := PanelContainer.new()
	header_panel.theme_type_variation = &"TableHeaderRow"
	add_child(header_panel)
	_header = _line()
	header_panel.add_child(_header)
	_body = VBoxContainer.new()
	_body.add_theme_constant_override("separation", 0)
	add_child(_body)


func setup(columns: Array[Dictionary], rows: Array[Dictionary], sort_key: String = "", ascending: bool = true) -> void:
	_columns = columns
	_rows = rows
	_sort_key = sort_key
	_ascending = ascending
	_rebuild()


## Zeile mit festem Abstand zwischen den Zellen (Kopf und Zeilen gleich).
static func _line() -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 12)
	return line


func _rebuild() -> void:
	UiBuild.clear(_header)
	for col: Dictionary in _columns:
		_header.add_child(_header_cell(col))
	_sort_rows()
	UiBuild.clear(_body)
	for i: int in _rows.size():
		_body.add_child(_row(_rows[i], i))


func _header_cell(col: Dictionary) -> Button:
	var align: String = col.get("align", "left")
	var title: String = col["title"]
	if col["key"] == _sort_key:
		var arrow: String = "▲" if _ascending else "▼"
		# Pfeil auf der Außenseite, damit der Titel bündig über den Werten bleibt
		title = arrow + " " + title if align == "right" else title + " " + arrow
	var b := Button.new()
	b.text = title
	b.flat = true
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.alignment = _h_align(align)
	var entry: String = str(col.get("tip_id", HEADER_ENTRIES.get(str(col["title"]), "")))
	var sort_hint: String = "Klick: sortieren nach %s" % Lexikon.escape(str(col["title"]))
	if col.has("tip"):
		Tooltips.attach(b, {"text": Lexikon.escape(str(col["tip"])), "note": sort_hint})
	elif not entry.is_empty() and Lexikon.has(entry):
		Tooltips.attach_entry(b, entry, "", "", sort_hint)
	else:
		Tooltips.attach(b, "[i]%s[/i]" % sort_hint)
	b.add_theme_color_override("font_color", UiPalette.TEXT_MUTED)
	b.add_theme_color_override("font_hover_color", UiPalette.TEXT)
	b.add_theme_color_override("font_pressed_color", UiPalette.TEXT)
	var empty := StyleBoxEmpty.new()  # kein Innenabstand: Text steht bündig wie in den Zeilen
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		b.add_theme_stylebox_override(state, empty)
	_size_cell(b, col)
	b.pressed.connect(_on_header.bind(str(col["key"])))
	return b


func _on_header(key: String) -> void:
	if key == _sort_key:
		_ascending = not _ascending
	else:
		_sort_key = key
		# Zahlen zuerst absteigend (bester oben), Text aufsteigend
		_ascending = not (_rows.size() > 0 and _is_number(_sort_value(_rows[0], key)))
	_rebuild()


func _sort_value(row: Dictionary, key: String) -> Variant:
	if row.has("_sort_" + key):
		return row["_sort_" + key]
	var value: Variant = row.get(key)
	if _kind_of(key) == "role":
		return ROLE_ORDER.find(str(value))
	return value


func _kind_of(key: String) -> String:
	for col: Dictionary in _columns:
		if col["key"] == key:
			return col.get("kind", "text")
	return "text"


func _sort_rows() -> void:
	if _sort_key.is_empty():
		return
	var key: String = _sort_key
	var asc: bool = _ascending
	_rows.sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		var a: Variant = _sort_value(x, key)
		var b: Variant = _sort_value(y, key)
		if _is_number(a) and _is_number(b):
			return float(a) < float(b) if asc else float(a) > float(b)
		var sa: String = str(a).to_lower()
		var sb: String = str(b).to_lower()
		return sa < sb if asc else sa > sb)


static func _is_number(v: Variant) -> bool:
	return v is int or v is float


func _row(row: Dictionary, index: int) -> PanelContainer:
	var panel := PanelContainer.new()
	if row.get("_highlight", false):
		panel.theme_type_variation = &"TableRowSelected"
	else:
		panel.theme_type_variation = &"TableRowOdd" if index % 2 == 1 else &"TableRow"
	var line: HBoxContainer = _line()
	panel.add_child(line)
	for col: Dictionary in _columns:
		var cell: Control = _cell(row, col)
		_size_cell(cell, col)
		line.add_child(cell)
	return panel


func _cell(row: Dictionary, col: Dictionary) -> Control:
	var kind: String = col.get("kind", "text")
	var align: String = col.get("align", "left")
	var value: Variant = row.get(col["key"])
	match kind:
		"player":
			if row.get("_player") is Player:
				return _clip(GameLink.player(row["_player"], row.get("_team") as Team))
		"team":
			if row.get("_team") is Team:
				return _clip(GameLink.team_with_crest(row["_team"], 20))
		"team_badge":
			var badge_key: String = "_team_" + str(col["key"])
			var badge_team: Variant = row.get(badge_key) if row.has(badge_key) else row.get("_team")
			if badge_team is Team:
				return _clip(GameLink.team_badge(badge_team))
		"role":
			var badge := RoleBadge.new()
			badge.setup(str(value))
			return _box(badge, align)
		"stars":
			if _is_number(value):
				var stars := Stars.new()
				stars.setup(float(value), "", STAR_SIZE)
				Tooltips.attach_entry(stars, "wert:POT", TipText.stars(float(value)))
				return _box(stars, align)
		"money":
			if _is_number(value):
				return _label(UiFormat.money_short(int(value)), align)
		"lang":
			if row.get("_player") is Player:
				return _box(_languages(row["_player"], str(row.get("_region", ""))), align)
	var fmt: String = col.get("format", "")
	var text_label: Label = _label((fmt % value) if not fmt.is_empty() and _is_number(value) else str(value), align)
	if row.get("_color_" + str(col["key"])) is Color:
		text_label.add_theme_color_override("font_color", row["_color_" + str(col["key"])])
	if row.has("_tip_" + str(col["key"])):
		text_label.mouse_filter = Control.MOUSE_FILTER_PASS
		Tooltips.attach(text_label, row["_tip_" + str(col["key"])])
	return text_label


static func _label(text: String, align: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = _h_align(align)
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return label


## Baustein in eine Zelle, ausgerichtet wie die Spalte. Der Inhalt wird nicht gedehnt.
static func _box(content: Control, align: String) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.alignment = BoxContainer.ALIGNMENT_END if align == "right" \
			else (BoxContainer.ALIGNMENT_CENTER if align == "center" else BoxContainer.ALIGNMENT_BEGIN)
	content.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(content)
	return box


## Link-Zelle mit fester Breite: Inhalt links, senkrecht mittig, zu Langes abgeschnitten.
## Ein einfaches Control (kein Container) nimmt die Breite des Inhalts nicht an.
static func _clip(content: Control) -> Control:
	var cell := Control.new()
	cell.clip_contents = true
	cell.custom_minimum_size.y = LINK_HEIGHT
	cell.mouse_filter = Control.MOUSE_FILTER_PASS
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	content.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(content)
	cell.add_child(box)
	return cell


## Sprachen-Zelle: Flagge der Herkunft, Kürzel der Muttersprache, Englisch als Zahl.
static func _languages(p: Player, region: String) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	var native: String = p.languages[0] if not p.languages.is_empty() else ""
	var flag := FlagIcon.new()
	flag.setup(native, region)
	box.add_child(flag)
	var code := UiBuild.label(native.to_upper() if not native.is_empty() else "?")
	code.custom_minimum_size.x = 24
	box.add_child(code)
	var eng := UiBuild.label("EN %d" % roundi(p.english), &"MutedLabel")
	eng.custom_minimum_size.x = 50
	eng.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(eng)
	var names: PackedStringArray = []
	for code_name: String in p.languages:
		names.append(UiBuild.language_name(code_name))
	box.tooltip_text = "Sprachen: %s\nEnglisch: %d von 100" % [", ".join(names), roundi(p.english)]
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	return box


static func _h_align(align: String) -> HorizontalAlignment:
	match align:
		"right":
			return HORIZONTAL_ALIGNMENT_RIGHT
		"center":
			return HORIZONTAL_ALIGNMENT_CENTER
	return HORIZONTAL_ALIGNMENT_LEFT


static func _size_cell(cell: Control, col: Dictionary) -> void:
	var width: int = int(col.get("width", 0))
	cell.custom_minimum_size.x = width if width > 0 else NAME_WIDTH
	cell.size_flags_horizontal = Control.SIZE_FILL


## Spalten kurz angeben: [[key, Titel, Breite, Ausrichtung, Format, Art], …];
## Art darf fehlen (dann "text").
static func cols(spec: Array) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for s: Array in spec:
		result.append({"key": s[0], "title": s[1], "width": s[2], "align": s[3], "format": s[4],
				"kind": s[5] if s.size() > 5 else "text"})
	return result
