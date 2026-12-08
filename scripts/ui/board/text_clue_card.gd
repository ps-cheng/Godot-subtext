class_name TextClueCard
extends BoardCard
## kind "text" (default): an index card — typed source stamp (who), in-game
## time, and the clue text on ruled lines.

var source_label: Label
var time_label: Label
var title_label: Label
var _body: VBoxContainer


func _build(d: Dictionary) -> void:
	_body = VBoxContainer.new()
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_theme_constant_override("separation", 1)
	add_child(_body)
	source_label = _add_stamp(_body, String(d.get("who", "—")), BoardStyle.INK_STAMP)
	time_label = _ink_label(String(d.get("when", "")), UITheme.V_MONO_DIM, BoardStyle.INK_SOFT)
	time_label.visible = time_label.text != ""
	_body.add_child(time_label)
	title_label = _ink_label(String(d.get("title", "")), &"", BoardStyle.INK)
	title_label.add_theme_font_override("font", UITheme.sans(600))
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_label.max_lines_visible = 3
	title_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_child(title_label)


## Red header rule above the text, faint blue lines under each text line.
func _draw_paper(r: Rect2) -> void:
	if title_label == null:
		return
	var y0 := _body.position.y + title_label.position.y - 1.0
	draw_line(Vector2(4, y0), Vector2(r.size.x - 4, y0), BoardStyle.PAPER_RULE_RED, 1.0, true)
	var lh := maxf(title_label.get_line_height(), 12.0)
	var y := y0 + lh + 1.0
	while y < r.size.y - 6.0:
		draw_line(Vector2(4, y), Vector2(r.size.x - 4, y), BoardStyle.PAPER_RULE, 1.0, true)
		y += lh
