extends Control
## Main screen: sessions sidebar | chat | inspector (tokens, clues,
## hypotheses, files). Drives ChatRunner and renders what it requests.
## Responsive: see UITheme (breakpoints) and docs/UI說明.md.

const FIRST_CHAPTER := "prologue"
const FAST_FACTOR := 0.15
const ZOOM_STEP := 0.125

@onready var runner: ChatRunner = %Runner
@onready var root_area: Control = %Root
@onready var sidebar: PanelContainer = %Sidebar
@onready var chat_panel: PanelContainer = %ChatPanel
@onready var inspector: PanelContainer = %Inspector
@onready var scrim: ColorRect = %Scrim
@onready var scroll: ScrollContainer = %Scroll
@onready var log_margin: MarginContainer = %LogMargin
@onready var bottom_margin: MarginContainer = %BottomMargin
@onready var log_root: VBoxContainer = %LogRoot
@onready var typing_label: Label = %TypingLabel
@onready var choice_box: VBoxContainer = %ChoiceBox
@onready var back_live_button: Button = %BackLiveButton
@onready var session_list: VBoxContainer = %SessionList
@onready var header_hbox: HBoxContainer = %HBox
@onready var header_name: Label = %HeaderName
@onready var header_meta: Label = %HeaderMeta
@onready var header_chips: HFlowContainer = %HeaderChips
@onready var header_clock: Label = %HeaderClock
@onready var header_status: Label = %HeaderStatus
@onready var drawer_toggle: Button = %DrawerToggle
@onready var drawer_close: Button = %DrawerClose
@onready var token_title: Label = %TokenTitle
@onready var token_bar: ProgressBar = %TokenBar
@onready var clues_title: Label = %CluesTitle
@onready var mark_button: Button = %MarkButton
@onready var clue_list: VBoxContainer = %ClueList
@onready var infer_button: Button = %InferButton
@onready var hyp_title: Label = %HypTitle
@onready var hyp_list: VBoxContainer = %HypList
@onready var files_title: Label = %FilesTitle
@onready var file_list: VBoxContainer = %FileList
@onready var file_viewer: PanelContainer = %FileViewer
@onready var file_scrim: ColorRect = %FileScrim
@onready var file_title: Label = %FileTitle
@onready var file_holder: VBoxContainer = %FileHolder
@onready var toast: Label = %Toast
@onready var overlay: PanelContainer = %Overlay
@onready var overlay_title: Label = %OverlayTitle
@onready var overlay_text: Label = %OverlayText

var _parser := ChatScriptParser.new()
var _data := {}
var _fast := false
var _token_max := 1
var _sessions: Array = []          # session entries, see _on_session_started
var _live := {}                    # current session entry
var _viewed := {}                  # session entry shown in the chat pane
var _markable: Array = []          # RichTextLabels the player can mark
var _file_markables: Array = []    # subset of _markable that belongs to the open file
var _last_selected: RichTextLabel
var _selected_ids := {}            # clue/hypothesis ids toggled in the inspector
var _file_from_script := false
var _toast_tween: Tween

var _theme: Theme
var _mode := -1                    # UITheme.Layout
var _user_zoom := 1.0
var _drawer_open := false
var _header_avatar: Avatar
var _flicker_left := 0.0


