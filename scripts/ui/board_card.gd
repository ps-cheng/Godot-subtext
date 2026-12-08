class_name BoardCard
extends PanelContainer
## Base of every card on the inference board. Owns the interaction and the
## paper look; subclasses (scripts/ui/board/*_card.gd) only build the content.
## Card kinds are picked by BoardCards.create() from the clue data's `kind`.
##
## Interaction (same for every kind):
##   * click / Enter  -> toggles selection (accessibility fallback)
##   * drag the card body onto another card -> connect the two
##   * drag from the ring on the right edge -> pull a thread onto another card
##   * drag the card body onto empty board -> move it
## Drag data: {board: true, mode: "move"|"link", id, grab}
##
## Look: a sheet of paper drawn slightly tilted (per-id, stable) with a soft
## shadow; the content (text) is NOT rotated, so it stays crisp. The push-pin
## and the threads are drawn by BoardCanvas's top layer at pin_point().

signal clicked(card: BoardCard)
signal dropped_on(from_id: String, to_id: String)

const BASE_H := 132.0     # default card height (EvidenceBoard.CARD_H)
const PORT_W := 26.0      # the ring area on the right edge
const PAD := 12.0

var item_id := ""
var kind := "text"
var is_hyp := false
var user_moved := false
var title_text := ""
var data: Dictionary = {}
var tilt := 0.0
var pin_color := BoardStyle.PIN_HYP
var selected := false:
	set(v):
		selected = v
		queue_redraw()
var flagged := false:
	set(v):
		flagged = v
		queue_redraw()

var _stamps: Array = []
var _pressing := false
var _drop_hover := false
var _hover := false


# ---------------------------------------------------------------- for subclasses

## Height of this kind of card at the given width.
func card_height(_w: float) -> float:
	return BASE_H


## Builds the card content (labels, images) from `d`. Override.
func _build(_d: Dictionary) -> void:
	pass


## Paper colour of this kind.
func _paper_color() -> Color:
	return BoardStyle.PAPER


## Extra paper decoration in un-tilted card space (ruled lines, tabs...). Override.
func _draw_paper(_r: Rect2) -> void:
	pass


