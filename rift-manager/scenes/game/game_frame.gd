class_name GameFrame
extends Control
## Spielrahmen im GM-Modus (GDD 15, Spielrahmen; Plan UI1):
## - Oberleiste: Zurück/Vor, Wappen und Kürzel von „dein Team“, Bereiche als Reiter,
##   rechts Datum, Woche und Phase, der große Weiter-Knopf (eine Woche; Pfeil: bis
##   Phasenende) und das Menü (Speichern, Hauptmenü, Beenden).
## - Unterleiste: Unterseiten des Bereichs; spätere Seiten ausgegraut („kommt später“).
## - Inhalt: die gewählte Seite. In UI1 sind die Seiten noch Platzhalter (UI2–UI4).
##
## Tasten: Leertaste = Weiter (eine Woche), Alt+Pfeil links/rechts und Maustasten 4/5 =
## Zurück/Vor. Weiter, Speichern und Laden laufen über GameState im Hintergrund-Thread.
## Das Layout entsteht im Code (_build); Farben und Schriften aus dem Theme.

## „Hauptmenü“ gewählt. main.gd zeigt das Hauptmenü (die Welt bleibt geladen).
signal main_menu_requested

## Bereiche mit Unterseiten: [id, Titel]. "later" = spätere Seiten (ausgegraut).
const AREAS: Array[Dictionary] = [
	{"id": "portal", "title": "Portal",
		"pages": [["uebersicht", "Übersicht"], ["nachrichten", "Nachrichten"], ["kalender", "Kalender"]],
		"later": []},
	{"id": "kader", "title": "Kader",
		"pages": [["kader", "Kader"], ["aufstellung", "Aufstellung"], ["training", "Training"], ["taktik", "Taktik"]],
		"later": []},
	{"id": "markt", "title": "Markt",
		"pages": [["vereinslose", "Vereinslose"], ["transfers", "Transfers"], ["vertraege", "Verträge"]],
		"later": [["angebote", "Angebote"], ["scouting", "Scouting"]]},
	{"id": "wettbewerbe", "title": "Wettbewerbe",
		"pages": [["uebersicht", "Übersicht"], ["international", "Internationale Turniere"]],
		"later": [["tier2", "Tier 2/3"]]},
	{"id": "verein", "title": "Verein",
		"pages": [["finanzen", "Finanzen"], ["vorstand", "Vorstand"], ["coach", "Coach"]],
		"later": [["staff", "Staff"], ["ziele", "Ziele"]]},
	{"id": "welt", "title": "Welt",
		"pages": [["ligen", "Ligen"], ["statistiken", "Statistiken"], ["historie", "Historie"],
			["hall_of_fame", "Hall of Fame"], ["lexikon", "Lexikon"]],
		"later": []},
]

## Was auf den Platzhalter-Seiten später stehen wird (aus PLAN_UI, Abschnitt 3.2).
const PAGE_NOTES: Dictionary[String, String] = {
	"portal/uebersicht": "Nächste Spiele, Tabellenplatz, Form des Teams und Nachrichten aus der Chronik.",
	"portal/kalender": "Liste der Wochen des Jahres mit Phase und den Spielen deines Teams; die aktuelle Woche hervorgehoben.",
	"kader/kader": "Tabelle mit Rolle, OVR, Alter, Form, Saisonform, Vertrag und Status; Namen öffnen die Spielerakte.",
	"kader/aufstellung": "Starter je Rolle und Importplätze.",
	"markt/vereinslose": "Vereinslose Spieler je Region, filterbar.",
	"markt/transfers": "Chronik des Jahres: Verpflichtungen, Ablösen, kleine Fenster.",
	"markt/vertraege": "Kader mit Gehalt, Vertragsende, Buyout und Gehaltsrahmen.",
	"wettbewerbe/international": "Die internationalen Turniere des Jahres mit Turnierbaum und Serien (Match-Bildschirm).",
	"verein/finanzen": "Bilanz je Jahr und Gehaltsrahmen.",
	"verein/vorstand": "Vorstandsprofil und seine Werte.",
	"verein/coach": "Werte des Coaches.",
	"welt/ligen": "Alle Ligen als Karten.",
	"welt/statistiken": "Spielerranglisten je Liga.",
	"welt/historie": "Meister, Weltmeister, Rücktritte und Rookies je Jahr.",
}

