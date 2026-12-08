extends SceneTree
## Real mouse events on the board: click-select, card -> card drag, ring -> card
## line drag, drag to empty space (moves the card). Headless.
##   Godot_console.exe --headless --path . -s res://tests/board_drag_test.gd
var fails := 0
func check(c: bool, w: String) -> void:
	print("%s  %s" % ["ok  " if c else "FAIL", w])
	if not c: fails += 1
func _initialize() -> void:
	_run()
func _frames(n: int) -> void:
	for i in n: await process_frame
var _last := Vector2.ZERO
func _mouse(pos: Vector2, pressed: bool, button := MOUSE_BUTTON_LEFT, motion := false) -> void:
	var ev: InputEvent
	if motion:
		var m := InputEventMouseMotion.new()
		m.position = pos
		m.global_position = pos
		m.relative = pos - _last
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		ev = m
	else:
		var b := InputEventMouseButton.new()
		b.position = pos
		b.global_position = pos
		b.button_index = button
		b.pressed = pressed
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		ev = b
	root.push_input(ev)
	_last = pos
	await _frames(2)
func _run() -> void:
	UITheme.scale_override = 1.0
	var gs = root.get_node("GameState")
	root.size = Vector2i(1280, 720)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.02
	await _frames(10)
	root.size = Vector2i(1280, 720)
	await _frames(6)
	for id in ["predecessor", "report_policy", "note_dont_ask"]:
		gs.add_clue(id, {"kind": "msg", "who": "x", "when": "3/15（一）09:12"})
	var board = main.board
	board.open()
	await _frames(6)
	var a = board.cards["predecessor"]
	var b = board.cards["report_policy"]
	var c = board.cards["note_dont_ask"]
	# click a card -> selects
	await _mouse(a.get_global_rect().get_center(), true)
	await _mouse(a.get_global_rect().get_center(), false)
	check(board.is_selected("predecessor"), "mouse click selects a card")
	board.clear_draft()
	# drag a onto b
	var from: Vector2 = a.get_global_rect().position + Vector2(30, 30)
	var to: Vector2 = b.get_global_rect().get_center()
	await _mouse(from, true)
	await _mouse(from + Vector2(30, 0), true, MOUSE_BUTTON_LEFT, true)
	await _mouse(to, true, MOUSE_BUTTON_LEFT, true)
	check(root.gui_is_dragging(), "a drag is in progress")
	await _mouse(to, false)
	check(board.draft_ids.size() == 2 and board.draft_edges.size() == 1, "mouse drag card->card connects: %s" % [board.draft_ids])
	board.clear_draft()
	# pull a line from the ring of a to c
	var ring: Vector2 = Vector2(a.get_global_rect().end.x - 12, a.get_global_rect().get_center().y)
	var to2: Vector2 = c.get_global_rect().get_center()
	await _mouse(ring, true)
	await _mouse(ring + Vector2(20, 5), true, MOUSE_BUTTON_LEFT, true)
	await _mouse(to2, true, MOUSE_BUTTON_LEFT, true)
	await _mouse(to2, false)
	check(board.draft_ids.has("predecessor") and board.draft_ids.has("note_dont_ask"), "ring drag connects: %s" % [board.draft_ids])
	board.clear_draft()
	# drag a card to empty space moves it
	var empty: Vector2 = board.canvas.get_global_rect().position + Vector2(board.canvas.size.x * 0.6, board.canvas.size.y * 0.7)
	await _mouse(from, true)
	await _mouse(from + Vector2(30, 0), true, MOUSE_BUTTON_LEFT, true)
	await _mouse(empty, true, MOUSE_BUTTON_LEFT, true)
	await _mouse(empty, false)
	check(a.user_moved and board.draft_ids.is_empty(), "mouse drag to empty space moves the card (pos %s)" % [a.position])
	print("RESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
