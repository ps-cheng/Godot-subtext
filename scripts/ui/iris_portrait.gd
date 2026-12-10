class_name IrisPortrait
extends Control
## The hexagon-framed portrait in the IRIS zone (ThoughtBox). Pointy-top
## hexagon; the control's rect is the hexagon's bounding box (w = h * HEX_ASPECT).
##
## IRIS (shape "iris") is the mascot: a flower-headed humanoid whose head is an
## iris flower — the petals work like a camera aperture around one eye. The
## placeholder is drawn in code in the art direction's style: thick dark
## outlines, flat colours + ONE shadow tone (cel shading: shape minus itself
## shifted towards the light), colourful against the cold UI.
##
## States (`state`): neutral, thinking (petals slowly rotate), happy, uneasy
## (petals half closed, heavy lid), glitch (sliced / shifted bands), sleep
## (standby: petals drooping, eye closed, a small "z"; static). ThoughtBox
## picks the state from iris_mood and from what the zone is doing.
##
## Swappable art: if assets/iris/<state>.png exists it is drawn instead of the
## procedural figure; a missing state falls back to neutral.png, then to the
## procedural figure. Recommended: 866 x 1000 px (the hexagon's aspect,
## 0.866 : 1), face around 40 % from the top, TRANSPARENT background.
## Pop-out (art with transparency): the character is drawn ART_SCALE x the
## hexagon, its bottom ART_DROP x h below the hexagon's bottom. Below ART_CUT
## (fraction of the height, where the lower slanted edges start) it is clipped
## to the hexagon; above it, it is NOT clipped and drawn OVER the frame — the
## flower head pokes out of the frame (petals / stamens over the border), kept
## inside overflow_rect() (ThoughtBox.geometry reserves that space).
## Opaque art (no alpha) is drawn clipped to the hexagon ("cover" fit).
## tools/key_portrait_bg.py removes a flat dark background from opaque art.
##
## Another AI (hint agent, ThoughtBox.set_speaker) uses shape "hex"/"diamond"
## (a cold geometric glyph in its colour), "lycoris" (the hint agent LYCORIS:
## a procedural spider-lily-headed figure in an old grey suit), or art: an
## `image` (Texture2D) or an `art_folder` with <state>.png files (same rules
## as assets/iris: missing state -> neutral.png -> procedural). Drawn the same
## way (pop-out). Clickable inside the hexagon: emits `pressed`.

signal pressed

const HEX_ASPECT := 0.8660254
const SHAPES := ["iris", "hex", "diamond", "lycoris"]
const STATES := ["neutral", "thinking", "happy", "uneasy", "glitch", "sleep"]
## Pop-out art geometry (see the class comment), as fractions of the hexagon.
const ART_SCALE := 1.16      # art size / hexagon size
const ART_DROP := 0.05       # art bottom below the hexagon's bottom (x height)
const ART_CUT := 0.75        # above this (x height from the top) the art is not clipped
const ART_PAD_X := 0.03      # the overflow may reach this far (x width) beside the hexagon
## false = always clip art to the hexagon (the old look).
var pop_art := true
## Folder of the optional art (<state>.png). A static var so tests can point it elsewhere.
static var art_dir := "res://assets/iris"

# ---- palette of the mascot (colourful on purpose; the UI stays cold)
const INK := Color("151022")          # outline
static var BG_A: Color:
	get: return UITheme.AI_BUBBLE    # equipment, not illustration pigment
const BG_B := Color("15303a")         # flat disc behind the head
const PETAL := Color("8b5cf6")        # front petals (falls)
const PETAL_SH := Color("5b34b8")
const PETAL_BACK := Color("b9a0ff")   # back petals (standards)
const PETAL_BACK_SH := Color("8a6fe0")
const BEARD := Color("ffcf3a")        # the yellow stripe of an iris fall
const EYE_WHITE := Color("f4f1ff")
const EYE_WHITE_SH := Color("c9c0ea")
const EYE_IRIS := Color("ffb627")
const EYE_PUPIL := Color("151022")
const EYE_GLINT := Color("7ff0ff")
const STEM := Color("49c46a")
const STEM_SH := Color("2e8a4a")
const SHIRT := Color("f2eee4")
const SHIRT_SH := Color("c4bcaa")
const JACKET := Color("2f6fdb")
const JACKET_SH := Color("214fa3")
const LANYARD := Color("ff6b5a")
const BLUSH := Color("ff8fb1")
const GLITCH_A := Color("ff3df2", 0.55)
const GLITCH_B := Color("3dfcff", 0.55)
# ---- LYCORIS (hint agent): spider lily head, old charcoal suit, no leaves
const LY_BG := Color("26141a")
const LY_PETAL := Color("d8434e")
const LY_PETAL_SH := Color("9c2533")
const LY_STAMEN := Color("e86a6f")
const LY_ANTHER := Color("f2b134")
const LY_SUIT := Color("4a4f5a")
const LY_SUIT_SH := Color("33373f")
const LY_TIE := Color("7a1d28")
const LY_STEM := Color("3f7a4c")
const LY_STEM_SH := Color("2b5636")
const LY_EYE := Color("e9d9b0")
const LY_MONOCLE := Color("c9a25a")

