class_name LexikonPage
extends VBoxContainer
## Welt › Lexikon (Adresse welt/lexikon[/<id>], Plan UI3, GDD 15.5): Suche, Kategorien,
## Liste der Einträge und der gewählte Eintrag mit Links auf andere Einträge: oben der
## Kurztext in Worten, darunter aufklappbar „So wird gerechnet“ (Formeln, Zahlen). Jeder
## Eintrag hat eine eigene Adresse, Zurück/Vor laufen über den Spielrahmen. Hover auf
## einen Link zeigt den Eintrag als Tooltip. Texte: data/default/lexikon.csv und
## automatisch aus den Daten (Lexikon).

## Suche, Kategorie und ob die Details offen sind, bleiben beim Blättern erhalten.
static var _search: String = ""
static var _category: String = ""
static var _details_open: bool = false

var _list: VBoxContainer = null
var _selected: String = ""


func _init() -> void:
	add_theme_constant_override("separation", 14)


## Baut die Seite. id leer = erster Eintrag der Liste.
func open(id: String) -> String:
	Lexikon.ensure_loaded()
	_selected = id if Lexikon.has(id) else ""
	add_child(UiBuild.label("Welt › Lexikon", &"PageTitleLabel"))

	var filters := UiBuild.hbox(10)
	add_child(filters)
	var search := LineEdit.new()
	search.placeholder_text = "Suchen …"
	search.clear_button_enabled = true
	search.custom_minimum_size.x = 260
	search.text = _search
	search.text_changed.connect(func(text: String) -> void:
		_search = text
		_fill_list())
	filters.add_child(search)
	var group := ButtonGroup.new()
	for cat: String in [""] + Lexikon.CATEGORIES:
		var tab := UiBuild.button(cat if not cat.is_empty() else "Alle", &"SubTab")
		tab.toggle_mode = true
		tab.button_group = group
		tab.focus_mode = Control.FOCUS_NONE
		tab.set_pressed_no_signal(cat == _category)
		tab.pressed.connect(func() -> void:
			_category = cat
			_fill_list())
		filters.add_child(tab)

	var columns := UiBuild.hbox(16)
	add_child(columns)
	var left: VBoxContainer = UiBuild.tile_box(columns, "", 300)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(280, 560)
	left.add_child(scroll)
	_list = UiBuild.vbox(2)
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_list)
	_fill_list()

	if _selected.is_empty():
		var first: Array[Dictionary] = _filtered()
		_selected = str(first[0]["id"]) if not first.is_empty() else ""
	var right: VBoxContainer = UiBuild.tile_box(columns, "", 720)
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_show_entry(right, _selected)
	return "Lexikon"


func _filtered() -> Array[Dictionary]:
	var needle: String = _search.strip_edges().to_lower()
	var result: Array[Dictionary] = []
	for e: Dictionary in Lexikon.all():
		if not _category.is_empty() and e["kategorie"] != _category:
			continue
		if not needle.is_empty() and not (str(e["titel"]).to_lower().contains(needle)
				or str(e["kurz"]).to_lower().contains(needle) or str(e["details"]).to_lower().contains(needle)
				or str(e["id"]).to_lower().contains(needle)):
			continue
		result.append(e)
	return result


## Liste nach Kategorie gruppiert (in der Reihenfolge der Kategorien), darin alphabetisch.
func _fill_list() -> void:
	if _list == null:
		return
	UiBuild.clear(_list)
	var entries: Array[Dictionary] = _filtered()
	if entries.is_empty():
		_list.add_child(UiBuild.label("Kein Eintrag gefunden.", &"MutedLabel"))
		return
	for cat: String in Lexikon.CATEGORIES:
		var first: bool = true
		for e: Dictionary in entries:
			if e["kategorie"] != cat:
				continue
			if first:
				first = false
				var head := UiBuild.label(cat, &"GroupLabel")
				_list.add_child(head)
			var link := LinkButton.new()
			link.text = str(e["titel"])
			link.underline = LinkButton.UNDERLINE_MODE_ON_HOVER
			link.focus_mode = Control.FOCUS_NONE
			if e["id"] == _selected:
				link.add_theme_color_override("font_color", UiPalette.ACCENT)
			link.pressed.connect(App.open.bind("welt/lexikon/" + str(e["id"])))
			var margin := MarginContainer.new()
			margin.add_theme_constant_override("margin_left", 8)
			margin.add_child(link)
			_list.add_child(margin)


