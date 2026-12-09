extends SceneTree
## Thoughts belong to the session they came from (IRIS zone follows the
## viewed session): plays the prologue, then views each ended session —
## standby (portrait asleep + dimmed, 「（待機中）」 + its last thought) or an
## authored @review; idle quips only live; a live thought arriving while a
## past session is viewed waits behind a notice, a click returns (headless).
##   Godot_console.exe --headless --path . -s res://tests/session_thoughts_test.gd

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


func _run() -> void:
	var gs = root.get_node("GameState")
	await _frames(2)
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false
	root.size = Vector2i(1280, 720)

	# ---- @review syntax
	var p := ChatScriptParser.new()
	var d := p.parse_text("@character a | A | r\n@clue c | C | x\n@review a | 一般回顧 [clue=c]線索[/clue]\n@review a#2 | 第二次 | has(\"c\")\n@review b | 沒有這個角色\n@review a#0 | 錯\n@review a\n")
	check(d.defs.reviews.size() == 3, "@review: 3 lines parsed (one names an unknown character -> validation error) (%d)" % d.defs.reviews.size())
	check(d.defs.reviews[0].char == "a" and d.defs.reviews[0].nth == 0 and d.defs.reviews[0].cond == "" and d.defs.reviews[0].spans.size() == 1, "@review a | text: every session of a, clue span kept")
	check(d.defs.reviews.size() > 1 and d.defs.reviews[1].nth == 2 and d.defs.reviews[1].cond == "has(\"c\")", "@review a#2 | text | cond")
	check(p.errors.size() == 3, "errors: unknown character, #0, missing text %s" % [p.errors])

	# ---- the real prologue
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.02
	var tb: ThoughtBox = main.thought_box
	var guard := 0
	while guard < 20000 and not main.get_node("%Overlay").visible:
		guard += 1
		await process_frame
		var box: VBoxContainer = main.get_node("%ChoiceBox")
		for b in box.get_children():
			if b is Button and not b.disabled and not b.is_queued_for_deletion() and guard % 4 == 0:
				b.pressed.emit()
				break
	check(guard < 20000 and main._sessions.size() == 4, "prologue played (4 sessions)")
	main.get_node("%Overlay").visible = false
	var keys := {}
	for e in tb.entries:
		keys[int(e.key)] = true
	check(keys.keys().size() >= 3 and tb.entries.all(func(e): return int(e.key) >= 0 and int(e.key) < 4), "every thought carries its session key %s" % [keys.keys()])
	check(String(tb.entries[0].text).begins_with("第一位使用者") and tb.entries[0].key == 0, "lin's first thought: key 0")
	var live_text: String = tb.bubble_texts().back() if tb.bubble_texts().size() > 0 else ""

	# ---- an ended session without a review: standby
	main._view_session(main._sessions[0])
	await _frames(3)
	check(tb.viewed_key() == 0 and tb.is_standby(), "lin (ended): standby")
	check(tb.portrait.state == "sleep" and tb.portrait.self_modulate == ThoughtBox.STANDBY_DIM, "standby: portrait asleep + dimmed")
	check(tb._bubble_head.text == tr("UI_THOUGHT_HEAD_STANDBY") and tb.portrait.color == ThoughtBox.STANDBY_COLOR, "standby: plate 「%s」, grey frame" % tb._bubble_head.text)
	var last0 := tb.last_thought_of(0)
	check(tb._past_box.visible and tb._past_box.get_child(0).text == tr("UI_THOUGHT_STANDBY"), "standby text 「（待機中）」")
	check(tb.past_texts() == [last0.text] and not last0.is_empty(), "standby also shows that session's last thought (%s)" % last0.get("text", ""))
	check(main._markable.has(tb._past_labels[0]), "that thought is markable")
	check(not tb.bubble.visible and tb.idle_text() == "", "the live line / idle quip is hidden")
	tb._idle_left = 0.0
	tb._process(0.1)
	check(tb.idle_text() == "" and tb.is_standby(), "no idle quips while a past session is viewed")
	check(not tb.more_shown() and not tb.can_advance(), "nothing to advance")

	# ---- an ended session with a review (zhou, the prologue's draft: not has("langheng"))
	gs.clues.erase("langheng")
	main._view_session(main._sessions[1])
	await _frames(3)
	check(tb.past_kind() == "review" and tb.past_texts().size() == 1 and String(tb.past_texts()[0]).contains("還有疑點"), "zhou: the authored review thought %s" % [tb.past_texts()])
	check(tb.portrait.state != "sleep" and tb.portrait.self_modulate == Color.WHITE and tb._bubble_head.text == tr("UI_THOUGHT_HEAD_REVIEW"), "review: IRIS awake, plate 「%s」" % tb._bubble_head.text)
	gs.add_clue("langheng")
	main._view_session(main._sessions[2])
	main._view_session(main._sessions[1])
	await _frames(2)
	check(tb.is_standby(), "review condition false (has langheng) -> standby")
	# several review lines: one at a time, ▼, click for the next
	main._data.defs.reviews.append({"char": "zhou", "nth": 1, "text": "第二句回顧。", "spans": [], "cond": "", "line": 0})
	main._data.defs.reviews.append({"char": "zhou", "nth": 2, "text": "不會出現（第 2 次）", "spans": [], "cond": "", "line": 0})
	gs.clues.erase("langheng")
	main._view_session(main._sessions[0])
	main._view_session(main._sessions[1])
	await _frames(2)
	check(tb.past_texts().size() == 1 and String(tb.past_texts()[0]).contains("還有疑點") and tb.more_shown() and tb.can_advance(), "two review lines: the first + ▼")
	check(tb.advance() and tb.past_texts() == ["第二句回顧。"] and not tb.more_shown(), "advance -> the second, no ▼ after the last")
	check(main.review_lines(main._sessions[1]).size() == 2, "#2 review does not apply to zhou's 1st session")

	# ---- back to the live session: its own last line again
	main._view_session(main._live)
	await _frames(2)
	check(tb.viewed_key() == -1 and not tb._past_box.visible and tb.portrait.self_modulate == Color.WHITE, "back live: past view gone, portrait normal")
	check(tb.bubble_texts().back() == live_text if live_text != "" else tb.idle_text() != "", "back live: the live line / idle is shown")

	# ---- a live thought arriving while a past session is viewed waits; click returns
	main._fast = false
	main._view_session(main._sessions[0])
	await _frames(2)
	var done := [false]
	var post := func() -> void:
		await main._add_message({"kind": "think", "speaker": "思考", "name": "思考", "text": "進行中的新思考。", "spans": [], "attrs": {}})
		done[0] = true
	post.call()
	await _frames(3)
	check(tb.is_standby() and not tb.bubble.visible and tb._notice.visible and not done[0], "past view keeps showing; a notice says a live thought waits; the script waits")
	check(tb.entries.back().key == main._live.key, "the new thought belongs to the live session")
	check(tb.can_advance(), "a click / Space would return to it")
	tb.advance()
	await _frames(3)
	check(main._viewed == main._live and tb.viewed_key() == -1 and tb.bubble_texts() == ["進行中的新思考。"] and not done[0], "clicking returns to the live session and shows the line (still waiting)")
	tb.skip_reveal()
	check(tb.more_shown(), "▼ there")
	tb.advance()
	await _frames(3)
	check(done[0], "then advancing continues the script")
	# a new session resets to live
	main._view_session(main._sessions[2])
	tb.clear_bubble()
	check(tb.viewed_key() == -1 and not tb._past_box.visible, "clear_bubble (new session) returns to the live view")

	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
