class_name HypothesisCard
extends BoardCard
## kind "hypothesis": a formed inference — a manila sheet with a red frame and
## a red 推論 stamp, the conclusion, and how many clues it rests on.

var stamp_label: Label
var title_label: Label
var from_label: Label


func _paper_color() -> Color:
	return BoardStyle.PAPER_HYP


func _build(d: Dictionary) -> void:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	stamp_label = _add_stamp(v, String(d.get("who", "")), BoardStyle.INK_RED, true)
	title_label = _ink_label(String(d.get("title", "")), &"", BoardStyle.INK)
	title_label.add_theme_font_override("font", UITheme.narrative(800, 1))   # a conclusion: narrative title
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.max_lines_visible = 3
	title_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(title_label)
	from_label = _ink_label(String(d.get("when", "")), UITheme.V_MONO_DIM, BoardStyle.INK_SOFT)
	v.add_child(from_label)


## Red frame just inside the edge.
func _draw_paper(r: Rect2) -> void:
	draw_rect(r.grow(-4.0), Color(BoardStyle.INK_RED, 0.75), false, 1.5, true)
