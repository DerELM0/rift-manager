class_name App
extends RefCounted
## Zugriff auf den Autoload GameState für die Oberfläche: App.state().world usw.
##
## Warum nicht direkt „GameState“: Der Name existiert im Code erst, wenn der Autoload im
## Editor registriert ist. App.state() funktioniert vorher und nachher: Ist der
## Autoload registriert, liefert es /root/GameState. Sonst legt die Hauptszene beim
## Start mit App.ensure() einen eigenen GameState-Knoten an.

const GAME_STATE_SCRIPT = preload("res://autoload/game_state.gd")
const NODE_NAME: String = "GameState"

static var _fallback: Node = null


## Der GameState-Knoten (Autoload oder Ersatz aus ensure()).
static func state() -> GAME_STATE_SCRIPT:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var node: Node = tree.root.get_node_or_null(NODE_NAME)
	if node == null and is_instance_valid(_fallback):
		node = _fallback
	return node as GAME_STATE_SCRIPT


## Einmal aus der Hauptszene (_ready) aufrufen: Fehlt der Autoload, wird GameState als
## Kind der Hauptszene angelegt. Gibt true zurück, wenn der Autoload registriert ist.
static func ensure(host: Node) -> bool:
	if host.get_tree().root.get_node_or_null(NODE_NAME) != null:
		return true
	if not is_instance_valid(_fallback):
		_fallback = GAME_STATE_SCRIPT.new()
		_fallback.name = NODE_NAME
		host.add_child(_fallback)
		push_warning("GameState ist noch nicht als Autoload registriert (res://autoload/game_state.gd, "
				+ "Name GameState). Die Hauptszene legt ihn vorerst selbst an.")
	return false
