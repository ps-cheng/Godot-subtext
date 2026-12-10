class_name CaptureLayer
extends Control
## Capture mode overlay (key C): dims the screen, lets the player drag a
## rectangle and shows the cost while dragging. Turns red (and cannot be
## confirmed) above CaptureRules.MAX_AREA. Also draws the shutter flash after
## any capture (right-click or box). Rules + numbers: CaptureRules.
##
## Mode: begin() -> left-drag -> release emits rect_chosen(rect) and leaves the
## mode; a release under MIN_DRAG keeps the mode (it was a click); right-click,
## Esc or C (handled by main) cancel. While inactive the layer ignores the mouse.

signal rect_chosen(rect: Rect2)
signal cancelled

const DIM := Color(UITheme.INK, 0.32)

var active := false
var dragging := false
## Height kept free at the bottom (set by main: the IRIS zone + the portrait's
## protrusion): the hint stays above it.
var bottom_reserve := 0.0
## True for the frame a screenshot is taken: nothing of the layer is drawn.
var shot_mode := false:
	set(v):
		shot_mode = v
		_hint.visible = active and not v
		_cost.visible = dragging and not v
		queue_redraw()

var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _flash := 0.0
var _flash_rect := Rect2()
var _flash_ok := true
var _hint: Label
var _cost: Label
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hint = Label.new()
	_hint.theme_type_variation = UITheme.V_MONO
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint.visible = false
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.BG, 0.92)
	sb.border_color = UITheme.INVESTIGATION
	sb.set_border_width_all(1)
	sb.set_content_margin_all(8)
	_hint.add_theme_stylebox_override("normal", sb)
	_hint.add_theme_color_override("font_color", UITheme.INVESTIGATION)
	add_child(_hint)
	_cost = Label.new()
	_cost.theme_type_variation = UITheme.V_MONO
	_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost.visible = false
	var cb := StyleBoxFlat.new()
	cb.bg_color = Color(UITheme.BG, 0.9)
	cb.set_content_margin_all(4)
	_cost.add_theme_stylebox_override("normal", cb)
	add_child(_cost)


func refresh_palette() -> void:
	var sb := _hint.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	sb.bg_color = Color(UITheme.BG, 0.92)
	sb.border_color = UITheme.INVESTIGATION
	_hint.add_theme_stylebox_override("normal", sb)
	_hint.add_theme_color_override("font_color", UITheme.INVESTIGATION)
	var cb := _cost.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	cb.bg_color = Color(UITheme.BG, 0.9)
	_cost.add_theme_stylebox_override("normal", cb)
	if dragging:
		_update_cost()
	queue_redraw()


func begin() -> void:
	active = true
	dragging = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_CROSS
	_hint.text = tr("UI_CAPTURE_HINT") % int(round(CaptureRules.MAX_AREA * 100.0))
	_hint.visible = true
	_place_hint()
	queue_redraw()


func end() -> void:
	active = false
	dragging = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	_hint.visible = false
	_cost.visible = false
	queue_redraw()


func cancel() -> void:
	if not active:
		return
	end()
	cancelled.emit()


func current_rect() -> Rect2:
	return Rect2(_from, _to - _from).abs()


## {cost, fraction, oversize, click} of the rect being dragged.
func preview() -> Dictionary:
	var r := current_rect()
	var vp := size
	return {
		"cost": CaptureRules.cost(r, vp),
		"fraction": CaptureRules.area_fraction(r, vp),
		"oversize": CaptureRules.is_oversize(r, vp),
		"click": CaptureRules.is_click(r),
	}


## The hint sits at the bottom (above the IRIS zone), out of the way of the
## header — the most common target; it jumps to the top if the rect reaches it.
func _place_hint() -> void:
	var w := minf(size.x - 24.0, 620.0)
	_hint.size = Vector2(w, 0)
	var h := _hint.get_combined_minimum_size().y
	var bottom := Rect2(Vector2((size.x - w) * 0.5, size.y - bottom_reserve - 16.0 - h), Vector2(w, h))
	if dragging and current_rect().intersects(bottom.grow(8.0)):
		_hint.position = Vector2((size.x - w) * 0.5, 14.0)
	else:
		_hint.position = bottom.position


