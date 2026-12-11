extends SceneTree
## Right inspector (檢視面板): token meter, tool row (ToolTile: 標記 / 擷取 / 推論板 /
## 支援), clue / hypothesis / file sections with distinct row kinds and count
## badges, compact empty states, and that everything fits the panel at wide,
## medium and in the narrow drawer (headless).
##   Godot_console.exe --headless --path . -s res://tests/inspector_test.gd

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


func _rect(c: Control) -> Rect2:
	return c.get_global_rect()


func _run() -> void:
	var gs = root.get_node("GameState")
	await _frames(2)
	UITheme.scale_override = 1.0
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

	var clue_list: VBoxContainer = main.get_node("%ClueList")
	var hyp_list: VBoxContainer = main.get_node("%HypList")
	var file_list: VBoxContainer = main.get_node("%FileList")

	# ---- token meter
	check(main.get_node("%TokenValue").text == str(gs.tokens()) and main.get_node("%TokenMax").text.begins_with("/"), "token meter: value + max (%s %s)" % [main.get_node("%TokenValue").text, main.get_node("%TokenMax").text])

	# ---- tool row
	var tools: Array = [main.get_node("%MarkButton"), main.get_node("%CaptureButton"), main.get_node("%BoardButton")]
	check(tools.all(func(t): return t is ToolTile and t.get_parent() == main.get_node("%Tools")), "mark / capture / board are the three tool tiles in one row")
	check(main.get_node("%Tools").get_child_count() == 3 and main.get_node("%Tools") is HBoxContainer, "tool row: exactly three tiles, one row (no 支援 tile)")
	var hb: HelpButton = main.support_button
	check(hb.get_parent() == main.get_node("%HeadRow") and hb.text.contains("助手") and hb.text.contains(str(gs.HINT_COST)), "「助手」 button sits in the 檢視 header row (%s)" % hb.text)
	check(tools.all(func(t): return t.text != "" and t.tooltip_text != "" and t.key_hint != ""), "tiles: short label + key hint + full tooltip")
	check(tools[0].tooltip_text == TranslationServer.translate("UI_MARK") and tools[2].key_hint == "Tab", "tooltips keep the full action names / shortcuts")
	tools[1].pressed.emit()
	check(main.capture.active, "capture tile enters capture mode")
	main.capture.cancel()
	tools[2].pressed.emit()
	await _frames(2)
	check(main.board.is_open(), "board tile opens the board")
	main.board.close()
	await _frames(2)

	# ---- empty states
	gs.clues.clear()
	gs.hypotheses.clear()
	main._refresh_inspector()
	for l in [clue_list, hyp_list]:
		check(l.get_child_count() == 1 and l.get_child(0) is Label and l.get_child(0).theme_type_variation == UITheme.V_EMPTY, "%s: compact dim empty state" % l.name)
	check(main.get_node("%CluesCount").text == "0" and main.get_node("%CluesCount").get_parent().modulate.a == 1.0 and main.get_node("%CluesCount").get_theme_color("font_color") == UITheme.TEXT_DIM, "zero count uses readable secondary ink, not low-contrast alpha")

	# ---- data rows
	gs.add_clue("chen_usb", {"kind": "msg", "who": "陳立", "when": "3/16（二）02:13"})
	gs.add_clue("predecessor", {"kind": "msg", "who": "林以真", "when": "3/15（一）09:12"})
	gs.add_clue("report_policy", {"kind": "msg", "who": "許蔓", "when": "3/15（一）18:07"})
	gs.add_clue("v1_shutdown")
	gs.hypotheses["h_seat_is_chen"] = true
	main._refresh_inspector()
	await _frames(3)
	check(clue_list.get_child_count() == 4 and main.get_node("%CluesCount").text == "4", "4 clue rows + badge 4")
	check(clue_list.get_children().all(func(r): return not r is BaseButton and r.tooltip_text != ""), "clue rows are data (not buttons), with a tooltip")
	check(String(clue_list.get_child(0).tooltip_text).contains("陳立"), "clue tooltip names the source (%s)" % clue_list.get_child(0).tooltip_text)
	check(hyp_list.get_child_count() == 1 and hyp_list.get_child(0).theme_type_variation == UITheme.V_HYP_ROW and main.get_node("%HypCount").text == "1", "hypothesis row: cyan rule style, badge 1")
	var frows: Array = file_list.get_children().filter(func(c): return not c.is_queued_for_deletion())
	check(frows.size() >= 1 and frows.all(func(b): return b is Button and b.theme_type_variation == UITheme.V_FILE_ROW), "file rows are clickable buttons (%d)" % frows.size())
	var fr: Button = frows[0]
	check(fr.get_theme_stylebox("hover") != fr.get_theme_stylebox("normal") and (fr.get_theme_stylebox("normal") as StyleBoxFlat).bg_color.a == 0.0, "file row: flat until hovered")
	var glyph: Glyph = fr.find_child("Glyph", true, false)
	check(glyph != null and glyph.kind == "calendar", "calendar file gets the calendar glyph (%s)" % (glyph.kind if glyph else "none"))
	var state: Control = fr.find_child("State", true, false)
	check(state is Label and state.text.contains(str(gs.FILE_OPEN_COST)), "unopened file shows its token cost on the right")
	check(String((fr.find_child("Perm", true, false) as Label).text).contains("行事曆"), "file row names its permission")

	# ---- fits the panel: wide, medium, narrow drawer
	for sz in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1100, 700), Vector2i(520, 760)]:
		root.size = sz
		await _frames(6)
		var tag := "%dx%d" % [sz.x, sz.y]
		if main.current_mode() == UITheme.Layout.NARROW:
			main._set_drawer(true)
			await _frames(4)
		var ins: Rect2 = _rect(main.inspector)
		var inner_right := ins.end.x - 8.0
		if main.current_mode() != UITheme.Layout.NARROW:
			var hr := _rect(hb)
			var hh := _rect(main.get_node("%HeadRow"))
			check(hr.end.x <= ins.end.x - 8.0 + 0.5 and hr.position.y >= ins.position.y + 4.0 and hh.encloses(hr) and hr.size.x < 120.0 and hr.size.y < 40.0, "%s: 「助手」 at the top-right of the inspector, inside, not on the border (%s in %s)" % [tag, hr, ins])
		var all_rows: Array = clue_list.get_children() + hyp_list.get_children() + file_list.get_children().filter(func(c): return not c.is_queued_for_deletion()) + tools
		check(all_rows.all(func(c): return _rect(c).position.x >= ins.position.x and _rect(c).end.x <= inner_right + 0.5), "%s: rows + tools inside the inspector" % tag)
		var ok_tiles := true
		for t in tools:
			var hint_w: float = UITheme.mono().get_string_size(t.key_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, UITheme.FS_XS).x
			if t.size.x < ToolTile.INSET * 2.0 + ToolTile.ICON_PX + hint_w + 4.0 or t.size.x < t.get_combined_minimum_size().x:
				ok_tiles = false
		check(ok_tiles, "%s: tool tiles fit glyph + key hint + label" % tag)
		check(_rect(file_list.get_child(0)).size.y >= (file_list.get_child(0) as Button).find_child("Title", true, false).size.y, "%s: file row as tall as its content" % tag)
		main._set_drawer(false)
	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