const START_ROUTE: String = "portal/uebersicht"
## Spiel-Einstellungen im laufenden Spiel (Menü › Einstellungen, GM1).
const SETTINGS_ROUTE: String = "einstellungen"
## Vor-Spiel-Bildschirm (GM2), geöffnet, wenn „Weiter“ vor einer eigenen Serie hält.
const PREMATCH_ROUTE: String = "vorspiel"
const MESSAGE_SECONDS: float = 6.0

var _router := Router.new()
var _back_button: Button = null
var _forward_button: Button = null
var _crest: TeamCrest = null
var _team_label: Label = null
var _area_buttons: Dictionary[String, Button] = {}
var _area_group := ButtonGroup.new()
var _sub_row: HBoxContainer = null
var _date_label: Label = null
var _phase_label: Label = null
var _weiter_button: Button = null
var _weiter_menu: MenuButton = null
var _game_menu: MenuButton = null
var _page_host: MarginContainer = null
var _message_bar: PanelContainer = null
var _message_label: Label = null
var _message_timer: float = 0.0
var _save_dialog: ConfirmationDialog = null
var _save_edit: LineEdit = null
var _confirm: ConfirmationDialog = null
var _pending_action: Callable = Callable()
var _leave: LeavePrompt = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	_router.changed.connect(_on_route_changed)
	var state := App.state()
	state.world_changed.connect(_on_world_changed)
	state.team_changed.connect(_refresh_team)
	state.busy_changed.connect(_on_busy_changed)
	state.message.connect(_show_message)
	state.open_requested.connect(_on_open_requested)
	state.inbox_changed.connect(_refresh_inbox_badge)
	set_process(false)


func _exit_tree() -> void:
	var state := App.state()
	if state == null:
		return
	for pair: Array in [[state.world_changed, _on_world_changed], [state.team_changed, _refresh_team],
			[state.busy_changed, _on_busy_changed], [state.message, _show_message],
			[state.open_requested, _on_open_requested], [state.inbox_changed, _refresh_inbox_badge]]:
		var sig: Signal = pair[0]
		if sig.is_connected(pair[1]):
			sig.disconnect(pair[1])


## Beim Betreten aus dem Hauptmenü. new_game: Verlauf leeren und zur Startseite.
func enter(new_game: bool) -> void:
	_refresh_team()
	_refresh_date()
	if new_game or _router.current().is_empty():
		_router.reset(START_ROUTE)
	else:
		_show_page(_router.current())


# --- Aufbau -------------------------------------------------------------------

