class_name ToolTile
extends Button
## A compact tool button for the inspector's tool row (標記 / 擷取 / 推論板):
## a line glyph (Glyph) top-left, the shortcut key top-right, a short label
## below. Styled by UITheme.V_TOOL (its content_margin_top leaves room for the
## glyph). The full description goes in tooltip_text.

const ICON_PX := 16.0
const INSET := 9.0

@export var glyph := "mark":
	set(v):
		glyph = v
		queue_redraw()
@export var key_hint := "":
	set(v):
		key_hint = v
		queue_redraw()


func _ready() -> void:
	theme_type_variation = UITheme.V_TOOL
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var dm := get_draw_mode()
	var hot := dm == DRAW_HOVER or dm == DRAW_PRESSED or dm == DRAW_HOVER_PRESSED
	var c := UITheme.ACCENT if hot else Color(UITheme.ACCENT, 0.75).lerp(UITheme.TEXT, 0.35)
	if disabled:
		c = UITheme.TEXT_DIM
	Glyph.paint(self, glyph, Rect2(INSET, INSET - 1.0, ICON_PX, ICON_PX), c)
	if key_hint != "":
		var f := UITheme.mono()
		var fs := UITheme.FS_XS
		var w := f.get_string_size(key_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y := INSET - 1.0 + (ICON_PX + f.get_ascent(fs) - f.get_descent(fs)) * 0.5
		draw_string(f, Vector2(size.x - INSET - w, y), key_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UITheme.TEXT_DIM, 0.9 if hot else 0.7))
