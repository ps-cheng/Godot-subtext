class_name BoardCanvas
extends Control
## Surface of the inference board: holds the cards (children), draws the
## connection lines behind them, and accepts card drops (moving a card).

signal card_moved(id: String, pos: Vector2)

var cards: Dictionary = {}       # id -> BoardCard
var draft_edges: Array = []      # [[id, id]] player is building (bright)
var hyp_edges: Array = []        # [[clue_id, hyp_id]] permanent (dim)
var reveal: Dictionary = {}      # hyp_id -> 0..1, line draw-in animation
var zone_labels: Array = []      # [[text, Vector2]]
var _link_from := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true


func _process(_d: float) -> void:
	if not is_visible_in_tree():
		return
	var from := ""
	var vp := get_viewport()
	if vp != null and vp.gui_is_dragging():
		var d = vp.gui_get_drag_data()
		if d is Dictionary and d.get("board", false) and d.get("mode", "") == "link":
			from = d.id
	_link_from = from
	queue_redraw()


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("board", false) and data.get("mode", "") == "move"


func _drop_data(at: Vector2, data: Variant) -> void:
	card_moved.emit(data.id, at - data.grab)


static func _anchor(r: Rect2, toward: Vector2) -> Vector2:
	var c := r.get_center()
	var d := toward - c
	if d == Vector2.ZERO:
		return c
	var sx := INF if absf(d.x) < 0.001 else r.size.x * 0.5 / absf(d.x)
	var sy := INF if absf(d.y) < 0.001 else r.size.y * 0.5 / absf(d.y)
	return c + d * minf(sx, sy)


func _rect(id: String) -> Rect2:
	var c: BoardCard = cards[id]
	return Rect2(c.position, c.size)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UITheme.BG)
	draw_rect(Rect2(Vector2.ZERO, size), UITheme.LINE, false, 1.0)
	var f := UITheme.mono()
	for z in zone_labels:
		draw_string(f, z[1], z[0], HORIZONTAL_ALIGNMENT_LEFT, -1, UITheme.FS_XS, UITheme.TEXT_DIM)
	for e in hyp_edges:
		if cards.has(e[0]) and cards.has(e[1]):
			var k: float = reveal.get(e[1], 1.0)
			_line(e[0], e[1], Color(UITheme.ACCENT, 0.55), 2.0, k, true)
	for e in draft_edges:
		if cards.has(e[0]) and cards.has(e[1]):
			_line(e[0], e[1], UITheme.ACCENT, 2.5, 1.0, false)
	if _link_from != "" and cards.has(_link_from):
		var r := _rect(_link_from)
		var m := get_local_mouse_position()
		var a := _anchor(r, m)
		draw_dashed_line(a, m, Color(UITheme.ACCENT, 0.9), 2.0, 6.0, true, true)
		draw_circle(m, 4.0, UITheme.ACCENT)


func _line(a_id: String, b_id: String, col: Color, w: float, k: float, dim: bool) -> void:
	var ra := _rect(a_id)
	var rb := _rect(b_id)
	var a := _anchor(ra, rb.get_center())
	var b := _anchor(rb, ra.get_center())
	var end := a.lerp(b, clampf(k, 0.0, 1.0))
	draw_line(a, end, col, w, true)
	draw_circle(a, 3.0, col)
	if k >= 1.0:
		draw_circle(b, 3.0 if not dim else 4.0, col)
