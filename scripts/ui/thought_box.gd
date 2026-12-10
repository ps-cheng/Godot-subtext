class_name ThoughtBox
extends Control
## The IRIS zone (IRIS 區): a game-style band across the whole bottom of the
## window that shows IRIS's inner monologue. `思考:` lines are NOT written into
## the chat log; they appear here. Choices stay in the chat column.
## See docs/UI說明.md「IRIS 區」.
##
## Layout (geometry()): the zone is ZONE_RATIO of the window height (clamped);
## a hexagon-framed portrait (IrisPortrait) sits bottom-left, PORTRAIT_RATIO x
## the zone height, so its top protrudes above the zone. The zone's top border
## wraps around the portrait's frame, then runs straight across. main.gd
## shortens the sidebar / chat / inspector to end at the zone's top and keeps
## the chat's bottom row (typing line + choices) clear of the protrusion.
##
## Thoughts (AVG style): ONE line is shown at a time; each new 思考 line
## replaces the previous one (consecutive lines still form one "burst" for the
## pulse / sound). Each line is revealed like game dialogue (THOUGHT_CPS
## chars/s; F = fast mode and R = reduce motion show it at once). Then the
## script WAITS (wait_advance()) until the player advances: a click on the
## zone (not a drag that selects text), Space or Enter (main.gd). A blinking
## ▼ (MORE_MARK) shows while the zone waits. A click during the reveal first
## finishes the line. Fast mode (F) advances by itself after FAST_ADVANCE s.
## The portrait is "thinking" while a line reveals. A thought stays until the
## next one, a new session, or THOUGHT_HOLD seconds after the conversation has
## moved on (note_message()); hovering the text keeps it.
## Idle: with no current thought the zone shows idle quips (IrisIdle, story
## file IDLE_FILE), a new one every IDLE_MIN–IDLE_MAX s, dimmer than thoughts.
## `do iris_quiet(true)` (quiet) shows QUIET_TEXT instead.
##
## Speakers: ONE slot. IRIS ("iris") is the default. Another AI (the planned
## hint agent) is registered with add_speaker(id, {name, head, color, shape,
## image, sound}); set_speaker(id) swaps the portrait look, the zone's border
## colour and the name plate in place; set_speaker("iris") reverts.
## add_thought(..., by = id) switches automatically (a speaker change starts a
## new burst); clear_bubble() (new session) reverts to IRIS.
## Sessions: thoughts belong to the session they came from (entries[].key =
## live_key, set by main.gd at each session start). Viewing another session
## (view_past) shows THAT session: its last thought (not ended), or for an
## ended session the authored review lines (@review, main.gd evaluates them)
## or the standby state (portrait asleep + dimmed, 「（待機中）」 + its last
## thought, dim). Idle quips only in the live view. A live thought that
## arrives meanwhile waits; the zone says so and a click returns to it
## (return_live_requested).
## Interjections (the hint agent): interject(id, lines) shows another AI's
## lines ON TOP of whatever the zone shows (live or past): the same portrait
## slot takes the agent's look, the border / name plate its colour; one line
## at a time with ▼, click / Space / Enter for the next; after the last line
## the zone reverts to exactly what it showed before (IRIS's waiting line keeps
## waiting). The script is NOT paused by an interjection. The 「提示」 button
## (hint_button, right of 「紀錄 H」) asks main.gd for one (hint_requested).
## History: click the portrait, the 「紀錄 H」 button, or press H. All thoughts
## of this run, grouped by session. Lines are markable like messages.
## Mood: `do iris_mood("uneasy")` tints the zone + frame (MOODS) and sets the
## portrait's state (MOOD_FACE).
##
## This node is a full-rect, mouse-transparent layer; main.gd calls place().

signal history_toggled(open: bool)
signal reveal_done
## The player advanced past the waiting line (click / Space / Enter / fast mode).
signal advanced
## Viewing a past session while a live line waits: the player clicked to go back.
signal return_live_requested
## The 「提示」 button was pressed (main.gd decides what the agent says).
signal hint_requested
## The last line of an interjection was dismissed; the zone is back to IRIS.
signal interjection_done

## Zone height = window height x ZONE_RATIO (narrow: ZONE_RATIO_NARROW), clamped
## to [ZONE_MIN_H, ZONE_MAX_H]; the portrait is PORTRAIT_RATIO x that, at most
## PORTRAIT_MAX_W of the window width wide and at least PORTRAIT_MIN_H tall (the
## zone follows the portrait when one of those limits applies).
const ZONE_RATIO := 0.175
const ZONE_RATIO_NARROW := 0.15
const ZONE_MIN_H := 76.0
const ZONE_MAX_H := 200.0
const PORTRAIT_RATIO := 1.3
const PORTRAIT_MIN_H := 104.0
const PORTRAIT_MAX_W := 0.3
const FRAME_GAP := 6.0        # portrait frame -> zone border
## Text area inside the zone: clear space above the name plate and below the
## last line (TEXT_PAD_Y, narrow: TEXT_PAD_Y_NARROW), and between the name plate
## and the lines (PLATE_GAP, narrow: PLATE_GAP_NARROW).
const TEXT_PAD_Y := 16.0
const TEXT_PAD_Y_NARROW := 11.0
const PLATE_GAP := 10.0
const PLATE_GAP_NARROW := 7.0
const CHAMFER := 18.0         # cut corner at the zone's top-right
## Lines on screen at once (AVG style: one; the rest is in the history).
const MAX_LINES := 1
const THOUGHT_CPS := 45.0
## Fast mode (F): a waiting line advances by itself after this many seconds
## (x GameState.text_speed).
const FAST_ADVANCE := 0.6
## A press + release that moves less than this (px) is a click (advances);
## more is a drag (text selection, never advances).
const CLICK_SLOP := 6.0
## ▼ blink period (s); steady with reduce motion.
const MORE_BLINK := 0.5
const MORE_MARK := "▼"
## Standby (an ended session with no review): frame / plate colour and the
## portrait's dimming.
static var STANDBY_COLOR: Color:
	get: return UITheme.DISABLED
const STANDBY_DIM := Color(0.55, 0.58, 0.64)
const THOUGHT_HOLD := 18.0
const IDLE_MIN := 20.0
const IDLE_MAX := 40.0
const IDLE_FILE := "iris_idle.txt"
const QUIET_TEXT := "……"
const HISTORY_MAX_W := 520.0
static var ZONE_BG: Color:
	get: return UITheme.REASONING
## IRIS mood -> accent colour of the zone border, portrait frame and name
## plate. Names are also validated by ChatRunner.IRIS_MOODS (keep in sync).
static var MOODS: Dictionary:
	get:
		return {"calm": UITheme.ACCENT, "cold": UITheme.STAMP,
			"uneasy": UITheme.WARNING, "alert": UITheme.DANGER}
