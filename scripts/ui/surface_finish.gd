class_name SurfaceFinish
extends RefCounted
## Static, engine-drawn material details. No input, per-frame redraw, assets,
## noise or animation. The finish follows the same vocabulary on every surface.

static func attach(panel: Control, kind: String) -> void:
	panel.draw.connect(func(): draw_trim(panel, Rect2(Vector2.ZERO, panel.size), kind))
	panel.resized.connect(panel.queue_redraw)

static func draw_trim(canvas: CanvasItem, rect: Rect2, kind: String) -> void:
	if rect.size.x < 36 or rect.size.y < 16:
		return
	var color_ := UITheme.ACCENT if kind == "reasoning" else UITheme.BRAND
	var y := rect.end.y - 5.0 if kind in ["header", "reasoning"] else rect.position.y + 5.0
	var right := rect.end.x - 12.0
	match UITheme.finish("kind"):
		"enamel":
			# A three-bead enamel signature; echoes the mascot's playful product
			# packaging without repeating its illustration or competing with text.
			for i in 3:
				canvas.draw_circle(Vector2(right - i * 9.0, y), 2.0, Color(color_, 0.5))
		"arcade":
			for i in 4:
				var x := right - i * 7.0
				canvas.draw_line(Vector2(x - 3, y + 2), Vector2(x, y - 2), Color(color_, 0.65), 2.0, true)
		"print":
			canvas.draw_line(Vector2(rect.position.x + 10.0, y), Vector2(right, y), Color(color_, 0.3), 1.0)
			for i in 6:
				var x := right - i * 8.0
				canvas.draw_line(Vector2(x, y), Vector2(x, y - (3 if i % 2 == 0 else 2)), Color(color_, 0.55), 1.0)
