class_name FlagIcon
extends Control
## Kleine Flagge für die Herkunft eines Spielers (Plan UI2b), aus UiFlags. Fehlt die
## Flagge, zeichnet sie einen neutralen grauen Platzhalter.
##
##   var flag := FlagIcon.new()
##   flag.setup("ko", "Korea")

const SIZE := Vector2(20, 15)

var _texture: Texture2D = null


func _init() -> void:
	custom_minimum_size = SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_PASS


func setup(language: String, region: String = "") -> void:
	_texture = UiFlags.texture(language, region)
	var land: String = UiFlags.country(language, region)
	tooltip_text = "Herkunft: %s (%s)" % [land, UiBuild.language_name(language)] if not land.is_empty() \
			else "Herkunft unbekannt (%s)" % UiBuild.language_name(language)
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, SIZE)
	if _texture != null:
		draw_texture_rect(_texture, rect, false)
	else:
		draw_rect(rect, UiPalette.BG_HOVER)
	draw_rect(rect, UiPalette.BORDER_STRONG, false, 1.0)
