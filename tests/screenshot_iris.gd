extends SceneTree
## Visual check (NOT headless) of the IRIS thought box: plays the prologue to
## the tutorial thoughts in 林以真's session and saves
##   iris_thoughts_<w>x<h>.png (1280x720, 1100x700, 520x760) and
##   iris_history_<w>x<h>.png (1280x720, 520x760)  into tests/screenshots/.
##   Godot_console.exe --path . -s res://tests/screenshot_iris.gd

const OUT := "res://tests/screenshots"

var main: Control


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


func _run() -> void:
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = true   # static frames: no half-faded bubble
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
	while guard < 6000:
		guard += 1
		await process_frame
		var btns: Array = main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
		if btns.size() > 0:
			if main.thought_box.entries.size() >= 4:
				break
			if guard % 5 == 0:
				btns[0].pressed.emit()
	await _frames(10)
	for s in [Vector2i(1280, 720), Vector2i(1100, 700), Vector2i(520, 760)]:
		root.size = s
		await _frames(8)
		main.thought_box._dimmed = false
		main.thought_box._update_dim()
		await _shot("iris_thoughts")
		if s.x != 1100:
			main.thought_box.open_history()
			await _shot("iris_history")
			main.thought_box.close_history()
	quit(0)
