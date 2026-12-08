class_name FileView
extends RefCounted
## Builds the Control tree that shows a FileDoc.
## `mk` is a Callable(rich: Dictionary, variation: StringName, align := "left") -> RichTextLabel
## supplied by the main screen: it creates a selectable label that takes part in
## clue marking (spans, highlighting, right-click / E).
## Capture anchors (CaptureRules.tag): the body text is "file.body" (lines =
## paragraphs), email header values "file.field:<key>", table cells
## "file.row:<n>" (n from 1); calendar events / day headers in CalendarView.

static func build(doc: Dictionary, mk: Callable) -> Control:
	match doc.type:
		"calendar":
			return CalendarView.new(doc, mk)
		"email":
			return _email(doc, mk)
		"table":
			return _table(doc, mk)
	return _text(doc, mk)


# ---------------------------------------------------------------- text

static func _text(doc: Dictionary, mk: Callable) -> Control:
	var l: RichTextLabel = mk.call(doc.body, UITheme.V_TEXT_MONO, "left")
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CaptureRules.tag(l, "file.body")
	return l


# ---------------------------------------------------------------- email

const EMAIL_LABELS := {"from": "寄件者", "to": "收件者", "cc": "副本", "date": "日期", "subject": "主旨"}

static func _email(doc: Dictionary, mk: Callable) -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := PanelContainer.new()
	head.theme_type_variation = UITheme.V_CARD
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 6)
	head.add_child(g)
	# subject first, in large type
	var order := ["subject", "from", "to", "cc", "date"]
	for key in order:
		for f in doc.fields:
			if f.key != key:
				continue
			var k := Label.new()
			k.theme_type_variation = UITheme.V_MONO_DIM
			k.text = EMAIL_LABELS.get(key, key)
			k.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
			g.add_child(k)
			var val: RichTextLabel = mk.call(f.rich, UITheme.V_TEXT_SMALL if key != "subject" else &"", "left")
			val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			CaptureRules.tag(val, "file.field:" + key)
			g.add_child(val)
	v.add_child(head)
	var body: RichTextLabel = mk.call(doc.body, &"", "left")
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	CaptureRules.tag(body, "file.body")
	v.add_child(body)
	return v


# ---------------------------------------------------------------- table

static func _table(doc: Dictionary, mk: Callable) -> Control:
	var cols: Array = doc.columns
	var n: int = maxi(1, cols.size())
	var g := GridContainer.new()
	g.columns = n
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_theme_constant_override("h_separation", 0)
	g.add_theme_constant_override("v_separation", 0)
	for i in n:
		var hp := PanelContainer.new()
		hp.theme_type_variation = UITheme.V_TABLE_HEAD
		hp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := Label.new()
		l.theme_type_variation = UITheme.V_MONO_DIM
		l.text = cols[i] if i < cols.size() else ""
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if doc.aligns[i] == "right":
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hp.add_child(l)
		g.add_child(hp)
	for ri in doc.rows.size():
		var row: Array = doc.rows[ri]
		for i in n:
			var cp := PanelContainer.new()
			cp.theme_type_variation = UITheme.V_TABLE_CELL
			cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var c: RichTextLabel = mk.call(row[i], UITheme.V_TEXT_SMALL, doc.aligns[i])
			c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cp.add_child(c)
			CaptureRules.tag(cp, "file.row:%d" % (ri + 1))
			g.add_child(cp)
	return g
