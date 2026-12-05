class_name UiTheme
extends RefCounted
## Richtet das Theme der Oberfläche beim Start ein (einmal, aus GameState):
## - Schrift Inter (assets/fonts, Lizenz OFL.txt daneben) als Standardschrift, mit
##   gleich breiten Ziffern, dazu eine fette Variante für Titel und Knöpfe.
## - Akzent: Alle Farben im Theme, die dem alten Blau entsprechen, werden aus
##   UiPalette.ACCENT abgeleitet. So steht die Akzentfarbe nur an einer Stelle.
## - Neue Stile für Hauptmenü und Spielrahmen (TopBar, AreaTab, SubTab, MenuBigButton,
##   WeiterButton, PageTitleLabel, HeroTitleLabel, Tile).
## - UI-Skalierung aus user://ui.cfg.
##
## Das Theme selbst bleibt themes/rift_dark.tres; geändert wird nur die geladene Kopie
## im Speicher (alle Szenen teilen sie), die Datei bleibt unverändert.

const THEME_PATH: String = "res://themes/rift_dark.tres"
const FONT_PATH: String = "res://assets/fonts/Inter-Variable.ttf"
const UI_CONFIG_PATH: String = "user://ui.cfg"

## UI-Skalierung in Prozent (Einstellungen), Grenzen und Schritt.
const SCALE_MIN: int = 90
const SCALE_MAX: int = 125
const SCALE_STEP: int = 5

## Die Akzent-Töne, die in rift_dark.tres stehen (Blau, Hover, Gedrückt).
const OLD_ACCENT: Color = Color(0.357, 0.576, 1)
const OLD_ACCENT_HOVER: Color = Color(0.478, 0.659, 1)
const OLD_ACCENT_PRESSED: Color = Color(0.29, 0.49, 0.878)

static var _done: bool = false
static var _bold: Font = null


## Einmal beim Start aufrufen. Weitere Aufrufe tun nichts.
static func setup(root: Window) -> void:
	if _done:
		return
	_done = true
	var theme: Theme = load(THEME_PATH)
	if theme == null:
		push_warning("UiTheme: %s fehlt." % THEME_PATH)
		return
	_setup_fonts(theme)
	_remap_accent(theme)
	_add_styles(theme)
	# Fenster ohne eigenes Theme (z. B. Dialoge, Popups) bekommen dasselbe Theme.
	root.theme = theme
	apply_scale(root, load_scale())


## Fette Schrift (für Komponenten, die sie direkt brauchen). null vor setup().
static func bold_font() -> Font:
	return _bold


# --- Schrift ----------------------------------------------------------------

static func _setup_fonts(theme: Theme) -> void:
	if not ResourceLoader.exists(FONT_PATH):
		push_warning("UiTheme: Schrift %s fehlt (im Editor einmal öffnen, damit sie importiert wird)." % FONT_PATH)
		return
	var base: Font = load(FONT_PATH)
	if base == null:
		return
	var ts: TextServer = TextServerManager.get_primary_interface()
	var tnum: int = ts.name_to_tag("tnum")
	var wght: int = ts.name_to_tag("wght")
	var regular := FontVariation.new()
	regular.base_font = base
	regular.variation_opentype = {wght: 420}
	regular.opentype_features = {tnum: 1}
	var bold := FontVariation.new()
	bold.base_font = base
	bold.variation_opentype = {wght: 650}
	bold.opentype_features = {tnum: 1}
	_bold = bold
	theme.default_font = regular
	for type_name: String in ["TitleLabel", "NavTitleLabel", "SectionLabel", "ScoreLabel", "AccentButton",
			"OverlayTitleLabel", "ChampionLabel", "WinnerLabel"]:
		theme.set_font("font", type_name, bold)


# --- Akzentfarbe ------------------------------------------------------------

## Ersetzt die alten Akzent-Töne in Farben und StyleBoxen durch die aus UiPalette.
static func _remap_accent(theme: Theme) -> void:
	var seen: Dictionary = {}
	for type_name: String in theme.get_type_list():
		for color_name: String in theme.get_color_list(type_name):
			var c: Color = theme.get_color(color_name, type_name)
			var mapped: Color = _map_color(c)
			if mapped != c:
				theme.set_color(color_name, type_name, mapped)
		for style_name: String in theme.get_stylebox_list(type_name):
			var box: StyleBox = theme.get_stylebox(style_name, type_name)
			if box is StyleBoxFlat and not seen.has(box):
				seen[box] = true
				var flat: StyleBoxFlat = box
				flat.bg_color = _map_color(flat.bg_color)
				flat.border_color = _map_color(flat.border_color)


