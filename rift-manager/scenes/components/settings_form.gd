class_name SettingsForm
extends VBoxContainer
## Spiel-Einstellungen als Formular (GM1, PLAN_GM 7.2): je Gruppe (GmRules.GRUPPEN) eine
## Überschrift und je Einstellung eine Zeile mit Name (Tooltip), Feld, Standard und
## Kennzeichnung („nur beim Start“, „auch später änderbar“, „kommt später“).
## Die Liste kommt aus world_settings.csv (Welt, Werte in GameSettings) und gm_settings.csv
## (GM, Werte in World.gm_settings). Einstellungen, die noch nicht wirken, sind ausgegraut
## und zeigen ihren Standard; der Tooltip sagt, was kommt.
##
## Modus "start" (neues Spiel): alles Wirksame ist änderbar, der Seed nur Anzeige (er wird
## bei der Teamwahl gesetzt). Modus "laufend" (im Spiel): nur „laufend“ ist änderbar, „nur
## Start“ steht als Wert da. Das Formular ändert nichts selbst, es meldet changed(def, wert).

signal changed(def: Dictionary, value: Variant)

const COLUMN_NAME: int = 300
const COLUMN_FIELD: int = 210
const COLUMN_STANDARD: int = 230

var _mode: String = "start"
var _world_settings: GameSettings = null
var _gm_values: Dictionary = {}
var _seed: int = 0


func _init() -> void:
	add_theme_constant_override("separation", 10)


## world_settings: Werte der Welt-Einstellungen; gm_values: Werte der GM-Einstellungen
## (fehlende = Standard); seed_value: Seed der Welt (nur Anzeige).
func setup(mode: String, world_settings: GameSettings, gm_values: Dictionary, seed_value: int) -> void:
	_mode = mode
	_world_settings = world_settings
	_gm_values = gm_values
	_seed = seed_value
	UiBuild.clear(self)
	var current_group: String = ""
	var grid: GridContainer = null
	for def: Dictionary in GmRules.page_definitions():
		var gruppe: String = def["gruppe"]
		if gruppe != current_group:
			current_group = gruppe
			if get_child_count() > 0:
				add_child(HSeparator.new())
			add_child(UiBuild.label(GmRules.GRUPPEN[gruppe], &"SectionLabel"))
			grid = GridContainer.new()
			grid.columns = 4
			grid.add_theme_constant_override("h_separation", 22)
			grid.add_theme_constant_override("v_separation", 8)
			add_child(grid)
		_row(grid, def)


func _row(grid: GridContainer, def: Dictionary) -> void:
	var available: bool = GmRules.is_available(def)
	var start_only: bool = def["aenderbar"] == "start"
	var editable: bool = available and (_mode == "start" or not start_only) and def["schluessel"] != "seed"
	var tip: String = str(def["tooltip"])
	if not available:
		tip += "\n\nKommt später: " + str(def["kommt_spaeter"])
	elif start_only and _mode != "start":
		tip += "\n\nNur beim Start eines neuen Spiels wählbar."

	var name_label := UiBuild.label(str(def["name"]))
	name_label.custom_minimum_size.x = COLUMN_NAME
	name_label.mouse_filter = Control.MOUSE_FILTER_STOP
	name_label.tooltip_text = tip
	if not available:
		name_label.add_theme_color_override("font_color", UiPalette.TEXT_MUTED)
	grid.add_child(name_label)

	var field: Control = _field(def, available)
	field.custom_minimum_size.x = COLUMN_FIELD
	field.tooltip_text = tip
	if field is BaseButton:
		(field as BaseButton).disabled = not editable
		field.mouse_filter = Control.MOUSE_FILTER_PASS
	grid.add_child(field)

	var standard := UiBuild.label(_standard_text(def), &"SmallMutedLabel")
	standard.custom_minimum_size.x = COLUMN_STANDARD
	grid.add_child(standard)
	var tag := UiBuild.label(_tag_text(def, available, start_only), &"SmallMutedLabel")
	if not available:
		tag.add_theme_color_override("font_color", UiPalette.WARN)
	tag.tooltip_text = tip
	tag.mouse_filter = Control.MOUSE_FILTER_STOP
	grid.add_child(tag)


func _tag_text(def: Dictionary, available: bool, start_only: bool) -> String:
	var when: String = "nur beim Start" if start_only else "auch später änderbar"
	if not available:
		return "kommt später · " + when
	return when


## Feld je Art: schalter = Häkchen, auswahl = Liste, zahl = Anzeige (Seed), info = Text.
func _field(def: Dictionary, available: bool) -> Control:
	var value: Variant = _value(def, available)
	match def["art"]:
		"schalter":
			var check := CheckBox.new()
			check.text = "an" if bool(value) else "aus"
			check.button_pressed = bool(value)
			check.toggled.connect(func(on: bool) -> void:
				check.text = "an" if on else "aus"
				changed.emit(def, on))
			return check
		"auswahl":
			var option := OptionButton.new()
			var werte: PackedStringArray = def["werte"]
			var namen: PackedStringArray = def["werte_namen"]
			for i: int in werte.size():
				option.add_item(namen[i] if i < namen.size() else werte[i], i)
				if _as_text(value) == werte[i]:
					option.select(i)
			option.item_selected.connect(func(i: int) -> void: changed.emit(def, werte[i]))
			return option
		"zahl":
			return UiBuild.label(str(_seed))
		_:
			return UiBuild.label("je Typ an/aus", &"MutedLabel")


## Aktueller Wert; noch nicht wirksame Einstellungen zeigen ihren Standard.
func _value(def: Dictionary, available: bool) -> Variant:
	if def["ort"] == "welt":
		if def["schluessel"] == "seed":
			return _seed
		return def["standard"] if not available or _world_settings == null else _world_settings.get(def["schluessel"])
	if not available:
		return def["standard"]
	return _gm_values.get(def["schluessel"], def["standard"])


## Wert als Text wie in der Spalte werte (bool -> "0"/"1", Zahlen ohne Nachkomma).
static func _as_text(value: Variant) -> String:
	if value is bool:
		return "1" if value else "0"
	return str(value)


func _standard_text(def: Dictionary) -> String:
	var standard: Variant = def["standard"]
	match def["art"]:
		"schalter":
			return "Standard: " + ("an" if bool(standard) else "aus")
		"auswahl":
			var werte: PackedStringArray = def["werte"]
			var namen: PackedStringArray = def["werte_namen"]
			var i: int = werte.find(_as_text(standard))
			return "Standard: " + (namen[i] if i >= 0 and i < namen.size() else _as_text(standard))
		"zahl":
			return "bei der Teamwahl gesetzt"
		_:
			return "Standard: alle an"

