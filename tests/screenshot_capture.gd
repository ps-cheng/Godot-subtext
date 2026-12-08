extends SceneTree
## Visual check (NOT headless) of capture (擷取): plays the prologue to 陳立's
## session after he goes online, then saves into tests/screenshots/:
##   capture_drag_<w>x<h>.png      capture mode, a rect being dragged around the
##                                 green dot, cost preview (1280x720, 520x760)
##   capture_oversize_1280x720.png the rect over the 25 % cap (red)
##   capture_flash_1280x720.png    the shutter flash right after a capture
##   capture_board_<w>x<h>.png     the board with the captured image card (1280x720, 520x760)
##   Godot_console.exe --path . -s res://tests/screenshot_capture.gd

const OUT := "res://tests/screenshots"

var main: Control


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	var path := "%s/%s_%dx%d.png" % [OUT, name, root.size.x, root.size.y]
	img.save_png(path)
	print("saved %s" % ProjectSettings.globalize_path(path))


func _press(layer: CaptureLayer, a: Vector2, b: Vector2) -> void:
	var p := InputEventMouseButton.new()
	p.button_index = MOUSE_BUTTON_LEFT
	p.pressed = true
	p.position = a
	layer._gui_input(p)
	var m := InputEventMouseMotion.new()
	m.position = b
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	layer._gui_input(m)


func _release(layer: CaptureLayer, b: Vector2) -> void:
	var r := InputEventMouseButton.new()
	r.button_index = MOUSE_BUTTON_LEFT
	r.pressed = false
	r.position = b
	layer._gui_input(r)


func _run() -> void:
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var gs = root.get_node("GameState")
	root.borderless = true
	root.position = Vector2i(0, 0)
	root.size = Vector2i(1280, 720)
	await _frames(4)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.05
	var guard := 0
	while guard < 8000:
		guard += 1
		await process_frame
		var btns: Array = main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
		if btns.size() > 0:
			if String(main._live.char.id) == "chen" and gs.presence_of("chen").state == "online":
				break
			if guard % 5 == 0:
				btns[0].pressed.emit()
	print("reached %s (%s), guard=%d" % [main._live.char.name, gs.presence_of("chen").state, guard])
	gs.add_clue("predecessor", {"kind": "msg", "who": "林以真", "when": "3/15（一）09:12"})
	gs.add_clue("report_policy", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	await _frames(20)
	Prefs.reduce_motion = true   # the ghost header flicker would make shots random
	await _frames(4)
	var layer: CaptureLayer = main.capture

	for s in [Vector2i(1280, 720), Vector2i(520, 760)]:
		root.size = s
		await _frames(10)
		var av: Rect2 = main._header_avatar.get_global_rect()
		main.toggle_capture_mode()
		_press(layer, av.position - Vector2(10, 10), av.end + Vector2(70, 12))
		await _frames(3)
		await _shot("capture_drag")
		if s.x == 1280:
			var m := InputEventMouseMotion.new()
			m.position = Vector2(s) * 0.72
			layer._gui_input(m)
			await _frames(3)
			await _shot("capture_oversize")
		layer.cancel()
		await _frames(2)

	root.size = Vector2i(1280, 720)
	await _frames(10)
	Prefs.reduce_motion = false
	main._fast = false   # full-length shutter flash
	var av2: Rect2 = main._header_avatar.get_global_rect()
	main.toggle_capture_mode()
	var a := av2.position - Vector2(10, 10)
	var b := av2.end + Vector2(70, 12)
	_press(layer, a, b)
	_release(layer, b)
	# the screenshot is taken on the next drawn frame, then the flash starts
	await _frames(4)
	await _shot("capture_flash")
	Prefs.reduce_motion = true
	await _frames(40)
	print("captured: %s, card image: %s" % [gs.clues.has("chen_online"), gs.clue_sources.get("chen_online", {}).get("card", {}).get("image")])
	for s in [Vector2i(1280, 720), Vector2i(520, 760)]:
		root.size = s
		await _frames(6)
		main.board.open()
		await _frames(12)
		await _shot("capture_board")
		main.board.close()
	quit(0)
