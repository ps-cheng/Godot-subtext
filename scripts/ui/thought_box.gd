class_name ThoughtBox
extends Control
## IRIS's inner monologue. `思考:` lines are NOT written into the chat log; they
## appear here: a fixed IRIS avatar (AiAvatar, shape "hex") in the bottom-left
## corner and a thought bubble next to it. See docs/UI說明.md「IRIS 思考框」.
##
## Speakers: ONE fixed slot. IRIS ("iris") is the default. Another AI (the
## planned hint agent) is registered once with add_speaker(id, {name, head,
## color, shape, image, sound}); set_speaker(id) then swaps the avatar's
## look and the bubble's border colour + header in place, and set_speaker("iris")
## reverts. add_thought(..., speaker = id) switches automatically (and a
## speaker change starts a new bubble); clear_bubble() (new session) reverts to
## IRIS. History lines of other speakers carry a name tag.
##
## Bubble rules
##   * consecutive 思考 lines form one "burst": they stack in the same bubble
##     (at most MAX_LINES, older ones scroll off — they stay in the history);
##     the next burst (after any other message) replaces the bubble.
##   * wide / medium: the bubble stays until the next thought; after DIM_AFTER
##     seconds it dims to DIM_ALPHA (hover restores it).
##   * narrow (< 960): the bubble floats over the chat, so it hides after
##     HIDE_AFTER_NARROW seconds. A new session clears the bubble.
##   * appear = short fade + rise + a pulse ring on the avatar (Motion.t: F
##     shortens it, R removes it) and the `think` sound (Sfx, rate limited;
##     not played in fast mode).
## History: click the avatar, the bubble's 「紀錄」 button, or press H. All
## thoughts of this run, grouped by session. Lines are markable like messages.
## Mood: `do iris_mood("uneasy")` tints IRIS's avatar + bubble (MOODS).
##
## Layout is done by main.gd through place(); this node is a full-rect,
## mouse-transparent layer, its children are positioned absolutely.

signal history_toggled(open: bool)

const MAX_LINES := 4
const DIM_AFTER := 10.0
const DIM_ALPHA := 0.55
const HIDE_AFTER_NARROW := 8.0
const BUBBLE_MAX_W := 380.0
const HISTORY_MAX_W := 480.0
## IRIS mood -> accent colour of the avatar and the bubble. Names are also
## validated by ChatRunner.IRIS_MOODS (keep both lists in sync).
const MOODS := {
	"calm": Color("6fd3e0"),     # default: cold cyan
	"cold": Color("9fb8cc"),     # colder, almost grey
	"uneasy": Color("d9b45f"),   # amber
	"alert": Color("e05a5a"),    # red
}

## Supplied by main.gd:
##   make_label(rich: {text, spans}, source: Dictionary) -> RichTextLabel (markable)
##   drop_label(label: RichTextLabel) -> void   (unregisters a freed label)
var make_label: Callable
var drop_label: Callable

const IRIS := "iris"

## Every thought of this run: {text, spans, who, session, stamp, speaker}.
var entries: Array = []
## speaker id -> {name, head, color, shape, image, sound}. "iris" is built in
## (its colour follows the mood); see add_speaker().
var speakers := {}
## Who the box currently shows (avatar look + bubble colour). See set_speaker().
var speaker := IRIS
## The single avatar slot (IRIS, or the current speaker's look).
var avatar: AiAvatar
var bubble: PanelContainer
var history: PanelContainer
var mood := "calm":
	set(v):
		mood = v if MOODS.has(v) else "calm"
		_apply_mood()

var _caption: Label
var _bubble_head: Label
var _bubble_list: VBoxContainer
var _history_btn: Button
var _history_list: VBoxContainer
var _history_title: Label
var _history_close: Button
var _catcher: Control
var _bubble_lines: Array = []      # [{row, label}]
var _lines_by := IRIS              # speaker of the lines now in the bubble
var _history_labels: Array = []
var _narrow := false
var _bubble_area := Rect2()
var _avatar_rect := Rect2()
var _token := 0
var _dimmed := false
var _hovering := false
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build()
	_apply_mood()


