class_name Avatar
extends Control
## Round avatar with an initial. Color comes from the character id (stable) or
## an explicit `color` option. In `ghost` mode (e.g. a deceased employee's
## account that is still "online") it is desaturated and subtly flickers.

var initial := "?"
var base_color := UITheme.ACCENT_DIM
var ghost := false
var show_dot := false
var diameter := 44.0:
	set(v):
		diameter = v
		custom_minimum_size = Vector2(v, v)
		queue_redraw()

var _t := 0.0
var _next_glitch := 2.0
var _glitch := 0.0
var _glitch_dx := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	custom_minimum_size = Vector2(diameter, diameter)


## ch: character dict {id, name, opts:{ghost?, color?}}.
func setup(ch: Dictionary, size_px: float = -1.0) -> void:
	var nm: String = ch.get("name", "?")
	initial = initial_of(nm)
	var opts: Dictionary = ch.get("opts", {})
	ghost = opts.has("ghost")
	if opts.has("color") and String(opts.color).is_valid_html_color():
		base_color = Color(String(opts.color))
	else:
		base_color = color_for(String(ch.get("id", nm)))
	if size_px > 0:
		diameter = size_px
	set_process(ghost)
	if not ghost:
		self_modulate = Color.WHITE
	queue_redraw()


static func initial_of(nm: String) -> String:
	nm = nm.strip_edges()
	if nm == "":
		return "?"
	var c := nm.substr(0, 1)
	return c.to_upper()


static func color_for(id: String) -> Color:
	return UITheme.AVATAR_COLORS[absi(id.hash()) % UITheme.AVATAR_COLORS.size()]


func _process(delta: float) -> void:
	_t += delta
	var a := 0.82 + 0.06 * sin(_t * 2.3)
	if _glitch > 0.0:
		_glitch -= delta
		a = randf_range(0.25, 0.6)
		if _glitch <= 0.0:
			_glitch_dx = 0.0
	elif _t >= _next_glitch:
		_glitch = randf_range(0.06, 0.16)
		_glitch_dx = randf_range(-2.5, 2.5)
		_next_glitch = _t + randf_range(1.8, 5.0)
	self_modulate.a = a
	queue_redraw()


func _draw() -> void:
	var r := diameter * 0.5
	var c := Vector2(size.x * 0.5 + _glitch_dx, size.y * 0.5)
	var fill := base_color
	var fg := Color(1, 1, 1, 0.92)
	if ghost:
		fill = UITheme.GHOST_GREY
		fg = Color(1, 1, 1, 0.55)
	draw_circle(c, r, fill)
	if ghost:
		# dashed ring: the account is "there" but not really
		var n := 14
		for i in n:
			var a0 := TAU * i / n
			draw_arc(c, r - 0.5, a0, a0 + TAU / n * 0.55, 6, Color(1, 1, 1, 0.25), 1.5, true)
	else:
		draw_arc(c, r - 0.5, 0, TAU, 40, Color(1, 1, 1, 0.12), 1.0, true)
	var font := UITheme.sans(UITheme.WEIGHT_BOLD)
	var fs := int(round(diameter * 0.42))
	var asc := font.get_ascent(fs)
	var desc := font.get_descent(fs)
	draw_string(font, Vector2(c.x - r, c.y + (asc - desc) * 0.5), initial, HORIZONTAL_ALIGNMENT_CENTER, diameter, fs, fg)
	if show_dot:
		var dp := Vector2(size.x * 0.5 + r * 0.72, size.y * 0.5 + r * 0.72)
		draw_circle(dp, maxf(4.0, diameter * 0.12) + 2.0, UITheme.PANEL_2)
		draw_circle(dp, maxf(4.0, diameter * 0.12), UITheme.ACCENT)