## IRIS mood -> portrait state (IrisPortrait.STATES).
const MOOD_FACE := {"calm": "neutral", "cold": "neutral", "uneasy": "uneasy", "alert": "glitch"}

## Supplied by main.gd:
##   make_label(rich: {text, spans}, source: Dictionary) -> RichTextLabel (markable)
##   drop_label(label: RichTextLabel) -> void   (unregisters a freed label)
var make_label: Callable
var drop_label: Callable

const IRIS := "iris"

## Every thought of this run: {text, spans, who, session, stamp, speaker}.
var entries: Array = []
## speaker id -> {name, head, color, shape, image, sound}. "iris" is built in.
var speakers := {}
## Who the zone currently shows (portrait + border colour). See set_speaker().
var speaker := IRIS
## The single portrait slot (IRIS, or the current speaker's look).
var portrait: IrisPortrait
## The current thought's lines (hidden while idle).
var bubble: ScrollContainer
var history: PanelContainer
var idle: IrisIdle
## Chapter number for the idle quips' [ch=] tag (prologue = 0); set by main.
var chapter := 0
## When set, the portrait shows this state regardless of mood (for scripts /
## the hint agent later); "" = automatic.
var face_override := "":
	set(v):
		face_override = v
		_update_face()
var mood := "calm":
	set(v):
		mood = v if MOODS.has(v) else "calm"
		_apply_mood()
## do iris_quiet(true): no idle quips (QUIET_TEXT instead).
var quiet := false:
	set(v):
		quiet = v
		if bubble != null and not _current:
			_show_idle(false)

var _head: HBoxContainer
var _plate: PanelContainer
var _bubble_head: Label
var _history_btn: Button
var _bubble_list: VBoxContainer
var _idle_label: Label
var _history_list: VBoxContainer
var _history_title: Label
var _history_close: Button
var _catcher: Control
var _bubble_lines: Array = []      # [{row, label}]
var _lines_by := IRIS
var _history_labels: Array = []
var _narrow := false
var _geo := {}
var _zone_poly := PackedVector2Array()
var _border_runs: Array = []
var _token := 0
var _tween: Tween
var _idle_tween: Tween
var _reveal_tween: Tween
var _reveal_label: RichTextLabel
var _revealing := false
var _current := false              # a thought is on screen
var _moved := false                # another message arrived since the last thought
var _held := 0.0
var _hovering := false
var _idle_left := 0.0
var _idle_line := {}
var _waiting := false              # the script waits for the player to advance
var _auto_left := -1.0             # fast-mode auto-advance countdown
var _more: Label                   # ▼
var _more_t := 0.0
var _click_area: Control           # the zone band right of the portrait: click = advance
var _press := {}                   # {pos, skipped} of the current left press in the zone
## Key of the session the script runs in (main.gd); new thoughts get it.
var live_key := -1
var _view_key := -1                # -1 = the live session is viewed; else a past session's key
var _past := {}                    # past view: {kind: review|last|standby, lines: [{text, spans}], i, last: entry}
var _past_box: VBoxContainer
var _past_labels: Array = []
var _body := Rect2()               # the text body under the name plate (place())
var _notice: Label                 # "live thought waiting" (past view)
## Interjection (hint agent): pending lines [{text, spans}], current index, who.
var _inter: Array = []
var _inter_i := 0
var _inter_by := ""
var _inter_meta := {}              # {session, stamp, when, head}
var _inter_box: VBoxContainer
var _inter_label: RichTextLabel
var _inter_tween: Tween
var _inter_revealing := false
## The persistent hint button (state set by main.gd: set_hint_state()).
var hint_button: Button


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_build()
	_load_idle()
	_apply_mood()
	_next_idle()


# ---------------------------------------------------------------- geometry

## Where everything goes for a viewport of size vp:
##   zone_h, zone_top     — the straight part of the zone
##   portrait             — Rect2 of the hexagon (IrisPortrait)
##   frame                — the hexagon grown by FRAME_GAP (the border wraps it)
##   frame_top, frame_right
##   art                  — Rect2 the portrait's pop-out art may cover outside the
##                          frame (IrisPortrait.overflow_rect: the flower head pokes out)
##   art_top, art_right   — topmost / rightmost of the frame and the art: the
##                          layout keeps everything else clear of these
##   text                 — Rect2 of the text area (name plate + lines)
static func geometry(vp: Vector2, narrow: bool) -> Dictionary:
	var edge := 8.0 if narrow else 14.0
	var zone_h := clampf(vp.y * (ZONE_RATIO_NARROW if narrow else ZONE_RATIO), ZONE_MIN_H, ZONE_MAX_H)
	var ph := zone_h * PORTRAIT_RATIO
	ph = minf(ph, vp.x * PORTRAIT_MAX_W / IrisPortrait.HEX_ASPECT)
	ph = maxf(ph, PORTRAIT_MIN_H)
	zone_h = ph / PORTRAIT_RATIO
	var pr := Rect2(edge, vp.y - edge * 0.5 - ph, ph * IrisPortrait.HEX_ASPECT, ph).abs()
	pr = Rect2(pr.position.round(), pr.size.round())
	var grown := Geometry2D.offset_polygon(IrisPortrait.hex_points(pr), FRAME_GAP, Geometry2D.JOIN_MITER)
	var frame: PackedVector2Array = grown[0] if grown.size() > 0 else IrisPortrait.hex_points(pr)
	var zone_top := roundf(vp.y - zone_h)
	var pad := 10.0 if narrow else 16.0
	var pad_y := TEXT_PAD_Y_NARROW if narrow else TEXT_PAD_Y
	var tx := pr.end.x + FRAME_GAP + (14.0 if narrow else 24.0)
	var text := Rect2(tx, zone_top + pad_y, maxf(vp.x - tx - pad - CHAMFER * 0.5, 40.0), maxf(zone_h - pad_y * 2.0, 30.0))
	var frame_top := pr.position.y - FRAME_GAP / sin(PI / 3.0)
	var art := IrisPortrait.overflow_rect(pr)
	return {
		"zone_h": zone_h, "zone_top": zone_top, "portrait": pr, "frame": frame,
		"frame_top": frame_top, "frame_right": pr.end.x + FRAME_GAP,
		"art": art, "art_top": minf(art.position.y, frame_top), "art_right": maxf(art.end.x, pr.end.x + FRAME_GAP),
		"text": text,
	}


