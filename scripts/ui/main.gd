extends Control
## Main screen: sessions sidebar | chat | inspector (tokens, permissions,
## clues, hypotheses, files). Drives ChatRunner and renders what it requests.

const FIRST_CHAPTER := "prologue"
const FAST_FACTOR := 0.15

@onready var runner: ChatRunner = %Runner
@onready var scroll: ScrollContainer = %Scroll
@onready var log_root: VBoxContainer = %LogRoot
@onready var typing_label: Label = %TypingLabel
@onready var choice_box: VBoxContainer = %ChoiceBox
@onready var back_live_button: Button = %BackLiveButton
@onready var session_list: VBoxContainer = %SessionList
@onready var header_name: Label = %HeaderName
@onready var header_meta: Label = %HeaderMeta
@onready var token_title: Label = %TokenTitle
@onready var token_bar: ProgressBar = %TokenBar
@onready var perm_title: Label = %PermTitle
@onready var perm_label: Label = %PermLabel
@onready var clues_title: Label = %CluesTitle
@onready var mark_button: Button = %MarkButton
@onready var clue_list: VBoxContainer = %ClueList
@onready var infer_button: Button = %InferButton
@onready var hyp_title: Label = %HypTitle
@onready var hyp_list: VBoxContainer = %HypList
@onready var files_title: Label = %FilesTitle
@onready var file_list: VBoxContainer = %FileList
@onready var file_viewer: PanelContainer = %FileViewer
@onready var file_title: Label = %FileTitle
@onready var file_text: RichTextLabel = %FileText
@onready var toast: Label = %Toast
@onready var overlay: PanelContainer = %Overlay
@onready var overlay_title: Label = %OverlayTitle
@onready var overlay_text: Label = %OverlayText

var _parser := ChatScriptParser.new()
var _data := {}
var _fast := false
var _token_max := 1
var _sessions: Array = []          # {box, button, name, meta}
var _live := {}                    # current session entry
var _markable: Array = []          # RichTextLabels the player can mark
var _last_selected: RichTextLabel
var _selected_ids := {}            # clue/hypothesis ids toggled in the inspector
var _file_from_script := false
var _toast_tween: Tween


func _ready() -> void:
	theme = UITheme.build()
	_style_static()
	runner.message_requested.connect(_on_message)
	runner.choices_requested.connect(_on_choices)
	runner.session_started.connect(_on_session_started)
	runner.session_ended.connect(_on_session_ended)
	runner.wait_requested.connect(_on_wait)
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
	file_text.drag_and_drop_selection_enabled = false
	_register_markable(file_text)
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


# ================================================================ input

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_E:
				_mark_selection()
			KEY_F:
				_fast = not _fast
				_toast("快轉：%s" % ("開" if _fast else "關"))
			KEY_ESCAPE:
				if file_viewer.visible:
					_close_file()


func _delay(seconds: float) -> void:
	if seconds <= 0.0:
		return
	var t := seconds * GameState.text_speed * (FAST_FACTOR if _fast else 1.0)
	await get_tree().create_timer(t).timeout


# ================================================================ sessions

func _on_session_started(ch: Dictionary, time_text: String) -> void:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	log_root.add_child(box)
	var btn := Button.new()
	btn.text = "%s\n%s" % [ch.name, time_text]
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	session_list.add_child(btn)
	var entry := {"box": box, "button": btn, "name": ch.name, "meta": "%s　·　%s" % [ch.role, time_text]}
	btn.pressed.connect(func(): _view_session(entry))
	_sessions.append(entry)
	_live = entry
	_view_session(entry)
	_refresh_inspector()
	await _delay(0.6)
	runner.advance()


func _on_session_ended() -> void:
	typing_label.text = ""
	_add_system_line("—　工作階段結束　—")
	await _delay(1.2)
	runner.advance()


