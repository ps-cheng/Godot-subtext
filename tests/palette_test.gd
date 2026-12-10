extends SceneTree
## Palette contract + live repaint: headless, no persistent test preferences.
var fails := 0

func _initialize() -> void:
	_run()

func check(ok: bool, text: String) -> void:
	if not ok:
		fails += 1
		push_error(text)

static func contrast(a: Color, b: Color) -> float:
	var la := a.srgb_to_linear()
	var lb := b.srgb_to_linear()
	var x := la.r * 0.2126 + la.g * 0.7152 + la.b * 0.0722
	var y := lb.r * 0.2126 + lb.g * 0.7152 + lb.b * 0.0722
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)

func frames(n := 4) -> void:
	for i in n:
		await process_frame

func _run() -> void:
	check(UITheme.PALETTE_IDS == ["bloom", "nightshift", "risograph"] and UITheme.DEFAULT_PALETTE == "bloom", "new directions replace rejected palettes; bloom is default")
	UITheme.set_palette("corporate")
	check(UITheme.palette_id == "bloom", "retired saved theme falls back safely")
	var finishes := []
	for id in UITheme.PALETTE_IDS:
		for role in UITheme.ROLES:
			var color := UITheme.resolve(role, id)
			check(color.a == 1.0, "%s resolves %s to opaque color" % [id, role])
		UITheme.set_palette(id)
		var theme_ := UITheme.build()
		# All reading surfaces, including choices at hover and warm human bubbles.
		var minimum_body := 100.0
		for bg in [UITheme.BG, UITheme.PANEL, UITheme.PANEL_2, UITheme.HEADER,
			UITheme.SESSION_RAIL, UITheme.INSPECTOR_RAIL, UITheme.SECTION_BAND,
			UITheme.TRAY, UITheme.REASONING, UITheme.RAISED, UITheme.RAISED_HI,
			UITheme.HUMAN_BUBBLE, UITheme.AI_BUBBLE, UITheme.resolve("LYCORIS_BG")]:
			for fg in [UITheme.TEXT, UITheme.STAMP, UITheme.TEXT_DIM]:
				minimum_body = minf(minimum_body, contrast(fg, bg))
				check(contrast(fg, bg) >= 4.5, "%s body/meta %.2f:1 (%s on %s)" % [id, contrast(fg, bg), fg.to_html(), bg.to_html()])
		for state in ["online", "idle", "dnd", "offline"]:
			check(contrast(UITheme.presence_text_color(state), UITheme.HEADER) >= 4.5, "%s presence text: %s" % [id, state])
		for role in ["BRAND", "INVESTIGATION", "SUCCESS", "WARNING", "DANGER", "PERM"]:
			check(contrast(UITheme.resolve(role), UITheme.RAISED_HI) >= 4.5, "%s %s on brightest control" % [id, role])
		check(contrast(UITheme.CLUE_FG, UITheme.CLUE_BG) >= 4.5, "%s clue highlight" % id)
		var lycoris_bg := UITheme.resolve("LYCORIS_BG")
		# the support panel: title on the header band, accent / body ink on PANEL
		check(contrast(UITheme.LYCORIS, lycoris_bg) >= 4.5, "%s LYCORIS panel title on its header band" % id)
		check(contrast(UITheme.LYCORIS, UITheme.PANEL) >= 4.5, "%s LYCORIS accent (›, ▼) on the panel body" % id)
		check(contrast(UITheme.TEXT_DIM, lycoris_bg) >= 4.5, "%s panel context line on the header band" % id)
		for color_ in [UITheme.WARNING, UITheme.DANGER]:
			var mood_bg := UITheme.REASONING.lerp(color_, 0.06)
			check(contrast(theme_.get_color("default_color", UITheme.V_THOUGHT), mood_bg) >= 4.5, "%s uneasy/alert thought" % id)
		for type_ in ["Button", UITheme.V_CANDIDATE, UITheme.V_TOOL]:
			for state in ["hover", "pressed"]:
				var fg := theme_.get_color("font_" + state + "_color", type_)
				var sb := theme_.get_stylebox(state, type_) as StyleBoxFlat
				check(contrast(fg, sb.bg_color) >= 4.5, "%s %s %s ink" % [id, type_, state])
		for role in ["INVESTIGATION", "PERM"]:
			check(contrast(UITheme.active_ink(UITheme.resolve(role)), UITheme.RAISED_HI) >= 4.5, "%s unlocked hover ink" % id)
		check(contrast(UITheme.ACCENT, UITheme.SESSION_RAIL) >= 4.5 and contrast(UITheme.BRAND, UITheme.SESSION_RAIL) >= 4.5, "%s logo/subtitle on broad colored rail" % id)
		check(contrast(UITheme.DISABLED, UITheme.BG) >= 4.5, "%s readable disabled draft" % id)
		check(contrast(UITheme.DISABLED, UITheme.REASONING.blend(Color(UITheme.DISABLED, 0.1))) >= 4.5, "%s readable standby nameplate" % id)
		finishes.append(UITheme.finish("radius"))
		check(contrast(theme_.get_color("default_color", UITheme.V_TEXT_IRIS), UITheme.AI_BUBBLE) >= 4.5, "%s IRIS reply" % id)
		check(contrast(theme_.get_color("default_color", UITheme.V_THOUGHT), UITheme.REASONING) >= 4.5, "%s IRIS thought" % id)
		var states := [UITheme.ACCENT, UITheme.BRAND, UITheme.INVESTIGATION, UITheme.FOCUS, UITheme.SELECTION, UITheme.SUCCESS, UITheme.WARNING, UITheme.DANGER, UITheme.DISABLED, UITheme.LYCORIS]
		for i in states.size():
			for j in range(i + 1, states.size()):
				check(states[i] != states[j], "%s semantic roles remain distinct" % id)
		print("palette %s: %d tokens; body/meta minimum %.2f:1; contrast matrix checked" % [id, UITheme.ROLES.size(), minimum_body])
	check(finishes == [12, 0, 2], "directions change silhouettes, not only hues")
	UITheme.scale_override = 1.0
	Prefs.load_prefs()
	var saved := Prefs.palette
	var saved_motion := Prefs.reduce_motion
	UITheme.set_palette(saved)
	Prefs.reduce_motion = true
	root.size = Vector2i(1280, 720)
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await frames()
	main._fast = true
	var gs := root.get_node("GameState")
	gs.text_speed = 0.01
	var guard := 0
	while not main._choices_shown() and guard < 4000:
		guard += 1
		await process_frame
	check(guard < 4000, "reached live choices")
	check(main.support_button.focus_mode == Control.FOCUS_ALL and main.support.close_button.focus_mode == Control.FOCUS_ALL, "hint tile + panel close have explicit keyboard focus targets")
	main._fast = false
	gs.add_clue("predecessor")
	gs.add_clue("report_policy")
	main.board.open()
	main.board.toggle_select("predecessor")
	await frames(12)
	var card: BoardCard = main.board.cards.predecessor
	card.user_moved = true
	card.position = Vector2(33, 53)
	var card_id := card.get_instance_id()
	await frames()
	var card_position := card.position
	var tokens: int = gs.tokens()
	var choices: Array = main.choice_box.get_children()
	main.show_file("公司檔案", "type: text\n\n需要核對的資料")
	main.support.open(["先核對來源。"])
	var entries: int = main.thought_box.entries.size()
	for id in UITheme.PALETTE_IDS:
		main.apply_palette(id, false)
		await frames()
		check(gs.tokens() == tokens, "switch costs no Token")
		check(main.board.cards.predecessor.get_instance_id() == card_id and card.position == card_position, "switch preserves hand-placed board card")
		check(main.board.is_selected("predecessor"), "switch preserves draft")
		check(main.choice_box.get_children() == choices, "switch preserves choices and callbacks")
		check(main.file_viewer.visible, "switch preserves open file")
		check(main.support.is_open() and main.support.shown_texts() == ["先核對來源。"] and main.thought_box.entries.size() == entries, "switch doesn't replay LYCORIS")
		check((main.support.get_theme_stylebox("panel") as StyleBoxFlat).border_color == UITheme.LYCORIS and main.support.title.get_theme_color("font_color") == UITheme.LYCORIS, "open LYCORIS panel repaints")
		check(main.thought_box.portrait.color == UITheme.ACCENT, "IRIS zone keeps IRIS's colour while LYCORIS answers")
		check(main.support_button.get_theme_color("font_color") != UITheme.LYCORIS, "persistent hint tile isn't LYCORIS red")
	# Real F9 event is consumed before GUI (also works with overlays).
	var before := UITheme.palette_id
	var event := InputEventKey.new()
	event.keycode = KEY_F9
	event.pressed = true
	Input.parse_input_event(event)
	await frames()
	event.pressed = false
	Input.parse_input_event(event)
	check(before != UITheme.palette_id, "F9 cycles palette")
	var cfg := ConfigFile.new()
	cfg.load(Prefs.PATH)
	check(cfg.get_value("ui", "palette", "") == UITheme.palette_id, "F9 persisted in settings.cfg")
	# Restore original player preference, even when assertions failed.
	Prefs.palette = saved
	Prefs.reduce_motion = saved_motion
	Prefs.save_prefs()
	UITheme.set_palette(saved)
	print("RESULT palette: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
