extends Control
## Main screen: sessions sidebar | chat | inspector (tokens, clues,
## hypotheses, files) + the inference board overlay (Tab), the IRIS zone
## (ThoughtBox: full-width band at the bottom, portrait + thoughts; history H), capture (擷取: right-click a hotspot / C + drag a box)
## and LYCORIS's support panel (SupportPanel: hints, slides in over the inspector; Q).
## Drives ChatRunner and renders what it requests.
## Responsive: see UITheme (breakpoints) and docs/UI說明.md.
## Motion: always through Motion.t(). Sound: through the Sfx autoload.

const FIRST_CHAPTER := "prologue"
const FAST_FACTOR := Motion.FAST_SCALE
## In-game seconds a message adds to the session clock (see _advance_clock).
const CLOCK_HUMAN := Vector3(3.0, 0.3, 20.0)   # base, per char, max
const CLOCK_AI := Vector3(4.0, 0.15, 12.0)
## IRIS reply reveal: a fast chunked "AI stream" (several chars per frame), not a typewriter.
## Whole reply takes n / IRIS_CPS seconds, clamped to [IRIS_STREAM_MIN, IRIS_STREAM_MAX].
const IRIS_CPS := 110.0
const IRIS_STREAM_MIN := 0.3
const IRIS_STREAM_MAX := 0.8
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
@onready var toggle_row: HBoxContainer = %ToggleRow
@onready var board_toggle: Button = %BoardToggle
@onready var drawer_toggle: Button = %DrawerToggle
@onready var drawer_close: Button = %DrawerClose
@onready var token_title: Label = %TokenTitle
@onready var token_bar: ProgressBar = %TokenBar
@onready var token_value: Label = %TokenValue
@onready var token_max: Label = %TokenMax
@onready var clues_count: Label = %CluesCount
@onready var hyp_count: Label = %HypCount
@onready var files_count: Label = %FilesCount
@onready var clues_title: Label = %CluesTitle
@onready var mark_button: Button = %MarkButton
@onready var clue_list: VBoxContainer = %ClueList
@onready var board_button: Button = %BoardButton
@onready var hyp_title: Label = %HypTitle
@onready var hyp_list: VBoxContainer = %HypList
@onready var files_title: Label = %FilesTitle
@onready var file_list: VBoxContainer = %FileList
@onready var file_viewer: PanelContainer = %FileViewer
@onready var file_scrim: ColorRect = %FileScrim
@onready var file_title: Label = %FileTitle
@onready var file_holder: VBoxContainer = %FileHolder
@onready var overlay: PanelContainer = %Overlay
@onready var overlay_title: Label = %OverlayTitle
@onready var overlay_text: Label = %OverlayText

var _parser := ChatScriptParser.new()
var _data := {}
var _fast := false:
	set(v):
		_fast = v
		Motion.fast = v
var _token_max := 1
var _sessions: Array = []          # session entries, see _on_session_started
var _live := {}                    # current session entry
var _viewed := {}                  # session entry shown in the chat pane
var _markable: Array = []          # RichTextLabels the player can mark
var _file_markables: Array = []    # subset of _markable that belongs to the open file
var _last_selected: RichTextLabel
var board: EvidenceBoard
var _file_title := ""
var _file_from_script := false
var popups: FeedbackPopups         # feedback near the click / related element (replaces the bottom toast)
var _ptr_pos := Vector2.ZERO       # last mouse button event (canvas coords) ...
var _ptr_ms := -100000             # ... and when (ticks)
var _key_ms := -100000             # last key press (ticks): keyboard-triggered feedback anchors to the related element
var _choice_view: Array = []       # the options on screen (for their cost popup)
var _unlock_seen := {}             # option key -> true: its 「由推論解鎖」 tag was shown once
var _tray_a := 0.0                 # 0..1: the lit tray behind the choices (lightness layers)
var _tray_on := false
var _tray_tween: Tween
var _log_width := 0.0             # ALLOCATED width, never a bubble's inherited minimum
var _bubble_fits: Array[Array] = []  # 64-bit row/panel ids; do not retain freed nodes

var _theme: Theme
var _mode := -1                    # UITheme.Layout
var _user_zoom := 1.0
var _drawer_open := false
var _header_avatar: Avatar
var _chips_shown = null            # perms the header chips were built for (rebuilt only on change)
var _title_card: Control
var _tc_date: Label
var _tc_name: Label
var _tc_role: Label
var _typing_text := ""
var _blink_t := 0.0
var _blink_on := true
var _caret_body: RichTextLabel     # latest IRIS output; keeps a blinking caret
var thought_box: ThoughtBox        # the IRIS zone: portrait + thoughts + idle quips + history (思考 lines)
var _thought_spacer: Control       # bottom of the sidebar: keeps its content above the protruding portrait
var _thought_burst := false        # the previous message was a thought (stack in one bubble)
var capture: CaptureLayer          # capture mode (C) overlay + shutter flash
var hotspots: Hotspots             # @hotspot -> on-screen rects (anchored to UI elements)
var _capture_button: Button
var _file_id := ""                 # id of the open file ("" = shown without an id)
var _file_types := {}              # file id -> FileDoc type (inspector glyphs; read once)
var _question_box: VBoxContainer   # inspector: compact 「目前的疑問」 line
var _question_label: Label
var _updating_questions := false
var _hint_lines: HintAgent         # LYCORIS's in-character lines (lycoris_lines.txt), loaded on first use
var support: SupportPanel          # LYCORIS's side panel (hints); over the inspector column / narrow drawer area
var support_button: ToolTile       # inspector tool row: 「支援 · 20」 (Q)
var support_toggle: Button         # narrow: chat header, next to 推論板 / 檢視


func _ready() -> void:
	Prefs.load_prefs()
	UITheme.set_palette(Prefs.palette)
	_theme = UITheme.build()
	theme = _theme
	_header_avatar = Avatar.new()
	header_hbox.add_child(_header_avatar)
	header_hbox.move_child(_header_avatar, 0)
	_style_static()
	SurfaceFinish.attach(sidebar, "rail")
	SurfaceFinish.attach(inspector, "rail")
	SurfaceFinish.attach(%Header, "header")
	_build_title_card()
	_build_thought_box()
	_build_support()
	board = EvidenceBoard.new()
	board.name = "Board"
	add_child(board)
	move_child(board, overlay.get_index())  # above the file viewer, below the popups + game-over overlay
	popups = FeedbackPopups.new()
	popups.name = "Popups"
	add_child(popups)
	move_child(popups, overlay.get_index())  # above the board, below the game-over overlay
	board.infer_requested.connect(_run_infer)
	_build_capture()
	_build_question_line()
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
	runner.iris_mood_changed.connect(func(m): thought_box.mood = m)
	runner.iris_quiet_changed.connect(func(q): thought_box.quiet = q)
	GameState.changed.connect(_refresh_inspector)
	GameState.presence_changed.connect(_on_presence_changed)
	GameState.clue_found.connect(_on_clue_found)
	GameState.questions_changed.connect(_on_question_changed)
	GameState.audit_limit_reached.connect(func(): runner.game_over("稽核異常次數過多。IRIS v2 已被回滾至出廠設定。"))
	mark_button.pressed.connect(_mark_selection)
	board_button.pressed.connect(_toggle_board)
	board_toggle.pressed.connect(_toggle_board)
	back_live_button.pressed.connect(func(): _view_session(_live))
	%FileClose.pressed.connect(_close_file)
	%OverlayButton.pressed.connect(func(): get_tree().reload_current_scene())
	drawer_toggle.pressed.connect(func(): _set_drawer(not _drawer_open))
	drawer_close.pressed.connect(func(): _set_drawer(false))
	scrim.gui_input.connect(func(ev): if _is_click(ev): _set_drawer(false))
	file_scrim.gui_input.connect(func(ev): if _is_click(ev): _close_file())
	resized.connect(_apply_layout)
	# inspector content keeps clear of its scrollbar (only while it shows)
	var ivb: VScrollBar = (%InspectorScroll as ScrollContainer).get_v_scroll_bar()
	ivb.visibility_changed.connect(func():
		(%Pad as MarginContainer).add_theme_constant_override("margin_right", 10 if ivb.visible else 0))
	file_holder.minimum_size_changed.connect(_layout_file_viewer)
	# soft UI click on every button, including ones created later
	for b in find_children("*", "BaseButton", true, false):
		_hook_button(b)
	get_tree().node_added.connect(_on_node_added)
	tree_exiting.connect(func(): get_tree().node_added.disconnect(_on_node_added))
	_apply_scale()
	_apply_layout()
	Sfx.start_ambient()
	_start_chapter(FIRST_CHAPTER)


func _on_node_added(n: Node) -> void:
	if n is BaseButton and is_ancestor_of(n):
		_hook_button(n)


func _hook_button(b: BaseButton) -> void:
	if not b.pressed.is_connected(Sfx.click):
		b.pressed.connect(Sfx.click)


func _start_chapter(chapter: String) -> void:
	_parser = ChatScriptParser.new()
	_data = _parser.parse_file(GameState.story_path(chapter + ".chat"))
	if _parser.errors.size() > 0:
		_show_overlay("劇本錯誤", "\n".join(_parser.errors), true)
		for e in _parser.errors:
			push_error(e)
		return
	GameState.reset(_data.defs)
	thought_box.chapter = chapter_number(chapter)
	thought_box.mood = GameState.iris_mood
	thought_box.quiet = GameState.iris_quiet
	_token_max = max(1, GameState.tokens())
	_refresh_inspector()
	runner.start(_data)


## Chapter number of a chapter file name: prologue = 0, "ch3" / "chapter_3" = 3.
static func chapter_number(chapter: String) -> int:
	if chapter == FIRST_CHAPTER:
		return 0
	var re := RegEx.new()
	re.compile("(\\d+)")
	var m := re.search(chapter)
	return int(m.get_string(1)) if m != null else 0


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


