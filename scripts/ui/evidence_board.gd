class_name EvidenceBoard
extends Control
## Inference board overlay (Tab). Clues are cards (text + source + in-game
## time); the player connects cards into a draft and presses 推論. Rules, costs
## and partial hints stay in GameState.try_hypothesis() — this is only the UI:
## it emits `infer_requested(ids)` and main.gd runs the inference and calls
## show_result() with the outcome. Formed hypotheses become distinct nodes
## linked to their clue cards.
##
## Ways to connect (all produce the same draft):
##   drag a card onto another card / pull a line from the ring on a card's
##   right edge onto another card / click (or Enter on) cards one by one.
##
## Cards are typed: BoardCards.create() picks the class from the data's `kind`
## (text, image, file, hypothesis — see scripts/ui/board/). Look and palette:
## BoardStyle (scripts/ui/board/board_style.gd).
##
## Current questions (目前的疑問, @question in the script): a strip under the
## hint shows the open question(s) as narrative titles and the answered ones as
## a short record (refresh_questions(); data in GameState.questions).
## A successful inference puts the new conclusion and its source cards in focus
## for FOCUS_TIME s (warm glow, the rest dims, a lamp pool on the cork).
## Sounds (Sfx): a card set down = card_drop, a thread pinned = pin.

signal infer_requested(ids: Array)
signal closed

const CARD_H := BoardCard.BASE_H   # default height; some kinds are taller
const MARGIN := 16.0
const ZONE_HEAD := 30.0
## Seconds a new conclusion + its sources stay in focus after a successful inference.
const FOCUS_TIME := 2.4

var canvas: BoardCanvas
var cards: Dictionary = {}          # id -> BoardCard
var draft_ids: Array = []           # selection order
var draft_edges: Array = []         # [[a, b]]

var _panel: PanelContainer
var _scroll: ScrollContainer
var _title: Label
var _hint: Label
var _count: Label
var _summary: Label
var _clear_btn: Button
var _infer_btn: Button
var _close_btn: Button
var _card_w := 200.0
var _narrow := false
var _fade: Tween
var _arrange_queued := false
var _questions: VBoxContainer       # 目前的疑問 strip
var _q_open: VBoxContainer
var _q_done: Label
## Ids in focus after a successful inference (conclusion first), [] = none.
var focus_ids: Array = []
var _focus_token := 0
var _focus_tweens: Array = []


func _ready() -> void:
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	resized.connect(_layout)
	_layout()


func _build() -> void:
	var scrim := ColorRect.new()
	scrim.color = Color(0, 0, 0, 0.62)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.gui_input.connect(func(ev): if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT: close())
	add_child(scrim)

	_panel = PanelContainer.new()
	_panel.theme_type_variation = UITheme.V_BOARD_PANEL
	_panel.clip_contents = true
	add_child(_panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	_panel.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	_title = Label.new()
	_title.theme_type_variation = UITheme.V_NARRATIVE
	_count = Label.new()
	_count.theme_type_variation = UITheme.V_MONO_DIM
	_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_count.size_flags_vertical = Control.SIZE_SHRINK_END
	_close_btn = Button.new()
	_close_btn.pressed.connect(close)
	head.add_child(_title)
	head.add_child(_count)
	head.add_child(_close_btn)
	vb.add_child(head)

	_hint = Label.new()
	_hint.theme_type_variation = UITheme.V_META
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_hint)

	# 目前的疑問: the open question(s) as narrative titles + the answered ones as a record
	_questions = VBoxContainer.new()
	_questions.name = "Questions"
	_questions.add_theme_constant_override("separation", 2)
	_questions.visible = false
	var qcap := Label.new()
	qcap.theme_type_variation = UITheme.V_QUESTION_TAG
	qcap.text = tr("UI_QUESTION_HEAD")
	_questions.add_child(qcap)
	_q_open = VBoxContainer.new()
	_q_open.add_theme_constant_override("separation", 2)
	_questions.add_child(_q_open)
	_q_done = Label.new()
	_q_done.name = "Answered"
	_q_done.theme_type_variation = UITheme.V_META
	_q_done.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_q_done.max_lines_visible = 3
	_questions.add_child(_q_done)
	vb.add_child(_questions)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	canvas = BoardCanvas.new()
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	canvas.card_moved.connect(_on_card_moved)
	canvas.resized.connect(_queue_arrange)
	_scroll.add_child(canvas)
	vb.add_child(_scroll)

	var foot := HBoxContainer.new()
	foot.add_theme_constant_override("separation", 8)
	_summary = Label.new()
	_summary.theme_type_variation = UITheme.V_META
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary.custom_minimum_size.x = 60
	_clear_btn = Button.new()
	_clear_btn.pressed.connect(clear_draft)
	_infer_btn = Button.new()
	_infer_btn.pressed.connect(infer)
	foot.add_child(_summary)
	foot.add_child(_clear_btn)
	foot.add_child(_infer_btn)
	vb.add_child(foot)
	_retranslate()