func _build() -> void:
	speakers[IRIS] = {"name": "IRIS", "head": tr("UI_THOUGHT_HEAD"), "color": MOODS.calm, "shape": "iris", "sound": "think"}
	# lowest: a click anywhere on the zone band (that nothing above takes) advances
	_click_area = Control.new()
	_click_area.name = "ClickArea"
	_click_area.mouse_filter = Control.MOUSE_FILTER_STOP
	_click_area.gui_input.connect(_on_zone_input)
	add_child(_click_area)
	portrait = IrisPortrait.new()
	portrait.name = "Portrait"
	portrait.tooltip_text = tr("UI_THOUGHTS_TIP")
	portrait.pressed.connect(toggle_history)
	add_child(portrait)

	_head = HBoxContainer.new()
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_theme_constant_override("separation", 10)
	add_child(_head)
	_plate = PanelContainer.new()
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_head = Label.new()
	_bubble_head.theme_type_variation = UITheme.V_MONO
	_bubble_head.text = tr("UI_THOUGHT_HEAD")
	_bubble_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(_bubble_head)
	_head.add_child(_plate)
	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.add_child(sp)
	_notice = Label.new()
	_notice.name = "LiveNotice"
	_notice.theme_type_variation = UITheme.V_MONO_DIM
	_notice.text = tr("UI_THOUGHT_LIVE_WAITING")
	_notice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_notice.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_notice.clip_text = true
	_notice.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_notice.size_flags_stretch_ratio = 6.0
	_notice.visible = false
	_head.add_child(_notice)
	_history_btn = Button.new()
	_history_btn.flat = true
	_history_btn.theme_type_variation = UITheme.V_LINK
	_history_btn.focus_mode = Control.FOCUS_ALL
	_history_btn.pressed.connect(toggle_history)
	_head.add_child(_history_btn)
	hint_button = Button.new()
	hint_button.name = "HintButton"
	hint_button.focus_mode = Control.FOCUS_ALL
	hint_button.theme_type_variation = UITheme.V_LINK
	hint_button.pressed.connect(func(): hint_requested.emit())
	_head.add_child(hint_button)
	set_hint_state(tr("UI_HINT_BTN") % 20, false, tr("UI_HINT_TIP_OVER"), UITheme.INVESTIGATION)

	bubble = ScrollContainer.new()
	bubble.name = "Lines"
	bubble.visible = false
	bubble.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bubble.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	bubble.mouse_filter = Control.MOUSE_FILTER_PASS
	bubble.gui_input.connect(_on_zone_input)
	add_child(bubble)
	_bubble_list = VBoxContainer.new()
	_bubble_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bubble_list.add_theme_constant_override("separation", 6)
	bubble.add_child(_bubble_list)

	_idle_label = Label.new()
	_idle_label.name = "Idle"
	_idle_label.theme_type_variation = UITheme.V_IDLE
	_idle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_idle_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_idle_label.clip_text = true
	add_child(_idle_label)

	_past_box = VBoxContainer.new()
	_past_box.name = "Past"
	_past_box.visible = false
	_past_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_past_box.add_theme_constant_override("separation", 4)
	_past_box.clip_contents = true
	add_child(_past_box)

	_inter_box = VBoxContainer.new()
	_inter_box.name = "Interjection"
	_inter_box.visible = false
	_inter_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inter_box.clip_contents = true
	add_child(_inter_box)

	_more = Label.new()
	_more.name = "More"
	_more.text = MORE_MARK
	_more.theme_type_variation = UITheme.V_MONO_DIM
	_more.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_more.visible = false
	add_child(_more)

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
	_refresh_count()


func _load_idle() -> void:
	var gs := get_node_or_null("/root/GameState")   # autoload looked up at runtime (tests compile with -s)
	var path: String = gs.story_path(IDLE_FILE) if gs != null else "res://story/zh_TW/%s" % IDLE_FILE
	idle = IrisIdle.load_file(path)
	for e in idle.errors:
		push_warning("%s：%s" % [IDLE_FILE, e])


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


## Registers another AI that can take over the zone. def keys (all optional):
##   name  — tag before its lines in the history, portrait tooltip (default: id)
##   head  — name plate text (default: name)
##   color — frame / border / plate colour (default UITheme.PERM)
##   shape — IrisPortrait glyph: "hex" | "diamond" (default "diamond")
##   image — Texture2D / res:// path drawn inside the hexagon (optional)
##   sound — Sfx sound name played when its thought appears (default "think")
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
		"art": String(def.get("art", "")),   # folder of <state>.png (IrisPortrait.art_folder)
		"sound": String(def.get("sound", "think")),
	}
	if speaker == id:
		_apply_speaker()


## Swaps the portrait look, the border colour and the name plate to `id`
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
		id = _shown_speaker()
	if id == IRIS:
		return MOODS.get(mood, MOODS.calm)
	return speakers.get(id, {}).get("color", UITheme.PERM)


func refresh_palette() -> void:
	if speakers.has(HintAgent.SPEAKER):
		speakers[HintAgent.SPEAKER].color = UITheme.LYCORIS
	_apply_mood()
	if is_instance_valid(_inter_label):
		_inter_label.add_theme_color_override("default_color", UITheme.TEXT.lerp(color(_inter_by), 0.22))
	# Repaint prefixes without replaying/recording the line or changing reveal.
	for pre in find_children("*", "Label", true, false):
		if pre.theme_type_variation == UITheme.V_THOUGHT_PREFIX:
			pre.add_theme_color_override("font_color", color(_inter_by) if is_interjecting() and _inter_box.is_ancestor_of(pre) else color(IRIS))
	if is_standby():
		for label in _past_labels:
			label.add_theme_color_override("default_color", UITheme.TEXT_DIM)
	if history.visible:
		_rebuild_history()


func _apply_mood() -> void:
	if bubble == null:
		return
	speakers[IRIS].color = color(IRIS)
	history.add_theme_stylebox_override("panel", _box(UITheme.PANEL, Color(color(IRIS), 0.5), 14))
	_history_title.add_theme_color_override("font_color", color(IRIS))
	_apply_speaker()
	if not _current:
		_show_idle(false)


## Who the zone shows: an interjecting agent; else the live speaker, but
## always IRIS while a past session is viewed.
func _shown_speaker() -> String:
	if is_interjecting():
		return _inter_by
	return IRIS if _view_key >= 0 else speaker


## The colour actually drawn (standby greys IRIS out).
func _display_color() -> Color:
	if is_standby() and not is_interjecting():
		return STANDBY_COLOR
	return color()


