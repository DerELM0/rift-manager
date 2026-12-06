class_name Tooltips
extends CanvasLayer
## Eigener Tooltip-Dienst wie in Crusader Kings 3 (Plan UI3, GDD 15.5). Ersetzt die
## eingebauten Tooltips von Godot:
## - Ein Tooltip erscheint nach der Verzögerung (Standard 0,4 s Hover).
## - Bleibt die Maus weiter auf dem Element, läuft unten rechts ein kleiner Balken
##   (Standard 1,5 s); danach ist der Tooltip fixiert (Rand in Akzentfarbe).
## - Im fixierten Tooltip sind Begriffe Links: Hover öffnet nach derselben Verzögerung
##   einen verschachtelten Tooltip (gleiches Verhalten, beliebig tief), Klick öffnet den
##   Eintrag im Lexikon (Welt › Lexikon).
## - Verlässt die Maus einen Tooltip, schließt er nach einer kurzen Gnadenzeit;
##   verschachtelte schließen von innen nach außen. Esc oder ein Klick daneben schließt alle.
## - Tooltips bleiben im Bildschirm (Rand-Kollision).
##
## - Inhalt in Worten (Entscheidung 06.12.2026): Titel, 2–3 Sätze, was der Wert hier
##   bedeutet, am Ende „Mehr im Lexikon“. Rechenwege stehen im aufklappbaren Teil
##   „So wird gerechnet“ (Klick im fixierten Tooltip klappt ihn auf und zu).
##
## Inhalte:
##   Tooltips.attach(control, "BBCode mit [[chemistry|Links]]")   # fester Text
##   Tooltips.attach(control, {"title", "text", "details", "entry", "note"})
##   Tooltips.attach(control, func() -> Variant: return ...)      # beim Zeigen berechnet
##   Tooltips.attach_entry(control, "saisonform", hier, rechenweg) # Lexikon-Eintrag
## Im Dictionary: text = Sätze in Worten, details = Rechenweg (aufklappbar), entry =
## Lexikon-Eintrag für „Mehr im Lexikon“, note = kursive Zeile darunter (z. B. Klick-Hinweis).
## Elemente mit tooltip_text funktionieren weiter: Der Dienst übernimmt den Text (ohne
## Links) beim ersten Hover und leert tooltip_text, damit Godots Tooltip nicht erscheint.
##
## Der Dienst hängt sich selbst an die Wurzel des Szenenbaums (kein Autoload nötig);
## GameState legt ihn beim Start an. Zeiten aus UiSettings (Hauptmenü › Einstellungen).

const META: StringName = &"rm_tip"
const NODE_NAME: String = "RmTooltips"
const DEFAULT_DELAY: float = 0.4
const DEFAULT_FIX: float = 1.5
## Gnadenzeit, bevor ein Tooltip schließt (nicht fixiert / fixiert).
const GRACE_LOOSE: float = 0.1
const GRACE_FIXED: float = 0.35
const MIN_WIDTH: float = 140.0
const MAX_WIDTH: float = 420.0
const EDGE: float = 6.0
const BAR_WIDTH: float = 40.0
## Breite, wenn „So wird gerechnet“ aufgeklappt ist.
const MAX_WIDTH_DETAILS: float = 520.0
## Link im Tooltip, der den Rechenweg auf- und zuklappt.
const DETAILS_META: String = "rm:details"

static var _instance: Tooltips = null

var _delay: float = DEFAULT_DELAY
var _fix_time: float = DEFAULT_FIX
var _host: Control = null
var _stack: Array[Tip] = []
var _pending: Control = null
var _pending_time: float = 0.0


## Ein offener Tooltip. level 0 hängt an einem Element, höhere an einem Link im
## Tooltip darunter (meta_id).
class Tip extends RefCounted:
	var panel: PanelContainer = null
	var label: RichTextLabel = null
	var source: Control = null
	var meta_id: String = ""
	var anchor: Vector2 = Vector2.ZERO
	var fixed: bool = false
	var progress: float = 0.0
	var grace: float = 0.0
	## Link, über dem die Maus im fixierten Tooltip gerade steht, und wie lange.
	var hover_meta: String = ""
	var hover_time: float = 0.0
	var shown: bool = false
	## Inhalt ({"title", "text", "details", "entry", "note"}) und ob der Rechenweg offen ist.
	var data: Dictionary = {}
	var expanded: bool = false


# --- Öffentlich -----------------------------------------------------------------------

## Der Dienst (legt ihn beim ersten Aufruf an).
static func service() -> Tooltips:
	if is_instance_valid(_instance):
		return _instance
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	_instance = Tooltips.new()
	_instance.name = NODE_NAME
	tree.root.add_child.call_deferred(_instance)
	return _instance


