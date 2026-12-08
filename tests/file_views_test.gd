extends SceneTree
## Typed file views + clue marking inside rendered files + breakpoints.
##   Godot_console.exe --headless --path . -s res://tests/file_views_test.gd

var fails := 0


func check(cond: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		fails += 1


func _initialize() -> void:
	_run()


func _run() -> void:
	var rp := ChatScriptParser.new()

	# ---- parsing
	var cal := FileDoc.parse(FileAccess.get_file_as_string("res://story/zh_TW/files/cal_chen.txt"), rp)
	check(cal.type == "calendar" and cal.errors.is_empty(), "cal_chen parses as calendar without errors %s" % [cal.errors])
	check(cal.events.size() == 8, "cal_chen has 8 events (got %d)" % cal.events.size())
	var spans := 0
	for e in cal.events:
		spans += e.rich.spans.size()
	check(spans == 2, "cal_chen keeps 2 clue spans (got %d)" % spans)
	check(FileDoc.weekday_col(2021, 3, 15) == 0, "3/15 is a Monday")
	var mail := FileDoc.parse(FileAccess.get_file_as_string("res://tests/fixtures/email_sample.txt"), rp)
	check(mail.type == "email" and mail.fields.size() == 5 and mail.body.spans.size() == 1, "email: 5 header fields, body clue")
	var tab := FileDoc.parse(FileAccess.get_file_as_string("res://tests/fixtures/table_sample.txt"), rp)
	check(tab.type == "table" and tab.columns.size() == 4 and tab.rows.size() == 3, "table: 4 columns, 3 rows")
	var plain := FileDoc.parse("just text\nwith [clue=a]clue[/clue]", rp)
	check(plain.type == "text" and plain.body.spans.size() == 1, "no front matter -> plain text (backward compatible)")
	var bad := FileDoc.parse("---\ntype: nonsense\n---\nx", rp)
	check(bad.type == "text" and bad.errors.size() == 1, "unknown type falls back to text with a warning")

	# ---- breakpoints
	check(UITheme.layout_for(1920) == UITheme.Layout.WIDE, "1920 wide")
	check(UITheme.layout_for(1280) == UITheme.Layout.WIDE, "1280 wide")
	check(UITheme.layout_for(1279) == UITheme.Layout.MEDIUM, "1279 medium")
	check(UITheme.layout_for(960) == UITheme.Layout.MEDIUM, "960 medium")
	check(UITheme.layout_for(959) == UITheme.Layout.NARROW, "959 narrow")

	# ---- fonts: bundled file present, fallback chain exists
	check(ResourceLoader.exists(UITheme.FONT_SANS_PATH), "bundled sans font imported")
	check(ResourceLoader.exists(UITheme.FONT_MONO_PATH), "bundled mono font imported")
	check(UITheme.mono().fallbacks.size() >= 1, "mono font has a fallback chain")

	# ---- in the real screen
	UITheme.scale_override = 1.0
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	await process_frame
	var gs = root.get_node("GameState")

	main.show_file("cal", FileAccess.get_file_as_string("res://story/zh_TW/files/cal_chen.txt"))
	await process_frame
	await process_frame
	var target: RichTextLabel
	for l in main._file_markables:
		if String(l.get_meta("plain", "")).contains("與周經理"):
			target = l
	check(target != null, "calendar event label exists and is registered markable")
	if target != null:
		target.select_all()
		main._last_selected = target
		main._mark_selection()
		check(gs.clues.has("chen_meeting"), "selecting a calendar event and marking it gives the clue")
	main._close_file()

	main.show_file("table", FileAccess.get_file_as_string("res://tests/fixtures/table_sample.txt"))
	await process_frame
	await process_frame
	var cell: RichTextLabel
	for l in main._file_markables:
		if String(l.get_meta("plain", "")) == "朗衡顧問" and l.get_meta("spans", []).size() == 1:
			cell = l
	check(cell != null, "table cell with a clue is markable")
	if cell != null:
		cell.select_all()
		main._last_selected = cell
		main._mark_selection()
		check(gs.clues.has("langheng"), "marking a table cell gives the clue")
	main._close_file()

	# ---- permission filter still applies
	gs.begin_session("lin")
	check(gs.accessible_files().size() == 1, "calendar permission -> cal_chen is listed")
	gs.revoke("calendar")
	check(gs.accessible_files().size() == 0, "without permission the file is hidden")

	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
