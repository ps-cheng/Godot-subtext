class_name Glyph
extends Control
## Small line icons drawn in code (no font / asset dependency), used by the
## inspector: tool tiles (mark / capture / board) and file rows (file types).
## As a node: set `kind` and `color`; or call Glyph.paint() from any _draw().
## Kinds: mark, capture, board, support (LycorisMark), calendar, email,
## table, doc (default), check, clue (a small filled chip).

var kind := "doc":
	set(v):
		kind = v
		queue_redraw()
var color := UITheme.TEXT_DIM:
	set(v):
		color = v
		queue_redraw()


func _init(k := "doc", c := UITheme.TEXT_DIM, px := 16.0) -> void:
	kind = k
	color = c
	custom_minimum_size = Vector2(px, px)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func _draw() -> void:
	var s := minf(size.x, size.y)
	paint(self, kind, Rect2((size - Vector2(s, s)) * 0.5, Vector2(s, s)), color)


## Draws glyph `kind` inside the square `r` (line width scales with r).
static func paint(ci: CanvasItem, kind: String, r: Rect2, c: Color) -> void:
	var w := maxf(1.2, r.size.x / 12.0)
	var p := func(x: float, y: float) -> Vector2:   # 0..1 -> r
		return r.position + Vector2(x, y) * r.size
	match kind:
		"mark":   # text lines, the middle one highlighted + a caret
			ci.draw_rect(Rect2(p.call(0.08, 0.40), r.size * Vector2(0.62, 0.22)), Color(c, 0.35))
			for y in [0.2, 0.51, 0.82]:
				ci.draw_line(p.call(0.12, y), p.call(0.66 if y != 0.82 else 0.48, y), c, w, true)
			ci.draw_line(p.call(0.84, 0.28), p.call(0.84, 0.74), c, w, true)
			ci.draw_line(p.call(0.74, 0.28), p.call(0.94, 0.28), c, w, true)
			ci.draw_line(p.call(0.74, 0.74), p.call(0.94, 0.74), c, w, true)
		"capture":   # viewfinder corners + a dot
			var k := 0.3
			for corner in [Vector2(0.08, 0.08), Vector2(0.92, 0.08), Vector2(0.92, 0.92), Vector2(0.08, 0.92)]:
				var dx := k if corner.x < 0.5 else -k
				var dy := k if corner.y < 0.5 else -k
				ci.draw_polyline(PackedVector2Array([p.call(corner.x + dx, corner.y), p.call(corner.x, corner.y), p.call(corner.x, corner.y + dy)]), c, w, true)
			ci.draw_circle(p.call(0.5, 0.5), r.size.x * 0.1, c)
		"board":   # three pinned nodes joined by a string
			var a: Vector2 = p.call(0.2, 0.3)
			var b: Vector2 = p.call(0.8, 0.22)
			var d: Vector2 = p.call(0.52, 0.82)
			ci.draw_polyline(PackedVector2Array([a, b, d, a]), Color(c, 0.7), w * 0.85, true)
			for q in [a, b, d]:
				ci.draw_circle(q, r.size.x * 0.13, c)
		"calendar":
			var box := Rect2(p.call(0.1, 0.18), r.size * Vector2(0.8, 0.72))
			ci.draw_rect(box, c, false, w)
			ci.draw_rect(Rect2(box.position, Vector2(box.size.x, box.size.y * 0.24)), c)
			ci.draw_line(p.call(0.32, 0.06), p.call(0.32, 0.26), c, w, true)
			ci.draw_line(p.call(0.68, 0.06), p.call(0.68, 0.26), c, w, true)
			for gx in [0.3, 0.5, 0.7]:
				for gy in [0.6, 0.76]:
					ci.draw_rect(Rect2(p.call(gx - 0.05, gy - 0.05), r.size * 0.1), c)
		"email":
			var box := Rect2(p.call(0.08, 0.22), r.size * Vector2(0.84, 0.58))
			ci.draw_rect(box, c, false, w)
			ci.draw_polyline(PackedVector2Array([box.position, p.call(0.5, 0.56), Vector2(box.end.x, box.position.y)]), c, w, true)
		"table":
			var box := Rect2(p.call(0.1, 0.16), r.size * Vector2(0.8, 0.68))
			ci.draw_rect(box, c, false, w)
			ci.draw_rect(Rect2(box.position, Vector2(box.size.x, box.size.y * 0.28)), Color(c, 0.6))
			ci.draw_line(p.call(0.1, 0.62), p.call(0.9, 0.62), c, w * 0.8)
			ci.draw_line(p.call(0.42, 0.16), p.call(0.42, 0.84), c, w * 0.8)
		"clue":   # a small chip in the clue colour
			var sb := StyleBoxFlat.new()
			sb.bg_color = c
			sb.set_corner_radius_all(int(r.size.x * 0.25))
			ci.draw_style_box(sb, r)
		"support":   # the LYCORIS mark (spider lily), in the tool's ink
			LycorisMark.paint(ci, r.get_center(), r.size.x * 0.5 + 1.0, c)
		"check":
			ci.draw_polyline(PackedVector2Array([p.call(0.14, 0.52), p.call(0.4, 0.78), p.call(0.88, 0.24)]), c, w * 1.2, true)
		_:   # doc: a page with a folded corner and lines
			var pts := PackedVector2Array([p.call(0.18, 0.06), p.call(0.62, 0.06), p.call(0.84, 0.28), p.call(0.84, 0.94), p.call(0.18, 0.94), p.call(0.18, 0.06)])
			ci.draw_polyline(pts, c, w, true)
			ci.draw_polyline(PackedVector2Array([p.call(0.62, 0.06), p.call(0.62, 0.28), p.call(0.84, 0.28)]), c, w, true)
			for y in [0.5, 0.66, 0.82]:
				ci.draw_line(p.call(0.3, y), p.call(0.72, y), Color(c, 0.75), w * 0.8)