## Tooltip an ein Element hängen. content: BBCode-Text (Links [[id|Text]]), ein
## Dictionary (siehe oben) oder ein Callable, das eins von beiden beim Zeigen liefert.
static func attach(control: Control, content: Variant) -> void:
	control.set_meta(META, content)
	control.tooltip_text = ""
	if control.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		control.mouse_filter = Control.MOUSE_FILTER_PASS
	service()


## Lexikon-Eintrag als Tooltip. here: Sätze in Worten, was der Wert hier bedeutet
## (ersetzt den Kurztext des Eintrags); calc: Rechenweg mit den aktuellen Zahlen
## (nur aufgeklappt sichtbar, vor den allgemeinen Details); note: kursive Zeile.
static func attach_entry(control: Control, id: String, here: String = "", calc: String = "",
		note: String = "") -> void:
	attach(control, func() -> Dictionary:
		var data: Dictionary = Lexikon.tip_data(id, here, calc)
		if not note.is_empty():
			data["note"] = note
		return data)


## Links in einem eigenen RichTextLabel (z. B. Lexikon-Seite) zeigen beim Hover den
## Eintrag als Tooltip. Klicks behandelt die Seite selbst (meta_clicked).
static func connect_links(label: RichTextLabel) -> void:
	label.meta_hover_started.connect(func(meta: Variant) -> void:
		var id: String = str(meta)
		if id.begins_with("open:") or not Lexikon.has(id):
			return
		label.set_meta(META, Lexikon.tip_data(id))
		var s: Tooltips = service()
		if s != null:
			s._restart(label))
	label.meta_hover_ended.connect(func(_meta: Variant) -> void:
		if label.has_meta(META):
			label.remove_meta(META)
		var s: Tooltips = service()
		if s != null:
			s._restart(label))
	service()


## Zeiten neu aus den Einstellungen lesen (nach einer Änderung im Hauptmenü).
func reload_settings() -> void:
	_delay = clampf(UiSettings.get_float(UiSettings.TOOLTIP_DELAY, DEFAULT_DELAY), 0.0, 3.0)
	_fix_time = clampf(UiSettings.get_float(UiSettings.TOOLTIP_FIX, DEFAULT_FIX), 0.2, 10.0)


## Schließt alle offenen Tooltips.
func close_all() -> void:
	while not _stack.is_empty():
		_pop()
	_pending = null


# --- Ablauf ---------------------------------------------------------------------------

func _ready() -> void:
	layer = 100
	_host = Control.new()
	_host.name = "Host"
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_host)
	reload_settings()


func _exit_tree() -> void:
	if _instance == self:
		_instance = null


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)  # nach einem Ruckler keine Zustände überspringen
	var hovered: Control = get_viewport().gui_get_hovered_control()
	var inside: int = -1
	var source: Control = null
	var c: Control = hovered
	while c != null:
		var index: int = _tip_index(c)
		if index >= 0:
			inside = index
			source = null
			break
		if source == null and _has_tip(c):
			source = c
		c = c.get_parent() as Control

	if _stack.is_empty():
		_wait_for(source, delta)
	else:
		var first: Tip = _stack[0]
		if not is_instance_valid(first.source) or not first.source.is_visible_in_tree():
			close_all()
		elif _stack.size() == 1 and not first.fixed and source != null and source != first.source:
			# anderes Element unter der Maus: sofort wechseln
			close_all()
			_pending = source
			_pending_time = _delay
			_wait_for(source, 0.0)
		else:
			_update_top(delta, source, inside)
	for tip: Tip in _stack:
		_place(tip)


## Wartet die Verzögerung über einem Element ab und öffnet dann den Tooltip.
func _wait_for(source: Control, delta: float) -> void:
	if source == null:
		_pending = null
		return
	if source != _pending:
		_pending = source
		_pending_time = 0.0
	_pending_time += delta
	if _pending_time >= _delay:
		var data: Dictionary = _content(source)
		_pending = null
		if not str(data.get("text", "")).is_empty() or not str(data.get("title", "")).is_empty():
			_open(data, source, "")