static func _map_color(c: Color) -> Color:
	for pair: Array in [[OLD_ACCENT, UiPalette.ACCENT], [OLD_ACCENT_HOVER, UiPalette.accent_hover()],
			[OLD_ACCENT_PRESSED, UiPalette.accent_pressed()]]:
		var old: Color = pair[0]
		if absf(c.r - old.r) < 0.01 and absf(c.g - old.g) < 0.01 and absf(c.b - old.b) < 0.01:
			var target: Color = pair[1]
			return Color(target, c.a)
	return c


# --- Neue Stile ---------------------------------------------------------------

static func _add_styles(theme: Theme) -> void:
	# Oberleiste und Unterleiste des Spielrahmens
	_panel(theme, "TopBar", _box(UiPalette.BG_BAR, 0, [16, 6, 16, 6], {"bottom": 1}))
	_panel(theme, "SubBar", _box(UiPalette.BG, 0, [16, 2, 16, 0], {"bottom": 1}))
	_panel(theme, "Tile", _box(UiPalette.BG_RAISED, 8, [18, 14, 18, 14], {"all": 1}))
	_panel(theme, "MenuPanel", _box(Color(UiPalette.BG_RAISED, 0.92), 12, [32, 28, 32, 28], {"all": 1}))
	_panel(theme, "MessageBar", _box(Color(UiPalette.BG_RAISED, 0.95), 6, [14, 6, 14, 6], {"all": 1}))

	# Bereichs-Reiter (Portal, Kader …): flach, aktiv mit Akzent-Linie unten
	theme.set_type_variation("AreaTab", "Button")
	var tab_normal: StyleBoxFlat = _box(Color(0, 0, 0, 0), 4, [14, 8, 14, 8], {})
	var tab_hover: StyleBoxFlat = _box(UiPalette.BG_HOVER, 4, [14, 8, 14, 8], {})
	var tab_active: StyleBoxFlat = _box(UiPalette.accent_soft(0.14), 4, [14, 8, 14, 5], {})
	tab_active.border_width_bottom = 3
	tab_active.border_color = UiPalette.ACCENT
	_button_styles(theme, "AreaTab", tab_normal, tab_hover, tab_active, tab_active)
	theme.set_font_size("font_size", "AreaTab", 17)
	theme.set_color("font_color", "AreaTab", UiPalette.TEXT_MUTED)
	theme.set_color("font_hover_color", "AreaTab", UiPalette.TEXT)
	theme.set_color("font_pressed_color", "AreaTab", Color.WHITE)
	theme.set_color("font_hover_pressed_color", "AreaTab", Color.WHITE)
	if _bold != null:
		theme.set_font("font", "AreaTab", _bold)

	# Unterseiten-Reiter: kleiner, aktiv in Akzentfarbe mit dünner Linie
	theme.set_type_variation("SubTab", "Button")
	var sub_normal: StyleBoxFlat = _box(Color(0, 0, 0, 0), 0, [12, 8, 12, 8], {})
	var sub_hover: StyleBoxFlat = _box(Color(0, 0, 0, 0), 0, [12, 8, 12, 6], {})
	sub_hover.border_width_bottom = 2
	sub_hover.border_color = UiPalette.BORDER_STRONG
	var sub_active: StyleBoxFlat = _box(Color(0, 0, 0, 0), 0, [12, 8, 12, 6], {})
	sub_active.border_width_bottom = 2
	sub_active.border_color = UiPalette.ACCENT
	_button_styles(theme, "SubTab", sub_normal, sub_hover, sub_active, sub_active)
	theme.set_font_size("font_size", "SubTab", 15)
	theme.set_color("font_color", "SubTab", UiPalette.TEXT_MUTED)
	theme.set_color("font_hover_color", "SubTab", UiPalette.TEXT)
	theme.set_color("font_pressed_color", "SubTab", UiPalette.accent_hover())
	theme.set_color("font_hover_pressed_color", "SubTab", UiPalette.accent_hover())
	theme.set_color("font_disabled_color", "SubTab", Color(UiPalette.TEXT_MUTED, 0.4))
	theme.set_stylebox("disabled", "SubTab", sub_normal)

	# Große Knöpfe im Hauptmenü
	theme.set_type_variation("MenuBigButton", "Button")
	var big_normal: StyleBoxFlat = _box(UiPalette.BG_RAISED, 8, [24, 14, 24, 14], {"all": 1})
	var big_hover: StyleBoxFlat = _box(UiPalette.BG_HOVER, 8, [24, 14, 24, 14], {"all": 1})
	big_hover.border_color = UiPalette.ACCENT
	var big_pressed: StyleBoxFlat = _box(UiPalette.accent_soft(0.25), 8, [24, 14, 24, 14], {"all": 1})
	big_pressed.border_color = UiPalette.ACCENT
	var big_disabled: StyleBoxFlat = _box(Color(UiPalette.BG_RAISED, 0.5), 8, [24, 14, 24, 14], {"all": 1})
	_button_styles(theme, "MenuBigButton", big_normal, big_hover, big_pressed, big_pressed)
	theme.set_stylebox("disabled", "MenuBigButton", big_disabled)
	theme.set_font_size("font_size", "MenuBigButton", 20)
	theme.set_constant("h_separation", "MenuBigButton", 14)
	if _bold != null:
		theme.set_font("font", "MenuBigButton", _bold)

	# Weiter-Knopf: Akzent, groß
	theme.set_type_variation("WeiterButton", "AccentButton")
	theme.set_font_size("font_size", "WeiterButton", 19)
	var weiter: StyleBoxFlat = _box(UiPalette.ACCENT, 6, [26, 9, 26, 9], {})
	var weiter_hover: StyleBoxFlat = _box(UiPalette.accent_hover(), 6, [26, 9, 26, 9], {})
	var weiter_pressed: StyleBoxFlat = _box(UiPalette.accent_pressed(), 6, [26, 9, 26, 9], {})
	var weiter_disabled: StyleBoxFlat = _box(Color(UiPalette.ACCENT, 0.35), 6, [26, 9, 26, 9], {})
	_button_styles(theme, "WeiterButton", weiter, weiter_hover, weiter_pressed, weiter_pressed)
	theme.set_stylebox("disabled", "WeiterButton", weiter_disabled)
	theme.set_color("font_disabled_color", "WeiterButton", Color(UiPalette.TEXT_ON_ACCENT, 0.6))

	# Überschriften
	theme.set_type_variation("PageTitleLabel", "Label")
	theme.set_font_size("font_size", "PageTitleLabel", 28)
	theme.set_type_variation("HeroTitleLabel", "Label")
	theme.set_font_size("font_size", "HeroTitleLabel", 64)
	theme.set_type_variation("DateLabel", "Label")
	theme.set_font_size("font_size", "DateLabel", 17)
	theme.set_type_variation("SmallMutedLabel", "Label")
	theme.set_font_size("font_size", "SmallMutedLabel", 13)
	theme.set_color("font_color", "SmallMutedLabel", UiPalette.TEXT_MUTED)
	if _bold != null:
		for type_name: String in ["PageTitleLabel", "HeroTitleLabel", "DateLabel"]:
			theme.set_font("font", type_name, _bold)