## Label helper: theme variation (font + size token) with ink colour on paper.
func _ink_label(text: String, variation: StringName, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	if variation != &"":
		l.theme_type_variation = variation
	l.add_theme_color_override("font_color", col)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ---------------------------------------------------------------- setup

## d: normalized card data (see BoardCards.clue_data / hypothesis_data).
func setup(d: Dictionary, width: float) -> void:
	data = d
	item_id = String(d.get("id", ""))
	kind = String(d.get("kind", "text"))
	is_hyp = kind == "hypothesis"
	title_text = String(d.get("title", item_id))
	tilt = BoardStyle.tilt_for(item_id)
	pin_color = BoardStyle.PIN_HYP if is_hyp else BoardStyle.pin_color_for(item_id)
	tooltip_text = String(d.get("desc", ""))
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	clip_contents = false  # the shadow and tilt reach past the rect; labels trim themselves
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = PAD
	sb.content_margin_right = PORT_W + 2.0
	sb.content_margin_top = BoardStyle.PIN_Y + BoardStyle.PIN_R + 3.0
	sb.content_margin_bottom = 8.0
	add_theme_stylebox_override("panel", sb)
	_build(d)
	set_card_width(width)


func set_card_width(w: float) -> void:
	var s := Vector2(w, card_height(w))
	for st in _stamps:
		BoardCards.fit_stamp(st, content_width(w))
	custom_minimum_size = s
	size = s
	pivot_offset = s * 0.5


## Width available to the content at card width w.
func content_width(w: float) -> float:
	return w - PAD - (PORT_W + 2.0)


## Adds a stamp (BoardCards.stamp) that is kept fitted to the card width.
func _add_stamp(parent: Control, text: String, ink: Color, bold := false) -> Label:
	var st := BoardCards.stamp(text, ink, bold)
	_stamps.append(st)
	parent.add_child(st)
	return st.get_child(0)


## Where the push-pin goes (local): top centre, nudged per card.
func pin_point() -> Vector2:
	var dx := (BoardStyle.rand01(item_id, 3) - 0.5) * minf(size.x * 0.25, 40.0)
	return Vector2(size.x * 0.5 + dx, BoardStyle.PIN_Y)


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	var lifted := _hover or selected
	# paper, tilted around the centre; card-local coordinates inside
	draw_set_transform_matrix(Transform2D(tilt, size * 0.5) * Transform2D(0.0, -size * 0.5))
	var paper := StyleBoxFlat.new()
	paper.bg_color = _paper_color()
	if flagged:
		paper.bg_color = paper.bg_color.lerp(BoardStyle.BAD_PAPER, 0.4)
	paper.set_corner_radius_all(2)
	paper.shadow_color = BoardStyle.PAPER_SHADOW
	paper.shadow_size = 10 if lifted else 6
	paper.shadow_offset = Vector2(3, 7) if lifted else Vector2(2, 4)
	paper.anti_aliasing = true
	draw_style_box(paper, r)
	draw_texture_rect(BoardStyle.grain_texture(), r, true, Color(1, 1, 1, 0.07))
	_draw_paper(r)
	# a slightly darker edge, like a sheet's cut
	draw_rect(r, Color(0, 0, 0, 0.18), false, 1.0, true)
	if flagged or selected or _drop_hover:
		var o := StyleBoxFlat.new()
		o.draw_center = false
		o.set_border_width_all(2)
		if flagged:
			o.border_color = BoardStyle.BAD
		elif _drop_hover:
			o.border_color = BoardStyle.THREAD
		else:
			o.border_color = BoardStyle.SELECT
		o.set_corner_radius_all(3)
		o.set_expand_margin_all(3)
		o.anti_aliasing = true
		draw_style_box(o, r)
	draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_port(r)
	if has_focus() and not selected:
		draw_dashed_line(Vector2(4, size.y + 5), Vector2(size.x - 4, size.y + 5), Color(BoardStyle.SELECT, 0.8), 1.5, 4.0)


## Centre of the ring (local).
func port_center() -> Vector2:
	return Vector2(size.x - PORT_W * 0.5 - 1.0, size.y * 0.5)


## The ring (eyelet) on the right edge you pull a thread from.
func _draw_port(_r: Rect2) -> void:
	var p := port_center()
	var hot := selected or _drop_hover or _hover
	var col := BoardStyle.THREAD if hot else BoardStyle.INK_SOFT
	draw_circle(p + Vector2(0.8, 1.2), 6.0, Color(0, 0, 0, 0.25), false, 2.0, true)
	draw_circle(p, 6.0, col, false, 2.0, true)
	if selected:
		draw_circle(p, 2.6, col, true, -1.0, true)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_FOCUS_ENTER, NOTIFICATION_FOCUS_EXIT:
			queue_redraw()
		NOTIFICATION_MOUSE_ENTER:
			_hover = true
			queue_redraw()
		NOTIFICATION_MOUSE_EXIT, NOTIFICATION_DRAG_END:
			_pressing = false
			_hover = false
			_drop_hover = false
			queue_redraw()
			if what == NOTIFICATION_DRAG_END:
				modulate.a = 1.0
		NOTIFICATION_DRAG_BEGIN:
			var d = get_viewport().gui_get_drag_data()
			if d is Dictionary and d.get("id", "") == item_id and d.get("mode", "") == "move":
				modulate.a = 0.45


# ---------------------------------------------------------------- input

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
		# the thread's loose end: a pin in hand (the thread itself is drawn by the canvas)
		var pin := Control.new()
		pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pin.draw.connect(func(): BoardStyle.draw_pin(pin, Vector2.ZERO, pin_color))
		holder.add_child(pin)
	else:
		var ghost := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = _paper_color()
		sb.shadow_color = BoardStyle.PAPER_SHADOW
		sb.shadow_size = 10
		sb.shadow_offset = Vector2(4, 8)
		sb.set_content_margin_all(10)
		ghost.add_theme_stylebox_override("panel", sb)
		ghost.custom_minimum_size = Vector2(minf(size.x, 170.0), 0)
		var l := _ink_label(title_text, &"", BoardStyle.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.max_lines_visible = 2
		ghost.add_child(l)
		ghost.modulate.a = 0.92
		ghost.rotation = tilt + deg_to_rad(2.0)
		ghost.position = -Vector2(minf(at.x, 150.0), 14)
		holder.add_child(ghost)
	set_drag_preview(holder)
	return drag_data(at)


func _can_drop_data(_at: Vector2, d: Variant) -> bool:
	var ok: bool = d is Dictionary and d.get("board", false) and d.get("id", "") != item_id
	if ok != _drop_hover:
		_drop_hover = ok
		queue_redraw()
	return ok


func _drop_data(_at: Vector2, d: Variant) -> void:
	_drop_hover = false
	queue_redraw()
	dropped_on.emit(d.id, item_id)