func _update_top(delta: float, source: Control, inside: int) -> void:
	var n: int = _stack.size()
	var top: Tip = _stack[n - 1]
	var alive: bool = inside == n - 1
	if not alive:
		if n == 1:
			alive = source == top.source
		else:
			var parent: Tip = _stack[n - 2]
			alive = inside == n - 2 and parent.hover_meta == top.meta_id
	if alive:
		top.grace = GRACE_FIXED if top.fixed else GRACE_LOOSE
		if not top.fixed:
			top.progress = minf(1.0, top.progress + delta / maxf(0.05, _fix_time))
			top.panel.queue_redraw()
			if top.progress >= 1.0:
				_fix(top)
		elif not top.hover_meta.is_empty():
			top.hover_time += delta
			if top.hover_time >= _delay:
				var id: String = top.hover_meta
				if not id.begins_with("open:") and Lexikon.has(id) and id != str(top.data.get("entry", "")):
					_open(Lexikon.tip_data(id), null, id)
				else:
					top.hover_meta = ""  # Link ohne Eintrag oder auf sich selbst: nichts öffnen
	else:
		top.grace -= delta
		if top.grace <= 0.0:
			_pop()


# --- Tooltips bauen -------------------------------------------------------------------

func _open(data: Dictionary, source: Control, meta_id: String) -> void:
	var tip := Tip.new()
	tip.data = data
	tip.source = source
	tip.meta_id = meta_id
	tip.anchor = _host.get_global_mouse_position()
	tip.grace = GRACE_LOOSE
	var panel := PanelContainer.new()
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", _style(false))
	panel.modulate.a = 0.0  # erst nach dem Messen zeigen
	var label := RichTextLabel.new()
	label.bbcode_enabled = true
	label.fit_content = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.meta_underlined = false  # Links an der Akzentfarbe erkennbar (wie CK3)
	label.add_theme_color_override("default_color", UiPalette.TEXT)
	label.text = compose(data, false)
	panel.add_child(label)
	_host.add_child(panel)
	label.custom_minimum_size.x = _width_for(label, MAX_WIDTH)
	label.meta_hover_started.connect(func(meta: Variant) -> void:
		tip.hover_meta = str(meta)
		tip.hover_time = 0.0)
	label.meta_hover_ended.connect(func(meta: Variant) -> void:
		if tip.hover_meta == str(meta):
			tip.hover_meta = "")
	label.meta_clicked.connect(_on_link_clicked.bind(tip))
	panel.draw.connect(_draw_bar.bind(tip))
	tip.panel = panel
	tip.label = label
	_stack.append(tip)


## Text eines Tooltips (BBCode): Titel, Sätze, Hinweis, dann die Links „So wird
## gerechnet“ (auf- und zuklappbar) und „Mehr im Lexikon“.
static func compose(data: Dictionary, expanded: bool) -> String:
	var accent: String = UiPalette.ACCENT.to_html(false)
	var out: String = ""
	var title: String = str(data.get("title", ""))
	if not title.is_empty():
		out += "[b]%s[/b]\n" % title
	out += str(data.get("text", ""))
	var note: String = str(data.get("note", ""))
	if not note.is_empty():
		out += "\n[i]%s[/i]" % note
	var details: String = str(data.get("details", ""))
	var entry: String = str(data.get("entry", ""))
	var links: PackedStringArray = []
	if not details.is_empty():
		var toggle: String = "[url=%s][color=#%s]%s So wird gerechnet[/color][/url]" % [DETAILS_META, accent,
				"▾" if expanded else "▸"]
		if expanded:
			out += "\n\n%s\n[color=#%s]%s[/color]" % [toggle, UiPalette.TEXT_MUTED.to_html(false), details]
		else:
			links.append(toggle)
	if not entry.is_empty() and Lexikon.has(entry):
		links.append("[[%s|Mehr im Lexikon ›]]" % entry)
	if not links.is_empty():
		out += "\n\n" + "     ".join(links)
	return Lexikon.to_bbcode(out)


## Breite aus dem längsten Absatz, begrenzt auf MIN_WIDTH bis limit.
func _width_for(label: RichTextLabel, limit: float) -> float:
	var font: Font = label.get_theme_font("normal_font")
	var size: int = label.get_theme_font_size("normal_font_size")
	var widest: float = 0.0
	for line: String in label.get_parsed_text().split("\n"):
		widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
	return clampf(widest * 1.06 + 4.0, MIN_WIDTH, limit)


func _fix(tip: Tip) -> void:
	tip.fixed = true
	tip.grace = GRACE_FIXED
	tip.panel.mouse_filter = Control.MOUSE_FILTER_STOP
	tip.label.mouse_filter = Control.MOUSE_FILTER_STOP
	tip.panel.add_theme_stylebox_override("panel", _style(true))
	tip.panel.queue_redraw()


func _pop() -> void:
	var tip: Tip = _stack.pop_back()
	if is_instance_valid(tip.panel):
		tip.panel.queue_free()
	if not _stack.is_empty():
		var below: Tip = _stack[_stack.size() - 1]
		below.grace = GRACE_FIXED
		below.hover_meta = ""