func _build() -> void:
	speakers[IRIS] = {"name": "IRIS", "head": tr("UI_THOUGHT_HEAD"), "color": MOODS.calm, "shape": "hex", "sound": "think"}
	avatar = AiAvatar.new()
	avatar.shape = "hex"
	avatar.tooltip_text = tr("UI_THOUGHTS_TIP")
	avatar.pressed.connect(toggle_history)
	add_child(avatar)

	_caption = Label.new()
	_caption.theme_type_variation = UITheme.V_MONO_DIM
	_caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	add_child(_caption)

	bubble = PanelContainer.new()
	bubble.visible = false
	bubble.mouse_filter = Control.MOUSE_FILTER_PASS
	bubble.mouse_entered.connect(func(): _hovering = true; _update_dim())
	bubble.mouse_exited.connect(func(): _hovering = false; _update_dim())
	bubble.minimum_size_changed.connect(_place_bubble)
	add_child(bubble)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bubble.add_child(v)
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_head = Label.new()
	_bubble_head.theme_type_variation = UITheme.V_MONO_DIM
	_bubble_head.text = tr("UI_THOUGHT_HEAD")
	_bubble_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bubble_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_history_btn = Button.new()
	_history_btn.flat = true
	_history_btn.theme_type_variation = UITheme.V_LINK
	_history_btn.text = tr("UI_THOUGHT_HISTORY_BTN")
	_history_btn.focus_mode = Control.FOCUS_NONE
	_history_btn.pressed.connect(toggle_history)
	head.add_child(_bubble_head)
	head.add_child(_history_btn)
	v.add_child(head)
	_bubble_list = VBoxContainer.new()
	_bubble_list.add_theme_constant_override("separation", 6)
	v.add_child(_bubble_list)

	# history: a transparent click-catcher (click outside closes) + the panel
	_catcher = Control.new()
	_catcher.visible = false
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_catcher.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_catcher.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed:
			close_history())
	add_child(_catcher)
	history = PanelContainer.new()
	history.visible = false
	history.clip_contents = true
	add_child(history)
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 8)
	history.add_child(hv)
	var hh := HBoxContainer.new()
	_history_title = Label.new()
	_history_title.theme_type_variation = UITheme.V_MONO
	_history_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_close = Button.new()
	_history_close.text = tr("UI_CLOSE")
	_history_close.pressed.connect(close_history)
	hh.add_child(_history_title)
	hh.add_child(_history_close)
	hv.add_child(hh)
	var sc := ScrollContainer.new()
	sc.name = "HistoryScroll"
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_history_list = VBoxContainer.new()
	_history_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_history_list.add_theme_constant_override("separation", 6)
	_history_list.minimum_size_changed.connect(func(): if history.visible: _place_history())
	sc.add_child(_history_list)
	hv.add_child(sc)