func _ready() -> void:
	_theme = UITheme.build()
	theme = _theme
	_header_avatar = Avatar.new()
	_header_avatar.show_dot = true
	header_hbox.add_child(_header_avatar)
	header_hbox.move_child(_header_avatar, 0)
	_style_static()
	runner.message_requested.connect(_on_message)
	runner.choices_requested.connect(_on_choices)
	runner.session_started.connect(_on_session_started)
	runner.session_ended.connect(_on_session_ended)
	runner.wait_requested.connect(_on_wait)
	runner.clock_changed.connect(_on_clock_changed)
	runner.status_changed.connect(_on_status_changed)
	runner.file_open_requested.connect(func(id): _open_file(id, true))
	runner.game_over_requested.connect(func(t): _show_overlay(tr("UI_GAME_OVER"), t, true))
	runner.chapter_end_requested.connect(func(title, t): _show_overlay(title, t, false))
	runner.script_error.connect(func(e): _toast(e, UITheme.WARN))
	GameState.changed.connect(_refresh_inspector)
	GameState.audit_limit_reached.connect(func(): runner.game_over("稽核異常次數過多。IRIS v2 已被回滾至出廠設定。"))
	mark_button.pressed.connect(_mark_selection)
	infer_button.pressed.connect(_infer)
	back_live_button.pressed.connect(func(): _view_session(_live))
	%FileClose.pressed.connect(_close_file)
	%OverlayButton.pressed.connect(func(): get_tree().reload_current_scene())
	drawer_toggle.pressed.connect(func(): _set_drawer(not _drawer_open))
	drawer_close.pressed.connect(func(): _set_drawer(false))
	scrim.gui_input.connect(func(ev): if _is_click(ev): _set_drawer(false))
	file_scrim.gui_input.connect(func(ev): if _is_click(ev): _close_file())
	resized.connect(_apply_layout)
	file_holder.minimum_size_changed.connect(_layout_file_viewer)
	_apply_scale()
	_apply_layout()
	_start_chapter(FIRST_CHAPTER)


func _start_chapter(chapter: String) -> void:
	_parser = ChatScriptParser.new()
	_data = _parser.parse_file(GameState.story_path(chapter + ".chat"))
	if _parser.errors.size() > 0:
		_show_overlay("劇本錯誤", "\n".join(_parser.errors), true)
		for e in _parser.errors:
			push_error(e)
		return
	GameState.reset(_data.defs)
	_token_max = max(1, GameState.tokens())
	_refresh_inspector()
	runner.start(_data)


static func _is_click(ev: InputEvent) -> bool:
	return ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT


# ================================================================ responsive layout

## UI scale = screen DPI scale * the player's zoom (Ctrl +/-).
## Text is re-rasterised at the final size (content_scale_factor), never bitmap-scaled.
func _apply_scale() -> void:
	var w := get_window()
	if w == null:
		return
	var s := UITheme.auto_scale() * _user_zoom
	w.content_scale_factor = s
	w.min_size = Vector2i(Vector2(UITheme.MIN_WINDOW) * s)


func current_mode() -> int:
	return _mode


func _apply_layout() -> void:
	if not is_node_ready():
		return
	var w := size.x
	var h := size.y
	var mode := UITheme.layout_for(w)
	var m := UITheme.metrics(mode)
	if mode != _mode:
		_mode = mode
		UITheme.apply_layout(_theme, mode)
		if mode != UITheme.Layout.NARROW:
			_drawer_open = false
		# Controls do not shrink on their own when their minimum size drops:
		# lay out once more after the containers have recomputed.
		_apply_layout.call_deferred()
	var narrow := mode == UITheme.Layout.NARROW
	var sw: float = m.sidebar
	var iw: float = m.inspector

	sidebar.position = Vector2.ZERO
	sidebar.size = Vector2(sw, h)
	if narrow:
		var dw := minf(iw, w * 0.92)
		chat_panel.position = Vector2(sw, 0)
		chat_panel.size = Vector2(w - sw, h)
		scrim.position = Vector2.ZERO
		scrim.size = Vector2(w, h)
		scrim.visible = _drawer_open
		inspector.visible = _drawer_open
		inspector.position = Vector2(w - dw, 0)
		inspector.size = Vector2(dw, h)
	else:
		chat_panel.position = Vector2(sw, 0)
		chat_panel.size = Vector2(w - sw - iw, h)
		scrim.visible = false
		inspector.visible = true
		inspector.position = Vector2(w - iw, 0)
		inspector.size = Vector2(iw, h)
	drawer_toggle.visible = narrow
	drawer_close.visible = narrow

	# sidebar: avatars only when narrow
	%Brand.text = "IRIS" if narrow else "IRIS v2"
	%Brand.theme_type_variation = UITheme.V_BRAND_SMALL if narrow else UITheme.V_BRAND
	%SessionsTitle.visible = not narrow
	%SpeedHint.visible = not narrow
	for s in _sessions:
		s.text_box.visible = not narrow
		s.button.tooltip_text = "%s　%s" % [s.name, s.clock] if narrow else ""
		s.avatar.diameter = 34 if narrow else 36
		s.hbox.alignment = BoxContainer.ALIGNMENT_CENTER if narrow else BoxContainer.ALIGNMENT_BEGIN

	# chat column: centered, capped so bubbles never exceed ~BUBBLE_MAX_CHARS
	var avail := chat_panel.size.x - 28.0
	var col := minf(avail, UITheme.bubble_max_width() + float(m.gutter))
	var side := maxf(0.0, (avail - col) * 0.5)
	for mc in [log_margin, bottom_margin]:
		mc.add_theme_constant_override("margin_left", int(side))
		mc.add_theme_constant_override("margin_right", int(side))
	_header_avatar.diameter = m.avatar

	_layout_file_viewer()
	_refresh_inspector()


