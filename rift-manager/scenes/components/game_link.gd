class_name GameLink
extends LinkButton
## Link auf eine Seite im Spielrahmen: Spielername → Spielerakte, Teamname → Teamseite.
## Klick öffnet die Seite (App.open, mit Zurück/Vor). Hover zeigt einen einfachen
## Tooltip (die Tooltips wie in Crusader Kings 3 kommen mit UI3).
##
##   row.add_child(GameLink.player(p, team))
##   row.add_child(GameLink.team(team))

var _route: String = ""


func _init() -> void:
	underline = LinkButton.UNDERLINE_MODE_ON_HOVER
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_color_override("font_color", UiPalette.TEXT)
	add_theme_color_override("font_hover_color", UiPalette.accent_hover())
	add_theme_color_override("font_pressed_color", UiPalette.ACCENT)
	pressed.connect(func() -> void: App.open(_route))


## Link auf die Spielerakte. team darf null sein (vereinslos).
static func player(p: Player, on_team: Team = null) -> GameLink:
	var link := GameLink.new()
	link.text = p.display_name()
	link._route = App.player_route(p.display_name())
	var where: String = on_team.short if on_team != null else "vereinslos"
	link.tooltip_text = "%s · %s · OVR %.1f · %d Jahre · %s" % [p.display_name(),
			WorldQuery.ROLE_NAMES.get(p.role, p.role), p.overall(), p.age, where]
	return link


## Link auf eine beliebige Seite des Spielrahmens (Adresse wie im Router).
static func page(label: String, route: String, tip: String = "") -> GameLink:
	var link := GameLink.new()
	link.text = label
	link._route = route
	link.tooltip_text = tip
	return link


## Link auf einen Spieler nur über den Gamertag (z. B. aus der Chronik).
static func player_tag(tag: String) -> GameLink:
	var link := GameLink.new()
	link.text = tag
	link._route = App.player_route(tag)
	link.tooltip_text = "Spielerakte von %s öffnen" % tag
	return link


## Link auf die Teamseite. full_name: ganzer Name statt Kürzel.
static func team(t: Team, full_name: bool = true) -> GameLink:
	return team_short(t.short, t.name if full_name else t.short, t.name)


## Link auf ein Team über Kürzel und Anzeigetext.
static func team_short(short: String, label: String, team_name: String = "") -> GameLink:
	var link := GameLink.new()
	link.text = label
	link._route = App.team_route(short)
	link.tooltip_text = "%s (%s)" % [team_name, short] if not team_name.is_empty() else short
	return link


## Wappen und Teamname als Link in einer Zeile.
static func team_with_crest(t: Team, edge: int = 22) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var crest := TeamCrest.new()
	crest.setup(t.short, t.name, edge)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crest)
	row.add_child(team(t))
	return row


## Kleines Wappen und Kürzel als Link (für schmale Tabellenspalten).
static func team_badge(t: Team, edge: int = 22) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var crest := TeamCrest.new()
	crest.setup(t.short, t.name, edge)
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crest)
	row.add_child(team_short(t.short, t.short, t.name))
	return row
