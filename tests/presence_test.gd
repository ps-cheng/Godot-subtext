extends SceneTree
## Presence (online/idle/dnd/offline + status text), the 陳立 status transition,
## the sidebar-avatar flicker fix, IRIS stream speed and Sfx overrides (headless).
##   Godot_console.exe --headless --path . -s res://tests/presence_test.gd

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
	var sfx = root.get_node("Sfx")
	await _frames(2)
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false

	# ---- directive: parse + run (no UI)
	var src := "@character a | A | r | calendar | presence=idle, status=開會\n@character b | B | r | calendar\n" \
		+ "do session(\"a\", \"3/15（一）09:00\")\ndo presence(\"dnd\", \"忙\")\ndo presence(\"idle\", \"\", \"b\")\ndo end_session()\n" \
		+ "do session(\"b\", \"3/15（一）10:00\")\ndo presence(\"nope\")\ndo end_session()\n"
	var parser := ChatScriptParser.new()
	var data := parser.parse_text(src)
	check(parser.errors.is_empty(), "presence script parses %s" % [parser.errors])
	check(data.defs.characters.a.opts.get("presence") == "idle", "@character presence= option is parsed")
	gs.reset(data.defs)
	var runner := ChatRunner.new()
	root.add_child(runner)
	var errors := []
	var log := []
	runner.script_error.connect(func(e): errors.append(e))
	runner.session_started.connect(func(_c, _t):
		log.append(gs.presence_of(String(gs.current_character.id)).duplicate())
		runner.advance())
	var b_when_a_ends := []
	runner.session_ended.connect(func():
		b_when_a_ends.append(gs.presence_of("b").state)
		runner.advance())
	runner.start(data, "", gs)
	check(log.size() == 2 and log[0].state == "idle" and log[0].text == "開會", "session start uses the character's presence/status options (%s)" % [log[0] if log.size() > 0 else null])
	check(log[1].state == "online" and log[1].text == "", "default presence at session start is online")
	check(gs.presence_of("a").state == "dnd" and gs.presence_of("a").text == "忙", "do presence(state, text) sets presence")
	check(b_when_a_ends.size() > 0 and b_when_a_ends[0] == "idle", "do presence(.., .., char_id) targets another character")
	check(errors.size() == 1 and String(errors[0]).contains("nope"), "unknown presence state is a script error")
	check(gs.presence_of("a").state == "dnd", "explicit presence survives end_session")
	runner.queue_free()

	# ---- the real prologue through the real UI
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	main._fast = true
	gs.text_speed = 0.02
	var seen_chen_before := false
	var seen_chen_after := false
	var think_seen_before_online := false
	var guard := 0
	var end_states := {}
	var sidebar_processing := 0
	var header_ghost_processing := false
	var header_flicker := 0
	while guard < 20000 and not main.get_node("%Overlay").visible:
		guard += 1
		await process_frame
		var box: VBoxContainer = main.get_node("%ChoiceBox")
		for b in box.get_children():
			if b is Button and not b.disabled and not b.is_queued_for_deletion() and guard % 4 == 0:
				b.pressed.emit()
				break
		for s in main._sessions:
			if s.avatar.is_processing():
				sidebar_processing += 1
		if not main._live.is_empty():
			var id := String(main._live.char.id)
			if main._live.get("ended", false):
				end_states[id] = gs.presence_of(id).state
			if id == "chen":
				var hs: Label = main.get_node("%HeaderStatus")
				var st: String = gs.presence_of("chen").state
				if st == "offline" and not main._live.get("ended", false):
					if hs.text == "帳號狀態：已停用" and main._header_avatar.presence == "offline" \
							and main._sessions.back().avatar.presence == "offline":
						seen_chen_before = true
				if st == "online":
					if hs.text == "帳號狀態：啟用中" and main._header_avatar.presence == "online" \
							and hs.get_theme_color("font_color") == UITheme.presence_text_color("online"):
						seen_chen_after = true
					# the think line "陳立。帳號狀態：啟用中。" is already shown (IRIS thought box)
					for e in main.thought_box.entries:
						if String(e.text).contains("帳號狀態：啟用中。"):
							think_seen_before_online = true
				if main._header_avatar.is_processing():
					header_ghost_processing = true
				for n in [main.get_node("%HeaderStatus"), main.get_node("%HeaderClock"), main._header_avatar]:
					if n.modulate.a < 1.0 or n.self_modulate.a < 1.0:
						header_flicker += 1
	check(guard < 20000, "prologue finished (frames=%d)" % guard)
	check(seen_chen_before, "陳立: header starts as 帳號狀態：已停用 with a grey (offline) dot")
	check(seen_chen_after, "陳立: after the think line the status is 帳號狀態：啟用中, green online dot")
	check(think_seen_before_online, "陳立: the think line is shown by the time he turns online")
	check(end_states.get("lin") == "offline", "lin: offline after the session ends (default)")
	check(end_states.get("zhou") == "dnd", "zhou: do presence(\"dnd\") before end_session is kept")
	check(end_states.get("xu") == "idle", "xu: idle")
	check(end_states.get("chen") == "offline", "chen: offline when the session ends")
	check(main._sessions[0].avatar.presence == "offline" and main._sessions[1].avatar.presence == "dnd", "sidebar avatars carry the presence dot")

	# ---- avatar / header flicker bug: nothing in the header animates, ever
	check(sidebar_processing == 0, "no sidebar avatar ever runs _process (frames with one processing: %d)" % sidebar_processing)
	check(not header_ghost_processing, "the ghost (陳立) header avatar never runs _process")
	check(header_flicker == 0, "陳立's header status / clock / avatar never go translucent (frames: %d)" % header_flicker)
	check(not Avatar.new().has_method("_process"), "Avatar has no _process at all")
	for s in main._sessions:
		check(is_equal_approx(s.avatar.self_modulate.a, 1.0), "sidebar avatar %s is steady (alpha 1)" % s.name)
	# per-frame diagnosis: view 陳立's (ghost) session and watch the header for
	# 90 idle frames — no redraw, no re-layout, no modulate change
	main._view_session(main._sessions[3])
	await _frames(6)
	var header: Control = main.get_node("%Header")
	var watched: Array = [header] + header.find_children("*", "Control", true, false)
	var draws := [0]
	var layouts := [0]
	for n in watched:
		n.draw.connect(func(): draws[0] += 1)
		n.item_rect_changed.connect(func(): layouts[0] += 1)
		n.minimum_size_changed.connect(func(): layouts[0] += 1)
	var snap := func() -> Array:
		return watched.map(func(n): return [n.get_global_rect(), n.modulate, n.self_modulate, n.is_processing()])
	var before: Array = snap.call()
	var draws0 := -1
	for i in 90:
		await process_frame
		if i == 2:
			draws0 = draws[0]   # (anything queued before watching has flushed)
	check(snap.call() == before, "陳立 header: rects / modulate / processing identical over 90 frames")
	check(draws[0] - draws0 == 0 and layouts[0] == 0, "陳立 header: no redraw (%d) and no re-layout (%d) over 90 idle frames" % [draws[0] - draws0, layouts[0]])
	var hb := 0
	for n in watched:
		if n.is_processing():
			hb += 1
	check(hb == 0, "no header node runs _process (%d)" % hb)
	var d1: int = draws[0]
	header.queue_redraw()
	await _frames(2)
	check(draws[0] > d1, "(the redraw counter works: a forced redraw is counted)")
	main._refresh_header()
	await _frames(2)
	check(layouts[0] == 0, "refreshing the header with unchanged data does not re-layout it (%d)" % layouts[0])
	main._view_session(main._sessions[0])
	await _frames(3)

	# ---- IRIS reveal: a fast stream (0.3-0.8 s), not a slow typewriter
	main._fast = false
	gs.text_speed = 1.0
	Prefs.reduce_motion = false
	for text in ["好的。", "我是 IRIS。有什麼可以幫你的？我在這裡協助你處理任何事情，包含行事曆、郵件與文件。請告訴我你需要什麼，我會盡快完成並回報結果給你。這是一段很長的回覆，用來測量串流所需的時間。"]:
		var t0 := Time.get_ticks_msec()
		await main._add_message({"kind": "ai", "speaker": "IRIS", "name": "IRIS", "text": text, "spans": [], "attrs": {}})
		var secs := (Time.get_ticks_msec() - t0) / 1000.0
		check(secs >= 0.05 and secs <= 1.0, "IRIS reply of %d chars streams in %.2fs (<=0.8s target; random chunks)" % [text.length(), secs])
		check(not main._caret_body.text.contains("[color=#00000000]" + text.substr(0, 1)), "reply fully shown after streaming")
	main._fast = true
	var t1 := Time.get_ticks_msec()
	await main._add_message({"kind": "ai", "speaker": "IRIS", "name": "IRIS", "text": "快轉時立刻顯示。", "spans": [], "attrs": {}})
	check(Time.get_ticks_msec() - t1 < 200, "F fast-mode: IRIS reply is instant")
	main._fast = false
	Prefs.reduce_motion = true
	var t2 := Time.get_ticks_msec()
	await main._add_message({"kind": "ai", "speaker": "IRIS", "name": "IRIS", "text": "減少動態時立刻顯示。", "spans": [], "attrs": {}})
	check(Time.get_ticks_msec() - t2 < 200, "reduce motion: IRIS reply is instant")
	Prefs.reduce_motion = false

	# ---- sound
	for n in ["notify", "iris_reply", "click", "error", "clue", "success", "hum"]:
		var st = sfx.stream(n)
		check(st != null and st.data.size() > 100, "sfx '%s' exists" % n)
	check(sfx.stream("iris_reply").data.size() / 2.0 / Sfx.RATE < 0.6, "iris_reply is one short burst (< 0.6 s)")
	check(sfx.stream("notify").data.size() / 2.0 / Sfx.RATE < 0.5, "notify is short (< 0.5 s)")
	check(sfx.stream("tick0") != null, "single key taps still exist (tick0..2)")
	var first: bool = sfx._play("notify")
	var again: bool = sfx._play("notify")
	check(not again and (first or Prefs.muted), "same sound twice in a row is dropped (min gap)")
	# file overrides
	var dir := "user://sfx_override_test/"
	DirAccess.make_dir_recursive_absolute(dir)
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = 22050
	var pcm := PackedByteArray()
	pcm.resize(2000)
	w.data = pcm
	w.save_to_wav(dir + "click.wav")
	sfx.override_dir = dir
	var replaced: Array = sfx.reload_overrides()
	check(replaced == ["click"] and sfx.source_of("click").ends_with("click.wav") and sfx.source_of("notify") == "synth", "assets/sfx/<name>.wav replaces only that sound (%s)" % [replaced])
	check(sfx.stream("click").data.size() == 2000, "replacement stream is the file's content")
	DirAccess.remove_absolute(dir + "click.wav")
	sfx.override_dir = "res://assets/sfx/"
	sfx._build_streams()
	check(sfx.source_of("click") == "synth", "removing the file brings the synthesized sound back")

	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
