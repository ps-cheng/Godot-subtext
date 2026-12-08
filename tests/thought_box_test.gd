extends SceneTree
## IRIS thought box: 思考 lines routed out of the chat log, bubble bursts,
## history (H / avatar), markable thoughts, placement at 3 breakpoints,
## reduce motion, iris_mood (headless).
##   Godot_console.exe --headless --path . -s res://tests/thought_box_test.gd

var fails := 0


func check(cond: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		fails += 1


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _think(main: Control, text: String, spans := []) -> void:
	await main._add_message({"kind": "think", "speaker": "思考", "name": "思考", "text": text, "spans": spans, "attrs": {}})


func _key(main: Control, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	main._unhandled_input(ev)


func _run() -> void:
	var gs = root.get_node("GameState")
	await _frames(2)
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false
	root.size = Vector2i(1280, 720)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.02
	var guard := 0
	while guard < 4000 and main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button).is_empty():
		guard += 1
		await process_frame
	check(guard < 4000, "reached the first choice")
	var tb: ThoughtBox = main.thought_box
	check(tb != null and tb.avatar is AiAvatar and tb.avatar.shape == "hex", "thought box with an IRIS avatar exists")

	# ---- the prologue's first thoughts went to the box, not the log
	var think_in_log := false
	for l in main._live.box.find_children("*", "Label", true, false):
		if String(l.text).contains("第一位使用者"):
			think_in_log = true
	check(not think_in_log, "prologue 思考 lines are not in the chat log")
	check(tb.entries.size() >= 1 and String(tb.entries[0].text).begins_with("第一位使用者"), "prologue thought recorded in the thought box (%d)" % tb.entries.size())
	check(tb.entries[0].session.contains("林以真"), "thought remembers its session (%s)" % tb.entries[0].session)

	# ---- bursts: consecutive thoughts stack; another message starts a new bubble
	var box: VBoxContainer = main._live.box
	var rows := box.get_child_count()
	await _think(main, "甲")
	await _think(main, "乙")
	await _think(main, "丙")
	check(box.get_child_count() == rows, "no log rows for thoughts")
	check(tb.bubble_texts().slice(-3) == ["甲", "乙", "丙"], "consecutive thoughts stack in one bubble %s" % [tb.bubble_texts()])
	await main._add_message({"kind": "human", "speaker": "lin", "name": "林以真", "text": "嗯", "spans": [], "attrs": {}})
	await _think(main, "丁")
	check(tb.bubble_texts() == ["丁"], "a thought after another message replaces the bubble %s" % [tb.bubble_texts()])
	for t in ["1", "2", "3", "4", "5", "6"]:
		await _think(main, t)
	check(tb.bubble_texts().size() == ThoughtBox.MAX_LINES and tb.bubble_texts().back() == "6", "bubble keeps at most %d lines" % ThoughtBox.MAX_LINES)
	check(tb.bubble.visible, "bubble visible after a thought")
	var n_before: int = tb.entries.size()

	# ---- thoughts are markable (parity: a [clue] inside a thought can be marked)
	await _think(main, "這裡有線索", [{"id": "v1_shutdown", "from": 3, "to": 5}])
	var lbl: RichTextLabel = tb.last_label()
	check(lbl != null and main._markable.has(lbl) and lbl.selection_enabled, "thought label is selectable + registered as markable")
	lbl.select_all()
	main._last_selected = lbl
	main._mark_selection()
	check(gs.clues.has("v1_shutdown") and gs.clue_sources.v1_shutdown.kind == "think", "marking a thought gives the clue (source: think)")
	var tok0: int = gs.tokens()
	await _think(main, "沒有線索的想法")
	var plain_lbl: RichTextLabel = tb.last_label()
	plain_lbl.select_all()
	main._last_selected = plain_lbl
	main._mark_selection()
	check(gs.tokens() == tok0 - gs.MARK_MISS_COST, "marking a thought without a clue costs like any mark miss")

	# ---- history: H, avatar click, Esc; replaced bubble labels are unregistered
	await main._add_message({"kind": "human", "speaker": "lin", "name": "林以真", "text": "好", "spans": [], "attrs": {}})
	await _think(main, "新的一輪")
	check(not main._markable.has(lbl), "labels dropped from the bubble are unregistered")
	_key(main, KEY_H)
	await _frames(2)
	check(tb.is_history_open(), "H opens the thought history")
	var hist_rtl: Array = tb.history.find_children("*", "RichTextLabel", true, false)
	check(hist_rtl.size() == tb.entries.size() and tb.entries.size() == n_before + 3, "history lists every thought (%d)" % hist_rtl.size())
	check(hist_rtl.all(func(l): return main._markable.has(l)), "history lines are markable too")
	_key(main, KEY_ESCAPE)
	check(not tb.is_history_open(), "Esc closes the history")
	check(not hist_rtl.any(func(l): return main._markable.has(l)), "closing the history unregisters its labels")
	tb.avatar.pressed.emit()
	check(tb.is_history_open(), "clicking the IRIS avatar opens the history")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	main._input(tab)
	await _frames(2)
	check(main.board.is_open() and not tb.is_history_open(), "opening the board closes the history")
	main.board.close()

	# ---- placement at 3 breakpoints
	for sz in [Vector2i(1280, 720), Vector2i(1100, 700), Vector2i(520, 760)]:
		root.size = sz
		await _frames(8)
		await _think(main, "版面測試：這是一段比較長的思考內容，用來確認泡泡在各種寬度下都不會蓋到選項。")
		await _frames(4)
		var narrow: bool = main.current_mode() == UITheme.Layout.NARROW
		var vp := Rect2(Vector2.ZERO, Vector2(sz))
		var av := Rect2(tb.avatar.position, tb.avatar.size)
		var sb: Rect2 = main.sidebar.get_global_rect()
		var br := Rect2(tb.bubble.position, tb.bubble.size)
		check(sb.encloses(av), "%dx%d: IRIS avatar sits in the sidebar column (bottom-left)" % [sz.x, sz.y])
		check(av.end.y > sz.y - 90, "%dx%d: avatar is at the bottom" % [sz.x, sz.y])
		check(vp.encloses(br) and br.size.y > 20, "%dx%d: bubble inside the window %s" % [sz.x, sz.y, br])
		var choices: Rect2 = main.get_node("%ChoiceBox").get_global_rect()
		check(not br.intersects(choices), "%dx%d: bubble does not cover the choices" % [sz.x, sz.y])
		if narrow:
			check(br.position.x >= sb.end.x, "narrow: bubble floats over the chat, right of the 72px sidebar")
			check(br.end.y <= main.bottom_margin.get_global_rect().position.y, "narrow: bubble sits above the typing line + choices")
		else:
			check(sb.encloses(br) and br.end.y <= av.position.y, "%dx%d: bubble sits above the avatar inside the sidebar" % [sz.x, sz.y])
			var list: Control = main.get_node("%SessionList")
			check(list.get_parent().get_global_rect().end.y <= av.position.y + 1.0, "%dx%d: session list ends above the avatar row" % [sz.x, sz.y])
	root.size = Vector2i(1280, 720)
	await _frames(6)

	# ---- reduce motion: the bubble is fully shown at once
	Prefs.reduce_motion = true
	main._fast = false
	await _think(main, "減少動態")
	check(tb.bubble.modulate.a == 1.0 and tb.avatar.pulse == 0.0, "reduce motion: no fade / pulse")
	Prefs.reduce_motion = false
	main._fast = true

	# ---- a new session clears the bubble
	tb.clear_bubble()
	check(not tb.bubble.visible and tb.bubble_texts().is_empty(), "clear_bubble hides the bubble")

	# ---- the same slot can be taken over by another AI (for the hint agent)
	tb.add_speaker("v1", {"name": "v1", "head": "v1 · 殘留", "color": Color("b48cff"), "shape": "diamond"})
	await _think(main, "IRIS 先想一下")
	var av_pos: Vector2 = tb.avatar.position
	var av_count := tb.find_children("*", "AiAvatar", true, false).size()
	tb.set_speaker("v1")
	check(tb.speaker == "v1" and tb.avatar.shape == "diamond" and tb.avatar.color == Color("b48cff"), "set_speaker swaps the avatar look in place")
	check(tb.avatar.position == av_pos and tb.find_children("*", "AiAvatar", true, false).size() == av_count, "no extra avatar slot: same node, same spot")
	check(tb._bubble_head.text == "v1 · 殘留" and tb.bubble.get_theme_stylebox("panel").border_color.is_equal_approx(Color(Color("b48cff"), 0.45)), "bubble header + border colour follow the speaker")
	tb.add_thought("我在這裡。", [], false, {"kind": "think", "who": "v1", "when": ""}, "測試", "02:13", "v1")
	check(tb.bubble_texts() == ["我在這裡。"], "a speaker change starts its own bubble %s" % [tb.bubble_texts()])
	check(tb.entries.back().speaker == "v1", "history entry remembers the speaker")
	tb.open_history()
	var tagged := false
	for l in tb.history.find_children("*", "Label", true, false):
		if l.text == "v1":
			tagged = true
	check(tagged, "history tags the other speaker's lines")
	tb.close_history()
	tb.set_speaker("iris")
	check(tb.avatar.shape == "hex" and tb.avatar.color == ThoughtBox.MOODS.calm and tb._bubble_head.text == tr("UI_THOUGHT_HEAD"), "set_speaker(\"iris\") reverts the look")
	tb.add_thought("又是我。", [], true, {"kind": "think", "who": "v1", "when": ""}, "測試", "02:14", "v1")
	await _think(main, "回到 IRIS")
	check(tb.bubble_texts() == ["回到 IRIS"] and tb.speaker == "iris" and tb.avatar.shape == "hex", "IRIS posting again switches back automatically")
	tb.set_speaker("v1")
	tb.clear_bubble()
	check(tb.speaker == "iris", "a new session (clear_bubble) reverts to IRIS")

	# ---- iris_mood
	var errs := []
	main.runner.script_error.connect(func(e): errs.append(e))
	main.runner.iris_mood("uneasy")
	check(tb.mood == "uneasy" and tb.avatar.color == ThoughtBox.MOODS.uneasy and gs.iris_mood == "uneasy", "do iris_mood(\"uneasy\") tints the IRIS avatar")
	main.runner.iris_mood("happy")
	check(errs.size() == 1 and tb.mood == "uneasy", "unknown mood is a script error")
	check(ChatRunner.IRIS_MOODS.all(func(m): return ThoughtBox.MOODS.has(m)) and ThoughtBox.MOODS.size() == ChatRunner.IRIS_MOODS.size(), "mood lists match")
	var p := ChatScriptParser.new()
	var d := p.parse_text("@character a | A | r\ndo session(\"a\")\ndo iris_mood(\"cold\")\n思考: 冷。\n")
	check(p.errors.is_empty() and d.body.size() == 3, "do iris_mood parses")

	# ---- sound exists and is rate limited
	var sfx = root.get_node("Sfx")
	check(sfx.stream("think") != null and sfx.stream("think").data.size() / 2.0 / sfx.RATE < 0.6, "sfx 'think' exists and is short")
	check(float(sfx.MIN_GAP.get("think", 0.0)) >= 1.0, "sfx 'think' is rate limited (>= 1 s)")

	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
