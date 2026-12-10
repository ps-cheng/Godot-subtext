class_name SupportPanel
extends PanelContainer
## LYCORIS's support panel (支援面板): a side tool that slides in from the
## right edge when the player asks for a hint, the way an IDE opens its
## assistant pane. It covers the inspector column (same rect; narrow: the
## drawer area, ending above the choices) and never touches the IRIS zone —
## that band at the bottom is IRIS's own thoughts only.
## Spec: docs/機制構想.md「LYCORIS 改為右側滑出的輔助工具面板」; look and
## behaviour: docs/UI說明.md「提示 agent（LYCORIS）」. main.gd decides WHAT
## is said (request_hint) and WHERE the panel goes (place()).
##
##   header  LycorisMark (small vector spider lily; no portrait) + 「LYCORIS ·
##           支援助理」 (replay: 「… 重述」) + the conversation it is about +
##           close 「×」 (Esc)
##   body    the answer's lines, one at a time (revealed like dialogue,
##           CPS chars/s; instant in fast mode / reduce motion); earlier lines
##           stay above, dimmer. ▼ blinks while a revealed line waits.
##           Click the body / Space / Enter: finish the line, else the next
##           line, else close.
##   footer  what the next click does (繼續 / 關閉)
## Colours: semantic tokens only (header band LYCORIS_BG, accent LYCORIS,
## body PANEL / TEXT), repainted by refresh_palette() on F9.

signal closed

const CPS := 45.0                 # reveal speed (same as the IRIS zone)
const SLIDE := 0.24               # s: slide in / out
const LOGO_PX := 22.0
const CLICK_SLOP := 6.0
const MORE_BLINK := 0.5
const MORE_MARK := "▼"
const SHADOW_W := 14.0            # soft shadow cast on the column it slides over

## Supplied by main.gd (markable labels, like the IRIS zone's):
##   make_label(rich: {text, spans}, source: Dictionary) -> RichTextLabel
##   drop_label(label: RichTextLabel) -> void
var make_label: Callable
var drop_label: Callable

var logo: Control
var title: Label
var context: Label
var close_button: Button
var body: ScrollContainer
var footer: Label
var more: Label

var _header: PanelContainer
var _list: VBoxContainer
var _lines: Array = []            # [{text, spans}]
var _i := -1
var _labels: Array = []           # [RichTextLabel] shown, in order
var _meta := {}                   # {head, context, who, when}
var _open := false
var _revealing := false
var _reveal_tween: Tween
var _slide: Tween
var _target := Rect2()
var _more_t := 0.0
var _press := {}


func _init() -> void:
	name = "SupportPanel"
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	_build()
	refresh_palette()


func _build() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(v)
	_header = PanelContainer.new()
	_header.name = "Header"
	_header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_header)
	var hh := HBoxContainer.new()
	hh.add_theme_constant_override("separation", 10)
	hh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_header.add_child(hh)
	logo = LycorisMark.make(LOGO_PX)
	hh.add_child(logo)
	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hh.add_child(tv)
	title = Label.new()
	title.name = "Title"
	title.theme_type_variation = UITheme.V_MONO
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.clip_text = true
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(title)
	context = Label.new()
	context.name = "Context"
	context.theme_type_variation = UITheme.V_MONO_DIM
	context.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	context.clip_text = true
	context.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tv.add_child(context)
	close_button = Button.new()
	close_button.name = "Close"
	close_button.text = "×"
	close_button.flat = true
	close_button.focus_mode = Control.FOCUS_ALL
	close_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	close_button.custom_minimum_size = Vector2(30, 30)
	close_button.pressed.connect(close)
	hh.add_child(close_button)

	var m := MarginContainer.new()
	m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(side, 16)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_bottom", 10)
	v.add_child(m)
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 8)
	bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(bv)
	body = ScrollContainer.new()
	body.name = "Body"
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.mouse_filter = Control.MOUSE_FILTER_STOP
	body.gui_input.connect(_on_body_input)
	bv.add_child(body)
	_list = VBoxContainer.new()
	_list.name = "Lines"
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 12)
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	body.add_child(_list)
	var fr := HBoxContainer.new()
	fr.add_theme_constant_override("separation", 8)
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bv.add_child(fr)
	footer = Label.new()
	footer.name = "Footer"
	footer.theme_type_variation = UITheme.V_MONO_DIM
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	footer.clip_text = true
	footer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fr.add_child(footer)
	more = Label.new()
	more.name = "More"
	more.text = MORE_MARK
	more.theme_type_variation = UITheme.V_MONO_DIM
	more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	more.visible = false
	fr.add_child(more)