## Position am Anker (Mausposition beim Öffnen), im Bildschirm gehalten: Passt der
## Tooltip rechts bzw. unten nicht hin, klappt er auf die andere Seite.
func _place(tip: Tip) -> void:
	var size: Vector2 = tip.panel.get_combined_minimum_size()
	tip.panel.size = size
	var screen: Vector2 = _host.size
	var pos: Vector2 = tip.anchor + Vector2(16, 18)
	if pos.x + size.x > screen.x - EDGE:
		pos.x = tip.anchor.x - size.x - 8.0
	if pos.y + size.y > screen.y - EDGE:
		pos.y = tip.anchor.y - size.y - 8.0
	pos.x = clampf(pos.x, EDGE, maxf(EDGE, screen.x - size.x - EDGE))
	pos.y = clampf(pos.y, EDGE, maxf(EDGE, screen.y - size.y - EDGE))
	tip.panel.position = pos
	if not tip.shown:
		tip.shown = true  # ein Bild später zeigen, dann stimmt die gemessene Höhe
	else:
		tip.panel.modulate.a = 1.0


func _draw_bar(tip: Tip) -> void:
	if tip.fixed or tip.progress <= 0.0:
		return
	var s: Vector2 = tip.panel.size
	var back := Rect2(s.x - BAR_WIDTH - 8.0, s.y - 7.0, BAR_WIDTH, 3.0)
	tip.panel.draw_rect(back, UiPalette.BORDER_STRONG)
	tip.panel.draw_rect(Rect2(back.position, Vector2(BAR_WIDTH * tip.progress, 3.0)), UiPalette.ACCENT)


static func _style(fixed: bool) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = UiPalette.BG_RAISED
	box.border_color = UiPalette.ACCENT if fixed else UiPalette.BORDER_STRONG
	box.set_border_width_all(1)
	box.set_corner_radius_all(6)
	box.content_margin_left = 12
	box.content_margin_right = 12
	box.content_margin_top = 9
	box.content_margin_bottom = 13
	box.shadow_color = Color(0, 0, 0, 0.45)
	box.shadow_size = 8
	return box


# --- Hilfen ---------------------------------------------------------------------------

func _tip_index(c: Control) -> int:
	for i: int in _stack.size():
		if _stack[i].panel == c:
			return i
	return -1


## Hat das Element einen Tooltip? Übernimmt dabei tooltip_text (Godots Tooltip bleibt aus).
static func _has_tip(c: Control) -> bool:
	if not c.tooltip_text.is_empty():
		c.set_meta(META, Lexikon.escape(c.tooltip_text))
		c.tooltip_text = ""
		return true
	return c.has_meta(META)


## Inhalt eines Elements als Dictionary (Text wird zu {"text": ...}).
static func _content(c: Control) -> Dictionary:
	if not c.has_meta(META):
		return {}
	var value: Variant = c.get_meta(META)
	if value is Callable:
		value = (value as Callable).call() if (value as Callable).is_valid() else ""
	if value is Dictionary:
		return value
	return {"text": str(value)} if not str(value).is_empty() else {}


## Neu warten, wenn sich der Inhalt eines Elements ändert (Link-Hover im Lexikon).
func _restart(c: Control) -> void:
	if not _stack.is_empty() and _stack[0].source == c and not _stack[0].fixed:
		close_all()
	if _pending == c:
		_pending_time = 0.0


func _on_link_clicked(meta: Variant, tip: Tip) -> void:
	var id: String = str(meta)
	if id == DETAILS_META:
		_toggle_details(tip)
		return
	close_all()
	if id.begins_with("open:"):
		App.open(id.substr(5))
	else:
		App.open("welt/lexikon/" + id)


## Klappt den Rechenweg auf oder zu; Tooltips über diesem schließen.
func _toggle_details(tip: Tip) -> void:
	while not _stack.is_empty() and _stack[_stack.size() - 1] != tip:
		_pop()
	tip.expanded = not tip.expanded
	tip.hover_meta = ""
	tip.label.text = compose(tip.data, tip.expanded)
	tip.label.custom_minimum_size.x = _width_for(tip.label, MAX_WIDTH_DETAILS if tip.expanded else MAX_WIDTH)
	tip.panel.reset_size()


func _input(event: InputEvent) -> void:
	if _stack.is_empty():
		return
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and key.keycode == KEY_ESCAPE:
		close_all()
		get_viewport().set_input_as_handled()
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb != null and mb.pressed:
		var hovered: Control = get_viewport().gui_get_hovered_control()
		var c: Control = hovered
		while c != null:
			if _tip_index(c) >= 0:
				return
			c = c.get_parent() as Control
		close_all()
