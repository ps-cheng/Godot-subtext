class_name InspectorRows
extends RefCounted
## Row builders for the right inspector (main.gd _refresh_inspector). Each kind
## of data has its own look so they never read as the same box:
##   clue       — a small clue-coloured chip + name (data: no box, no hover;
##                description + source in the tooltip)
##   hypothesis — ◆ in cyan + name, on a cyan left rule (a conclusion)
##   file       — a clickable row: type glyph | title + permission | cost or ✓,
##                flat until hovered (UITheme.V_FILE_ROW)
##   empty      — 「（無）」, dim and compact
## See docs/UI說明.md「檢視面板」.

const FILE_GLYPH := {"calendar": "calendar", "email": "email", "mail": "email", "table": "table"}


static func clue(name: String, tip: String) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 9)
	row.mouse_filter = Control.MOUSE_FILTER_STOP
	row.tooltip_text = tip
	# the chip sits on the first line (names may wrap)
	var chip_box := MarginContainer.new()
	chip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var line_h := UITheme.sans().get_height(UITheme.FS_M)
	chip_box.add_theme_constant_override("margin_top", int(roundf((line_h - 8.0) * 0.5)))
	chip_box.add_child(Glyph.new("clue", UITheme.CLUE_FG, 8.0))
	row.add_child(chip_box)
	var l := Label.new()
	l.theme_type_variation = UITheme.V_LIST_ITEM
	l.text = name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	return row


static func hypothesis(name: String, tip: String) -> Control:
	var p := PanelContainer.new()
	p.theme_type_variation = UITheme.V_HYP_ROW
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	p.tooltip_text = tip
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mark := Label.new()
	mark.theme_type_variation = UITheme.V_HYP_MARK
	mark.text = "◆"
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var l := Label.new()
	l.theme_type_variation = UITheme.V_HYP_ITEM
	l.text = name
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(l)
	p.add_child(row)
	return p


## f: a GameState file def {id, title, type, perm}. perm_text: the permission's
## display name ("" = no permission needed). A Button (pressed = open).
static func file(f: Dictionary, opened: bool, cost: int, perm_text: String) -> Button:
	var b := Button.new()
	b.theme_type_variation = UITheme.V_FILE_ROW
	b.text = ""
	b.tooltip_text = String(f.get("title", ""))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var glyph := Glyph.new(String(FILE_GLYPH.get(String(f.get("type", "")), "doc")), Color(UITheme.ACCENT, 0.8).lerp(UITheme.TEXT, 0.3), 16.0)
	glyph.name = "Glyph"
	row.add_child(glyph)
	var mid := VBoxContainer.new()
	mid.add_theme_constant_override("separation", 1)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Label.new()
	t.name = "Title"
	t.theme_type_variation = UITheme.V_LIST_ITEM
	t.text = String(f.get("title", ""))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(t)
	var cap := Label.new()
	cap.name = "Perm"
	cap.theme_type_variation = UITheme.V_MONO_DIM
	cap.text = ("%s：%s" % [TranslationServer.translate("UI_PERMS"), perm_text]) if perm_text != "" else tr_none_perm()
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(cap)
	row.add_child(mid)
	var right: Control
	if opened:
		right = Glyph.new("check", Color(UITheme.ACCENT, 0.7), 14.0)
		b.tooltip_text += "\n" + TranslationServer.translate("UI_FILE_OPENED")
	else:
		var c := Label.new()
		c.theme_type_variation = UITheme.V_FILE_COST
		c.text = "· %d" % cost
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		right = c
	right.name = "State"
	row.add_child(right)
	b.add_child(row)
	# the Button does not size itself from children: follow the row's height
	var fit := func() -> void:
		var s: StyleBox = b.get_theme_stylebox("normal")
		var top := s.get_margin(SIDE_TOP) if s != null else 6.0
		var bottom := s.get_margin(SIDE_BOTTOM) if s != null else 6.0
		var left := s.get_margin(SIDE_LEFT) if s != null else 8.0
		var rgt := s.get_margin(SIDE_RIGHT) if s != null else 8.0
		row.offset_left = left
		row.offset_right = -rgt
		row.offset_top = top
		row.offset_bottom = -bottom
		b.custom_minimum_size.y = row.get_combined_minimum_size().y + top + bottom
	row.minimum_size_changed.connect(fit)
	b.ready.connect(fit)
	return b


## Shown under a file that needs no permission.
static func tr_none_perm() -> String:
	return TranslationServer.translate("UI_PERM_NONE")


static func empty() -> Label:
	var l := Label.new()
	l.text = TranslationServer.translate("UI_NONE")
	l.theme_type_variation = UITheme.V_EMPTY
	return l