func _build() -> void:
	var bg := PanelContainer.new()
	bg.theme_type_variation = &"Background"
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var layout := UiBuild.vbox(0)
	bg.add_child(layout)

	# Oberleiste
	var top := PanelContainer.new()
	top.theme_type_variation = &"TopBar"
	layout.add_child(top)
	var top_row := UiBuild.hbox(10)
	top.add_child(top_row)
	_back_button = _bar_button("←", "Zurück (Alt+←, Maustaste 4)", _router.back)
	_forward_button = _bar_button("→", "Vor (Alt+→, Maustaste 5)", _router.forward)
	top_row.add_child(_back_button)
	top_row.add_child(_forward_button)
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(6, 0)
	top_row.add_child(gap)
	_crest = TeamCrest.new()
	_crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(_crest)
	_team_label = UiBuild.label("", &"DateLabel")
	top_row.add_child(_team_label)
	var gap2 := Control.new()
	gap2.custom_minimum_size = Vector2(18, 0)
	top_row.add_child(gap2)
	for area: Dictionary in AREAS:
		var tab := UiBuild.button(area["title"], &"AreaTab")
		tab.toggle_mode = true
		tab.button_group = _area_group
		tab.focus_mode = Control.FOCUS_NONE
		var first_page: String = "%s/%s" % [area["id"], area["pages"][0][0]]
		tab.pressed.connect(_router.go.bind(first_page))
		_area_buttons[area["id"]] = tab
		top_row.add_child(tab)
	top_row.add_child(UiBuild.spacer())
	var date_box := UiBuild.vbox(0)
	date_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_date_label = UiBuild.label("", &"DateLabel")
	_date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_phase_label = UiBuild.label("", &"SmallMutedLabel")
	_phase_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	date_box.add_child(_date_label)
	date_box.add_child(_phase_label)
	top_row.add_child(date_box)
	var weiter_box := UiBuild.hbox(2)
	top_row.add_child(weiter_box)
	_weiter_button = UiBuild.button("Weiter", &"WeiterButton", _on_weiter.bind("week"))
	_weiter_button.focus_mode = Control.FOCUS_NONE
	_weiter_button.tooltip_text = "Eine Woche weiterspielen (Leertaste)"
	weiter_box.add_child(_weiter_button)
	_weiter_menu = MenuButton.new()
	_weiter_menu.text = "▾"
	_weiter_menu.theme_type_variation = &"WeiterButton"
	_weiter_menu.focus_mode = Control.FOCUS_NONE
	_weiter_menu.tooltip_text = "Weiter bis …"
	_weiter_menu.get_popup().add_item("Eine Woche (Leertaste)", 0)
	_weiter_menu.get_popup().add_item("Bis Phasenende (hält bei Pflicht-Entscheidungen)", 1)
	_weiter_menu.get_popup().id_pressed.connect(func(id: int) -> void:
		_on_weiter("week" if id == 0 else "phase"))
	weiter_box.add_child(_weiter_menu)
	_game_menu = MenuButton.new()
	_game_menu.text = "Menü"
	_game_menu.flat = false
	_game_menu.focus_mode = Control.FOCUS_NONE
	_game_menu.get_popup().add_item("Speichern …", 0)
	_game_menu.get_popup().add_item("Einstellungen", 3)
	_game_menu.get_popup().add_separator()
	_game_menu.get_popup().add_item("Hauptmenü", 1)
	_game_menu.get_popup().add_item("Beenden", 2)
	_game_menu.get_popup().id_pressed.connect(_on_game_menu)
	top_row.add_child(_game_menu)

	# Unterleiste
	var sub := PanelContainer.new()
	sub.theme_type_variation = &"SubBar"
	layout.add_child(sub)
	_sub_row = UiBuild.hbox(4)
	sub.add_child(_sub_row)

	# Inhalt
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)
	_page_host = MarginContainer.new()
	_page_host.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for side: String in ["left", "right"]:
		_page_host.add_theme_constant_override("margin_" + side, 40)
	for side: String in ["top", "bottom"]:
		_page_host.add_theme_constant_override("margin_" + side, 28)
	scroll.add_child(_page_host)

	# Meldungen unten rechts
	_message_bar = PanelContainer.new()
	_message_bar.theme_type_variation = &"MessageBar"
	_message_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_message_bar.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_message_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_message_bar.offset_right = -24
	_message_bar.offset_bottom = -20
	_message_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_message_bar.visible = false
	_message_label = UiBuild.label("")
	_message_bar.add_child(_message_label)
	add_child(_message_bar)

	# Dialoge
	_save_dialog = ConfirmationDialog.new()
	_save_dialog.title = "Speichern"
	_save_dialog.ok_button_text = "Speichern"
	_save_dialog.cancel_button_text = "Abbrechen"
	var save_box := UiBuild.vbox(8)
	save_box.add_child(UiBuild.label("Name des Spielstands"))
	_save_edit = LineEdit.new()
	_save_edit.custom_minimum_size = Vector2(380, 0)
	save_box.add_child(_save_edit)
	_save_dialog.add_child(save_box)
	_save_dialog.register_text_enter(_save_edit)
	_save_dialog.confirmed.connect(_on_save_confirmed)
	add_child(_save_dialog)
	UiBuild.shade_modal(_save_dialog)
	_confirm = ConfirmationDialog.new()
	_confirm.ok_button_text = "Ja"
	_confirm.cancel_button_text = "Abbrechen"
	_confirm.confirmed.connect(_on_confirmed)
	add_child(_confirm)
	UiBuild.shade_modal(_confirm)
	_leave = LeavePrompt.new()
	add_child(_leave)
	UiBuild.shade_modal(_leave)


