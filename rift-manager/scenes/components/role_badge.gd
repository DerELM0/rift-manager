class_name RoleBadge
extends Label
## Kleines Rollen-Badge (TOP, JGL, MID, ADC, SUP) in der festen Rollenfarbe
## (UiPalette.ROLE_COLORS, Plan UI2b).
##
##   var badge := RoleBadge.new()
##   badge.setup("JGL")

const WIDTH: int = 46


func setup(role: String) -> void:
	text = role
	var color: Color = UiPalette.role_color(role)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, 0.22)
	box.border_color = color
	box.set_border_width_all(1)
	box.set_corner_radius_all(4)
	box.content_margin_left = 4
	box.content_margin_right = 4
	box.content_margin_top = 0
	box.content_margin_bottom = 0
	add_theme_stylebox_override("normal", box)
	add_theme_color_override("font_color", color.lightened(0.25))
	add_theme_font_size_override("font_size", 12)
	if UiTheme.bold_font() != null:
		add_theme_font_override("font", UiTheme.bold_font())
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	custom_minimum_size.x = WIDTH
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if Lexikon.has("rolle:" + role):
		Tooltips.attach_entry(self, "rolle:" + role)  # Rolle mit OVR-Gewichten (Plan UI3)
	else:
		tooltip_text = WorldQuery.ROLE_NAMES.get(role, role)
	mouse_filter = Control.MOUSE_FILTER_PASS
