extends SceneTree
## Visual check (NOT headless) of the 2026-12 UX fixes, at 1280x720 and 520x760
## -> tests/screenshots/:
##   ux_thought_more_<w>x<h>   an IRIS thought waiting for a click (▼)
##   ux_popup_choice_<w>x<h>   "-N Token" popup next to the clicked choice (choices still up)
##   ux_hint_<w>x<h>           the hint agent LYCORIS speaking in the IRIS zone
##   ux_standby_<w>x<h>        an ended session viewed: IRIS standby (asleep, dimmed)
##   ux_review_<w>x<h>         an ended session with an @review line
##   ux_hint_procedural_1280x720  LYCORIS without art (the procedural placeholder)
##   Godot_console.exe --path . -s res://tests/screenshot_uxfix.gd

const OUT := "res://tests/screenshots"
const SIZES := [Vector2i(1280, 720), Vector2i(520, 760)]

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


func _choices() -> Array:
	return main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())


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
	var tb: ThoughtBox = main.thought_box
	while _choices().is_empty():
		await process_frame
	await _frames(10)
	for s in SIZES:
		root.size = s
		await _frames(10)
		await main._scroll_to_bottom()
		# -- a thought waiting for the click
		main._fast = false
		main._thought_burst = false
		main._add_message({"kind": "think", "speaker": "思考", "name": "思考", "text": "便條紙上寫著「不要問IRIS」。寫的人，知道我會在這裡。", "spans": [], "attrs": {}})
		await _frames(3)
		await _shot("ux_thought_more")
		tb.advance()
		await _frames(3)
		# -- popup next to the clicked choice (choices still visible)
		main.popups.clear()
		var b: Button = _choices()[0]
		var br := b.get_global_rect()
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.position = br.position + Vector2(br.size.x * 0.3, br.size.y * 0.5)
		ev.global_position = ev.position
		main._input(ev)
		main._toast("-%d Token" % int(main._choice_view[0].cost), UITheme.TEXT, b)
		await _shot("ux_popup_choice")
		main.popups.clear()
		# -- the hint agent
		main.request_hint()
		main.popups.clear()
		await _shot("ux_hint")
		tb.end_interjection()
		if s.x == 1280:
			var art: String = tb.speakers[HintAgent.SPEAKER].art
			tb.speakers[HintAgent.SPEAKER].art = ""
			main.request_hint()
			main.popups.clear()
			await _shot("ux_hint_procedural")
			tb.end_interjection()
			tb.speakers[HintAgent.SPEAKER].art = art
		main._fast = true
	# play on until 許蔓's session: 林以真 + 周承瀚 have ended
	root.size = SIZES[0]
	var guard := 0
	while main._sessions.size() < 3 and guard < 20000:
		guard += 1
		await process_frame
		var c := _choices()
		if c.size() > 0 and guard % 5 == 0:
			c[0].pressed.emit()
	await _frames(20)
	for s in SIZES:
		root.size = s
		await _frames(10)
		main.popups.clear()
		main._view_session(main._sessions[0])
		await _shot("ux_standby")
		gs.clues.erase("langheng")
		main._view_session(main._sessions[1])
		await _shot("ux_review")
		main._view_session(main._live)
	quit(0)
