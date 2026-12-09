class_name BoardCanvas
extends Control
## Surface of the inference board: a dim cork board under a lamp. Holds the
## cards (children) and accepts card drops (moving a card).
## Red thread: each end is tied to a small red pin stuck near the card edge that
## faces the other card. Threads are drawn on the cork UNDER the paper, so they
## never run across card text (they pass behind cards in between); the pins and
## each card's holding pin are drawn on a top layer above the cards. The thread
## being pulled with the mouse is held above everything.

signal card_moved(id: String, pos: Vector2)

var cards: Dictionary = {}       # id -> BoardCard
var draft_edges: Array = []      # [[id, id]] player is building (bright thread)
var hyp_edges: Array = []        # [[clue_id, hyp_id]] permanent (deeper red)
var reveal: Dictionary = {}      # hyp_id -> 0..1, thread draw-in animation
var zone_labels: Array = []      # [[text, Vector2 baseline]]
var spot := Rect2()              # cards in focus (EvidenceBoard.focus_on): a warm lamp pool under them
var top: Control                 # pins + held thread + light falloff, above the cards
var _link_from := ""
var _mouse := Vector2.ZERO       # last pointer position (local), for the loose thread end


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	top = Control.new()
	top.name = "Threads"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	top.draw.connect(_draw_top)
	add_child(top)


## Keeps the thread layer above every card (call after adding a card).
func raise_top() -> void:
	move_child(top, -1)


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
	top.queue_redraw()


func _input(ev: InputEvent) -> void:
	if ev is InputEventMouse and is_visible_in_tree():
		_mouse = (make_input_local(ev) as InputEventMouse).position


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.get("board", false) and data.get("mode", "") == "move"


func _drop_data(at: Vector2, data: Variant) -> void:
	card_moved.emit(data.id, at - data.grab)


## Holding push-pin of a card (top of the card), in canvas coordinates.
func pin_of(id: String) -> Vector2:
	var c: BoardCard = cards[id]
	return c.position + c.pin_point()


## Where a thread from card `id` toward `toward` is pinned: just inside the
## card edge facing that point.
func tie_of(id: String, toward: Vector2) -> Vector2:
	var c: BoardCard = cards[id]
	var r := Rect2(c.position, c.size).grow(-BoardStyle.TIE_INSET)
	var p := _edge(r, toward)
	# keep clear of the ring on the right edge (slide along the edge)
	var ring := c.position + c.port_center()
	if p.distance_to(ring) < 14.0:
		var dir := signf(toward.y - ring.y)
		p.y = ring.y + (dir if dir != 0.0 else -1.0) * 15.0
	# ...and of the card's own holding pin at the top
	var hold := c.position + c.pin_point()
	if p.distance_to(hold) < 15.0:
		var dx := signf(toward.x - hold.x)
		p.x = hold.x + (dx if dx != 0.0 else 1.0) * 16.0
	return p


static func _edge(r: Rect2, toward: Vector2) -> Vector2:
	var c := r.get_center()
	var d := toward - c
	if d == Vector2.ZERO:
		return c
	var sx := INF if absf(d.x) < 0.001 else r.size.x * 0.5 / absf(d.x)
	var sy := INF if absf(d.y) < 0.001 else r.size.y * 0.5 / absf(d.y)
	return c + d * minf(sx, sy)


## [start, end] tie points of a thread between two cards.
func ties(a_id: String, b_id: String) -> Array:
	var ca: Vector2 = cards[a_id].position + cards[a_id].size * 0.5
	var cb: Vector2 = cards[b_id].position + cards[b_id].size * 0.5
	return [tie_of(a_id, cb), tie_of(b_id, ca)]


## Part of the canvas currently on screen (the canvas scrolls vertically).
func visible_rect() -> Rect2:
	var p := get_parent()
	if p is ScrollContainer:
		return Rect2(Vector2(p.scroll_horizontal, p.scroll_vertical), p.size)
	return Rect2(Vector2.ZERO, size)


# ---------------------------------------------------------------- below the cards: cork, lamp, labels