func _retranslate() -> void:
	_title.text = tr("UI_BOARD_TITLE")
	_close_btn.text = tr("UI_CLOSE")
	_clear_btn.text = tr("UI_BOARD_CLEAR")
	_infer_btn.text = tr("UI_BOARD_INFER") % GameState.INFER_FAIL_COST
	_hint.text = tr("UI_BOARD_HINT_SHORT") if _narrow else tr("UI_BOARD_HINT")
	_update_footer()


# ---------------------------------------------------------------- open / close / layout

func is_open() -> bool:
	return visible


func open() -> void:
	if visible:
		return
	refresh()
	refresh_questions()
	visible = true
	_layout()
	_retranslate()
	if _fade:
		_fade.kill()
	var d := Motion.t(0.18)
	if d > 0.0:
		modulate.a = 0.0
		_fade = create_tween()
		_fade.tween_property(self, "modulate:a", 1.0, d)
	else:
		modulate.a = 1.0
	_queue_arrange()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func toggle() -> void:
	if visible:
		close()
	else:
		open()


## Re-lays out the panel; on every window resize. A Control never shrinks by
## itself when its minimum size drops (wrapped labels report a huge height
## while they are still narrow), so the size is asserted again next frame.
func _layout(passes := 2) -> void:
	if _panel == null:
		return
	var a := size
	_narrow = a.x < UITheme.BP_MEDIUM
	var m := 10.0 if _narrow else 36.0
	var w := minf(a.x - m * 2.0, 1200.0)
	var bottom := 56.0  # breathing room below the panel
	var h := minf(a.y - m - bottom, 780.0)
	var target := Vector2(maxf(w, 200.0), maxf(h, 200.0))
	_panel.size = target
	_panel.position = Vector2((a.x - target.x) * 0.5, m)
	var new_w := 164.0 if a.x < 700.0 else 200.0
	if not is_equal_approx(new_w, _card_w):
		_card_w = new_w
		for c in cards.values():
			c.set_card_width(_card_w)
	if _hint != null:
		_hint.text = tr("UI_BOARD_HINT_SHORT") if _narrow else tr("UI_BOARD_HINT")
	if passes > 0 and not _panel.size.is_equal_approx(target):
		_layout.call_deferred(passes - 1)
	elif passes > 0:
		_layout.call_deferred(0)
	_queue_arrange()


# ---------------------------------------------------------------- cards

## Adds cards for clues / hypotheses that don't have one yet.
func refresh() -> void:
	if canvas == null:
		return
	var dirty := false
	for id in GameState.clues.keys():
		if not cards.has(id):
			_add_card(id, false)
			dirty = true
	for id in GameState.hypotheses.keys():
		if not cards.has(id):
			_add_card(id, true)
			dirty = true
	# a restart reuses the singleton GameState: drop cards of things that are gone
	for id in cards.keys():
		if not GameState.clues.has(id) and not GameState.hypotheses.has(id):
			cards[id].queue_free()
			cards.erase(id)
			draft_ids.erase(id)
			dirty = true
	if not dirty:
		return
	hyp_edges_rebuild()
	_count.text = tr("UI_BOARD_COUNT") % [GameState.clues.size(), GameState.hypotheses.size()]
	_update_footer()
	_queue_arrange()


func hyp_edges_rebuild() -> void:
	var edges: Array = []
	for hid in GameState.hypotheses.keys():
		for r in GameState.hypothesis_def(hid).get("requires", []):
			edges.append([r, hid])
	canvas.hyp_edges = edges


