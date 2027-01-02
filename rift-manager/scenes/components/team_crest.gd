class_name TeamCrest
extends PanelContainer
## Wappen eines Teams (Entscheidung 05.12.2026, Logos ab UI4 12.12.2026):
## - Liegt unter res://assets/logos/<KÜRZEL>.svg (zuerst, ab 19.12.2026) oder <KÜRZEL>.png
##   ein Logo, zeigt das Wappen dieses Bild, eingepasst in die Kantenlänge (Seitenverhältnis
##   bleibt). SVGs werden beim Import gerastert (Skalierung 3: Vorlage 120 px -> 360 px, die
##   größte Anzeige ist 96 px auf der Teamseite). Damit es auch klein scharf bleibt, rechnet
##   das Wappen beim ersten Laden Mipmaps aus, falls der Import keine hat, und zeichnet mit
##   Mipmap-Filter. PNG empfohlen: quadratisch, 256 px.
## - Sonst Platzhalter: Initialen des Teamnamens auf der Teamfarbe. Teamfarbe aus
##   teams.csv (Spalte farbe), sonst aus dem Namen erzeugt (UiPalette.team_color).
##
## Benutzung aus Code:
##   var crest := TeamCrest.new()
##   crest.setup("C7", "Cloud 7", 40)

const LOGO_DIR: String = "res://assets/logos/"

## Geladene Logos: Kürzel -> Texture2D (oder null, wenn es keins gibt).
static var _logo_cache: Dictionary = {}

var _label: Label = null
var _image: TextureRect = null


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_label)
	_image = TextureRect.new()
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_image.visible = false
	add_child(_image)


## short: Kürzel, team_name: voller Name, edge: Kantenlänge in Pixeln.
func setup(short: String, team_name: String, edge: int = 40) -> void:
	custom_minimum_size = Vector2(edge, edge)
	tooltip_text = "%s (%s)" % [team_name, short]
	var logo: Texture2D = logo_for(short)
	if logo != null:
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		_image.texture = logo
		_image.visible = true
		_label.visible = false
		return
	_image.visible = false
	_label.visible = true
	var color: Color = UiPalette.team_color(short, team_name)
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(maxi(4, int(edge * 0.2)))
	box.border_color = color.lightened(0.25)
	box.set_border_width_all(1)
	add_theme_stylebox_override("panel", box)
	_label.text = UiPalette.initials(team_name if not team_name.is_empty() else short)
	_label.add_theme_color_override("font_color", UiPalette.text_on(color))
	_label.add_theme_font_size_override("font_size", maxi(10, int(edge * 0.38)))
	if UiTheme.bold_font() != null:
		_label.add_theme_font_override("font", UiTheme.bold_font())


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


## Dateiendungen in der Reihenfolge, in der nach einem Logo gesucht wird.
const LOGO_EXTENSIONS: Array[String] = ["svg", "png"]


## Pfad des Logos eines Teams (erst SVG, dann PNG), oder "", wenn es keins gibt.
static func logo_path(short: String) -> String:
	if short.is_empty():
		return ""
	for ext: String in LOGO_EXTENSIONS:
		var path: String = LOGO_DIR + short + "." + ext
		if ResourceLoader.exists(path):
			return path
	return ""


## Logo eines Teams mit Mipmaps, oder null, wenn es keine Datei gibt.
static func logo_for(short: String) -> Texture2D:
	if short.is_empty():
		return null
	if _logo_cache.has(short):
		return _logo_cache[short]
	var path: String = logo_path(short)
	_logo_cache[short] = sharp_texture(path) if not path.is_empty() else null
	return _logo_cache[short]


## Bild mit Mipmaps (auch klein scharf), auch für LeagueLogo. null, wenn die Datei fehlt.
static func sharp_texture(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	var tex: Texture2D = load(path) as Texture2D
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null or img.has_mipmaps():
		return tex
	img = img.duplicate() as Image
	if img.is_compressed():
		img.decompress()
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