func _bar_button(text: String, tip: String, action: Callable) -> Button:
	var b := UiBuild.button(text, &"AreaTab", action)
	b.tooltip_text = tip
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(40, 0)
	return b


## Weiter: wartet eine eigene Serie, führt der Knopf erst zum Vor-Spiel-Bildschirm und
## spielt sie von dort.
func _on_weiter(target: String) -> void:
	if App.state().match_waiting() and _router.current() != PREMATCH_ROUTE:
		_router.go(PREMATCH_ROUTE)
		return
	App.state().advance(target)


## Beschriftung des Weiter-Knopfs: „Weiter“, „Zum Spiel“ (eigene Serie wartet) oder
## „Spielen“ (auf dem Vor-Spiel-Bildschirm).
func _refresh_weiter() -> void:
	var waiting: bool = App.state().match_waiting()
	var here: bool = _router.current() == PREMATCH_ROUTE
	_weiter_button.text = "Weiter" if not waiting else ("Spielen" if here else "Zum Spiel")
	_weiter_button.tooltip_text = "Eine Woche weiterspielen (Leertaste)" if not waiting \
			else ("Diese Serie spielen (Leertaste)" if here else "Dein Team spielt als Nächstes (Leertaste)")


# --- Navigation -----------------------------------------------------------------

func _on_route_changed(route: String) -> void:
	_show_page(route)


## Link geklickt (App.open): Seite öffnen und in den Verlauf aufnehmen.
func _on_open_requested(route: String) -> void:
	if is_visible_in_tree():
		_router.go(route)


func _show_page(route: String) -> void:
	var area_id: String = _router.area()
	for id: String in _area_buttons:
		_area_buttons[id].set_pressed_no_signal(id == area_id)
	_build_sub_tabs(area_id, route)
	_refresh_inbox_badge()
	_refresh_weiter()
	_back_button.disabled = not _router.can_back()
	_forward_button.disabled = not _router.can_forward()
	UiBuild.clear(_page_host)
	if App.state().is_busy() or not App.state().has_world():
		return
	_page_host.add_child(_build_page(route))
	# Neue Seite beginnt oben
	var scroll: ScrollContainer = _page_host.get_parent() as ScrollContainer
	if scroll != null:
		scroll.scroll_vertical = 0


func _build_sub_tabs(area_id: String, route: String) -> void:
	UiBuild.clear(_sub_row)
	var area: Dictionary = _area(area_id)
	if area.is_empty():
		return
	var group := ButtonGroup.new()
	for entry: Array in area["pages"]:
		var target: String = "%s/%s" % [area_id, entry[0]]
		var tab := UiBuild.button(_sub_title(target, entry[1]), &"SubTab")
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_NONE
		tab.set_pressed_no_signal(route == target or route.begins_with(target + "/")
				or (target == "wettbewerbe/uebersicht" and route.begins_with("wettbewerbe/liga/")))
		tab.pressed.connect(_router.go.bind(target))
		_sub_row.add_child(tab)
	for entry: Array in area["later"]:
		var tab := UiBuild.button(entry[1], &"SubTab")
		tab.disabled = true
		tab.focus_mode = Control.FOCUS_NONE
		tab.tooltip_text = "kommt später"
		tab.mouse_filter = Control.MOUSE_FILTER_PASS
		_sub_row.add_child(tab)


