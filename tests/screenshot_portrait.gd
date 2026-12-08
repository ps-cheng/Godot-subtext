extends SceneTree
## Visual check (NOT headless) of the procedural IRIS portrait: every state
## side by side, at a large and a small size -> tests/screenshots/iris_portrait_states.png
##   Godot_console.exe --path . -s res://tests/screenshot_portrait.gd

const OUT := "res://tests/screenshots"


func _initialize() -> void:
	_run()


func _run() -> void:
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = true   # static: thinking = a fixed rotation, no blink
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.borderless = true
	root.position = Vector2i(0, 0)
	root.size = Vector2i(1280, 720)
	var bg := ColorRect.new()
	bg.color = UITheme.BG
	bg.size = Vector2(1280, 720)
	root.add_child(bg)
	var x := 16.0
	for st in IrisPortrait.STATES:
		for h in [280.0, 120.0]:
			var p := IrisPortrait.new()
			p.state = st
			p.size = Vector2(h * IrisPortrait.HEX_ASPECT, h)
			p.position = Vector2(x, 16.0 if h > 200.0 else 340.0)
			root.add_child(p)
		var l := Label.new()
		l.text = st
		l.position = Vector2(x, 300)
		root.add_child(l)
		x += 280.0 * IrisPortrait.HEX_ASPECT + 8.0
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "%s/iris_portrait_states.png" % OUT
	root.get_texture().get_image().save_png(path)
	print("saved %s" % ProjectSettings.globalize_path(path))
	quit(0)