## Rebuilds a clue's card from its current data (e.g. the screenshot of a
## capture arrived after the card was made). Keeps a hand-placed position.
func replace_card(id: String) -> void:
	if not cards.has(id):
		return
	var old: BoardCard = cards[id]
	var pos := old.position
	var moved := old.user_moved
	cards.erase(id)
	old.get_parent().remove_child(old)
	old.queue_free()
	_add_card(id, GameState.hypotheses.has(id))
	if moved:
		cards[id].position = pos
		cards[id].user_moved = true
	_queue_arrange()


func _add_card(id: String, hyp: bool) -> void:
	var d := BoardCards.hypothesis_data(id) if hyp else BoardCards.clue_data(id)
	var c := BoardCards.create(d, _card_w)
	canvas.add_child(c)
	canvas.raise_top()
	c.clicked.connect(func(card): toggle_select(card.item_id))
	c.dropped_on.connect(connect_cards)
	cards[id] = c
	canvas.cards = cards
	c.position = Vector2(-1000, -1000)  # placed by _arrange()
	_apply_state(c)


func _queue_arrange() -> void:
	if _arrange_queued or not is_inside_tree():
		return
	_arrange_queued = true
	_arrange.call_deferred()


## Auto-places cards the player has not moved: clues in a grid, hypotheses in a
## column on the right (or below the clues when the board is narrow). Rows are
## as tall as their tallest card (image cards are taller).
func _arrange() -> void:
	_arrange_queued = false
	if canvas == null or not visible:
		return
	var w := canvas.size.x
	if w < 50.0:
		return
	var cw := _card_w
	# generous gaps: the threads must be visible between cards
	var gx := 44.0 if cw > 180.0 else 24.0
	var gy := gx * 0.8
	var hyp_col := w >= 3.0 * cw + 3.0 * gx + 2.0 * MARGIN
	var clue_w := w - 2.0 * MARGIN - ((cw + gx) if hyp_col else 0.0)
	var cols := maxi(1, int(floor((clue_w + gx) / (cw + gx))))
	var top := MARGIN + ZONE_HEAD
	var clue_ids: Array = []
	var hyp_ids: Array = []
	for id in cards.keys():
		(hyp_ids if cards[id].is_hyp else clue_ids).append(id)
	var label_y := MARGIN + 14.0
	var labels: Array = [[tr("UI_BOARD_CLUES"), Vector2(MARGIN + 8.0, label_y)]]
	var bottom := _grid(clue_ids, cols, top, cw, gx, gy)
	if hyp_ids.size() > 0:
		if hyp_col:
			labels.append([tr("UI_BOARD_HYPS"), Vector2(w - MARGIN - cw + 8.0, label_y)])
			var y := top
			for id in hyp_ids:
				var c: BoardCard = cards[id]
				_place(c, Vector2(w - MARGIN - cw, y))
				y += c.size.y + gy
			bottom = maxf(bottom, y - gy)
		else:
			var hyp_top := bottom + gy + ZONE_HEAD
			labels.append([tr("UI_BOARD_HYPS"), Vector2(MARGIN + 8.0, hyp_top - ZONE_HEAD + 14.0)])
			bottom = _grid(hyp_ids, cols, hyp_top, cw, gx, gy)
	canvas.zone_labels = labels
	canvas.custom_minimum_size.y = bottom + MARGIN


## Places ids in a grid from y = top; returns the bottom of the last row.
func _grid(ids: Array, cols: int, top: float, cw: float, gx: float, gy: float) -> float:
	var y := top
	var bottom := top
	var i := 0
	while i < ids.size():
		var row_h := 0.0
		for j in range(i, mini(i + cols, ids.size())):
			var c: BoardCard = cards[ids[j]]
			_place(c, Vector2(MARGIN + (j - i) * (cw + gx), y))
			row_h = maxf(row_h, c.size.y)
		bottom = y + row_h
		y += row_h + gy
		i += cols
	return bottom


func _place(c: BoardCard, home: Vector2) -> void:
	if c.user_moved:
		c.position = _clamp(c.position, c)
	else:
		c.position = home


func _clamp(p: Vector2, c: BoardCard = null) -> Vector2:
	var h := c.size.y if c != null else CARD_H
	var max_x := maxf(0.0, canvas.size.x - _card_w)
	var max_y := maxf(0.0, canvas.size.y - h)
	return Vector2(clampf(p.x, 0.0, max_x), clampf(p.y, 0.0, max_y))


