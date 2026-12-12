class_name ProgressOverlay
extends PanelContainer
## Overlay für lange Vorgänge: dunkelt den Bereich darunter ab, fängt alle Klicks
## ab und zeigt Titel, Fortschrittsbalken, Text und optional „Abbrechen“.
## Wiederverwendbar: als Kind über den Bereich legen (Layout „Full Rect“), dann
##   overlay.open("Spiele bis Jahresende …", true)
##   overlay.set_progress(0.4, "Woche 18 von 43 · Split 2")   # negativ = unbestimmt
##   overlay.close()
## Mit BackgroundJob zusammen: job.poll() liefert progress und text.
##
## Look im Theme (themes/rift_dark.tres): OverlayDim (Abdunkelung), OverlayPanel
## (Karte in der Mitte), OverlayTitleLabel, OverlayProgressBar. Layout in
## progress_overlay.tscn.

## „Abbrechen“ gedrückt. Der Button wird danach gesperrt, bis open() erneut kommt.
signal cancel_requested

## Kurze Vorgänge sollen nicht aufblitzen: Das Overlay wird erst nach dieser Zeit
## sichtbar. Klicks fängt es ab open() trotzdem sofort ab.
@export var show_delay: float = 0.15

@onready var _title_label: Label = %TitleLabel
@onready var _progress_bar: ProgressBar = %ProgressBar
@onready var _detail_label: Label = %DetailLabel
@onready var _cancel_button: Button = %CancelButton

var _open: bool = false
var _elapsed: float = 0.0


func _ready() -> void:
	visible = false
	set_process(false)


## Zeigt das Overlay. cancellable: „Abbrechen“ anbieten.
func open(title: String, cancellable: bool) -> void:
	_title_label.text = title
	_detail_label.text = ""
	_cancel_button.visible = cancellable
	_cancel_button.disabled = false
	_cancel_button.text = "Abbrechen"
	set_progress(-1.0, "")
	_open = true
	_elapsed = 0.0
	# Sofort Klicks abfangen, aber erst nach show_delay sichtbar abdunkeln.
	visible = true
	modulate.a = 0.0 if show_delay > 0.0 else 1.0
	set_process(true)
	if cancellable:
		_cancel_button.grab_focus()
	else:
		get_viewport().gui_release_focus()


## progress 0 bis 1; negativ = unbestimmter Balken (z. B. beim Speichern).
func set_progress(progress: float, text: String) -> void:
	_progress_bar.indeterminate = progress < 0.0
	if progress >= 0.0:
		_progress_bar.value = clampf(progress, 0.0, 1.0) * 100.0
	_detail_label.text = text


func close() -> void:
	_open = false
	visible = false
	set_process(false)


func is_open() -> bool:
	return _open


func _process(delta: float) -> void:
	if modulate.a < 1.0:
		_elapsed += delta
		if _elapsed >= show_delay:
			modulate.a = 1.0


func _on_cancel_button_pressed() -> void:
	_cancel_button.disabled = true
	_cancel_button.text = "Wird abgebrochen …"
	cancel_requested.emit()
