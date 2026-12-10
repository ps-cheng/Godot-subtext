class_name BoardStyle
extends RefCounted
## Look of the inference board: palette, the procedural cork texture, the
## lamp/vignette lighting, push-pins and red thread. Board-only; the global
## palette stays in UITheme. Everything is drawn in code (no image assets).

# ---------------------------------------------------------------- palette

## Cork: dark, desaturated — a board in a dim room, not a cheerful pinboard.
const CORK_DARK := Color("17120e")
const CORK_MID := Color("2b2119")
const CORK_LIGHT := Color("3d3125")    # (was 4a3a2b: fewer bright flecks — less texture noise)
## Lamp light pooled at the top of the board (cold white) and the room around it.
const LAMP := Color(0.78, 0.86, 0.95, 0.10)
const VIGNETTE := Color(0.0, 0.0, 0.0, 0.78)
const VIGNETTE_FG := Color(0.0, 0.0, 0.0, 0.32)   # over the cards: dims the corners a little

## Paper. Slightly cold off-white, the hypothesis card is a manila folder sheet.
const PAPER := Color("c9c6bc")
const PAPER_HYP := Color("c2ae82")
const PAPER_PHOTO := Color("d4d1c9")
const PAPER_PRINT := Color("c4c7c4")
const TAPE := Color(0.80, 0.77, 0.67, 0.88)
const PHOTO_WELL := Color("0d0f12")
const PAPER_RULE := Color(0.25, 0.42, 0.62, 0.10)   # index-card ruled lines (faint: less noise under the text)
const PAPER_RULE_RED := Color(0.70, 0.16, 0.16, 0.38)
## Paper grain over the cards (alpha of BoardStyle.grain_texture()).
const GRAIN_A := 0.035
const PAPER_SHADOW := Color(0, 0, 0, 0.62)

## Ink on paper (high contrast with PAPER: text stays readable).
const INK := Color("1b1e23")
const INK_SOFT := Color("383c43")       # times / secondary lines: players compare them (was 4a4f57)
const INK_STAMP := Color("23405f")      # typed / stamped source label
const INK_RED := Color("9c1f1c")        # hypothesis stamp, red border

## Red thread and pins.
const THREAD := Color("c22a25")         # draft (being connected): bright
const THREAD_SET := Color("8f1f1b")     # formed hypothesis links: deeper red
const THREAD_HI := Color("f07a6a")      # fibre highlight
const THREAD_SHADOW := Color(0, 0, 0, 0.5)
const PIN_COLORS := [Color("b8231f"), Color("a52a22"), Color("c7c2b4"), Color("b08a3c")]
const PIN_HYP := Color("b8231f")
const TIE_PIN := Color("d0322b")        # small pins holding a thread end (draft)
const TIE_PIN_SET := Color("9a2420")    # ...of a formed hypothesis link

## A new conclusion in focus (after a successful inference): warm lamp light
## around the conclusion and its sources; everything else dims (FOCUS_DIM).
const FOCUS := Color("ffd98a")
const FOCUS_DIM := Color(0.42, 0.42, 0.44)

## Card weight (BoardCard): picked-up scale, shadow at rest / lifted.
const LIFT_SCALE := 0.035

## UI state edges follow the current theme; paper/thread pigments stay fixed.
static var SELECT: Color:
	get: return UITheme.SELECTION
static var BAD: Color:
	get: return UITheme.DANGER
const BAD_PAPER := Color("7a2420")     # paper tint of a failed inference

## Card geometry.
const MAX_TILT_DEG := 1.4               # paper is drawn tilted; text never is (stays crisp)
const PIN_Y := 5.0                      # pin centre, from the card top
const PIN_R := 5.5
const TIE_R := 3.6                      # thread-end pin radius
const TIE_INSET := 5.0                  # thread-end pin distance inside the card edge

static var _cork: Texture2D
static var _grain: Texture2D
static var _vignette: Texture2D
static var _lamp: Texture2D


# ---------------------------------------------------------------- per-card randomness (stable per id)

static func rand01(id: String, salt: int) -> float:
	var h := hash(id + ":" + str(salt))
	return float(absi(h) % 10007) / 10006.0


static func tilt_for(id: String) -> float:
	return deg_to_rad(lerpf(-MAX_TILT_DEG, MAX_TILT_DEG, rand01(id, 1)))


static func pin_color_for(id: String) -> Color:
	return PIN_COLORS[int(rand01(id, 2) * 3.999)]


# ---------------------------------------------------------------- textures (generated once)

