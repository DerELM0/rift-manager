class_name ButtonFx
extends Node
## Einheitliches Knopf-Gefühl für alle Knöpfe im Spiel (GDD 15, Bedienung):
## - Hover: Der Knopf leuchtet kurz auf (Helligkeit per Tween, ca. 0,12 s).
## - Klick: Der Knopf wird kurz eingedrückt (Skalierung 0,96, ca. 0,08 s) und federt zurück.
## - Gesperrte Knöpfe reagieren nicht.
##
## Hängt einmal im Baum (GameState legt ihn an) und meldet sich bei jedem neuen Knopf an
## (SceneTree.node_added). Knöpfe brauchen dafür nichts Eigenes. Abschalten für einen
## einzelnen Knopf: knopf.set_meta("no_fx", true) vor dem Einhängen.

const HOVER_TIME: float = 0.12
const PRESS_TIME: float = 0.08
const RELEASE_TIME: float = 0.14
## Wie stark der Knopf beim Hover aufleuchtet (Faktor auf die Farben).
const GLOW: Color = Color(1.18, 1.18, 1.22, 1.0)
const PRESSED_SCALE: Vector2 = Vector2(0.96, 0.96)


func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	_attach_all(get_tree().root)


func _attach_all(node: Node) -> void:
	_on_node_added(node)
	for child: Node in node.get_children():
		_attach_all(child)


func _on_node_added(node: Node) -> void:
	if not node is BaseButton or node.has_meta("no_fx") or node.has_meta("_fx"):
		return
	var button: BaseButton = node
	button.set_meta("_fx", true)
	button.mouse_entered.connect(_on_hover.bind(button, true))
	button.mouse_exited.connect(_on_hover.bind(button, false))
	button.button_down.connect(_on_press.bind(button, true))
	button.button_up.connect(_on_press.bind(button, false))


func _on_hover(button: BaseButton, inside: bool) -> void:
	if not is_instance_valid(button):
		return
	var target: Color = GLOW if inside and not button.disabled else Color.WHITE
	_tween(button, "hover").tween_property(button, "modulate", target, HOVER_TIME)


func _on_press(button: BaseButton, down: bool) -> void:
	if not is_instance_valid(button) or button.disabled:
		return
	button.pivot_offset = button.size / 2.0
	var tween: Tween = _tween(button, "press")
	if down:
		tween.tween_property(button, "scale", PRESSED_SCALE, PRESS_TIME) \
				.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	else:
		tween.tween_property(button, "scale", Vector2.ONE, RELEASE_TIME) \
				.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Je Knopf und Art höchstens ein laufender Tween (ein neuer ersetzt den alten).
func _tween(button: BaseButton, kind: String) -> Tween:
	var key: String = "_fx_tween_" + kind
	if button.has_meta(key):
		var old: Variant = button.get_meta(key)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var tween: Tween = button.create_tween()
	button.set_meta(key, tween)
	return tween