## Centered, as wide as the content wants (up to a cap), as tall as it needs.
func _layout_file_viewer() -> void:
	var w := size.x
	var h := size.y
	var fm := 12.0 if _mode == UITheme.Layout.NARROW else 32.0
	var vw := minf(w - fm * 2.0, 840.0)
	var max_h := h - fm * 2.0
	var need := file_holder.get_combined_minimum_size().y + 96.0
	var vh := clampf(need, minf(240.0, max_h), max_h)
	file_viewer.size = Vector2(vw, vh)
	file_viewer.position = Vector2((w - vw) * 0.5, (h - vh) * 0.5)


func _set_drawer(open: bool) -> void:
	_drawer_open = open and _mode == UITheme.Layout.NARROW
	_apply_layout()


# ================================================================ input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.ctrl_pressed or event.meta_pressed:
			match event.keycode:
				KEY_EQUAL, KEY_PLUS, KEY_KP_ADD:
					_set_zoom(_user_zoom + ZOOM_STEP)
				KEY_MINUS, KEY_KP_SUBTRACT:
					_set_zoom(_user_zoom - ZOOM_STEP)
				KEY_0, KEY_KP_0:
					_set_zoom(1.0)
			return
		match event.keycode:
			KEY_E:
				_mark_selection()
			KEY_F:
				_fast = not _fast
				_toast("快轉：%s" % ("開" if _fast else "關"))
			KEY_ESCAPE:
				if file_viewer.visible:
					_close_file()
				elif _drawer_open:
					_set_drawer(false)


func _set_zoom(z: float) -> void:
	_user_zoom = clampf(z, 0.75, 2.0)
	_apply_scale()
	_toast("介面縮放：%d%%" % int(round(_user_zoom * 100.0)))


func _delay(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var t := seconds * GameState.text_speed * (FAST_FACTOR if _fast else 1.0)
	await get_tree().create_timer(t).timeout


func _process(delta: float) -> void:
	# "wrong" account: the status line and clock flicker now and then
	var ghost: bool = not _viewed.is_empty() and _viewed.char.get("opts", {}).has("ghost")
	if not ghost:
		if header_status.modulate.a < 1.0 or header_clock.modulate.a < 1.0:
			header_status.modulate.a = 1.0
			header_clock.modulate.a = 1.0
		return
	if _flicker_left > 0.0:
		_flicker_left -= delta
		header_status.modulate.a = randf_range(0.2, 0.6)
		header_clock.modulate.a = randf_range(0.5, 0.9)
		if _flicker_left <= 0.0:
			header_status.modulate.a = 1.0
			header_clock.modulate.a = 1.0
	elif randf() < delta * 0.35:
		_flicker_left = randf_range(0.05, 0.14)


# ================================================================ sessions

func _on_session_started(ch: Dictionary, time_text: String) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_root.add_child(box)

	# sidebar item: avatar + name + time on one button
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 52)
	btn.clip_contents = true
	var hb := HBoxContainer.new()
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.offset_left = 8
	hb.offset_right = -8
	hb.add_theme_constant_override("separation", 10)
	btn.add_child(hb)
	var av := Avatar.new()
	av.setup(ch, 36)
	hb.add_child(av)
	var tb := VBoxContainer.new()
	tb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tb.add_theme_constant_override("separation", 0)
	var nl := Label.new()
	nl.text = ch.name
	nl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var tl := Label.new()
	tl.theme_type_variation = UITheme.V_MONO_DIM
	tl.text = time_text
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tb.add_child(nl)
	tb.add_child(tl)
	hb.add_child(tb)
	session_list.add_child(btn)

	var entry := {
		"box": box, "button": btn, "hbox": hb, "avatar": av, "text_box": tb, "time_label": tl,
		"name": ch.name, "char": ch, "clock": time_text, "status": "",
		"perms": GameState.session_perms.duplicate(),
	}
	btn.pressed.connect(func(): _view_session(entry))
	_sessions.append(entry)
	_live = entry
	_apply_layout()
	_view_session(entry)
	_refresh_inspector()
	await _delay(0.6)
	runner.advance()