## Titel eines Unterreiters; Nachrichten mit der Zahl der ungelesenen.
func _sub_title(target: String, title: String) -> String:
	if target == "portal/nachrichten":
		var unread: int = App.state().unread_count()
		return "%s (%d)" % [title, unread] if unread > 0 else title
	return title


## Zahl der ungelesenen Nachrichten an Reiter und Unterreiter aktualisieren.
func _refresh_inbox_badge() -> void:
	var unread: int = App.state().unread_count()
	if _area_buttons.has("portal"):
		_area_buttons["portal"].text = "Portal ●" if unread > 0 else "Portal"
		_area_buttons["portal"].tooltip_text = "%d ungelesene Nachricht(en)" % unread if unread > 0 else ""
	for child: Node in _sub_row.get_children():
		var b: Button = child as Button
		if b != null and b.text.begins_with("Nachrichten"):
			b.text = _sub_title("portal/nachrichten", "Nachrichten")


func _area(area_id: String) -> Dictionary:
	for area: Dictionary in AREAS:
		if area["id"] == area_id:
			return area
	return {}


func _page_title(route: String) -> String:
	var area: Dictionary = _area(route.get_slice("/", 0))
	if area.is_empty():
		return route
	for entry: Array in area["pages"]:
		if entry[0] == route.get_slice("/", 1):
			return "%s › %s" % [area["title"], entry[1]]
	return area["title"]


# --- Seiten ----------------------------------------------------------------------

## Baut die Seite zu einer Adresse. Spielerakte und Teamseite (UI2) sowie Kader,
## Vereinslose, Tabellen und Turniere sind befüllt; die übrigen Seiten sind Platzhalter.
func _build_page(route: String) -> Control:
	var world: World = App.state().world
	if route.begins_with("spieler/"):
		var player_page := PlayerPage.new()
		player_page.open(world, route.substr("spieler/".length()))
		return player_page
	if route.begins_with("team/"):
		var team_page := TeamPage.new()
		team_page.open(world, route.substr("team/".length()))
		return team_page
	if route.begins_with("match/"):
		return _match_page(world, int(route.get_slice("/", 1)), int(route.get_slice("/", 2)))
	if route == "welt/lexikon" or route.begins_with("welt/lexikon/"):
		var lexikon := LexikonPage.new()
		lexikon.open(route.substr("welt/lexikon/".length()) if route.begins_with("welt/lexikon/") else "")
		return lexikon
	if route == SETTINGS_ROUTE:
		return _settings_page(world)
	if route == PREMATCH_ROUTE:
		var prematch := PrematchPage.new()
		prematch.open(world)
		return prematch
	if route == "portal/nachrichten" or route.begins_with("portal/nachrichten/"):
		var inbox := InboxPage.new()
		inbox.open(world, route.get_slice("/", 2) if route.count("/") >= 2 else "")
		return inbox
	if route.begins_with("wettbewerbe/liga/"):
		var league_page := LeaguePage.new()
		league_page.open(world, route.get_slice("/", 2), route.get_slice("/", 3), int(route.get_slice("/", 4)))
		return league_page
	var page := UiBuild.vbox(18)
	page.add_child(UiBuild.label(_page_title(route), &"PageTitleLabel"))
	if route == "kader/kader":
		ListPages.squad(page, world)
		return page
	if route == "markt/vereinslose" or route.begins_with("markt/vereinslose/"):
		ListPages.free_agents(page, world, route.get_slice("/", 2) if route.count("/") >= 2 else "")
		return page
	if route == "wettbewerbe/uebersicht":
		CompetitionPages.overview(page, world)
		return page
	if route == "wettbewerbe/international" or route.begins_with("wettbewerbe/international/"):
		CompetitionPages.tournament(page, world, route.get_slice("/", 2) if route.count("/") >= 2 else "")
		return page
	var simple: Dictionary = {
		"kader/aufstellung": SquadPages.lineup, "kader/training": TrainingPages.training,
		"kader/taktik": TrainingPages.tactics, "portal/kalender": SquadPages.calendar,
		"markt/vertraege": MarketPages.contracts, "markt/transfers": MarketPages.transfers,
		"verein/finanzen": ClubPages.finances, "verein/vorstand": ClubPages.board, "verein/coach": ClubPages.coach,
		"welt/historie": WorldPages.history, "welt/statistiken": WorldPages.all_time,
		"welt/hall_of_fame": WorldPages.hall_of_fame,
	}
	if simple.has(route):
		(simple[route] as Callable).call(page, world)
		return page
	if route == "portal/uebersicht":
		page.add_child(_overview_tiles())
		page.add_child(_gm_tiles(world))
		page.add_child(WorldPages.news_tile(world, world.user_team))
		return page
	var note: String = PAGE_NOTES.get(route, "")
	var placeholder := UiBuild.vbox(6)
	placeholder.add_child(UiBuild.label("Platzhalter", &"SectionLabel"))
	placeholder.add_child(UiBuild.label("Diese Seite wird in einem späteren Schritt befüllt (UI2–UI4).", &"MutedLabel", true))
	if not note.is_empty():
		placeholder.add_child(UiBuild.label("Geplant: " + note, &"MutedLabel", true))
	page.add_child(UiBuild.panel(&"Tile", placeholder))
	return page


