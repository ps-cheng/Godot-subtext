class_name BoardCard
extends PanelContainer
## One card on the inference board: a clue (text + source tag + in-game time)
## or a hypothesis node. Supports:
##   * click / Enter  -> toggles selection (accessibility fallback)
##   * drag the card body onto another card -> connect the two
##   * drag from the ring on the right edge -> pull a line onto another card
##   * drag the card body onto empty board -> move it
## Drag data: {board: true, mode: "move"|"link", id, grab}

signal clicked(card: BoardCard)
signal dropped_on(from_id: String, to_id: String)

const PORT_W := 26.0

var item_id := ""
var is_hyp := false
var user_moved := false
var title_text := ""
var selected := false:
	set(v):
		selected = v
		_refresh_style()
var flagged := false:
	set(v):
		flagged = v
		_refresh_style()

var _pressing := false
var _drop_hover := false


## who / when: the source tag. hyp: hypothesis node (no source, drawn differently).
func setup(id: String, title: String, desc: String, who: String, when: String, hyp: bool, size_px: Vector2) -> void:
	item_id = id
	is_hyp = hyp
	title_text = title
	custom_minimum_size = size_px
	size = size_px
	tooltip_text = desc
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = true
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_right", int(PORT_W - 8.0))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 1)
	var who_l := Label.new()
	who_l.theme_type_variation = UITheme.V_BUBBLE_NAME_AI
	who_l.text = who
	who_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	who_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var when_l := Label.new()
	when_l.theme_type_variation = UITheme.V_MONO_DIM
	when_l.text = when
	when_l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	when_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t := Label.new()
	t.text = title
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t.max_lines_visible = 3
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.size_flags_vertical = Control.SIZE_EXPAND_FILL
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(who_l)
	if when != "":
		v.add_child(when_l)
	v.add_child(t)
	m.add_child(v)
	add_child(m)
	_refresh_style()


func _refresh_style() -> void:
	if flagged:
		theme_type_variation = UITheme.V_BCARD_BAD
	elif is_hyp:
		theme_type_variation = UITheme.V_BCARD_HYP_SEL if selected else UITheme.V_BCARD_HYP
	else:
		theme_type_variation = UITheme.V_BCARD_SEL if selected else UITheme.V_BCARD
	queue_redraw()


func _draw() -> void:
	# the "port": a ring on the right edge you can pull a line from
	var c := Vector2(size.x - PORT_W * 0.5 - 1.0, size.y * 0.5)
	var col := UITheme.ACCENT if (selected or _drop_hover) else UITheme.ACCENT_DIM
	if selected:
		draw_circle(c, 5.0, col)
	else:
		draw_arc(c, 5.0, 0.0, TAU, 20, col, 1.5, true)
	if _drop_hover:
		draw_rect(Rect2(Vector2.ZERO, size), UITheme.ACCENT, false, 2.0)
	elif has_focus():
		draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color(UITheme.TEXT, 0.6), false, 1.0)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT:
			queue_redraw()
		NOTIFICATION_MOUSE_EXIT, NOTIFICATION_DRAG_END:
			_pressing = false
			if _drop_hover:
				_drop_hover = false
				queue_redraw()
			if what == NOTIFICATION_DRAG_END:
				modulate.a = 1.0
		NOTIFICATION_DRAG_BEGIN:
			var d = get_viewport().gui_get_drag_data()
			if d is Dictionary and d.get("id", "") == item_id:
				modulate.a = 0.45


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		if ev.pressed:
			_pressing = true
		elif _pressing:
			_pressing = false
			clicked.emit(self)
			accept_event()
	elif ev.is_action_pressed("ui_accept") and has_focus():
		clicked.emit(self)
		accept_event()


func is_port(at: Vector2) -> bool:
	return at.x >= size.x - PORT_W


## What a drag started at `at` carries (without creating the preview).
func drag_data(at: Vector2) -> Dictionary:
	return {"board": true, "mode": "link" if is_port(at) else "move", "id": item_id, "grab": at}


func _get_drag_data(at: Vector2) -> Variant:
	_pressing = false
	var link := is_port(at)
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if link:
		var dot := Label.new()
		dot.text = "◎"
		dot.add_theme_color_override("font_color", UITheme.ACCENT)
		dot.position = Vector2(-8, -12)
		holder.add_child(dot)
	else:
		var ghost := PanelContainer.new()
		ghost.theme_type_variation = UITheme.V_BCARD_HYP_SEL if is_hyp else UITheme.V_BCARD_SEL
		ghost.custom_minimum_size = Vector2(minf(size.x, 170.0), 0)
		var l := Label.new()
		l.text = title_text
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.max_lines_visible = 2
		ghost.add_child(l)
		ghost.modulate.a = 0.9
		ghost.position = -Vector2(minf(at.x, 150.0), 14)
		holder.add_child(ghost)
	set_drag_preview(holder)
	return drag_data(at)


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	var ok: bool = data is Dictionary and data.get("board", false) and data.get("id", "") != item_id
	if ok != _drop_hover:
		_drop_hover = ok
		queue_redraw()
	return ok


func _drop_data(_at: Vector2, data: Variant) -> void:
	_drop_hover = false
	queue_redraw()
	dropped_on.emit(data.id, item_id)
