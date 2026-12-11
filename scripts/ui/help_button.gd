class_name HelpButton
extends Button
## LYCORIS's 「助手」 button: small, square-cornered, filled with the LYCORIS
## accent so it stands out from the cold inspector. The spider-lily mark sits
## left of the label (drawn in the label's ink); the label carries the cost
## (「助手 · 20」). Styled by UITheme.V_HELP (its content_margin_left leaves
## room for the mark). Wide: right end of the inspector's 「檢視」 row; narrow:
## right end of the header button row. The full description is the tooltip.

const ICON_PX := 16.0
const INSET := 8.0


func _ready() -> void:
	theme_type_variation = UITheme.V_HELP
	focus_mode = Control.FOCUS_ALL
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_entered.connect(queue_redraw)
	mouse_exited.connect(queue_redraw)


func _draw() -> void:
	var col := UITheme.help_ink(disabled)
	LycorisMark.paint(self, Vector2(INSET + ICON_PX * 0.5, size.y * 0.5), ICON_PX * 0.5, col)