## Portrait look, border, name plate and line prefixes follow the speaker.
func _apply_speaker() -> void:
	if bubble == null:
		return
	var who := _shown_speaker()
	var sp: Dictionary = speakers.get(who, speakers[IRIS])
	var c := _display_color()
	portrait.shape = String(sp.shape)
	portrait.image = sp.get("image", null)
	portrait.art_folder = String(sp.get("art", ""))
	portrait.color = c
	portrait.tooltip_text = tr("UI_THOUGHTS_TIP") if who == IRIS else String(sp.name)
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(c, 0.1)
	ps.border_color = c
	ps.border_width_left = 3
	ps.content_margin_left = 10
	ps.content_margin_right = 10
	ps.content_margin_top = 2
	ps.content_margin_bottom = 2
	_plate.add_theme_stylebox_override("panel", ps)
	var head := String(sp.head)
	if is_interjecting():
		head = String(_inter_meta.get("head", head))
		if _narrow and _inter_meta.has("head_short"):
			head = String(_inter_meta.head_short)   # narrow: the head row must fit 紀錄 + 提示
	elif _view_key >= 0:
		head = tr("UI_THOUGHT_HEAD_STANDBY") if is_standby() else (tr("UI_THOUGHT_HEAD_REVIEW") if _past.get("kind", "") == "review" else head)
	_bubble_head.text = head
	_bubble_head.add_theme_color_override("font_color", c)
	_notice.add_theme_color_override("font_color", color(speaker) if speaker != IRIS else MOODS.get(mood, MOODS.calm))
	for l in _bubble_lines:
		var pre: Label = l.row.get_child(0)
		pre.add_theme_color_override("font_color", c)
	_update_face()
	_update_more()
	queue_redraw()


## The name plate's style (tests / main).
func plate_style() -> StyleBoxFlat:
	return _plate.get_theme_stylebox("panel") as StyleBoxFlat


func _update_face() -> void:
	if portrait == null:
		return
	var st: String = MOOD_FACE.get(mood, "neutral")
	portrait.self_modulate = STANDBY_DIM if is_standby() and not is_interjecting() else Color.WHITE
	if is_interjecting():
		portrait.state = "thinking" if _inter_revealing else "neutral"
		return
	if is_standby():
		st = "sleep"
	elif _view_key >= 0:
		pass   # a past session: IRIS's plain face for its mood
	elif speaker == IRIS:
		if _revealing and st == "neutral":
			st = "thinking"
		elif not _current and not quiet and st == "neutral" and String(_idle_line.get("face", "")) != "":
			st = String(_idle_line.face)
	if face_override != "" and not is_standby():
		st = face_override
	portrait.state = st


# ---------------------------------------------------------------- layout

## g: geometry(size, narrow). Positions the portrait, the text area and the
## history panel, and rebuilds the zone outline.
func place(g: Dictionary, narrow: bool) -> void:
	_geo = g
	if narrow != _narrow:
		_narrow = narrow
		_apply_speaker.call_deferred()
	var pr: Rect2 = g.portrait
	portrait.position = pr.position
	portrait.size = pr.size
	var tr_: Rect2 = g.text
	_head.position = tr_.position
	_head.size = Vector2(tr_.size.x, 0)
	var hh := _head.get_combined_minimum_size().y
	_head.size = Vector2(tr_.size.x, hh)
	var gap := PLATE_GAP_NARROW if narrow else PLATE_GAP
	var body := Rect2(tr_.position + Vector2(0, hh + gap), Vector2(tr_.size.x, maxf(tr_.size.y - hh - gap, 20.0)))
	bubble.position = body.position
	bubble.size = body.size
	_idle_label.position = body.position
	_idle_label.size = body.size
	_past_box.position = body.position
	_past_box.size = body.size
	_body = body
	_inter_box.position = body.position
	_inter_box.size = body.size
	_more.size = _more.get_combined_minimum_size()
	_more.position = (body.end - _more.size - Vector2(2, 0)).round()
	var zt: float = g.zone_top
	_click_area.position = Vector2(float(g.frame_right), zt)
	_click_area.size = Vector2(maxf(size.x - float(g.frame_right), 0.0), maxf(size.y - zt, 0.0))
	_build_outline()
	_place_history()
	_fit_lines.call_deferred()
	queue_redraw()


func _build_outline() -> void:
	var w := size.x
	var h := size.y
	var zt: float = _geo.zone_top
	var rect := PackedVector2Array([Vector2(0, zt), Vector2(w - CHAMFER, zt), Vector2(w, zt + CHAMFER), Vector2(w, h), Vector2(0, h)])
	var merged := Geometry2D.merge_polygons(rect, _geo.frame)
	_zone_poly = rect
	for p in merged:
		if not Geometry2D.is_polygon_clockwise(p) or merged.size() == 1:
			_zone_poly = p
			break
	# border = the outline minus the parts lying on the window's left/right/bottom edges
	_border_runs = []
	var n := _zone_poly.size()
	var on_edge := func(a: Vector2, b: Vector2) -> bool:
		return (a.x <= 0.5 and b.x <= 0.5) or (a.x >= w - 0.5 and b.x >= w - 0.5) or (a.y >= h - 0.5 and b.y >= h - 0.5)
	var start := -1
	for i in n:
		if on_edge.call(_zone_poly[i], _zone_poly[(i + 1) % n]):
			start = i
			break
	if start < 0:
		var closed := _zone_poly.duplicate()
		closed.append(_zone_poly[0])
		_border_runs.append(closed)
		return
	var run := PackedVector2Array()
	for k in n:
		var i := (start + 1 + k) % n
		var a := _zone_poly[i]
		var b := _zone_poly[(i + 1) % n]
		if on_edge.call(a, b):
			if run.size() >= 2:
				_border_runs.append(run)
			run = PackedVector2Array()
			continue
		if run.is_empty():
			run.append(a)
		run.append(b)
	if run.size() >= 2:
		_border_runs.append(run)


func _place_history() -> void:
	if _geo.is_empty():
		return
	var x := 12.0
	var w := minf(HISTORY_MAX_W, size.x - 24.0)
	var bottom: float = _geo.art_top - 10.0
	var top := 12.0
	var max_h := maxf(bottom - top, 160.0)
	history.size = Vector2(maxf(w, 200.0), 0)
	var need := _history_list.get_combined_minimum_size().y + 84.0
	var h := clampf(need, minf(220.0, max_h), max_h)
	history.size = Vector2(maxf(w, 200.0), h)
	history.position = Vector2(x, bottom - h).round()


