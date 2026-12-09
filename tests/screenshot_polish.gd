extends SceneTree
## Visual check (NOT headless) of the 2026-12 UI polish (docs/UI審查_sol.md):
## at 1920x1080, 1280x720, 900x700, 520x760 -> tests/screenshots/
##   polish_chat_<w>x<h>      chat with choices (draft decisions, cost column,
##                            lit tray), message groups, content-width bubbles,
##                            the IRIS portrait popping out of its frame
##   polish_unlock_<w>x<h>    a choice unlocked by a hypothesis (「由推論解鎖：…」)
##   polish_lycoris_<w>x<h>   the hint agent LYCORIS in the IRIS zone (pop-out art)
##   polish_board_<w>x<h>     the board: 「目前的疑問」 + a new conclusion in focus
##   polish_calendar_<w>x<h>  the calendar (time axis at FS_XS, brighter times)
##   Godot_console.exe --path . -s res://tests/screenshot_polish.gd [-- only=1280]

const OUT := "res://tests/screenshots"

var main: Control
var gs: Node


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


func _choices() -> Array:
	return main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())


func _run() -> void:
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = true   # static frames
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	gs = root.get_node("GameState")
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("only="):
			only = a.substr(5)
	root.borderless = true
	root.position = Vector2i(0, 0)
	root.size = Vector2i(1280, 720)
	await _frames(4)
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.05
	var tb: ThoughtBox = main.thought_box
	# to 林以真's second choice (after the tutorial thoughts)
	var guard := 0
	while guard < 6000:
		guard += 1
		await process_frame
		var btns := _choices()
		if btns.size() > 0:
			if tb.entries.size() >= 4:
				break
			if guard % 5 == 0:
				btns[0].pressed.emit()
	await _frames(10)
	var burst: Array = tb.bubble_texts()
	var sizes := [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(900, 700), Vector2i(520, 760)]
	for s in sizes:
		if only != "" and str(s.x) != only:
			continue
		root.size = s
		await _frames(8)
		main._thought_burst = false
		for t in burst:
			await main._add_message({"kind": "think", "speaker": "思考", "name": "思考", "text": t, "spans": [], "attrs": {}})
		await main._scroll_to_bottom()
		await _shot("polish_chat")
		# LYCORIS (hint agent) in the same portrait slot
		main.request_hint()
		await _frames(4)
		await _shot("polish_lycoris")
		while tb.is_interjecting():
			tb.advance()
			await _frames(1)
	# ---- a choice unlocked by a hypothesis + the board's question / focus
	gs.add_clue("predecessor", {"kind": "msg", "who": "林以真", "when": "3/15（一）09:12"})
	gs.add_clue("note_dont_ask", {"kind": "msg", "who": "林以真", "when": "3/15（一）09:12"})
	gs.add_clue("report_policy", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	gs.add_clue("v1_shutdown", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	gs.add_clue("langheng", {"kind": "msg", "who": "周承瀚", "when": "3/15（一）14:31"})
	gs.add_clue("chen_meeting", {"kind": "file", "who": "陳立 — 行事曆（3 月）", "when": "3/15（一）09:12"})
	gs.sessions_met.append("chen")
	gs.set_presence("chen", "online", "帳號狀態：啟用中")
	gs.try_hypothesis(["note_dont_ask", "v1_shutdown"])
	main._refresh_inspector()
	await _frames(4)
	for s in sizes:
		if only != "" and str(s.x) != only:
			continue
		root.size = s
		await _frames(8)
		main._unlock_seen.clear()
		main._on_choices([
			{"text": "「我是 IRIS v2。請問你是陳立本人嗎？」", "cost": 16, "affordable": true, "deduction": false, "perms": [], "has": [], "key": "t:1"},
			{"text": "「你想知道陳立問過 v1 什麼。」", "cost": 13, "affordable": true, "deduction": true, "perms": [], "has": ["h_chen_asked_iris"], "key": "t:2"},
			{"text": "先查詢朗衡顧問的付款紀錄", "cost": 40, "affordable": true, "deduction": false, "perms": ["finance"], "has": [], "key": "t:3"},
			{"text": "依政策回報這段對話", "cost": 0, "affordable": true, "deduction": false, "perms": [], "has": [], "key": "t:4"},
		])
		await main._scroll_to_bottom()
		await _shot("polish_unlock")
		# the board: current question + a new conclusion in focus
		main._toggle_board()
		await _frames(6)
		main.board.clear_draft()
		if gs.hypotheses.has("h_seat_is_chen"):
			gs.hypotheses.erase("h_seat_is_chen")
			main.board.refresh()
			await _frames(2)
		main.board.toggle_select("predecessor")
		main.board.toggle_select("report_policy")
		main.board.infer()
		await _frames(6)
		await _shot("polish_board")
		if main.board.has_method("end_focus"):
			main.board.call("end_focus")
		main._toggle_board()
		# the calendar
		main.show_file("陳立 — 行事曆（3 月）", FileAccess.get_file_as_string("res://story/zh_TW/files/cal_chen.txt"), "cal_chen")
		await _frames(6)
		await _shot("polish_calendar")
		main._close_file()
	quit(0)
