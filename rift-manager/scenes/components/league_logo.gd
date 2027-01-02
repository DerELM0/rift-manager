class_name LeagueLogo
extends TextureRect
## Logo einer Liga oder eines internationalen Turniers (02.01.2027). Datei:
## res://assets/leagues/<logo>.svg, der Dateiname steht in begriffe.csv (Spalte logo).
## Ohne Datei bleibt das Logo unsichtbar und braucht keinen Platz.
##
##   row.add_child(LeagueLogo.create("KEL", 40))
##   button.icon = LeagueLogo.texture_of("KEL")

const LOGO_DIR: String = "res://assets/leagues/"

static var _cache: Dictionary = {}


static func create(id: String, edge: int = 24) -> LeagueLogo:
	var logo := LeagueLogo.new()
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	logo.mouse_filter = Control.MOUSE_FILTER_PASS
	logo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	logo.custom_minimum_size = Vector2(edge, edge)
	logo.texture = texture_of(id)
	logo.visible = logo.texture != null
	var full: String = Terms.full_name(id)
	logo.tooltip_text = full if full == Terms.name_of(id) else "%s (%s)" % [full, Terms.name_of(id)]
	return logo


## Logo mit Mipmaps, oder null, wenn es keine Datei gibt.
static func texture_of(id: String) -> Texture2D:
	if not _cache.has(id):
		var file: String = Terms.logo(id)
		_cache[id] = TeamCrest.sharp_texture(LOGO_DIR + file + ".svg") if not file.is_empty() else null
	return _cache[id]


## Ligen und Turniere, deren Name im Text vorkommt, in der Reihenfolge aus begriffe.csv
## (für Nachrichten und Überschriften wie "KEL Split 2").
static func ids_in(text: String) -> Array[String]:
	var found: Array[String] = []
	for art: String in ["liga", "turnier"]:
		for id: String in Terms.ids(art):
			var regex := RegEx.create_from_string("(?<![A-Za-z])" + Terms.name_of(id) + "(?![A-Za-z])")
			if regex.search(text) != null:
				found.append(id)
	return found