var shape := "iris":
	set(v):
		shape = v if SHAPES.has(v) else "iris"
		_update_process()
		queue_redraw()
var image: Texture2D = null:
	set(v):
		image = v
		_update_process()
		queue_redraw()
## Folder with <state>.png art for a non-IRIS shape ("" = none).
var art_folder := "":
	set(v):
		art_folder = v
		_update_process()
		queue_redraw()
## Frame colour (the speaker's colour; IRIS: the mood).
var color := UITheme.ACCENT:
	set(v):
		color = v
		queue_redraw()
var state := "neutral":
	set(v):
		state = v if STATES.has(v) else "neutral"
		_update_process()
		queue_redraw()
## 0..1: an expanding outline when a new thought appears (animated via Motion).
var pulse := 0.0:
	set(v):
		pulse = v
		queue_redraw()

var _hover := false
var _t := 0.0
var _rot := 0.0                 # petal rotation (thinking)
var _blink := 0.0               # > 0 while blinking
var _next_blink := 3.0
var _glitch_seed := 0
var _glitch_t := 0.0
var _art := {}                  # state -> Texture2D or null (cache)
var _alpha := {}                # texture instance id -> has transparency (cache)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	focus_mode = Control.FOCUS_NONE
	mouse_entered.connect(func(): _hover = true; queue_redraw())
	mouse_exited.connect(func(): _hover = false; queue_redraw())
	resized.connect(queue_redraw)


func _ready() -> void:
	_update_process()


