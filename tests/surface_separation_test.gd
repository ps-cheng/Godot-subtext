extends SceneTree
## Regression: same-breakpoint resize must release bubble minimum widths;
## right-aligned IRIS blocks and their timestamps must clear the scrollbar.
var fails := 0

func _initialize() -> void:
	_run()

func check(ok: bool, what: String) -> void:
	print("%s %s" % ["ok" if ok else "FAIL", what])
	if not ok:
		fails += 1

func _frames(n: int) -> void:
	for i in n:
		await process_frame

static func _lum(c: Color) -> float:
	var linear := c.srgb_to_linear()
	return linear.r * 0.2126 + linear.g * 0.7152 + linear.b * 0.0722


func _run() -> void:
	UITheme.scale_override = 1.0
	root.size = Vector2i(1920, 1080)
	await _frames(2)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	Prefs.reduce_motion = true
	main._fast = true
	root.get_node("GameState").text_speed = 0.02
	var guard := 0
	while main.choice_box.get_children().filter(func(b): return b is Button).is_empty() and guard < 4000:
		guard += 1
		await process_frame
	check(guard < 4000, "story reached a draft decision")
	for i in 18:
		await main._add_message({"kind": "ai" if i % 2 == 0 else "human", "speaker": "IRIS" if i % 2 == 0 else "lin", "name": "IRIS" if i % 2 == 0 else "林以真", "text": "需要核對來源的長訊息。".repeat(12), "spans": [], "attrs": {}})
	# Same-breakpoint WIDE shrink, MEDIUM, both narrow sizes, then grow and shrink again.
	for sz in [Vector2i(1920, 1080), Vector2i(1280, 720), Vector2i(1024, 720), Vector2i(900, 700), Vector2i(520, 760), Vector2i(1920, 1080), Vector2i(1280, 720)]:
		root.size = sz
		await _frames(16)
		await main._scroll_to_bottom()
		var narrow: bool = sz.x < UITheme.BP_MEDIUM
		var right: float = sz.x if narrow else main.inspector.position.x - UITheme.COLUMN_SEAM
		check(absf(main.chat_panel.get_rect().end.x - right) < 1.0, "%s chat fits allocated column after reflow (right %.0f, expected %.0f, min %.0f)" % [sz, main.chat_panel.get_rect().end.x, right, main.chat_panel.get_combined_minimum_size().x])
		if absf(main.chat_panel.get_rect().end.x - right) > 1.0:
			for c: Control in main.chat_panel.find_children("*", "Control", true, false):
				if c.get_combined_minimum_size().x > right - main.chat_panel.position.x - 29.0:
					print("oversize ", c.get_path(), " min=", c.get_combined_minimum_size())
		check(main.sidebar.get_rect().end.x + UITheme.COLUMN_SEAM <= main.chat_panel.position.x, "%s dark column seam preserved" % sz)
		var sb: VScrollBar = main.scroll.get_v_scroll_bar()
		check(sb.visible, "%s stress transcript overflows vertically" % sz)
		var sb_x := sb.get_global_rect().position.x
		var ai_panels: Array = main.log_root.find_children("*", "PanelContainer", true, false).filter(func(p): return p.theme_type_variation == UITheme.V_BLOCK_AI)
		for p: PanelContainer in ai_panels:
			check(p.get_global_rect().end.x <= sb_x - UITheme.SCROLL_LANE + 1.0, "%s IRIS block clears scrollbar by >= %dpx" % [sz, UITheme.SCROLL_LANE])
		for b: Control in main.choice_box.get_children():
			if b is ChoiceButton and not b.is_queued_for_deletion():
				check(main.chat_panel.get_global_rect().encloses(b.get_global_rect()) and b.get_global_rect().encloses(b.cost_label.get_global_rect()), "%s draft + fixed cost column fit" % sz)
		if narrow:
			for session in main._sessions:
				check(session.button.get_global_rect().encloses(session.avatar.get_global_rect()), "%s avatar-only rail doesn't clip portrait/presence" % sz)
			main._set_drawer(true)
			await _frames(3)
			check(main.inspector.visible and main.inspector.get_rect().end.y <= main.thought_box._geo.zone_top + 1, "%s drawer ends above private reasoning" % sz)
			main._set_drawer(false)
	var theme_: Theme = main.theme
	for type_ in ["Button", UITheme.V_SESSION, UITheme.V_TOOL, UITheme.V_FILE_ROW, UITheme.V_LINK]:
		var focus: StyleBoxFlat = theme_.get_stylebox("focus", type_)
		check(focus != null and focus.border_width_left >= 2 and not focus.draw_center, "%s has a visible focus ring independent of selection" % type_)
	var cost_fg := theme_.get_color("font_color", UITheme.V_CHOICE_COST)
	for bg: Color in [UITheme.RAISED, UITheme.RAISED_HI]:
		var ratio := (maxf(_lum(cost_fg), _lum(bg)) + 0.05) / (minf(_lum(cost_fg), _lum(bg)) + 0.05)
		check(ratio >= 4.5, "draft cost contrast >= 4.5:1 on light/dark idle and hover fills")
	check(UITheme.SESSION_RAIL != UITheme.INSPECTOR_RAIL and UITheme.HEADER != UITheme.INSPECTOR_RAIL and UITheme.TRAY != UITheme.SURFACE, "structural surfaces have distinct opaque value tokens")
	print("RESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
