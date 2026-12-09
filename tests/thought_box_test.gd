extends SceneTree
## IRIS zone (ThoughtBox): 思考 lines routed out of the chat log, bursts,
## dialogue reveal, history (H / portrait), markable thoughts, zone layout at 5
## window sizes (nothing overlaps the zone / protruding portrait), idle quips +
## iris_quiet, reduce motion, iris_mood -> portrait state, speaker swap,
## portrait art override (headless).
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


func _mouse_ev(main: Control, p: Vector2, pressed: bool) -> InputEventMouseButton:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = p
	ev.global_position = p
	return ev


## A real left click through the viewport (GUI routing included).
func _click(main: Control, p: Vector2) -> void:
	var mm := InputEventMouseMotion.new()
	mm.position = p
	mm.global_position = p
	main.get_viewport().push_input(mm)
	main.get_viewport().push_input(_mouse_ev(main, p, true))
	await process_frame
	main.get_viewport().push_input(_mouse_ev(main, p, false))
	await process_frame


func _drag(main: Control, a: Vector2, b: Vector2, lbl: RichTextLabel) -> void:
	main.get_viewport().push_input(_mouse_ev(main, a, true))
	await process_frame
	for i in 6:
		var mm := InputEventMouseMotion.new()
		mm.position = a.lerp(b, (i + 1) / 6.0)
		mm.global_position = mm.position
		mm.button_mask = MOUSE_BUTTON_MASK_LEFT
		main.get_viewport().push_input(mm)
		await process_frame
	if lbl.get_selected_text() == "":
		lbl.select_all()   # headless: RichTextLabel may not track drag selection without a font server
	main.get_viewport().push_input(_mouse_ev(main, b, false))
	await process_frame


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
	check(tb != null and tb.portrait is IrisPortrait and tb.portrait.shape == "iris", "IRIS zone with the IRIS portrait exists")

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
	check(tb.bubble_texts() == ["丙"], "AVG: one thought line on screen at a time %s" % [tb.bubble_texts()])
	check(tb.entries.slice(-3).map(func(e): return e.text) == ["甲", "乙", "丙"], "every line is still in the history")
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
	tb.portrait.pressed.emit()
	check(tb.is_history_open(), "clicking the IRIS portrait opens the history")
	var tab := InputEventKey.new()
	tab.keycode = KEY_TAB
	tab.pressed = true
	main._input(tab)
	await _frames(2)
	check(main.board.is_open() and not tb.is_history_open(), "opening the board closes the history")
	main.board.close()

	# ---- zone layout: full width at the bottom, portrait protrudes, nothing overlaps it
	for sz in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1100, 700), Vector2i(900, 700), Vector2i(520, 760)]:
		root.size = sz
		await _frames(8)
		main._on_choices([{"text": "版面測試選項一：一段夠長的候選輸出文字，確認它不會跑到 IRIS 區裡", "cost": 0, "affordable": true, "deduction": false, "perms": []},
			{"text": "版面測試選項二", "cost": 3, "affordable": true, "deduction": true, "perms": []}])
		await _think(main, "版面測試：這是一段比較長的思考內容，用來確認文字在各種寬度下都留在 IRIS 區裡。")
		await _frames(6)
		var tag := "%dx%d" % [sz.x, sz.y]
		var narrow: bool = main.current_mode() == UITheme.Layout.NARROW
		var g := ThoughtBox.geometry(Vector2(sz), narrow)
		var zt: float = g.zone_top
		var zone := Rect2(0, zt, sz.x, sz.y - zt)
		var frame: PackedVector2Array = g.frame
		var art: Rect2 = g.art   # the character popping out of the frame (P: not clipped to the hexagon)
		var pr := Rect2(tb.portrait.position, tb.portrait.size)
		check(absf(zone.size.y - g.zone_h) < 1.0 and zone.size.y >= ThoughtBox.ZONE_MIN_H and zone.size.y >= sz.y * (0.14 if narrow else 0.165) and zone.size.y <= sz.y * 0.2, "%s: zone is full width, %.0f px tall (%.0f%%)" % [tag, zone.size.y, zone.size.y / sz.y * 100.0])
		check(absf(pr.size.y - g.zone_h * ThoughtBox.PORTRAIT_RATIO) < 1.5 and pr.size.y >= ThoughtBox.PORTRAIT_MIN_H - 0.5, "%s: portrait = PORTRAIT_RATIO x zone height (%.0f)" % [tag, pr.size.y])
		check(pr.position.x < 20.0 and pr.end.y > sz.y - 12.0 and pr.position.y < zt - pr.size.y * 0.18 and pr.position.y > zt - pr.size.y * 0.3, "%s: portrait bottom-left, protruding above the zone" % tag)
		check(tb.portrait.pops_out() and art.position.y < pr.position.y - pr.size.y * 0.05 and art.end.y <= pr.position.y + pr.size.y * (IrisPortrait.ART_CUT + 0.01) and art.position.x >= 0.0 and float(g.art_right) < g.text.position.x,
			"%s: portrait art is not clipped: it pops %.0f px above the frame, kept left of the zone text" % [tag, pr.position.y - art.position.y])
		for c in [main.sidebar, main.chat_panel, main.inspector]:
			if c.visible:
				check(c.get_global_rect().end.y <= zt + 0.5, "%s: %s ends at the zone's top" % [tag, c.name])
		var hits := func(ctl: Control) -> bool:
			var r: Rect2 = ctl.get_global_rect()
			if not ctl.is_visible_in_tree() or r.size.y < 1.0:
				return false
			var poly := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
			return r.intersects(zone.grow(-0.5)) or not Geometry2D.intersect_polygons(poly, frame).is_empty() or r.intersects(art.grow(-0.5))
		var choices: Control = main.get_node("%ChoiceBox")
		check(choices.get_children().size() >= 3 and not hits.call(choices), "%s: choices stay in the chat column, clear of the zone + portrait" % tag)
		check(not hits.call(main.get_node("%TypingLabel")), "%s: typing line clear of the portrait" % tag)
		check(not hits.call(main.scroll), "%s: chat log ends above the portrait" % tag)
		check(not hits.call(main.get_node("%SessionList").get_parent()) and not hits.call(main.get_node("%SpeedHint")), "%s: session list + hint end above the portrait" % tag)
		check(not hits.call(main.get_node("%Header")), "%s: header clear" % tag)
		var text_r := Rect2(tb.bubble.position, tb.bubble.size)
		check(zone.encloses(text_r) and text_r.position.x >= g.frame_right and tb.bubble.visible, "%s: thought text inside the zone, right of the portrait" % tag)
		check(tb.bubble_texts().back().begins_with("版面測試") and tb.last_label().get_parent().visible, "%s: the newest line is shown" % tag)
		var shown := 0.0
		for row in tb._bubble_list.get_children():
			if row.visible:
				shown += row.size.y
		check(shown <= text_r.size.y + 1.0, "%s: shown lines fit the text area (%.0f <= %.0f)" % [tag, shown, text_r.size.y])
		# clear space: zone top -> name plate, plate -> lines, lines -> window bottom
		var pad_y: float = ThoughtBox.TEXT_PAD_Y_NARROW if narrow else ThoughtBox.TEXT_PAD_Y
		var gap: float = ThoughtBox.PLATE_GAP_NARROW if narrow else ThoughtBox.PLATE_GAP
		var head_r := Rect2(tb._head.position, tb._head.size)
		check(head_r.position.y - zt >= pad_y - 0.5 and text_r.position.y - head_r.end.y >= gap - 0.5 and sz.y - text_r.end.y >= pad_y - 0.5,
			"%s: zone text padding: top %.0f, plate->lines %.0f, bottom %.0f" % [tag, head_r.position.y - zt, text_r.position.y - head_r.end.y, sz.y - text_r.end.y])
		if sz == Vector2i(1280, 720):
			# chat log room with the choices up: at least 5 typical (one-line) bubbles
			var one: Control = null
			for r in main._live.box.find_children("*", "MarginContainer", true, false):
				if r.theme_type_variation == UITheme.V_ROW_HUMAN and (one == null or r.size.y < one.size.y):
					one = r
			var sep := float(main._live.box.get_theme_constant("separation"))
			var fit: float = (main.scroll.size.y + sep) / (one.size.y + sep) if one != null else 0.0
			check(fit >= 5.0, "1280x720: chat log fits %.1f one-line bubbles with choices shown (log %.0f px, bubble %.0f px)" % [fit, main.scroll.size.y, one.size.y if one != null else 0.0])
		main.toggle_capture_mode()
		await _frames(2)
		var hint := Rect2(main.capture._hint.position, main.capture._hint.size)
		check(hint.end.y <= zt and not hits.call(main.capture._hint), "%s: capture hint above the zone" % tag)
		main.capture.cancel()
		if narrow:
			main._set_drawer(true)
			await _frames(3)
			check(main.inspector.visible and not hits.call(main.inspector), "%s: drawer ends above the zone, clear of the portrait" % tag)
			main._set_drawer(false)
		tb.open_history()
		await _frames(3)
		check(not hits.call(tb.history) and Rect2(Vector2.ZERO, Vector2(sz)).encloses(tb.history.get_global_rect()), "%s: history opens above the portrait" % tag)
		tb.close_history()
	main._clear(main.get_node("%ChoiceBox"))
	root.size = Vector2i(1280, 720)
	await _frames(6)

	# ---- AVG advance: reveal -> click finishes it -> ▼ -> the script waits -> click / Space advances
	main._fast = false
	Prefs.reduce_motion = false
	await main._add_message({"kind": "human", "speaker": "lin", "name": "林以真", "text": "嗯？", "spans": [], "attrs": {}})
	main._thought_burst = false
	var done := [0]
	var post := func(text: String, spans := []) -> void:
		await _think(main, text, spans)
		done[0] += 1
	post.call("這一行會慢慢出現，像遊戲裡的對話框。")
	check(tb.is_revealing() and tb.last_label().visible_ratio < 1.0 and tb.portrait.state == "thinking", "a thought reveals over time; portrait is thinking")
	check(not tb.more_shown(), "no ▼ while the line is still revealing")
	await _frames(3)
	var g0 := ThoughtBox.geometry(main.size, false)
	var zone_pt := Vector2(float(g0.frame_right) + 6.0, float(g0.zone_top) + float(g0.zone_h) * 0.6)
	await _click(main, zone_pt)
	check(not tb.is_revealing() and tb.last_label().visible_ratio == 1.0 and tb.portrait.state == "neutral", "a click on the zone finishes the reveal; portrait back to neutral")
	check(tb.is_waiting() and tb.more_shown() and done[0] == 0, "then ▼ shows and the script waits (does not continue)")
	await create_timer(1.2).timeout
	check(tb.is_waiting() and done[0] == 0, "the script still waits 1.2 s later (no auto-advance without F)")
	var a0: float = tb._more.modulate.a
	var blinked := false
	var tb0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - tb0 < 1500 and not blinked:
		await process_frame
		blinked = blinked or tb._more.modulate.a != a0
	check(blinked, "▼ blinks")
	await _click(main, zone_pt)
	await _frames(3)
	check(done[0] == 1 and not tb.is_waiting() and not tb.more_shown(), "a click on the zone advances: the script continues")
	# a drag that selects text on the line does NOT advance; marking works while waiting
	main._thought_burst = false
	post.call("第二行裡有線索。", [{"id": "predecessor", "from": 5, "to": 7}])
	tb.skip_reveal()
	await _frames(2)
	var l2: RichTextLabel = tb.last_label()
	var lr := l2.get_global_rect()
	await _drag(main, lr.position + Vector2(4, lr.size.y * 0.5), lr.position + Vector2(minf(lr.size.x - 4.0, 120.0), lr.size.y * 0.5), l2)
	check(tb.is_waiting() and done[0] == 1, "dragging over the text (selection) does not advance")
	check(l2.get_selected_text() != "" and main._last_selected == l2, "the drag left a selection to mark (%s)" % l2.get_selected_text())
	var clues_before: int = gs.clues.size()
	_key(main, KEY_E)
	check(gs.clues.has("predecessor") and gs.clues.size() == clues_before + 1 and tb.is_waiting() and done[0] == 1, "E marks the selected clue in the waiting line, without advancing")
	await _click(main, lr.get_center())
	await _frames(3)
	check(done[0] == 2, "a plain click on the text advances")
	# Space / Enter (before any focused button)
	for k in [KEY_SPACE, KEY_ENTER]:
		main._thought_burst = false
		post.call("鍵盤也可以。")
		await _frames(2)
		var ev := InputEventKey.new()
		ev.keycode = k
		ev.pressed = true
		main._input(ev)          # 1st: finishes the reveal
		check(not tb.is_revealing() and tb.is_waiting(), "%s finishes the reveal first" % OS.get_keycode_string(k))
		main._input(ev)          # 2nd: advances
		await _frames(3)
		check(not tb.is_waiting(), "%s advances" % OS.get_keycode_string(k))
	check(done[0] == 4, "both keyed lines continued the script (%d)" % done[0])
	# the board has the keys: Enter does not advance behind it
	main._thought_burst = false
	post.call("推論板打開時。")
	tb.skip_reveal()
	main.board.open()
	var ent := InputEventKey.new()
	ent.keycode = KEY_ENTER
	ent.pressed = true
	main._input(ent)
	check(tb.is_waiting(), "Enter does not advance while the board is open")
	main.board.close()
	tb.advance()
	await _frames(2)
	# fast mode: advances by itself, quickly
	main._fast = true
	var t0 := Time.get_ticks_msec()
	await _think(main, "快轉時自己往下走。")
	check(Time.get_ticks_msec() - t0 < 1500 and not tb.is_waiting(), "fast mode (F): the line shows at once and advances by itself (%d ms)" % (Time.get_ticks_msec() - t0))
	tb.add_thought("快轉時直接顯示。", [], false, {"kind": "think"}, "測試", "")
	check(not tb.is_revealing() and tb.last_label().visible_ratio == 1.0, "fast mode (F): the line shows at once")

	# ---- idle quips: after the conversation moved on + THOUGHT_HOLD; iris_quiet
	check(not tb.is_idle(), "a thought is current")
	tb._held = ThoughtBox.THOUGHT_HOLD
	tb._process(0.1)
	check(not tb.is_idle(), "no other message since the thought: it stays")
	tb.note_message()
	tb._process(0.1)
	await create_timer(0.3).timeout
	check(tb.is_idle() and not tb.bubble.visible and tb.bubble_texts().is_empty(), "after the hold + a new message the thought gives way to idle")
	var quips: Array = tb.idle.lines.map(func(e): return e.text)
	check(quips.has(tb.idle_text()), "idle shows a quip from iris_idle.txt (%s)" % tb.idle_text())
	var before := tb.idle_text()
	tb._idle_left = 0.0
	tb._process(0.1)
	check(tb.idle_text() != before and quips.has(tb.idle_text()), "the next quip is a different line")
	check(tb.entries.any(func(e): return e.text == "快轉時直接顯示。"), "released thoughts stay in the history")
	main.runner.iris_quiet(true)
	check(tb.quiet and gs.iris_quiet and tb.idle_text() == ThoughtBox.QUIET_TEXT, "do iris_quiet(true): no quips (%s)" % tb.idle_text())
	tb._idle_left = 0.0
	tb._process(0.1)
	check(tb.idle_text() == ThoughtBox.QUIET_TEXT, "quiet survives the rotation")
	main.runner.iris_quiet(false)
	check(not tb.quiet and quips.has(tb.idle_text()), "do iris_quiet(false): quips again")
	await _think(main, "回來工作。")
	check(not tb.is_idle() and tb.idle_text() == "", "a new thought replaces the idle line")

	# ---- IrisIdle: tags, filters, no immediate repeat, errors
	var idle := IrisIdle.new()
	idle.parse("# c\n（甲）\n[ch=0][mood=calm] （乙）\n[ch=2+] （丙）\n[ch=1,3][face=happy] （丁）\n[x=1] （戊）\n[face=smug] （己）\n[ch=0]\n")
	check(idle.lines.size() == 6 and idle.errors.size() == 3, "idle file: 6 lines, 3 errors (unknown tag, bad face, tag only) %s" % [idle.errors])
	var texts := func(ch: int, md: String) -> Array:
		return idle.candidates(ch, md).map(func(i): return idle.lines[i].text)
	check(texts.call(0, "calm").has("（乙）") and not texts.call(0, "uneasy").has("（乙）") and not texts.call(1, "calm").has("（乙）"), "[ch=0][mood=calm] filters")
	check(texts.call(2, "calm").has("（丙）") and texts.call(5, "calm").has("（丙）") and not texts.call(1, "calm").has("（丙）"), "[ch=2+] = chapter 2 on")
	check(texts.call(3, "calm").has("（丁）") and not texts.call(2, "calm").has("（丁）") and idle.lines[3].face == "happy", "[ch=1,3] list + face tag")
	var last := ""
	var repeat := false
	for i in 40:
		var e := idle.pick(0, "calm")
		repeat = repeat or e.text == last
		last = e.text
	check(not repeat, "pick never repeats the previous line")
	var shipped := IrisIdle.load_file(gs.story_path("iris_idle.txt"))
	check(shipped.errors.is_empty() and shipped.lines.size() >= 10, "story/zh_TW/iris_idle.txt parses (%d lines) %s" % [shipped.lines.size(), shipped.errors])
	check(main.chapter_number("prologue") == 0 and main.chapter_number("ch3") == 3 and tb.chapter == 0, "chapter numbers for [ch=]")
	var pro := FileAccess.get_file_as_string(gs.story_path("prologue.chat"))
	var chen_at := pro.find("do session(\"chen\"")
	check(chen_at > 0 and pro.find("do iris_quiet(true)", chen_at) > chen_at and pro.find("do iris_quiet(false)", chen_at) > pro.find("do iris_quiet(true)", chen_at), "prologue: 陳立's session is quiet")

	# ---- reduce motion: the bubble is fully shown at once
	Prefs.reduce_motion = true
	main._fast = false
	post.call("減少動態")
	await _frames(2)
	check(tb.bubble.modulate.a == 1.0 and tb.portrait.pulse == 0.0 and not tb.is_revealing(), "reduce motion: no fade / pulse / reveal")
	check(not tb.portrait.is_processing(), "reduce motion: the portrait does not animate")
	check(tb.is_waiting() and tb.more_shown() and tb._more.modulate.a == 1.0, "reduce motion: still waits for the player (▼ steady)")
	tb.advance()
	Prefs.reduce_motion = false
	main._fast = true

	# ---- a new session clears the bubble
	tb.clear_bubble()
	check(not tb.bubble.visible and tb.bubble_texts().is_empty() and tb.is_idle(), "clear_bubble (new session) clears the thought -> idle")

	# ---- the same slot can be taken over by another AI (for the hint agent)
	tb.add_speaker("v1", {"name": "v1", "head": "v1 · 殘留", "color": Color("b48cff"), "shape": "diamond"})
	await _think(main, "IRIS 先想一下")
	var av_pos: Vector2 = tb.portrait.position
	var av_count := tb.find_children("*", "IrisPortrait", true, false).size()
	tb.set_speaker("v1")
	check(tb.speaker == "v1" and tb.portrait.shape == "diamond" and tb.portrait.color == Color("b48cff"), "set_speaker swaps the portrait look in place")
	check(tb.portrait.position == av_pos and tb.find_children("*", "IrisPortrait", true, false).size() == av_count, "no extra portrait slot: same node, same spot")
	check(tb._bubble_head.text == "v1 · 殘留" and tb.plate_style().border_color == Color("b48cff") and tb.color() == Color("b48cff"), "name plate + zone border colour follow the speaker")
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
	check(tb.portrait.shape == "iris" and tb.portrait.color == ThoughtBox.MOODS.calm and tb._bubble_head.text == tr("UI_THOUGHT_HEAD"), "set_speaker(\"iris\") reverts the look")
	tb.add_thought("又是我。", [], true, {"kind": "think", "who": "v1", "when": ""}, "測試", "02:14", "v1")
	await _think(main, "回到 IRIS")
	check(tb.bubble_texts() == ["回到 IRIS"] and tb.speaker == "iris" and tb.portrait.shape == "iris", "IRIS posting again switches back automatically")
	tb.set_speaker("v1")
	tb.clear_bubble()
	check(tb.speaker == "iris", "a new session (clear_bubble) reverts to IRIS")

	# ---- iris_mood
	var errs := []
	main.runner.script_error.connect(func(e): errs.append(e))
	main.runner.iris_mood("uneasy")
	check(tb.mood == "uneasy" and tb.portrait.color == ThoughtBox.MOODS.uneasy and gs.iris_mood == "uneasy", "do iris_mood(\"uneasy\") tints the IRIS portrait frame")
	check(tb.portrait.state == "uneasy", "uneasy mood -> uneasy portrait (petals half closed)")
	main.runner.iris_mood("alert")
	check(tb.portrait.state == "glitch", "alert mood -> glitch portrait")
	tb.face_override = "happy"
	check(tb.portrait.state == "happy", "face_override wins")
	tb.face_override = ""
	main.runner.iris_mood("uneasy")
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

	# ---- portrait art override: assets/iris/<state>.png (missing state -> neutral.png)
	var dir := "user://iris_art_test"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var img := Image.create(87, 100, false, Image.FORMAT_RGBA8)
	img.fill(Color.RED)
	img.save_png(dir + "/neutral.png")
	var old_dir := IrisPortrait.art_dir
	IrisPortrait.art_dir = dir
	var pp := IrisPortrait.new()
	check(pp.art_for("neutral") != null and pp.art_for("uneasy") != null and pp.art_for("uneasy").get_size() == Vector2(87, 100), "assets/iris/<state>.png replaces the drawn figure; missing states fall back to neutral.png")
	IrisPortrait.art_dir = "user://nowhere"
	var pq := IrisPortrait.new()
	check(pq.art_for("neutral") == null, "no art -> procedural figure")
	IrisPortrait.art_dir = old_dir
	pp.free()
	pq.free()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + "/neutral.png"))

	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
