class_name CalendarView
extends VBoxContainer
## Week grid (Mon–Sun) with event blocks. Event text is a selectable,
## markable label created through `mk` (see FileView).

const HOUR_H := 46.0
const AXIS_W := 46.0
const COL_MIN_W := 96.0
const DAY_NAMES := ["一", "二", "三", "四", "五", "六", "日"]

var _doc: Dictionary
var _mk: Callable
var _weeks: Array = []     # unix midnight of each Monday, consecutive
var _week := 0
var _from_hour := 8
var _to_hour := 18
var _title: Label
var _prev: Button
var _next: Button
var _holder: VBoxContainer


func _init(doc: Dictionary, mk: Callable) -> void:
	_doc = doc
	_mk = mk
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)

	var lo := 24 * 60
	var hi := 0
	var mondays: Array = []
	for e in doc.events:
		lo = mini(lo, e.start)
		hi = maxi(hi, e.end)
		if not mondays.has(e.monday):
			mondays.append(e.monday)
	if doc.events.is_empty():
		lo = 9 * 60
		hi = 17 * 60
	mondays.sort()
	if mondays.size() > 0:
		var m: int = mondays[0]
		while m <= mondays.back():
			_weeks.append(m)
			m += 7 * 86400
	else:
		_weeks.append(0)
	_from_hour = maxi(0, int(floor(lo / 60.0)) - 1)
	_to_hour = mini(24, int(ceil(hi / 60.0)) + 1)
	if _to_hour - _from_hour < 8:
		_to_hour = mini(24, _from_hour + 8)

	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 10)
	_prev = Button.new()
	_prev.text = "‹"
	_prev.pressed.connect(func(): _go(-1))
	_title = Label.new()
	_title.theme_type_variation = UITheme.V_HEADING
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_next = Button.new()
	_next.text = "›"
	_next.pressed.connect(func(): _go(1))
	nav.add_child(_prev)
	nav.add_child(_title)
	nav.add_child(_next)
	add_child(nav)

	_holder = VBoxContainer.new()
	_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_holder)
	_show_week()


func _go(d: int) -> void:
	_week = clampi(_week + d, 0, _weeks.size() - 1)
	_show_week()


func _show_week() -> void:
	for c in _holder.get_children():
		_holder.remove_child(c)
		c.queue_free()
	var monday: int = _weeks[_week]
	_prev.disabled = _week == 0
	_next.disabled = _week >= _weeks.size() - 1
	_title.text = "%s – %s" % [FileDoc.md_of(monday), FileDoc.md_of(monday + 6 * 86400)] if monday != 0 else ""

	# scroll area: horizontal when the viewer is narrow
	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var grid := VBoxContainer.new()
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("separation", 0)
	sc.add_child(grid)

	# day header
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 0)
	var sp := Control.new()
	sp.custom_minimum_size = Vector2(AXIS_W, 0)
	head.add_child(sp)
	for i in 7:
		var p := PanelContainer.new()
		p.theme_type_variation = UITheme.V_CAL_HEAD
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p.custom_minimum_size = Vector2(COL_MIN_W, 0)
		var l := Label.new()
		l.theme_type_variation = UITheme.V_MONO
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.text = "%s  %s" % [DAY_NAMES[i], FileDoc.md_of(monday + i * 86400) if monday != 0 else ""]
		p.add_child(l)
		if monday != 0:
			CaptureRules.tag(p, "calendar:" + FileDoc.md_of(monday + i * 86400))   # capture anchor calendar:<M/D>
		head.add_child(p)
	grid.add_child(head)

	# body
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 0)
	var axis := _TimeAxis.new()
	axis.from_hour = _from_hour
	axis.to_hour = _to_hour
	body.add_child(axis)
	for i in 7:
		var col := _DayColumn.new()
		col.from_hour = _from_hour
		col.to_hour = _to_hour
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		body.add_child(col)
		var evs: Array = _doc.events.filter(func(e): return e.monday == monday and e.col == i)
		col.set_events(evs, _mk)
	grid.add_child(body)

	# vertical scrolling is done by the outer viewer; make the grid tall enough
	_holder.add_child(sc)
	sc.custom_minimum_size = Vector2(0, (_to_hour - _from_hour) * HOUR_H + 40)