## Repaints with the active palette (F9): semantic tokens only.
func refresh_palette() -> void:
	if _header == null:
		return
	var c := UITheme.LYCORIS
	var sb := StyleBoxFlat.new()
	sb.bg_color = UITheme.PANEL
	sb.border_color = c
	sb.border_width_left = 3
	sb.shadow_color = Color(UITheme.INK, 0.18 if UITheme.is_light() else 0.5)
	sb.shadow_size = int(SHADOW_W * 0.5)
	sb.shadow_offset = Vector2(-4, 0)
	add_theme_stylebox_override("panel", sb)
	var hb := StyleBoxFlat.new()
	hb.bg_color = UITheme.resolve("LYCORIS_BG")
	hb.border_color = c
	hb.border_width_bottom = 2
	hb.content_margin_left = 14
	hb.content_margin_right = 8
	hb.content_margin_top = 9
	hb.content_margin_bottom = 9
	_header.add_theme_stylebox_override("panel", hb)
	if logo is LycorisMark:
		(logo as LycorisMark).queue_redraw()
	title.add_theme_color_override("font_color", c)
	title.add_theme_font_override("font", UITheme.mono(UITheme.WEIGHT_BOLD))
	context.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	for st in ["font_color", "font_focus_color"]:
		close_button.add_theme_color_override(st, c)
	close_button.add_theme_color_override("font_hover_color", UITheme.active_ink(c))
	close_button.add_theme_color_override("font_pressed_color", UITheme.active_ink(c))
	close_button.add_theme_font_size_override("font_size", UITheme.FS_L)
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(c, 0.14)
	cb.set_corner_radius_all(maxi(2, int(UITheme.finish("radius")) / 2))
	close_button.add_theme_stylebox_override("hover", cb)
	close_button.add_theme_stylebox_override("pressed", cb)
	close_button.add_theme_stylebox_override("focus", UITheme._focus_box())
	more.add_theme_color_override("font_color", c)
	_style_lines()


func _style_lines() -> void:
	for i in _labels.size():
		var l: RichTextLabel = _labels[i]
		if not is_instance_valid(l):
			continue
		# earlier lines of the answer: secondary ink (never alpha-faded)
		l.add_theme_color_override("default_color", UITheme.TEXT if i == _labels.size() - 1 else UITheme.TEXT_DIM)
		var pre: Label = l.get_parent().get_child(0)
		pre.add_theme_color_override("font_color", UITheme.LYCORIS)


# ---------------------------------------------------------------- open / close

## Shows LYCORIS's answer: lines ([String] or [{text, spans}]), one at a time.
## meta: {head (title), context (which conversation), who, when (label
## source)}. Slides in when closed; replaces the content when already open.
func open(lines: Array, meta := {}) -> void:
	if lines.is_empty():
		return
	_clear()
	_lines = lines.map(func(l): return l if l is Dictionary else {"text": String(l), "spans": []})
	_meta = meta.duplicate()
	title.text = String(_meta.get("head", tr("UI_HINT_HEAD")))
	context.text = String(_meta.get("context", ""))
	context.visible = context.text != ""
	var was := _open
	_open = true
	visible = true
	if not was:
		_slide_in()
	var sfx := get_node_or_null("/root/Sfx")
	if sfx != null and not Motion.fast:
		sfx._play("think")
	_next_line()


## Closes the panel (slides out); the inspector shows again. Emits `closed`.
func close() -> void:
	if not _open:
		return
	_open = false
	_end_reveal()
	more.visible = false
	var d := Motion.t(SLIDE * 0.8)
	if _slide:
		_slide.kill()
	if d > 0.0 and is_inside_tree():
		_slide = create_tween()
		_slide.tween_property(self, "position:x", _off_x(), d).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
		_slide.tween_callback(_hide_now)
	else:
		_hide_now()
	closed.emit()


func _hide_now() -> void:
	if _open:
		return
	visible = false
	position = _target.position
	_clear()


func is_open() -> bool:
	return _open


## Where the panel sits when open (main.gd: the inspector column, or the
## narrow drawer area). Applied at once unless it is sliding.
func place(r: Rect2) -> void:
	_target = r
	size = r.size
	if _slide != null and _slide.is_running():
		_slide.kill()
		_slide = null
		if not _open:
			_hide_now()
	position = r.position
	if not _open:
		visible = false


## The open rect (tests / popups).
func target_rect() -> Rect2:
	return _target


## The header band where it ends up (feedback popups go beside it).
func header_rect() -> Rect2:
	return Rect2(_target.position, Vector2(_target.size.x, _header.get_combined_minimum_size().y))


func _off_x() -> float:
	var vw := get_viewport_rect().size.x if is_inside_tree() else _target.end.x
	return maxf(vw, _target.end.x) + SHADOW_W