static func _panel(theme: Theme, type_name: String, box: StyleBox) -> void:
	theme.set_type_variation(type_name, "PanelContainer")
	theme.set_stylebox("panel", type_name, box)


static func _button_styles(theme: Theme, type_name: String, normal: StyleBox, hover: StyleBox,
		pressed: StyleBox, hover_pressed: StyleBox) -> void:
	theme.set_stylebox("normal", type_name, normal)
	theme.set_stylebox("hover", type_name, hover)
	theme.set_stylebox("pressed", type_name, pressed)
	theme.set_stylebox("hover_pressed", type_name, hover_pressed)
	theme.set_stylebox("focus", type_name, StyleBoxEmpty.new())


## StyleBoxFlat mit Farbe, Eckradius, Innenabstand [links, oben, rechts, unten] und
## Rand ({"all": 1} oder {"bottom": 1}) in UiPalette.BORDER.
static func _box(color: Color, radius: int, margins: Array, border: Dictionary) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(radius)
	box.content_margin_left = margins[0]
	box.content_margin_top = margins[1]
	box.content_margin_right = margins[2]
	box.content_margin_bottom = margins[3]
	box.border_color = UiPalette.BORDER
	if border.has("all"):
		box.set_border_width_all(int(border["all"]))
	if border.has("bottom"):
		box.border_width_bottom = int(border["bottom"])
	return box


# --- UI-Skalierung ----------------------------------------------------------

## Gespeicherte UI-Skalierung in Prozent (Standard 100).
static func load_scale() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(UI_CONFIG_PATH) != OK:
		return 100
	return clampi(int(cfg.get_value("ui", "scale", 100)), SCALE_MIN, SCALE_MAX)


static func save_scale(percent: int) -> void:
	var cfg := ConfigFile.new()
	cfg.load(UI_CONFIG_PATH)  # vorhandene Werte behalten; fehlt die Datei, ist cfg leer
	cfg.set_value("ui", "scale", clampi(percent, SCALE_MIN, SCALE_MAX))
	cfg.save(UI_CONFIG_PATH)


## Setzt die UI-Skalierung. 1440p skaliert durch canvas_items schon von selbst mit;
## das hier ist ein Faktor obendrauf.
static func apply_scale(root: Window, percent: int) -> void:
	root.content_scale_factor = clampi(percent, SCALE_MIN, SCALE_MAX) / 100.0