func _gui_input(ev: InputEvent) -> void:
	if not active:
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed:
			cancel()
		elif ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed:
			dragging = true
			_from = ev.position
			_to = ev.position
			_update_cost()
		elif ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed and dragging:
			_to = ev.position
			dragging = false
			_cost.visible = false
			var r := current_rect()
			if CaptureRules.is_click(r):
				queue_redraw()   # a click, not a rect: stay in capture mode
			else:
				end()
				rect_chosen.emit(r)
		accept_event()
	elif ev is InputEventMouseMotion and dragging:
		_to = ev.position
		_update_cost()
		accept_event()


func _update_cost() -> void:
	_place_hint()
	var p := preview()
	var r := current_rect()
	if p.click:
		_cost.visible = false
	else:
		_cost.visible = true
		if p.oversize:
			_cost.text = tr("UI_CAPTURE_OVER") % [p.fraction * 100.0, int(round(CaptureRules.MAX_AREA * 100.0))]
			_cost.add_theme_color_override("font_color", UITheme.WARN)
		else:
			_cost.text = tr("UI_CAPTURE_COST") % [p.cost, p.fraction * 100.0]
			_cost.add_theme_color_override("font_color", UITheme.INVESTIGATION)
		_cost.size = Vector2.ZERO
		var cs := _cost.get_combined_minimum_size()
		var pos := r.end + Vector2(6, 6)
		if pos.x + cs.x > size.x - 4.0:
			pos.x = r.end.x - cs.x
		if pos.y + cs.y > size.y - 4.0:
			pos.y = r.position.y - cs.y - 6.0
		_cost.position = pos.clamp(Vector2(4, 4), size - cs - Vector2(4, 4))
	queue_redraw()


## Shutter flash over `r` (white = captured, red = miss). Skipped with reduce
## motion (Motion.t == 0); shorter in fast mode.
func flash(r: Rect2, ok: bool) -> void:
	var d := Motion.t(0.45)
	if d <= 0.0:
		return
	_flash_rect = r
	_flash_ok = ok
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_flash, 1.0, 0.0, d).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


func _set_flash(v: float) -> void:
	_flash = v
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _hint != null:
		_place_hint()


func _draw() -> void:
	if shot_mode:
		return
	if active:
		var r := current_rect() if dragging else Rect2()
		var vp := Rect2(Vector2.ZERO, size)
		if r.has_area():
			# dark outside the selection (4 bands), the selection stays clear
			draw_rect(Rect2(0, 0, size.x, r.position.y), DIM)
			draw_rect(Rect2(0, r.end.y, size.x, size.y - r.end.y), DIM)
			draw_rect(Rect2(0, r.position.y, r.position.x, r.size.y), DIM)
			draw_rect(Rect2(r.end.x, r.position.y, size.x - r.end.x, r.size.y), DIM)
			var over := CaptureRules.is_oversize(r, size)
			var col := UITheme.DANGER if over else UITheme.SELECTION
			draw_rect(r, Color(col, 0.10 if not over else 0.16))
			draw_rect(r, Color(col, 0.9), false, 1.5)
			_brackets(r, col, 12.0, 3.0)
		else:
			draw_rect(vp, Color(DIM, DIM.a * 0.6))
	if _flash > 0.0 and _flash_rect.has_area():
		var c := UITheme.LIGHT if _flash_ok else UITheme.WARN
		draw_rect(Rect2(Vector2.ZERO, size), Color(c, 0.10 * _flash))
		draw_rect(_flash_rect, Color(c, 0.55 * _flash))
		# brackets close in on the captured rect (a lens focusing)
		var g := _flash_rect.grow(14.0 * _flash)
		_brackets(g, Color(c, _flash), 16.0, 2.0)


func _brackets(r: Rect2, col: Color, arm: float, w: float) -> void:
	var l := minf(arm, minf(r.size.x, r.size.y) * 0.5)
	for corner in [[r.position, Vector2(1, 1)], [Vector2(r.end.x, r.position.y), Vector2(-1, 1)],
			[Vector2(r.position.x, r.end.y), Vector2(1, -1)], [r.end, Vector2(-1, -1)]]:
		var p: Vector2 = corner[0]
		var s: Vector2 = corner[1]
		draw_line(p, p + Vector2(l * s.x, 0), col, w)
		draw_line(p, p + Vector2(0, l * s.y), col, w)