func _on_card_moved(id: String, pos: Vector2) -> void:
	if not cards.has(id):
		return
	var c: BoardCard = cards[id]
	c.position = _clamp(pos, c)
	c.user_moved = true
	c.settle()           # set down with a little weight
	_sfx("card_drop")


## Sfx autoload looked up at runtime (this class also compiles inside -s tests).
func _sfx(sound: String) -> void:
	var s := get_node_or_null("/root/Sfx")
	if s != null and s.has_method(sound):
		s.call(sound)


# ---------------------------------------------------------------- current questions (@question)

## Rebuilds the 目前的疑問 strip from GameState.questions (open: narrative
## titles, newest last; answered: one dim line, kept as a record).
func refresh_questions() -> void:
	if _questions == null:
		return
	var gs := get_node_or_null("/root/GameState")
	if gs == null:
		return
	for c in _q_open.get_children():
		_q_open.remove_child(c)
		c.queue_free()
	var open_q: Array = gs.questions_in("open")
	var done_q: Array = gs.questions_in("solved")
	for q in open_q:
		var l := Label.new()
		l.theme_type_variation = UITheme.V_NARRATIVE
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.text = String(q.text)
		l.set_meta("question", String(q.id))
		_q_open.add_child(l)
	var rec: Array = []
	for q in done_q:
		var t := "✓ " + String(q.text)
		if String(q.get("answer", "")) != "":
			t += "　— " + String(q.answer)
		rec.append(t)
	_q_done.text = "\n".join(rec)
	_q_done.visible = not rec.is_empty()
	_questions.visible = not open_q.is_empty() or not rec.is_empty()


## Texts of the open questions shown on the board (tests).
func question_texts() -> Array:
	return _q_open.get_children().filter(func(c): return not c.is_queued_for_deletion()).map(func(l): return l.text)


func answered_text() -> String:
	return _q_done.text if _q_done.visible else ""


# ---------------------------------------------------------------- draft (what the player is connecting)

func toggle_select(id: String) -> void:
	if not cards.has(id):
		return
	if draft_ids.has(id):
		draft_ids.erase(id)
		draft_edges = draft_edges.filter(func(e): return e[0] != id and e[1] != id)
	else:
		if draft_ids.size() > 0:
			draft_edges.append([draft_ids.back(), id])
			cards[id].thunk()
			_sfx("pin")      # a thread pinned
		else:
			_sfx("click")
		draft_ids.append(id)
	_sync()


## Drag-drop / line-drag result: a and b join the draft with a link between them.
func connect_cards(a: String, b: String) -> void:
	if a == b or not cards.has(a) or not cards.has(b):
		return
	for id in [a, b]:
		if not draft_ids.has(id):
			draft_ids.append(id)
	var exists := false
	for e in draft_edges:
		if (e[0] == a and e[1] == b) or (e[0] == b and e[1] == a):
			exists = true
	if not exists:
		draft_edges.append([a, b])
		_sfx("pin")
	_sync()


func clear_draft() -> void:
	draft_ids.clear()
	draft_edges.clear()
	_sync()


func is_selected(id: String) -> bool:
	return draft_ids.has(id)


func infer() -> void:
	infer_requested.emit(draft_ids.duplicate())


func _sync() -> void:
	for c in cards.values():
		_apply_state(c)
	canvas.draft_edges = draft_edges
	_update_footer()


func _apply_state(c: BoardCard) -> void:
	c.selected = draft_ids.has(c.item_id)


func _update_footer() -> void:
	if _summary == null:
		return
	if draft_ids.is_empty():
		_summary.text = tr("UI_BOARD_EMPTY")
	else:
		var names: Array = []
		for id in draft_ids:
			names.append(cards[id].title_text if cards.has(id) else id)
		_summary.text = tr("UI_BOARD_DRAFT") % [draft_ids.size(), " ＋ ".join(names)]
	_clear_btn.disabled = draft_ids.is_empty()


# ---------------------------------------------------------------- result feedback

## r: result of GameState.try_hypothesis() — {result: ok|known|partial|fail, id}.
func show_result(r: Dictionary) -> void:
	match r.get("result", ""):
		"ok":
			var hid: String = r.id
			refresh()
			clear_draft()
			if cards.has(hid):
				_reveal(hid)
				var ids: Array = [hid]
				for s in _requires_of(hid):
					if cards.has(s):
						ids.append(s)
				focus_on(ids)
		"fail":
			_flash_bad()
		"partial", "known":
			_pulse()