## Spiel-Einstellungen des laufenden Spiels: „laufend“ änderbar (sofort wirksam, über
## GameState.set_game_setting), „nur Start“ als Wert, „kommt später“ ausgegraut.
func _settings_page(world: World) -> Control:
	var page := UiBuild.vbox(16)
	page.add_child(UiBuild.label("Spiel-Einstellungen", &"PageTitleLabel"))
	page.add_child(UiBuild.label("Änderungen gelten sofort und kommen mit dem nächsten Speichern in den Spielstand. "
			+ "„Nur beim Start“ steht hier nur zur Ansicht; ausgegraut ist, was erst später kommt. "
			+ "Oberfläche (Skalierung, Tooltips): Hauptmenü › Einstellungen.", &"MutedLabel", true))
	var form := SettingsForm.new()
	form.setup("laufend", world.settings, world.gm_settings, world.world_seed)
	form.changed.connect(func(def: Dictionary, value: Variant) -> void: App.state().set_game_setting(def, value))
	page.add_child(UiBuild.panel(&"Tile", form))
	return page


## Match-Seite einer gespielten Serie (Adresse match/<nr>/<spiel>, Plan UI2c).
func _match_page(world: World, id: int, game_index: int) -> Control:
	var ref: Dictionary = App.state().match_ref(id)
	if ref.is_empty() or (ref["series"] as Season.Series).games.is_empty():
		var box := UiBuild.vbox(8)
		box.add_child(UiBuild.label("Match", &"PageTitleLabel"))
		box.add_child(UiBuild.label("Dieses Match ist nicht mehr gespeichert (nach Laden oder neuem Spiel). "
				+ "Öffne es neu über die Spielerakte oder die Liga-Seite.", &"MutedLabel", true))
		return box
	var page := MatchPage.new()
	page.open(world, ref["series"], str(ref["label"]), game_index)
	return page


