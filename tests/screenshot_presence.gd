extends SceneTree
## Visual check (NOT headless) for presence dots: plays the prologue and saves
## sidebar + header shots when the 「陳立」 session starts (grey 已停用) and after
## his status turns online (green 啟用中). Files: presence_<phase>_<w>x<h>.png
##   Godot_console.exe --path . -s res://tests/screenshot_presence.gd

const SIZES := [Vector2i(1280, 720), Vector2i(520, 760)]
const OUT := "res://tests/screenshots"

var main: Control
var gs: Node


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shots(phase: String) -> void:
	for s in SIZES:
		root.size = s
		await _frames(6)
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var path := "%s/presence_%s_%dx%d.png" % [OUT, phase, s.x, s.y]
		img.save_png(path)
		print("saved %s" % ProjectSettings.globalize_path(path))


func _run() -> void:
	UITheme.scale_override = 1.0
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	gs = root.get_node("GameState")
	root.borderless = true
	root.position = Vector2i(0, 0)
	root.size = SIZES[0]
	await _frames(6)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.05
	var done_before := false
	var done_after := false
	var guard := 0
	while guard < 8000 and not (done_before and done_after):
		guard += 1
		await process_frame
		var btns: Array = main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
		if btns.size() > 0 and guard % 5 == 0:
			btns.back().pressed.emit()
		if main._live.is_empty():
			continue
		if main._live.char.id == "chen":
			if not done_before:
				main._fast = false      # slow down so the "offline" phase is visible
				gs.text_speed = 1.0
			var st: String = gs.presence_of("chen").state
			if st == "offline" and not done_before and not main._title_card.visible and not main._live.get("ended", false):
				done_before = true
				await _shots("chen_before")
			elif st == "online" and not done_after:
				done_after = true
				await _shots("chen_after")
				main._fast = true
	print("done before=%s after=%s guard=%d" % [done_before, done_after, guard])
	quit(0)
