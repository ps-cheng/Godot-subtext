extends SceneTree
## Non-headless: three NEW art directions at matched real gameplay states.
## Godot --path . -s res://tests/screenshot_palettes.gd
## Evidence (gitignored): tests/screenshots/artdir/contact_sheet.png
const OUT := "res://tests/screenshots/artdir"
var main: Control
var gs: Node
var captures := {}

func _initialize() -> void:
	_run()

func frames(n := 8) -> void:
	for i in n:
		await process_frame

func shot(id: String, state: String) -> void:
	await frames()
	await RenderingServer.frame_post_draw
	var image := root.get_texture().get_image()
	var path := "%s/%s_%s.png" % [OUT, id, state]
	assert(image.save_png(path) == OK)
	captures[id + "/" + state] = image
	print("saved " + path)

func heading(text: String, width: int) -> Image:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(width, 40)
	viewport.transparent_bg = false
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)
	var background := ColorRect.new()
	background.color = Color("eee5d5")
	background.size = Vector2(width, 40)
	viewport.add_child(background)
	var label := Label.new()
	label.text = text
	label.theme = UITheme.build()
	label.add_theme_font_size_override("font_size", UITheme.FS_L)
	label.add_theme_color_override("font_color", Color("2e253d"))
	label.position = Vector2(12, 4)
	viewport.add_child(label)
	await frames(3)
	await RenderingServer.frame_post_draw
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	return image

func sheet() -> void:
	# Same row/state across columns; full captures remain available for 1:1 QA.
	var rows := ["chat", "board", "inspector", "lycoris", "narrow_chat"]
	var cell := Vector2i(640, 400)
	var image := Image.create(1920, 40 + cell.y * rows.size(), false, Image.FORMAT_RGBA8)
	image.fill(Color("eee5d5"))
	for column in UITheme.PALETTE_IDS.size():
		var id: String = UITheme.PALETTE_IDS[column]
		UITheme.set_palette(id)
		image.blit_rect(await heading(UITheme.palette_name(), cell.x), Rect2i(0, 0, cell.x, 40), Vector2i(column * cell.x, 0))
		for row in rows.size():
			var state: String = rows[row]
			var source: Image = captures[id + "/" + state].duplicate()
			var scale_ := minf(float(cell.x) / source.get_width(), float(cell.y - 28) / source.get_height())
			source.resize(roundi(source.get_width() * scale_), roundi(source.get_height() * scale_), Image.INTERPOLATE_LANCZOS)
			var pos := Vector2i(column * cell.x + (cell.x - source.get_width()) / 2, 40 + row * cell.y + 28)
			image.blit_rect(source, Rect2i(Vector2i.ZERO, source.get_size()), pos)
			var caption := await heading(state + (" · 520×760" if state == "narrow_chat" else " · 1280×720"), cell.x)
			image.blit_rect(caption, Rect2i(0, 0, cell.x, 28), Vector2i(column * cell.x, 40 + row * cell.y))
	assert(image.save_png(OUT + "/contact_sheet.png") == OK)
	print("contact sheet: " + ProjectSettings.globalize_path(OUT + "/contact_sheet.png"))

## Extra in-engine state evidence for the selected direction. Pointer press
## uses a real held engine event; callbacks are isolated to keep fixtures stable.
func recommended_states() -> void:
	var id := UITheme.DEFAULT_PALETTE
	root.size = Vector2i(1280, 720)
	await frames(16)
	var choices: Array = main.choice_box.get_children().filter(func(b): return b is ChoiceButton and not b.is_queued_for_deletion())
	var button: ChoiceButton = choices[0]
	button.grab_focus()
	await shot(id, "focus")
	button.release_focus()
	root.warp_mouse(button.get_global_rect().get_center())
	var motion := InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	root.push_input(motion, true)
	await frames(3)
	assert(button.get_draw_mode() == BaseButton.DRAW_HOVER, "capture a real hover state")
	await shot(id, "hover")
	var connections := button.get_signal_connection_list("pressed")
	for connection in connections:
		button.pressed.disconnect(connection.callable)
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.position = button.get_global_rect().get_center()
	root.push_input(down, true)
	await frames(3)
	assert(button.get_draw_mode() in [BaseButton.DRAW_PRESSED, BaseButton.DRAW_HOVER_PRESSED], "capture a held press")
	await shot(id, "pressed")
	root.warp_mouse(Vector2(2, 2))
	await frames(3)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.position = Vector2(2, 2)
	root.push_input(up, true)
	button.release_focus()
	button.disabled = true
	button.refresh_palette()
	await shot(id, "disabled")
	button.disabled = false
	button.cost_label.remove_theme_color_override("font_color")
	for connection in connections:
		button.pressed.connect(connection.callable)
	main.popups.pop("擷取成功：取得新線索", UITheme.SUCCESS, main.inspector.get_global_rect().grow(-60), [main.choice_box.get_global_rect()])
	main.popups.pop("標記失敗（-5 Token）", UITheme.DANGER, main.header_hbox.get_global_rect(), [main.choice_box.get_global_rect()])
	await shot(id, "feedback")
	main.popups.clear()
	main.show_file("陳立 — 行事曆（3 月）", FileAccess.get_file_as_string("res://story/zh_TW/files/cal_chen.txt"), "cal_chen")
	await shot(id, "file")
	main._close_file()
	main.thought_box.mood = "uneasy"
	await shot(id, "uneasy")
	main.thought_box.mood = "calm"
	root.size = Vector2i(520, 760)
	await frames(16)
	main.thought_box.interject(HintAgent.SPEAKER, ["請先核對便條和停用紀錄的來源。"], {"head": "LYCORIS · 支援助理", "head_short": "LYCORIS"})
	await shot(id, "narrow_lycoris")
	main.thought_box.end_interjection()
	main.board.open()
	await shot(id, "narrow_board")
	main.board.close()
	root.size = Vector2i(1920, 1080)
	await shot(id, "wide")
	root.size = Vector2i(1024, 720)
	await shot(id, "medium")
	root.size = Vector2i(1280, 720)
	await frames(16)

