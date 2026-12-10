extends SceneTree
## Visual check (NOT headless) of the hint agent v2 + the sidebar logo, at
## 1280x720 and 520x760 (+ 1024x720 for the MEDIUM logo) -> tests/screenshots/:
##   hint2_none_<w>x<h>    LYCORIS's panel, nothing new for this conversation (free)
##   hint2_hint_<w>x<h>    LYCORIS's panel giving a hint (lin_marks, after its anchor)
##   (the support panel itself in every state: tests/screenshot_support.gd)
##   brand_<w>x<h>         the whole window (sidebar logo in place)
##   brand_zoom_<w>x<h>    the top-left corner, 3x (logo detail)
##   brand_icon_256        the app icon (assets/brand/icon.svg) rasterised
##   Godot_console.exe --path . -s res://tests/screenshot_hint2.gd

const OUT := "res://tests/screenshots"
const SIZES := [Vector2i(1280, 720), Vector2i(520, 760)]

var main: Control


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String) -> Image:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var path := "%s/%s_%dx%d.png" % [OUT, name, root.size.x, root.size.y]
	img.save_png(path)
	print("saved %s" % ProjectSettings.globalize_path(path))
	return img


func _zoom(img: Image, name: String) -> void:
	var w := 260 if root.size.x > 600 else 90
	var crop := img.get_region(Rect2i(0, 0, w, 90))
	crop.resize(w * 3, 90 * 3, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s_%dx%d.png" % [OUT, name, root.size.x, root.size.y]
	crop.save_png(path)
	print("saved %s" % ProjectSettings.globalize_path(path))


func _choices() -> Array:
	return main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and b.has_meta("choice") and not b.disabled and not b.is_queued_for_deletion())


func _until_choices() -> void:
	while _choices().is_empty():
		await process_frame
	await _frames(10)


func _run() -> void:
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = true   # static frames
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var gs = root.get_node("GameState")
	root.borderless = true
	root.position = Vector2i(0, 0)
	root.size = SIZES[0]
	await _frames(4)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.05
	await _until_choices()
	# lin's greeting: nothing for this conversation yet
	for s in SIZES:
		root.size = s
		await _frames(10)
		main.popups.clear()
		main.request_hint()
		await _shot("hint2_none")
		main.support.close()
	root.size = SIZES[0]
	_choices()[0].pressed.emit()
	await _frames(2)
	await _until_choices()
	for s in SIZES:
		root.size = s
		await _frames(10)
		await main._scroll_to_bottom()
		main.popups.clear()
		gs.hints_bought.erase("lin_marks")
		main.request_hint()
		await _shot("hint2_hint")
		main.support.close()
	for s in [SIZES[0], Vector2i(1024, 720), SIZES[1]]:
		root.size = s
		await _frames(10)
		main.popups.clear()
		var img := await _shot("brand")
		_zoom(img, "brand_zoom")
	# the app icon
	if ResourceLoader.exists("res://assets/brand/icon.svg"):
		var t: Texture2D = load("res://assets/brand/icon.svg")
		var im := t.get_image()
		im.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		im.save_png("%s/brand_icon_256.png" % OUT)
		print("saved brand_icon_256.png")
	quit(0)
