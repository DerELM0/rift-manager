class_name TraitChip
extends Label
## Ein Trait als Chip mit Tooltip. Text und Art kommen aus data/default/traits.csv
## (über TraitRules). Die Art ist an Farbe und Symbol erkennbar (Plan UI2b):
## ▲ positiv, ◆ gemischt, ▼ negativ (Farben in UiPalette.TRAIT_COLORS).


func setup(trait_name: String) -> void:
	theme_type_variation = &"ChipLabel"
	var info: TraitDef = TraitRules.get_trait(trait_name)
	if info == null:
		text = trait_name
		tooltip_text = "Unbekannter Trait (fehlt in traits.csv)."
		return
	text = "%s %s" % [UiPalette.TRAIT_SYMBOLS.get(info.art, "•"), trait_name]
	add_theme_color_override("font_color", UiPalette.TRAIT_COLORS.get(info.art, UiPalette.TEXT))
	var tip: String = info.tooltip if not info.tooltip.is_empty() else "Noch keine Beschreibung."
	tooltip_text = "%s (%s)\n%s" % [trait_name, info.art, tip]
	mouse_filter = Control.MOUSE_FILTER_PASS


## Kleine Legende der Trait-Arten (▲ positiv · ◆ gemischt · ▼ negativ).
static func legend() -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	for art: String in ["positiv", "gemischt", "negativ"]:
		var l := Label.new()
		l.text = "%s %s" % [UiPalette.TRAIT_SYMBOLS[art], art]
		l.theme_type_variation = &"SmallMutedLabel"
		l.add_theme_color_override("font_color", UiPalette.TRAIT_COLORS[art])
		box.add_child(l)
	return box