func _slide_in() -> void:
	size = _target.size
	if _slide:
		_slide.kill()
	var d := Motion.t(SLIDE)
	if d <= 0.0 or not is_inside_tree():
		position = _target.position
		return
	position = Vector2(_off_x(), _target.position.y)
	_slide = create_tween()
	_slide.tween_property(self, "position:x", _target.position.x, d).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


# ---------------------------------------------------------------- lines

func _clear() -> void:
	if _reveal_tween:
		_reveal_tween.kill()
	_revealing = false
	for l in _labels:
		if is_instance_valid(l) and drop_label.is_valid():
			drop_label.call(l)
	_labels.clear()
	_lines = []
	_i = -1
	if _list == null:
		return
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()


func _next_line() -> void:
	_i += 1
	var e: Dictionary = _lines[_i]
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_PASS
	var pre := Label.new()
	pre.theme_type_variation = UITheme.V_THOUGHT_PREFIX
	pre.text = "›"
	pre.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(pre)
	var lbl: RichTextLabel
	var src := {"kind": "think", "who": String(_meta.get("who", "LYCORIS")), "when": String(_meta.get("when", ""))}
	if make_label.is_valid():
		lbl = make_label.call({"text": e.text, "spans": e.get("spans", [])}, src)
	else:
		lbl = RichTextLabel.new()
		lbl.fit_content = true
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = String(e.text)
		lbl.set_meta("plain", String(e.text))
	lbl.theme_type_variation = UITheme.V_THOUGHT
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	lbl.gui_input.connect(_on_label_input.bind(lbl))
	row.add_child(lbl)
	_list.add_child(row)
	_labels.append(lbl)
	_style_lines()
	var n := String(e.text).length()
	var d := 0.0 if Motion.instant() else n / CPS
	if d > 0.0 and n > 0:
		_revealing = true
		lbl.visible_ratio = 0.0
		_reveal_tween = create_tween()
		_reveal_tween.tween_property(lbl, "visible_ratio", 1.0, d)
		_reveal_tween.finished.connect(_end_reveal)
	else:
		_revealing = false
		lbl.visible_ratio = 1.0
	_update_more()
	_scroll_end.call_deferred()


func _end_reveal() -> void:
	if not _revealing:
		return
	_revealing = false
	if _reveal_tween:
		_reveal_tween.kill()
	if not _labels.is_empty() and is_instance_valid(_labels.back()):
		_labels.back().visible_ratio = 1.0
	_update_more()


func _scroll_end() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if is_instance_valid(body):
		body.scroll_vertical = int(body.get_v_scroll_bar().max_value)


## Click / Space / Enter: finish the line, else the next line, else close.
## Returns true if it did something.
func advance() -> bool:
	if not _open:
		return false
	if _revealing:
		_end_reveal()
	elif _i < _lines.size() - 1:
		_next_line()
	else:
		close()
	return true


func is_revealing() -> bool:
	return _revealing


## The line being shown ("" when closed).
func current_text() -> String:
	return String(_lines[_i].text) if _open and _i >= 0 and _i < _lines.size() else ""


## Lines after the current one.
func lines_left() -> int:
	return _lines.size() - _i - 1 if _open else 0


## Texts on screen, in order (tests).
func shown_texts() -> Array:
	return _labels.map(func(l): return String(l.get_meta("plain", "")))


func more_shown() -> bool:
	return more.visible


func _update_more() -> void:
	var on := _open and not _revealing
	if on != more.visible:
		more.visible = on
		_more_t = 0.0
		more.modulate.a = 1.0
	footer.text = tr("UI_SUPPORT_NEXT") if lines_left() > 0 else tr("UI_SUPPORT_DONE")


func _process(delta: float) -> void:
	if more != null and more.visible:
		_more_t += delta
		var a := 1.0 if Motion.reduced() or int(_more_t / MORE_BLINK) % 2 == 0 else 0.25
		if more.modulate.a != a:
			more.modulate.a = a


# ---------------------------------------------------------------- input

## Body: press finishes a reveal; a click (press + release without moving)
## advances. A drag that selects text (to mark it) never advances.
func _on_body_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton) or ev.button_index != MOUSE_BUTTON_LEFT:
		return
	var p: Vector2 = ev.global_position if ev.global_position != Vector2.ZERO else ev.position
	if ev.pressed:
		_press = {"pos": p, "skipped": _revealing}
		if _revealing:
			advance()
	else:
		if not _press.is_empty() and not _press.skipped and p.distance_to(_press.pos) <= CLICK_SLOP:
			advance()
		_press = {}


func _on_label_input(ev: InputEvent, lbl: RichTextLabel) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed \
			and is_instance_valid(lbl) and lbl.get_selected_text() != "":
		_press = {}
		return
	_on_body_input(ev)


## Clicks on the panel's own background (header, margins) stay in the panel
## (it covers the inspector); only the body advances.
func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		accept_event()