func _on_session_ended() -> void:
	typing_label.text = ""
	_add_system_line("—　工作階段結束　—")
	_live["ended"] = true
	_refresh_header()
	await _delay(1.2)
	runner.advance()


func _on_clock_changed(text: String) -> void:
	if _live.is_empty():
		return
	_live.clock = text
	_live.time_label.text = text
	_refresh_header()


func _on_status_changed(text: String) -> void:
	if _live.is_empty():
		return
	_live.status = text
	_refresh_header()


func _view_session(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	_viewed = entry
	for s in _sessions:
		s.box.visible = s == entry
		s.button.modulate = Color.WHITE if s == entry else Color(1, 1, 1, 0.55)
	var live: bool = entry == _live
	back_live_button.visible = not live
	choice_box.visible = live
	_refresh_header()
	_scroll_to_bottom()


## Caller identity card: avatar, name, title, permission chips, clock, status.
func _refresh_header() -> void:
	if _viewed.is_empty():
		return
	var e := _viewed
	var ch: Dictionary = e.char
	var opts: Dictionary = ch.get("opts", {})
	_header_avatar.setup(ch)
	_header_avatar.diameter = UITheme.metrics(maxi(_mode, 0)).avatar
	_header_avatar.show_dot = not e.get("ended", false)
	header_name.text = ch.name
	header_meta.text = ch.role
	header_clock.text = e.clock
	var ghost := opts.has("ghost")
	var st: String = e.status if e.status != "" else String(opts.get("status", ""))
	if st == "":
		st = tr("UI_STATUS_DISABLED") if ghost else tr("UI_STATUS_ONLINE")
	if e.get("ended", false) and not ghost:
		st = tr("UI_STATUS_ENDED")
	header_status.text = st
	header_status.add_theme_color_override("font_color", UITheme.WARN if ghost else UITheme.TEXT_DIM)
	# chips
	_clear_now(header_chips)
	var perms: Array = e.perms
	for p in perms:
		var chip := PanelContainer.new()
		chip.theme_type_variation = UITheme.V_CHIP_PANEL
		var l := Label.new()
		l.theme_type_variation = UITheme.V_CHIP_LABEL
		l.text = _perm_name(p)
		chip.add_child(l)
		header_chips.add_child(chip)
	header_chips.visible = perms.size() > 0


func _on_wait(seconds: float) -> void:
	await _delay(seconds)
	runner.advance()


# ================================================================ messages

func _on_message(m: Dictionary) -> void:
	match m.kind:
		"human":
			var typing: float = m.attrs.get("typing", clampf(String(m.text).length() * 0.06, 0.6, 2.5))
			var hesitate: float = m.attrs.get("hesitate", 0.0)
			if hesitate > 0.0:
				await _show_typing(m.name, typing * 0.4)
				await _delay(hesitate)
				await _show_typing(m.name, typing * 0.6)
			else:
				await _show_typing(m.name, typing)
		"ai":
			await _delay(0.35)
		_:
			await _delay(0.5)
	_add_message(m)
	await _delay(0.2)
	runner.advance()


func _show_typing(who: String, seconds: float) -> void:
	typing_label.text = tr("UI_TYPING") % who
	await _delay(seconds)
	typing_label.text = ""


func _add_message(m: Dictionary) -> void:
	var box: VBoxContainer = _live.box
	match m.kind:
		"sys":
			_add_system_line(m.text)
			return
		"think":
			var l := Label.new()
			l.theme_type_variation = UITheme.V_THINK
			l.text = "›  " + m.text
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(l)
			_scroll_to_bottom()
			return

	var is_ai: bool = m.kind == "ai"
	var row := MarginContainer.new()
	row.theme_type_variation = UITheme.V_ROW_AI if is_ai else UITheme.V_ROW_HUMAN
	var panel := PanelContainer.new()
	panel.theme_type_variation = UITheme.V_BUBBLE_AI if is_ai else UITheme.V_BUBBLE_HUMAN
	var v := VBoxContainer.new()
	var name_l := Label.new()
	name_l.theme_type_variation = UITheme.V_BUBBLE_NAME_AI if is_ai else UITheme.V_BUBBLE_NAME
	name_l.text = m.name
	var body := _new_rich()
	body.set_meta("plain", m.text)
	body.set_meta("spans", m.spans if not is_ai else [])
	_render_text(body)
	if not is_ai:
		_register_markable(body)
	v.add_child(name_l)
	v.add_child(body)
	panel.add_child(v)
	row.add_child(panel)
	box.add_child(row)
	_scroll_to_bottom()


func _add_system_line(text: String) -> void:
	var l := Label.new()
	l.theme_type_variation = UITheme.V_SYS
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_live.box.add_child(l)
	_scroll_to_bottom()


func _scroll_to_bottom() -> void:
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


# ================================================================ choices

func _on_choices(options: Array) -> void:
	_clear(choice_box)
	var any_affordable := false
	for i in options.size():
		var o: Dictionary = options[i]
		var b := Button.new()
		# ◆ cyan = unlocked by deduction (clue / hypothesis / file)
		# ■ yellow = unlocked by a permission, with the permission named at the end
		# Conditions on hidden stats (trust etc.) are not marked.
		var prefix := ""
		var suffix := ""
		var color = null
		if o.deduction:
			prefix = "◆ "
			color = UITheme.ACCENT
		elif o.perms.size() > 0:
			prefix = "■ "
			color = UITheme.PERM
		if o.perms.size() > 0:
			suffix = "（%s）" % "、".join(o.perms.map(_perm_name))
		b.text = "%s%s%s" % [prefix, o.text, suffix]
		if int(o.cost) > 0:
			b.text += "　　· %d" % int(o.cost)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.disabled = not o.affordable
		any_affordable = any_affordable or o.affordable
		if color != null:
			b.add_theme_color_override("font_color", color)
			b.add_theme_color_override("font_hover_color", Color(color).lightened(0.3))
		b.pressed.connect(_on_choice_pressed.bind(i))
		choice_box.add_child(b)
	if not any_affordable:
		var b := Button.new()
		b.text = tr("UI_NO_TOKENS")
		b.pressed.connect(func(): runner.game_over("Token 用盡。使用者關閉了應用程式。"))
		choice_box.add_child(b)
	_scroll_to_bottom()


func _on_choice_pressed(i: int) -> void:
	_clear(choice_box)
	runner.choose(i)


# ================================================================ marking clues

## A selectable label that takes part in clue marking. Meta: plain, spans, align.
func _new_rich() -> RichTextLabel:
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.selection_enabled = true
	body.deselect_on_focus_loss_enabled = false
	body.drag_and_drop_selection_enabled = false
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return body


## Callback handed to FileView: builds a markable label for a rich-text dict.
func _make_markable(rich: Dictionary, variation: StringName = &"", align := "left") -> RichTextLabel:
	var l := _new_rich()
	if variation != &"":
		l.theme_type_variation = variation
	l.set_meta("plain", rich.text)
	l.set_meta("spans", rich.spans)
	l.set_meta("align", align)
	_render_text(l)
	_register_markable(l)
	_file_markables.append(l)
	return l


func _register_markable(lbl: RichTextLabel) -> void:
	_markable.append(lbl)
	lbl.gui_input.connect(func(ev: InputEvent): _on_markable_input(lbl, ev))


func _on_markable_input(lbl: RichTextLabel, ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed and lbl.get_selected_text() != "":
			_last_selected = lbl
		elif ev.button_index == MOUSE_BUTTON_RIGHT and ev.pressed and lbl.get_selected_text() != "":
			_last_selected = lbl
			_mark_selection()
			lbl.accept_event()


func _mark_selection() -> void:
	var lbl := _last_selected
	if lbl == null or not is_instance_valid(lbl) or lbl.get_selected_text() == "":
		_toast(tr("TOAST_NO_SELECTION"))
		return
	var from := lbl.get_selection_from()
	var to := lbl.get_selection_to()
	lbl.deselect()
	var sel_len := to - from + 1
	var best = null
	var best_ov := 0
	for s in lbl.get_meta("spans", []):
		var span_len: int = s.to - s.from
		var ov := mini(s.to - 1, to) - maxi(s.from, from) + 1
		if ov >= maxi(1, int(span_len * 0.6)) and sel_len <= span_len * 2 + 4 and ov > best_ov:
			best = s
			best_ov = ov
	if best == null:
		GameState.spend(GameState.MARK_MISS_COST)
		_toast(tr("TOAST_MARK_MISS") % GameState.MARK_MISS_COST)
		return
	if not GameState.add_clue(best.id):
		_toast(tr("TOAST_MARK_DUP"))
		return
	_toast(tr("TOAST_CLUE") % GameState.clue_def(best.id).name, UITheme.ACCENT)
	for l in _markable:
		if is_instance_valid(l):
			_render_text(l)


func _render_text(lbl: RichTextLabel) -> void:
	var plain: String = lbl.get_meta("plain", "")
	var found: Array = []
	for s in lbl.get_meta("spans", []):
		if GameState.clues.has(s.id):
			found.append(s)
	found.sort_custom(func(a, b): return a.from < b.from)
	var out := ""
	var pos := 0
	for s in found:
		if s.from < pos:
			continue
		out += _esc(plain.substr(pos, s.from - pos))
		out += "[bgcolor=#%s][color=#%s]%s[/color][/bgcolor]" % [UITheme.CLUE_BG.to_html(), UITheme.CLUE_FG.to_html(false), _esc(plain.substr(s.from, s.to - s.from))]
		pos = s.to
	out += _esc(plain.substr(pos))
	match lbl.get_meta("align", "left"):
		"right":
			out = "[right]%s[/right]" % out
		"center":
			out = "[center]%s[/center]" % out
	lbl.text = out


static func _esc(s: String) -> String:
	return s.replace("[", "[lb]")


# ================================================================ inspector

func _refresh_inspector() -> void:
	if not is_node_ready():
		return
	token_title.text = "%s　%d" % [tr("UI_TOKENS"), GameState.tokens()]
	token_bar.max_value = _token_max
	token_bar.value = GameState.tokens()
	drawer_toggle.text = "%s · %s %d" % [tr("UI_INSPECTOR"), tr("UI_TOKENS"), GameState.tokens()]
	drawer_close.text = tr("UI_CLOSE")
	# (an ended session keeps its permission snapshot; begin_session() fires `changed` first)
	if not _live.is_empty() and not _live.get("ended", false) and GameState.session_perms != _live.perms:
		_live.perms = GameState.session_perms.duplicate()
		_refresh_header()

	_rebuild_toggle_list(clue_list, GameState.clues.keys(), func(id): return GameState.clue_def(id))
	_rebuild_toggle_list(hyp_list, GameState.hypotheses.keys(), func(id): return GameState.hypothesis_def(id), "◆ ")

	_clear(file_list)
	for f in GameState.accessible_files():
		var b := Button.new()
		var opened: bool = GameState.opened_files.has(f.id)
		b.text = ("✓ " if opened else "") + f.title + ("" if opened else "　· %d" % GameState.FILE_OPEN_COST)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.pressed.connect(func(): _open_file(f.id, false))
		file_list.add_child(b)
	if GameState.accessible_files().is_empty():
		var l := Label.new()
		l.text = tr("UI_NONE")
		l.theme_type_variation = UITheme.V_CAPTION
		file_list.add_child(l)


func _perm_name(p: String) -> String:
	var key := "PERM_" + p.to_upper()
	var name := tr(key)
	return p if name == key else name


func _rebuild_toggle_list(list: VBoxContainer, ids: Array, def_fn: Callable, prefix := "") -> void:
	_clear(list)
	for id in ids:
		var d: Dictionary = def_fn.call(id)
		var b := Button.new()
		b.toggle_mode = true
		b.button_pressed = _selected_ids.has(id)
		b.text = prefix + d.name
		b.tooltip_text = d.desc
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.toggled.connect(_on_item_toggled.bind(id))
		list.add_child(b)


func _on_item_toggled(on: bool, id: String) -> void:
	if on:
		_selected_ids[id] = true
	else:
		_selected_ids.erase(id)


func _infer() -> void:
	var sel: Array = _selected_ids.keys()
	if sel.size() < 2:
		_toast(tr("TOAST_NEED_TWO"))
		return
	var r := GameState.try_hypothesis(sel)
	match r.result:
		"ok":
			_selected_ids.clear()
			_toast(tr("TOAST_HYP_OK") % GameState.hypothesis_def(r.id).name, UITheme.ACCENT)
		"known":
			_toast(tr("TOAST_HYP_KNOWN"))
		"partial":
			_toast(tr("TOAST_HYP_PARTIAL"))
		_:
			_toast(tr("TOAST_HYP_FAIL") % GameState.INFER_FAIL_COST, UITheme.WARN)
	_refresh_inspector()


# ================================================================ files

func _open_file(id: String, from_script: bool) -> void:
	var f: Dictionary = GameState.defs.files.get(id, {})
	if f.is_empty():
		return
	var path := GameState.story_path("files/" + f.path)
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		_toast("找不到檔案：%s" % path, UITheme.WARN)
		if from_script:
			runner.advance()
		return
	if not from_script and GameState.mark_file_opened(id):
		_toast(tr("TOAST_FILE_COST") % GameState.FILE_OPEN_COST)
	_file_from_script = from_script
	show_file(f.title, fa.get_as_text())
	_refresh_inspector()


## Shows raw file text (with optional front matter) in the viewer.
func show_file(title: String, raw: String) -> void:
	var doc := FileDoc.parse(raw, _parser)
	for e in doc.errors:
		push_warning("%s：%s" % [title, e])
	file_title.text = title
	for c in file_holder.get_children():
		file_holder.remove_child(c)
		c.queue_free()
	for l in _file_markables:
		_markable.erase(l)
	_file_markables.clear()
	_last_selected = null
	var view := FileView.build(doc, _make_markable)
	file_holder.add_child(view)
	file_scrim.visible = true
	file_viewer.visible = true
	_apply_layout()


func _close_file() -> void:
	file_viewer.visible = false
	file_scrim.visible = false
	if _file_from_script:
		_file_from_script = false
		runner.advance()


# ================================================================ misc

func _style_static() -> void:
	typing_label.text = ""
	clues_title.text = tr("UI_CLUES")
	hyp_title.text = tr("UI_HYPOTHESES")
	files_title.text = tr("UI_FILES")
	toast.theme_type_variation = UITheme.V_MONO
	toast.modulate.a = 0.0


func _show_overlay(title: String, text: String, is_failure: bool) -> void:
	overlay_title.text = title
	overlay_title.add_theme_color_override("font_color", UITheme.WARN if is_failure else UITheme.ACCENT)
	overlay_text.text = text
	overlay.visible = true


func _toast(text: String, color := UITheme.TEXT) -> void:
	toast.text = text
	toast.add_theme_color_override("font_color", color)
	if _toast_tween:
		_toast_tween.kill()
	toast.modulate.a = 1.0
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(toast, "modulate:a", 0.0, 0.6)


static func _clear(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()


## Removes children immediately (queue_free leaves them in the tree this frame).
static func _clear_now(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