## Tileable cork texture: blotches + granules + dark pores.
static func cork_texture() -> Texture2D:
	if _cork != null:
		return _cork
	var n := 256
	var big := FastNoiseLite.new()
	big.seed = 7
	big.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	big.frequency = 0.018
	var fine := FastNoiseLite.new()
	fine.seed = 11
	fine.noise_type = FastNoiseLite.TYPE_CELLULAR
	fine.frequency = 0.16
	fine.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	var a := big.get_seamless_image(n, n)
	var b := fine.get_seamless_image(n, n)
	var img := Image.create(n, n, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for y in n:
		for x in n:
			var va := a.get_pixel(x, y).r
			var vb := b.get_pixel(x, y).r
			# calmer than before: smaller granule contrast, no bright specks
			var t := clampf(0.25 + va * 0.42 + (vb - 0.5) * 0.32, 0.0, 1.0)
			var c := CORK_DARK.lerp(CORK_MID, t * 1.4) if t < 0.7 else CORK_MID.lerp(CORK_LIGHT, (t - 0.7) * 1.6)
			var r := rng.randf()
			if r < 0.03:
				c = c.darkened(0.3)
			elif r > 0.995:
				c = c.lightened(0.06)
			img.set_pixel(x, y, c)
	_cork = ImageTexture.create_from_image(img)
	return _cork


## Fine paper grain (grey noise around 0.5), tiled over the cards at low alpha.
static func grain_texture() -> Texture2D:
	if _grain != null:
		return _grain
	var nz := FastNoiseLite.new()
	nz.seed = 5
	nz.noise_type = FastNoiseLite.TYPE_VALUE
	nz.frequency = 0.5
	var img := nz.get_seamless_image(128, 128)
	_grain = ImageTexture.create_from_image(img)
	return _grain


## Radial vignette: transparent centre -> black edges (tint with modulate).
static func vignette_texture() -> Texture2D:
	if _vignette != null:
		return _vignette
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 0.78, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 0.08), Color(1, 1, 1, 0.55), Color(1, 1, 1, 1)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.42)
	t.fill_to = Vector2(1.08, 1.0)
	t.width = 256
	t.height = 256
	_vignette = t
	return _vignette


## Soft lamp pool: white centre fading out.
static func lamp_texture() -> Texture2D:
	if _lamp != null:
		return _lamp
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	_lamp = t
	return _lamp


# ---------------------------------------------------------------- pins

## A push-pin seen from above-front: cast shadow, needle hint, glossy head.
static func draw_pin(ci: CanvasItem, p: Vector2, col: Color, alpha := 1.0, r := PIN_R) -> void:
	var a := clampf(alpha, 0.0, 1.0)
	if a <= 0.01:
		return
	# shadow falls down-right, as from the lamp above
	ci.draw_circle(p + Vector2(2.2, 3.4), r * 1.05, Color(0, 0, 0, 0.45 * a), true, -1.0, true)
	# rim (darker) + head
	ci.draw_circle(p, r, Color(col.darkened(0.45), a), true, -1.0, true)
	ci.draw_circle(p - Vector2(0.4, 0.6), r * 0.82, Color(col, a), true, -1.0, true)
	# specular highlight
	ci.draw_circle(p - Vector2(r * 0.32, r * 0.38), r * 0.30, Color(1, 1, 1, 0.55 * a), true, -1.0, true)


# ---------------------------------------------------------------- red thread

## Points of a sagging thread from a to b (gravity pulls the middle down).
static func thread_points(a: Vector2, b: Vector2, slack := 1.0, segs := 22) -> PackedVector2Array:
	var d := a.distance_to(b)
	var sag := clampf(d * 0.07, 6.0, 26.0) * slack
	var ctrl := (a + b) * 0.5 + Vector2(0, sag * 2.0)   # quadratic: midpoint drops by sag
	var pts := PackedVector2Array()
	for i in segs + 1:
		var t := float(i) / segs
		pts.append(a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t))
	return pts


## Keeps the first fraction k (0..1) of a polyline (draw-in animation).
static func cut(pts: PackedVector2Array, k: float) -> PackedVector2Array:
	if k >= 1.0 or pts.size() < 2:
		return pts
	var total := 0.0
	for i in range(1, pts.size()):
		total += pts[i - 1].distance_to(pts[i])
	var want := total * clampf(k, 0.0, 1.0)
	var out := PackedVector2Array([pts[0]])
	for i in range(1, pts.size()):
		var seg := pts[i - 1].distance_to(pts[i])
		if want <= seg:
			out.append(pts[i - 1].lerp(pts[i], want / maxf(seg, 0.001)))
			break
		want -= seg
		out.append(pts[i])
	return out


## Thread with a drop shadow on the board and a thin fibre highlight.
static func draw_thread(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float) -> void:
	if pts.size() < 2:
		return
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p + Vector2(1.5, 3.0))
	ci.draw_polyline(sh, Color(THREAD_SHADOW, THREAD_SHADOW.a * col.a), w + 0.8, true)
	ci.draw_polyline(pts, Color(col.darkened(0.35), col.a), w + 0.6, true)
	ci.draw_polyline(pts, col, w, true)
	var hi := PackedVector2Array()
	for p in pts:
		hi.append(p - Vector2(0.3, 0.5))
	ci.draw_polyline(hi, Color(THREAD_HI, 0.35 * col.a), maxf(w * 0.35, 0.6), true)