func _has_point(p: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(p, hex_points(Rect2(Vector2.ZERO, size)))


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		pressed.emit()
		accept_event()


## Pointy-top hexagon inside r (top, upper-right, lower-right, bottom, lower-left, upper-left).
static func hex_points(r: Rect2) -> PackedVector2Array:
	var cx := r.position.x + r.size.x * 0.5
	var y0 := r.position.y
	var h := r.size.y
	return PackedVector2Array([
		Vector2(cx, y0), Vector2(r.end.x, y0 + h * 0.25), Vector2(r.end.x, y0 + h * 0.75),
		Vector2(cx, r.end.y), Vector2(r.position.x, y0 + h * 0.75), Vector2(r.position.x, y0 + h * 0.25),
	])


## Where pop-out art is drawn for a hexagon rect r (bigger than r, bottom-anchored).
static func art_rect(r: Rect2) -> Rect2:
	var w := r.size.x * ART_SCALE
	var h := r.size.y * ART_SCALE
	return Rect2(r.position.x + (r.size.x - w) * 0.5, r.end.y + r.size.y * ART_DROP - h, w, h)


## The part of pop-out art drawn unclipped (above the cut): everything the
## character may cover outside the hexagon lies inside this rect.
static func overflow_rect(r: Rect2) -> Rect2:
	var a := art_rect(r)
	var pad := r.size.x * ART_PAD_X
	var top := minf(a.position.y, r.position.y)
	return Rect2(r.position.x - pad, top, r.size.x + pad * 2.0, r.position.y + r.size.y * ART_CUT - top)


## Does the texture have transparent pixels (pop-out) or is it opaque (clip)?
func has_alpha(tex: Texture2D) -> bool:
	if tex == null:
		return false
	var k := tex.get_instance_id()
	if not _alpha.has(k):
		var img := tex.get_image()
		_alpha[k] = img != null and not img.is_empty() and img.detect_alpha() != Image.ALPHA_NONE
	return _alpha[k]


## True when the current art pops out of the frame.
func pops_out() -> bool:
	var tex := current_art()
	return pop_art and tex != null and has_alpha(tex)


## The art file for a state, or null (procedural). Cached; a missing state
## falls back to neutral.png.
func art_for(st: String, folder := "") -> Texture2D:
	if folder == "":
		folder = art_dir
	var key := "%s|%s" % [folder, st]
	if _art.has(key):
		return _art[key]
	var tex: Texture2D = null
	for name in [st, "neutral"]:
		var p := "%s/%s.png" % [folder, name]
		if ResourceLoader.exists(p) or FileAccess.file_exists(p):
			tex = ImageClueCard.load_texture(p)
			if tex != null:
				break
	_art[key] = tex
	return tex


## The art drawn for the current shape/state, or null (procedural).
func current_art() -> Texture2D:
	if image != null:
		return image
	if shape == "iris":
		return art_for(state)
	if art_folder != "":
		return art_for(state, art_folder)
	return null


# ---------------------------------------------------------------- animation

func _animated() -> bool:
	if Motion.reduced() or not is_visible_in_tree():
		return false
	if shape == "lycoris":
		return current_art() == null and state == "thinking"
	return shape == "iris" and image == null


func _update_process() -> void:
	set_process(_animated())


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED:
		_update_process()


func _process(delta: float) -> void:
	if not _animated():
		set_process(false)
		return
	_t += delta
	var dirty := false
	if state == "thinking":
		_rot += delta * 0.9
		dirty = true
	if state == "glitch":
		_glitch_t -= delta
		if _glitch_t <= 0.0:
			_glitch_seed += 1
			_glitch_t = randf_range(0.06, 0.22)
			dirty = true
	if state != "glitch" and state != "happy" and state != "sleep":
		_next_blink -= delta
		if _next_blink <= 0.0:
			_blink = 0.14
			_next_blink = randf_range(3.0, 6.5)
		if _blink > 0.0:
			_blink -= delta
			dirty = true
	if dirty:
		queue_redraw()


# ---------------------------------------------------------------- drawing

func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	if r.size.y < 8.0:
		return
	var hexp := hex_points(r)
	var c := color
	if pulse > 0.0:
		var g := r.grow(r.size.y * 0.18 * pulse)
		_loop(hex_points(g), Color(c, 0.6 * (1.0 - pulse)), 2.0)
	draw_colored_polygon(hexp, BG_A)
	var tex: Texture2D = current_art()
	var pop := pop_art and tex != null and has_alpha(tex)
	if pop:
		_draw_art_lower(tex, hexp, r)
		if state == "glitch":
			_draw_glitch_bars(r, hexp)
	elif tex != null:
		_draw_tex_in_hex(tex, hexp, r)
		if state == "glitch":
			_draw_glitch_bars(r, hexp)
	elif shape == "iris":
		_draw_iris(r, hexp)
	elif shape == "lycoris":
		_draw_lycoris(r, hexp)
	else:
		_draw_glyph(r)
	# frame: inner glow + line in the speaker colour
	var inner := Geometry2D.offset_polygon(hexp, -3.0, Geometry2D.JOIN_MITER)
	if inner.size() > 0:
		_loop(inner[0], Color(c, 0.10), 5.0)
	_loop(hexp, Color(c, 1.0 if _hover else 0.85), 2.0)
	if pop:
		_draw_art_upper(tex, r)


## Pop-out art, the part below the cut: clipped to the hexagon (under the frame).
func _draw_art_lower(tex: Texture2D, hexp: PackedVector2Array, r: Rect2) -> void:
	var a := art_rect(r)
	var cut := r.position.y + r.size.y * ART_CUT
	var below := PackedVector2Array([Vector2(a.position.x - 4, cut), Vector2(a.end.x + 4, cut), Vector2(a.end.x + 4, a.end.y + 4), Vector2(a.position.x - 4, a.end.y + 4)])
	for poly in Geometry2D.intersect_polygons(hexp, below):
		var uvs := PackedVector2Array()
		for p in poly:
			uvs.append((p - a.position) / a.size)
		draw_colored_polygon(poly, Color.WHITE, uvs, tex)


## Pop-out art, the part above the cut: NOT clipped to the hexagon, drawn over
## the frame (only inside overflow_rect).
func _draw_art_upper(tex: Texture2D, r: Rect2) -> void:
	var a := art_rect(r)
	var o := overflow_rect(r).intersection(a)
	if not o.has_area():
		return
	var ts := tex.get_size()
	var src := Rect2((o.position - a.position) / a.size * ts, o.size / a.size * ts)
	draw_texture_rect_region(tex, o, src)


func _loop(pts: PackedVector2Array, col: Color, w: float) -> void:
	var closed := pts.duplicate()
	closed.append(pts[0])
	draw_polyline(closed, col, w, true)


## Texture clipped to the hexagon, "cover" fit, centred.
func _draw_tex_in_hex(tex: Texture2D, hexp: PackedVector2Array, r: Rect2) -> void:
	var ts := tex.get_size()
	if ts.x <= 0 or ts.y <= 0:
		return
	var k := maxf(r.size.x / ts.x, r.size.y / ts.y)
	var shown := r.size / (ts * k)            # visible fraction of the texture
	var off := (Vector2.ONE - shown) * 0.5
	var uvs := PackedVector2Array()
	for p in hexp:
		uvs.append(off + (p - r.position) / r.size * shown)
	draw_colored_polygon(hexp, Color.WHITE, uvs, tex)


## Another AI: a cold geometric glyph in its colour.
func _draw_glyph(r: Rect2) -> void:
	var cc := r.get_center()
	var rad := r.size.x * 0.34
	var c := color
	if shape == "diamond":
		var d := _ngon(cc, rad, 4, 0.0)
		draw_colored_polygon(d, Color(c, 0.08))
		_loop(d, Color(c, 0.9), 2.0)
		_loop(_ngon(cc, rad * 0.58, 4, 0.0), Color(c, 0.3), 1.0)
		draw_line(cc + Vector2(-rad * 0.42, 0), cc + Vector2(rad * 0.42, 0), Color(c, 0.95), 3.0, true)
		draw_circle(cc, rad * 0.08, c)
	else:
		_loop(_ngon(cc, rad, 6, PI / 6.0), Color(c, 0.5), 1.5)
		draw_arc(cc, rad * 0.3, 0.0, TAU, 40, Color(c, 0.95), 2.0, true)
		draw_circle(cc, rad * 0.11, c)


static func _ngon(c: Vector2, rad: float, n: int, rot: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := rot + TAU * i / float(n) - PI * 0.5
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	return pts


# ---- the procedural LYCORIS (hint agent)

## A spider-lily-headed figure: six thin recurved red petals, long stamens
## with gold anthers, one heavy-lidded eye behind a brass monocle; a leafless
## stem (lycoris flowers and leaves never meet); an old charcoal suit, a narrow
## wine tie, an old-style badge. Same cel style as IRIS.
func _draw_lycoris(r: Rect2, hexp: PackedVector2Array) -> void:
	var w := r.size.x
	var h := r.size.y
	var ol := maxf(2.0, h * 0.013)
	var k := h * 0.024
	var cx := w * 0.5
	var hc := Vector2(cx, h * 0.4)
	_fill_clipped(_circle(hc, h * 0.34, 40), LY_BG, hexp)
	draw_arc(hc, h * 0.37, 0.0, TAU, 64, Color(color, 0.22), 1.0, true)
	# -- body: old suit, shirt, narrow tie, badge
	var neck_y := h * 0.7
	var body := PackedVector2Array([
		Vector2(cx - h * 0.09, neck_y), Vector2(cx + h * 0.09, neck_y),
		Vector2(cx + h * 0.26, neck_y + h * 0.05), Vector2(cx + h * 0.37, neck_y + h * 0.13),
		Vector2(cx + h * 0.43, neck_y + h * 0.23), Vector2(cx + h * 0.45, h + 4),
		Vector2(cx - h * 0.45, h + 4), Vector2(cx - h * 0.43, neck_y + h * 0.23),
		Vector2(cx - h * 0.37, neck_y + h * 0.13), Vector2(cx - h * 0.26, neck_y + h * 0.05),
	])
	_shape(body, LY_SUIT, LY_SUIT_SH, ol, k, hexp)
	var shirt := PackedVector2Array([
		Vector2(cx - h * 0.07, neck_y + h * 0.005), Vector2(cx + h * 0.07, neck_y + h * 0.005),
		Vector2(cx + h * 0.03, h + 4), Vector2(cx - h * 0.03, h + 4),
	])
	_shape(shirt, SHIRT, SHIRT_SH, ol, k * 0.6, hexp)
	var tie := PackedVector2Array([
		Vector2(cx - h * 0.018, neck_y + h * 0.02), Vector2(cx + h * 0.018, neck_y + h * 0.02),
		Vector2(cx + h * 0.024, neck_y + h * 0.2), Vector2(cx, neck_y + h * 0.235), Vector2(cx - h * 0.024, neck_y + h * 0.2),
	])
	_shape(tie, LY_TIE, Color(LY_TIE, 1.0).darkened(0.3), ol * 0.8, k * 0.4, hexp)
	# lapels
	for sgn in [-1.0, 1.0]:
		var lap := PackedVector2Array([
			Vector2(cx + sgn * h * 0.075, neck_y + h * 0.01), Vector2(cx + sgn * h * 0.15, neck_y + h * 0.04),
			Vector2(cx + sgn * h * 0.06, neck_y + h * 0.24),
		])
		_shape(lap, LY_SUIT_SH, LY_SUIT_SH, ol * 0.8, 0.0, hexp)
	# old badge clipped to the breast pocket, a red stripe, no lanyard
	var bx := cx - h * 0.27
	var by := neck_y + h * 0.15
	var bw := h * 0.085
	var badge := PackedVector2Array([Vector2(bx, by), Vector2(bx + bw, by), Vector2(bx + bw, by + bw * 1.1), Vector2(bx, by + bw * 1.1)])
	_shape(badge, SHIRT, SHIRT_SH, ol * 0.8, k * 0.3, hexp)
	_fill_clipped(PackedVector2Array([Vector2(bx, by + bw * 0.25), Vector2(bx + bw, by + bw * 0.25), Vector2(bx + bw, by + bw * 0.42), Vector2(bx, by + bw * 0.42)]), LY_PETAL, hexp)
	_outline_clipped(badge, INK, ol * 0.8, hexp)
	# -- leafless stem
	var stem := PackedVector2Array([
		Vector2(cx - h * 0.02, hc.y + h * 0.1), Vector2(cx + h * 0.02, hc.y + h * 0.1),
		Vector2(cx + h * 0.028, neck_y + h * 0.02), Vector2(cx - h * 0.028, neck_y + h * 0.02),
	])
	_shape(stem, LY_STEM, LY_STEM_SH, ol, k * 0.5, hexp)
	# -- head: stamens behind, six recurved petals, the eye + monocle
	var er := h * 0.07
	var sway := sin(_t * 1.6) * 0.06 if state == "thinking" and not Motion.reduced() else 0.0
	var droop := 0.18 if state == "sleep" else 0.0
	for i in 6:
		var a := -PI * 0.5 + TAU * i / 6.0 + PI / 6.0 + sway
		var d := Vector2(cos(a), sin(a))
		var up := Vector2(d.x * 0.85, d.y - 0.55 + droop).normalized()
		var base := hc + d * er * 0.6
		var tip := hc + up * h * (0.31 - droop * 0.2)
		var ctrl := base + d * h * 0.18
		var pts := PackedVector2Array()
		for j in 13:
			var t := j / 12.0
			pts.append(base.lerp(ctrl, t).lerp(ctrl.lerp(tip, t), t))
		for seg in Geometry2D.intersect_polyline_with_polygon(pts, hexp):
			draw_polyline(seg, INK, ol * 1.9, true)
			draw_polyline(seg, LY_STAMEN, ol * 0.9, true)
		_fill_clipped(_circle(tip, h * 0.017, 10), INK, hexp)
		_fill_clipped(_circle(tip, h * 0.012, 10), LY_ANTHER, hexp)
	for i in 6:
		var a := -PI * 0.5 + TAU * i / 6.0 + sway * 0.5
		_lily_petal(hc, a, er * 0.8, h * 0.19 * (1.0 - droop * 0.3), h * 0.05, droop, ol, k, hexp)
	_draw_lycoris_eye(hc, er, ol, hexp)


## One recurved petal: narrow, curving sideways, the tip curling back.
func _lily_petal(hc: Vector2, a: float, base_r: float, length: float, width: float, droop: float, ol: float, k: float, mask: PackedVector2Array) -> void:
	var d := Vector2(cos(a), sin(a))
	var nrm := Vector2(-d.y, d.x)
	var base := hc + d * base_r
	var spine := PackedVector2Array()
	var n := 14
	for j in n + 1:
		var t := float(j) / n
		var curl := sin(t * PI * 0.9) * 0.22 + (0.0 if t < 0.7 else (t - 0.7) * 0.9)
		spine.append(base + d * length * t + nrm * length * curl + Vector2(0, length * droop * t * t))
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for j in spine.size():
		var t := float(j) / n
		var dir := (spine[mini(j + 1, n)] - spine[maxi(j - 1, 0)]).normalized()
		var side := Vector2(-dir.y, dir.x)
		var wv := width * 0.5 * pow(sin(PI * minf(t * 1.1, 1.0)), 0.6) * (1.0 - t * 0.35)
		left.append(spine[j] + side * wv)
		right.append(spine[j] - side * wv)
	right.reverse()
	var poly := left + right
	_shape(poly, LY_PETAL, LY_PETAL_SH, ol * 0.9, k * 0.5, mask)
	var mid := spine.slice(2, n - 1)
	for seg in Geometry2D.intersect_polyline_with_polygon(mid, mask):
		draw_polyline(seg, Color(LY_PETAL_SH, 0.9), maxf(1.0, ol * 0.5), true)


## Heavy-lidded eye (old, patient) behind a brass monocle with a chain.
func _draw_lycoris_eye(hc: Vector2, er: float, ol: float, mask: PackedVector2Array) -> void:
	var eye := _circle(hc, er, 32)
	_shape(eye, LY_EYE, Color(LY_EYE).darkened(0.25), ol, er * 0.12, mask)
	if state == "sleep":
		_line_clipped(hc + Vector2(-er * 0.65, er * 0.1), hc + Vector2(er * 0.65, er * 0.1), INK, ol * 1.2, mask)
	elif state == "happy":
		var pts := PackedVector2Array()
		for j in 13:
			var t := PI + PI * j / 12.0
			pts.append(hc + Vector2(cos(t) * er * 0.6, sin(t) * er * 0.5 + er * 0.25))
		for seg in Geometry2D.intersect_polyline_with_polygon(pts, mask):
			draw_polyline(seg, INK, ol * 1.3, true)
	else:
		var look := Vector2(0.25, -0.25) if state == "thinking" else Vector2(0.0, 0.08)
		var ic := hc + look * er
		_fill_clipped(_circle(ic, er * 0.55, 24), LY_PETAL_SH, mask)
		_fill_clipped(_circle(ic, er * 0.26, 16), EYE_PUPIL, mask)
		_fill_clipped(_circle(ic + Vector2(-er * 0.2, -er * 0.2), er * 0.11, 10), Color(1, 1, 1, 0.85), mask)
		# heavy lid: the top ~40 % of the eye covered
		var cut := -er * 0.2
		var lid := PackedVector2Array([hc + Vector2(-er - 2, -er - 2), hc + Vector2(er + 2, -er - 2), hc + Vector2(er + 2, cut), hc + Vector2(-er - 2, cut)])
		for m in Geometry2D.intersect_polygons(_circle(hc, er + ol * 0.3, 32), lid):
			_fill_clipped(m, LY_PETAL_SH, mask)
		var half := sqrt(maxf(er * er - cut * cut, 0.0))
		_line_clipped(hc + Vector2(-half, cut), hc + Vector2(half, cut), INK, ol, mask)
		_outline_clipped(eye, INK, ol, mask)
	# monocle (right eye side) + chain
	var mc := hc + Vector2(er * 0.15, er * 0.05)
	var ring := _circle(mc, er * 1.22, 36)
	var closed := ring.duplicate()
	closed.append(ring[0])
	for seg in Geometry2D.intersect_polyline_with_polygon(closed, mask):
		draw_polyline(seg, INK, ol * 1.8, true)
		draw_polyline(seg, LY_MONOCLE, ol * 0.9, true)
	var chain := PackedVector2Array()
	var c0 := mc + Vector2(er * 1.1, er * 0.5)
	for j in 9:
		var t := j / 8.0
		chain.append(c0 + Vector2(er * 0.9 * t, er * 3.2 * t * t + er * 0.6 * t))
	for seg in Geometry2D.intersect_polyline_with_polygon(chain, mask):
		draw_polyline(seg, LY_MONOCLE, maxf(1.0, ol * 0.6), true)


# ---- the procedural IRIS mascot

## Glitch: the figure is drawn in horizontal bands, each shifted sideways.
func _draw_iris(r: Rect2, hexp: PackedVector2Array) -> void:
	var h := r.size.y
	# background: flat disc behind the head + a thin ring in the frame colour
	var head_c := Vector2(r.size.x * 0.5, h * 0.4)
	_fill_clipped(_circle(head_c, h * 0.34, 40), BG_B, hexp)
	draw_arc(head_c, h * 0.37, 0.0, TAU, 64, Color(color, 0.22), 1.0, true)
	if state != "glitch":
		_draw_figure(Vector2.ZERO, hexp)
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _glitch_seed if not Motion.reduced() else 7
	var y := 0.0
	while y < h:
		var bh := rng.randf_range(h * 0.1, h * 0.28)
		var band := PackedVector2Array([Vector2(-4, y), Vector2(r.size.x + 4, y), Vector2(r.size.x + 4, y + bh), Vector2(-4, y + bh)])
		var dx := 0.0 if rng.randf() < 0.4 else rng.randf_range(-0.06, 0.06) * r.size.x
		for m in Geometry2D.intersect_polygons(hexp, band):
			_draw_figure(Vector2(dx, 0), m)
		y += bh
	_draw_glitch_bars(r, hexp)


func _draw_glitch_bars(r: Rect2, hexp: PackedVector2Array) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = (_glitch_seed if not Motion.reduced() else 7) * 31 + 5
	for i in 4:
		var y := rng.randf_range(0.1, 0.9) * r.size.y
		var bar := PackedVector2Array([Vector2(0, y), Vector2(r.size.x, y), Vector2(r.size.x, y + 2.0 + rng.randf() * 3.0), Vector2(0, y + 2.0 + rng.randf() * 3.0)])
		var col := GLITCH_A if i % 2 == 0 else GLITCH_B
		for m in Geometry2D.intersect_polygons(hexp, bar):
			draw_colored_polygon(m, col)


## The whole figure, translated by off and clipped to mask.
func _draw_figure(off: Vector2, mask: PackedVector2Array) -> void:
	var w := size.x
	var h := size.y
	var ol := maxf(2.0, h * 0.013)
	var k := h * 0.024           # shadow offset (light from the upper left)
	var cx := w * 0.5 + off.x
	# -- body: jacket shoulders, shirt, lanyard + badge
	var neck_y := h * 0.7
	var body := PackedVector2Array([
		Vector2(cx - h * 0.09, neck_y), Vector2(cx + h * 0.09, neck_y),
		Vector2(cx + h * 0.27, neck_y + h * 0.05), Vector2(cx + h * 0.38, neck_y + h * 0.12),
		Vector2(cx + h * 0.44, neck_y + h * 0.22), Vector2(cx + h * 0.46, h + 4),
		Vector2(cx - h * 0.46, h + 4), Vector2(cx - h * 0.44, neck_y + h * 0.22),
		Vector2(cx - h * 0.38, neck_y + h * 0.12), Vector2(cx - h * 0.27, neck_y + h * 0.05),
	])
	_shape(body, JACKET, JACKET_SH, ol, k, mask)
	var shirt := PackedVector2Array([
		Vector2(cx - h * 0.075, neck_y + h * 0.005), Vector2(cx + h * 0.075, neck_y + h * 0.005),
		Vector2(cx + h * 0.035, h + 4), Vector2(cx - h * 0.035, h + 4),
	])
	_shape(shirt, SHIRT, SHIRT_SH, ol, k * 0.6, mask)
	# leaf tie
	var tie := _leaf(Vector2(cx, neck_y + h * 0.025), Vector2(cx, neck_y + h * 0.19), h * 0.045)
	_shape(tie, STEM, STEM_SH, ol * 0.8, k * 0.5, mask)
	# lanyard + ID badge
	var bx := cx + h * 0.075
	var by := neck_y + h * 0.12
	var bw := h * 0.1
	_line_clipped(Vector2(cx + h * 0.045, neck_y + h * 0.012), Vector2(bx + bw * 0.25, by), LANYARD, ol * 1.1, mask)
	_line_clipped(Vector2(cx + h * 0.085, neck_y + h * 0.005), Vector2(bx + bw * 0.75, by), LANYARD, ol * 1.1, mask)
	var badge := PackedVector2Array([Vector2(bx, by), Vector2(bx + bw, by), Vector2(bx + bw, by + bw * 0.8), Vector2(bx, by + bw * 0.8)])
	_shape(badge, SHIRT, SHIRT_SH, ol * 0.8, k * 0.4, mask)
	_fill_clipped(PackedVector2Array([Vector2(bx, by), Vector2(bx + bw, by), Vector2(bx + bw, by + bw * 0.22), Vector2(bx, by + bw * 0.22)]), LANYARD, mask)
	_fill_clipped(_circle(Vector2(bx + bw * 0.5, by + bw * 0.52), bw * 0.14, 12), PETAL, mask)
	_outline_clipped(badge, INK, ol * 0.8, mask)
	# -- stem neck + a leaf
	var hc := Vector2(cx, h * 0.4 + off.y)
	var stem := PackedVector2Array([
		Vector2(cx - h * 0.022, hc.y + h * 0.12), Vector2(cx + h * 0.022, hc.y + h * 0.12),
		Vector2(cx + h * 0.03, neck_y + h * 0.02), Vector2(cx - h * 0.03, neck_y + h * 0.02),
	])
	_shape(stem, STEM, STEM_SH, ol, k * 0.5, mask)
	var leaf_base := Vector2(cx + h * 0.02, neck_y - h * 0.06)
	_shape(_leaf(leaf_base, leaf_base + Vector2(h * 0.12, -h * 0.07), h * 0.045), STEM, STEM_SH, ol * 0.9, k * 0.5, mask)
	# -- head: iris flower
	_draw_flower(hc, h, ol, k, mask)


func _draw_flower(hc: Vector2, h: float, ol: float, k: float, mask: PackedVector2Array) -> void:
	var er := h * 0.085                     # eye radius
	var close := 0.0                         # 0 open .. 1 closed (aperture)
	var spread := 1.0
	match state:
		"happy":
			spread = 1.12
		"uneasy":
			close = 0.55
		"glitch":
			close = 0.2
		"sleep":
			close = 0.42
			spread = 0.92
	var rot := _rot if state == "thinking" else 0.0
	if state == "thinking" and Motion.reduced():
		rot = PI / 9.0
	var blink := _blink > 0.0
	# back petals (standards): up / lower-right / lower-left
	for i in 3:
		var a := rot - PI * 0.5 + TAU * i / 3.0
		_petal(hc, a, er * 0.7, h * 0.21 * spread, h * 0.17, close, PETAL_BACK, PETAL_BACK_SH, false, ol, k, mask)
	# front petals (falls) between them, with the yellow beard
	for i in 3:
		var a := rot - PI * 0.5 + PI / 3.0 + TAU * i / 3.0
		_petal(hc, a, er * 0.75, h * 0.2 * spread, h * 0.15, close, PETAL, PETAL_SH, true, ol, k, mask)
	# the eye (the aperture's opening)
	var eye := _circle(hc, er, 36)
	_shape(eye, EYE_WHITE, EYE_WHITE_SH, ol, k * 0.5, mask)
	if state == "happy":
		# closed, smiling eye + blush
		var pts := PackedVector2Array()
		for j in 13:
			var t := PI + PI * j / 12.0
			pts.append(hc + Vector2(cos(t) * er * 0.62, sin(t) * er * 0.55 + er * 0.25))
		for seg in Geometry2D.intersect_polyline_with_polygon(pts, mask):
			draw_polyline(seg, INK, ol * 1.3, true)
		for s in [-1.0, 1.0]:
			_fill_clipped(_circle(hc + Vector2(s * er * 1.55, er * 0.95), er * 0.28, 16), Color(BLUSH, 0.85), mask)
		return
	if state == "sleep":
		# closed eye (a downward arc under a heavy lid) + a small "z"
		var cl := PackedVector2Array()
		for j in 13:
			var t := PI * j / 12.0
			cl.append(hc + Vector2(-cos(t) * er * 0.62, sin(t) * er * 0.32 + er * 0.05))
		for seg in Geometry2D.intersect_polyline_with_polygon(cl, mask):
			draw_polyline(seg, INK, ol * 1.2, true)
		var zc := hc + Vector2(er * 2.3, -er * 2.1)
		var zs := er * 0.55
		var z := PackedVector2Array([zc + Vector2(-zs, -zs), zc + Vector2(zs, -zs), zc + Vector2(-zs, zs), zc + Vector2(zs, zs)])
		for seg in Geometry2D.intersect_polyline_with_polygon(z, mask):
			draw_polyline(seg, Color(color, 0.9), maxf(1.5, ol * 0.8), true)
		return
	if blink:
		_line_clipped(hc + Vector2(-er * 0.7, 0), hc + Vector2(er * 0.7, 0), INK, ol * 1.2, mask)
		return
	var look := Vector2.ZERO
	var pupil := 0.42
	match state:
		"thinking":
			look = Vector2(0.28, -0.32)
		"uneasy":
			look = Vector2(-0.3, 0.12)
			pupil = 0.3
		"glitch":
			pupil = 0.5
	var ic := hc + look * er
	_fill_clipped(_circle(ic, er * 0.62, 28), EYE_IRIS, mask)
	_fill_clipped(_circle(ic, er * 0.62 * pupil / 0.42 * 0.55, 20), EYE_PUPIL, mask)
	_fill_clipped(_circle(ic + Vector2(-er * 0.22, -er * 0.24), er * 0.13, 12), EYE_GLINT, mask)
	if state == "glitch":
		_line_clipped(ic + Vector2(-er * 0.25, -er * 0.25), ic + Vector2(er * 0.25, er * 0.25), EYE_GLINT, ol, mask)
		_line_clipped(ic + Vector2(-er * 0.25, er * 0.25), ic + Vector2(er * 0.25, -er * 0.25), EYE_GLINT, ol, mask)
	if close > 0.0:
		# heavy lid: the upper part of the eye covered by a petal-coloured cap
		var cut := er * (-1.0 + 2.0 * close * 0.8)
		var rr := er + ol * 0.3
		var cap := PackedVector2Array([hc + Vector2(-rr - 2, -rr - 2), hc + Vector2(rr + 2, -rr - 2), hc + Vector2(rr + 2, cut), hc + Vector2(-rr - 2, cut)])
		for m in Geometry2D.intersect_polygons(_circle(hc, rr, 36), cap):
			_fill_clipped(m, PETAL, mask)
		var half := sqrt(maxf(er * er - cut * cut, 0.0))
		_line_clipped(hc + Vector2(-half, cut), hc + Vector2(half, cut), INK, ol, mask)
		_outline_clipped(eye, INK, ol, mask)


## One petal: a teardrop from near the centre outwards along angle a. close
## (aperture) swings the petal up and inwards and shortens it.
func _petal(hc: Vector2, a: float, base_r: float, length: float, width: float, close: float, fill: Color, shade: Color, beard: bool, ol: float, k: float, mask: PackedVector2Array) -> void:
	var up := -PI * 0.5
	var d := wrapf(up - a, -PI, PI)
	var ax := a + d * close * 0.55
	var dir := Vector2(cos(ax), sin(ax))
	var base := hc + Vector2(cos(a), sin(a)) * base_r * (1.0 - close * 0.4)
	var len := length * (1.0 - close * 0.25)
	var nrm := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array()
	var n := 12
	for j in n + 1:
		var t := float(j) / n
		pts.append(base + dir * len * t + nrm * width * 0.5 * pow(sin(PI * t), 0.7))
	for j in range(n - 1, 0, -1):
		var t := float(j) / n
		pts.append(base + dir * len * t - nrm * width * 0.5 * pow(sin(PI * t), 0.7))
	_shape(pts, fill, shade, ol, k, mask)
	if beard:
		_line_clipped(base + dir * len * 0.28, base + dir * len * 0.62, BEARD, ol * 1.4, mask)
		# a darker vein beyond the beard
		_line_clipped(base + dir * len * 0.62, base + dir * len * 0.82, Color(shade, 0.9), ol * 0.7, mask)


static func _circle(c: Vector2, rad: float, n: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in n:
		var a := TAU * i / float(n)
		pts.append(c + Vector2(cos(a), sin(a)) * rad)
	return pts


## A pointed leaf from a to b, max width w.
static func _leaf(a: Vector2, b: Vector2, w: float) -> PackedVector2Array:
	var dir := (b - a)
	var nrm := Vector2(-dir.y, dir.x).normalized()
	var pts := PackedVector2Array()
	for j in 11:
		var t := j / 10.0
		pts.append(a + dir * t + nrm * w * 0.5 * sin(PI * t))
	for j in range(9, 0, -1):
		var t := j / 10.0
		pts.append(a + dir * t - nrm * w * 0.5 * sin(PI * t))
	return pts


## Cel-shaded shape: flat fill, ONE shadow tone (the part not covered by the
## shape shifted towards the light), thick ink outline. Clipped to mask.
func _shape(pts: PackedVector2Array, fill: Color, shade: Color, ol: float, k: float, mask: PackedVector2Array) -> void:
	var parts := Geometry2D.intersect_polygons(pts, mask)
	if parts.is_empty():
		return
	var lit_pos := pts.duplicate()
	for i in lit_pos.size():
		lit_pos[i] -= Vector2(k, k)
	for p in parts:
		if Geometry2D.is_polygon_clockwise(p) and parts.size() > 1:
			continue   # hole
		draw_colored_polygon(p, fill)
		for s in Geometry2D.clip_polygons(p, lit_pos):
			if s.size() >= 3:
				draw_colored_polygon(s, shade)
		_loop(p, INK, ol)


func _fill_clipped(pts: PackedVector2Array, col: Color, mask: PackedVector2Array) -> void:
	for p in Geometry2D.intersect_polygons(pts, mask):
		if p.size() >= 3:
			draw_colored_polygon(p, col)


func _outline_clipped(pts: PackedVector2Array, col: Color, w: float, mask: PackedVector2Array) -> void:
	for p in Geometry2D.intersect_polygons(pts, mask):
		_loop(p, col, w)


func _line_clipped(a: Vector2, b: Vector2, col: Color, w: float, mask: PackedVector2Array) -> void:
	var seg := Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a, b]), mask)
	for s in seg:
		if s.size() >= 2:
			draw_polyline(s, col, w, true)
