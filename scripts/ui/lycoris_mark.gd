@tool
class_name LycorisMark
extends Control
## The LYCORIS logo mark (support panel header, the 「支援」 tool tile): a red
## spider lily in profile, drawn as vectors so it stays crisp at 16–24 px and
## any UI scale. The flower's signature: long stamens sweeping up and out of
## the head like a fountain, each with an anther dot; under them a few petals
## curling back, on a short stem.
## No portrait: LYCORIS is a support tool, the mark only says who answers.
## Colour: UITheme.LYCORIS (repainted by the palette, F9).
## Swappable: make() returns assets/brand/lycoris_logo.(svg|png) instead when
## present. See docs/UI說明.md「提示 agent（LYCORIS）」.

const LOGO_FILES := ["res://assets/brand/lycoris_logo.svg", "res://assets/brand/lycoris_logo.png"]
## Geometry in unit coordinates (0..1 of the square, y down).
const HEAD := Vector2(0.5, 0.64)            # where stamens / petals / stem meet
## Stamens: [control point, tip]; quadratic curves from HEAD that leave
## sideways and sweep up (a fountain), anther dot at the tip.
const STAMENS := [
	[Vector2(0.20, 0.60), Vector2(0.05, 0.27)],
	[Vector2(0.28, 0.44), Vector2(0.17, 0.08)],
	[Vector2(0.43, 0.38), Vector2(0.38, 0.03)],
	[Vector2(0.57, 0.38), Vector2(0.62, 0.03)],
	[Vector2(0.72, 0.44), Vector2(0.83, 0.08)],
	[Vector2(0.80, 0.60), Vector2(0.95, 0.27)],
]
## Petals: [control point, tip, base width]; narrow ribbons that leave
## downwards and curl back up at the tip.
const PETALS := [
	[Vector2(0.16, 0.84), Vector2(0.10, 0.62), 0.10],
	[Vector2(0.84, 0.84), Vector2(0.90, 0.62), 0.10],
	[Vector2(0.32, 0.90), Vector2(0.27, 0.74), 0.09],
	[Vector2(0.68, 0.90), Vector2(0.73, 0.74), 0.09],
]
## Below SMALL_PX the mark keeps fewer, wider-spaced strokes so it never
## clots into a blob: five stamens, the two outer petals.
const SMALL_PX := 30.0
const STAMENS_SMALL := [
	[Vector2(0.18, 0.62), Vector2(0.04, 0.30)],
	[Vector2(0.30, 0.40), Vector2(0.22, 0.06)],
	[Vector2(0.50, 0.30), Vector2(0.50, 0.02)],
	[Vector2(0.70, 0.40), Vector2(0.78, 0.06)],
	[Vector2(0.82, 0.62), Vector2(0.96, 0.30)],
]
const PETALS_SMALL := [
	[Vector2(0.18, 0.86), Vector2(0.10, 0.64), 0.12],
	[Vector2(0.82, 0.86), Vector2(0.90, 0.64), 0.12],
]
const STEM_END := Vector2(0.52, 1.0)
const STEM_W := 0.05
const STAMEN_W := 0.028                     # >= 1 px
const ANTHER := 0.038                       # anther dot radius (>= 1.1 px)

## 0 = UITheme.LYCORIS at draw time (follows F9).
@export var color := Color(0, 0, 0, 0):
	set(v):
		color = v
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## The mark for a header / tile at `px` (square): the logo file if one exists,
## else a LycorisMark.
static func make(px: float) -> Control:
	var tex := logo_texture()
	var c: Control
	if tex != null:
		var t := TextureRect.new()
		t.texture = tex
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c = t
	else:
		c = LycorisMark.new()
	c.name = "LycorisLogo"
	c.custom_minimum_size = Vector2(px, px)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return c


## The swappable logo file (svg first, then png), or null.
static func logo_texture() -> Texture2D:
	for p in LOGO_FILES:
		if ResourceLoader.exists(p):
			var t = load(p)
			if t is Texture2D:
				return t
	return null


func ink() -> Color:
	return color if color.a > 0.0 else UITheme.LYCORIS


static func _bez(p0: Vector2, p1: Vector2, p2: Vector2, t: float) -> Vector2:
	return p0.lerp(p1, t).lerp(p1.lerp(p2, t), t)


## A quadratic curve as a tapered polygon (width w0 at p0 -> w1 at p2).
static func taper(p0: Vector2, p1: Vector2, p2: Vector2, w0: float, w1: float, steps := 8) -> PackedVector2Array:
	var left := PackedVector2Array()
	var right := PackedVector2Array()
	for k in steps + 1:
		var t := float(k) / steps
		var q := _bez(p0, p1, p2, t)
		var tg := (2.0 * (1.0 - t) * (p1 - p0) + 2.0 * t * (p2 - p1)).normalized()
		var o := tg.orthogonal() * lerpf(w0, w1, t) * 0.5
		left.append(q + o)
		right.append(q - o)
	right.reverse()
	return left + right


func _draw() -> void:
	paint(self, size * 0.5, minf(size.x, size.y) * 0.5, ink())


## Draws the mark in the square of side 2r centred at c, on any CanvasItem;
## the tool tile's glyph uses this too (Glyph "support", in the tool's ink).
static func paint(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	if r <= 2.0:
		return
	var o := c - Vector2(r, r)
	var px := r * 2.0
	var u := func(v: Vector2) -> Vector2: return o + v * px
	var steps := clampi(int(r / 2.0), 5, 12)
	var head: Vector2 = u.call(HEAD)
	# stem (behind everything)
	ci.draw_colored_polygon(taper(head, u.call(Vector2(0.50, 0.82)), u.call(STEM_END), maxf(px * STEM_W, 1.2), maxf(px * STEM_W * 0.8, 1.0), steps), col)
	# stamens: thin curves fanning up, anther dots at the tips
	var small := px < SMALL_PX
	var lw := maxf(px * STAMEN_W, 1.0)
	for st in (STAMENS_SMALL if small else STAMENS):
		var pts := PackedVector2Array()
		for k in steps + 1:
			pts.append(_bez(head, u.call(st[0]), u.call(st[1]), float(k) / steps))
		ci.draw_polyline(pts, col, lw, true)
		ci.draw_circle(u.call(st[1]), maxf(px * ANTHER, 1.2), col, true, -1.0, true)
	# petals curling back, and the heart of the umbel
	for pe in (PETALS_SMALL if small else PETALS):
		var poly := taper(head, u.call(pe[0]), u.call(pe[1]), maxf(px * float(pe[2]), 1.5), maxf(px * 0.02, 0.8), steps)
		ci.draw_colored_polygon(poly, col)
		var ring := poly.duplicate()
		ring.append(poly[0])
		ci.draw_polyline(ring, col, 1.0, true)   # anti-aliased edge
	ci.draw_circle(head, maxf(px * 0.06, 1.1 if small else 1.3), col, true, -1.0, true)
