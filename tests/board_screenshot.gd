extends SceneTree
## Visual check of the inference board only (NOT headless, fast: no story
## autoplay). Text, image and file cards, a formed hypothesis, a draft, and a
## thread being pulled from a card's ring.
##   Godot_console.exe --path . -s res://tests/board_screenshot.gd
## Output: tests/screenshots/board_demo_<w>x<h>.png, board_demo_drag_1280x720.png,
## board_demo_fail_1280x720.png (the full-story board shots come from screenshot.gd)

const SIZES := [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(900, 700), Vector2i(520, 760)]
const OUT := "res://tests/screenshots"

var _last := Vector2.ZERO


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := "%s/%s_%dx%d.png" % [OUT, name, root.size.x, root.size.y]
	img.save_png(path)
	print("saved %s" % ProjectSettings.globalize_path(path))


func _mouse(pos: Vector2, pressed: bool, motion := false) -> void:
	var ev: InputEvent
	if motion:
		var m := InputEventMouseMotion.new()
		m.relative = pos - _last
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		ev = m
	else:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.button_mask = MOUSE_BUTTON_MASK_LEFT if pressed else 0
		ev = b
	ev.position = pos
	ev.global_position = pos
	root.push_input(ev)
	_last = pos
	await _frames(2)


func _run() -> void:
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var gs = root.get_node("GameState")
	root.borderless = true
	root.position = Vector2i(0, 0)
	root.size = SIZES[1]
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	await _frames(20)
	var src := {"kind": "msg", "who": "林以真", "when": "3/15（一）09:12"}
	gs.add_clue("note_dont_ask", src)
	gs.add_clue("predecessor", src)
	gs.add_clue("report_policy", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	gs.add_clue("v1_shutdown", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	gs.add_clue("langheng", {"kind": "msg", "who": "周承瀚", "when": "3/15（一）14:31"})
	gs.add_clue("chen_usb", {"kind": "file", "who": "陳立的行事曆", "when": "3/15（一）10:02",
		"card": {"kind": "file", "snippet": "3/4 (四) 18:00  記得帶隨身碟!!!"}})
	gs.add_clue("cam_still", {"kind": "screen", "who": "監視器 CAM-03", "when": "3/5（五）21:14",
		"card": {"kind": "image", "image": "res://tests/fixtures/board_photo.png", "title": "走廊監視器：21:14 有人進入"}})
	main.board.open()
	await _frames(6)
	main.board.connect_cards("predecessor", "report_policy")
	main._run_infer(main.board.draft_ids)
	await _frames(60)
	main.board.connect_cards("note_dont_ask", "chen_usb")
	main.board.toggle_select("langheng")
	main.get_node("%Toast").visible = false
	for s in SIZES:
		root.size = s
		await _frames(10)
		await _shot("board_demo")
	# a thread being pulled from a card's ring
	root.size = SIZES[1]
	await _frames(10)
	var a: Control = main.board.cards["v1_shutdown"]
	var ring := Vector2(a.get_global_rect().end.x - 13, a.get_global_rect().get_center().y)
	var to: Vector2 = main.board.cards["langheng"].get_global_rect().get_center() + Vector2(10, 10)
	await _mouse(ring, true)
	await _mouse(ring + Vector2(20, 5), true, true)
	await _mouse(to, true, true)
	await _shot("board_demo_drag")
	await _mouse(to, false)
	# a failed inference: cards flash red (shot mid-flash)
	main.board.clear_draft()
	main.board.connect_cards("langheng", "cam_still")
	main._fast = false
	Motion.fast = false
	main._run_infer(main.board.draft_ids)
	await _frames(2)
	await _shot("board_demo_fail")
	quit(0)