## Chamfered (corner_detail 1 = straight bevels), thin border in the mood colour.
func _box(bg: Color, border: Color, pad: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(7)
	s.corner_detail = 1
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.7
	return s


## Registers another AI that can take over the box. def keys (all optional):
##   name  — tag before its lines in the history, avatar tooltip (default: id)
##   head  — bubble header (default: name)
##   color — avatar outline + bubble border colour (default UITheme.PERM)
##   shape — AiAvatar shape: "hex" | "diamond" (default "diamond")
##   image — Texture2D / res:// path drawn inside the avatar shape (optional)
##   sound — Sfx sound name played when its bubble appears (default "think")
func add_speaker(id: String, def: Dictionary) -> void:
	if id == IRIS:
		push_warning("ThoughtBox: 'iris' is built in")
		return
	var name := String(def.get("name", id))
	var img = def.get("image", null)
	if img != null and not img is Texture2D:
		img = ImageClueCard.load_texture(img)
	speakers[id] = {
		"name": name,
		"head": String(def.get("head", name)),
		"color": def.get("color", UITheme.PERM),
		"shape": String(def.get("shape", "diamond")),
		"image": img,
		"sound": String(def.get("sound", "think")),
	}
	if speaker == id:
		_apply_speaker()


## Swaps the avatar look and the bubble's border colour + header to `id`
## (registered with add_speaker), in the same slot. "iris" reverts.
func set_speaker(id: String) -> void:
	if not speakers.has(id):
		push_warning("ThoughtBox: unknown speaker '%s', using iris" % id)
		id = IRIS
	if id == speaker:
		return
	speaker = id
	_apply_speaker()


## Colour of a speaker (IRIS: the current mood).
func color(id := "") -> Color:
	if id == "":
		id = speaker
	if id == IRIS:
		return MOODS.get(mood, MOODS.calm)
	return speakers.get(id, {}).get("color", UITheme.PERM)


func _apply_mood() -> void:
	if bubble == null:
		return
	speakers[IRIS].color = color(IRIS)
	history.add_theme_stylebox_override("panel", _box(Color("0d1215"), Color(color(IRIS), 0.5), 14))
	_history_title.add_theme_color_override("font_color", color(IRIS))
	_apply_speaker()


## Avatar look, caption and bubble border + header follow the current speaker.
func _apply_speaker() -> void:
	if bubble == null:
		return
	var sp: Dictionary = speakers.get(speaker, speakers[IRIS])
	var c := color()
	avatar.shape = String(sp.shape)
	avatar.image = sp.get("image", null)
	avatar.color = c
	avatar.tooltip_text = tr("UI_THOUGHTS_TIP") if speaker == IRIS else String(sp.name)
	bubble.add_theme_stylebox_override("panel", _box(Color("0d1518", 0.97), Color(c, 0.45), 10))
	_bubble_head.text = String(sp.head)
	_bubble_head.add_theme_color_override("font_color", Color(c, 0.7))
	_caption.add_theme_color_override("font_color", Color(c, 0.6))
	for l in _bubble_lines:
		var pre: Label = l.row.get_child(0)
		pre.add_theme_color_override("font_color", c)
	queue_redraw()


# ---------------------------------------------------------------- layout

## avatar_rect: where the avatar sits (its size = diameter); bubble_area: the
## rect the bubble may use — it is as wide as the area and grows UPWARD from the
## area's bottom (never taller than the area). narrow: hide-after rule.
func place(avatar_rect: Rect2, bubble_area: Rect2, narrow: bool, caption_w := 0.0) -> void:
	var was_narrow := _narrow
	_narrow = narrow
	_avatar_rect = avatar_rect
	_bubble_area = bubble_area
	avatar.diameter = avatar_rect.size.x
	avatar.position = avatar_rect.position
	_caption.visible = not narrow and caption_w > 40.0
	_caption.text = tr("UI_THOUGHTS_CAPTION") % entries.size()
	_caption.position = Vector2(avatar_rect.end.x + 10.0, avatar_rect.get_center().y - 9.0)
	_caption.size = Vector2(maxf(caption_w, 0.0), 18.0)
	if narrow != was_narrow:
		_update_dim()
	_place_bubble()
	_place_history()


func _place_bubble() -> void:
	if bubble == null or _bubble_area.size.x <= 0.0:
		return
	var w := _bubble_area.size.x
	bubble.size = Vector2(w, 0)
	var h := minf(bubble.get_combined_minimum_size().y, _bubble_area.size.y)
	bubble.size = Vector2(w, h)
	bubble.position = Vector2(_bubble_area.position.x, _bubble_area.end.y - h).round()
	queue_redraw()


func _place_history() -> void:
	var vp := size
	var x := _avatar_rect.position.x
	var w := minf(HISTORY_MAX_W, vp.x - x - 12.0)
	var bottom := _avatar_rect.position.y - 10.0
	var top := 12.0
	var max_h := maxf(bottom - top, 160.0)
	# as tall as the list needs (bottom-anchored above the avatar), up to max_h
	history.size = Vector2(maxf(w, 200.0), 0)
	var need := _history_list.get_combined_minimum_size().y + 84.0
	var h := clampf(need, minf(220.0, max_h), max_h)
	history.size = Vector2(maxf(w, 200.0), h)
	history.position = Vector2(x, bottom - h).round()


## Tail from the bubble towards the avatar (drawn under the bubble).
func _draw() -> void:
	if bubble == null or not bubble.visible or bubble.modulate.a <= 0.01:
		return
	var a := bubble.modulate.a
	var br := Rect2(bubble.position, bubble.size)
	var ac := _avatar_rect.get_center()
	var base_a: Vector2
	var base_b: Vector2
	var tip: Vector2
	if ac.y > br.end.y and ac.x < br.end.x and ac.x > br.position.x - 4.0:
		# avatar below the bubble: tail on the bottom edge
		var x := clampf(ac.x, br.position.x + 14.0, br.end.x - 14.0)
		base_a = Vector2(x - 7.0, br.end.y - 1.0)
		base_b = Vector2(x + 7.0, br.end.y - 1.0)
		tip = Vector2(x, br.end.y + 8.0)
	else:
		# avatar to the left: tail on the left edge, as low as possible
		var y := clampf(ac.y, br.position.y + 14.0, br.end.y - 14.0)
		base_a = Vector2(br.position.x + 1.0, y - 7.0)
		base_b = Vector2(br.position.x + 1.0, y + 7.0)
		var root := Vector2(br.position.x, y)
		tip = root + (ac - root).normalized() * 9.0 if ac.x < root.x else Vector2(br.position.x - 8.0, y)
	var c := color()
	draw_colored_polygon(PackedVector2Array([base_a, tip, base_b]), Color(Color("0d1518"), 0.97 * a))
	draw_polyline(PackedVector2Array([base_a, tip, base_b]), Color(c, 0.45 * a), 1.0, true)


# ---------------------------------------------------------------- thoughts

## Adds a thought. new_burst = the previous message was not a thought (the
## bubble is cleared first; a different speaker always starts a new bubble).
## source: clue-marking source for the label. speaker: "iris" or an id given
## to add_speaker().
func add_thought(text: String, spans: Array, new_burst: bool, source: Dictionary, session := "", stamp := "", by := IRIS) -> void:
	if not speakers.has(by):
		push_warning("ThoughtBox: unknown speaker '%s', using iris" % by)
		by = IRIS
	entries.append({"text": text, "spans": spans, "who": source.get("who", ""), "when": source.get("when", ""), "session": session, "stamp": stamp, "speaker": by})
	if new_burst or by != _lines_by:
		_clear_lines()
	_lines_by = by
	set_speaker(by)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	var pre := Label.new()
	pre.theme_type_variation = UITheme.V_THINK
	pre.text = "›"
	pre.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pre.add_theme_color_override("font_color", color())
	row.add_child(pre)
	var lbl: RichTextLabel = make_label.call({"text": text, "spans": spans}, source)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lbl)
	_bubble_list.add_child(row)
	_bubble_lines.append({"row": row, "label": lbl})
	while _bubble_lines.size() > MAX_LINES:
		_drop_line(_bubble_lines.pop_front())
	for i in _bubble_lines.size():
		_bubble_lines[i].row.modulate.a = 1.0 if i == _bubble_lines.size() - 1 else 0.62
	_caption.text = tr("UI_THOUGHTS_CAPTION") % entries.size()
	if history.visible:
		_rebuild_history()
	_show_bubble()