## The zone: fill, the border along its top (wrapping the portrait frame) with
## a soft glow, a hairline under the straight part, and a few ticks.
func _draw() -> void:
	if _geo.is_empty() or _zone_poly.size() < 3:
		return
	var c := _display_color()
	# A guest changes the entire private stage, not just a tiny red rule.
	var fill := UITheme.resolve("LYCORIS_BG") if _shown_speaker() == HintAgent.SPEAKER else ZONE_BG
	if _shown_speaker() == IRIS and mood in ["uneasy", "alert"]:
		fill = fill.lerp(c, 0.06)
	draw_colored_polygon(_zone_poly, fill)
	var zt: float = _geo.zone_top
	var fr: float = _geo.frame_right
	draw_rect(Rect2(fr, zt, size.x - fr - CHAMFER, 7.0), Color(c, 0.07))
	for run in _border_runs:
		# A dark gasket and pale inner rim separate private reasoning from the
		# transcript even without hue. Keep the original portrait-wrap outline.
		draw_polyline(run, Color(UITheme.BG, 0.95), 8.0, true)
		draw_polyline(run, Color(c, 0.9), 3.0 if UITheme.finish("kind") == "enamel" else 2.0, true)
	# hairline + ticks
	draw_line(Vector2(fr + 14.0, zt + 5.0), Vector2(size.x - CHAMFER - 8.0, zt + 5.0), Color(c, 0.12), 1.0)
	var tx := size.x - CHAMFER - 14.0
	for i in 4:
		draw_line(Vector2(tx - i * 7.0, zt - 3.0), Vector2(tx - i * 7.0, zt + 3.0), Color(c, 0.5 - i * 0.1), 1.0)
	draw_rect(Rect2(fr + 2.0, zt - 2.0, 26.0, 4.0), Color(c, 0.8))
	SurfaceFinish.draw_trim(self, Rect2(fr, zt, size.x - fr, size.y - zt), "reasoning")


# ---------------------------------------------------------------- thoughts

## Adds a thought. new_burst = the previous message was not a thought (the
## lines are cleared first; a different speaker always starts a new burst).
## source: clue-marking source for the label. by: "iris" or an add_speaker() id.
## The line reveals over time: await reveal_done while is_revealing().
func add_thought(text: String, spans: Array, new_burst: bool, source: Dictionary, session := "", stamp := "", by := IRIS) -> void:
	if not speakers.has(by):
		push_warning("ThoughtBox: unknown speaker '%s', using iris" % by)
		by = IRIS
	entries.append({"text": text, "spans": spans, "who": source.get("who", ""), "when": source.get("when", ""), "session": session, "stamp": stamp, "speaker": by, "key": live_key})
	skip_reveal()
	var burst := new_burst or by != _lines_by or not _current
	if burst:
		_clear_lines()
	_lines_by = by
	set_speaker(by)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var pre := Label.new()
	pre.theme_type_variation = UITheme.V_THOUGHT_PREFIX
	pre.text = "›"
	pre.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pre.add_theme_color_override("font_color", color())
	row.add_child(pre)
	var lbl: RichTextLabel = make_label.call({"text": text, "spans": spans}, source)
	lbl.theme_type_variation = UITheme.V_THOUGHT
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	lbl.gui_input.connect(_on_label_input.bind(lbl))
	row.add_child(lbl)
	_bubble_list.add_child(row)
	_bubble_lines.append({"row": row, "label": lbl})
	while _bubble_lines.size() > MAX_LINES:
		_drop_line(_bubble_lines.pop_front())
	for i in _bubble_lines.size():
		_bubble_lines[i].row.modulate.a = 1.0 if i == _bubble_lines.size() - 1 else 0.5
	_refresh_count()
	if history.visible:
		_rebuild_history()
	_current = true
	_moved = false
	_held = 0.0
	_show_bubble(burst)
	_reveal(lbl)


## The conversation moved on (any non-thought message): the current thought
## may now give way to idle quips after THOUGHT_HOLD seconds.
func note_message() -> void:
	_moved = true


## The latest line (tests / main), or null.
func last_label() -> RichTextLabel:
	return _bubble_lines.back().label if _bubble_lines.size() > 0 else null


func bubble_texts() -> Array:
	return _bubble_lines.map(func(l): return String(l.label.get_meta("plain", "")))


func is_bubble_shown() -> bool:
	return _current and bubble.visible and bubble.modulate.a > 0.0


func is_idle() -> bool:
	return not _current


## Text shown while idle (a quip, QUIET_TEXT, or "").
func idle_text() -> String:
	return _idle_label.text if _idle_label.visible else ""


## New session: clears the thought, reverts to IRIS, back to idle.
func clear_bubble() -> void:
	_token += 1
	skip_reveal()
	_release_wait()
	_leave_past()   # (an interjection, if any, stays on top)
	_clear_lines()
	_current = false
	bubble.visible = false
	set_speaker(IRIS)
	_next_idle()
	queue_redraw()


func _clear_lines() -> void:
	for l in _bubble_lines:
		_drop_line(l)
	_bubble_lines.clear()


func _drop_line(l: Dictionary) -> void:
	if l.label == _reveal_label:
		skip_reveal()
	if drop_label.is_valid():
		drop_label.call(l.label)
	if is_instance_valid(l.row):
		l.row.get_parent().remove_child(l.row)
		l.row.queue_free()


func _show_bubble(burst: bool) -> void:
	_token += 1
	if _idle_tween:
		_idle_tween.kill()
	_idle_label.visible = false
	if _view_key >= 0 or is_interjecting():
		# a past session / an interjection is on screen: the live line waits behind it, silently
		bubble.visible = false
		bubble.modulate.a = 1.0
		_update_more()
		return
	bubble.visible = true
	if _tween:
		_tween.kill()
	var d := Motion.t(0.22)
	if burst and d > 0.0:
		bubble.modulate.a = 0.0
		_tween = create_tween().set_parallel()
		_tween.tween_property(bubble, "modulate:a", 1.0, d)
		var pt := portrait
		_tween.tween_method(func(v: float): pt.pulse = v, 0.0, 1.0, d * 2.5)
		_tween.tween_callback(func(): pt.pulse = 0.0).set_delay(d * 2.5)
	else:
		bubble.modulate.a = 1.0
		portrait.pulse = 0.0
	if burst and not Motion.fast:
		var sfx := get_node_or_null("/root/Sfx")   # autoload looked up at runtime
		if sfx != null:
			sfx._play(String(speakers[speaker].get("sound", "think")))
	_update_face()
	_fit_lines.call_deferred()


## Shows only the newest lines that fit the text area completely (older ones
## of the burst are hidden — they are in the history); never a cut-off line.
func _fit_lines() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	if not is_instance_valid(bubble):
		return
	var avail := bubble.size.y
	var used := 0.0
	var sep := float(_bubble_list.get_theme_constant("separation"))
	var full := false
	for i in range(_bubble_lines.size() - 1, -1, -1):
		var row: Control = _bubble_lines[i].row
		if not is_instance_valid(row):
			continue
		var h := row.get_combined_minimum_size().y
		var fits := not full and (used == 0.0 or used + sep + h <= avail)
		row.visible = fits
		if fits:
			used += h + (sep if used > 0.0 else 0.0)
		else:
			full = true
	bubble.scroll_vertical = 0


