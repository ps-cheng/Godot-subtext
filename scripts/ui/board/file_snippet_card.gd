class_name FileSnippetCard
extends BoardCard
## kind "file": a torn-off printout — file name stamp, clue name and a few
## lines of the file in monospace. Data: `snippet` (falls back to desc).

var source_label: Label
var title_label: Label
var snippet_label: Label


func card_height(_w: float) -> float:
	return BASE_H + 24.0


func _paper_color() -> Color:
	return BoardStyle.PAPER_PRINT


func _build(d: Dictionary) -> void:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 2)
	add_child(v)
	var who := String(d.get("who", "—"))
	if String(d.get("when", "")) != "":
		who += " · " + String(d.when)
	source_label = _add_stamp(v, who, BoardStyle.INK_STAMP)
	title_label = _ink_label(String(d.get("title", "")), &"", BoardStyle.INK)
	title_label.add_theme_font_override("font", UITheme.sans(600))
	v.add_child(title_label)
	snippet_label = _ink_label(String(d.get("snippet", d.get("desc", ""))), UITheme.V_MONO, BoardStyle.INK_SOFT)
	snippet_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	snippet_label.max_lines_visible = 3
	snippet_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(snippet_label)


## Tractor-feed holes down the left edge.
func _draw_paper(r: Rect2) -> void:
	var y := 14.0
	while y < r.size.y - 4.0:
		draw_circle(Vector2(5.0, y), 1.8, Color(0, 0, 0, 0.35), true, -1.0, true)
		y += 12.0
