class_name AiAvatar
extends Control
## Avatar of an AI speaker in the thought box: cold and geometric, never the
## round letter disc of the human avatars (Avatar).
##   shape "hex"     — IRIS: a hexagon with an aperture (ring + pupil + ticks)
##   shape "diamond" — another AI (reserved for the hint agent): a rotated
##                      square with a horizontal slit
## `image` (optional Texture2D) is drawn inside the shape instead of the glyph,
## e.g. a portrait for another AI. Add a shape: one more branch in _draw().
## The thought box swaps shape / colour / image at runtime (ThoughtBox.set_speaker).
## Clickable: emits `pressed`.
## `color` = the speaker's colour (IRIS: the mood); `pulse` (0..1) draws an
## expanding outline when a new thought appears (animated through Motion).

signal pressed

const SHAPES := ["hex", "diamond"]

var shape := "hex":
	set(v):
		shape = v if SHAPES.has(v) else "hex"
		queue_redraw()
var image: Texture2D = null:
	set(v):
		image = v
		queue_redraw()
var color := UITheme.ACCENT:
	set(v):
		color = v
		queue_redraw()
var diameter := 40.0:
	set(v):
		diameter = v
		custom_minimum_size = Vector2(v, v)
		size = Vector2(v, v)
		queue_redraw()
var pulse := 0.0:
	set(v):
		pulse = v
		queue_redraw()

var _hover := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	custom_minimum_size = Vector2(diameter, diameter)
	mouse_entered.connect(func(): _hover = true; queue_redraw())
	mouse_exited.connect(func(): _hover = false; queue_redraw())


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()


## Regular polygon with n corners, first corner at the top (+rot).
static func poly(c: Vector2, r: float, n: int, rot := 0.0) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := rot + TAU * i / float(n) - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


func _outline(pts: PackedVector2Array, col: Color, w: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, col, w, true)


func _draw() -> void:
	var c := size * 0.5
	var r := diameter * 0.5 - 1.0
	var n := 6 if shape == "hex" else 4
	if pulse > 0.0:
		_outline(poly(c, r * (1.0 + 0.45 * pulse), n), Color(color, 0.55 * (1.0 - pulse)), 1.5)
	var outer := poly(c, r, n)
	draw_colored_polygon(outer, Color("0a1517"))
	if image != null:
		var side := r * 1.15
		draw_texture_rect(image, Rect2(c - Vector2(side, side) * 0.5, Vector2(side, side)), false)
		_outline(outer, Color(color, 1.0 if _hover else 0.85), 1.5)
		return
	_outline(outer, Color(color, 1.0 if _hover else 0.85), 1.5)
	match shape:
		"diamond":
			_outline(poly(c, r * 0.58, 4), Color(color, 0.3), 1.0)
			# a horizontal slit: an eye that is not quite open
			draw_line(c + Vector2(-r * 0.42, 0), c + Vector2(r * 0.42, 0), Color(color, 0.95), 2.0, true)
			draw_circle(c, r * 0.08, color)
		_:
			_outline(poly(c, r * 0.62, 6, PI / 6.0), Color(color, 0.3), 1.0)
			# aperture: a ring and a pupil, with two horizontal ticks (a "lens")
			draw_arc(c, r * 0.27, 0.0, TAU, 32, Color(color, 0.95), 1.5, true)
			draw_circle(c, r * 0.1, color)
			var t := r * 0.62
			draw_line(c + Vector2(-t, 0), c + Vector2(-r * 0.36, 0), Color(color, 0.5), 1.0, true)
			draw_line(c + Vector2(r * 0.36, 0), c + Vector2(t, 0), Color(color, 0.5), 1.0, true)
