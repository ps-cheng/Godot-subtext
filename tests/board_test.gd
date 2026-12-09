extends SceneTree
## Inference board, message hierarchy, motion and sound (headless).
##   Godot_console.exe --headless --path . -s res://tests/board_test.gd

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


func _click_button(box: Control) -> bool:
	for b in box.get_children():
		if b is Button and not b.disabled and not b.is_queued_for_deletion():
			b.pressed.emit()
			return true
	return false


func _run() -> void:
	var gs = root.get_node("GameState")
	var sfx = root.get_node("Sfx")
	await _frames(2)  # autoload _ready() runs on the first frame
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false

	# ---- sound: everything is synthesized in code
	for n in ["tick0", "tick1", "tick2", "notify", "click", "error", "clue", "success", "hum"]:
		var st = sfx.stream(n)
		check(st != null and st.data.size() > 100, "sfx '%s' synthesized (%d bytes)" % [n, st.data.size() if st else 0])
	check(sfx.stream("hum").loop_mode == AudioStreamWAV.LOOP_FORWARD, "ambient hum loops")
	check(AudioServer.get_bus_index("SFX") >= 0 and AudioServer.get_bus_index("Ambient") >= 0, "SFX + Ambient buses exist")
	var was: bool = Prefs.muted
	check(sfx.toggle_mute() == not was and AudioServer.is_bus_mute(0) == not was, "toggle_mute mutes the master bus")
	sfx.set_muted(false)
	check(not AudioServer.is_bus_mute(0), "unmuted again")

	# ---- motion
	Prefs.reduce_motion = false
	Motion.fast = false
	check(Motion.t(1.0) == 1.0 and not Motion.instant(), "motion: normal")
	Motion.fast = true
	check(is_equal_approx(Motion.t(1.0), Motion.FAST_SCALE) and Motion.instant(), "motion: fast shortens")
	Motion.fast = false
	Prefs.reduce_motion = true
	check(Motion.t(1.0) == 0.0 and Motion.reduced(), "motion: reduce-motion -> 0")
	Prefs.reduce_motion = false

	# ---- main screen, stop at the first choice
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.02
	var guard := 0
	while guard < 4000 and main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button).is_empty():
		guard += 1
		await process_frame
	check(guard < 4000, "reached the first choice (frames=%d)" % guard)
	var board = main.board
	check(board != null and not board.is_open(), "board exists and starts closed")

	# ---- message hierarchy
	var box: VBoxContainer = main._live.box
	var human_ok := false
	var stamp_re := RegEx.create_from_string("^\\d\\d:\\d\\d$")
	# messages come in groups (same speaker in a row): name + HH:MM once on top, then bubbles
	var lin_group: VBoxContainer = null
	for g in box.get_children():
		if g is VBoxContainer and String(g.get_meta("group", "")).begins_with("human:"):
			var head: HBoxContainer = g.get_child(0)
			human_ok = head.get_child_count() == 2 and stamp_re.search(head.get_child(1).text) != null and g.get_child(1) is MarginContainer and g.get_child(1).theme_type_variation == UITheme.V_ROW_HUMAN
			if String(g.get_meta("group")) == "human:lin":
				lin_group = g
	check(human_ok, "human message group: name + HH:MM timestamp on top, then the bubble rows")
	check(lin_group != null and lin_group.get_child_count() >= 3, "consecutive messages of 林以真 share ONE group, the name is not repeated (%d rows)" % (lin_group.get_child_count() - 1 if lin_group else 0))
	if lin_group != null:
		var names := 0
		for l in lin_group.find_children("*", "Label", true, false):
			if l.text == "林以真":
				names += 1
		check(names == 1, "the name shows once per group (%d)" % names)
		# bubble width follows the content: a short line is narrower than a long one
		var widths: Array = []
		for r in lin_group.get_children():
			if r is MarginContainer:
				var p: PanelContainer = r.get_child(0).get_child(0)
				widths.append([p.size.x, float(p.get_meta("natural_w", 0.0)), r.size.x])
		var short_ok := false
		var cap_ok := true
		for w in widths:
			short_ok = short_ok or w[0] < w[2] * 0.75
			cap_ok = cap_ok and w[0] <= w[2] + 0.5 and w[0] >= minf(w[1], w[2] - 80.0) - 1.0
		check(short_ok and cap_ok, "bubble widths follow their text, capped by the column %s" % [widths])
	check(main.theme.get_font("normal_font", UITheme.V_TEXT_IRIS) == UITheme.mono(), "IRIS text uses the mono font")
	var t0: String = main._stamp(main._live)
	await main._add_message({"kind": "ai", "speaker": "IRIS", "name": "IRIS", "text": "測試輸出。", "spans": [], "attrs": {}})
	var iris_group: Control = box.get_child(box.get_child_count() - 1)
	var iris_row: Control = iris_group.get_child(iris_group.get_child_count() - 1)
	var panel: PanelContainer = iris_row.get_child(0).get_child(0)
	check(panel.theme_type_variation == UITheme.V_BLOCK_AI, "IRIS output is a flat console block (not a bubble)")
	var line: HBoxContainer = panel.get_child(0)
	check(line.get_child(0).text == ">" and line.get_child(0).theme_type_variation == UITheme.V_IRIS_PREFIX, "IRIS output has a > prompt")
	var body: RichTextLabel = line.get_child(1)
	check(body.get_meta("plain") == "測試輸出。" and body.text.contains("測試輸出。"), "IRIS body text complete (fast mode: no typewriter)")
	check(main._caret_body == body, "caret follows the latest IRIS output")
	var ihead: HBoxContainer = iris_group.get_child(0)
	check(String(iris_group.get_meta("group", "")).begins_with("ai:") and stamp_re.search(ihead.get_child(ihead.get_child_count() - 1).text) != null, "IRIS group: IRIS + HH:MM on top")
	var rows_before := box.get_child_count()
	await main._add_message({"kind": "think", "speaker": "思考", "name": "思考", "text": "內心獨白", "spans": [], "attrs": {}})
	check(box.get_child_count() == rows_before, "think line is NOT added to the chat log")
	check(main.thought_box.entries.back().text == "內心獨白" and main.thought_box.bubble_texts().back() == "內心獨白", "think line goes to the IRIS thought box")
	check(main._caret_body == null, "next message removes the caret")
	var t1: String = main._stamp(main._live)
	check(t1 >= t0, "clock never runs backwards (%s -> %s)" % [t0, t1])
	# the clock advances with messages and `time()` resets it
	var vc0: float = main._live.vc.secs
	await main._add_message({"kind": "human", "speaker": "lin", "name": "林以真", "text": "一二三四五六七八九十", "spans": [], "attrs": {}})
	check(main._live.vc.secs > vc0, "each message advances the session clock")
	main._on_clock_changed("3/15（一）10:00")
	check(main._stamp(main._live) == "10:00", "do time() resets the clock")

	# ---- reduce motion: IRIS output appears at once, no title card
	Prefs.reduce_motion = true
	main._fast = false
	await main._add_message({"kind": "ai", "speaker": "IRIS", "name": "IRIS", "text": "很長的一段文字，用來確認減少動態時不會逐字顯示。", "spans": [], "attrs": {}})
	check(main._caret_body != null and not main._caret_body.text.contains("[color=#00000000]很"), "reduce motion: IRIS text is not typed out")
	var t_start := Time.get_ticks_msec()
	await main._show_title_card(main._live.char, "3/16（二）02:13")
	check(Time.get_ticks_msec() - t_start < 100 and not main._title_card.visible, "reduce motion: no title card")
	Prefs.reduce_motion = false
	main._fast = true

	# ---- clue sources: marking a message records who + in-game time
	await main._add_message({"kind": "human", "speaker": "lin", "name": "林以真", "text": "不要問IRIS", "spans": [{"id": "note_dont_ask", "from": 0, "to": 7}], "attrs": {}})
	var lbl: RichTextLabel = main._markable.back()
	if lbl != null:
		lbl.select_all()
		main._last_selected = lbl
		main._mark_selection()
		var src: Dictionary = gs.clue_sources.get("note_dont_ask", {})
		check(gs.clues.has("note_dont_ask") and src.get("who", "") == "林以真" and String(src.get("when", "")).contains("3/15"), "mark -> clue with source %s" % [src])
	# a clue given by script gets the live session as source
	gs.add_clue("v1_shutdown")
	check(gs.clue_sources.has("v1_shutdown") and gs.clue_sources.v1_shutdown.kind == "script", "script clue gets a source")
	gs.add_clue("predecessor", {"kind": "msg", "who": "林以真", "when": "3/15（一）09:12"})
	gs.add_clue("report_policy", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	gs.add_clue("langheng", {"kind": "msg", "who": "周承瀚", "when": "3/15（一）14:31"})
	await _frames(2)
	check(main.get_node("%ClueList").get_child_count() == 5, "inspector keeps a compact list of 5 clues")

	# ---- board: open (Tab), cards
	check(not board.is_open(), "board closed before Tab")
	var ev := InputEventKey.new()
	ev.keycode = KEY_TAB
	ev.pressed = true
	main._input(ev)
	await _frames(4)
	check(board.is_open(), "Tab opens the board")
	check(board.cards.size() == 5 and board.cards.has("predecessor"), "one card per clue (%d)" % board.cards.size())
	var inside := true
	for c in board.cards.values():
		var r := Rect2(c.position, c.size)
		inside = inside and Rect2(Vector2.ZERO, board.canvas.size).grow(1.0).encloses(r)
	check(inside, "all cards are laid out inside the canvas")
	var card = board.cards["predecessor"]
	check(card is TextClueCard and card.kind == "text", "a clue without `kind` is a text card")
	check(card.source_label.text == "林以真" and card.time_label.text.contains("3/15") and card.title_label.text == gs.clue_def("predecessor").name, "card shows source + in-game time + text")
	check(Rect2(Vector2.ZERO, card.size).has_point(card.pin_point()), "the push-pin sits on the card")
	check(board.canvas.get_child(board.canvas.get_child_count() - 1) == board.canvas.top, "pins layer is drawn above the cards")
	var tie: Array = board.canvas.ties("predecessor", "report_policy")
	var ra := Rect2(board.cards["predecessor"].position, board.cards["predecessor"].size)
	var rb := Rect2(board.cards["report_policy"].position, board.cards["report_policy"].size)
	check(ra.has_point(tie[0]) and rb.has_point(tie[1]) and tie[0].distance_to(rb.get_center()) < ra.get_center().distance_to(rb.get_center()), "a thread is pinned just inside each card, on the side facing the other card")
	check(tie[0].distance_to(board.cards["predecessor"].position + board.cards["predecessor"].port_center()) >= 14.0, "thread pins keep clear of the ○ ring")
	check(absf(card.tilt) <= deg_to_rad(BoardStyle.MAX_TILT_DEG) + 0.001 and card.rotation == 0.0, "paper is tilted, the card (text) is not")
	var pts := BoardStyle.thread_points(Vector2(0, 0), Vector2(200, 0))
	check(pts[pts.size() / 2].y > 4.0 and pts[0] == Vector2.ZERO and pts[pts.size() - 1].is_equal_approx(Vector2(200, 0)), "a thread sags between its two pins")

	# ---- connect: click-select fallback
	board.toggle_select("predecessor")
	board.toggle_select("report_policy")
	check(board.draft_ids == ["predecessor", "report_policy"] and board.draft_edges.size() == 1, "click-select two cards -> 1 link")
	board.toggle_select("report_policy")
	check(board.draft_ids == ["predecessor"] and board.draft_edges.is_empty(), "click again deselects and removes its link")
	board.clear_draft()
	# connect: drag card onto card (the Control drop path)
	var a = board.cards["predecessor"]
	var b = board.cards["report_policy"]
	check(b._can_drop_data(Vector2.ZERO, a.drag_data(Vector2(40, 40))), "a card can be dropped on another card")
	check(not b._can_drop_data(Vector2.ZERO, b.drag_data(Vector2(40, 40))), "...but not on itself")
	check(a.drag_data(Vector2(a.size.x - 5, 20)).mode == "link" and a.drag_data(Vector2(20, 20)).mode == "move", "ring on the right edge starts a line, body starts a move")
	b._drop_data(Vector2.ZERO, {"board": true, "mode": "move", "id": "predecessor", "grab": Vector2.ZERO})
	check(board.draft_ids.size() == 2 and board.draft_edges == [["predecessor", "report_policy"]], "drop connects the two cards")
	# dropping on empty board moves a card instead
	board.canvas._drop_data(Vector2(300, 300), {"board": true, "mode": "move", "id": "langheng", "grab": Vector2(10, 10)})
	var moved = board.cards["langheng"]
	check(moved.user_moved and moved.position.is_equal_approx(board._clamp(Vector2(290, 290))), "dropping on the surface moves the card")

	# ---- infer: success (same rules as before: GameState.try_hypothesis)
	var tokens0: int = gs.tokens()
	board.infer()
	await _frames(3)
	check(gs.hypotheses.has("h_seat_is_chen"), "board infer -> hypothesis formed")
	check(board.cards.has("h_seat_is_chen") and board.cards["h_seat_is_chen"] is HypothesisCard, "hypothesis node is a HypothesisCard")
	check(gs.tokens() == tokens0, "successful inference costs nothing")
	check(board.draft_ids.is_empty(), "draft cleared after success")
	check(board.cards.has("h_seat_is_chen") and board.cards["h_seat_is_chen"].is_hyp, "hypothesis appears as its own node")
	check(board.canvas.hyp_edges.size() == 2 and board.canvas.hyp_edges.all(func(e): return e[1] == "h_seat_is_chen"), "hypothesis linked to its 2 clue cards")
	check(main.get_node("%HypList").get_child_count() == 1, "inspector lists the hypothesis")
	# known
	board.connect_cards("predecessor", "report_policy")
	var rk: Dictionary = main._run_infer(board.draft_ids)
	check(rk.result == "known", "same combination again -> 'known'")
	board.clear_draft()

	# ---- infer: failure still costs and keeps the draft
	board.connect_cards("note_dont_ask", "langheng")
	var t1c: int = gs.tokens()
	board.infer()
	await _frames(2)
	check(gs.tokens() == t1c - gs.INFER_FAIL_COST, "failed inference costs %d tokens" % gs.INFER_FAIL_COST)
	check(board.draft_ids.size() == 2, "draft is kept after a failed inference")
	check(main.popups.last_text().contains("%d" % gs.INFER_FAIL_COST), "failure popup shown: %s" % main.popups.last_text())
	# fewer than two cards: no cost, just a hint
	board.clear_draft()
	board.toggle_select("note_dont_ask")
	var t2c: int = gs.tokens()
	board.infer()
	check(gs.tokens() == t2c, "one card selected -> hint only, no cost")
	# second hypothesis through the same path
	board.clear_draft()
	board.connect_cards("note_dont_ask", "v1_shutdown")
	board.infer()
	await _frames(2)
	check(gs.hypotheses.has("h_chen_asked_iris") and board.cards.has("h_chen_asked_iris"), "second hypothesis formed and drawn")

	# ---- card kinds: image (story def or runtime source), file snippet, unknown -> text
	gs.defs.clues["test_photo"] = {"id": "test_photo", "name": "走廊監視器截圖", "desc": "測試用", "kind": "image", "image": "res://tests/fixtures/board_photo.png"}
	gs.add_clue("test_photo", {"kind": "file", "who": "CAM-03", "when": "3/5（五）21:14"})
	var shot := ImageTexture.create_from_image(Image.create(32, 20, false, Image.FORMAT_RGB8))
	gs.add_clue("test_region", {"kind": "screen", "who": "螢幕", "when": "3/16（二）02:13", "card": {"kind": "image", "image": shot, "title": "選取的區域"}})
	gs.add_clue("test_print", {"kind": "file", "who": "請款單.pdf", "when": "", "card": {"kind": "file", "snippet": "顧問費 4,800,000"}})
	gs.add_clue("test_odd", {"kind": "msg", "who": "x", "when": "", "card": {"kind": "no_such_kind"}})
	board.refresh()
	await _frames(3)
	var ph = board.cards.get("test_photo")
	check(ph is ImageClueCard and ph.photo.texture != null and ph.caption_label.text == "走廊監視器截圖", "image kind from the clue def: photo + caption")
	check(ph != null and ph.size.y > BoardCard.BASE_H, "image card is taller than a text card")
	var rg = board.cards.get("test_region")
	check(rg is ImageClueCard and rg.photo.texture == shot and rg.caption_label.text == "選取的區域", "image kind from a runtime source (selected region)")
	var pr = board.cards.get("test_print")
	check(pr is FileSnippetCard and pr.snippet_label.text == "顧問費 4,800,000", "file kind shows a snippet")
	check(board.cards.get("test_odd") is TextClueCard, "unknown kind falls back to a text card")
	var ov := false
	for id in board.cards:
		for id2 in board.cards:
			if id < id2:
				var r1 := Rect2(board.cards[id].position, board.cards[id].size)
				ov = ov or r1.intersects(Rect2(board.cards[id2].position, board.cards[id2].size)) and not board.cards[id].user_moved and not board.cards[id2].user_moved
	check(not ov, "auto-placed cards of mixed heights don't overlap")
	board.toggle_select("test_photo")
	board.toggle_select("test_print")
	check(board.draft_edges == [["test_photo", "test_print"]], "new kinds connect like any card")
	board.clear_draft()

	# ---- layouts: wide, medium, narrow (drawer mode)
	for sz in [Vector2i(1280, 720), Vector2i(900, 700), Vector2i(520, 760)]:
		root.size = sz
		await _frames(6)
		var rp: Rect2 = Rect2(board._panel.position, board._panel.size)
		check(Rect2(Vector2.ZERO, Vector2(sz)).grow(1.0).encloses(rp), "board panel fits the window at %dx%d (mode %d)" % [sz.x, sz.y, main.current_mode()])
		var ok2 := true
		for c in board.cards.values():
			ok2 = ok2 and c.position.x >= -0.5 and c.position.x + c.size.x <= board.canvas.size.x + 0.5
		check(ok2, "cards stay inside the board horizontally at %dx%d" % [sz.x, sz.y])
	# narrow: open from the drawer's button, Esc closes
	board.close()
	check(main.get_node("%ToggleRow").visible, "narrow: header has the board button")
	main._set_drawer(true)
	check(main._drawer_open, "narrow: drawer opens")
	main.get_node("%BoardButton").pressed.emit()
	await _frames(2)
	check(board.is_open() and not main._drawer_open, "narrow: board button in the drawer opens the board (drawer closes)")
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.pressed = true
	main._unhandled_input(esc)
	check(not board.is_open(), "Esc closes the board")

	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
