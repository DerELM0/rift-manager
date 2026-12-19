class_name LeavePrompt
extends ConfirmationDialog
## Speicher-Abfrage beim Verlassen (GM1): Hat sich das laufende Spiel seit dem letzten
## Speichern, Laden oder Autosave verändert (GameState.unsaved), fragt der Dialog
## „Speichern“, „Nicht speichern“ oder „Abbrechen“. Sonst läuft die Aktion sofort.
## Gespeichert wird unter dem Namen des Spielstands, ohne Namen unter einem Vorschlag
## (Team · Jahr · Woche).
##
##   var prompt := LeavePrompt.new(); add_child(prompt)
##   prompt.ask("Beenden", func() -> void: get_tree().quit())

var _action: Callable = Callable()


func _init() -> void:
	title = "Ungespeicherter Fortschritt"
	ok_button_text = "Speichern"
	cancel_button_text = "Abbrechen"
	add_button("Nicht speichern", true, "discard")
	confirmed.connect(_on_save)
	custom_action.connect(_on_custom)


## what: was passiert, z. B. „Beenden“ oder „Neues Spiel starten“ (für den Text).
func ask(what: String, action: Callable) -> void:
	var state := App.state()
	if state.is_busy():
		return
	if not state.has_world() or not state.unsaved:
		action.call()
		return
	_action = action
	var target: String = state.save_name if not state.save_name.is_empty() else suggested_name()
	dialog_text = ("Seit dem letzten Speichern hat sich das Spiel verändert.\n%s: vorher speichern?\n"
			+ "Speichern unter „%s“.") % [what, target]
	popup_centered()


## Name für einen neuen Spielstand: „GM-Name · Team · Jahr · Woche“.
static func suggested_name() -> String:
	var state := App.state()
	if not state.has_world():
		return ""
	var parts: PackedStringArray = []
	if not state.world.gm_name.is_empty():
		parts.append(state.world.gm_name)
	parts.append(state.user_team() if not state.user_team().is_empty() else "Welt")
	parts.append(str(state.world.year))
	parts.append("Woche %d" % (state.world.week + 1))
	return " · ".join(parts)


func _on_save() -> void:
	var state := App.state()
	var target: String = state.save_name if not state.save_name.is_empty() else suggested_name()
	var action: Callable = _action
	_action = Callable()
	state.save_game(target, func(ok: bool) -> void:
		if ok and action.is_valid():
			action.call())


func _on_custom(id: StringName) -> void:
	if id != &"discard":
		return
	hide()
	var action: Callable = _action
	_action = Callable()
	if action.is_valid():
		action.call()