## The latest line in the bubble (tests / main), or null.
func last_label() -> RichTextLabel:
	return _bubble_lines.back().label if _bubble_lines.size() > 0 else null


func bubble_texts() -> Array:
	return _bubble_lines.map(func(l): return String(l.label.get_meta("plain", "")))


func clear_bubble() -> void:
	_token += 1
	_clear_lines()
	bubble.visible = false
	set_speaker(IRIS)
	queue_redraw()


func _clear_lines() -> void:
	for l in _bubble_lines:
		_drop_line(l)
	_bubble_lines.clear()


func _drop_line(l: Dictionary) -> void:
	if drop_label.is_valid():
		drop_label.call(l.label)
	if is_instance_valid(l.row):
		l.row.get_parent().remove_child(l.row)
		l.row.queue_free()


func _show_bubble() -> void:
	_token += 1
	var tok := _token
	_dimmed = false
	bubble.visible = true
	var av := avatar
	if _tween:
		_tween.kill()
	_place_bubble.call_deferred()
	var d := Motion.t(0.28)
	if d > 0.0:
		bubble.modulate.a = 0.0
		_tween = create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_tween.tween_property(bubble, "modulate:a", 1.0, d)
		_tween.tween_method(func(v: float): av.pulse = v, 0.0, 1.0, d * 2.0)
		_tween.tween_method(_rise, 6.0, 0.0, d)
		_tween.tween_callback(func(): av.pulse = 0.0).set_delay(d * 2.0)
		_tween.tween_method(func(_v): queue_redraw(), 0.0, 1.0, d)
	else:
		bubble.modulate.a = 1.0
		av.pulse = 0.0
	if not Motion.fast:
		var sfx := get_node_or_null("/root/Sfx")   # autoload looked up at runtime (tests compile this class with -s)
		if sfx != null:
			sfx._play(String(speakers[speaker].get("sound", "think")))
	queue_redraw()
	var wait := HIDE_AFTER_NARROW if _narrow else DIM_AFTER
	if Motion.fast:
		wait *= 0.5
	await get_tree().create_timer(wait).timeout
	if tok != _token or not is_instance_valid(bubble):
		return
	_dimmed = true
	_update_dim()


