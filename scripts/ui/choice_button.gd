class_name ChoiceButton
extends Button
## One choice: a DRAFT decision the player has not sent yet — not an IRIS
## output. Looks like a button (outline, raised fill, hover / pressed states,
## the whole box is the click area), sans text (IRIS's sent outputs are mono
## console blocks with a cyan rule), the Token cost in a fixed right-hand
## column 「11 Token」 (UITheme.CHOICE_COST_W; free choices leave it empty).
## Marker shapes stay as before: ◆ paper/amber = deduction, ■ gold +
## （權限名） = unlocked by a permission. Nothing says which choice is "right".
## An option unlocked by a hypothesis shows 「由推論解鎖：<名稱>」 on top the
## first time it appears (main.gd decides; unlock_tag).
## Style: UITheme.V_CANDIDATE (+ V_CHOICE_COST, V_CHOICE_TAG).

## Extra top padding when the unlock tag line is shown.
const TAG_H := 20.0

var cost := 0
var cost_label: Label
var tag_label: Label
var _marker_role := ""


## text: the option text with its marker / permission suffix already applied.
## marker: semantic font colour (◆ investigation / ■ permission) or null. unlock_tag: "" = none.
func setup(text_: String, cost_: int, affordable: bool, marker = null, unlock_tag := "") -> void:
	cost = cost_
	theme_type_variation = UITheme.V_CANDIDATE
	text = text_
	alignment = HORIZONTAL_ALIGNMENT_LEFT
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	disabled = not affordable
	if not affordable:
		tooltip_text = "Token 不足：需要 %d Token。" % cost
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	if marker != null:
		_marker_role = "INVESTIGATION" if marker == UITheme.INVESTIGATION else "PERM"
		add_theme_color_override("font_color", marker)
		add_theme_color_override("font_hover_color", UITheme.active_ink(marker))
		add_theme_color_override("font_pressed_color", UITheme.active_ink(marker))
	if cost > 0:
		cost_label = Label.new()
		cost_label.name = "Cost"
		cost_label.theme_type_variation = UITheme.V_CHOICE_COST
		cost_label.text = tr("UI_CHOICE_COST") % cost
		cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cost_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cost_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cost_label.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
		cost_label.offset_left = -float(UITheme.CHOICE_COST_W)
		cost_label.offset_right = -12.0
		if not affordable:
			cost_label.add_theme_color_override("font_color", UITheme.WARN)
		add_child(cost_label)
	if unlock_tag != "":
		tag_label = Label.new()
		tag_label.name = "UnlockTag"
		tag_label.theme_type_variation = UITheme.V_CHOICE_TAG
		tag_label.text = unlock_tag
		tag_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tag_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		tag_label.clip_text = true
		tag_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
		tag_label.offset_left = 16.0
		tag_label.offset_right = -float(UITheme.CHOICE_COST_W)
		tag_label.offset_top = 6.0
		add_child(tag_label)
		# room for the tag line on top, in every state
		for st in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			var sb: StyleBox = get_theme_stylebox(st, UITheme.V_CANDIDATE)
			if sb == null:
				continue
			sb = sb.duplicate()
			sb.content_margin_top += TAG_H
			add_theme_stylebox_override(st, sb)
		if cost_label != null:
			cost_label.offset_top = TAG_H


func refresh_palette() -> void:
	if _marker_role != "":
		var marker := UITheme.resolve(_marker_role)
		add_theme_color_override("font_color", marker)
		add_theme_color_override("font_hover_color", UITheme.active_ink(marker))
		add_theme_color_override("font_pressed_color", UITheme.active_ink(marker))
	if disabled and cost_label != null:
		cost_label.add_theme_color_override("font_color", UITheme.DANGER)
	if tag_label != null:
		for state in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
			# Read the new shared theme, not our old component override.
			remove_theme_stylebox_override(state)
			var sb := get_theme_stylebox(state, UITheme.V_CANDIDATE).duplicate() as StyleBox
			sb.content_margin_top += TAG_H
			add_theme_stylebox_override(state, sb)


func cost_text() -> String:
	return cost_label.text if cost_label != null else ""


func tag_text() -> String:
	return tag_label.text if tag_label != null else ""
