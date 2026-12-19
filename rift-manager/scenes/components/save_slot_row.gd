class_name SaveSlotRow
extends PanelContainer
## Eine Zeile in der Liste der Spielstände (Welt-Bildschirm): Name, Datum,
## Jahr/Woche/Phase, GM-Name, Team, Größe (Markierung bei sichtbaren verdeckten Werten) und die Buttons Laden und Löschen.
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
	# GM1: Spiele mit „Verdeckte Werte genau anzeigen“ sind sichtbar markiert.
	if info.hidden_values:
		_name_label.text += "   ◉ verdeckte Werte sichtbar"
		_name_label.tooltip_text = ("In diesem Spiel stehen Potential, Professionalität und Charisma als genaue Zahl da "
				+ "(Einstellung „Verdeckte Werte genau anzeigen“, nur beim Start wählbar).")
		_name_label.mouse_filter = Control.MOUSE_FILTER_STOP
	var parts: PackedStringArray = []
	if not info.problem.is_empty():
		parts.append(info.problem)
	else:
		parts.append(info.saved_at)
		parts.append("Jahr %d · Woche %d · %s" % [info.year, info.week, info.phase])
		if not info.gm_name.is_empty():
			parts.append("GM " + info.gm_name)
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