func _view_session(entry: Dictionary) -> void:
	if entry.is_empty():
		return
	for s in _sessions:
		s.box.visible = s == entry
		s.button.modulate = Color.WHITE if s == entry else Color(1, 1, 1, 0.55)
	header_name.text = entry.name
	header_meta.text = entry.meta
	var live: bool = entry == _live
	back_live_button.visible = not live
	choice_box.visible = live
	_scroll_to_bottom()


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
			l.text = "›  " + m.text
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.add_theme_color_override("font_color", Color(UITheme.ACCENT, 0.75))
			l.add_theme_font_size_override("font_size", 13)
			box.add_child(l)
			_scroll_to_bottom()
			return

	var is_ai: bool = m.kind == "ai"
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 90 if is_ai else 0)
	margin.add_theme_constant_override("margin_right", 0 if is_ai else 90)
	var panel := PanelContainer.new()
	var bg := UITheme.AI_BUBBLE if is_ai else UITheme.HUMAN_BUBBLE
	panel.add_theme_stylebox_override("panel", UITheme.box(bg, 8, Color(UITheme.ACCENT, 0.25) if is_ai else Color(0, 0, 0, 0), 12))
	var v := VBoxContainer.new()
	var name_l := Label.new()
	name_l.text = m.name
	name_l.add_theme_font_size_override("font_size", 12)
	name_l.add_theme_color_override("font_color", UITheme.ACCENT if is_ai else UITheme.TEXT_DIM)
	var body := RichTextLabel.new()
	body.bbcode_enabled = true
	body.fit_content = true
	body.scroll_active = false
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.selection_enabled = true
	body.deselect_on_focus_loss_enabled = false
	body.drag_and_drop_selection_enabled = false
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.set_meta("plain", m.text)
	body.set_meta("spans", m.spans if not is_ai else [])
	_render_text(body)
	if not is_ai:
		_register_markable(body)
	v.add_child(name_l)
	v.add_child(body)
	panel.add_child(v)
	margin.add_child(panel)
	box.add_child(margin)
	_scroll_to_bottom()


func _add_system_line(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	l.add_theme_font_size_override("font_size", 12)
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

	var perm_names: Array = GameState.session_perms.map(_perm_name)
	perm_label.text = "、".join(perm_names) if perm_names.size() > 0 else tr("UI_NONE")

	_rebuild_toggle_list(clue_list, GameState.clues.keys(), func(id): return GameState.clue_def(id))
	_rebuild_toggle_list(hyp_list, GameState.hypotheses.keys(), func(id): return GameState.hypothesis_def(id), "◆ ")

	_clear(file_list)
	for f in GameState.accessible_files():
		var b := Button.new()
		var opened: bool = GameState.opened_files.has(f.id)
		b.text = ("✓ " if opened else "") + f.title + ("" if opened else "　· %d" % GameState.FILE_OPEN_COST)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func(): _open_file(f.id, false))
		file_list.add_child(b)
	if file_list.get_child_count() == 0:
		var l := Label.new()
		l.text = tr("UI_NONE")
		l.add_theme_color_override("font_color", UITheme.TEXT_DIM)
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
	var rich := _parser.parse_rich(fa.get_as_text())
	file_title.text = f.title
	file_text.set_meta("plain", rich.text)
	file_text.set_meta("spans", rich.spans)
	_render_text(file_text)
	_file_from_script = from_script
	file_viewer.visible = true
	_refresh_inspector()


func _close_file() -> void:
	file_viewer.visible = false
	if _file_from_script:
		_file_from_script = false
		runner.advance()


# ================================================================ misc

func _style_static() -> void:
	%Brand.add_theme_color_override("font_color", UITheme.ACCENT)
	%Brand.add_theme_font_size_override("font_size", 20)
	for l in [%SessionsTitle, perm_title, clues_title, hyp_title, files_title, %SpeedHint]:
		l.add_theme_color_override("font_color", UITheme.TEXT_DIM)
		l.add_theme_font_size_override("font_size", 12)
	header_name.add_theme_font_size_override("font_size", 20)
	header_meta.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	header_meta.add_theme_font_size_override("font_size", 12)
	typing_label.add_theme_color_override("font_color", UITheme.TEXT_DIM)
	typing_label.add_theme_font_size_override("font_size", 12)
	token_title.add_theme_font_size_override("font_size", 13)
	perm_title.text = tr("UI_PERMS")
	clues_title.text = tr("UI_CLUES")
	hyp_title.text = tr("UI_HYPOTHESES")
	files_title.text = tr("UI_FILES")
	file_viewer.add_theme_stylebox_override("panel", UITheme.box(UITheme.PANEL_2, 6, UITheme.ACCENT_DIM, 18))
	file_text.add_theme_font_override("normal_font", UITheme.mono())
	overlay.add_theme_stylebox_override("panel", UITheme.box(Color(UITheme.BG, 0.96), 0))
	overlay_title.add_theme_font_size_override("font_size", 28)
	overlay_title.add_theme_color_override("font_color", UITheme.ACCENT)
	toast.add_theme_font_size_override("font_size", 14)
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
