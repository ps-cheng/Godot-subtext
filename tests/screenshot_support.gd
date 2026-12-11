extends SceneTree
## Visual check (NOT headless) of LYCORIS's support panel (SupportPanel) and
## the 「助手」 button -> tests/screenshots/support/:
##   support_<palette>_<w>x<h>        the panel open with a hint (lin_marks, all
##                                    lines shown), choices up; bloom at 1280x720
##                                    and 520x760, nightshift + risograph at both
##   support_none_bloom_1280x720      a 'nothing new' answer (one line, ▼ 關閉)
##   support_tools_bloom_<w>x<h>      the inspector with the panel closed (3 tool
##                                    tiles + 「助手」 top-right; 520x760: header row)
##   support_logo_zoom_<palette>      the panel header, 4x (logo mark detail)
##   support_tile_zoom_bloom          the 檢視 header row, 4x (the 助手 button)
##   support_mark_sizes               LycorisMark at 16 / 20 / 22 / 32 / 64 / 128 px
##                                    on each palette's panel + header band (1x, then 3x)
##   Godot_console.exe --path . -s res://tests/screenshot_support.gd

const OUT := "res://tests/screenshots/support"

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


func _zoom(img: Image, r: Rect2i, k: int, name: String) -> void:
	var crop := img.get_region(r)
	crop.resize(r.size.x * k, r.size.y * k, Image.INTERPOLATE_NEAREST)
	var path := "%s/%s.png" % [OUT, name]
	crop.save_png(path)
	print("saved %s" % ProjectSettings.globalize_path(path))


func _choices() -> Array:
	return main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and b.has_meta("choice") and not b.disabled and not b.is_queued_for_deletion())


func _until_choices() -> void:
	while _choices().is_empty():
		await process_frame
	await _frames(10)


## Opens lin_marks (bought again for free) and shows all of its lines.
func _open_hint() -> void:
	var gs = root.get_node("GameState")
	gs.hints_bought.erase("lin_marks")
	main.popups.clear()
	main.request_hint()
	while main.support.lines_left() > 0 or main.support.is_revealing():
		main.support.advance()
	await _frames(6)


func _run() -> void:
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = true   # static frames (no slide / reveal)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var gs = root.get_node("GameState")
	root.borderless = true
	root.position = Vector2i(0, 0)
	root.size = Vector2i(1280, 720)
	await _frames(4)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.apply_palette("bloom", false)
	main._fast = true
	gs.text_speed = 0.05
	await _until_choices()
	# lin's greeting: nothing for this conversation yet
	main.request_hint()
	await _shot("support_none_bloom")
	main.support.close()
	_choices()[0].pressed.emit()
	await _frames(2)
	await _until_choices()
	for s in [Vector2i(1280, 720), Vector2i(1024, 720), Vector2i(520, 760)]:
		root.size = s
		await _frames(10)
		main.popups.clear()
		var img := await _shot("support_tools_bloom")
		if s.x == 1280:
			var tr_ := Rect2i(main.get_node("%HeadRow").get_global_rect().grow(10.0))
			_zoom(img, tr_, 4, "support_tile_zoom_bloom")
	for pal in ["bloom", "nightshift", "risograph"]:
		main.apply_palette(pal, false)
		for s in [Vector2i(1280, 720), Vector2i(1024, 720), Vector2i(520, 760)]:
			root.size = s
			await _frames(10)
			await main._scroll_to_bottom()
			await _open_hint()
			var img := await _shot("support_" + pal)
			if s.x == 1280:
				var hr := Rect2i(main.support.header_rect())
				hr.size.x = mini(hr.size.x, 260)
				_zoom(img, hr, 4, "support_logo_zoom_" + pal)
			main.support.close()
			await _frames(2)
	await _mark_sheet()
	main.apply_palette("bloom", false)
	quit(0)


func _mark_sheet() -> void:
	root.size = Vector2i(1280, 720)
	var sheet := Control.new()
	sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(sheet)
	var y := 10.0
	for pal in UITheme.PALETTE_IDS:
		UITheme.set_palette(pal)
		for bg in [UITheme.PANEL, UITheme.resolve("LYCORIS_BG")]:
			var band := ColorRect.new()
			band.color = bg
			band.position = Vector2(0, y - 6)
			band.size = Vector2(420, 140)
			sheet.add_child(band)
			var x := 10.0
			for px in [16, 20, 22, 32, 64, 128]:
				var m := LycorisMark.new()
				m.color = UITheme.LYCORIS
				m.position = Vector2(x, y)
				m.size = Vector2(px, px)
				sheet.add_child(m)
				x += px + 12
			y += 140.0
			if y > 650:
				break
		if y > 650:
			break
	var img := await _shot("support_mark_sizes")
	_zoom(img, Rect2i(0, 0, 160, 300), 3, "support_mark_sizes_zoom")
	sheet.queue_free()
	UITheme.set_palette("bloom")
