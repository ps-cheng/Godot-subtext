extends SceneTree
## Visual check (NOT headless) of the IRIS zone: plays the prologue to the
## tutorial thoughts in 林以真's session (choices visible above the zone) and
## saves into tests/screenshots/, at 1920x1080, 1280x720, 900x700, 520x760:
##   iris_thought_<w>x<h>   a thought burst + the chat's choices
##   iris_idle_<w>x<h>      no current thought: an idle quip
##   iris_uneasy_<w>x<h>    do iris_mood("uneasy") + a thought
##   iris_history_<w>x<h>   the thought history (H)
##   iris_capture_<w>x<h>   capture mode (C): its hint stays above the zone
##   iris_drawer_<w>x<h>    narrow only: the inspector drawer ends above the zone
## and at 1280x720 only: iris_quiet (do iris_quiet(true)), iris_alert (glitch).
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


func _think(text: String) -> void:
	await main._add_message({"kind": "think", "speaker": "思考", "name": "思考", "text": text, "spans": [], "attrs": {}})


func _run() -> void:
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = true   # static frames: no half-faded text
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
	var tb: ThoughtBox = main.thought_box
	var guard := 0
	while guard < 6000:
		guard += 1
		await process_frame
		var btns: Array = main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
		if btns.size() > 0:
			if tb.entries.size() >= 4:
				break
			if guard % 5 == 0:
				btns[0].pressed.emit()
	await _frames(10)
	# the tutorial burst, as it is on screen at the choice
	var burst: Array = tb.bubble_texts()
	for s in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(900, 700), Vector2i(520, 760)]:
		root.size = s
		await _frames(8)
		await _replay(burst)
		await main._scroll_to_bottom()   # the log as a player sees it: latest messages
		await _shot("iris_thought")
		tb.open_history()
		await _shot("iris_history")
		tb.close_history()
		tb.release()
		await _frames(2)
		await _shot("iris_idle")
		tb.mood = "uneasy"
		await _replay(["……這個帳號的最後登入時間，比停用日期晚了三天。"])
		await _shot("iris_uneasy")
		tb.mood = "calm"
		main.toggle_capture_mode()
		await _shot("iris_capture")
		main.capture.cancel()
		if main.current_mode() == UITheme.Layout.NARROW:
			main._set_drawer(true)
			await _shot("iris_drawer")
			main._set_drawer(false)
		if s.x == 1280:
			tb.release()
			tb.quiet = true
			await _shot("iris_quiet")
			tb.quiet = false
			tb.mood = "alert"
			await _replay(["警告：偵測到未授權的程序。來源：我自己。"])
			await _shot("iris_alert")
			tb.mood = "calm"
	quit(0)


## Re-posts lines as one fresh burst (the zone shows exactly these).
func _replay(lines: Array) -> void:
	main._thought_burst = false
	for t in lines:
		await _think(t)