## Game-dialogue reveal of a line; instant in fast mode / reduce motion.
func _reveal(lbl: RichTextLabel) -> void:
	var n := String(lbl.get_meta("plain", "")).length()
	var d := 0.0 if Motion.instant() else n / THOUGHT_CPS
	if _view_key >= 0 or is_interjecting():
		d = 0.0   # hidden behind a past view / an interjection: no reveal to wait for
	if d <= 0.0 or n == 0:
		lbl.visible_ratio = 1.0
		_update_face()
		return
	_revealing = true
	_reveal_label = lbl
	lbl.visible_ratio = 0.0
	_reveal_tween = create_tween()
	_reveal_tween.tween_property(lbl, "visible_ratio", 1.0, d)
	_reveal_tween.finished.connect(_end_reveal)
	_update_face()


func is_revealing() -> bool:
	return _revealing


## Shows the line being revealed at once.
func skip_reveal() -> void:
	if not _revealing:
		return
	if _reveal_tween:
		_reveal_tween.kill()
	if is_instance_valid(_reveal_label):
		_reveal_label.visible_ratio = 1.0
	_end_reveal()


func _end_reveal() -> void:
	if not _revealing:
		return
	_revealing = false
	_reveal_label = null
	_update_face()
	_update_more()
	reveal_done.emit()


# ---------------------------------------------------------------- advancing (AVG)

## Waits until the player advances past the current line (after its reveal).
## Returns at once when there is nothing on screen to wait for.
func wait_advance() -> void:
	if not _current:
		return
	_waiting = true
	_auto_left = -1.0
	_update_more()
	await advanced


func is_waiting() -> bool:
	return _waiting


## Something a click / Space / Enter would act on (finish a reveal or advance;
## past view: the next review line, or back to the live session).
func can_advance() -> bool:
	if is_interjecting():
		return true
	if _view_key >= 0:
		return _past_more() or _waiting or _revealing
	return _revealing or _waiting


## The player's "next": finishes a revealing line first, else advances past the
## waiting line. Returns true if it did something.
func advance() -> bool:
	if is_interjecting():
		_advance_interjection()
		return true
	if _view_key >= 0:
		if _past_more():
			_past.i += 1
			_build_past()
			return true
		if _waiting or _revealing:
			return_live_requested.emit()
			return true
		return false
	if _revealing:
		skip_reveal()
		return true
	if _waiting:
		_release_wait()
		return true
	return false


func _release_wait() -> void:
	if not _waiting:
		return
	_waiting = false
	_auto_left = -1.0
	_update_more()
	advanced.emit()


## ▼ is shown while a fully revealed line waits for the player.
func more_shown() -> bool:
	return _more != null and _more.visible


func _update_more() -> void:
	if _more == null:
		return
	var on := (_waiting and not _revealing) if _view_key < 0 else _past_more()
	if is_interjecting():
		on = not _inter_revealing
	if on != _more.visible:
		_more.visible = on
		_more_t = 0.0
		_more.modulate.a = 1.0
	_more.add_theme_color_override("font_color", _display_color())
	_notice.visible = _view_key >= 0 and (_waiting or _revealing) and not is_interjecting()


## Zone background / bubble: press finishes a reveal; a click (press + release
## without moving) advances.
func _on_zone_input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton) or ev.button_index != MOUSE_BUTTON_LEFT:
		return
	if ev.pressed:
		var rev := _inter_revealing if is_interjecting() else _revealing
		_press = {"pos": _mouse(ev), "skipped": rev}
		if rev:
			advance()
	else:
		if not _press.is_empty() and not _press.skipped and _mouse(ev).distance_to(_press.pos) <= CLICK_SLOP:
			advance()
		_press = {}


## On the thought text: the same, but a drag that selected text (to mark a
## clue) never advances.
func _on_label_input(ev: InputEvent, lbl: RichTextLabel) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and not ev.pressed \
			and is_instance_valid(lbl) and lbl.get_selected_text() != "":
		_press = {}
		return
	_on_zone_input(ev)


func _mouse(ev: InputEventMouseButton) -> Vector2:
	return ev.global_position if ev.global_position != Vector2.ZERO else ev.position


func _process(delta: float) -> void:
	if bubble == null or _geo.is_empty():
		return
	# fast mode: a waiting line advances by itself
	if _waiting and not _revealing and Motion.fast:
		if _auto_left < 0.0:
			var gs := get_node_or_null("/root/GameState")
			_auto_left = FAST_ADVANCE * (float(gs.text_speed) if gs != null else 1.0)
		_auto_left -= delta
		if _auto_left <= 0.0:
			_release_wait()
	else:
		_auto_left = -1.0
	# ▼ blinks (only touches the label when its phase flips)
	if _more.visible:
		_more_t += delta
		var a := 1.0 if Motion.reduced() or int(_more_t / MORE_BLINK) % 2 == 0 else 0.25
		if _more.modulate.a != a:
			_more.modulate.a = a
	if _view_key >= 0:
		return   # a past session: no hold timer, no idle quips
	var tr_: Rect2 = _geo.text
	_hovering = _current and tr_.grow(6.0).has_point(get_local_mouse_position())
	if _current:
		if not _hovering and not _revealing and not _waiting and not history.visible:
			_held += delta
			var hold := THOUGHT_HOLD * (0.5 if Motion.fast else 1.0)
			if _moved and _held >= hold:
				release()
	else:
		_idle_left -= delta
		if _idle_left <= 0.0:
			_next_idle()


## The current thought gives way to the idle line (it stays in the history).
func release() -> void:
	if not _current or _waiting:
		return
	skip_reveal()
	_current = false
	_token += 1
	var tok := _token
	if _tween:
		_tween.kill()
	var d := Motion.t(0.35)
	if d > 0.0:
		_tween = create_tween()
		_tween.tween_property(bubble, "modulate:a", 0.0, d)
		await _tween.finished
		if tok != _token:
			return
	_clear_lines()
	bubble.visible = false
	_show_idle(false)


# ---------------------------------------------------------------- sessions (live / past view)

## The live session is on screen again (its current line or idle quips).
func view_live() -> void:
	if _view_key < 0:
		return
	_leave_past()
	_show_base()
	_apply_speaker()


