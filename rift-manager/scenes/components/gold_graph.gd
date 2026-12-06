class_name GoldGraph
extends Control
## Goldverlauf eines Spiels: Golddifferenz Team A − Team B pro Minute
## (MatchResult.gold). Über der Nulllinie führt Team A (Farbe von "TeamALabel"),
## darunter Team B ("TeamBLabel"). Linie mit Antialiasing, Markierung bei Minute 14
## (Ende der Laning-Phase).
##
##   var graph := GoldGraph.new()
##   graph.setup(game.gold, "C7", "GFB")

const LEFT: float = 52.0
const BOTTOM: float = 20.0

var _gold: Array[int] = []
var _name_a: String = ""
var _name_b: String = ""


func _init() -> void:
	custom_minimum_size = Vector2(420, 170)
	mouse_filter = Control.MOUSE_FILTER_PASS


func setup(gold: Array[int], name_a: String, name_b: String) -> void:
	_gold = gold
	_name_a = name_a
	_name_b = name_b
	var peak_a: int = 0
	var peak_b: int = 0
	for v: int in gold:
		peak_a = maxi(peak_a, v)
		peak_b = maxi(peak_b, -v)
	tooltip_text = "Golddifferenz pro Minute. Größter Vorsprung: %s %s, %s %s." % [
			_name_a, UiFormat.thousands(peak_a), _name_b, UiFormat.thousands(peak_b)]
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var fs: int = get_theme_default_font_size() - 3
	var color_a: Color = get_theme_color("font_color", "TeamALabel")
	var color_b: Color = get_theme_color("font_color", "TeamBLabel")
	var plot := Rect2(LEFT, 6.0, size.x - LEFT - 8.0, size.y - BOTTOM - 10.0)
	draw_rect(plot, Color(UiPalette.BG_HOVER, 0.35))
	if _gold.size() < 2:
		return
	var peak: int = 1000
	for v: int in _gold:
		peak = maxi(peak, absi(v))
	var span: float = ceilf(peak / 1000.0) * 1000.0
	var last: int = _gold.size() - 1
	var zero_y: float = plot.get_center().y
	var to_point := func(minute: int, value: int) -> Vector2:
		return Vector2(plot.position.x + plot.size.x * minute / float(last),
				zero_y - plot.size.y / 2.0 * value / span)
	# Flächen je Seite; wechselt die Führung, wird der Streifen am Nulldurchgang geteilt
	for m: int in last:
		var p0: Vector2 = to_point.call(m, _gold[m])
		var p1: Vector2 = to_point.call(m + 1, _gold[m + 1])
		if (_gold[m] > 0 and _gold[m + 1] < 0) or (_gold[m] < 0 and _gold[m + 1] > 0):
			var t: float = float(_gold[m]) / float(_gold[m] - _gold[m + 1])
			var cross := Vector2(lerpf(p0.x, p1.x, t), zero_y)
			_area([Vector2(p0.x, zero_y), p0, cross], _gold[m] > 0, color_a, color_b)
			_area([cross, p1, Vector2(p1.x, zero_y)], _gold[m + 1] > 0, color_a, color_b)
		else:
			_area([Vector2(p0.x, zero_y), p0, p1, Vector2(p1.x, zero_y)], _gold[m] + _gold[m + 1] > 0, color_a, color_b)
	# Nulllinie, Minute 14, Achsen
	draw_line(Vector2(plot.position.x, zero_y), Vector2(plot.end.x, zero_y), UiPalette.BORDER_STRONG, 1.0)
	if last > 14:
		var x14: float = (to_point.call(14, 0) as Vector2).x
		draw_dashed_line(Vector2(x14, plot.position.y), Vector2(x14, plot.end.y), UiPalette.BORDER_STRONG, 1.0, 4.0)
		draw_string(font, Vector2(x14 + 3, plot.position.y + fs), "14'", HORIZONTAL_ALIGNMENT_LEFT, -1, fs,
				UiPalette.TEXT_MUTED)
	var top_text: String = "+%dk" % int(span / 1000.0)
	draw_string(font, Vector2(0, plot.position.y + fs), top_text, HORIZONTAL_ALIGNMENT_RIGHT, LEFT - 6, fs, color_a)
	draw_string(font, Vector2(0, zero_y + fs / 2.0), "0", HORIZONTAL_ALIGNMENT_RIGHT, LEFT - 6, fs, UiPalette.TEXT_MUTED)
	draw_string(font, Vector2(0, plot.end.y), "−%dk" % int(span / 1000.0), HORIZONTAL_ALIGNMENT_RIGHT, LEFT - 6, fs,
			color_b)
	for minute: int in range(0, last + 1, 10):
		var x: float = (to_point.call(minute, 0) as Vector2).x
		draw_string(font, Vector2(x - 12, size.y - 4), "%d'" % minute, HORIZONTAL_ALIGNMENT_CENTER, 24, fs,
				UiPalette.TEXT_MUTED)
	# Linie
	var points: PackedVector2Array = []
	for m: int in _gold.size():
		points.append(to_point.call(m, _gold[m]))
	draw_polyline(points, UiPalette.TEXT, 2.0, true)
	draw_string(font, Vector2(plot.position.x + 6, plot.position.y + fs + 2), _name_a + " vorne",
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, color_a)
	draw_string(font, Vector2(plot.position.x + 6, plot.end.y - 4), _name_b + " vorne", HORIZONTAL_ALIGNMENT_LEFT,
			-1, fs, color_b)


## Fläche ohne doppelte Punkte zeichnen (zu flache Stücke auslassen).
func _area(points: Array, side_a: bool, color_a: Color, color_b: Color) -> void:
	var clean: PackedVector2Array = []
	for p: Vector2 in points:
		if clean.is_empty() or not clean[clean.size() - 1].is_equal_approx(p):
			clean.append(p)
	if clean.size() >= 3 and clean[0].is_equal_approx(clean[clean.size() - 1]):
		clean.remove_at(clean.size() - 1)
	if clean.size() < 3 or absf(_signed_area(clean)) < 0.5:
		return
	draw_colored_polygon(clean, Color(color_a if side_a else color_b, 0.22))


static func _signed_area(points: PackedVector2Array) -> float:
	var total: float = 0.0
	for i: int in points.size():
		var a: Vector2 = points[i]
		var b: Vector2 = points[(i + 1) % points.size()]
		total += a.x * b.y - b.x * a.y
	return total / 2.0
