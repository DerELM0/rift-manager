class_name UiSettings
extends RefCounted
## Kleine Oberflächen-Einstellungen, die sich das Spiel merkt (nicht im Spielstand),
## in derselben Datei wie die UI-Skalierung (user://ui.cfg, Abschnitt "ui").
##
##   UiSettings.get_text("bracket_view", "baum")
##   UiSettings.set_text("bracket_view", "liste")

## Turnieransicht: "baum" (Standard) oder "liste".
const BRACKET_VIEW: String = "bracket_view"
## Tooltips (Plan UI3): Sekunden bis zum Erscheinen und bis zum Fixieren.
const TOOLTIP_DELAY: String = "tooltip_delay"
const TOOLTIP_FIX: String = "tooltip_fix"


static func get_text(key: String, default: String) -> String:
	var cfg := ConfigFile.new()
	if cfg.load(UiTheme.UI_CONFIG_PATH) != OK:
		return default
	return str(cfg.get_value("ui", key, default))


static func set_text(key: String, value: String) -> void:
	var cfg := ConfigFile.new()
	cfg.load(UiTheme.UI_CONFIG_PATH)  # vorhandene Werte behalten
	cfg.set_value("ui", key, value)
	cfg.save(UiTheme.UI_CONFIG_PATH)


static func get_float(key: String, default: float) -> float:
	var cfg := ConfigFile.new()
	if cfg.load(UiTheme.UI_CONFIG_PATH) != OK:
		return default
	return float(cfg.get_value("ui", key, default))


static func set_float(key: String, value: float) -> void:
	var cfg := ConfigFile.new()
	cfg.load(UiTheme.UI_CONFIG_PATH)
	cfg.set_value("ui", key, value)
	cfg.save(UiTheme.UI_CONFIG_PATH)
