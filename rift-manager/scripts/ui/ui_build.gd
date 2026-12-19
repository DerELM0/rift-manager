class_name UiBuild
extends RefCounted
## Kleine Bauhilfen für Oberflächen, die im Code entstehen (Hauptmenü, Spielrahmen,
## Platzhalter-Seiten). Die Stile kommen aus dem Theme (Typ-Varianten, siehe UiTheme).

## Sprachen für die Anzeige (Kürzel aus teams.csv/players.csv).
const LANGUAGE_NAMES: Dictionary[String, String] = {
	"en": "Englisch", "ko": "Koreanisch", "zh": "Chinesisch", "pt": "Portugiesisch",
	"es": "Spanisch", "ja": "Japanisch", "vi": "Vietnamesisch", "de": "Deutsch",
	"fr": "Französisch", "pl": "Polnisch", "tr": "Türkisch", "ru": "Russisch",
}


static func label(text: String, variation: StringName = &"", wrap: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	if variation != &"":
		l.theme_type_variation = variation
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


static func button(text: String, variation: StringName = &"", on_pressed: Callable = Callable()) -> Button:
	var b := Button.new()
	b.text = text
	if variation != &"":
		b.theme_type_variation = variation
	if on_pressed.is_valid():
		b.pressed.connect(on_pressed)
	return b


static func vbox(separation: int = 8) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


static func hbox(separation: int = 8) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	return box


## Dehnbarer Leerraum in einer HBox/VBox.
static func spacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## PanelContainer mit Typ-Variante (z. B. "Tile", "Card") und einem Kind.
static func panel(variation: StringName, child: Control) -> PanelContainer:
	var p := PanelContainer.new()
	p.theme_type_variation = variation
	p.add_child(child)
	return p


## Entfernt und löscht alle Kinder eines Knotens.
static func clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


static func language_name(code: String) -> String:
	return LANGUAGE_NAMES.get(code, code.to_upper())



## Kachel mit Überschrift: legt sie in parent an und gibt den Inhaltsbereich zurück.
## min_width 0 = so breit wie nötig; expand = Kachel dehnt sich in der Breite.
static func tile_box(parent: Node, title: String, min_width: int = 0, expand: bool = false) -> VBoxContainer:
	var box := vbox(8)
	if not title.is_empty():
		box.add_child(label(title, &"SectionLabel"))
	var tile: PanelContainer = panel(&"Tile", box)
	tile.custom_minimum_size.x = min_width
	if expand:
		tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(tile)
	return box


## Raster für Schlüssel-Wert-Zeilen (zwei Spalten).
static func kv_grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 4)
	return grid


## Eine Zeile im kv_grid: Name links (gedämpft), Wert rechts (Text oder Control).
static func kv(grid: GridContainer, key: String, value: Variant) -> void:
	grid.add_child(label(key, &"MutedLabel"))
	if value is Control:
		grid.add_child(value)
	else:
		grid.add_child(label(str(value)))



## Hebt ein Panel mit einem Rand in der Akzentfarbe hervor. Ergänzt den Rand am
## Stil aus dem Theme (Farbe und Innenabstand bleiben), statt den Stil zu ersetzen.
## Der Theme-Stil steht erst im Szenenbaum fest, deshalb geschieht das bei ready.
static func accent_border(panel: PanelContainer, width: int = 2) -> void:
	var apply := func() -> void:
		var style := panel.get_theme_stylebox("panel") as StyleBoxFlat
		if style == null:
			return
		var accent := style.duplicate() as StyleBoxFlat
		accent.border_color = UiPalette.ACCENT
		accent.set_border_width_all(width)
		panel.add_theme_stylebox_override("panel", accent)
	if panel.is_inside_tree():
		apply.call()
	else:
		panel.ready.connect(apply, CONNECT_ONE_SHOT)


## Legt hinter einen modalen Dialog einen dunklen, halbtransparenten Hintergrund
## (UiPalette.MODAL_SHADE), solange er offen ist. Den Dialog vorher in den Baum hängen.
## Der Hintergrund liegt als CanvasLayer (Ebene 40, unter dem Lade-Overlay) neben dem Dialog;
## eingebettete Fenster zeichnet Godot darüber.
static func shade_modal(dialog: Window) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 40
	layer.visible = false
	var shade := ColorRect.new()
	shade.color = UiPalette.MODAL_SHADE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(shade)
	dialog.add_sibling.call_deferred(layer)
	dialog.visibility_changed.connect(func() -> void: layer.visible = dialog.visible)
