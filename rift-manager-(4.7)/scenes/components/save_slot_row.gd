class_name SaveSlotRow
extends PanelContainer
## Eine Zeile in der Liste der Spielstände (Welt-Bildschirm): Name, Datum,
## Jahr/Woche/Phase, Größe und die Buttons Laden und Löschen.
## Layout in save_slot_row.tscn, Farben im Theme.

signal load_requested(id: String, save_name: String)
signal delete_requested(id: String, save_name: String)

@onready var _name_label: Label = %NameLabel
@onready var _info_label: Label = %InfoLabel
@onready var _load_button: Button = %LoadButton
@onready var _delete_button: Button = %DeleteButton

var _id: String = ""
var _name: String = ""


## index: Position in der Liste ab 0 (für Zebra-Streifen).
func setup(index: int, info: WorldSave.SaveInfo) -> void:
	_id = info.id
	_name = info.name
	theme_type_variation = &"TableRowOdd" if index % 2 == 1 else &"TableRow"
	_name_label.text = info.name
	var parts: PackedStringArray = []
	if not info.problem.is_empty():
		parts.append(info.problem)
	else:
		parts.append(info.saved_at)
		parts.append("Jahr %d · Woche %d · %s" % [info.year, info.week, info.phase])
		if not info.user_team.is_empty():
			parts.append("Team " + info.user_team)
	parts.append("%.0f KB" % (info.file_bytes / 1024.0))
	_info_label.text = "   ·   ".join(parts)


## Sperrt die Buttons, solange im Hintergrund ein Vorgang läuft.
func set_locked(locked: bool) -> void:
	_load_button.disabled = locked
	_delete_button.disabled = locked


func _on_load_button_pressed() -> void:
	load_requested.emit(_id, _name)


func _on_delete_button_pressed() -> void:
	delete_requested.emit(_id, _name)
