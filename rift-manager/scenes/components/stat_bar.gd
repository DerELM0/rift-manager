class_name StatBar
extends Control
## Ein Wert als Balken wie in Teamfight Manager 2: Spur 0–100, graues Band für die
## Liga-Mitte (mittlere 50 % der Starter derselben Rolle), Füllung bis zum Wert in der
## Farbe nach Stufe, Punkt am Ende. Name und Zahl stehen daneben (siehe setup).
##
##   var bar := StatBar.new()
##   bar.setup("Mechanics", 78.4, 70.0, 82.5)   # band_low/high < 0 = kein Band
##   bar.setup("Mechanics", 78.4, 70.0, 82.5, 0.35, true)   # Gewicht in der OVR-Formel,
##                                                         # true = Schlüsselwert der Rolle
## Schlüsselwerte der Rolle (die wichtigsten zwei, bei Gleichstand mehr) stehen fett mit
## einem kleinen Punkt davor (wie im Football Manager). Die genauen Gewichte zeigt die
## Seite nicht, nur der Tooltip unter „So wird gerechnet“ (Entscheidung 12.12.2026).

const BAR_HEIGHT: float = 10.0
const LABEL_WIDTH: float = 120.0
## Einzug des Namens; davor steht bei Schlüsselwerten der Punkt.
const DOT_SPACE: float = 14.0
const VALUE_WIDTH: float = 52.0

var _title: String = ""
var _value: float = 0.0
var _band_low: float = -1.0
var _band_high: float = -1.0
var _weight: float = -1.0
var _key: bool = false
## true = Einzug für den Punkt frei lassen, auch ohne Gewicht (z. B. Overall unter
## den gewichteten Werten), damit alle Namen bündig stehen.
var reserve_weight: bool = false


func _init() -> void:
	custom_minimum_size = Vector2(380, 26)
	mouse_filter = Control.MOUSE_FILTER_PASS


func setup(title: String, value: float, band_low: float = -1.0, band_high: float = -1.0,
		weight: float = -1.0, key: bool = false) -> void:
	_title = title
	_value = value
	_band_low = band_low
	_band_high = band_high
	_weight = weight
	_key = key
	if band_low >= 0.0:
		tooltip_text = "%s %.1f · Liga-Mitte (mittlere 50 %% der Starter dieser Rolle): %.1f–%.1f" % [
				title, value, band_low, band_high]
	else:
		tooltip_text = "%s %.1f" % [title, value]
	if key:
		tooltip_text += " · einer der Schlüsselwerte dieser Rolle"
	queue_redraw()


## Farbe nach Stufe: stark grün, gut hell, mittel gelb, schwach rot.
static func tier_color(value: float) -> Color:
	if value >= 85.0:
		return UiPalette.GOOD
	if value >= 75.0:
		return UiPalette.ACCENT
	if value >= 65.0:
		return UiPalette.WARN
	return UiPalette.BAD


func _draw() -> void:
	var font: Font = get_theme_default_font()
	var font_size: int = get_theme_default_font_size()
	var baseline: float = (size.y + font.get_ascent(font_size) - font.get_descent(font_size)) / 2.0
	var title_font: Font = font
	if _key and UiTheme.bold_font() != null:
		title_font = UiTheme.bold_font()
	var indent: float = DOT_SPACE if _weight >= 0.0 or reserve_weight else 0.0
	if _key:
		draw_circle(Vector2(4.0, size.y / 2.0), 3.0, UiPalette.ACCENT)
	draw_string(title_font, Vector2(indent, baseline), _title, HORIZONTAL_ALIGNMENT_LEFT, LABEL_WIDTH - 8 - indent,
			font_size, UiPalette.TEXT if _key else UiPalette.TEXT_MUTED)
	var x0: float = LABEL_WIDTH + indent
	var width: float = maxf(20.0, size.x - x0 - VALUE_WIDTH)
	var y: float = (size.y - BAR_HEIGHT) / 2.0
	draw_rect(Rect2(x0, y, width, BAR_HEIGHT), UiPalette.BG_HOVER)
	if _band_low >= 0.0 and _band_high >= _band_low:
		var bx: float = x0 + width * clampf(_band_low / 100.0, 0.0, 1.0)
		var bw: float = width * clampf((_band_high - _band_low) / 100.0, 0.005, 1.0)
		draw_rect(Rect2(bx, y - 3, bw, BAR_HEIGHT + 6), Color(UiPalette.TEXT_MUTED, 0.28))
	var fill: float = width * clampf(_value / 100.0, 0.0, 1.0)
	var color: Color = tier_color(_value)
	draw_rect(Rect2(x0, y + 2, fill, BAR_HEIGHT - 4), color)
	draw_circle(Vector2(x0 + fill, y + BAR_HEIGHT / 2.0), BAR_HEIGHT / 2.0 + 1.0, color)
	draw_string(font, Vector2(x0 + width + 8, baseline), "%.1f" % _value, HORIZONTAL_ALIGNMENT_RIGHT,
			VALUE_WIDTH - 8, font_size, UiPalette.TEXT)