func _rise(off: float) -> void:
	_place_bubble()
	bubble.position.y += off


## Dimmed (wide) / hidden (narrow) once the thought has lingered; hover restores.
func _update_dim() -> void:
	if bubble == null or _bubble_lines.is_empty():
		return
	var target := 1.0
	if _dimmed and not _hovering:
		target = 0.0 if _narrow else DIM_ALPHA
	if _tween:
		_tween.kill()
	if target > 0.0 and not bubble.visible:
		bubble.visible = true
		bubble.modulate.a = 0.0
		_place_bubble.call_deferred()
	var d := Motion.t(0.4)
	if d > 0.0 and bubble.visible:
		_tween = create_tween()
		_tween.tween_property(bubble, "modulate:a", target, d)
		_tween.parallel().tween_method(func(_v): queue_redraw(), 0.0, 1.0, d)
		if target == 0.0:
			_tween.tween_callback(func(): bubble.visible = false; queue_redraw())
	else:
		bubble.modulate.a = target
		bubble.visible = target > 0.0
		queue_redraw()


func is_bubble_shown() -> bool:
	return bubble.visible and bubble.modulate.a > 0.0


# ---------------------------------------------------------------- history

func is_history_open() -> bool:
	return history.visible


func toggle_history() -> void:
	if history.visible:
		close_history()
	else:
		open_history()


func open_history() -> void:
	_history_title.text = tr("UI_THOUGHT_HISTORY") % entries.size()
	_rebuild_history()
	_place_history()
	history.visible = true
	_catcher.visible = true
	var d := Motion.t(0.18)
	if d > 0.0:
		history.modulate.a = 0.0
		create_tween().tween_property(history, "modulate:a", 1.0, d)
	else:
		history.modulate.a = 1.0
	_scroll_history_end.call_deferred()
	_place_history.call_deferred()
	history_toggled.emit(true)


func close_history() -> void:
	if not history.visible:
		return
	history.visible = false
	_catcher.visible = false
	_clear_history()
	history_toggled.emit(false)


func _scroll_history_end() -> void:
	await get_tree().process_frame
	var sc: ScrollContainer = history.find_child("HistoryScroll", true, false)
	if sc != null:
		sc.scroll_vertical = int(sc.get_v_scroll_bar().max_value)


func _clear_history() -> void:
	for l in _history_labels:
		if drop_label.is_valid():
			drop_label.call(l)
	_history_labels.clear()
	for c in _history_list.get_children():
		_history_list.remove_child(c)
		c.queue_free()


func _rebuild_history() -> void:
	_clear_history()
	_history_title.text = tr("UI_THOUGHT_HISTORY") % entries.size()
	if entries.is_empty():
		var l := Label.new()
		l.theme_type_variation = UITheme.V_CAPTION
		l.text = tr("UI_NONE")
		_history_list.add_child(l)
		return
	var last_session := "<none>"
	for e in entries:
		if e.session != last_session:
			last_session = e.session
			var h := Label.new()
			h.theme_type_variation = UITheme.V_SECTION
			h.text = "— %s" % (e.session if e.session != "" else "IRIS")
			_history_list.add_child(h)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var st := Label.new()
		st.theme_type_variation = UITheme.V_MONO_DIM
		st.text = e.stamp if e.stamp != "" else "--:--"
		st.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		row.add_child(st)
		var sp := String(e.get("speaker", IRIS))
		if sp != IRIS and speakers.has(sp):
			var tag := Label.new()
			tag.theme_type_variation = UITheme.V_MONO_DIM
			tag.text = String(speakers[sp].name)
			tag.add_theme_color_override("font_color", color(sp))
			tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(tag)
		var lbl: RichTextLabel = make_label.call({"text": e.text, "spans": e.spans}, {"kind": "think", "who": e.who, "when": e.get("when", "")})
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		_history_labels.append(lbl)
		_history_list.add_child(row)
