extends SceneTree
## Visual check (NOT headless) of the procedural portraits (IRIS, and the hint
## agent LYCORIS below): every state side by side, at a large and a small size
## (art in assets/ is ignored here) -> tests/screenshots/iris_portrait_states.png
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
	root.size = Vector2i(1280, 680)
	var bg := ColorRect.new()
	bg.color = UITheme.BG
	bg.size = Vector2(1280, 680)
	root.add_child(bg)
	IrisPortrait.art_dir = "user://no_art"   # the procedural figures, not assets/iris/*.png
	var y := 16.0
	for shape in ["iris", "lycoris"]:
		var x := 16.0
		for st in IrisPortrait.STATES:
			for h in [210.0, 80.0]:
				var p := IrisPortrait.new()
				p.shape = shape
				p.color = UITheme.ACCENT if shape == "iris" else HintAgent.COLOR
				p.state = st
				p.size = Vector2(h * IrisPortrait.HEX_ASPECT, h)
				p.position = Vector2(x, y if h > 150.0 else y + 222.0)
				root.add_child(p)
			var l := Label.new()
			l.text = "%s %s" % [shape, st]
			l.position = Vector2(x + 76.0, y + 222.0)
			root.add_child(l)
			x += 210.0 * IrisPortrait.HEX_ASPECT + 10.0
		y += 320.0
	for i in 6:
		await process_frame
	await RenderingServer.frame_post_draw
	var path := "%s/iris_portrait_states.png" % OUT
	root.get_texture().get_image().save_png(path)
	print("saved %s" % ProjectSettings.globalize_path(path))
	quit(0)
