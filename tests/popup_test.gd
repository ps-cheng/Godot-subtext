extends SceneTree
## Feedback popups (FeedbackPopups) instead of the bottom toast: placement
## rules (above / below / sides, clamped, avoid rects, stacking), and in the
## real UI at 1280x720 and 520x760: a choice's token cost pops up next to the
## clicked option without covering it or the other choices; a keyboard mark
## miss pops up next to the selected text; several popups stack without
## overlapping; popups fade after LIFE (headless).
##   Godot_console.exe --headless --path . -s res://tests/popup_test.gd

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


func _mouse(main: Control, p: Vector2, pressed: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = pressed
	ev.position = p
	ev.global_position = p
	main._input(ev)


func _run() -> void:
	var gs = root.get_node("GameState")
	await _frames(2)
	UITheme.scale_override = 1.0
	Prefs.reduce_motion = false

	# ---- placement rules (pure)
	var vp := Rect2(0, 0, 1280, 720)
	var sz := Vector2(120, 28)
	var a := Rect2(600, 400, 100, 36)
	var r := FeedbackPopups.place(sz, a, [], [], vp)
	check(r.end.y <= a.position.y and absf(r.get_center().x - a.get_center().x) < 1.0, "default: centred above the anchor %s" % r)
	r = FeedbackPopups.place(sz, Rect2(600, 4, 100, 30), [], [], vp)
	check(r.position.y >= 34.0, "no room above -> below %s" % r)
	r = FeedbackPopups.place(sz, Rect2(1250, 400, 20, 20), [], [], vp)
	check(vp.grow(-FeedbackPopups.MARGIN).encloses(r) and not r.intersects(Rect2(1250, 400, 20, 20)), "clamped to the screen at the right edge %s" % r)
	var block := Rect2(500, 200, 300, 200)
	r = FeedbackPopups.place(sz, a, [block], [], vp)
	check(not r.intersects(block) and not r.intersects(a) and r.end.y <= block.position.y, "steps past an avoid rect above %s" % r)
	var taken: Array = []
	for i in 4:
		var t := FeedbackPopups.place(sz, a, [], taken, vp)
		check(not taken.any(func(x): return x.intersects(t)) and not t.intersects(a), "stack #%d does not overlap earlier popups %s" % [i + 1, t])
		taken.append(t)

	# ---- the real UI
	for size in [Vector2i(1280, 720), Vector2i(520, 760)]:
		root.size = size
		var main: Control = load("res://scenes/main.tscn").instantiate()
		root.add_child(main)
		main._fast = true
		gs.text_speed = 0.02
		var tag := "%dx%d" % [size.x, size.y]
		check(main.get_node_or_null("%Toast") == null and main.popups is FeedbackPopups, "%s: the old bottom toast is gone; popups layer exists" % tag)
		var guard := 0
		var btns: Array = []
		while guard < 4000:
			guard += 1
			await process_frame
			btns = main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
			if btns.size() >= 2:
				break
		await _frames(6)
		var vpr := Rect2(Vector2.ZERO, Vector2(size))
		# -- a choice with a cost: popup near the pointer, not on the clicked option / other options
		var choices_r: Rect2 = main.choice_box.get_global_rect()
		var btn: Button = btns[0]
		var br := btn.get_global_rect()
		var click := br.position + Vector2(br.size.x * 0.3, br.size.y * 0.5)
		var cost := int(main._choice_view[0].cost)
		check(cost > 0, "%s: first prologue option costs tokens (%d)" % [tag, cost])
		_mouse(main, click, true)
		_mouse(main, click, false)
		btn.pressed.emit()
		await _frames(2)
		var live: Array = main.popups.live()
		check(live.size() == 1 and main.popups.last_text() == "-%d Token" % cost, "%s: choice cost -> one popup \"%s\"" % [tag, main.popups.last_text()])
		var pr: Rect2 = live[0].rect if live.size() > 0 else Rect2()
		check(not pr.intersects(br), "%s: popup does not cover the clicked option %s vs %s" % [tag, pr, br])
		check(not pr.intersects(choices_r), "%s: popup does not cover the choice list %s vs %s" % [tag, pr, choices_r])
		check(vpr.encloses(pr), "%s: popup on screen" % tag)
		check(pr.get_center().distance_to(click) < 260.0 and absf(pr.get_center().x - click.x) < 140.0, "%s: popup near the click (%.0f px)" % [tag, pr.get_center().distance_to(click)])
		var shot_choice: Rect2 = pr
		# -- keyboard mark miss: next to the selected text, not over the choices
		guard = 0
		while guard < 4000:
			guard += 1
			await process_frame
			btns = main.get_node("%ChoiceBox").get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
			if btns.size() >= 2:
				break
		await _frames(4)
		choices_r = main.choice_box.get_global_rect()
		var lbl: RichTextLabel = null
		for l in main._live.box.find_children("*", "RichTextLabel", true, false):
			if l.is_visible_in_tree() and Hotspots.visible_rect(l).has_area() and l.get_meta("spans", []).is_empty():
				lbl = l
		check(lbl != null, "%s: a visible message without clues" % tag)
		if lbl != null:
			lbl.select_all()
			main._last_selected = lbl
			var k := InputEventKey.new()
			k.keycode = KEY_E
			k.pressed = true
			main._input(k)          # (records "keyboard" as the trigger)
			main._unhandled_input(k)
			await _frames(2)
			var lr := Hotspots.visible_rect(lbl)
			var mp: Rect2 = main.popups.live().back().rect
			check(main.popups.last_text().contains("%d" % gs.MARK_MISS_COST), "%s: E mark miss -> popup \"%s\"" % [tag, main.popups.last_text()])
			check(not mp.intersects(choices_r) and vpr.encloses(mp), "%s: mark popup clear of the choices, on screen" % tag)
			check(mp.get_center().distance_to(lr.get_center()) < maxf(lr.size.length(), 200.0), "%s: mark popup next to the selected text" % tag)
			check(not mp.intersects(shot_choice), "%s: second popup stacks clear of the first" % tag)
		# -- burst of popups from the same spot: all stacked, none overlapping
		for i in 3:
			main._toast_at("堆疊 %d" % i, UITheme.TEXT, Rect2(Vector2(size) * 0.5, Vector2(2, 2)))
		await _frames(1)
		var rects: Array = main.popups.live().map(func(e): return e.rect)
		var overlap := false
		for i in rects.size():
			for j in range(i + 1, rects.size()):
				overlap = overlap or (rects[i] as Rect2).intersects(rects[j])
		check(rects.size() >= 4 and not overlap, "%s: %d live popups, none overlapping" % [tag, rects.size()])
		check(rects.all(func(x): return not (x as Rect2).intersects(choices_r)), "%s: none covers the choices %s vs %s" % [tag, rects, choices_r])
		# -- they fade out
		await create_timer(FeedbackPopups.LIFE + 0.4).timeout
		check(main.popups.live().is_empty(), "%s: popups are gone after %.1f s" % [tag, FeedbackPopups.LIFE])
		main._toast_at("resize interruption", UITheme.SUCCESS, Rect2(Vector2(size) - Vector2(20, 80), Vector2(2, 2)))
		check(not main.popups.live().is_empty(), "%s: live feedback before resize" % tag)
		root.size = Vector2i(700, 600) if size.x == 1280 else Vector2i(1280, 720)
		await _frames(8)
		check(main.popups.live().is_empty(), "%s: viewport resize dismisses stale anchors instead of clipping" % tag)
		main.queue_free()
		await _frames(3)

	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