## The zone's own content (live line / idle, or the past view), unless an
## interjection is on top.
func _show_base() -> void:
	if is_interjecting():
		return
	if _view_key >= 0:
		_past_box.visible = true
		return
	if _current:
		bubble.visible = true
		bubble.modulate.a = 1.0
		_fit_lines.call_deferred()
	else:
		_show_idle(false)


## Another (past) session is on screen. review: authored review lines that
## apply ([{text, spans}], main.gd evaluates @review); ended: the session has
## ended. Shows: review lines (one at a time, click for the next) > for a
## session that has not ended, its last thought > standby.
func view_past(key: int, review: Array = [], ended := true) -> void:
	_leave_past()
	_view_key = key
	var last := last_thought_of(key)
	var kind := "standby"
	var lines: Array = []
	if not review.is_empty():
		kind = "review"
		lines = review.duplicate()
	elif not ended and not last.is_empty():
		kind = "last"
		lines = [last]
	_past = {"kind": kind, "lines": lines, "i": 0, "last": last}
	bubble.visible = false
	_idle_label.visible = false
	if _idle_tween:
		_idle_tween.kill()
	_past_box.visible = not is_interjecting()
	_build_past()
	_apply_speaker()


## Key of the viewed session (-1 = live).
func viewed_key() -> int:
	return _view_key


## "review" | "last" | "standby" while a past session is viewed, else "".
func past_kind() -> String:
	return String(_past.get("kind", "")) if _view_key >= 0 else ""


func is_standby() -> bool:
	return _view_key >= 0 and _past.get("kind", "") == "standby"


## Texts on screen in the past view (tests).
func past_texts() -> Array:
	return _past_labels.map(func(l): return String(l.get_meta("plain", "")))


## The last IRIS thought of a session ({} if none).
func last_thought_of(key: int) -> Dictionary:
	for i in range(entries.size() - 1, -1, -1):
		var e: Dictionary = entries[i]
		if int(e.get("key", -1)) == key and String(e.get("speaker", IRIS)) == IRIS:
			return e
	return {}


func _past_more() -> bool:
	return _view_key >= 0 and int(_past.get("i", 0)) < _past.get("lines", []).size() - 1


func _leave_past() -> void:
	_view_key = -1
	_past = {}
	_clear_past()
	if _past_box != null:
		_past_box.visible = false


func _clear_past() -> void:
	for l in _past_labels:
		if drop_label.is_valid():
			drop_label.call(l)
	_past_labels.clear()
	if _past_box == null:
		return
	for c in _past_box.get_children():
		_past_box.remove_child(c)
		c.queue_free()


## Standby: the dim "last thought" line is shortened (…) until the past view
## fits the text area — never a line cut in half (narrow windows).
func _fit_past(l: RichTextLabel) -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	var plain := String(l.get_meta("plain", "")) if is_instance_valid(l) else ""
	var n := plain.length()
	for i in 12:
		if not is_instance_valid(l) or not _past_box.visible:
			return
		if _past_box.get_combined_minimum_size().y <= _body.size.y + 0.5 or n <= 4:
			return
		n = int(n * 0.8)
		l.text = plain.substr(0, n).replace("[", "[lb]") + "…"
		l.set_meta("plain", plain.substr(0, n) + "…")
		await get_tree().process_frame


func _build_past() -> void:
	_clear_past()
	var kind := String(_past.kind)
	var src_who := tr("UI_THOUGHT_SOURCE")
	if kind == "standby":
		var st := Label.new()
		st.theme_type_variation = UITheme.V_IDLE
		st.text = tr("UI_THOUGHT_STANDBY")
		st.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_past_box.add_child(st)
		var last: Dictionary = _past.get("last", {})
		if not last.is_empty() and make_label.is_valid():
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 6)
			var cap := Label.new()
			cap.theme_type_variation = UITheme.V_STAMP
			cap.text = tr("UI_THOUGHT_LAST") % (String(last.stamp) if String(last.get("stamp", "")) != "" else "--:--")
			cap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			row.add_child(cap)
			var l: RichTextLabel = make_label.call({"text": last.text, "spans": last.spans}, {"kind": "think", "who": src_who, "when": last.get("when", "")})
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			# Past thoughts remain evidence: subordinate ink, never alpha-faded.
			l.add_theme_color_override("default_color", UITheme.TEXT_DIM)
			row.add_child(l)
			_past_labels.append(l)
			_past_box.add_child(row)
			_fit_past.call_deferred(l)
	else:
		var e: Dictionary = _past.lines[int(_past.i)]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var pre := Label.new()
		pre.theme_type_variation = UITheme.V_THOUGHT_PREFIX
		pre.text = "›"
		pre.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		pre.add_theme_color_override("font_color", color(IRIS))
		row.add_child(pre)
		if make_label.is_valid():
			var l: RichTextLabel = make_label.call({"text": e.text, "spans": e.get("spans", [])}, {"kind": "think", "who": src_who, "when": e.get("when", "")})
			l.theme_type_variation = UITheme.V_THOUGHT
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			l.gui_input.connect(_on_label_input.bind(l))
			row.add_child(l)
			_past_labels.append(l)
		_past_box.add_child(row)
	_update_more()


# ---------------------------------------------------------------- interjections (hint agent)

## Another AI speaks in the zone: lines ([String] or [{text, spans}]) one at a
## time, on top of what the zone shows; by = an add_speaker() id. meta:
## {session, stamp, when, head (name plate text), head_short (narrow), key
## (the session the lines belong to in the history; default live_key)}. The lines go into the
## history (speaker = by). Replaces an interjection already running.
func interject(by: String, lines: Array, meta := {}) -> void:
	if not speakers.has(by) or lines.is_empty():
		push_warning("ThoughtBox: cannot interject as '%s'" % by)
		return
	_inter = lines.map(func(l): return l if l is Dictionary else {"text": String(l), "spans": []})
	_inter_i = 0
	_inter_by = by
	_inter_meta = meta.duplicate()
	if not _inter_meta.has("head"):
		_inter_meta["head"] = String(speakers[by].head)
	if _idle_tween:
		_idle_tween.kill()
	bubble.visible = false
	_idle_label.visible = false
	_past_box.visible = false
	_inter_box.visible = true
	_apply_speaker()
	var sfx := get_node_or_null("/root/Sfx")
	if sfx != null and not Motion.fast:
		sfx._play(String(speakers[by].get("sound", "think")))
	if Motion.t(0.22) > 0.0:
		var pt := portrait
		var tw := create_tween()
		tw.tween_method(func(v: float): pt.pulse = v, 0.0, 1.0, Motion.t(0.55))
		tw.tween_callback(func(): pt.pulse = 0.0)
	_show_inter_line()


