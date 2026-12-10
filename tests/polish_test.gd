extends SceneTree
## 2026-12 UI polish (docs/UI審查_sol.md), headless:
##   01 message groups / content-width bubbles, 02 choices = draft decisions
##   (button look, cost column 「N Token」, markers), 03 lightness layers (darkest
##   reading surface, lit choice tray), 05 narrative title fonts, 07 card weight,
##   08 sound layers, 09 current questions (@question: parser, open / answer,
##   board strip + record, inspector line, prologue sample), 10 focus after an
##   inference + 「由推論解鎖」 on first appearance, 12 minimum font size 13 +
##   brighter times, P portrait art pops out (IRIS).
##   Godot_console.exe --headless --path . -s res://tests/polish_test.gd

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


static func _lum(c: Color) -> float:
	var f := func(v: float) -> float: return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * f.call(c.r) + 0.7152 * f.call(c.g) + 0.0722 * f.call(c.b)


static func _contrast(a: Color, b: Color) -> float:
	var la := _lum(a)
	var lb := _lum(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## Smallest font size of every visible text node under n: [size, path].
func _min_font(n: Node) -> Array:
	var best := [999, ""]
	for c in n.find_children("*", "Control", true, false):
		if not (c as Control).is_visible_in_tree():
			continue
		var fs := 999
		if c is Label or c is Button or c is LineEdit:
			if c is Label and String(c.text) == "":
				continue
			if c is Button and String(c.text) == "":
				continue
			fs = c.get_theme_font_size("font_size")
		elif c is RichTextLabel:
			if String(c.text) == "":
				continue
			fs = c.get_theme_font_size("normal_font_size")
		if fs < best[0]:
			best = [fs, str(c.get_path())]
	return best


func _run() -> void:
	var gs = root.get_node("GameState")
	var sfx = root.get_node("Sfx")
	await _frames(2)
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = true
	root.size = Vector2i(1280, 720)

	# ---- 08 sound layers
	for n in ["click", "card_drop", "pin", "success"]:
		check(sfx.stream(n) != null and sfx.stream(n).data.size() > 100, "08: sfx '%s' exists (swappable: assets/sfx/%s.wav)" % [n, n])
	var secs := func(n: String) -> float: return sfx.stream(n).data.size() / 2.0 / sfx.RATE
	check(secs.call("click") <= 0.03 and float(sfx.VOLUME_DB.click) <= -14.0, "08: click is tiny and the quietest (%.3f s, %.0f dB)" % [secs.call("click"), sfx.VOLUME_DB.click])
	check(secs.call("card_drop") <= 0.1 and secs.call("pin") <= 0.06, "08: card drop / pin are short (%.2f / %.2f s)" % [secs.call("card_drop"), secs.call("pin")])
	check(secs.call("success") >= 1.0 and float(sfx.VOLUME_DB.success) > float(sfx.VOLUME_DB.card_drop), "08: inference success is the full, longer sound (%.2f s)" % secs.call("success"))

	# ---- 09 parser + rules
	var p := ChatScriptParser.new()
	var d: Dictionary = p.parse_text("@clue a | A | x\n@clue b | B | y\n@hypothesis h = a + b | H | z\n@question q1 | 為什麼？ | has(\"a\") | has(\"h\") | 因為 H\n@question q0 | 一開始就有 | |\n@question bad\n@character c | C | r\n~ s\nc: hi\n")
	check(d.defs.questions.size() == 2 and d.defs.questions[0].id == "q1" and d.defs.questions[0].open == "has(\"a\")" and d.defs.questions[0].solve == "has(\"h\")" and d.defs.questions[0].answer == "因為 H", "09: @question id | 問句 | 開啟 | 解答 | 解答文字 parsed")
	check(p.errors.size() == 1 and String(p.errors[0]).contains("@question"), "09: a @question without text is a script error (%s)" % [p.errors])
	gs.reset(d.defs)
	var have := {}
	var ev := func(c: String) -> bool: return bool(have.get(c.get_slice("\"", 1), false))
	var r: Dictionary = Questions.update(d.defs.questions, ev, gs, "3/15（一）09:12")
	check(r.opened == ["q0"] and gs.questions_in("open").size() == 1, "09: empty open condition = open from the start; q1 waits for its condition (no spoiler)")
	have["a"] = true
	r = Questions.update(d.defs.questions, ev, gs, "3/15（一）09:13")
	check(r.opened == ["q1"] and gs.questions_in("open").map(func(q): return q.id) == ["q0", "q1"], "09: q1 opens when has(\"a\")")
	have["h"] = true
	r = Questions.update(d.defs.questions, ev, gs, "3/15（一）09:14")
	check(r.solved == ["q1"] and gs.questions.q1.state == "solved" and gs.questions.q1.solved == "3/15（一）09:14", "09: answered when its solve condition holds (recorded)")
	have.erase("a")
	have.erase("h")
	r = Questions.update(d.defs.questions, ev, gs)
	check(r.opened.is_empty() and r.solved.is_empty() and gs.questions.q1.state == "solved" and gs.questions.has("q0"), "09: monotonic: never closes again")

	# ---- the real UI
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.02
	var guard := 0
	while guard < 4000 and main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button).is_empty():
		guard += 1
		await process_frame
	await _frames(4)
	check(gs.questions.is_empty() and not main._question_box.visible, "09: prologue sample question is closed at the start (opens after 陳立 is online)")

	# ---- 02 choices
	var box: VBoxContainer = main.get_node("%ChoiceBox")
	var btns: Array = box.get_children().filter(func(b): return b is Button)
	check(btns.size() >= 2 and btns.all(func(b): return b is ChoiceButton and b.theme_type_variation == UITheme.V_CANDIDATE), "02: choices are ChoiceButtons (%d)" % btns.size())
	var b0: ChoiceButton = btns[0]
	check(b0.get_theme_font("font") != UITheme.mono() and not b0.text.begins_with(">"), "02: a choice is not styled like a sent IRIS output (sans, no > prompt)")
	var sb_n: StyleBox = b0.get_theme_stylebox("normal")
	var sb_h: StyleBox = b0.get_theme_stylebox("hover")
	check(sb_n is StyleBoxFlat and (sb_n as StyleBoxFlat).border_width_top >= 1 and (sb_n as StyleBoxFlat).border_width_right >= 1 and sb_h is StyleBoxFlat and (sb_h as StyleBoxFlat).bg_color != (sb_n as StyleBoxFlat).bg_color and (sb_h as StyleBoxFlat).border_color != (sb_n as StyleBoxFlat).border_color, "02: button outline on all sides + a distinct hover state")
	check(b0.cost > 0 and b0.cost_text() == "%d Token" % b0.cost, "02: cost reads 「%s」" % b0.cost_text())
	var br: Rect2 = b0.get_global_rect()
	var cr: Rect2 = b0.cost_label.get_global_rect()
	check(br.encloses(cr) and absf(cr.end.x - (br.end.x - 12.0)) < 1.0, "02: cost in the fixed right column inside the button (one click area)")
	if btns.size() > 1 and (btns[1] as ChoiceButton).cost_label != null:
		check(absf((btns[1] as ChoiceButton).cost_label.get_global_rect().end.x - cr.end.x) < 0.5, "02: cost column aligned across choices")
	main._unlock_seen.clear()
	gs.hypotheses["h_chen_asked_iris"] = true
	main._on_choices([
		{"text": "免費的選項", "cost": 0, "affordable": true, "deduction": false, "perms": [], "has": [], "key": "t:1"},
		{"text": "推論解鎖的選項", "cost": 13, "affordable": true, "deduction": true, "perms": [], "has": ["h_chen_asked_iris"], "key": "t:2"},
		{"text": "權限選項", "cost": 40, "affordable": true, "deduction": false, "perms": ["finance"], "has": [], "key": "t:3"},
		{"text": "太貴的選項", "cost": 9999, "affordable": false, "deduction": false, "perms": [], "has": [], "key": "t:4"},
	])
	await _frames(3)
	btns = box.get_children().filter(func(b): return b is ChoiceButton and not b.is_queued_for_deletion())
	check(btns[0].cost_label == null and btns[0].cost_text() == "", "02: a free choice leaves the cost column empty")
	check(btns[1].text.begins_with("◆ ") and btns[1].get_theme_color("font_color") == UITheme.INVESTIGATION, "02: ◆ deduction marker uses investigation token")
	check(btns[2].text.begins_with("■ ") and btns[2].text.ends_with("（財務系統）") and btns[2].get_theme_color("font_color") == UITheme.PERM, "02: ■ yellow + （權限名） kept (%s)" % btns[2].text)
	check(btns[3].disabled and btns[3].cost_label.get_theme_color("font_color") == UITheme.WARN, "02: unaffordable: disabled, cost in red")
	# ---- 10 「由推論解鎖」 the first time only
	check(btns[1].tag_text() == tr("UI_CHOICE_UNLOCKED") % gs.hypothesis_def("h_chen_asked_iris").name and btns[0].tag_text() == "" and btns[2].tag_text() == "", "10: 「%s」 on the choice unlocked by a hypothesis" % btns[1].tag_text())
	check(btns[1].get_global_rect().encloses(btns[1].tag_label.get_global_rect()), "10: the tag is inside the button")
	main._on_choices([{"text": "推論解鎖的選項", "cost": 13, "affordable": true, "deduction": true, "perms": [], "has": ["h_chen_asked_iris"], "key": "t:2"}])
	await _frames(3)
	btns = box.get_children().filter(func(b): return b is ChoiceButton and not b.is_queued_for_deletion())
	check(btns.size() == 1 and btns[0].tag_text() == "", "10: shown again later -> no tag")
	gs.hypotheses.erase("h_chen_asked_iris")
	main._on_choices([{"text": "條件是 has 但不是推論", "cost": 5, "affordable": true, "deduction": true, "perms": [], "has": ["cal_chen"], "key": "t:9"}])
	await _frames(3)
	btns = box.get_children().filter(func(b): return b is ChoiceButton and not b.is_queued_for_deletion())
	check(btns[0].tag_text() == "", "10: options gated by a clue / file get no inference tag")
	# ---- 03 lightness layers
	check(main.choice_tray_lit(), "03: the choice tray is lit while choices are up")
	var surf: Color = (main.chat_panel.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
	var rail: Color = (main.sidebar.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
	var tray: Color = (main.get_theme_stylebox("panel", UITheme.V_CHOICE_TRAY) as StyleBoxFlat).bg_color
	var btn_bg: Color = (sb_n as StyleBoxFlat).bg_color
	var layers_ok := (_lum(surf) > _lum(rail) and _lum(btn_bg) > _lum(tray)) if UITheme.is_light() else (_lum(surf) < _lum(rail) and _lum(rail) < _lum(btn_bg) and _lum(surf) < _lum(tray))
	check(layers_ok and surf != tray and surf != rail, "03: light paper / dark stage preserve reading, rail and raised-draft hierarchy")
	main._clear(box)
	await _frames(3)
	check(not main.choice_tray_lit(), "03: tray off without choices")

	# ---- 01 content-width bubbles + groups (more in board_test)
	await main._add_message({"kind": "human", "speaker": "lin", "name": "林以真", "text": "短", "spans": [], "attrs": {}})
	await main._add_message({"kind": "human", "speaker": "lin", "name": "林以真", "text": "這是一則很長很長的訊息，長到應該會碰到泡泡的最大寬度然後換行，這樣才能確認泡泡的寬度會被欄寬限制住，而不是無限延伸下去。", "spans": [], "attrs": {}})
	await _frames(4)
	var g: VBoxContainer = main._live.box.get_child(main._live.box.get_child_count() - 1)
	var rows := g.get_children().filter(func(c): return c is MarginContainer)
	var short_p: Control = rows[rows.size() - 2].get_child(0).get_child(0)
	var long_p: Control = rows[rows.size() - 1].get_child(0).get_child(0)
	check(short_p.size.x < 80.0 and long_p.size.x > short_p.size.x * 4.0 and long_p.size.x <= rows[0].size.x + 0.5, "01: bubble width follows the text (short %.0f, long %.0f, column %.0f)" % [short_p.size.x, long_p.size.x, rows[0].size.x])

	# ---- 12 minimum font size + brighter times
	check(_contrast(UITheme.STAMP, UITheme.PANEL) >= 4.5 and _contrast(UITheme.STAMP, UITheme.BG) >= 4.5 and _contrast(UITheme.STAMP, UITheme.PANEL) > _contrast(UITheme.TEXT_DIM, UITheme.PANEL), "12: times / sources (STAMP) contrast %.1f:1 on panels, stronger than TEXT_DIM in light AND dark themes" % _contrast(UITheme.STAMP, UITheme.PANEL))
	check(_contrast(BoardStyle.INK_SOFT, BoardStyle.PAPER) >= 6.0, "12: card times on paper contrast %.1f:1" % _contrast(BoardStyle.INK_SOFT, BoardStyle.PAPER))
	var src := FileAccess.get_file_as_string("res://scripts/ui/calendar_view.gd")
	check(not src.contains("FS_XS - ") and src.contains("UITheme.FS_XS, UITheme.STAMP"), "12: calendar time axis drawn at FS_XS (was FS_XS - 2) in STAMP")
	for sz in [Vector2i(1280, 720), Vector2i(520, 760)]:
		root.size = sz
		await _frames(6)
		var mf: Array = _min_font(main)
		check(mf[0] >= UITheme.FS_XS, "12: %dx%d main screen: smallest text %d px (%s)" % [sz.x, sz.y, mf[0], mf[1]])
	root.size = Vector2i(1280, 720)
	await _frames(4)
	main.show_file("陳立 — 行事曆（3 月）", FileAccess.get_file_as_string("res://story/zh_TW/files/cal_chen.txt"), "cal_chen")
	await _frames(6)
	var mf2: Array = _min_font(main.file_viewer)
	check(mf2[0] >= UITheme.FS_XS, "12: calendar: smallest text %d px (%s)" % mf2)
	var times: Array = main.file_viewer.find_children("*", "Label", true, false).filter(func(l): return l.theme_type_variation == UITheme.V_STAMP)
	check(times.size() >= 2, "12: calendar event times use the brighter STAMP style (%d)" % times.size())
	main._close_file()

	# ---- 05 narrative titles (weight + spacing, same typeface)
	var nf: Font = main.get_theme_font("font", UITheme.V_NARRATIVE)
	check(nf is FontVariation and (nf as FontVariation).spacing_glyph > 0 and main.get_theme_font_size("font_size", UITheme.V_NARRATIVE) >= UITheme.FS_L, "05: V_NARRATIVE = heavier sans + letter spacing")
	check(main.get_theme_font("font", UITheme.V_NARRATIVE_XL) is FontVariation and main.get_theme_font_size("font_size", UITheme.V_NARRATIVE_XL) == UITheme.FS_XL, "05: chapter title style V_NARRATIVE_XL")

	# ---- 09 the prologue sample: opens once 陳立 is online; board strip + inspector line
	gs.sessions_met.append("chen")
	gs.set_presence("chen", "online", "帳號狀態：啟用中")
	await _frames(3)
	check(gs.questions.has("chen_login") and gs.questions.chen_login.state == "open", "09: prologue: 「這個帳號為什麼仍能登入？」 opens after 陳立 is online")
	check(main._question_box.visible and main._question_label.text == "這個帳號為什麼仍能登入？", "09: inspector shows the open question (compact)")
	check(main.popups.last_text() == tr("TOAST_QUESTION_OPEN") % "這個帳號為什麼仍能登入？", "09: feedback 「%s」" % main.popups.last_text())
	gs.set_presence("chen", "offline", "帳號狀態：已停用")
	await _frames(2)
	check(gs.questions.chen_login.state == "open", "09: stays open after 陳立 goes offline again")
	var board = main.board   # untyped: evidence_board.gd uses the GameState autoload (unknown when -s compiles)
	gs.add_clue("predecessor", {"kind": "msg", "who": "林以真", "when": "3/15（一）09:12"})
	gs.add_clue("report_policy", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	gs.add_clue("langheng", {"kind": "msg", "who": "周承瀚", "when": "3/15（一）14:31"})
	gs.add_clue("note_dont_ask", {"kind": "msg", "who": "林以真", "when": "3/15（一）09:12"})
	main._toggle_board()
	await _frames(6)
	check(board.question_texts() == ["這個帳號為什麼仍能登入？"] and board._questions.visible, "09: the board shows 目前的疑問 %s" % [board.question_texts()])
	var ql: Label = board._q_open.get_child(0)
	check(ql.theme_type_variation == UITheme.V_NARRATIVE, "05/09: the question is a narrative title")
	# a solved question stays as a record
	gs.solve_question("chen_login", "3/16（二）02:20")
	await _frames(2)
	check(board.question_texts().is_empty() and board.answered_text().contains("✓ 這個帳號為什麼仍能登入？") and board._questions.visible, "09: answered -> kept as a record 「%s」" % board.answered_text())
	check(not main._question_box.visible, "09: inspector line hides when nothing is open")

	# ---- 10 focus after a successful inference
	board.clear_draft()
	board.toggle_select("predecessor")
	board.toggle_select("report_policy")
	var res: Dictionary = main._run_infer(board.draft_ids.duplicate())
	await _frames(3)
	check(res.result == "ok" and board.focus_ids.size() == 3 and board.focus_ids[0] == "h_seat_is_chen" and board.focus_ids.has("predecessor") and board.focus_ids.has("report_policy"), "10: focus = the new conclusion + its sources %s" % [board.focus_ids])
	check(board.cards["h_seat_is_chen"].focus_state == 1 and board.cards["predecessor"].focus_state == 1 and board.cards["langheng"].focus_state == -1, "10: focused cards glow, the others are dimmed")
	check(board.cards["langheng"].modulate.r < 0.6 and board.cards["predecessor"].modulate.r > 0.99, "10: dimmed cards are darker (%.2f)" % board.cards["langheng"].modulate.r)
	check(board.canvas.spot.has_area(), "10: a lamp pool on the cork around them")
	await create_timer(board.FOCUS_TIME + 0.4).timeout
	check(not board.is_focusing() and board.cards["langheng"].modulate.r > 0.99 and board.cards["langheng"].focus_state == 0, "10: focus ends by itself after %.1f s" % board.FOCUS_TIME)
	check(board.cards["h_seat_is_chen"].title_label.get_theme_font("font") is FontVariation, "05: the conclusion on its card uses the narrative font")

	# ---- 07 card weight (reduce motion: instant, but the states are there)
	var c = board.cards["langheng"]
	c.settle()
	check(is_equal_approx(c.lift(), 0.0) and c.scale.is_equal_approx(Vector2.ONE), "07: settle() lands at rest (reduce motion: at once)")
	Prefs.reduce_motion = false
	c._set_lift(1.0, 0.0)
	check(c.scale.x > 1.01 and c.rotation == 0.0, "07: picked up: bigger (%.3f), text never rotated" % c.scale.x)
	c.thunk()
	check(c.lift() < 0.0, "07: thunk presses it down first")
	await create_timer(0.4).timeout
	check(absf(c.lift()) < 0.01 and absf(c.scale.x - 1.0) < 0.005, "07: ...then back to rest")
	var before: Vector2 = c.position
	board._on_card_moved("langheng", before + Vector2(30, 10))
	check(c.user_moved and c.lift() > 0.5, "07: a moved card is set down from above (settle)")
	await create_timer(0.4).timeout
	check(absf(c.lift()) < 0.02, "07: ...and comes to rest")
	Prefs.reduce_motion = true
	main._toggle_board()

	# ---- P: IRIS's art pops out (LYCORIS no longer uses the portrait slot: it
	# answers in its own side panel, see hint_test)
	var tb: ThoughtBox = main.thought_box
	await _frames(2)
	check(tb.portrait.shape == "iris" and tb.portrait.art_folder == "", "P: the IRIS zone portrait is IRIS only")
	if tb.portrait.current_art() != null:
		check(tb.portrait.pops_out(), "P: IRIS art is drawn unclipped above the frame (transparent PNG)")
		var pr := Rect2(tb.portrait.position, tb.portrait.size)
		var ov := IrisPortrait.overflow_rect(pr)
		check(ov.position.y < pr.position.y and ov.end.y <= pr.position.y + pr.size.y * IrisPortrait.ART_CUT + 0.5, "P: overflow area: above the frame, down to the cut")
		tb.portrait.pop_art = false
		check(not tb.portrait.pops_out(), "P: pop_art = false -> clipped (old look)")
		tb.portrait.pop_art = true

	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
