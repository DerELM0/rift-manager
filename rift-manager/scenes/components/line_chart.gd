class_name LineChart
extends Control
## Einfaches Liniendiagramm über die Jahre (UI4, Verein › Finanzen): mehrere Reihen mit
## Farbe und Namen, Achse links mit drei Werten (Geld kurz), Jahre unten, Legende oben.
## Bei nur einem Punkt je Reihe wird ein Punkt gezeichnet. Nur Anzeige.
##
##   var chart := LineChart.new()
##   chart.setup([2026, 2027], [{"name": "Budget", "color": UiPalette.ACCENT, "values": [800000.0, 750000.0]}])

const LEFT: float = 64.0
const BOTTOM: float = 22.0
const TOP: float = 26.0
const RIGHT: float = 12.0

var _labels: Array = []
var _series: Array[Dictionary] = []
var _low: float = 0.0
var _high: float = 1.0


func _init() -> void:
	custom_minimum_size = Vector2(520, 220)
	mouse_filter = Control.MOUSE_FILTER_PASS


## labels: Beschriftung je Punkt (z. B. Jahre); series: [{"name", "color", "values"}].
func setup(labels: Array, series: Array[Dictionary]) -> void:
	_labels = labels
	_series = series
	_low = 0.0
	_high = 1.0
	for s: Dictionary in series:
		for v: Variant in s["values"]:
			_low = minf(_low, float(v))
			_high = maxf(_high, float(v))
	_high *= 1.08
	queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var fsize: int = 12
	var plot := Rect2(LEFT, TOP, size.x - LEFT - RIGHT, size.y - TOP - BOTTOM)
	# Raster und Achsenwerte
	for i: int in 3:
		var value: float = _low + (_high - _low) * i / 2.0
		var y: float = _y(value, plot)
		draw_line(Vector2(plot.position.x, y), Vector2(plot.end.x, y), UiPalette.BORDER, 1.0)
		draw_string(font, Vector2(0, y + 4), UiFormat.money_short(roundi(value)), HORIZONTAL_ALIGNMENT_RIGHT,
				LEFT - 8, fsize, UiPalette.TEXT_MUTED)
	# Jahre
	for i: int in _labels.size():
		var x: float = _x(i, plot)
		draw_string(font, Vector2(x - 30, size.y - 4), str(_labels[i]), HORIZONTAL_ALIGNMENT_CENTER, 60, fsize,
				UiPalette.TEXT_MUTED)
	# Legende
	var lx: float = LEFT
	for s: Dictionary in _series:
		var color: Color = s["color"]
		draw_rect(Rect2(lx, 6, 12, 12), color)
		draw_string(font, Vector2(lx + 18, 17), str(s["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, UiPalette.TEXT)
		lx += 30 + font.get_string_size(str(s["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, fsize).x
	# Reihen
	for s: Dictionary in _series:
		var values: Array = s["values"]
		var color: Color = s["color"]
		var points := PackedVector2Array()
		for i: int in values.size():
			points.append(Vector2(_x(i, plot), _y(float(values[i]), plot)))
		if points.size() >= 2:
			draw_polyline(points, color, 2.0, true)
		for p: Vector2 in points:
			draw_circle(p, 3.0, color)


func _x(i: int, plot: Rect2) -> float:
	if _labels.size() <= 1:
		return plot.position.x + plot.size.x / 2.0
	return plot.position.x + 10.0 + i * (plot.size.x - 20.0) / (_labels.size() - 1)


func _y(value: float, plot: Rect2) -> float:
	return plot.end.y - (value - _low) / maxf(1.0, _high - _low) * plot.size.y


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()
