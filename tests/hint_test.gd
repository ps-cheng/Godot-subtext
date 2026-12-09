extends SceneTree
## Hint agent (LYCORIS): @hint parsing, tier costs + usage log (GameState),
## HintAgent.next() priority / replay / not enough tokens, runner helpers
## (met / current / hint_tier / hints_used), and in the real UI: the button's
## states, paying tier 1 -> 2 -> 3, the speaker swap in the SAME portrait slot
## (portrait look / art folder, border + name plate colour), click-through of
## the agent's lines, back to IRIS with an IRIS line still waiting (headless).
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


func _run() -> void:
	var gs = root.get_node("GameState")
	await _frames(2)
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false
	root.size = Vector2i(1280, 720)

	# ---- syntax
	var p := ChatScriptParser.new()
	var d := p.parse_text("@hint a | has(\"x\") | 一 | 二\\n二之二 | 三\n@hint b |  | 只有一層\n@hint a | | 重複\n@hint c | | 1 | 2 | 3 | 4\n@hint e | | 1 |  | 3\n@hint f | x\n")
	check(d.defs.hints.size() == 2, "@hint: 2 valid (%d)" % d.defs.hints.size())
	check(d.defs.hints[0].id == "a" and d.defs.hints[0].cond == "has(\"x\")" and d.defs.hints[0].tiers == [["一"], ["二", "二之二"], ["三"]], "tiers, \\n splits a tier into lines %s" % [d.defs.hints[0].tiers])
	check(d.defs.hints[1].cond == "" and d.defs.hints[1].tiers.size() == 1, "empty condition, a single tier")
	check(p.errors.size() == 4, "errors: duplicate id, 4 tiers, empty tier, no tier %s" % [p.errors])
	var pro := ChatScriptParser.new()
	var pd := pro.parse_file(gs.story_path("prologue.chat"))
	check(pro.errors.is_empty() and pd.defs.hints.size() >= 6, "prologue hints parse (%d)" % pd.defs.hints.size())
	var ids: Array = pd.defs.hints.map(func(h): return h.id)
	for need in ["chen_online", "h_chen_asked", "h_seat", "zhou_finance", "lin_calendar"]:
		check(ids.has(need), "prologue has a hint for %s" % need)
	check(pd.defs.hints.all(func(h): return h.tiers.size() == 3), "every prologue hint has 3 tiers")

	# ---- costs + log (GameState)
	check(gs.HINT_COSTS == [10, 25, 50], "default costs 10 / 25 / 50")
	gs.reset(d.defs)
	var t0: int = gs.tokens()
	check(gs.hint_cost("a", 1) == 10 and gs.hint_cost("a", 3) == 50, "hint_cost by tier")
	check(gs.buy_hint("a", 1, "09:00") == 10 and gs.tokens() == t0 - 10 and gs.hint_tiers.a == 1, "buy tier 1: -10")
	check(gs.buy_hint("a", 1) == 0 and gs.tokens() == t0 - 10, "re-reading a bought tier is free")
	check(gs.buy_hint("a", 2) == 25 and gs.hint_log.size() == 2 and gs.hint_log[1].tier == 2 and gs.hint_log[1].cost == 25, "tier 2 logged (%s)" % [gs.hint_log])
	check(gs.hint_spent() == 35, "hint_spent")

	# ---- HintAgent.next: first active with tiers left, replay, tokens
	var yes := func(c: String) -> bool: return c != "has(\"x\")" or gs.clues.has("x")
	gs.reset(d.defs)
	var st := HintAgent.next(d.defs.hints, yes, gs)
	check(st.ok and st.id == "b" and st.tier == 1 and st.cost == 10, "inactive 'a' skipped -> 'b' tier 1 (%s)" % [st])
	gs.clues["x"] = true
	st = HintAgent.next(d.defs.hints, yes, gs)
	check(st.id == "a" and st.tier == 1, "file order = priority: 'a' first once active")
	gs.buy_hint("a", 1); gs.buy_hint("a", 2); gs.buy_hint("a", 3)
	st = HintAgent.next(d.defs.hints, yes, gs)
	check(st.id == "b", "'a' fully bought -> the next active hint")
	gs.buy_hint("b", 1)
	st = HintAgent.next(d.defs.hints, yes, gs)
	check(st.ok and st.replay and st.id == "a" and st.tier == 3 and st.cost == 0, "all bought -> replay the first active hint's last tier for free")
	gs.reset(d.defs)
	gs.set_var("tokens", 5)
	st = HintAgent.next(d.defs.hints, yes, gs)
	check(not st.ok and st.reason == "tokens" and st.cost == 10, "not enough tokens -> disabled (reason tokens)")
	check(HintAgent.next([], yes, gs).reason == "none", "no hints -> reason none")

	# ---- the real UI
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.02
	var tb: ThoughtBox = main.thought_box
	var guard := 0
	while guard < 4000 and main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button).is_empty():
		guard += 1
		await process_frame
	await _frames(4)
	check(main.runner.current("lin") and main.runner.met("lin") and not main.runner.met("xu"), "runner: current(\"lin\"), met(\"lin\"), not met(\"xu\")")
	var hb: Button = tb.hint_button
	check(hb != null and hb.get_parent() == tb._head and hb.is_visible_in_tree(), "hint button lives in the IRIS zone head row, visible")
	var hs: Dictionary = main.hint_state()
	check(hs.ok and hs.id == "lin_marks" and hs.tier == 1 and not hb.disabled and hb.text.contains("10"), "lin's session: lin_marks tier 1 offered (%s)" % hb.text)
	var portrait_before: IrisPortrait = tb.portrait
	var pos_before := tb.portrait.position
	var tok: int = gs.tokens()
	main._fast = false
	await _click_hint(main)
	await _frames(2)
	check(gs.tokens() == tok - 10 and gs.hint_log.size() == 1 and gs.hint_log[0].id == "lin_marks" and gs.hint_log[0].session == "lin", "tier 1 costs 10, logged with the session")
	check(main.popups.last_text() == "-10 Token", "popup \"-10 Token\"")
	var pop_r: Rect2 = main.popups.live().back().rect
	check(not pop_r.intersects(hb.get_global_rect()), "popup clear of the hint button")
	check(tb.is_interjecting() and tb._shown_speaker() == HintAgent.SPEAKER, "LYCORIS is speaking in the zone")
	check(tb.portrait == portrait_before and tb.portrait.position == pos_before and tb.find_children("*", "IrisPortrait", true, false).size() == 1, "same portrait slot (node + position)")
	check(tb.portrait.shape == "lycoris" and tb.portrait.art_folder == HintAgent.ART_DIR, "portrait swapped to LYCORIS (shape + art folder)")
	var has_png := FileAccess.file_exists(HintAgent.ART_DIR + "/neutral.png")
	check(not has_png or tb.portrait.current_art() != null, "assets/agents/lycoris/*.png used when present (%s)" % has_png)
	check(tb.plate_style().border_color == HintAgent.COLOR and tb._display_color() == HintAgent.COLOR, "name plate + zone border in LYCORIS red")
	check(tb._bubble_head.text == tr("UI_HINT_HEAD_TIER") % [1, 3], "name plate 「%s」" % tb._bubble_head.text)
	check(tb.interjection_text() == "林以真小姐的訊息裡，有兩處值得記下。", "tier 1 line shown: %s" % tb.interjection_text())
	check(hb.disabled, "button disabled while LYCORIS replies")
	check(tb.entries.back().speaker == HintAgent.SPEAKER, "the hint line is in the history (speaker lycoris)")
	tb.advance()   # finish reveal
	check(tb.more_shown(), "▼ while the agent's line waits")
	var done := [false]
	tb.interjection_done.connect(func(): done[0] = true, CONNECT_ONE_SHOT)
	tb.advance()
	await _frames(2)
	check(done[0] and not tb.is_interjecting(), "click dismisses the last line -> interjection_done")
	check(tb.portrait.shape == "iris" and tb.portrait.color == ThoughtBox.MOODS.calm and tb._bubble_head.text == tr("UI_THOUGHT_HEAD"), "back to IRIS (look, colour, plate)")
	# tier 2, 3
	hs = main.hint_state()
	check(hs.tier == 2 and hs.cost == 25 and hb.text.contains("25"), "next press: tier 2 for 25 (%s)" % hb.text)
	tok = gs.tokens()
	main._fast = true    # lines show at once
	main.request_hint()
	check(gs.tokens() == tok - 25 and tb.interjection_left() == 1, "tier 2: -25, two lines (\\n)")
	tb.advance(); tb.advance()
	await _frames(1)
	tok = gs.tokens()
	main.request_hint()
	check(gs.tokens() == tok - 50 and tb._bubble_head.text == tr("UI_HINT_HEAD_TIER") % [3, 3], "tier 3: -50 (the answer)")
	tb.end_interjection()
	hs = main.hint_state()
	check(hs.id == "lin_calendar" and hs.tier == 1, "lin_marks exhausted -> next active hint (lin_calendar)")
	check(main.runner.hint_tier("lin_marks") == 3 and main.runner.hints_used() == 3, "runner.hint_tier / hints_used for the story")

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
	check(tb.is_interjecting() and not tb.bubble.visible, "hint shows on top of the waiting IRIS line")
	while tb.is_interjecting():
		tb.advance()
	await _frames(2)
	check(tb.bubble.visible and tb.bubble_texts() == ["IRIS 等玩家點。"] and tb.is_waiting() and tb.more_shown() and not cont[0], "after the hint: the IRIS line is back, still waiting (▼)")
	tb.advance()
	await _frames(3)
	check(cont[0], "one more click continues the script")

	# ---- disabled reasons
	gs.set_var("tokens", 3)
	await _frames(1)
	check(hb.disabled and main.hint_state().reason == "tokens" and hb.tooltip_text == tr("UI_HINT_TIP_TOKENS") % int(main.hint_state().cost), "not enough tokens: disabled, tooltip says why (%s)" % hb.tooltip_text)
	var t_before: int = gs.tokens()
	main.request_hint()
	check(gs.tokens() == t_before and not tb.is_interjecting(), "pressing anyway does nothing")
	gs.set_var("tokens", 600)
	var real_view: Dictionary = main._viewed
	main._viewed = {"char": {"id": "someone_else"}}
	check(main.hint_state().reason == "past", "viewing another session -> disabled (reason past)")
	main._viewed = real_view
	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
