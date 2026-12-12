class_name Stars
extends Control
## Bewertung als fünf Sterne in halben Schritten (z. B. Potential). Kanten mit
## Antialiasing (geglättete Umrisslinie über der Füllung).
##
##   var stars := Stars.new()
##   stars.setup(3.5, "Schätzung, Scouting kommt später")
##   stars.setup(3.5, "", 13)   # klein, z. B. in Tabellen

const GAP_FACTOR: float = 0.2

var _value: float = 0.0
var _size: float = 20.0


func _init() -> void:
	_update_min_size()
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_vertical = Control.SIZE_SHRINK_CENTER


## value 0..5 (halbe Schritte), star_size = Kantenlänge eines Sterns in Pixeln.
func setup(value: float, tip: String = "", star_size: float = 20.0) -> void:
	_value = clampf(value, 0.0, 5.0)
	_size = star_size
	tooltip_text = tip
	_update_min_size()
	queue_redraw()


func _update_min_size() -> void:
	custom_minimum_size = Vector2(5 * _size + 4 * _size * GAP_FACTOR, _size)


func _draw() -> void:
	var gap: float = _size * GAP_FACTOR
	for i: int in 5:
		var center := Vector2(i * (_size + gap) + _size / 2.0, _size / 2.0 + _size * 0.03)
		var points: PackedVector2Array = _star(center, _size / 2.0)
		_fill(points, UiPalette.BG_HOVER)
		var fill: float = clampf(_value - i, 0.0, 1.0)
		if fill >= 1.0:
			_fill(points, UiPalette.WARN)
		elif fill > 0.0:
			# halber Stern: Stern mit der linken Hälfte des Feldes schneiden
			var left := PackedVector2Array([center + Vector2(-_size, -_size),
					center + Vector2(0, -_size), center + Vector2(0, _size),
					center + Vector2(-_size, _size)])
			for part: PackedVector2Array in Geometry2D.intersect_polygons(points, left):
				_fill(part, UiPalette.WARN)


## Fläche plus geglättete Umrisslinie in derselben Farbe (Antialiasing der Kanten).
func _fill(points: PackedVector2Array, color: Color) -> void:
	draw_colored_polygon(points, color)
	var outline: PackedVector2Array = points.duplicate()
	outline.append(points[0])
	draw_polyline(outline, color, 1.0, true)


static func _star(center: Vector2, radius: float) -> PackedVector2Array:
	var points: PackedVector2Array = []
	for k: int in 10:
		var r: float = radius if k % 2 == 0 else radius * 0.45
		var angle: float = -PI / 2.0 + k * PI / 5.0
		points.append(center + Vector2(cos(angle), sin(angle)) * r)
	return points