# ---------------------------------------------------------------- parts

class _TimeAxis extends Control:
	var from_hour := 8
	var to_hour := 18

	func _init() -> void:
		custom_minimum_size = Vector2(CalendarView.AXIS_W, (to_hour - from_hour) * CalendarView.HOUR_H)

	func _ready() -> void:
		custom_minimum_size = Vector2(CalendarView.AXIS_W, (to_hour - from_hour) * CalendarView.HOUR_H)

	func _draw() -> void:
		var f := UITheme.mono()
		for h in range(from_hour, to_hour + 1):
			var y := (h - from_hour) * CalendarView.HOUR_H
			# FS_XS is the smallest size anywhere (was 2 px smaller: 11 px); STAMP: times are compared
			draw_string(f, Vector2(2, y + UITheme.FS_XS + 1), "%02d:00" % h, HORIZONTAL_ALIGNMENT_LEFT, CalendarView.AXIS_W - 4, UITheme.FS_XS, UITheme.STAMP)


class _DayColumn extends Control:
	var from_hour := 8
	var to_hour := 18
	var _items: Array = []   # {panel, start, end, lane, lanes}

	func _ready() -> void:
		custom_minimum_size = Vector2(CalendarView.COL_MIN_W, (to_hour - from_hour) * CalendarView.HOUR_H)

	func set_events(evs: Array, mk: Callable) -> void:
		custom_minimum_size = Vector2(CalendarView.COL_MIN_W, (to_hour - from_hour) * CalendarView.HOUR_H)
		evs = evs.duplicate()
		evs.sort_custom(func(a, b): return a.start < b.start)
		for i in evs.size():
			var e: Dictionary = evs[i]
			var used := {}
			var lanes := 1
			for j in i:
				if evs[j].end > e.start:
					used[evs[j].lane] = true
			var lane := 0
			while used.has(lane):
				lane += 1
			e["lane"] = lane
			for j in evs.size():
				if j != i and evs[j].start < e.end and evs[j].end > e.start:
					lanes = maxi(lanes, maxi(lane, int(evs[j].get("lane", 0))) + 1)
			var panel := PanelContainer.new()
			panel.theme_type_variation = UITheme.V_CAL_EVENT
			panel.clip_contents = true
			var rtl: RichTextLabel = mk.call(e.rich, UITheme.V_TEXT_SMALL, "left")
			rtl.fit_content = true
			rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var v := VBoxContainer.new()
			v.add_theme_constant_override("separation", 0)
			var time := Label.new()
			time.theme_type_variation = UITheme.V_STAMP
			time.text = "%02d:%02d" % [e.start / 60, e.start % 60]
			v.add_child(time)
			v.add_child(rtl)
			panel.add_child(v)
			add_child(panel)
			# capture anchor calendar:<M/D HH:MM>
			CaptureRules.tag(panel, "calendar:%d/%d %02d:%02d" % [e.month, e.day, e.start / 60, e.start % 60])
			panel.minimum_size_changed.connect(_layout)
			_items.append({"panel": panel, "start": e.start, "end": e.end, "lane": lane, "lanes": lanes})
		_layout()

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED:
			_layout()

	func _layout() -> void:
		for it in _items:
			var y: float = (it.start / 60.0 - from_hour) * CalendarView.HOUR_H
			var h: float = maxf((it.end - it.start) / 60.0 * CalendarView.HOUR_H, it.panel.get_combined_minimum_size().y + 2.0)
			var w: float = (size.x - 4.0) / it.lanes
			it.panel.position = Vector2(2 + it.lane * w, y + 1)
			it.panel.size = Vector2(w - 2, h - 2)

	func _draw() -> void:
		draw_line(Vector2(0, 0), Vector2(0, size.y), UITheme.LINE, 1.0)
		for h in range(from_hour, to_hour + 1):
			var y := (h - from_hour) * CalendarView.HOUR_H
			draw_line(Vector2(0, y), Vector2(size.x, y), UITheme.LINE, 1.0)