func _reveal(hid: String) -> void:
	var d := Motion.t(0.7)
	if d <= 0.0 or not visible:
		return
	canvas.reveal[hid] = 0.0
	var c: BoardCard = cards[hid]
	c.modulate.a = 0.0
	_scroll.ensure_control_visible.call_deferred(c)
	var tw := create_tween().set_parallel()
	tw.tween_method(func(v): canvas.reveal[hid] = v, 0.0, 1.0, d)
	tw.tween_property(c, "modulate:a", 1.0, d).set_delay(d * 0.5)
	tw.chain().tween_callback(func(): canvas.reveal.erase(hid))


func _requires_of(hid: String) -> Array:
	var gs := get_node_or_null("/root/GameState")
	return gs.hypothesis_def(hid).get("requires", []) if gs != null else []


## Puts the cards `ids` in focus for `secs` (FOCUS_TIME): they glow, the rest
## dims, the cork gets a lamp pool around them; the view scrolls to the first.
func focus_on(ids: Array, secs := FOCUS_TIME) -> void:
	end_focus()
	focus_ids = ids.duplicate()
	_focus_token += 1
	var token := _focus_token
	var d := Motion.t(0.25)
	var spot := Rect2()
	for id in cards:
		var c: BoardCard = cards[id]
		var on := focus_ids.has(id)
		c.focus_state = 1 if on else -1
		if on:
			var r := Rect2(c.position, c.size)
			spot = r if not spot.has_area() else spot.merge(r)
		else:
			_tint(c, BoardStyle.FOCUS_DIM, d)
	canvas.spot = spot
	canvas.queue_redraw()
	if focus_ids.size() > 0 and cards.has(focus_ids[0]):
		_scroll.ensure_control_visible.call_deferred(cards[focus_ids[0]])
	if secs > 0.0 and is_inside_tree():
		await get_tree().create_timer(secs * (Motion.FAST_SCALE if Motion.fast else 1.0)).timeout
		if token == _focus_token:
			end_focus()


## Back to normal (no focus).
func end_focus() -> void:
	_focus_token += 1
	for tw in _focus_tweens:
		if tw != null and tw.is_valid():
			tw.kill()
	_focus_tweens.clear()
	var d := Motion.t(0.35)
	for c in cards.values():
		if c.focus_state != 0:
			c.focus_state = 0
			_tint(c, Color.WHITE, d)
	focus_ids = []
	if canvas != null:
		canvas.spot = Rect2()
		canvas.queue_redraw()


func is_focusing() -> bool:
	return not focus_ids.is_empty()


## Tints a card's RGB (keeps its alpha: a revealed card may still be fading in).
func _tint(c: BoardCard, col: Color, d: float) -> void:
	var target := Color(col.r, col.g, col.b, c.modulate.a)
	if d <= 0.0 or not is_inside_tree():
		c.modulate = target
		return
	var tw := create_tween()
	tw.tween_method(_tint_step.bind(c.get_instance_id()), c.modulate, target, d)
	_focus_tweens.append(tw)


func _tint_step(v: Color, id: int) -> void:
	var c := instance_from_id(id) as Control
	if c != null and is_instance_valid(c):
		c.modulate = Color(v.r, v.g, v.b, c.modulate.a)


func _flash_bad() -> void:
	var targets: Array = []
	for id in draft_ids:
		if cards.has(id):
			targets.append(cards[id])
	for c in targets:
		c.flagged = true
	var d := Motion.t(0.07)
	if d > 0.0:
		for c in targets:
			var x: float = c.position.x
			var tw := create_tween()
			for dx in [-6.0, 6.0, -4.0, 4.0, 0.0]:
				tw.tween_property(c, "position:x", x + dx, d)
	await get_tree().create_timer(maxf(0.5 * (1.0 if not Motion.instant() else 0.0), 0.05)).timeout
	for c in targets:
		if is_instance_valid(c):
			c.flagged = false


func _pulse() -> void:
	var d := Motion.t(0.12)
	if d <= 0.0:
		return
	for id in draft_ids:
		if cards.has(id):
			var c: BoardCard = cards[id]
			var tw := create_tween()
			tw.tween_property(c, "modulate", Color(1.5, 1.5, 1.5), d)
			tw.tween_property(c, "modulate", Color.WHITE, d * 2.0)
