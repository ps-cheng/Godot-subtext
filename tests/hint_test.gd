extends SceneTree
## Hint agent (LYCORIS), second version: ONE hint per @hint, one cost
## (GameState.HINT_COST), tied to the conversation being viewed.
##   - syntax: @hint id | 工作階段 | 條件 | 文字 (errors, seen() anchors)
##   - GameState.log_hint: single cost, replay free, "nothing new" free, every
##     press logged (free presses flagged)
##   - HintAgent.pick: per-session scoping (角色 / 角色#N), phase rules
##     (anchored: choice or pause; no anchor: choice only), replay
##   - the in-character line pools (lycoris_lines.txt): no repeats in a row
##   - the real UI: the button is always clickable (except LYCORIS speaking /
##     chapter end); before the anchor message is shown -> "nothing new", free;
##     after -> the hint, -20 + popup; same portrait slot, red plate; replay
##     free; an ended session viewed: its own hints / the "ended" line; an IRIS
##     line waiting for a click survives a hint on top of it (headless).
##   Godot_console.exe --headless --path . -s res://tests/hint_test.gd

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


func _click_hint(main: Control) -> void:
	var b: Button = main.thought_box.hint_button
	var p := b.get_global_rect().get_center()
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.position = p
	ev.global_position = p
	ev.pressed = false
	main._input(ev)   # records the pointer (popup anchor)
	b.pressed.emit()


func _choices(main: Control) -> Array:
	return main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and b.has_meta("choice") and not b.disabled and not b.is_queued_for_deletion())


## Waits until choices are up (true) or the guard runs out (false).
func _until_choices(main: Control) -> bool:
	var guard := 0
	while guard < 6000 and _choices(main).is_empty():
		guard += 1
		await process_frame
	await _frames(3)
	return not _choices(main).is_empty()


func _dismiss(tb: ThoughtBox) -> void:
	var g := 0
	while tb.is_interjecting() and g < 20:
		g += 1
		tb.advance()
	await _frames(2)


