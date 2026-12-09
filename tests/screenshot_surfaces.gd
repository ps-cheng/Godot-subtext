extends SceneTree
## Non-headless surface-separation evidence. -- phase=before|after
## Also captures MEDIUM, drawer, focus / hover / press / disabled states.
const SIZES := [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1024, 720), Vector2i(900, 700), Vector2i(520, 760)]
var main: Control
var out := ""

func _initialize() -> void:
	_run()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _shot(name_: String) -> void:
	await _frames(6)
	await RenderingServer.frame_post_draw
	var path := "%s/%s_%dx%d.png" % [out, name_, root.size.x, root.size.y]
	root.get_texture().get_image().save_png(path)
	print("saved ", path)

func _choices() -> Array:
	return main.choice_box.get_children().filter(func(b): return b is Button and not b.is_queued_for_deletion())

func _run() -> void:
	var phase := "after"
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("phase="):
			phase = arg.substr(6)
	out = "res://tests/screenshots/surface_" + phase
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	UITheme.scale_override = 1.0
	root.borderless = true
	root.position = Vector2i.ZERO
	root.size = Vector2i(1280, 720)
	await _frames(4)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	Prefs.reduce_motion = true
	main._fast = true
	root.get_node("GameState").text_speed = 0.02
	while _choices().is_empty():
		await process_frame
	await _frames(6)
	# A long sent reply exposes scrollbar clearance and shrink-after-wide bugs.
	await main._add_message({"kind": "ai", "speaker": "IRIS", "name": "IRIS", "text": "早安，我是 IRIS。有什麼可以幫你的？我會先核對這段對話的資料，再確認可以使用的權限。", "spans": [], "attrs": {}})
	var tb: ThoughtBox = main.thought_box
	tb.add_thought("訊息和便條紙都留下了線索。我應該先核對來源，再決定怎麼回覆。", [], true, {}, "林以真", "09:12")
	tb.skip_reveal()
	main._fast = false
	for s in SIZES:
		root.size = s
		await _frames(14)
		main.popups.clear()
		await main._scroll_to_bottom()
		await _shot("chat")
		print("geometry ", s, " chat=", main.chat_panel.get_global_rect(), " scroll=", main.scroll.get_global_rect(), " log=", main.log_margin.get_global_rect())
		if s.x < UITheme.BP_MEDIUM:
			main._set_drawer(true)
			await _shot("drawer")
			main._set_drawer(false)
		if s.x == 1280:
			var b: Button = _choices()[0]
			b.grab_focus()
			await _shot("focus")
			b.release_focus()
			root.warp_mouse(b.get_global_rect().get_center())
			await _shot("hover")
			# Hold a real pointer press, but isolate commitment callbacks so this
			# evidence harness cannot advance the story on release.
			var connections := b.get_signal_connection_list("pressed")
			for connection in connections:
				b.pressed.disconnect(connection.callable)
			var down := InputEventMouseButton.new()
			down.button_index = MOUSE_BUTTON_LEFT
			down.pressed = true
			down.position = b.get_global_rect().get_center()
			root.push_input(down, true)
			await _shot("press")
			# Release outside: demonstrate held feedback without committing.
			root.warp_mouse(Vector2(2, 2))
			await _frames(3)
			var up := InputEventMouseButton.new()
			up.button_index = MOUSE_BUTTON_LEFT
			up.position = Vector2(2, 2)
			root.push_input(up, true)
			b.release_focus()
			b.disabled = true
			await _shot("disabled")
			b.disabled = false
			for connection in connections:
				b.pressed.connect(connection.callable)
			root.warp_mouse(Vector2(2, 2))
	quit(0)