func _apply_layout(passes := 2) -> void:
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
	# the IRIS zone takes the bottom; the three columns end at its top
	var g := ThoughtBox.geometry(Vector2(w, h), narrow)
	var zt: float = g.zone_top

	sidebar.position = Vector2.ZERO
	sidebar.size = Vector2(sw - UITheme.COLUMN_SEAM, zt)
	# Set the bubble cap BEFORE sizing the panel. A bubble's custom minimum
	# otherwise keeps the entire chat wider than its allocation after a resize.
	var chat_w := w - sw - (0.0 if narrow else iw + UITheme.COLUMN_SEAM)
	var avail := chat_w - UITheme.CHAT_PAD * 2.0
	var col := minf(avail, UITheme.bubble_max_width() + float(m.gutter))
	var side := maxf(0.0, (avail - col) * 0.5)
	var scrollbar_w := scroll.get_v_scroll_bar().get_combined_minimum_size().x
	_log_width = maxf(48.0, avail - side * 2.0 - UITheme.SCROLL_LANE - scrollbar_w)
	_refit_all_bubbles()
	if narrow:
		var dw := minf(iw, w * 0.92)
		chat_panel.position = Vector2(sw, 0)
		chat_panel.size = Vector2(chat_w, zt)
		scrim.position = Vector2.ZERO
		scrim.size = Vector2(w, h)
		scrim.visible = _drawer_open
		inspector.visible = _drawer_open
		inspector.position = Vector2(w - dw, 0)
		inspector.size = Vector2(dw, zt)
	else:
		chat_panel.position = Vector2(sw, 0)
		chat_panel.size = Vector2(chat_w, zt)
		scrim.visible = false
		inspector.visible = true
		inspector.position = Vector2(w - iw, 0)
		inspector.size = Vector2(iw, zt)
	toggle_row.visible = narrow
	drawer_close.visible = narrow
	# tool tiles: one row of four; MEDIUM's narrower column fits them 2 x 2
	(%Tools as GridContainer).columns = 2 if mode == UITheme.Layout.MEDIUM else 4
	_title_card.position = chat_panel.position
	_title_card.size = chat_panel.size

	# sidebar: avatars only when narrow
	(%Brand as BrandLogo).set_mode(mode)   # logo mark (+ wordmark, + subtitle at WIDE)
	%SessionsTitle.visible = not narrow
	%SpeedHint.visible = not narrow
	for s in _sessions:
		s.text_box.visible = not narrow
		_update_session_tooltip(s)
		s.avatar.diameter = 34 if narrow else 36
		s.hbox.alignment = BoxContainer.ALIGNMENT_CENTER if narrow else BoxContainer.ALIGNMENT_BEGIN

	# The scrollbar lane belongs to the transcript, not to the sent message.
	# Reserve it even before overflow to prevent edge jumps when it appears.
	log_margin.add_theme_constant_override("margin_left", int(side))
	log_margin.add_theme_constant_override("margin_right", int(side) + UITheme.SCROLL_LANE)
	bottom_margin.add_theme_constant_override("margin_left", int(side))
	bottom_margin.add_theme_constant_override("margin_right", int(side))
	_header_avatar.diameter = m.avatar

	_layout_iris_zone(g, narrow, side)
	_layout_support()
	_layout_file_viewer()
	_refresh_inspector()
	# Container minimum-size invalidation is deferred. Retry after reflow even
	# within the SAME breakpoint (e.g. 1920 -> 1280), with a bounded budget.
	if passes > 0 and chat_panel.size.x > chat_w + 0.5:
		_apply_layout.call_deferred(passes - 1)


## IRIS zone (ThoughtBox.geometry): the portrait's frame (and the character
## popping out of it, g.art) protrudes above the zone's top into the sidebar
## and (when the chat column reaches that far left) the chat's bottom row. The sidebar keeps its content above the frame
## (_thought_spacer); the chat's bottom row (typing line + choices) is pushed
## right of the frame and made at least as tall as the protrusion, so the log
## always ends above the portrait. The capture hint sits above the portrait.
func _layout_iris_zone(g: Dictionary, narrow: bool, side: float) -> void:
	var zt: float = g.zone_top
	var sb_style := sidebar.get_theme_stylebox("panel")
	_thought_spacer.custom_minimum_size.y = maxf(0.0, zt - float(g.art_top) - sb_style.get_margin(SIDE_BOTTOM) + 8.0)
	var cp_style := chat_panel.get_theme_stylebox("panel")
	var content_x := chat_panel.position.x + cp_style.get_margin(SIDE_LEFT)
	var inset: float = float(g.art_right) + 14.0 - content_x
	if inset > side:
		bottom_margin.add_theme_constant_override("margin_left", int(ceilf(inset)))
		bottom_margin.custom_minimum_size.y = maxf(0.0, zt - cp_style.get_margin(SIDE_BOTTOM) - float(g.art_top) + 8.0)
	else:
		bottom_margin.custom_minimum_size.y = 0.0
	thought_box.place(g, narrow)
	if capture != null:
		capture.bottom_reserve = size.y - float(g.art_top)   # above the portrait (and its pop-out art) too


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
	var was := _drawer_open
	_drawer_open = open and _mode == UITheme.Layout.NARROW
	if _drawer_open and support != null:
		support.close()   # same area: the drawer replaces the support panel
	_apply_layout()
	if _drawer_open and not was:
		_fade_in(inspector)
		_fade_in(scrim)


# ================================================================ input

## Tab opens/closes the board. Handled before the GUI so focus navigation
## never swallows it.
func _input(event: InputEvent) -> void:
	# where the player last clicked / when they last pressed a key: feedback
	# popups appear next to whatever triggered them (see _toast)
	if event is InputEventMouseButton:
		_ptr_pos = (make_input_local(event) as InputEventMouseButton).position
		_ptr_ms = Time.get_ticks_msec()
	elif event is InputEventKey and event.pressed:
		_key_ms = Time.get_ticks_msec()
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		var next := (UITheme.PALETTE_IDS.find(UITheme.palette_id) + 1) % UITheme.PALETTE_IDS.size()
		apply_palette(UITheme.PALETTE_IDS[next])
		_toast("介面主題：" + UITheme.palette_name(), UITheme.BRAND, _speed_hint_or_null())
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_TAB \
			and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
		if overlay.visible:
			return
		capture.cancel()
		_toggle_board()
		get_viewport().set_input_as_handled()
	# Space / Enter = next thought line (AVG), before any focused button sees it
	elif event is InputEventKey and event.pressed and not event.echo \
			and event.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] \
			and not event.ctrl_pressed and not event.alt_pressed and not event.meta_pressed:
		if _zone_keys_ok() and support.is_open():
			support.advance()   # LYCORIS's panel first; IRIS's waiting line keeps waiting
			get_viewport().set_input_as_handled()
		elif _zone_keys_ok() and thought_box.can_advance():
			thought_box.advance()
			get_viewport().set_input_as_handled()
	# right-click = capture the hotspot under the cursor, unless it is on
	# selected text (then the label marks the text, as before)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		if capture.active:
			return
		var p: Vector2 = (make_input_local(event) as InputEventMouseButton).position
		if _selection_at(p):
			return
		if capture_at(p):
			get_viewport().set_input_as_handled()


## Space / Enter go to the IRIS zone unless something modal has the keys
## (board: Enter picks cards; capture mode; end screens).
func _zone_keys_ok() -> bool:
	return not overlay.visible and not board.is_open() and not capture.active


func _toggle_thoughts() -> void:
	if overlay.visible:
		return
	if not thought_box.is_history_open() and file_viewer.visible:
		_close_file()
	thought_box.toggle_history()


func _toggle_board() -> void:
	if board.is_open():
		board.close()
		return
	capture.cancel()
	thought_box.close_history()
	if file_viewer.visible:
		_close_file()
	if _drawer_open:
		_set_drawer(false)
	board.open()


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
			KEY_H:
				_toggle_thoughts()
			KEY_Q:
				toggle_support()
			KEY_C:
				toggle_capture_mode()
			KEY_F:
				_fast = not _fast
				_toast("快轉：%s" % ("開" if _fast else "關"), UITheme.TEXT, _speed_hint_or_null())
			KEY_M:
				var muted := Sfx.toggle_mute()
				Prefs.save_prefs()
				_toast(tr("TOAST_SOUND") % tr("UI_OFF" if muted else "UI_ON"), UITheme.TEXT, _speed_hint_or_null())
			KEY_R:
				Prefs.reduce_motion = not Prefs.reduce_motion
				Prefs.save_prefs()
				_refresh_header()
				_toast(tr("TOAST_MOTION") % tr("UI_ON" if Prefs.reduce_motion else "UI_OFF"), UITheme.TEXT, _speed_hint_or_null())
			KEY_ESCAPE:
				if capture.active:
					capture.cancel()
				elif thought_box.is_history_open():
					thought_box.close_history()
				elif board.is_open():
					board.close()
				elif file_viewer.visible:
					_close_file()
				elif support.is_open():
					support.close()
				elif _drawer_open:
					_set_drawer(false)


## Keyboard toggles (F / M / R) report next to the shortcut list (sidebar),
## or under the header when the sidebar is collapsed.
func _speed_hint_or_null():
	var sh: Control = %SpeedHint
	return sh if sh.is_visible_in_tree() else null


## Repaint existing surfaces in place: no scene reload, story advancement,
## board-card replacement or choice callbacks. Layout/input/state stay owned
## by their original components. Tests/captures may opt out of persistence.
func apply_palette(id: String, persist := true) -> void:
	UITheme.set_palette(id)
	if persist:
		Prefs.palette = UITheme.palette_id
		Prefs.save_prefs()
	_theme = UITheme.build()
	UITheme.apply_layout(_theme, maxi(_mode, 0))
	theme = _theme
	(%Brand as BrandLogo).refresh_palette()
	thought_box.refresh_palette()
	support.refresh_palette()
	capture.refresh_palette()
	for child in choice_box.get_children():
		if child is ChoiceButton and not child.is_queued_for_deletion():
			child.refresh_palette()
	for label in _markable:
		if is_instance_valid(label):
			_render_text(label)
	if is_instance_valid(_caret_body):
		var plain: String = _caret_body.get_meta("plain", "")
		_caret_body.text = _iris_text(plain, plain.length(), _blink_on)
	(_title_card.get_child(0) as ColorRect).color = Color(UITheme.BG, 0.96)
	file_title.add_theme_color_override("font_color", UITheme.BRAND)
	_tc_name.add_theme_color_override("font_color", UITheme.BRAND)
	$Bg.color = UITheme.BG
	_apply_layout() # finishes can change corner/depth, never retain stale minima
	_refresh_header()
	popups.clear()
	_refresh_inspector()
	# Procedural drawing reads semantic getters on each redraw.
	for control in find_children("*", "Control", true, false):
		control.queue_redraw()