func _run() -> void:
	var gs = root.get_node("GameState")
	await _frames(2)
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false
	root.size = Vector2i(1280, 720)

	# ---- syntax
	var p := ChatScriptParser.new()
	var src := "@character lin | 林\n@character zhou | 周\n"
	src += "@hint a | lin | has(\"x\") and seen(\"r1\") and not seen(\"r2\") | 一\\n二\n"
	src += "@hint b | lin#2, zhou |  | 只有一句\n"
	src += "@hint a | lin | | 重複\n"
	src += "@hint c | lin | | 1 | 2 | 3\n"
	src += "@hint e | lin | | 1\\n2\\n3\\n4\n"
	src += "@hint f |  | | 沒有工作階段\n"
	src += "@hint g | lin#0 | | 第 0 次\n"
	src += "@hint h | nobody | | 沒有這個角色\n"
	src += "@hint i | lin | seen(\"nope\") | 錨點不存在\n"
	src += "lin: 你好 {ref=r1}\n- 好\n\tlin: 嗯 {ref=r2}\n"
	var d := p.parse_text(src)
	check(d.defs.hints.size() == 4, "@hint: 4 parsed (%d)" % d.defs.hints.size())
	var ha: Dictionary = d.defs.hints[0]
	check(ha.id == "a" and ha.sessions == [{"char": "lin", "nth": 0}] and ha.lines == ["一", "二"], "a: session lin, \\n splits lines (%s)" % [ha])
	check(ha.anchors == ["r1"], "anchors = positive seen() only (%s)" % [ha.anchors])
	check(d.defs.hints[1].sessions == [{"char": "lin", "nth": 2}, {"char": "zhou", "nth": 0}] and d.defs.hints[1].anchors.is_empty(), "b: lin#2 + zhou, no anchor")
	var errs := "\n".join(p.errors)
	check(p.errors.size() == 7, "7 errors (%d):\n%s" % [p.errors.size(), errs])
	check(errs.contains("id 重複") and errs.contains("只有一段文字") and errs.contains("最多 3 句") and errs.contains("角色id#N") and errs.contains("未定義的角色 nobody") and errs.contains("seen(\"nope\")"), "errors: duplicate, tiers (5 columns), 4 lines, bad session, unknown character, unknown anchor")
	var pro := ChatScriptParser.new()
	var pd := pro.parse_file(gs.story_path("prologue.chat"))
	check(pro.errors.is_empty(), "prologue parses %s" % [pro.errors])
	var ids: Array = pd.defs.hints.map(func(h): return h.id)
	for need in ["lin_marks", "lin_calendar", "zhou_finance", "xu_marks", "h_seat", "h_chen_asked", "chen_online"]:
		check(ids.has(need), "prologue has a hint %s" % need)
	check(pd.defs.hints.all(func(h): return h.lines.size() >= 1 and h.lines.size() <= 3 and h.sessions.size() >= 1), "every prologue hint: a session + 1-3 lines")
	check(pd.defs.hints.all(func(h): return h.lines.all(func(l): return String(l).length() <= 44)), "prologue hint lines are short (<= 44 chars)")

	# ---- one cost + the log (GameState)
	check(gs.HINT_COST == 20 and not gs.get_script().get_script_constant_map().has("HINT_COSTS"), "one cost: HINT_COST 20 (no tiers)")
	gs.reset(d.defs)
	var t0: int = gs.tokens()
	check(gs.log_hint("new", "a", "lin", 1, "09:00") == 20 and gs.tokens() == t0 - 20 and gs.hint_bought("a"), "new hint: -20")
	check(gs.log_hint("new", "a", "lin", 1) == 0 and gs.tokens() == t0 - 20 and gs.hint_log[1].kind == "replay" and gs.hint_log[1].free, "buying it again = a free replay")
	check(gs.log_hint("none", "", "lin", 1) == 0 and gs.tokens() == t0 - 20 and gs.hint_log[2].kind == "none" and gs.hint_log[2].free, "a 'nothing new' press: free, logged + flagged")
	check(gs.hint_spent() == 20 and gs.hints_paid() == 1 and gs.hint_log.size() == 3, "hint_spent / hints_paid count only the paid one")
	gs.set_var("tokens", 5)
	check(gs.log_hint("new", "b") == 0 and gs.hint_log.back().kind == "tokens" and not gs.hint_bought("b") and gs.tokens() == 5, "not enough tokens: free 'tokens' entry, nothing bought")

	# ---- HintAgent.pick: per session, phase, replay
	gs.reset(d.defs)
	var all_true := func(_c: String) -> bool: return true
	var h2: Array = [
		{"id": "x1", "sessions": [{"char": "lin", "nth": 0}], "cond": "", "lines": ["L1"], "anchors": []},
		{"id": "x2", "sessions": [{"char": "lin", "nth": 0}], "cond": "seen(\"r\")", "lines": ["L2"], "anchors": ["r"]},
		{"id": "x3", "sessions": [{"char": "zhou", "nth": 2}], "cond": "", "lines": ["L3"], "anchors": []},
	]
	check(HintAgent.pick(h2, "lin", 1, "choice", all_true, gs).id == "x1", "choice phase: the first hint of the session")
	check(HintAgent.pick(h2, "lin", 1, "pause", all_true, gs).id == "x2", "pause phase: only anchored hints")
	check(HintAgent.pick(h2, "lin", 1, "busy", all_true, gs).kind == "none", "busy (messages still coming): nothing")
	check(HintAgent.pick(h2, "zhou", 1, "choice", all_true, gs).kind == "none" and HintAgent.pick(h2, "zhou", 2, "choice", all_true, gs).id == "x3", "zhou#2 only in the 2nd zhou session")
	check(HintAgent.pick(h2, "xu", 1, "choice", all_true, gs).kind == "none", "another session: nothing")
	gs.log_hint("new", "x1")
	check(HintAgent.pick(h2, "lin", 1, "choice", all_true, gs).id == "x2", "bought -> the next new one first")
	gs.log_hint("new", "x2")
	var rp := HintAgent.pick(h2, "lin", 1, "choice", all_true, gs)
	check(rp.kind == "replay" and rp.id == "x2", "all bought -> replay the one bought last")
	var no_x := func(c: String) -> bool: return c == ""
	check(HintAgent.pick(h2, "lin", 1, "choice", no_x, gs).id == "x1", "condition false -> skipped")

	# ---- line pools
	var la := HintAgent.load_file(gs.story_path(HintAgent.LINES_FILE))
	check(la.errors.is_empty() and la.pools.none.size() >= 8 and la.pools.wait.size() >= 2 and la.pools.ended.size() >= 2 and la.pools.replay.size() >= 2 and la.pools.tokens.size() >= 1, "lycoris_lines.txt: pools none %d / wait / ended / replay / tokens" % la.pools.none.size())
	var prev := ""
	var rep := 0
	var seen_lines := {}
	for i in 200:
		var l := la.pick_line("none")
		if l == prev:
			rep += 1
		prev = l
		seen_lines[l] = true
	check(rep == 0 and seen_lines.size() == la.pools.none.size(), "no repeats in a row, every line used (%d)" % seen_lines.size())
	check(la.pick_line("tokens", 20).contains("20") and not la.pick_line("tokens", 20).contains("%d"), "tokens line gets the cost")
	var lb := HintAgent.new()
	lb.parse("[when=bogus] x\n只有 none\n")
	check(lb.errors.size() == 1 and lb.pick_line("wait") == "只有 none" and lb.pick_line("replay") == HintAgent.FALLBACK.replay, "unknown tag reported; empty pools fall back")

	# ---- the real UI
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.02
	var tb: ThoughtBox = main.thought_box
	var hb: Button = tb.hint_button
	check(await _until_choices(main), "first choice (lin's greeting)")
	check(hb != null and hb.get_parent() == tb._head and hb.is_visible_in_tree(), "hint button lives in the IRIS zone head row, visible")
	check(not hb.disabled and hb.text.contains("20"), "button always clickable, shows the one cost (%s)" % hb.text)
	check(not gs.seen_refs.has("lin_seat") and main.hint_phase() == "choice", "lin_seat not shown yet, phase choice")
	var hs: Dictionary = main.hint_state()
	check(hs.ok and hs.kind == "none", "before its anchor message: lin_marks is NOT offered (%s)" % hs.kind)
	var portrait_before: IrisPortrait = tb.portrait
	var pos_before := tb.portrait.position
	var tok: int = gs.tokens()
	await _click_hint(main)
	await _frames(2)
	check(tb.is_interjecting() and tb._shown_speaker() == HintAgent.SPEAKER, "nothing new: LYCORIS still appears")
	var none_line := tb.interjection_text()
	check(main._hint_lines.pools.none.has(none_line), "...with a 'nothing new' line: %s" % none_line)
	check(gs.tokens() == tok and gs.hint_log.size() == 1 and gs.hint_log[0].kind == "none" and gs.hint_log[0].free and gs.hint_log[0].session == "lin", "no tokens charged, press logged (free, session lin)")
	check(hb.disabled and main.hint_state().reason == "busy", "button disabled only while LYCORIS speaks")
	await _dismiss(tb)
	check(not hb.disabled, "clickable again")
	main._fast = true
	await _click_hint(main)
	var none2 := tb.interjection_text()
	check(none2 != none_line and main._hint_lines.pools.none.has(none2), "the next 'nothing new' line is a different one")
	await _dismiss(tb)

	# mid-reveal: after the choice, messages keep coming -> no hint can get ahead of them
	_choices(main)[0].pressed.emit()
	await _frames(1)
	check(main.hint_phase() == "busy" and main.hint_state().kind == "none" and main.hint_state().pool == "wait", "messages still coming: phase busy, the 'wait' line")
	check(await _until_choices(main), "second choice (after the note + seat messages)")
	check(gs.seen_refs.has("lin_seat"), "lin_seat shown -> seen(\"lin_seat\")")
	hs = main.hint_state()
	check(hs.kind == "new" and hs.id == "lin_marks" and hs.cost == 20, "after its anchor: lin_marks offered for 20")
	main._fast = false
	tok = gs.tokens()
	await _click_hint(main)
	await _frames(2)
	check(gs.tokens() == tok - 20 and gs.hint_log.back().id == "lin_marks" and not gs.hint_log.back().free, "-20, logged as paid")
	check(main.popups.last_text() == "-20 Token", "popup \"-20 Token\"")
	var pop_r: Rect2 = main.popups.live().back().rect
	check(not pop_r.intersects(hb.get_global_rect()), "popup clear of the hint button")
	check(tb.portrait == portrait_before and tb.portrait.position == pos_before and tb.find_children("*", "IrisPortrait", true, false).size() == 1, "same portrait slot (node + position)")
	check(tb.portrait.shape == "lycoris" and tb.portrait.art_folder == HintAgent.ART_DIR, "portrait swapped to LYCORIS (shape + art folder)")
	check(tb.plate_style().border_color == HintAgent.COLOR and tb._display_color() == HintAgent.COLOR, "name plate + zone border in LYCORIS red")
	check(tb._bubble_head.text == tr("UI_HINT_HEAD"), "name plate 「%s」 (no tier)" % tb._bubble_head.text)
	var lm: Dictionary = pd.defs.hints[ids.find("lin_marks")]
	check(tb.interjection_text() == lm.lines[0] and tb.interjection_left() == lm.lines.size() - 1, "first line of lin_marks: %s" % tb.interjection_text())
	check(tb.entries.back().speaker == HintAgent.SPEAKER and int(tb.entries.back().key) == int(main._live.key), "the line is in the history, under lin's session")
	tb.advance()   # finish the reveal
	check(tb.more_shown(), "▼ while the agent's line waits")
	var done := [false]
	tb.interjection_done.connect(func(): done[0] = true, CONNECT_ONE_SHOT)
	await _dismiss(tb)
	check(done[0] and not tb.is_interjecting(), "clicks through every line -> interjection_done")
	check(tb.portrait.shape == "iris" and tb.portrait.color == ThoughtBox.MOODS.calm and tb._bubble_head.text == tr("UI_THOUGHT_HEAD"), "back to IRIS (look, colour, plate)")
	# next: lin_calendar, then replay for free
	main._fast = true
	hs = main.hint_state()
	check(hs.kind == "new" and hs.id == "lin_calendar", "next press: lin_calendar (%s)" % hs.id)
	main.request_hint()
	await _dismiss(tb)
	gs.add_clue("note_dont_ask")
	gs.add_clue("predecessor")
	tok = gs.tokens()
	hs = main.hint_state()
	check(hs.kind == "replay" and hs.id == "lin_calendar", "both bought, marks done -> replay lin_calendar")
	main.request_hint()
	var lc: Dictionary = pd.defs.hints[ids.find("lin_calendar")]
	check(gs.tokens() == tok and gs.hint_log.back().kind == "replay" and gs.hint_log.back().free, "replay is free, logged")
	check(main._hint_lines.pools.replay.has(tb.interjection_text()) and tb.interjection_left() == lc.lines.size() and tb._bubble_head.text == tr("UI_HINT_HEAD_REPLAY"), "replay: a lead-in line, then the hint again (plate 重述)")
	await _dismiss(tb)
	gs.opened_files["cal_chen"] = true
	check(main.hint_state().kind == "none", "solved -> nothing new")

	# ---- an IRIS line waiting for a click survives a hint on top of it
	main._fast = false
	main._thought_burst = false
	var cont := [false]
	var post := func() -> void:
		await main._add_message({"kind": "think", "speaker": "思考", "name": "思考", "text": "IRIS 等玩家點。", "spans": [], "attrs": {}})
		cont[0] = true
	post.call()
	tb.skip_reveal()
	await _frames(2)
	check(tb.is_waiting() and not cont[0], "IRIS line waits")
	main._fast = true
	main.request_hint()
	main._fast = false
	check(tb.is_interjecting() and not tb.bubble.visible, "LYCORIS shows on top of the waiting IRIS line")
	await _dismiss(tb)
	check(tb.bubble.visible and tb.bubble_texts() == ["IRIS 等玩家點。"] and tb.is_waiting() and tb.more_shown() and not cont[0], "after LYCORIS: the IRIS line is back, still waiting (▼)")
	tb.advance()
	await _frames(3)
	check(cont[0], "one more click continues the script")

	# ---- per conversation: play on to 周承瀚 (lin's session ended)
	main._fast = true
	var guard := 0
	while guard < 20000 and not (main._sessions.size() >= 2 and not _choices(main).is_empty()):
		guard += 1
		await process_frame
		if main._sessions.size() < 2 and guard % 5 == 0 and not _choices(main).is_empty():
			_choices(main)[0].pressed.emit()
	await _frames(3)
	check(main._sessions.size() == 2 and String(main._live.char.id) == "zhou", "zhou's session, choices up")
	hs = main.hint_state()
	check(hs.kind == "new" and hs.id == "zhou_marks", "viewing zhou: zhou's own hint (%s)" % hs.id)
	main._view_session(main._sessions[0])
	await _frames(2)
	hs = main.hint_state()
	check(hs.kind == "none" and hs.pool == "ended" and not hb.disabled, "viewing lin's ended session: nothing for it now -> the 'ended' line, still clickable")
	gs.clues.erase("predecessor")
	hs = main.hint_state()
	check(hs.kind == "replay" and hs.id == "lin_marks", "an ended session's own hint still applies (lin_marks, bought -> free)")
	tok = gs.tokens()
	main.request_hint()
	check(gs.tokens() == tok and gs.hint_log.back().session == "lin" and int(tb.entries.back().key) == int(main._sessions[0].key), "free, logged + filed under lin's session")
	await _dismiss(tb)
	gs.clues["predecessor"] = true
	main._view_session(main._live)
	await _frames(2)
	check(main.hint_state().id == "zhou_marks", "back on zhou: zhou's hint again")

	# ---- not enough tokens: still clickable, in-character line, free
	gs.set_var("tokens", 3)
	await _frames(1)
	check(not hb.disabled and main.hint_state().kind == "tokens", "not enough tokens: still clickable (kind tokens)")
	main.request_hint()
	check(gs.tokens() == 3 and main._hint_lines.pools.tokens.map(func(l): return l.replace("%d", "20")).has(tb.interjection_text()), "LYCORIS says so, nothing charged: %s" % tb.interjection_text())
	await _dismiss(tb)
	gs.set_var("tokens", 600)

	# ---- chapter end overlay: disabled
	main.overlay.visible = true
	main._refresh_hint()
	check(hb.disabled and main.hint_state().reason == "over" and hb.tooltip_text == tr("UI_HINT_TIP_OVER"), "chapter end overlay: disabled")
	var n_log: int = gs.hint_log.size()
	main.request_hint()
	check(gs.hint_log.size() == n_log and not tb.is_interjecting(), "pressing anyway does nothing")
	main.overlay.visible = false
	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
