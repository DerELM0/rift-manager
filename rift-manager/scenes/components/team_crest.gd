class_name TeamCrest
extends PanelContainer
## Platzhalter-Wappen: Initialen des Teamnamens auf der Teamfarbe (Entscheidung
## 05.12.2026). Teamfarbe aus teams.csv (Spalte farbe), sonst aus dem Namen erzeugt
## (UiPalette.team_color). Später ersetzt durch echte Wappen.
##
## Benutzung aus Code:
##   var crest := TeamCrest.new()
##   crest.setup("C7", "Cloud 7", 40)

var _label: Label = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)


## short: Kürzel, team_name: voller Name, edge: Kantenlänge in Pixeln.
func setup(short: String, team_name: String, edge: int = 40) -> void:
	var color: Color = UiPalette.team_color(short, team_name)
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(maxi(4, int(edge * 0.2)))
	box.border_color = color.lightened(0.25)
	box.set_border_width_all(1)
	add_theme_stylebox_override("panel", box)
	custom_minimum_size = Vector2(edge, edge)
	_label.text = UiPalette.initials(team_name if not team_name.is_empty() else short)
	_label.add_theme_color_override("font_color", UiPalette.text_on(color))
	_label.add_theme_font_size_override("font_size", maxi(10, int(edge * 0.38)))
	if UiTheme.bold_font() != null:
		_label.add_theme_font_override("font", UiTheme.bold_font())
	tooltip_text = "%s (%s)" % [team_name, short]


## Platzhalter-Porträt: beliebiger Text (z. B. Initialen eines Spielers) auf einer Farbe.
func setup_custom(text: String, color: Color, edge: int = 40, tip: String = "") -> void:
	setup("", text, edge)
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(maxi(4, int(edge * 0.2)))
	add_theme_stylebox_override("panel", box)
	_label.text = text
	_label.add_theme_color_override("font_color", UiPalette.text_on(color))
	tooltip_text = tip
