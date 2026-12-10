@tool
class_name BrandMark
extends Control
## The IRIS logo mark: a six-blade aperture (an iris, the camera one and the
## eye one) around a small "pupil" dot, drawn as vectors so it is crisp at any
## size and UI scale. Two tones: the blades alternate ACCENT and a deeper
## cyan, like light falling on one side. See docs/UI說明.md「Logo」.
## Swappable: BrandLogo shows assets/brand/logo.(svg|png) instead when present.
## The same geometry writes the app icon (tools/make_brand_icon.gd ->
## assets/brand/icon.svg, project setting application/config/icon).

const BLADES := 6
const HOLE := 0.40        # hexagonal opening radius / outer radius
const GAP := 0.075        # gap between blades / outer radius
const DOT := 0.16         # pupil dot radius / outer radius
const MIN_GAP := 1.6      # px: the gaps stay visible at sidebar size
const TWIST := -90.0      # degrees: where the first blade sits

@export var color: Color = UITheme.ACCENT:
	set(v):
		color = v
		queue_redraw()
## The second tone (every other blade). Default: color, deeper.
@export var color_2 := Color(0, 0, 0, 0):
	set(v):
		color_2 = v
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func tone_2() -> Color:
	return color_2 if color_2.a > 0.0 else color.lerp(UITheme.ACCENT_DIM, 0.42)


## The blades (inset by the gap) for a mark of outer radius r centred at c:
## [PackedVector2Array] (polygon i = blade i). gap: px between blades
## (< 0 = r * GAP). Also used for the app icon.
static func blades(c: Vector2, r: float, arc_steps := 10, gap := -1.0) -> Array:
	if gap < 0.0:
		gap = r * GAP
	var hole := r * HOLE
	var v: Array[Vector2] = []
	for i in BLADES:
		var a := deg_to_rad(TWIST + 360.0 / BLADES * i)
		v.append(c + Vector2(cos(a), sin(a)) * hole)
	# line i runs from hexagon vertex i through vertex i+1 out to the rim: p[i]
	var p: Array[Vector2] = []
	for i in BLADES:
		var a0 := v[i]
		var d := (v[(i + 1) % BLADES] - a0).normalized()
		var o := a0 - c
		var b := o.dot(d)
		var t := -b + sqrt(maxf(0.0, b * b - (o.length_squared() - r * r)))
		p.append(a0 + d * t)
	var out: Array = []
	for i in BLADES:
		var prev := (i + BLADES - 1) % BLADES
		var poly := PackedVector2Array([v[i], v[(i + 1) % BLADES], p[i]])
		var a_from := (p[i] - c).angle()
		var a_to := (p[prev] - c).angle()
		var sweep := wrapf(a_to - a_from, -PI, PI)
		for k in range(1, arc_steps):
			var a := a_from + sweep * float(k) / arc_steps
			poly.append(c + Vector2(cos(a), sin(a)) * r)
		poly.append(p[prev])
		var inset := Geometry2D.offset_polygon(poly, -gap * 0.5, Geometry2D.JOIN_MITER)
		out.append(inset[0] if inset.size() > 0 else poly)
	return out


func _draw() -> void:
	var r := minf(size.x, size.y) * 0.5 - 0.75
	if r <= 1.0:
		return
	var c := size * 0.5
	# small sizes: keep the gaps at least MIN_GAP px; +1 px for the AA edge drawn over each blade
	var bl := blades(c, r, maxi(4, int(r / 2.0)), maxf(r * GAP, MIN_GAP) + 1.0)
	for i in bl.size():
		var col := color if i % 2 == 0 else tone_2()
		var poly: PackedVector2Array = bl[i]
		draw_colored_polygon(poly, col)
		var ring := poly.duplicate()
		ring.append(poly[0])
		draw_polyline(ring, col, 1.0, true)   # anti-aliased edge
	draw_circle(c, r * DOT, color, true, -1.0, true)
