class_name FeedbackPopups
extends Control
## Small feedback popups ("-5 Token", 「新線索：…」, 「推論不成立」…) shown NEAR
## what triggered them, instead of one toast line at the bottom of the screen.
## Replaces the old bottom toast. main.gd decides the anchor (see main._toast):
##   mouse-triggered     -> the pointer; when the pointer is on a button, the
##                          button's rect (the popup goes above / below it)
##   keyboard-triggered  -> the related element (selected text, file row, …)
## pop() places the popup next to the anchor without covering it or any of the
## `avoid` rects (main passes the choice list, so feedback never covers the
## IRIS candidate outputs), stacks it on top of popups that are still showing,
## and clamps it to the screen. Each popup rises a few px, holds, fades
## (LIFE seconds in total; reduce motion: no rise / fade, same lifetime).
##
## Full-rect, mouse-transparent layer; main.gd keeps it above the board.

const LIFE := 1.5            # seconds a popup stays (fade included)
const FADE_IN := 0.12
const FADE_OUT := 0.35
const RISE := 8.0            # px the popup floats up while showing
const GAP := 8.0             # anchor -> popup, popup -> popup
const MARGIN := 6.0          # keep this far from the window edges
const MAX_W := 340.0
const POINTER_BOX := Vector2(28, 24)   # area kept clear around the pointer

## Live popups: [{node, rect}] (rect = where it was placed, before the rise).
var _live: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## Feedback is transient: an interrupted viewport layout invalidates its
## anchor and avoid geometry. Dismiss, rather than keep stale offscreen coords.
func _ready() -> void:
	resized.connect(clear)


## Shows `text` near `anchor` (canvas rect; a point = a zero-size rect),
## clear of `anchor` and of every rect in `avoid`. Returns the popup.
func pop(text: String, col: Color, anchor: Rect2, avoid: Array = []) -> Control:
	var p := PanelContainer.new()
	p.name = "Popup"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = UITheme.RAISED # opaque ink/paper; no surface-dependent contrast
	sb.border_color = Color(col, 0.85)
	sb.border_width_left = 3
	sb.set_border_width(SIDE_TOP, 1)
	sb.set_border_width(SIDE_RIGHT, 1)
	sb.set_border_width(SIDE_BOTTOM, 1)
	sb.set_corner_radius_all(UITheme.finish("radius"))
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 4
	sb.content_margin_bottom = 5
	sb.shadow_color = Color(UITheme.INK, 0.16 if UITheme.is_light() else 0.45)
	sb.shadow_size = 4
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.theme_type_variation = UITheme.V_MONO
	l.text = text
	l.add_theme_color_override("font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(l)
	p.set_meta("text", text)
	add_child(p)
	var sz := p.get_combined_minimum_size()
	if sz.x > MAX_W:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = MAX_W - 20.0
		p.size = Vector2.ZERO
		sz = p.get_combined_minimum_size()
	p.size = sz
	var vp := Rect2(Vector2.ZERO, size if size.x > 0.0 else get_viewport_rect().size)
	var taken: Array = _live.map(func(e): return e.rect)
	var r := place(sz, anchor, avoid, taken, vp)
	p.position = r.position
	_live.append({"node": p, "rect": r})
	_animate(p, r)
	return p


## Where a popup of size `sz` goes. Tries, in order: above the anchor
## (horizontally centred on it), below it, right of it, left of it; a spot
## must lie inside vp (minus MARGIN) and not overlap the anchor, `avoid` or a
## `taken` (live popup) rect — when it overlaps a taken rect it steps past it
## (stacking). Falls back to the first spot, clamped.
static func place(sz: Vector2, anchor: Rect2, avoid: Array, taken: Array, vp: Rect2) -> Rect2:
	var inner := vp.grow(-MARGIN)
	var blocked: Array = [anchor.grow(GAP * 0.5)] + avoid.map(func(a: Rect2): return a.grow(2.0))
	var cx := anchor.get_center().x - sz.x * 0.5
	cx = clampf(cx, inner.position.x, maxf(inner.end.x - sz.x, inner.position.x))
	var cy := anchor.get_center().y - sz.y * 0.5
	cy = clampf(cy, inner.position.y, maxf(inner.end.y - sz.y, inner.position.y))
	# [start, step]: step moves the rect past an obstacle in that direction
	var tries := [
		[Vector2(cx, anchor.position.y - GAP - sz.y), Vector2(0, -1)],
		[Vector2(cx, anchor.end.y + GAP), Vector2(0, 1)],
		[Vector2(anchor.end.x + GAP, cy), Vector2(1, 0)],
		[Vector2(anchor.position.x - GAP - sz.x, cy), Vector2(-1, 0)],
	]
	for t in tries:
		var r := Rect2(t[0], sz)
		var step: Vector2 = t[1]
		for guard in 24:
			if not inner.encloses(r):
				break
			var hit = null
			for b in blocked + taken:
				if (b as Rect2).intersects(r):
					hit = b
					break
			if hit == null:
				return r
			# step past the obstacle
			var h: Rect2 = hit
			if step.y < 0.0:
				r.position.y = h.position.y - GAP - sz.y
			elif step.y > 0.0:
				r.position.y = h.end.y + GAP
			elif step.x > 0.0:
				r.position.x = h.end.x + GAP
			else:
				r.position.x = h.position.x - GAP - sz.x
	# fallback: the first spot, clamped; `avoid` (the choices) stays a hard rule,
	# only other popups may be overlapped
	var fb := Rect2(tries[0][0], sz)
	fb.position = fb.position.clamp(inner.position, (inner.end - sz).max(inner.position))
	for a in avoid:
		var ar: Rect2 = (a as Rect2).grow(2.0)
		if ar.intersects(fb):
			fb.position.y = ar.position.y - GAP - sz.y
			if fb.position.y < inner.position.y:
				fb.position.y = minf(ar.end.y + GAP, inner.end.y - sz.y)
	return fb


func _animate(p: Control, r: Rect2) -> void:
	var fi := Motion.t(FADE_IN)
	var fo := Motion.t(FADE_OUT)
	if fi <= 0.0:
		get_tree().create_timer(LIFE).timeout.connect(_drop.bind(p))
		return
	p.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(p, "modulate:a", 1.0, fi)
	tw.tween_property(p, "position:y", r.position.y - RISE, LIFE * 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(p, "modulate:a", 0.0, fo).set_delay(maxf(LIFE - fo, fi))
	tw.chain().tween_callback(_drop.bind(p))


func _drop(p) -> void:   # untyped: may be bound to a popup that clear_in() already freed
	if not is_instance_valid(p):
		_live = _live.filter(func(e): return is_instance_valid(e.node))
		return
	var id: int = p.get_instance_id()
	_live = _live.filter(func(e): return is_instance_valid(e.node) and e.node.get_instance_id() != id)
	p.queue_free()


## Live popups (tests): [{node, rect}].
func live() -> Array:
	return _live.filter(func(e): return is_instance_valid(e.node))


## Text of the newest live popup ("" if none).
func last_text() -> String:
	var l := live()
	return String(l.back().node.get_meta("text", "")) if l.size() > 0 else ""


## Drops the popups that overlap r (new choices appeared under an older popup:
## the choices are never covered).
func clear_in(r: Rect2) -> void:
	for e in _live.duplicate():
		if (e.rect as Rect2).intersects(r):
			_drop(e.node)


func clear() -> void:
	for e in _live:
		if is_instance_valid(e.node):
			e.node.queue_free()
	_live.clear()
