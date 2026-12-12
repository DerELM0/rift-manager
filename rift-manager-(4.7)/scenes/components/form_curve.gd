class_name FormCurve
extends Control
## Form der letzten Spiele als Kurve wie im Football Manager: je Spiel ein Punkt in der
## Farbe der Note, verbunden durch eine Linie; die gestrichelte Linie ist die Mitte (71).
##
##   var curve := FormCurve.new()
##   curve.setup([72, 65, 80, 77, 69])

const GRADE_MIN: float = 40.0
const GRADE_MAX: float = 100.0
const CENTER: float = 71.0

var _grades: Array[int] = []


func _init() -> void:
	custom_minimum_size = Vector2(300, 110)


func setup(grades: Array[int]) -> void:
	_grades = grades
	queue_redraw()


## Farbe einer Spielnote.
static func grade_color(grade: float) -> Color:
	if grade >= 78.0:
		return UiPalette.GOOD
	if grade >= 70.0:
		return UiPalette.ACCENT
	if grade >= 62.0:
		return UiPalette.WARN
	return UiPalette.BAD


func _y(grade: float) -> float:
	var t: float = clampf((grade - GRADE_MIN) / (GRADE_MAX - GRADE_MIN), 0.0, 1.0)
	return 10.0 + (size.y - 20.0) * (1.0 - t)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(UiPalette.BG, 0.6))
	var cy: float = _y(CENTER)
	draw_dashed_line(Vector2(0, cy), Vector2(size.x, cy), UiPalette.BORDER_STRONG, 1.0, 6.0)
	if _grades.is_empty():
		var font: Font = get_theme_default_font()
		draw_string(font, Vector2(10, size.y / 2.0), "Noch keine Spiele", HORIZONTAL_ALIGNMENT_LEFT, -1,
				get_theme_default_font_size(), UiPalette.TEXT_MUTED)
		return
	var step: float = size.x / maxf(1.0, _grades.size())
	var points: PackedVector2Array = []
	for i: int in _grades.size():
		points.append(Vector2(step * (i + 0.5), _y(_grades[i])))
	if points.size() > 1:
		draw_polyline(points, Color(UiPalette.TEXT_MUTED, 0.8), 2.0, true)
	var font2: Font = get_theme_default_font()
	for i: int in points.size():
		draw_circle(points[i], 7.0, grade_color(_grades[i]))
		draw_string(font2, points[i] + Vector2(-12, -12), str(_grades[i]), HORIZONTAL_ALIGNMENT_CENTER, 24,
				12, UiPalette.TEXT)
