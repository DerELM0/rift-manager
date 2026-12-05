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


## Geld kurz: 1 250 000 -> "1,25 Mio.", 85 000 -> "85 Tsd.".
static func money(value: int) -> String:
	if absi(value) >= 1000000:
		return ("%.2f" % (value / 1000000.0)).replace(".", ",") + " Mio."
	if absi(value) >= 1000:
		return "%d Tsd." % roundi(value / 1000.0)
	return str(value)
