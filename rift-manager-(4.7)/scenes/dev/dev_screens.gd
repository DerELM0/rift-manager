class_name DevScreens
extends PanelContainer
## Entwicklung: die bisherigen Bildschirme Match, Saison und Welt (bis UI1 die Hauptszene).
## Erreichbar im Hauptmenü unter „Entwicklung“ (nur im Debug-Build). Der Welt-Bildschirm
## hat hier seine eigene Welt, unabhängig vom Spiel im GameState.
##
## Navigationsleiste oben, darunter der gewählte Bildschirm.
## Die Bildschirme sind im Editor unter ScreenArea eingehängt und bleiben die
## ganze Zeit bestehen; umgeschaltet wird nur die Sichtbarkeit. So bleibt z. B.
## eine laufende Saison erhalten, wenn man kurz zum Match wechselt.
##
## Neuer Bildschirm: Szene unter ScreenArea einhängen (Layout auf "Full Rect"),
## Button in NavRow mit derselben ButtonGroup anlegen und hier in _screens()
## und einer _on_..._pressed-Funktion ergänzen.

@onready var _match_screen: MatchScreen = %MatchScreen
@onready var _season_screen: SeasonScreen = %SeasonScreen
@onready var _world_screen: WorldScreen = %WorldScreen
@onready var _match_nav_button: Button = %MatchNavButton
@onready var _season_nav_button: Button = %SeasonNavButton
@onready var _world_nav_button: Button = %WorldNavButton

## Von welchem Bildschirm aus der Match-Bildschirm eine Serie zeigt („Zurück“).
var _match_origin: Control = null

## „Hauptmenü“ gedrückt. main.gd schließt diese Szene daraufhin.
signal exit_requested


func _ready() -> void:
	_show_screen(_match_screen, _match_nav_button)
	# Knopf zurück ins Hauptmenü, rechts in der Navigationsleiste
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_match_nav_button.get_parent().add_child(spacer)
	var back := Button.new()
	back.text = "Hauptmenü"
	back.pressed.connect(func() -> void: exit_requested.emit())
	_match_nav_button.get_parent().add_child(back)
	_world_screen.busy_changed.connect(func(busy: bool) -> void: back.disabled = busy)


func _screens() -> Array[Control]:
	return [_match_screen, _season_screen, _world_screen]


func _on_match_nav_button_pressed() -> void:
	_show_screen(_match_screen, _match_nav_button)


func _on_season_nav_button_pressed() -> void:
	_show_screen(_season_screen, _season_nav_button)


func _on_world_nav_button_pressed() -> void:
	_show_screen(_world_screen, _world_nav_button)


## Klick auf eine Liga im Welt-Bildschirm: ihre Saison im Saison-Bildschirm zeigen.
func _on_world_screen_league_opened(season: Season, label: String, format: Dictionary) -> void:
	if not _screens_ready():
		return
	_season_screen.show_world_season(season, label, format)
	_show_screen(_season_screen, _season_nav_button)


## Der Welt-Bildschirm rechnet im Hintergrund: Navigation sperren, damit kein
## anderer Bildschirm (z. B. eine Welt-Saison im Saison-Bildschirm) gleichzeitig
## auf die Welt zugreift. Man bleibt solange im Welt-Bildschirm.
func _on_world_screen_busy_changed(busy: bool) -> void:
	if not _screens_ready():
		return
	for button: Button in [_match_nav_button, _season_nav_button, _world_nav_button]:
		button.disabled = busy


func _on_world_screen_world_changed() -> void:
	if not _screens_ready():
		return
	_season_screen.forget_world_season()


## Klick auf ein Saisonergebnis: zum Match-Bildschirm wechseln und die Serie zeigen.
## Die Saison bleibt dabei unverändert im (unsichtbaren) Saison-Bildschirm.
func _on_season_screen_series_opened(series: SeriesResult, team_a: Team, team_b: Team, label: String,
		ovr_a: float, ovr_b: float) -> void:
	if not _screens_ready():
		return
	_match_origin = _season_screen
	_match_screen.show_series(series, team_a, team_b, label, ovr_a, ovr_b)
	_show_screen(_match_screen, _match_nav_button)


## Klick auf eine Turnier-Serie im Welt-Bildschirm: zum Match-Bildschirm, „Zurück“
## führt wieder zur Welt.
func _on_world_screen_series_opened(series: SeriesResult, team_a: Team, team_b: Team, label: String,
		ovr_a: float, ovr_b: float) -> void:
	if not _screens_ready():
		return
	_match_origin = _world_screen
	_match_screen.show_series(series, team_a, team_b, label, ovr_a, ovr_b, "Zurück zur Welt")
	_show_screen(_match_screen, _match_nav_button)


func _on_match_screen_back_to_season_requested() -> void:
	if _match_origin == _world_screen:
		_show_screen(_world_screen, _world_nav_button)
	else:
		_show_screen(_season_screen, _season_nav_button)


## true, sobald main.gd seine Referenzen hat. Signale der Bildschirme können
## schon vorher kommen (Kinder sind vor dem Eltern-Node ready); dann wird nichts getan.
func _screens_ready() -> bool:
	return _match_screen != null and _season_screen != null and _world_screen != null


## Zeigt einen Bildschirm und markiert genau seinen Navigations-Button.
## Alle Buttons werden ausdrücklich gesetzt: set_pressed_no_signal() umgeht die
## ButtonGroup, sonst blieben beim Wechsel per Code zwei Buttons markiert.
func _show_screen(screen: Control, nav_button: Button) -> void:
	if not _screens_ready():
		return
	for s: Control in _screens():
		s.visible = s == screen
	for button: Button in [_match_nav_button, _season_nav_button, _world_nav_button]:
		button.set_pressed_no_signal(button == nav_button)