func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	draw_texture_rect(BoardStyle.cork_texture(), all, true)
	var v := visible_rect()
	# lamp pool at the top middle, room falling off into the dark
	var lamp := Rect2(v.position + Vector2(v.size.x * 0.1, -v.size.y * 0.35), Vector2(v.size.x * 0.8, v.size.y * 1.1))
	draw_texture_rect(BoardStyle.lamp_texture(), lamp, false, BoardStyle.LAMP)
	draw_texture_rect(BoardStyle.vignette_texture(), v, false, BoardStyle.VIGNETTE)
	if spot.has_area():
		var g := spot.grow(maxf(spot.size.x, spot.size.y) * 0.35 + 40.0)
		draw_texture_rect(BoardStyle.lamp_texture(), g, false, Color(BoardStyle.FOCUS, 0.16))
	# a dark wooden frame edge
	draw_rect(all, Color(0, 0, 0, 0.55), false, 3.0)
	for z in zone_labels:
		_tape_label(String(z[0]), z[1])
	# threads lie on the cork, under the paper
	for e in hyp_edges:
		if cards.has(e[0]) and cards.has(e[1]):
			var t := ties(e[0], e[1])
			var pts := BoardStyle.thread_points(t[0], t[1], 0.8)
			BoardStyle.draw_thread(self, BoardStyle.cut(pts, reveal.get(e[1], 1.0)), BoardStyle.THREAD_SET, 1.7)
	for e in draft_edges:
		if cards.has(e[0]) and cards.has(e[1]):
			var t := ties(e[0], e[1])
			BoardStyle.draw_thread(self, BoardStyle.thread_points(t[0], t[1]), BoardStyle.THREAD, 2.3)


## A strip of masking tape with a typed label.
func _tape_label(text: String, baseline: Vector2) -> void:
	var f := UITheme.mono(UITheme.WEIGHT_BOLD)
	var fs := UITheme.FS_XS
	var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var r := Rect2(baseline.x - 8.0, baseline.y - fs - 3.0, tw + 16.0, fs + 9.0)
	draw_rect(Rect2(r.position + Vector2(1, 2), r.size), Color(0, 0, 0, 0.35))
	draw_rect(r, Color(0.80, 0.77, 0.67, 0.88))
	# ragged torn ends
	for i in 4:
		var y := r.position.y + (i + 0.5) * r.size.y / 4.0
		draw_line(Vector2(r.position.x, y), Vector2(r.position.x + 2.0, y), Color(0, 0, 0, 0.18), 1.0)
		draw_line(Vector2(r.end.x - 2.0, y), Vector2(r.end.x, y), Color(0, 0, 0, 0.18), 1.0)
	draw_string(f, baseline, text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, BoardStyle.INK)


# ---------------------------------------------------------------- above the cards: threads and pins

func _draw_top() -> void:
	for id in cards:
		var c: BoardCard = cards[id]
		BoardStyle.draw_pin(top, pin_of(id), c.pin_color, c.modulate.a)
	for e in hyp_edges:
		if cards.has(e[0]) and cards.has(e[1]):
			var t := ties(e[0], e[1])
			BoardStyle.draw_pin(top, t[0], BoardStyle.TIE_PIN_SET, cards[e[0]].modulate.a, BoardStyle.TIE_R)
			if reveal.get(e[1], 1.0) >= 1.0:
				BoardStyle.draw_pin(top, t[1], BoardStyle.TIE_PIN_SET, cards[e[1]].modulate.a, BoardStyle.TIE_R)
	for e in draft_edges:
		if cards.has(e[0]) and cards.has(e[1]):
			var t := ties(e[0], e[1])
			BoardStyle.draw_pin(top, t[0], BoardStyle.TIE_PIN, 1.0, BoardStyle.TIE_R)
			BoardStyle.draw_pin(top, t[1], BoardStyle.TIE_PIN, 1.0, BoardStyle.TIE_R)
	if _link_from != "" and cards.has(_link_from):
		# the thread being pulled is held above everything; its loose end is the
		# pin in hand (the drag preview)
		var a := tie_of(_link_from, _mouse)
		BoardStyle.draw_thread(top, BoardStyle.thread_points(a, _mouse, 1.2), BoardStyle.THREAD, 2.3)
		BoardStyle.draw_pin(top, a, BoardStyle.TIE_PIN, 1.0, BoardStyle.TIE_R)
	# the light falls off over the cards too (softly: text must stay readable)
	top.draw_texture_rect(BoardStyle.vignette_texture(), visible_rect(), false, BoardStyle.VIGNETTE_FG)