func is_interjecting() -> bool:
	return not _inter.is_empty()


## Lines of the running interjection's current line (tests).
func interjection_text() -> String:
	return String(_inter[_inter_i].text) if is_interjecting() else ""


func interjection_left() -> int:
	return _inter.size() - _inter_i - 1 if is_interjecting() else 0


func _show_inter_line() -> void:
	_clear_inter_box()
	var e: Dictionary = _inter[_inter_i]
	var sp: Dictionary = speakers[_inter_by]
	entries.append({"text": e.text, "spans": e.get("spans", []), "who": sp.name, "when": _inter_meta.get("when", ""),
		"session": _inter_meta.get("session", ""), "stamp": _inter_meta.get("stamp", ""), "speaker": _inter_by, "key": int(_inter_meta.get("key", live_key))})
	_refresh_count()
	if history.visible:
		_rebuild_history()
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var pre := Label.new()
	pre.theme_type_variation = UITheme.V_THOUGHT_PREFIX
	pre.text = "›"
	pre.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pre.add_theme_color_override("font_color", color(_inter_by))
	row.add_child(pre)
	var lbl: RichTextLabel
	if make_label.is_valid():
		lbl = make_label.call({"text": e.text, "spans": e.get("spans", [])}, {"kind": "think", "who": sp.name, "when": _inter_meta.get("when", "")})
	else:
		lbl = RichTextLabel.new()
		lbl.fit_content = true
		lbl.text = e.text
		lbl.set_meta("plain", e.text)
	lbl.theme_type_variation = UITheme.V_THOUGHT
	lbl.add_theme_color_override("default_color", UITheme.TEXT.lerp(color(_inter_by), 0.22))
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	lbl.gui_input.connect(_on_label_input.bind(lbl))
	row.add_child(lbl)
	_inter_box.add_child(row)
	_inter_label = lbl
	var n := String(e.text).length()
	var d := 0.0 if Motion.instant() else n / THOUGHT_CPS
	if d > 0.0 and n > 0:
		_inter_revealing = true
		lbl.visible_ratio = 0.0
		_inter_tween = create_tween()
		_inter_tween.tween_property(lbl, "visible_ratio", 1.0, d)
		_inter_tween.finished.connect(_end_inter_reveal)
	else:
		_inter_revealing = false
		lbl.visible_ratio = 1.0
	_update_face()
	_update_more()


func _end_inter_reveal() -> void:
	if not _inter_revealing:
		return
	_inter_revealing = false
	if _inter_tween:
		_inter_tween.kill()
	if is_instance_valid(_inter_label):
		_inter_label.visible_ratio = 1.0
	_update_face()
	_update_more()


## Click / Space / Enter during an interjection: finish the line, else the
## next line, else end it (back to IRIS).
func _advance_interjection() -> void:
	if _inter_revealing:
		_end_inter_reveal()
		return
	if _inter_i < _inter.size() - 1:
		_inter_i += 1
		_show_inter_line()
		return
	end_interjection()


## Ends the interjection at once; the zone shows IRIS again (same state as before).
func end_interjection() -> void:
	if not is_interjecting():
		return
	_inter_revealing = false
	if _inter_tween:
		_inter_tween.kill()
	_inter.clear()
	_inter_i = 0
	_inter_by = ""
	_clear_inter_box()
	_inter_box.visible = false
	_show_base()
	_apply_speaker()
	interjection_done.emit()


func _clear_inter_box() -> void:
	if _inter_label != null and is_instance_valid(_inter_label) and drop_label.is_valid():
		drop_label.call(_inter_label)
	_inter_label = null
	if _inter_box == null:
		return
	for c in _inter_box.get_children():
		_inter_box.remove_child(c)
		c.queue_free()


## The hint button: label (e.g. 「提示 · 20」), enabled, tooltip (the reason
## when disabled), accent colour.
func set_hint_state(text: String, enabled: bool, tip: String, accent: Color) -> void:
	if hint_button == null:
		return
	hint_button.text = text
	hint_button.disabled = not enabled
	hint_button.tooltip_text = tip
	# Main supplies investigation color; LYCORIS red is reserved for speech.
	var c := accent if enabled else UITheme.DISABLED
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		hint_button.add_theme_color_override(st, UITheme.active_ink(c) if st == "font_hover_color" else c)
	hint_button.add_theme_color_override("font_disabled_color", UITheme.DISABLED)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(accent, 0.12 if enabled else 0.0)
	sb.border_color = Color(accent, 0.75) if enabled else Color(UITheme.TEXT_DIM, 0.35)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 2
	var hv := sb.duplicate() as StyleBoxFlat
	hv.bg_color = Color(accent, 0.16)
	var down := sb.duplicate() as StyleBoxFlat
	down.bg_color = Color(accent, 0.22)
	down.border_color = accent
	for st2 in ["normal", "disabled"]:
		hint_button.add_theme_stylebox_override(st2, sb)
	hint_button.add_theme_stylebox_override("hover", hv)
	hint_button.add_theme_stylebox_override("pressed", down)
	hint_button.add_theme_stylebox_override("focus", UITheme._focus_box())


func _next_idle() -> void:
	_idle_line = idle.pick(chapter, mood) if idle != null else {}
	_show_idle(true)


## Idle display: the current quip (or QUIET_TEXT when quiet), dim.
func _show_idle(fade: bool) -> void:
	if _idle_label == null:
		return
	_idle_left = randf_range(IDLE_MIN, IDLE_MAX)
	if idle != null and not _idle_line.is_empty() and not idle.matches(_idle_line, chapter, mood):
		_idle_line = idle.pick(chapter, mood)
	_idle_label.text = QUIET_TEXT if quiet else String(_idle_line.get("text", ""))
	_update_face()
	if _current or _view_key >= 0 or is_interjecting():
		_idle_label.visible = false
		return
	_idle_label.visible = true
	if _idle_tween:
		_idle_tween.kill()
	var d := Motion.t(0.6)
	if fade and d > 0.0:
		_idle_label.modulate.a = 0.0
		_idle_tween = create_tween()
		_idle_tween.tween_property(_idle_label, "modulate:a", 1.0, d)
	else:
		_idle_label.modulate.a = 1.0


func _refresh_count() -> void:
	_history_btn.text = "%s · %d" % [tr("UI_THOUGHT_HISTORY_BTN"), entries.size()]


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
		st.theme_type_variation = UITheme.V_STAMP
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
		if sp != IRIS:
			lbl.add_theme_color_override("default_color", UITheme.TEXT.lerp(color(sp), 0.22))
		row.add_child(lbl)
		_history_labels.append(lbl)
		_history_list.add_child(row)