func _show_entry(box: VBoxContainer, id: String) -> void:
	if id.is_empty():
		box.add_child(UiBuild.label("Kein Eintrag gewählt.", &"MutedLabel"))
		return
	var e: Dictionary = Lexikon.entry(id)
	var head := UiBuild.hbox(10)
	var title := UiBuild.label(str(e["titel"]), &"SectionLabel")
	title.add_theme_font_size_override("font_size", 22)
	head.add_child(title)
	var chip := UiBuild.label(str(e["kategorie"]), &"ChipLabel")
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(chip)
	box.add_child(head)
	box.add_child(_rich(Lexikon.body(id), UiPalette.TEXT))
	var details: String = Lexikon.details(id)
	if not details.is_empty():
		var toggle := Button.new()
		toggle.flat = true
		toggle.focus_mode = Control.FOCUS_NONE
		toggle.alignment = HORIZONTAL_ALIGNMENT_LEFT
		toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		toggle.add_theme_color_override("font_color", UiPalette.ACCENT)
		toggle.add_theme_color_override("font_hover_color", UiPalette.ACCENT)
		var panel := PanelContainer.new()
		var style := StyleBoxFlat.new()
		style.bg_color = UiPalette.BG_RAISED
		style.set_corner_radius_all(6)
		style.set_content_margin_all(12)
		panel.add_theme_stylebox_override("panel", style)
		panel.add_child(_rich(details, UiPalette.TEXT_MUTED))
		panel.visible = _details_open
		toggle.text = ("▾ " if _details_open else "▸ ") + "So wird gerechnet"
		toggle.pressed.connect(func() -> void:
			_details_open = not _details_open
			panel.visible = _details_open
			toggle.text = ("▾ " if _details_open else "▸ ") + "So wird gerechnet")
		box.add_child(toggle)
		box.add_child(panel)

	var refs: PackedStringArray = []
	for other: Dictionary in Lexikon.all():
		if other["id"] == id:
			continue
		var source: String = str(other["kurz"]) + str(other.get("details", ""))
		if source.contains("[[" + id + "|") or source.contains("[[" + id + "]]"):
			refs.append(Lexikon.link(str(other["id"])))
	if not refs.is_empty():
		box.add_child(HSeparator.new())
		var back := RichTextLabel.new()
		back.bbcode_enabled = true
		back.fit_content = true
		back.scroll_active = false
		back.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		back.add_theme_color_override("default_color", UiPalette.TEXT_MUTED)
		back.text = "Verweise hierher: " + Lexikon.to_bbcode(" · ".join(refs))
		back.meta_underlined = false
		back.custom_minimum_size.x = 690
		back.meta_clicked.connect(_open_link)
		Tooltips.connect_links(back)
		box.add_child(back)
	box.add_child(UiBuild.label("Links: Klick öffnet den Eintrag, Hover zeigt ihn als Tooltip. Zurück/Vor über die Pfeile oben.",
			&"SmallMutedLabel", true))


## Text mit Links (Klick öffnet, Hover zeigt den Eintrag als Tooltip).
func _rich(bbcode: String, color: Color) -> RichTextLabel:
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 660
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_color_override("default_color", color)
	text.text = bbcode
	text.meta_underlined = false
	text.meta_clicked.connect(_open_link)
	Tooltips.connect_links(text)
	return text


func _open_link(meta: Variant) -> void:
	var id: String = str(meta)
	if id.begins_with("open:"):
		App.open(id.substr(5))
	else:
		App.open("welt/lexikon/" + id)