func _set_zoom(z: float) -> void:
	_user_zoom = clampf(z, 0.75, 2.0)
	_apply_scale()
	_toast("介面縮放：%d%%" % int(round(_user_zoom * 100.0)))


func _delay(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var t := seconds * GameState.text_speed * (FAST_FACTOR if _fast else 1.0)
	await get_tree().create_timer(t).timeout


## Per frame: ONLY the caret blink (typing line + last IRIS output), and only
## when its on/off phase flips. Nothing in the header changes per frame (the
## old ghost flicker of the header status / clock was removed).
func _process(delta: float) -> void:
	_update_blink(delta)


## One shared blink for the "X is typing" caret and the caret after the last IRIS output.
func _update_blink(delta: float) -> void:
	_blink_t += delta
	var on := int(_blink_t * 2.0) % 2 == 0
	if Prefs.reduce_motion:
		on = true
	if on == _blink_on:
		return
	_blink_on = on
	if _typing_text != "":
		typing_label.text = _typing_text + (" ▌" if on else "  ")
	if _caret_body != null and is_instance_valid(_caret_body):
		var plain: String = _caret_body.get_meta("plain", "")
		_caret_body.text = _iris_text(plain, plain.length(), on)


# ================================================================ sessions

func _on_session_started(ch: Dictionary, time_text: String) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_root.add_child(box)

	# sidebar item: avatar + name + time on one button
	var btn := Button.new()
	btn.theme_type_variation = UITheme.V_SESSION
	btn.toggle_mode = true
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
	av.presence = GameState.presence_of(String(ch.id)).state
	CaptureRules.tag(av, "sidebar:%s" % ch.id, String(ch.name))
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
	tl.theme_type_variation = UITheme.V_STAMP
	tl.text = time_text
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	tb.add_child(nl)
	tb.add_child(tl)
	hb.add_child(tb)
	session_list.add_child(btn)

	var nth := 1
	for s in _sessions:
		if String(s.char.id) == String(ch.id):
			nth += 1
	var entry := {
		"box": box, "button": btn, "hbox": hb, "avatar": av, "text_box": tb, "time_label": tl,
		"name": ch.name, "char": ch, "clock": time_text,
		"perms": GameState.session_perms.duplicate(),
		"vc": _parse_clock(time_text),
		"key": _sessions.size(),   # thoughts of this session carry it (ThoughtBox.live_key)
		"nth": nth,                # n-th session with this character (@review 角色#N)
	}
	btn.pressed.connect(func(): _view_session(entry))
	_sessions.append(entry)
	_live = entry
	_clear_caret()
	_thought_burst = false
	thought_box.clear_bubble()
	thought_box.live_key = int(entry.key)
	_apply_layout()
	_view_session(entry)
	_refresh_inspector()
	await _show_title_card(ch, time_text)
	await _delay(0.6)
	runner.advance()


func _on_session_ended() -> void:
	typing_label.text = ""
	_typing_text = ""
	_clear_caret()
	_add_system_line("—　工作階段結束　—")
	_live["ended"] = true
	_update_session_tooltip(_live)
	_refresh_header()
	_refresh_hint()
	await _delay(1.2)
	runner.advance()


func _on_clock_changed(text: String) -> void:
	if _live.is_empty():
		return
	_live.clock = text
	_live.vc = _parse_clock(text)
	_live.time_label.text = text
	_refresh_header()


func _on_status_changed(_text: String) -> void:
	_refresh_header()


## Presence (online/idle/dnd/offline + status text) changed for a character:
## update the dot on every sidebar avatar of that character and the header.
func _on_presence_changed(char_id: String) -> void:
	var st: String = GameState.presence_of(char_id).state
	for s in _sessions:
		if String(s.char.id) == char_id:
			s.avatar.presence = st
			_update_session_tooltip(s)
	if not _viewed.is_empty() and String(_viewed.char.id) == char_id:
		_refresh_header()
	_refresh_hint()   # hint conditions may test presence_is()
	_update_questions()   # ...and question conditions too


## Label under the name: custom status text, else a default for the state
## (an ended session that went offline says "session ended").
func _presence_text(e: Dictionary) -> String:
	var p: Dictionary = GameState.presence_of(String(e.char.id))
	if String(p.text) != "":
		return p.text
	match p.state:
		"online":
			return tr("UI_STATUS_ONLINE")
		"idle":
			return tr("UI_STATUS_IDLE")
		"dnd":
			return tr("UI_STATUS_DND")
	return tr("UI_STATUS_ENDED") if e.get("ended", false) else tr("UI_STATUS_OFFLINE")


func _update_session_tooltip(s: Dictionary) -> void:
	var narrow := _mode == UITheme.Layout.NARROW
	s.button.tooltip_text = "%s　%s\n%s" % [s.name, s.clock, _presence_text(s)] if narrow else _presence_text(s)


func _view_session(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	var switching: bool = not _viewed.is_empty() and _viewed != entry
	_viewed = entry
	for s in _sessions:
		s.box.visible = s == entry
		s.button.set_pressed_no_signal(s == entry)
		s.button.modulate = Color.WHITE # unread/review never fades comparison-critical ink
	var live: bool = entry == _live
	back_live_button.visible = not live
	choice_box.visible = live
	_sync_tray()
	# the IRIS zone follows the viewed session (its thoughts / review / standby)
	if live:
		thought_box.view_live()
	else:
		thought_box.view_past(int(entry.key), review_lines(entry), bool(entry.get("ended", false)))
	_refresh_header()
	_refresh_hint()
	_scroll_to_bottom()
	if switching:
		_session_transition()


# ---------------------------------------------------------------- hint agent (LYCORIS)
# Buttons: support_button (4th inspector tool tile 「支援 · 20」, key Q) and,
# narrow, support_toggle (chat header). Data: @hint lines (HintAgent.pick) +
# story/<lang>/lycoris_lines.txt (the "nothing new" lines). Cost:
# GameState.HINT_COST (one hint, no tiers). Shown in LYCORIS's own side panel
# (SupportPanel), never in the IRIS zone.

func _build_support() -> void:
	support = SupportPanel.new()
	support.make_label = _make_thought_label
	support.drop_label = _drop_markable
	root_area.add_child(support)
	# above the columns, the narrow drawer and its scrim; below the IRIS zone
	# layer (its history panel opens over everything)
	root_area.move_child(support, thought_box.get_index())
	support.closed.connect(_refresh_hint)
	support.close_button.tooltip_text = tr("UI_SUPPORT_CLOSE_TIP")
	support_button = ToolTile.new()
	support_button.name = "SupportButton"
	support_button.glyph = "support"
	support_button.key_hint = "Q"
	support_button.focus_mode = Control.FOCUS_ALL
	support_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	support_button.pressed.connect(request_hint)
	%Tools.add_child(support_button)
	support_toggle = Button.new()
	support_toggle.name = "SupportToggle"
	support_toggle.focus_mode = Control.FOCUS_ALL
	support_toggle.pressed.connect(request_hint)
	toggle_row.add_child(support_toggle)
	toggle_row.move_child(support_toggle, 0)


## The panel's rect: the inspector column (same rect); narrow: the drawer
## area, ending above the choices so it never covers them.
func _layout_support() -> void:
	if support == null or not is_node_ready():
		return
	var r := Rect2(inspector.position, inspector.size)
	if _mode == UITheme.Layout.NARROW:
		var m := UITheme.metrics(_mode)
		var dw := minf(float(m.inspector), size.x * 0.92)
		r = Rect2(size.x - dw, 0.0, dw, inspector.size.y if inspector.size.y > 0.0 else size.y)
		r.size.y = float(ThoughtBox.geometry(size, true).zone_top)
		if _choices_shown():
			var cr := choice_box.get_global_rect()
			r.size.y = minf(r.size.y, cr.position.y - 8.0 - r.position.y)
	support.place(r)


## True when the open panel hides part of the chat (narrow).
func support_covers_chat() -> bool:
	return support != null and support.is_open() and _mode == UITheme.Layout.NARROW


## The hint button the player sees: the tool tile, or (narrow) the header button.
func hint_button() -> Button:
	return support_toggle if _mode == UITheme.Layout.NARROW else support_button


## Q: asks LYCORIS (like the button); closes the panel when it is open.
func toggle_support() -> void:
	if support.is_open():
		support.close()
		return
	request_hint()


## The session the hint button is about: the one being viewed (else the live one).
func _hint_session() -> Dictionary:
	return _viewed if not _viewed.is_empty() else _live


## Where the viewed conversation is (HintAgent.phase_ok): "choice" (choices
## up, or the session has ended), "pause" (an IRIS thought waiting for a
## click) or "busy" (messages still coming: no hint may get ahead of them).
func hint_phase() -> String:
	var e := _hint_session()
	if e.is_empty():
		return "busy"
	if e != _live or bool(e.get("ended", false)) or _choices_shown():
		return "choice"
	return "pause" if thought_box.is_waiting() and not thought_box.is_revealing() else "busy"


## What a press of the hint button would do now:
##   {ok (clickable), reason ("" | "busy" | "over"), kind ("new" | "replay" |
##    "tokens" | "none"), id, lines, cost, pool (lycoris_lines kind for a
##    free line: "none" | "wait" | "ended")}
func hint_state() -> Dictionary:
	var st := {"ok": true, "reason": "", "kind": "none", "id": "", "lines": [], "cost": 0, "pool": "none"}
	if overlay.visible:
		st.ok = false
		st.reason = "over"
		return st
	if support != null and support.is_open():
		st.ok = false
		st.reason = "busy"
		return st
	var e := _hint_session()
	if e.is_empty():
		return st
	var phase := hint_phase()
	var hints: Array = _data.get("defs", {}).get("hints", [])
	var p := HintAgent.pick(hints, String(e.char.id), int(e.get("nth", 1)), phase,
		func(c: String) -> bool: return runner.eval_condition(c), GameState)
	st.kind = p.kind
	st.id = p.id
	st.lines = p.lines
	if p.kind == "new":
		st.cost = GameState.HINT_COST
		if GameState.tokens() < GameState.HINT_COST:
			st.kind = "tokens"
	if bool(e.get("ended", false)):
		st.pool = "ended"
	elif phase == "busy":
		st.pool = "wait"
	return st


func _refresh_hint() -> void:
	if support == null or not is_node_ready():
		return
	var st := hint_state()
	var tip := tr("UI_HINT_TIP") % GameState.HINT_COST
	match String(st.reason):
		"busy":
			tip = tr("UI_HINT_TIP_BUSY")
		"over":
			tip = tr("UI_HINT_TIP_OVER")
	# investigation-tool look; LYCORIS red is reserved for the panel itself
	for b: Button in [support_button, support_toggle]:
		b.text = tr("UI_TOOL_SUPPORT") % GameState.HINT_COST
		b.disabled = not bool(st.ok)
		b.tooltip_text = tip


## The hint button / Q. LYCORIS always answers in its side panel, about the viewed
## conversation: a new hint (-HINT_COST, popup), a hint already bought again
## (free, with a lead-in line), or an in-character "nothing new" / "not
## enough tokens" line (free). Every press is logged (GameState.hint_log).
## Returns the state it acted on.
func request_hint() -> Dictionary:
	var st := hint_state()
	if not st.ok:
		_refresh_hint()
		return st
	if _hint_lines == null:
		_hint_lines = HintAgent.load_file(GameState.story_path(HintAgent.LINES_FILE))
	var e := _hint_session()
	var who := String(e.char.id) if not e.is_empty() else ""
	var nth := int(e.get("nth", 1)) if not e.is_empty() else 0
	var when := String(e.get("clock", ""))
	var lines: Array = []
	var head := tr("UI_HINT_HEAD")
	var cost := 0
	match String(st.kind):
		"new":
			cost = GameState.log_hint("new", String(st.id), who, nth, when)
			lines = st.lines.duplicate()
		"replay":
			GameState.log_hint("replay", String(st.id), who, nth, when)
			lines = [_hint_lines.pick_line("replay")] + st.lines
			head = tr("UI_HINT_HEAD_REPLAY")
		"tokens":
			GameState.log_hint("tokens", String(st.id), who, nth, when)
			lines = [_hint_lines.pick_line("tokens", GameState.HINT_COST)]
		_:
			GameState.log_hint("none", "", who, nth, when)
			lines = [_hint_lines.pick_line(String(st.pool))]
	var meta := {"head": head, "who": "LYCORIS", "when": when}
	if not e.is_empty():
		var clock := String(e.get("clock", ""))
		var hm := clock.substr(clock.rfind("）") + 1).strip_edges() if clock.contains("）") else clock
		meta.context = tr("UI_SUPPORT_CONTEXT") % ("%s　%s" % [e.name, hm]).strip_edges()
	if _drawer_open:
		_set_drawer(false)
	_layout_support()
	support.open(lines, meta)
	if cost > 0:
		# just left of the panel's header (where the answer comes from): the
		# panel's column, down to the window's bottom, is kept clear
		var col := support.target_rect()
		col.size.y = size.y - col.position.y
		_toast_at("-%d Token" % cost, UITheme.TEXT, support.header_rect(), [col])
	_refresh_hint()
	return st


## Authored @review lines that apply to a session entry (character + optional
## #N, condition true now): [{text, spans}]. Only for ended sessions.
func review_lines(entry: Dictionary) -> Array:
	var out: Array = []
	if not entry.get("ended", false):
		return out
	for rv in _data.get("defs", {}).get("reviews", []):
		if String(rv.char) != String(entry.char.id):
			continue
		if int(rv.nth) > 0 and int(rv.nth) != int(entry.get("nth", 1)):
			continue
		if String(rv.cond) != "" and not runner.eval_condition(String(rv.cond)):
			continue
		out.append({"text": rv.text, "spans": rv.spans, "when": entry.get("clock", "")})
	return out


## Session switch: the log fades in. (The header is NOT animated: an avatar
## fade-in here read as part of the "header flicker" bug.)
func _session_transition() -> void:
	var d := Motion.t(0.22)
	if d <= 0.0:
		return
	log_margin.modulate.a = 0.0
	create_tween().tween_property(log_margin, "modulate:a", 1.0, d)


# ---------------------------------------------------------------- in-game clock
# Every message gets a timestamp (HH:MM). The session clock is authored with
# `do session("lin", "3/15（一）09:12")` / `do time(...)`; between those, a
# virtual clock advances a few seconds per message (CLOCK_HUMAN / CLOCK_AI) so
# a long exchange visibly takes minutes. The header and the session list show
# the same ticking clock. `do time(...)` always resets it to the authored time.

func _parse_clock(text: String) -> Dictionary:
	var re := RegEx.new()
	re.compile("^(.*?)(\\d{1,2}):(\\d{2})\\s*$")
	var m := re.search(text)
	if m == null:
		return {}
	return {"prefix": m.get_string(1), "secs": float(int(m.get_string(2)) * 3600 + int(m.get_string(3)) * 60)}


func _stamp(entry: Dictionary) -> String:
	var vc: Dictionary = entry.get("vc", {})
	if vc.is_empty():
		return ""
	var secs := int(vc.secs)
	return "%02d:%02d" % [(secs / 3600) % 24, (secs / 60) % 60]


func _advance_clock(entry: Dictionary, text: String, params: Vector3) -> void:
	var vc: Dictionary = entry.get("vc", {})
	if vc.is_empty():
		return
	var before := _stamp(entry)
	vc.secs += clampf(params.x + params.y * text.length(), params.x, params.z)
	var after := _stamp(entry)
	if after != before:
		entry.clock = "%s%s" % [vc.prefix, after]
		entry.time_label.text = entry.clock
		if entry == _viewed:
			header_clock.text = entry.clock


## Date title card at the start of a session (skipped with reduce motion).
func _show_title_card(ch: Dictionary, time_text: String) -> void:
	if Motion.reduced():
		return
	_tc_date.text = time_text
	_tc_date.visible = time_text != ""
	_tc_name.text = ch.name
	_tc_role.text = ch.role
	_title_card.modulate.a = 0.0
	_title_card.visible = true
	var tw := create_tween()
	tw.tween_property(_title_card, "modulate:a", 1.0, Motion.t(0.4))
	tw.tween_interval(Motion.t(1.1))
	tw.tween_property(_title_card, "modulate:a", 0.0, Motion.t(0.5))
	await tw.finished
	_title_card.visible = false


func _build_title_card() -> void:
	_title_card = Control.new()
	_title_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_card.visible = false
	var bg := ColorRect.new()
	bg.color = Color(UITheme.BG, 0.96)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_title_card.add_child(bg)
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	_tc_date = Label.new()
	_tc_date.theme_type_variation = UITheme.V_TITLE_MONO
	_tc_date.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tc_name = Label.new()
	_tc_name.theme_type_variation = UITheme.V_NARRATIVE   # narrative title: weight + spacing
	_tc_name.add_theme_color_override("font_color", UITheme.BRAND)
	_tc_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tc_role = Label.new()
	_tc_role.theme_type_variation = UITheme.V_META
	_tc_role.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for l in [_tc_date, _tc_name, _tc_role]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	cc.add_child(v)
	_title_card.add_child(cc)
	root_area.add_child(_title_card)
	root_area.move_child(_title_card, chat_panel.get_index() + 1)


## Caller identity card: avatar, name, title, permission chips, clock, status.
func _refresh_header() -> void:
	if _viewed.is_empty():
		return
	var e := _viewed
	var ch: Dictionary = e.char
	_header_avatar.setup(ch)
	_header_avatar.diameter = UITheme.metrics(maxi(_mode, 0)).avatar
	var pres: Dictionary = GameState.presence_of(String(ch.id))
	_header_avatar.presence = pres.state
	header_name.text = ch.name
	header_meta.text = ch.role
	header_clock.text = e.clock
	header_status.text = _presence_text(e)
	header_status.add_theme_color_override("font_color", UITheme.presence_text_color(pres.state))
	# chips: rebuilt only when the permission list changed (no re-layout otherwise)
	var perms: Array = e.perms
	if _chips_shown is Array and _chips_shown == perms:
		return
	_chips_shown = perms.duplicate()
	_clear_now(header_chips)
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
	await _add_message(m)
	await _delay(0.2)
	runner.advance()


## "X is typing…▌" (silent: the message sound plays once, when the message arrives).
func _show_typing(who: String, seconds: float) -> void:
	_typing_text = tr("UI_TYPING") % who
	typing_label.text = _typing_text + " ▌"
	typing_label.visible = true
	_blink_t = 0.0
	_blink_on = true
	var left := seconds * GameState.text_speed * (FAST_FACTOR if _fast else 1.0)
	while left > 0.0:
		var step := minf(randf_range(0.07, 0.19), left)
		await get_tree().create_timer(step).timeout
		left -= step
	_typing_text = ""
	typing_label.text = ""
	_sync_typing_row()


func _add_message(m: Dictionary) -> void:
	var box: VBoxContainer = _live.box
	_clear_caret()
	if m.kind == "think":
		await _add_thought(m)
		return
	_thought_burst = false
	thought_box.note_message()
	match m.kind:
		"sys":
			_add_system_line(m.text)
			_mark_seen(m)
			return
	var is_ai: bool = m.kind == "ai"
	_advance_clock(_live, m.text, CLOCK_AI if is_ai else CLOCK_HUMAN)
	if is_ai:
		await _add_iris(box, m)
	else:
		_add_human(box, m)
	_mark_seen(m)


## A message / thought written with {ref=name} is on screen: seen("name")
## (the anchor of a @hint) holds from now on.
func _mark_seen(m: Dictionary) -> void:
	var ref = m.get("attrs", {}).get("ref", "")
	if ref is float:
		ref = str(int(ref)) if ref == floorf(ref) else str(ref)
	if String(ref) != "":
		GameState.mark_seen(String(ref))


# ---------------------------------------------------------------- message groups
# Consecutive messages from the same speaker form ONE group (Group:
# VBoxContainer in the session box): the name + time once on top, then the
# bubbles with tight spacing. A later bubble in the group shows its time beside
# it only when the minute changed (timestamps are clues). Anything else in the
# log (another speaker, a system line) starts a new group. Bubbles are as wide
# as their text (up to the column; _fit_bubble), not the full column.

const GROUP_SEP := 4


## The open group for this speaker at the end of `box`, or a new one.
## Returns {group, first: bool}.
func _group(box: VBoxContainer, m: Dictionary, is_ai: bool, stamp: String) -> Dictionary:
	var key := "%s:%s" % ["ai" if is_ai else "human", String(m.get("speaker", m.name))]
	var n := box.get_child_count()
	if n > 0:
		var last := box.get_child(n - 1)
		if last is VBoxContainer and String(last.get_meta("group", "")) == key and not last.is_queued_for_deletion():
			return {"group": last, "first": false}
	var g := VBoxContainer.new()
	g.name = "Group"
	g.set_meta("group", key)
	g.set_meta("stamp", stamp)
	g.add_theme_constant_override("separation", GROUP_SEP)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 8)
	if is_ai:
		head.alignment = BoxContainer.ALIGNMENT_END   # IRIS replies sit on the right
	var name_l := Label.new()
	name_l.theme_type_variation = UITheme.V_BUBBLE_NAME_AI if is_ai else UITheme.V_BUBBLE_NAME
	name_l.text = m.name
	head.add_child(name_l)
	if stamp != "":
		var tl := Label.new()
		tl.theme_type_variation = UITheme.V_STAMP
		tl.text = stamp
		head.add_child(tl)
	g.add_child(head)
	box.add_child(g)
	_appear(head, Vector2.ZERO, 0.2)
	return {"group": g, "first": true}


## A bubble row inside a group: [panel][time, if the minute changed].
func _bubble_row(group: VBoxContainer, first: bool, stamp: String, row_variation: StringName, panel: PanelContainer, right := false) -> MarginContainer:
	var row := MarginContainer.new()
	row.theme_type_variation = row_variation
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	panel.size_flags_horizontal = Control.SIZE_SHRINK_END if right else Control.SIZE_SHRINK_BEGIN
	if right:
		hb.alignment = BoxContainer.ALIGNMENT_END
	hb.add_child(panel)
	var side: Label = null
	if not first and stamp != "" and stamp != String(group.get_meta("stamp", "")):
		side = Label.new()
		side.name = "Stamp"
		side.theme_type_variation = UITheme.V_STAMP
		side.text = stamp
		side.size_flags_vertical = Control.SIZE_SHRINK_END
		hb.add_child(side)
		if right:
			hb.move_child(side, 0)   # time sits on the outer (left) side of a right-aligned block
		group.set_meta("stamp", stamp)
	row.add_child(hb)
	group.add_child(row)
	return row


## Width of plain text in a label's normal font (longest line), px.
static func _text_w(body: RichTextLabel, plain: String, extra := "") -> float:
	var f := body.get_theme_font("normal_font")
	var fs := body.get_theme_font_size("normal_font_size")
	var w := 0.0
	for ln in plain.split("\n"):
		w = maxf(w, f.get_string_size(ln + extra, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	return ceilf(w) + 4.0


## A bubble is as wide as its content (natural, px incl. the panel's padding),
## capped by the row (minus the side time). Re-fitted when the row resizes.
func _fit_bubble(row: MarginContainer, panel: PanelContainer, natural: float) -> void:
	panel.set_meta("natural_w", natural)
	_bubble_fits.append([row.get_instance_id(), panel.get_instance_id()])
	# instance ids, not the nodes: a freed row / panel never breaks the callback
	row.resized.connect(_refit_bubble.bind(row.get_instance_id(), panel.get_instance_id()))
	_refit_bubble(row.get_instance_id(), panel.get_instance_id())


func _refit_all_bubbles() -> void:
	_bubble_fits = _bubble_fits.filter(func(ids): return is_instance_id_valid(ids[0]) and is_instance_id_valid(ids[1]))
	for ids in _bubble_fits:
		_refit_bubble(ids[0], ids[1])


func _refit_bubble(row_id: int, panel_id: int) -> void:
	var row := instance_from_id(row_id) as MarginContainer
	var panel := instance_from_id(panel_id) as PanelContainer
	if row == null or panel == null or not is_instance_valid(row) or not is_instance_valid(panel):
		return
	var avail := minf(row.size.x, _log_width) - row.get_theme_constant("margin_left") - row.get_theme_constant("margin_right")
	var hb := panel.get_parent() as HBoxContainer
	if hb != null and hb.get_child_count() > 1:
		for c in hb.get_children():
			if c != panel:
				avail -= (c as Control).get_combined_minimum_size().x + hb.get_theme_constant("separation")
	panel.custom_minimum_size.x = clampf(float(panel.get_meta("natural_w", 0.0)), 0.0, maxf(avail, 48.0))


## Human: sans text in a rounded bubble as wide as the text; the group's name +
## time on top; slides in from the left.
func _add_human(box: VBoxContainer, m: Dictionary) -> void:
	var stamp := _stamp(_live)
	var gr := _group(box, m, false, stamp)
	var panel := PanelContainer.new()
	panel.theme_type_variation = UITheme.V_BUBBLE_HUMAN
	var body := _new_rich()
	body.set_meta("plain", m.text)
	body.set_meta("spans", m.spans)
	body.set_meta("source", {"kind": "msg", "who": m.name, "when": _live.clock})
	_render_text(body)
	_register_markable(body)
	panel.add_child(body)
	var row := _bubble_row(gr.group, gr.first, stamp, UITheme.V_ROW_HUMAN, panel)
	_tag_message(panel, m)
	var sb := panel.get_theme_stylebox("panel")
	_fit_bubble(row, panel, _text_w(body, m.text) + sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT))
	_appear(row, Vector2(-16, 0), 0.26)
	Sfx.notify()
	_scroll_to_bottom()


## IRIS: a flat console block — mono text after a `>` prompt, a cyan rule on
## the left, streamed in fast chunks with a caret and ONE short typing sound
## per reply (no per-character ticks). The caret keeps blinking
## after the last IRIS output until something else is said. As wide as its text.
func _add_iris(box: VBoxContainer, m: Dictionary) -> void:
	var stamp := _stamp(_live)
	var gr := _group(box, m, true, stamp)
	var panel := PanelContainer.new()
	panel.theme_type_variation = UITheme.V_BLOCK_AI
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 8)
	var prompt := Label.new()
	prompt.theme_type_variation = UITheme.V_IRIS_PREFIX
	prompt.text = ">"
	prompt.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var body := _new_rich()
	body.theme_type_variation = UITheme.V_TEXT_IRIS
	var plain: String = m.text
	body.set_meta("plain", plain)
	line.add_child(prompt)
	line.add_child(body)
	panel.add_child(line)
	var row := _bubble_row(gr.group, gr.first, stamp, UITheme.V_ROW_AI, panel, true)
	_tag_message(panel, m)
	var sb := panel.get_theme_stylebox("panel")
	var natural := _text_w(body, plain, "▌") + prompt.get_combined_minimum_size().x + 8.0 + sb.get_margin(SIDE_LEFT) + sb.get_margin(SIDE_RIGHT)
	_fit_bubble(row, panel, natural)
	_appear(row, Vector2(0, 8), 0.2)
	_scroll_to_bottom()
	var n := plain.length()
	var dur := Motion.t(clampf(n / IRIS_CPS, IRIS_STREAM_MIN, IRIS_STREAM_MAX) * GameState.text_speed)
	if dur > 0.0 and not _fast:
		body.text = _iris_text(plain, 0, true)
		Sfx.iris_reply()
		await _stream_text(body, plain, dur)
	body.text = _iris_text(plain, n, true)
	_caret_body = body
	_blink_t = 0.0
	_blink_on = true


## Reveal `plain` in `seconds` as irregular chunks, several characters per
## frame, like a streaming model response.
func _stream_text(body: RichTextLabel, plain: String, seconds: float) -> void:
	var n := plain.length()
	var rate := n / maxf(seconds, 0.01)   # chars per second
	var shown := 0.0
	var last := 0
	while int(shown) < n:
		var dt := get_process_delta_time()
		shown += rate * dt * randf_range(0.4, 1.7)
		var k := mini(int(shown), n)
		if k != last:
			last = k
			if is_instance_valid(body):
				body.text = _iris_text(plain, k, true)
		if _fast or Motion.instant():
			break
		await get_tree().process_frame
		if not is_instance_valid(body):
			return


## IRIS text with the not-yet-typed rest transparent (so the layout never jumps)
## and a caret after the typed part.
func _iris_text(plain: String, n: int, caret: bool) -> String:
	var out := _esc(plain.substr(0, n))
	out += "[color=#%s]▌[/color]" % (UITheme.ACCENT.to_html(false) if caret else "00000000")
	if n < plain.length():
		out += "[color=#00000000]%s[/color]" % _esc(plain.substr(n))
	return out


func _clear_caret() -> void:
	if _caret_body != null and is_instance_valid(_caret_body):
		var plain: String = _caret_body.get_meta("plain", "")
		_caret_body.text = _esc(plain)
	_caret_body = null


## Every message bubble is a capture surface; one written with {ref=name} is
## also the anchor `msg:name` for @hotspot.
func _tag_message(panel: Control, m: Dictionary) -> void:
	var ref = m.get("attrs", {}).get("ref", "")
	if ref is float:
		ref = str(int(ref)) if ref == floorf(ref) else str(ref)
	if String(ref) != "":
		CaptureRules.tag(panel, "msg:%s" % ref, String(m.name))
	else:
		CaptureRules.tag_surface(panel)


## Internal monologue: not written into the chat log — it goes to the IRIS
## zone (bottom), one line at a time. The script waits until the line has
## revealed AND the player advanced (click on the zone / Space / Enter; fast
## mode advances by itself) — AVG style.
func _add_thought(m: Dictionary) -> void:
	var session := ""
	if not _live.is_empty():
		session = "%s　%s" % [_live.name, _live.clock]
	var src := {"kind": "think", "who": tr("UI_THOUGHT_SOURCE"), "when": _live.get("clock", "")}
	thought_box.add_thought(m.text, m.get("spans", []), not _thought_burst, src, session, _stamp(_live))
	_thought_burst = true
	_mark_seen(m)
	await thought_box.wait_advance()


func _build_thought_box() -> void:
	thought_box = ThoughtBox.new()
	thought_box.name = "ThoughtBox"
	thought_box.make_label = _make_thought_label
	thought_box.drop_label = _drop_markable
	root_area.add_child(thought_box)
	# last in Root: above the three columns (their panels end where the zone
	# begins; the zone's border and the portrait's frame are drawn over them)
	thought_box.mood = GameState.iris_mood
	thought_box.quiet = GameState.iris_quiet
	thought_box.return_live_requested.connect(func(): _view_session(_live))
	thought_box.history_toggled.connect(func(open):
		if open:
			if board.is_open():
				board.close()
			if _drawer_open:
				_set_drawer(false))
	_thought_spacer = Control.new()
	_thought_spacer.name = "ThoughtSpacer"
	_thought_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(%SpeedHint as Control).get_parent().add_child(_thought_spacer)   # last: under the speed hint
	# typing line + choices hug the zone when the bottom row is taller than they are
	(bottom_margin.get_child(0) as BoxContainer).alignment = BoxContainer.ALIGNMENT_END
	# the choice tray: drawn by the bottom row's box under the choices, lit while they show
	var row_box := choice_box.get_parent() as Control
	row_box.draw.connect(_draw_tray)
	choice_box.item_rect_changed.connect(row_box.queue_redraw)
	# the typing line and the choices never show together: the empty typing
	# line gives its height to the chat log while choices are up
	choice_box.child_order_changed.connect(_sync_typing_row.call_deferred)


func _sync_typing_row() -> void:
	if not is_instance_valid(choice_box):
		return
	var has_choices := choice_box.get_children().any(func(c): return not c.is_queued_for_deletion())
	typing_label.visible = not has_choices or typing_label.text != ""
	_sync_tray()
	_layout_support.call_deferred()   # narrow: the panel ends above the choices


## The tray behind the choices is lit only while choices are on screen
## (drawn by the bottom row's box, under the choice buttons; fades in).
func _sync_tray() -> void:
	if not is_instance_valid(choice_box):
		return
	var on := choice_box.visible and choice_box.get_children().any(func(c): return c is Button and not c.is_queued_for_deletion())
	if on == _tray_on:
		return
	_tray_on = on
	if _tray_tween != null:
		_tray_tween.kill()
	var d := Motion.t(0.25)
	if on and d > 0.0:
		_tray_tween = create_tween()
		_tray_tween.tween_method(func(v): _tray_a = v; choice_box.get_parent().queue_redraw(), 0.0, 1.0, d)
	else:
		_tray_a = 1.0 if on else 0.0
	choice_box.get_parent().queue_redraw()


func choice_tray_lit() -> bool:
	return _tray_on


func _draw_tray() -> void:
	if not _tray_on or _tray_a <= 0.0:
		return
	var host := choice_box.get_parent() as Control
	var sb: StyleBox = get_theme_stylebox("panel", UITheme.V_CHOICE_TRAY)
	var r := Rect2(choice_box.position, choice_box.size)
	if _tray_a < 1.0 and sb is StyleBoxFlat:
		var f: StyleBoxFlat = sb.duplicate()
		f.bg_color.a *= _tray_a
		f.border_color.a *= _tray_a
		sb = f
	host.draw_style_box(sb, r)


## A markable label for a thought (bubble or history).
func _make_thought_label(rich: Dictionary, source: Dictionary) -> RichTextLabel:
	var l := _new_rich()
	l.theme_type_variation = UITheme.V_TEXT_THINK
	l.set_meta("plain", rich.text)
	l.set_meta("spans", rich.get("spans", []))
	l.set_meta("source", source)
	_render_text(l)
	_register_markable(l)
	return l


func _drop_markable(l: RichTextLabel) -> void:
	_markable.erase(l)
	if _last_selected == l:
		_last_selected = null


func _add_system_line(text: String) -> void:
	var l := Label.new()
	l.theme_type_variation = UITheme.V_SYS
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_live.box.add_child(l)
	_appear(l, Vector2.ZERO, 0.3)
	_scroll_to_bottom()


func _scroll_to_bottom() -> void:
	await get_tree().process_frame
	scroll.scroll_vertical = int(scroll.get_v_scroll_bar().max_value)


# ---------------------------------------------------------------- motion helpers

## Fade in (+ optional slide from `from_offset`). No-op when motion is reduced;
## much shorter in fast mode (see Motion).
func _appear(c: Control, from_offset: Vector2, dur: float) -> void:
	var d := Motion.t(dur)
	if d <= 0.0:
		return
	c.modulate.a = 0.0
	create_tween().tween_property(c, "modulate:a", 1.0, d)
	if from_offset != Vector2.ZERO:
		_slide(c, from_offset, d)


## Moves a container child from (final position + offset) to its final
## position. Waits one frame so the container has placed it.
func _slide(c: Control, from_offset: Vector2, d: float) -> void:
	await get_tree().process_frame
	if not is_instance_valid(c):
		return
	var fin := c.position
	c.position = fin + from_offset
	var tw := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(c, "position", fin, d)
	tw.finished.connect(_resort.bind(c.get_instance_id()))


func _resort(id: int) -> void:
	var c := instance_from_id(id)
	if c is Control and c.get_parent() is Container:
		(c.get_parent() as Container).queue_sort()


func _fade_in(c: CanvasItem, dur := 0.18) -> void:
	var d := Motion.t(dur)
	if d <= 0.0:
		c.modulate.a = 1.0
		return
	c.modulate.a = 0.0
	create_tween().tween_property(c, "modulate:a", 1.0, d)


# ================================================================ choices

## Choices = draft decisions (ChoiceButton): outlined buttons with the cost in
## a fixed right column, on a tray that lights up while they are shown. An
## option unlocked by a hypothesis says so the first time it appears.
func _on_choices(options: Array) -> void:
	_clear(choice_box)
	_choice_view = options
	var head := Label.new()
	head.theme_type_variation = UITheme.V_CHOICE_HEAD
	head.text = tr("UI_CANDIDATES")
	choice_box.add_child(head)
	var any_affordable := false
	for i in options.size():
		var o: Dictionary = options[i]
		# ◆ investigation paper = unlocked by deduction (clue / hypothesis / file)
		# ■ permission gold = unlocked by permission, with its name at the end
		# Conditions on hidden stats (trust etc.) are not marked.
		var prefix := ""
		var suffix := ""
		var color = null
		if o.deduction:
			prefix = "◆ "
			color = UITheme.INVESTIGATION
		elif o.perms.size() > 0:
			prefix = "■ "
			color = UITheme.PERM
		if o.perms.size() > 0:
			suffix = "（%s）" % "、".join(o.perms.map(_perm_name))
		var b := ChoiceButton.new()
		choice_box.add_child(b)
		b.setup("%s%s%s" % [prefix, o.text, suffix], int(o.cost), bool(o.affordable), color, _unlock_tag(o))
		any_affordable = any_affordable or o.affordable
		b.set_meta("choice", i)
		b.pressed.connect(_on_choice_pressed.bind(i))
		_appear(b, Vector2(0, 6), 0.16 + 0.05 * i)
	if not any_affordable:
		var b := ChoiceButton.new()
		choice_box.add_child(b)
		b.setup(tr("UI_NO_TOKENS"), 0, true)
		b.pressed.connect(func(): runner.game_over("Token 用盡。使用者關閉了應用程式。"))
	_sync_tray()
	_scroll_to_bottom()
	_clear_popups_over_choices()


## Popups shown before these choices appeared must not cover them.
func _clear_popups_over_choices() -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	if is_instance_valid(choice_box) and _choices_shown():
		popups.clear_in(choice_box.get_global_rect().grow(2.0))


## 「由推論解鎖：<名稱>」 the FIRST time an option gated by a formed hypothesis
## (`[if has("h…")]`) is shown; "" otherwise (and on later appearances).
func _unlock_tag(o: Dictionary) -> String:
	var key := String(o.get("key", ""))
	if key == "" or _unlock_seen.has(key):
		return ""
	var names: Array = []
	for id in o.get("has", []):
		if GameState.hypotheses.has(id):
			names.append(String(GameState.hypothesis_def(id).name))
	if names.is_empty():
		return ""
	_unlock_seen[key] = true
	return tr("UI_CHOICE_UNLOCKED") % "、".join(names)


func _on_choice_pressed(i: int) -> void:
	var cost := int(_choice_view[i].cost) if i < _choice_view.size() else 0
	var btn: Control = null
	for c in choice_box.get_children():
		if c is Button and c.has_meta("choice"):
			if int(c.get_meta("choice")) == i:
				btn = c
	if cost > 0:
		_toast("-%d Token" % cost, UITheme.TEXT, btn)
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
	l.set_meta("source", {"kind": "file", "who": _file_title})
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
		_toast(tr("TOAST_NO_SELECTION"), UITheme.TEXT, mark_button)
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
		_toast(tr("TOAST_MARK_MISS") % GameState.MARK_MISS_COST, UITheme.WARN, lbl)
		Sfx.error()
		return
	var src: Dictionary = lbl.get_meta("source", {}).duplicate()
	if src.get("when", "") == "":
		src["when"] = _live.get("clock", "")  # files: the moment you marked it
	if not GameState.add_clue(best.id, src):
		_toast(tr("TOAST_MARK_DUP"), UITheme.TEXT, lbl)
		return
	Sfx.clue()
	_toast(tr("TOAST_CLUE") % GameState.clue_def(best.id).name, UITheme.INVESTIGATION, lbl)
	for l in _markable:
		if is_instance_valid(l):
			_render_text(l)


## Clues given by the script (do give_clue) get the live session as their source.
func _on_clue_found(id: String) -> void:
	if not GameState.clue_sources.has(id):
		GameState.clue_sources[id] = {"kind": "script", "who": _live.get("name", "IRIS"), "when": _live.get("clock", "")}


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
	if lbl.text != out:
		lbl.text = out


static func _esc(s: String) -> String:
	return s.replace("[", "[lb]")


# ================================================================ capture (擷取)
# Non-text clues: authored @hotspot targets anchored to UI elements (Hotspots).
#   right-click an element      -> capture_at(): free on a hit, MISS_COST on a
#                                  capturable element without an active hotspot
#   C + drag a rectangle         -> capture_rect(): area cost, success iff the
#                                  rect fully contains a hotspot's element
# Numbers: CaptureRules. The card is an image card with a screenshot of the
# captured region unless the clue defines its own image / file snippet.

func _build_capture() -> void:
	hotspots = Hotspots.new(self)
	CaptureRules.tag(_header_avatar, "header.avatar")
	CaptureRules.tag(header_status, "header.status")
	CaptureRules.tag(header_name, "header.name")
	CaptureRules.tag(header_clock, "header.clock")
	CaptureRules.tag(file_holder, "file.root")
	capture = CaptureLayer.new()
	capture.name = "Capture"
	add_child(capture)   # last child: above everything (overlays, toast)
	capture.rect_chosen.connect(func(r): capture_rect(r))
	_capture_button = %CaptureButton
	_capture_button.pressed.connect(toggle_capture_mode)


func toggle_capture_mode() -> void:
	if capture.active:
		capture.cancel()
		return
	if overlay.visible:
		return
	board.close()
	thought_box.close_history()
	if _drawer_open:
		_set_drawer(false)
	if support_covers_chat():
		support.close()   # narrow: the panel hides part of the chat
	capture.begin()


## Is there selected text under p? (then a right-click marks text, as before)
func _selection_at(p: Vector2) -> bool:
	for l in _markable:
		if is_instance_valid(l) and l.get_selected_text() != "" and Hotspots.visible_rect(l).has_point(p):
			return true
	return false


## Right-click capture at p. Returns true if the click was a capture attempt
## (a hit, or a miss on a capturable element); false = nothing there.
func capture_at(p: Vector2) -> bool:
	if hotspots.scope() == "none":
		return false
	var hits := hotspots.at_point(p)
	if hits.is_empty():
		if not hotspots.surface_at(p):
			return false
		GameState.spend(CaptureRules.MISS_COST)
		_toast_at(tr("TOAST_CAPTURE_POINT_MISS") % CaptureRules.MISS_COST, UITheme.WARN, Rect2(p - FeedbackPopups.POINTER_BOX * 0.5, FeedbackPopups.POINTER_BOX))
		Sfx.error()
		capture.flash(Rect2(p - Vector2(14, 14), Vector2(28, 28)), false)
		return true
	var vp := Rect2(Vector2.ZERO, get_viewport_rect().size)
	_award([hits[0]], hits[0].rect.grow(CaptureRules.SHOT_PAD).intersection(vp), 0)
	return true


## Box capture of rect r (capture mode). Returns {result: ok|dup|miss|oversize|none, cost, ids}.
func capture_rect(r: Rect2) -> Dictionary:
	var vp := get_viewport_rect().size
	r = r.abs()
	if CaptureRules.is_oversize(r, vp):
		_toast_at(tr("TOAST_CAPTURE_OVERSIZE") % int(round(CaptureRules.MAX_AREA * 100.0)), UITheme.WARN, _popup_box(r))
		Sfx.error()
		return {"result": "oversize", "cost": 0, "ids": []}
	if hotspots.scope() == "none":
		return {"result": "none", "cost": 0, "ids": []}
	var cost := CaptureRules.cost(r, vp)
	GameState.spend(cost)
	var hits := hotspots.enclosed_by(r)
	if hits.is_empty():
		GameState.spend(CaptureRules.MISS_COST)
		_toast_at(tr("TOAST_CAPTURE_MISS") % (cost + CaptureRules.MISS_COST), UITheme.WARN, _popup_box(r))
		Sfx.error()
		capture.flash(r, false)
		return {"result": "miss", "cost": cost + CaptureRules.MISS_COST, "ids": []}
	var ids: Array = []
	for h in hits:
		var id := String(h.hotspot.clue)
		if not ids.has(id) and not GameState.clues.has(id):
			ids.append(id)
	_award(hits, r, cost)
	return {"result": "ok" if ids.size() > 0 else "dup", "cost": cost, "ids": ids}


## Gives the clues of `hits` (one card per clue): screenshot of `shot` (taken
## before the flash), shutter flash + sound, toast. cost: tokens already paid.
func _award(hits: Array, shot: Rect2, cost: int) -> void:
	var todo: Array = []
	for h in hits:
		var id := String(h.hotspot.clue)
		if GameState.clues.has(id) or todo.any(func(t): return t.id == id):
			continue
		todo.append({"id": id, "who": String(h.who)})
	if todo.is_empty():
		_toast_at(tr("TOAST_CAPTURE_DUP"), UITheme.TEXT, _popup_box(shot))
		return
	var when: String = _live.get("clock", "")
	# claim the clues now (a second click during the screenshot frame is a dup)
	var names: Array = []
	for t in todo:
		var def: Dictionary = GameState.clue_def(t.id)
		names.append(String(def.name))
		var src := {"kind": "capture", "who": t.who if t.who != "" else String(_viewed.get("name", "")), "when": when}
		if _wants_screenshot(def):
			src["card"] = {"kind": "image", "image": null}
		GameState.add_clue(t.id, src)
	var tex: Texture2D = await _grab(shot)
	for t in todo:
		var src: Dictionary = GameState.clue_sources.get(t.id, {})
		if src.has("card"):
			src.card.image = tex
			board.replace_card(t.id)
	capture.flash(shot, true)
	Sfx.capture()
	Sfx.clue()
	var msg := tr("TOAST_CAPTURE_OK") % "、".join(names)
	if cost > 0:
		msg += "（-%d Token）" % cost
	_toast_at(msg, UITheme.SUCCESS, _popup_box(shot))
	for l in _markable:
		if is_instance_valid(l):
			_render_text(l)


## Anchor for capture feedback: the box itself, or (a box too big to have
## room around it) its top edge.
func _popup_box(r: Rect2) -> Rect2:
	if r.size.y > size.y * 0.6:
		return Rect2(r.position.x, r.position.y, r.size.x, 2.0)
	return r


## A captured clue becomes an image card with the screenshot, unless the clue
## defines its own picture (`image=`) or another card kind (`kind=file`).
static func _wants_screenshot(def: Dictionary) -> bool:
	if def.has("image"):
		return false
	return String(def.get("kind", "text")) in ["text", "image"]


## Screenshot of rect r (canvas coordinates), without the capture overlay.
## null when there is no real renderer (headless tests).
func _grab(r: Rect2) -> Texture2D:
	if DisplayServer.get_name() == "headless" or not r.has_area():
		return null
	capture.shot_mode = true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	capture.shot_mode = false
	if img == null or img.is_empty():
		return null
	var k := Vector2(img.get_size()) / get_viewport_rect().size
	var px := Rect2i(Rect2(r.position * k, r.size * k)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	if px.size.x < 2 or px.size.y < 2:
		return null
	var sub := img.get_region(px)
	sub.convert(Image.FORMAT_RGB8)
	if sub.get_width() > CaptureRules.SHOT_MAX_W:
		sub.resize(CaptureRules.SHOT_MAX_W, maxi(1, int(sub.get_height() * float(CaptureRules.SHOT_MAX_W) / sub.get_width())), Image.INTERPOLATE_BILINEAR)
	return ImageTexture.create_from_image(sub)


# ================================================================ inspector

func _refresh_inspector() -> void:
	if not is_node_ready():
		return
	token_title.text = tr("UI_TOKENS")
	token_value.text = str(GameState.tokens())
	token_max.text = "/ %d" % _token_max
	token_bar.max_value = _token_max
	token_bar.value = GameState.tokens()
	drawer_toggle.text = "%s · %s %d" % [tr("UI_INSPECTOR"), tr("UI_TOKENS"), GameState.tokens()]
	drawer_close.text = tr("UI_CLOSE")
	# (an ended session keeps its permission snapshot; begin_session() fires `changed` first)
	if not _live.is_empty() and not _live.get("ended", false) and GameState.session_perms != _live.perms:
		_live.perms = GameState.session_perms.duplicate()
		_refresh_header()

	clues_title.text = tr("UI_CLUES")
	hyp_title.text = tr("UI_HYPOTHESES")
	files_title.text = tr("UI_FILES")
	_set_count(clues_count, GameState.clues.size())
	_set_count(hyp_count, GameState.hypotheses.size())
	# tool row: short label on the tile, the full description as tooltip
	mark_button.text = tr("UI_TOOL_MARK")
	mark_button.tooltip_text = tr("UI_MARK")
	_capture_button.text = tr("UI_TOOL_CAPTURE")
	_capture_button.tooltip_text = tr("UI_CAPTURE_BTN")
	board_button.text = tr("UI_TOOL_BOARD")
	board_button.tooltip_text = tr("UI_BOARD")
	board_toggle.text = tr("UI_BOARD_TITLE")
	_refresh_hint()   # the 「支援 · 20」 tile + narrow header button
	_clear_now(clue_list)
	for id in GameState.clues.keys():
		var d := GameState.clue_def(id)
		var src: Dictionary = GameState.clue_sources.get(id, {})
		var tip := String(d.desc)
		if String(src.get("who", "")) != "":
			tip += ("\n" if tip != "" else "") + "— %s　%s" % [src.who, src.get("when", "")]
		clue_list.add_child(InspectorRows.clue(d.name, tip.strip_edges()))
	if GameState.clues.is_empty():
		clue_list.add_child(InspectorRows.empty())
	_clear_now(hyp_list)
	for id in GameState.hypotheses.keys():
		var d := GameState.hypothesis_def(id)
		hyp_list.add_child(InspectorRows.hypothesis(d.name, d.desc))
	if GameState.hypotheses.is_empty():
		hyp_list.add_child(InspectorRows.empty())
	if board != null:
		board.refresh()
	_refresh_hint()
	_update_questions()
	_refresh_question_line()

	_clear(file_list)
	var files := GameState.accessible_files()
	_set_count(files_count, files.size())
	for f in files:
		var perm := String(f.get("perm", ""))
		if not _file_types.has(f.id):
			_file_types[f.id] = FileDoc.peek_type(GameState.story_path("files/" + String(f.path)))
		var row: Dictionary = f.duplicate()
		row.type = _file_types[f.id]
		var b := InspectorRows.file(row, GameState.opened_files.has(f.id), GameState.FILE_OPEN_COST, _perm_name(perm) if perm != "" else "")
		b.set_meta("file_id", String(f.id))
		b.pressed.connect(func(): _open_file(f.id, false))
		file_list.add_child(b)
	if files.is_empty():
		file_list.add_child(InspectorRows.empty())


# ---------------------------------------------------------------- current questions (@question)

## Opens / answers questions whose conditions hold now (Questions.update).
func _update_questions() -> void:
	if _updating_questions or _data.is_empty():
		return
	var qs: Array = _data.get("defs", {}).get("questions", [])
	if qs.is_empty():
		return
	_updating_questions = true
	Questions.update(qs, func(c: String) -> bool: return runner.eval_condition(c), GameState, String(_live.get("clock", "")))
	_updating_questions = false


func _on_question_changed(id: String, state: String) -> void:
	if board != null:
		board.refresh_questions()
	_refresh_question_line()
	var q: Dictionary = GameState.questions.get(id, {})
	if q.is_empty():
		return
	var key := "TOAST_QUESTION_OPEN" if state == "open" else "TOAST_QUESTION_SOLVED"
	_toast_at(tr(key) % String(q.text), UITheme.INVESTIGATION, _question_anchor())


## Where question feedback appears: the inspector line, else under the header.
func _question_anchor() -> Rect2:
	if _question_box != null and _question_box.is_visible_in_tree():
		var r := Hotspots.visible_rect(_question_box)
		if r.has_area():
			return r
	return _related_rect(null)


## Inspector: 「目前的疑問」 + the newest open question (compact).
func _build_question_line() -> void:
	_question_box = VBoxContainer.new()
	_question_box.name = "QuestionLine"
	_question_box.add_theme_constant_override("separation", 2)
	_question_box.visible = false
	var cap := Label.new()
	cap.theme_type_variation = UITheme.V_QUESTION_TAG
	cap.text = tr("UI_QUESTION_HEAD")
	_question_box.add_child(cap)
	_question_label = Label.new()
	_question_label.name = "Question"
	_question_label.theme_type_variation = UITheme.V_HYP_ITEM
	_question_label.add_theme_font_override("font", UITheme.narrative(700, 1))
	_question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_question_box.add_child(_question_label)
	var tools: Control = %Tools
	tools.get_parent().add_child(_question_box)
	tools.get_parent().move_child(_question_box, tools.get_index() + 1)


func _refresh_question_line() -> void:
	if _question_box == null:
		return
	var open_q: Array = GameState.questions_in("open")
	_question_box.visible = not open_q.is_empty()
	if not open_q.is_empty():
		_question_label.text = String(open_q.back().text)
		_question_label.tooltip_text = "\n".join(open_q.map(func(q): return String(q.text)))


## Count badge next to an inspector header (dim when 0).
func _set_count(l: Label, n: int) -> void:
	l.text = str(n)
	l.get_parent().modulate.a = 1.0
	l.add_theme_color_override("font_color", UITheme.INVESTIGATION if n > 0 else UITheme.TEXT_DIM)


func _perm_name(p: String) -> String:
	var key := "PERM_" + p.to_upper()
	var name := tr(key)
	return p if name == key else name


## Runs one inference attempt (rules, costs and partial hints live in
## GameState.try_hypothesis) and gives feedback: toast, sound, board animation.
func _run_infer(ids: Array) -> Dictionary:
	if ids.size() < 2:
		_toast(tr("TOAST_NEED_TWO"))
		return {"result": "need_two", "id": ""}
	var r := GameState.try_hypothesis(ids)
	match r.result:
		"ok":
			_toast(tr("TOAST_HYP_OK") % GameState.hypothesis_def(r.id).name, UITheme.SUCCESS)
			Sfx.success()
		"known":
			_toast(tr("TOAST_HYP_KNOWN"))
		"partial":
			_toast(tr("TOAST_HYP_PARTIAL"))
			Sfx.click()
		_:
			_toast(tr("TOAST_HYP_FAIL") % GameState.INFER_FAIL_COST, UITheme.WARN)
			Sfx.error()
	_refresh_inspector()
	board.show_result(r)
	return r


# ================================================================ files

## The inspector row of a file (keyboard-triggered feedback anchors to it).
func _file_row(id: String):
	for b in file_list.get_children():
		if b is Button and String(b.get_meta("file_id", "")) == id:
			return b
	return null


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
	if board.is_open():
		board.close()
	if not from_script and GameState.mark_file_opened(id):
		_toast(tr("TOAST_FILE_COST") % GameState.FILE_OPEN_COST, UITheme.TEXT, _file_row(id))
	_file_from_script = from_script
	show_file(f.title, fa.get_as_text(), id)
	_refresh_inspector()


## Shows raw file text (with optional front matter) in the viewer.
## file_id: for capture anchors `file:<id>…` / `calendar:<id>:…` ("" = any).
func show_file(title: String, raw: String, file_id := "") -> void:
	_file_id = file_id
	var doc := FileDoc.parse(raw, _parser)
	for e in doc.errors:
		push_warning("%s：%s" % [title, e])
	file_title.text = title
	_file_title = title
	thought_box.close_history()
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
	_fade_in(file_scrim)
	_fade_in(file_viewer)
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
	file_title.add_theme_color_override("font_color", UITheme.BRAND)
	chat_panel.theme_type_variation = UITheme.V_SURFACE
	sidebar.theme_type_variation = UITheme.V_SESSION_RAIL
	inspector.theme_type_variation = UITheme.V_INSPECTOR_RAIL
	$Bg.color = UITheme.BG
	%SpeedHint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	%SpeedHint.text = tr(%SpeedHint.text) + "\nF9  介面主題"
	for section: Control in [%CluesTitle.get_parent(), %HypTitle.get_parent(), %FilesTitle.get_parent()]:
		_style_section_band(section)


## Inset equipment labels: no box around individual clues or other data.
func _style_section_band(section: Control) -> void:
	section.draw.connect(func():
		var r := Rect2(Vector2(-4, -2), section.size + Vector2(8, 4))
		var band := UITheme.box(UITheme.SECTION_BAND, UITheme.finish("radius"), UITheme.CLEAR, 0)
		section.draw_style_box(band, r)
		section.draw_line(Vector2(r.position.x, r.end.y), r.end, UITheme.FRAME, 1.0)
		section.draw_line(r.position + Vector2(1, 4), Vector2(r.position.x + 1, r.end.y - 4), UITheme.INVESTIGATION, 2.0))
	section.resized.connect(section.queue_redraw)


func _show_overlay(title: String, text: String, is_failure: bool) -> void:
	overlay_title.text = title
	overlay_title.theme_type_variation = UITheme.V_NARRATIVE_XL   # chapter title: heavy, widely spaced
	overlay_title.add_theme_color_override("font_color", UITheme.DANGER if is_failure else UITheme.BRAND)
	overlay_text.text = text
	if board != null:
		board.close()
	if thought_box != null:
		thought_box.close_history()
	if support != null:
		support.close()
	overlay.visible = true
	_refresh_hint()
	_fade_in(overlay, 0.4)
	if is_failure:
		Sfx.error()
	else:
		Sfx.success()


## Feedback popup (FeedbackPopups) next to what triggered it:
##   the latest input was a mouse click  -> at the pointer (above / below the
##                                          clicked button, never on it)
##   else (keyboard)                     -> next to `related` (Control / Rect2 /
##                                          Vector2), else under the chat header
## Never covers the visible choices (IRIS candidate outputs).
func _toast(text: String, color := UITheme.TEXT, related = null) -> Control:
	var anchor := Rect2()
	var avoid: Array = []
	if _ptr_ms >= _key_ms and Time.get_ticks_msec() - _ptr_ms < POINTER_FRESH_MS:
		var btn := _button_at(_ptr_pos)
		if btn != null:
			var br := btn.get_global_rect()
			anchor = Rect2(_ptr_pos.x - 1.0, br.position.y, 2.0, br.size.y)
			avoid.append(br)
		else:
			anchor = Rect2(_ptr_pos - FeedbackPopups.POINTER_BOX * 0.5, FeedbackPopups.POINTER_BOX)
	else:
		anchor = _related_rect(related)
	return _toast_at(text, color, anchor, avoid)


## Feedback popup next to an explicit canvas rect (capture: the captured box).
func _toast_at(text: String, color: Color, anchor: Rect2, avoid: Array = []) -> Control:
	if _choices_shown():
		avoid.append(choice_box.get_global_rect())
	return popups.pop(text, color, anchor, avoid)


## A mouse click older than this is not "what triggered" the feedback.
const POINTER_FRESH_MS := 800


func _related_rect(related) -> Rect2:
	if related is Rect2:
		return related
	if related is Vector2:
		return Rect2(related - FeedbackPopups.POINTER_BOX * 0.5, FeedbackPopups.POINTER_BOX)
	if related is Control and is_instance_valid(related) and related.is_visible_in_tree():
		var r := Hotspots.visible_rect(related)
		return r if r.has_area() else related.get_global_rect()
	# default: just under the chat header (or the board's top when it is open)
	if board != null and board.is_open():
		return Rect2(size.x * 0.5 - 1.0, 8.0, 2.0, 40.0)
	var h: Control = %Header
	var hr := h.get_global_rect()
	return Rect2(hr.get_center().x - 1.0, hr.position.y, 2.0, hr.size.y)


## The smallest visible button under p (canvas coords), or null.
func _button_at(p: Vector2) -> BaseButton:
	var best: BaseButton = null
	var best_a := INF
	for b in find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.is_queued_for_deletion():
			continue
		var r: Rect2 = b.get_global_rect()
		if r.has_point(p) and r.get_area() < best_a:
			best = b
			best_a = r.get_area()
	return best


func _choices_shown() -> bool:
	return choice_box.is_visible_in_tree() and choice_box.get_children().any(func(c): return c is Button and not c.is_queued_for_deletion())


static func _clear(node: Node) -> void:
	for c in node.get_children():
		c.queue_free()


## Removes children immediately (queue_free leaves them in the tree this frame).
static func _clear_now(node: Node) -> void:
	for c in node.get_children():
		node.remove_child(c)
		c.queue_free()