## Übersicht: ein paar Kacheln mit dem, was es schon gibt (nur lesen).
func _overview_tiles() -> Control:
	var state := App.state()
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	row.add_theme_constant_override("v_separation", 14)
	var team: Team = state.user_team_obj()
	if team == null:
		row.add_child(_tile("Dein Team", ["Kein Team gewählt."]))
		return row
	var team_box := UiBuild.hbox(14)
	var crest := TeamCrest.new()
	crest.setup(team.short, team.name, 64)
	team_box.add_child(crest)
	var team_text := UiBuild.vbox(2)
	var team_link: GameLink = GameLink.team(team)
	team_link.add_theme_font_size_override("font_size", 17)
	team_text.add_child(team_link)
	team_text.add_child(UiBuild.label("%s · Teamsprache %s" % [team.league, UiBuild.language_name(team.language)], &"MutedLabel"))
	team_box.add_child(team_text)
	var team_tile := UiBuild.vbox(8)
	team_tile.add_child(UiBuild.label("Dein Team", &"SectionLabel"))
	team_tile.add_child(team_box)
	var tile := UiBuild.panel(&"Tile", team_tile)
	tile.custom_minimum_size = Vector2(380, 0)
	row.add_child(tile)
	var date: Dictionary = state.date_info()
	row.add_child(_tile("Kalender", [date["title"], date["phase"]]))
	row.add_child(_tile("Team", ["Team-OVR %.1f" % team.overall(), "Chemistry %.0f" % team.chemistry,
			"Moral %+.2f" % team.morale, "Kader %d Spieler" % team.players.size()]))
	if team.coach != null:
		row.add_child(_tile("Coach", [team.coach.name, "DRA %d · DEV %d · MOT %d" % [team.coach.drafting,
				team.coach.development, team.coach.motivation], "TAC %d · MAN %d" % [team.coach.tactics,
				team.coach.management]]))
	var starters := UiBuild.vbox(4)
	starters.add_child(UiBuild.label("Starter", &"SectionLabel"))
	for p: Player in team.starters():
		var line := UiBuild.hbox(8)
		var role := UiBuild.label(WorldQuery.ROLE_NAMES.get(p.role, p.role), &"MutedLabel")
		role.custom_minimum_size.x = 70
		line.add_child(role)
		line.add_child(GameLink.player(p, team))
		line.add_child(UiBuild.spacer())
		line.add_child(UiBuild.label("%.1f" % p.overall()))
		starters.add_child(line)
	var starter_tile := UiBuild.panel(&"Tile", starters)
	starter_tile.custom_minimum_size = Vector2(300, 0)
	row.add_child(starter_tile)
	return row


## Übersicht, zweite Reihe (GM1): Saisonziele des Vorstands und Posteingang.
func _gm_tiles(world: World) -> Control:
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", 14)
	row.add_theme_constant_override("v_separation", 14)
	if world.user_team.is_empty():
		return row
	var goals_tile := ClubPages.goals_box(world, 520)
	row.add_child(UiBuild.panel(&"Tile", goals_tile))
	var inbox := UiBuild.vbox(6)
	var unread: int = App.state().unread_count()
	var head := UiBuild.hbox(8)
	head.add_child(UiBuild.label("Posteingang", &"SectionLabel"))
	head.add_child(UiBuild.spacer())
	head.add_child(GameLink.page("alle öffnen", "portal/nachrichten"))
	inbox.add_child(head)
	var open_count: int = world.open_mandatory().size()
	inbox.add_child(UiBuild.label("%d ungelesen · %d offene Pflicht-Entscheidung(en)" % [unread, open_count],
			&"MutedLabel"))
	var shown: int = 0
	for i: int in range(world.inbox.size() - 1, -1, -1):
		if shown >= 4:
			break
		var msg: Dictionary = world.inbox[i]
		var line := UiBuild.hbox(8)
		var dot := UiBuild.label("●" if not bool(msg.get("gelesen", false)) else "○")
		dot.add_theme_color_override("font_color", UiPalette.ACCENT if not bool(msg.get("gelesen", false)) else UiPalette.TEXT_MUTED)
		line.add_child(dot)
		line.add_child(GameLink.page(str(msg.get("titel", "")), "portal/nachrichten"))
		inbox.add_child(line)
		shown += 1
	var tile := UiBuild.panel(&"Tile", inbox)
	tile.custom_minimum_size = Vector2(380, 0)
	row.add_child(tile)
	return row


func _tile(title: String, lines: Array) -> PanelContainer:
	var box := UiBuild.vbox(6)
	box.add_child(UiBuild.label(title, &"SectionLabel"))
	for line: Variant in lines:
		box.add_child(UiBuild.label(str(line)))
	var tile := UiBuild.panel(&"Tile", box)
	tile.custom_minimum_size = Vector2(260, 0)
	return tile


# --- Zustand ----------------------------------------------------------------------