## Play a fresh prologue to its actual dead-account choice, no invented chat.
func thriller_state() -> void:
	root.size = Vector2i(1280, 720)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main.apply_palette(UITheme.DEFAULT_PALETTE, false)
	main._fast = true
	gs.text_speed = 0.01
	var guard := 0
	var reached := false
	while guard < 8000:
		guard += 1
		await process_frame
		var choices: Array = main.choice_box.get_children().filter(func(b): return b is ChoiceButton and not b.disabled and not b.is_queued_for_deletion())
		if choices.is_empty():
			continue
		if not main._live.is_empty() and main._live.char.id == "chen":
			reached = true
			break
		if guard % 5 == 0:
			choices.back().pressed.emit()
	assert(reached, "real prologue reaches the 02:13 account")
	main._fast = false
	main.popups.clear()
	await shot(UITheme.DEFAULT_PALETTE, "0213")
	root.size = Vector2i(520, 760)
	await frames(16)
	await main._scroll_to_bottom()
	await shot(UITheme.DEFAULT_PALETTE, "0213_narrow")
	main.queue_free()
	await frames()

func _run() -> void:
	assert(DisplayServer.get_name() != "headless", "Visual captures need a renderer")
	UITheme.scale_override = 1.0
	Prefs.load_prefs()
	var previous_palette := UITheme.palette_id
	var previous_motion := Prefs.reduce_motion
	Prefs.reduce_motion = true
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	root.borderless = true
	root.position = Vector2i.ZERO
	root.size = Vector2i(1280, 720)
	await frames()
	gs = root.get_node("GameState")
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames()
	main._fast = true
	gs.text_speed = 0.01
	var guard := 0
	while not main._choices_shown() and guard < 6000:
		guard += 1
		await process_frame
	assert(guard < 6000, "Story must reach choices before capture")
	main._fast = false
	# Stable authored evidence and a short contrasting IRIS reply. Runner stays
	# waiting on the original choice; captures never commit a narrative branch.
	await main._add_message({"kind": "ai", "speaker": "IRIS", "name": "IRIS", "text": "我是 IRIS v2。這份紀錄的來源，需要再核對。", "spans": [], "attrs": {}})
	gs.add_clue("predecessor", {"who": "林以真", "when": "3/15（一）09:12"})
	gs.add_clue("report_policy", {"who": "林以真", "when": "3/15（一）09:13"})
	gs.add_clue("note_dont_ask", {"who": "林以真", "when": "3/15（一）09:14"})
	gs.add_clue("v1_shutdown", {"who": "許蔓", "when": "3/15（一）18:07"})
	gs.try_hypothesis(["predecessor", "report_policy"])
	gs.set_presence("chen", "online", "帳號狀態：啟用中")
	main.thought_box.add_thought("有人留下了便條。我要比較的是來源，不只是內容。", [], true, {"kind": "think", "who": "IRIS"})
	await frames()
	var base_entries: Array = main.thought_box.entries.duplicate(true)
	for id in UITheme.PALETTE_IDS:
		root.size = Vector2i(1280, 720)
		main.apply_palette(id, false)
		main.popups.clear()
		await frames(12)
		await main._scroll_to_bottom()
		await shot(id, "chat")
		main.board.open()
		await frames(12)
		main.board.toggle_select("predecessor")
		await shot(id, "board")
		main.board.clear_draft()
		main.board.close()
		# The same populated inspector, with a real file-row focus to show its
		# interactive layer rather than duplicating the chat beauty shot.
		var file_row: Button = main._file_row("cal_chen")
		file_row.grab_focus()
		await shot(id, "inspector")
		file_row.release_focus()
		main.thought_box.interject(HintAgent.SPEAKER, ["請先核對便條和停用紀錄的來源。"], {"head": "LYCORIS · 支援助理"})
		await shot(id, "lycoris")
		main.thought_box.end_interjection()
		main.thought_box.entries = base_entries.duplicate(true)
		main.thought_box._refresh_count()
		root.size = Vector2i(520, 760)
		await frames(16)
		await main._scroll_to_bottom()
		await shot(id, "narrow_chat")
		main._set_drawer(true)
		await shot(id, "drawer")
		main._set_drawer(false)
		if id == UITheme.DEFAULT_PALETTE:
			await recommended_states()
		# Extra polish screenshots must not contaminate the next comparison.
		main.thought_box.entries = base_entries.duplicate(true)
		main.thought_box._refresh_count()
	main.queue_free()
	await frames()
	await sheet()
	await thriller_state()
	Prefs.reduce_motion = previous_motion
	UITheme.set_palette(previous_palette)
	quit(0)
