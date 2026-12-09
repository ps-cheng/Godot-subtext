extends SceneTree
## Visual check (NOT headless): plays the prologue to the 「陳立」 session, then
## saves PNGs at several window sizes into tests/screenshots/.
##   Godot_console.exe --path . -s res://tests/screenshot.gd
## Includes inspector_<w>x<h>: the inspector (narrow: drawer) with several
## clues, a hypothesis and files.
## Output files: <name>_<w>x<h>.png

const SIZES := [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1100, 700), Vector2i(900, 700), Vector2i(520, 760)]
const OUT := "res://tests/screenshots"

var main: Control
var gs: Node


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _shot(name: String, size: Vector2i) -> void:
	await _frames(4)
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var suffix := "" if UITheme.scale_override == 1.0 else "@%sx" % str(UITheme.scale_override)
	var path := "%s/%s_%dx%d%s.png" % [OUT, name, size.x, size.y, suffix]
	img.save_png(path)
	print("saved %s (%dx%d actual)" % [ProjectSettings.globalize_path(path), img.get_width(), img.get_height()])


func _resize(s: Vector2i) -> void:
	root.size = s
	await _frames(6)


func _run() -> void:
	# logical px == real px, so the breakpoints are hit exactly (pass `-- scale=1.5` to test HiDPI)
	var scale := 1.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("scale="):
			scale = float(a.substr(6))
	UITheme.scale_override = scale
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	gs = root.get_node("GameState")
	root.borderless = true
	root.position = Vector2i(0, 0)
	await _resize(SIZES[1])
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.05

	# open the calendar in the first session and mark the two clues, as a player would
	await _frames(30)
	main._open_file("cal_chen", false)
	await _frames(5)
	for l in main._file_markables:
		if is_instance_valid(l) and String(l.get_meta("plain", "")).contains("與周經理") or String(l.get_meta("plain", "")).contains("隨身碟"):
			l.select_all()
			main._last_selected = l
			main._mark_selection()
	main._close_file()

	# autoplay until the 陳立 session waits for a choice
	var guard := 0
	while guard < 6000:
		guard += 1
		await process_frame
		var btns: Array = main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
		if main.overlay.visible:
			break
		if btns.size() > 0:
			if main._live.char.id == "chen":
				break
			if guard % 5 == 0:
				btns.back().pressed.emit()
	print("reached session: %s, guard=%d" % [main._live.char.name, guard])
	await _frames(20)

	for s in SIZES:
		await _resize(s)
		await _shot("chat_chen", s)
		if main.current_mode() == UITheme.Layout.NARROW:
			main._set_drawer(true)
			await _shot("drawer", s)
			main._set_drawer(false)
		main._open_file("cal_chen", false)
		await _shot("file_calendar", s)
		main._close_file()

	# a normal session for comparison (IRIS console blocks, think lines, timestamps)
	for s in [SIZES[1], SIZES[3]]:
		await _resize(s)
		main._view_session(main._sessions[0])
		await _frames(10)
		await _shot("chat_lin", s)
	main._view_session(main._live)

	# inference board: a formed hypothesis node + a draft being connected
	var src := {"kind": "msg", "who": "林以真", "when": "3/15（一）09:12"}
	gs.add_clue("note_dont_ask", src)
	gs.add_clue("predecessor", src)
	gs.add_clue("report_policy", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	gs.add_clue("v1_shutdown", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	gs.add_clue("langheng", {"kind": "msg", "who": "周承瀚", "when": "3/15（一）14:31"})
	main.board.open()
	await _frames(6)
	main.board.connect_cards("predecessor", "report_policy")
	main._run_infer(main.board.draft_ids)
	await _frames(60)
	main.board.connect_cards("note_dont_ask", "chen_usb")
	main.board.toggle_select("langheng")
	for s in [SIZES[0], SIZES[1], SIZES[3], SIZES[4]]:
		await _resize(s)
		await _frames(6)
		await _shot("board", s)
	main.board.close()
	# inspector with several clues + a hypothesis + files (narrow: the drawer)
	for s in SIZES:
		await _resize(s)
		if main.current_mode() == UITheme.Layout.NARROW:
			main._set_drawer(true)
		await _shot("inspector", s)
		main._set_drawer(false)
	await _resize(SIZES[1])
	for fx in ["email_sample", "table_sample"]:
		var raw := FileAccess.get_file_as_string("res://tests/fixtures/%s.txt" % fx)
		for s in [SIZES[1], SIZES[3]]:
			await _resize(s)
			main.show_file(fx, raw)
			await _shot("file_" + fx, s)
			main._close_file()
	quit(0)