func _refresh_team() -> void:
	var state := App.state()
	var short: String = state.user_team()
	var team: Team = state.user_team_obj()
	_crest.visible = not short.is_empty()
	if team != null:
		_crest.setup(team.short, team.name, 34)
	_team_label.text = short if not short.is_empty() else "kein Team"


func _refresh_date() -> void:
	var date: Dictionary = App.state().date_info()
	_date_label.text = date["title"]
	_phase_label.text = date["phase"]


func _on_world_changed() -> void:
	if not is_visible_in_tree():
		return
	_refresh_date()
	_refresh_team()
	# Die Woche ist zu Ende gespielt: zurück vom Vor-Spiel-Bildschirm zur Übersicht
	if _router.current() == PREMATCH_ROUTE and App.state().world != null and App.state().world.open_week.is_empty():
		_router.go(START_ROUTE)
		return
	_show_page(_router.current())


func _on_busy_changed(busy: bool) -> void:
	for b: BaseButton in [_weiter_button, _weiter_menu, _game_menu]:
		b.disabled = busy
	if busy:
		UiBuild.clear(_page_host)
	elif is_visible_in_tree():
		_show_page(_router.current())


# --- Menü, Speichern -----------------------------------------------------------------

func _on_game_menu(id: int) -> void:
	if App.state().is_busy():
		return
	match id:
		0:
			var state := App.state()
			var suggestion: String = state.save_name
			if suggestion.is_empty():
				suggestion = LeavePrompt.suggested_name()
			_save_edit.text = suggestion
			_save_dialog.popup_centered()
			_save_edit.grab_focus()
			_save_edit.select_all()
		1:
			main_menu_requested.emit()
		3:
			_router.go(SETTINGS_ROUTE)
		2:
			_leave.ask("Beenden", func() -> void: get_tree().quit())


func _on_save_confirmed() -> void:
	var save_name: String = _save_edit.text.strip_edges()
	if save_name.is_empty():
		return
	var id: String = WorldSave.id_from_name(save_name)
	if id == WorldSave.AUTOSAVE_ID:
		_show_message("Der Name ist für den Autosave reserviert. Bitte einen anderen wählen.", true)
		return
	if FileAccess.file_exists(WorldSave.data_path(id)) and save_name != App.state().save_name:
		_ask("Es gibt schon einen Spielstand „%s“. Überschreiben?" % save_name,
				App.state().save_game.bind(save_name, Callable()))
	else:
		App.state().save_game(save_name)


func _ask(question: String, action: Callable) -> void:
	_pending_action = action
	_confirm.dialog_text = question
	_confirm.popup_centered()


func _on_confirmed() -> void:
	var action: Callable = _pending_action
	_pending_action = Callable()
	if action.is_valid() and not App.state().is_busy():
		action.call()


func _show_message(text: String, is_error: bool) -> void:
	if not is_visible_in_tree():
		return
	_message_label.text = text
	_message_label.add_theme_color_override("font_color", UiPalette.BAD if is_error else UiPalette.TEXT)
	_message_bar.visible = true
	_message_timer = MESSAGE_SECONDS
	set_process(true)


func _process(delta: float) -> void:
	_message_timer -= delta
	if _message_timer <= 0.0:
		_message_bar.visible = false
		set_process(false)


# --- Tasten ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or App.state().is_busy():
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed:
		if mb.button_index == MOUSE_BUTTON_XBUTTON1:
			_router.back()
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_XBUTTON2:
			_router.forward()
			get_viewport().set_input_as_handled()
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo:
		if key.alt_pressed and key.keycode == KEY_LEFT:
			_router.back()
			get_viewport().set_input_as_handled()
		elif key.alt_pressed and key.keycode == KEY_RIGHT:
			_router.forward()
			get_viewport().set_input_as_handled()


## Leertaste erst hier (nach der Oberfläche): In Textfeldern bleibt sie ein Leerzeichen.
func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or App.state().is_busy():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.keycode == KEY_SPACE:
		if _save_dialog.visible or _confirm.visible:
			return
		_on_weiter("week")
		get_viewport().set_input_as_handled()
