class_name UITheme
extends RefCounted
## Central palette + theme. Change colors and fonts here.

const BG := Color("0c0e11")
const PANEL := Color("13161b")
const PANEL_2 := Color("1a1e24")
const LINE := Color("262b33")
const TEXT := Color("c9ced6")
const TEXT_DIM := Color("6b7480")
const ACCENT := Color("6fd3e0")      # IRIS / cold cyan
const ACCENT_DIM := Color("2c5a61")
const WARN := Color("e05a5a")
const PERM := Color("e0c36f")       # permission-unlocked options
const HUMAN_BUBBLE := Color("1d2128")
const AI_BUBBLE := Color("10272b")
const CLUE_BG := Color("6fd3e0", 0.22)
const CLUE_FG := Color("bff3fa")

const FONT_NAMES := ["Noto Sans TC", "Microsoft JhengHei UI", "Microsoft JhengHei", "PingFang TC", "Noto Sans CJK TC", "sans-serif"]
const MONO_NAMES := ["JetBrains Mono", "Consolas", "Cascadia Mono", "Noto Sans Mono CJK TC", "monospace"]


static func font() -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(FONT_NAMES)
	return f


static func mono() -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(MONO_NAMES)
	return f


static func box(bg: Color, radius := 6, border := Color(0, 0, 0, 0), pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0:
		s.border_color = border
		s.set_border_width_all(1)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	return s


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = 15

	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_color("selection_color", "RichTextLabel", Color(ACCENT, 0.35))

	t.set_stylebox("panel", "PanelContainer", box(PANEL, 0, Color(0, 0, 0, 0), 14))
	t.set_stylebox("panel", "Panel", box(PANEL, 0))

	t.set_stylebox("normal", "Button", box(PANEL_2, 4, LINE, 10))
	t.set_stylebox("hover", "Button", box(Color("20262e"), 4, ACCENT_DIM, 10))
	t.set_stylebox("pressed", "Button", box(ACCENT_DIM, 4, ACCENT, 10))
	t.set_stylebox("disabled", "Button", box(PANEL, 4, LINE, 10))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", TEXT_DIM)

	var bar_bg := box(PANEL_2, 2, Color(0, 0, 0, 0), 0)
	var bar_fg := box(ACCENT, 2, Color(0, 0, 0, 0), 0)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fg)
	t.set_font_size("font_size", "ProgressBar", 1)
	t.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))

	var sep := StyleBoxLine.new()
	sep.color = LINE
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 12)
	return t
