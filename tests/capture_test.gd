extends SceneTree
## Capture (擷取): @hotspot / @clue options parsing, anchor ids, cost + size
## rules, rect containment (success / miss / oversize), right-click capture,
## conditional hotspots, anchors resolving at 3 breakpoints, capture mode (C +
## drag), file / calendar / table / email anchors, captured image cards.
##   Godot_console.exe --headless --path . -s res://tests/capture_test.gd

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


func _mouse(main: Control, button: MouseButton, pos: Vector2) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	ev.position = pos
	ev.global_position = pos
	main._input(ev)


func _key(main: Control, code: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.pressed = true
	main._unhandled_input(ev)


func _drag(layer: CaptureLayer, a: Vector2, b: Vector2, release := true) -> void:
	var p := InputEventMouseButton.new()
	p.button_index = MOUSE_BUTTON_LEFT
	p.pressed = true
	p.position = a
	layer._gui_input(p)
	var m := InputEventMouseMotion.new()
	m.position = b
	m.button_mask = MOUSE_BUTTON_MASK_LEFT
	layer._gui_input(m)
	if release:
		var r := InputEventMouseButton.new()
		r.button_index = MOUSE_BUTTON_LEFT
		r.pressed = false
		r.position = b
		layer._gui_input(r)


func _forget(gs: Node, id: String) -> void:
	gs.clues.erase(id)
	gs.clue_sources.erase(id)
	gs.changed.emit()


func _run() -> void:
	var gs = root.get_node("GameState")
	await _frames(2)
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false

	# ================================================================ parsing
	var p := ChatScriptParser.new()
	var d := p.parse_text("""@clue photo | 監視器截圖 | 走廊 | kind=image, image=res://tests/fixtures/board_photo.png, caption=CAM-03
@clue memo | 請款單 | 摘錄 | kind=file, snippet=顧問費 4800000
@clue plain | 普通 | 沒有選項
@clue dot | 綠燈 | 狀態燈
@hotspot dot | header:chen.avatar, header:chen.status | presence_is("chen", "online")
@hotspot plain | calendar:3/05 9:00
""")
	check(p.errors.is_empty(), "@clue options + @hotspot parse %s" % [p.errors])
	check(d.defs.clues.photo.kind == "image" and d.defs.clues.photo.image == "res://tests/fixtures/board_photo.png" and d.defs.clues.photo.caption == "CAM-03", "@clue kind=image, image=…, caption=… are kept on the clue")
	check(d.defs.clues.memo.kind == "file" and d.defs.clues.memo.snippet == "顧問費 4800000", "@clue kind=file, snippet=…")
	check(not d.defs.clues.plain.has("kind"), "@clue without options stays plain (text card)")
	check(d.defs.hotspots.size() == 2 and d.defs.hotspots[0].anchors == ["header:chen.avatar", "header:chen.status"] and d.defs.hotspots[0].cond == "presence_is(\"chen\", \"online\")", "@hotspot: clue | anchors (comma list) | condition")
	check(d.defs.hotspots[1].cond == "", "@hotspot condition is optional")
	var p2 := ChatScriptParser.new()
	p2.parse_text("@clue a | A | x | kind=video\n@hotspot nope | header.status\n@clue b | B | x\n@hotspot b | screen:top\n@hotspot b | header.face\n@hotspot b\n")
	check(p2.errors.size() == 5, "errors: bad kind, unknown clue, unknown anchor kind, bad header part, missing anchor (%d) %s" % [p2.errors.size(), p2.errors])
	for k in ChatScriptParser.CLUE_KINDS:
		check(BoardCards.has_kind(k), "clue kind '%s' exists on the board" % k)

	# ---- anchor ids
	var a := CaptureRules.parse_anchor("header:chen.status")
	check(a.ok and a.type == "header" and a.char == "chen" and a.part == "status", "header:<char>.<part>")
	a = CaptureRules.parse_anchor("header.avatar")
	check(a.ok and a.char == "" and a.part == "avatar", "header.<part>")
	check(CaptureRules.parse_anchor("sidebar:chen").char == "chen", "sidebar:<char>")
	check(CaptureRules.parse_anchor("msg:first").ref == "first", "msg:<ref>")
	a = CaptureRules.parse_anchor("file:pay:3")
	check(a.type == "file" and a.file == "pay" and a.sub == "3", "file:<id>:<n>")
	check(CaptureRules.parse_anchor("file:pay").sub == "", "file:<id>")
	a = CaptureRules.parse_anchor("calendar:3/05 9:00")
	check(a.ok and a.file == "" and a.when == "3/5 09:00", "calendar:<M/D HH:MM> normalized (%s)" % a.get("when"))
	a = CaptureRules.parse_anchor("calendar:cal_chen:3/5 21:00")
	check(a.ok and a.file == "cal_chen" and a.when == "3/5 21:00", "calendar:<file>:<M/D HH:MM>")
	check(CaptureRules.parse_anchor("calendar:3/5").when == "3/5", "calendar:<M/D> (day header)")
	check(not CaptureRules.parse_anchor("calendar:tomorrow").ok, "bad calendar time is rejected")

	# ================================================================ cost / size / containment
	var vp := Vector2(1000, 500)
	check(is_equal_approx(CaptureRules.area_fraction(Rect2(0, 0, 100, 50), vp), 0.01), "area fraction is relative to the viewport")
	check(CaptureRules.cost(Rect2(0, 0, 10, 10), vp) == CaptureRules.MIN_COST, "tiny rect costs the minimum (%d)" % CaptureRules.MIN_COST)
	check(CaptureRules.cost(Rect2(0, 0, 316, 158), vp) == 10, "10 %% of the screen costs 10 (got %d)" % CaptureRules.cost(Rect2(0, 0, 316, 158), vp))
	check(CaptureRules.cost(Rect2(0, 0, 500, 250), vp) == 25, "25 %% (the cap) costs 25")
	check(CaptureRules.cost(Rect2(0, 0, 400, 200), vp) > CaptureRules.cost(Rect2(0, 0, 200, 100), vp), "bigger rect costs more")
	check(not CaptureRules.is_oversize(Rect2(0, 0, 500, 250), vp) and CaptureRules.is_oversize(Rect2(0, 0, 510, 250), vp), "over %d %% is oversize" % int(CaptureRules.MAX_AREA * 100))
	var target := Rect2(100, 100, 40, 20)
	check(CaptureRules.encloses(Rect2(90, 90, 60, 40), target), "rect fully around the element -> hit")
	check(CaptureRules.encloses(Rect2(101, 101, 38, 18), target), "within SLACK px still counts")
	check(not CaptureRules.encloses(Rect2(110, 90, 60, 40), target), "rect cutting the element -> miss")
	check(CaptureRules.encloses(Rect2(150, 130, -60, -40), target), "a rect dragged up-left works too")
	check(CaptureRules.MISS_COST == gs.MARK_MISS_COST, "capture miss costs the same as a mark miss (%d)" % gs.MARK_MISS_COST)
	check(CaptureRules.is_click(Rect2(0, 0, 4, 40)) and not CaptureRules.is_click(Rect2(0, 0, 20, 20)), "tiny drags are clicks")

	# ================================================================ the real screen: 陳立 session
	root.size = Vector2i(1280, 720)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.02
	var hs: Hotspots = main.hotspots
	var guard := 0
	var inactive_before_online := false
	while guard < 20000:
		guard += 1
		await process_frame
		if main.get_node("%Overlay").visible:
			break
		var live_chen: bool = not main._live.is_empty() and String(main._live.char.id) == "chen" and not main._live.get("ended", false)
		if live_chen and gs.presence_of("chen").state == "offline" and main._viewed == main._live and hs.resolve("header:chen.avatar").size() > 0:
			inactive_before_online = hs.targets().is_empty()
		var btns: Array = main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
		if btns.size() > 0:
			if live_chen and gs.presence_of("chen").state == "online":
				break
			if guard % 4 == 0:
				btns[0].pressed.emit()
	check(String(main._live.char.id) == "chen" and gs.presence_of("chen").state == "online", "reached 陳立's session after he went online (frames %d)" % guard)
	check(inactive_before_online, "conditional: before 陳立 is online his header is NOT a hotspot")
	await _frames(6)
	check(not gs.clues.has("chen_online"), "autoplay did not get the capture clue")
	var t := hs.targets()
	check(t.size() == 2 and t.all(func(x): return x.hotspot.clue == "chen_online"), "conditional: once online, avatar + status are hotspots (%d)" % t.size())

	# ---- anchors resolve at 3 breakpoints (bound to elements, not coordinates)
	for sz in [Vector2i(1280, 720), Vector2i(1100, 700), Vector2i(520, 760)]:
		root.size = sz
		await _frames(8)
		var av: Array = hs.resolve("header:chen.avatar")
		var st: Array = hs.resolve("header:chen.status")
		var view := Rect2(Vector2.ZERO, Vector2(sz))
		var exp_av: Rect2 = main._header_avatar.get_global_rect()
		check(av.size() == 1 and av[0].rect.is_equal_approx(exp_av) and view.encloses(av[0].rect), "%dx%d: header:chen.avatar -> the header avatar %s" % [sz.x, sz.y, av[0].rect if av.size() > 0 else null])
		check(st.size() == 1 and st[0].rect.has_area() and view.encloses(st[0].rect) and st[0].who == "陳立", "%dx%d: header:chen.status -> the status label (who 陳立)" % [sz.x, sz.y])
		check(hs.resolve("header:lin.status").is_empty(), "%dx%d: header:lin.* does not match while 陳立 is shown" % [sz.x, sz.y])
		var sl: Array = hs.resolve("sidebar:lin")
		check(sl.size() == 1 and view.encloses(sl[0].rect) and main.sidebar.get_global_rect().encloses(sl[0].rect), "%dx%d: sidebar:lin -> her avatar in the session list" % [sz.x, sz.y])
		# the same authored hotspot is hit by a box around the element at every size
		var hit: Array = hs.enclosed_by(exp_av.grow(6))
		check(hit.size() == 1 and hit[0].hotspot.clue == "chen_online", "%dx%d: a box around the avatar contains the hotspot" % [sz.x, sz.y])
	root.size = Vector2i(1280, 720)
	await _frames(8)

	# ---- scope: modal layers block capture
	main.board.open()
	check(hs.targets().is_empty() and hs.scope() == "none", "board open -> nothing capturable")
	main.board.close()
	main.thought_box.open_history()
	check(hs.targets().is_empty(), "thought history open -> nothing capturable")
	main.thought_box.close_history()

	# ---- box capture: oversize, miss, hit, duplicate
	var avr: Rect2 = main._header_avatar.get_global_rect()
	var tok: int = gs.tokens()
	var big := Rect2(10, 10, 1200, 600)
	var r: Dictionary = main.capture_rect(big)
	check(r.result == "oversize" and gs.tokens() == tok, "oversize rect is refused, costs nothing")
	var empty_r := Rect2(avr.position + Vector2(0, 220), Vector2(60, 40))
	var c1 := CaptureRules.cost(empty_r, Vector2(1280, 720))
	r = main.capture_rect(empty_r)
	check(r.result == "miss" and gs.tokens() == tok - c1 - CaptureRules.MISS_COST, "miss: area cost %d + penalty %d" % [c1, CaptureRules.MISS_COST])
	tok = gs.tokens()
	var cut := Rect2(avr.position + Vector2(avr.size.x * 0.5, -4), Vector2(avr.size.x, avr.size.y + 8))
	r = main.capture_rect(cut)
	check(r.result == "miss", "a rect that only cuts through the avatar is a miss")
	tok = gs.tokens()
	var around := avr.grow(8)
	var c2 := CaptureRules.cost(around, Vector2(1280, 720))
	r = main.capture_rect(around)
	check(r.result == "ok" and r.ids == ["chen_online"] and gs.clues.has("chen_online"), "box around the green dot -> clue chen_online")
	check(gs.tokens() == tok - c2, "hit costs only the area cost (%d)" % c2)
	var src: Dictionary = gs.clue_sources.get("chen_online", {})
	check(src.get("kind") == "capture" and src.get("who") == "陳立" and String(src.get("when", "")).contains("3/16"), "source: capture · 陳立 · in-game time %s" % [src])
	check(src.has("card") and src.card.kind == "image", "a captured plain clue becomes an image card (screenshot)")
	await _frames(3)
	main.board.refresh()
	check(main.board.cards.get("chen_online") is ImageClueCard, "board shows an image card for the capture")
	tok = gs.tokens()
	r = main.capture_rect(around)
	check(r.result == "dup" and gs.tokens() == tok - c2, "capturing it again: 'dup' (area cost still paid)")

	# ---- right-click capture
	_forget(gs, "chen_online")
	tok = gs.tokens()
	_mouse(main, MOUSE_BUTTON_RIGHT, avr.get_center())
	check(gs.clues.has("chen_online") and gs.tokens() == tok, "right-click on the green dot captures it for free")
	var stl: Rect2 = main.header_status.get_global_rect()
	_forget(gs, "chen_online")
	_mouse(main, MOUSE_BUTTON_RIGHT, stl.get_center())
	check(gs.clues.has("chen_online"), "right-click on the status text works too (second anchor)")
	tok = gs.tokens()
	_mouse(main, MOUSE_BUTTON_RIGHT, avr.get_center())
	check(gs.tokens() == tok and main.get_node("%Toast").text == tr("TOAST_CAPTURE_DUP"), "right-click on an already captured hotspot: no cost")
	# a message bubble without a hotspot: a miss
	var bubble: Control = null
	for n in get_nodes_in_group(CaptureRules.GROUP_SURFACE):
		if n is PanelContainer and main._live.box.is_ancestor_of(n) and Hotspots.visible_rect(n).has_area():
			bubble = n
	check(bubble != null, "message bubbles are capture surfaces")
	if bubble != null:
		tok = gs.tokens()
		_mouse(main, MOUSE_BUTTON_RIGHT, Hotspots.visible_rect(bubble).get_center())
		check(gs.tokens() == tok - CaptureRules.MISS_COST, "right-click on a bubble without a hotspot costs %d" % CaptureRules.MISS_COST)
	tok = gs.tokens()
	_mouse(main, MOUSE_BUTTON_RIGHT, Vector2(30, 400))   # empty sidebar background
	check(gs.tokens() == tok, "right-click on empty background does nothing")
	# selected text under the cursor: the text mark wins (old behaviour)
	var lbl: RichTextLabel = null
	for l in main._markable:
		if is_instance_valid(l) and main._live.box.is_ancestor_of(l) and Hotspots.visible_rect(l).has_area():
			lbl = l
	if lbl != null:
		lbl.select_all()
		check(main._selection_at(Hotspots.visible_rect(lbl).get_center()), "right-click on selected text is left to text marking")
		lbl.deselect()

	# ---- conditional: offline again -> not capturable
	_forget(gs, "chen_online")
	gs.set_presence("chen", "offline", "帳號狀態：已停用")
	await _frames(2)
	tok = gs.tokens()
	r = main.capture_rect(avr.grow(8))
	check(r.result == "miss" and not gs.clues.has("chen_online"), "condition false (offline) -> the box finds nothing")
	gs.set_presence("chen", "online", "帳號狀態：啟用中")
	await _frames(2)

	# ---- capture mode: C, drag with cost preview, red when oversize, Esc
	var layer: CaptureLayer = main.capture
	_key(main, KEY_C)
	check(layer.active and layer.mouse_filter == Control.MOUSE_FILTER_STOP, "C enters capture mode")
	_drag(layer, Vector2(100, 100), Vector2(104, 103))
	check(layer.active, "a tiny drag (click) keeps the mode")
	_drag(layer, Vector2(100, 100), Vector2(1200, 700), false)
	var pv := layer.preview()
	check(layer.dragging and pv.oversize and layer._cost.text.begins_with(tr("UI_CAPTURE_OVER").substr(0, 2)), "dragging too big: preview says oversize (%s)" % layer._cost.text)
	var m := InputEventMouseMotion.new()
	m.position = Vector2(300, 220)
	layer._gui_input(m)
	pv = layer.preview()
	check(not pv.oversize and pv.cost == CaptureRules.cost(Rect2(100, 100, 200, 120), Vector2(1280, 720)) and layer._cost.text.begins_with(str(pv.cost)), "cost preview while dragging (%s)" % layer._cost.text)
	_key(main, KEY_ESCAPE)
	check(not layer.active, "Esc cancels capture mode")
	_forget(gs, "chen_online")
	_key(main, KEY_C)
	tok = gs.tokens()
	_drag(layer, avr.position - Vector2(8, 8), avr.end + Vector2(8, 8))
	check(not layer.active and gs.clues.has("chen_online"), "C + drag around the dot captures it and leaves the mode")
	check(gs.tokens() == tok - CaptureRules.cost(avr.grow(8), Vector2(1280, 720)), "capture mode charges the area cost")
	_key(main, KEY_C)
	_mouse(main, MOUSE_BUTTON_RIGHT, Vector2(500, 300))
	var rc := InputEventMouseButton.new()
	rc.button_index = MOUSE_BUTTON_RIGHT
	rc.pressed = true
	layer._gui_input(rc)
	check(not layer.active, "right-click cancels capture mode")

	# ================================================================ files: calendar, table, email, text
	gs.defs.hotspots.append({"clue": "chen_meeting", "anchors": ["calendar:cal_chen:3/5 21:00"], "cond": "has(\"chen_usb\")", "line": 0})
	gs.defs.clues["memo"] = {"id": "memo", "name": "請款單", "desc": "", "kind": "file", "snippet": "4,800,000"}
	gs.defs.hotspots.append({"clue": "memo", "anchors": ["file:tbl:2"], "cond": "", "line": 0})
	gs.defs.clues["subj"] = {"id": "subj", "name": "主旨", "desc": ""}
	gs.defs.hotspots.append({"clue": "subj", "anchors": ["file:mail:subject"], "cond": "", "line": 0})
	gs.defs.clues["line2"] = {"id": "line2", "name": "第二行", "desc": ""}
	gs.defs.hotspots.append({"clue": "line2", "anchors": ["file:txt:2"], "cond": "", "line": 0})
	_forget(gs, "chen_meeting")
	_forget(gs, "chen_usb")
	main._open_file("cal_chen", false)
	await _frames(6)
	check(hs.scope() == "file" and hs.resolve("header:chen.avatar").is_empty(), "file open: header anchors are out of scope")
	check(hs.resolve("calendar:3/5").size() == 1, "calendar:3/5 -> the day header")
	for n in get_nodes_in_group(CaptureRules.GROUP_ANCHOR):
		if String(n.get_meta(CaptureRules.META_KEY, "")) == "calendar:3/5 21:00":
			main.get_node("%FileScroll").ensure_control_visible(n)   # the 21:00 row is below the fold
	await _frames(3)
	var ev: Array = hs.resolve("calendar:3/5 21:00")
	check(ev.size() == 1 and ev[0].who == main._file_title, "calendar:3/5 21:00 -> the event block (once scrolled into view)")
	check(hs.resolve("calendar:cal_chen:3/5 21:00").size() == 1 and hs.resolve("calendar:other:3/5 21:00").is_empty(), "calendar:<file>:… only matches that file")
	check(hs.resolve("file:cal_chen").size() == 1, "file:<id> -> the whole view")
	check(not hs.targets().any(func(x): return x.hotspot.clue == "chen_meeting"), "conditional (has chen_usb) inactive")
	gs.add_clue("chen_usb")
	check(hs.targets().any(func(x): return x.hotspot.clue == "chen_meeting"), "conditional active after the condition is met")
	if ev.size() > 0:
		r = main.capture_rect(ev[0].rect.grow(4))
		check(r.result == "ok" and gs.clues.has("chen_meeting") and gs.clue_sources.chen_meeting.who == main._file_title, "box around the calendar event captures it (source: the file)")
	main._close_file()
	main.show_file("table", FileAccess.get_file_as_string("res://tests/fixtures/table_sample.txt"), "tbl")
	await _frames(6)
	var row2: Array = hs.resolve("file:tbl:2")
	check(row2.size() == 1 and row2[0].rect.size.x > 200, "file:<id>:<n> on a table -> the whole row (%s)" % [row2[0].rect if row2.size() > 0 else null])
	if row2.size() > 0:
		r = main.capture_rect(row2[0].rect.grow(3))
		check(r.result == "ok" and gs.clue_sources.memo.get("card") == null, "a clue with kind=file keeps its own card (no screenshot)")
		main.board.refresh()
		check(main.board.cards.get("memo") is FileSnippetCard, "…and shows as a file snippet card")
	main._close_file()
	main.show_file("mail", FileAccess.get_file_as_string("res://tests/fixtures/email_sample.txt"), "mail")
	await _frames(6)
	var subj: Array = hs.resolve("file:mail:subject")
	check(subj.size() == 1, "file:<id>:subject -> the email subject field")
	if subj.size() > 0:
		_mouse(main, MOUSE_BUTTON_RIGHT, subj[0].rect.get_center())
		check(gs.clues.has("subj"), "right-click the subject captures it")
	main._close_file()
	main.show_file("txt", "第一行\n第二行有東西\n第三行", "txt")
	await _frames(6)
	var l2: Array = hs.resolve("file:txt:2")
	var l1: Array = hs.resolve("file:txt:1")
	check(l2.size() == 1 and l1.size() == 1 and l2[0].rect.position.y > l1[0].rect.position.y and l2[0].rect.size.y < 40, "file:<id>:<n> on text -> line n (%s)" % [l2[0].rect if l2.size() > 0 else null])
	check(hs.resolve("file:txt:9").is_empty(), "line out of range -> nothing")
	main._close_file()

	# ---- sound
	var sfx = root.get_node("Sfx")
	check(sfx.stream("capture") != null and sfx.stream("capture").data.size() / 2.0 / sfx.RATE < 0.3, "sfx 'capture' (shutter) exists and is short")

	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
