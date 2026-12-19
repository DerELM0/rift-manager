extends Control
## Hauptszene (ab UI1): zeigt das Hauptmenü, den Spielrahmen oder die Entwicklungs-
## Bildschirme (bisherige Bildschirme Match, Saison, Welt; nur Debug-Build).
##
## Den Spielzustand hält der Autoload GameState (res://autoload/game_state.gd). Ist er
## im Editor noch nicht registriert, legt App.ensure() ihn hier als Kind an.
## Die Debug-Szenen (scenes/screens/debug_database*.tscn) startet man weiter mit F6.

const DEV_SCENE_PATH: String = "res://scenes/dev/dev_screens.tscn"

var _menu: MainMenu = null
var _frame: GameFrame = null
var _dev: DevScreens = null
## Ob seit dem letzten Betreten des Rahmens eine andere Welt aktiv wurde (dann startet
## der Rahmen auf der Startseite mit leerem Verlauf).
var _new_world_pending: bool = true
## Speicher-Abfrage, wenn das Fenster geschlossen wird (GM1).
var _leave: LeavePrompt = null


func _ready() -> void:
	App.ensure(self)
	_menu = MainMenu.new()
	add_child(_menu)
	_menu.game_ready.connect(_on_game_ready)
	_menu.dev_requested.connect(_on_dev_requested)
	_frame = GameFrame.new()
	_frame.visible = false
	add_child(_frame)
	_frame.main_menu_requested.connect(_on_main_menu_requested)
	App.state().world_changed.connect(_on_world_changed)
	_leave = LeavePrompt.new()
	add_child(_leave)
	UiBuild.shade_modal(_leave)
	get_tree().set_auto_accept_quit(false)


## Fenster schließen: bei ungespeichertem Fortschritt erst fragen.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and _leave != null:
		if App.state().is_busy():
			get_tree().quit()  # GameState bricht den Vorgang ab und wartet auf sein Ende
			return
		_leave.ask("Beenden", func() -> void: get_tree().quit())


## Neue Welt oder geladene Welt mit Team: in den Spielrahmen.
func _on_game_ready() -> void:
	_menu.visible = false
	_frame.visible = true
	_frame.enter(_new_world_pending)
	_new_world_pending = false


func _on_world_changed() -> void:
	if not _frame.visible:
		_new_world_pending = true


func _on_main_menu_requested() -> void:
	_frame.visible = false
	_menu.visible = true
	_menu.refresh()


func _on_dev_requested() -> void:
	if _dev != null:
		return
	var scene: PackedScene = load(DEV_SCENE_PATH)
	_dev = scene.instantiate()
	_dev.exit_requested.connect(_on_dev_exit)
	_menu.visible = false
	add_child(_dev)


## Zurück aus der Entwicklung. Der Welt-Bildschirm dort hat die aktiven Einstellungen
## umgestellt; die des laufenden Spiels gelten wieder.
func _on_dev_exit() -> void:
	_dev.queue_free()
	_dev = null
	if App.state().has_world():
		GameSettings.set_current(App.state().world.settings)
	_menu.visible = true
	_menu.refresh()
