class_name Avatar
extends Control
## Round avatar with an initial. Color comes from the character id (stable) or
## an explicit `color` option. In `ghost` mode (e.g. a deceased employee's
## account that is still "online") it is desaturated; it only FLICKERS when
## `flicker` is on (the header avatar), never in the sidebar.
## `presence` ("online"|"idle"|"dnd"|"offline"|"") draws the status dot.

var initial := "?"
var base_color := UITheme.ACCENT_DIM
var ghost := false
var flicker := false:       # animate the ghost look (header only)
	set(v):
		flicker = v
		_sync_process()
var presence := "":         # "" = no dot
	set(v):
		if v != presence:
			presence = v
			queue_redraw()
var diameter := 44.0:
	set(v):
		diameter = v
		custom_minimum_size = Vector2(v, v)
		queue_redraw()

var _t := 0.0
var _next_glitch := 2.0
var _glitch := 0.0
var _glitch_dx := 0.0


func _ready() -> void:
	# Godot turns _process on by itself when a script defines it; undo that for
	# every avatar that is not an animated ghost (this was the sidebar flicker).
	_sync_process()


func _sync_process() -> void:
	var on := ghost and flicker and not Prefs.reduce_motion
	set_process(on)
	if not on:
		_glitch = 0.0
		_glitch_dx = 0.0
		self_modulate = Color.WHITE
		queue_redraw()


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
	_sync_process()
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
	if Prefs.reduce_motion:
		_sync_process()
		return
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
	if presence != "":
		var dr := maxf(4.5, diameter * 0.15)
		var dp := Vector2(c.x + r * 0.72, c.y + r * 0.72)
		draw_circle(dp, dr + 2.0, UITheme.PANEL_2)
		draw_circle(dp, dr, UITheme.presence_color(presence))
		# shape cue besides colour: dnd = bar, offline = hollow, idle = notch
		match presence:
			"dnd":
				draw_rect(Rect2(dp.x - dr * 0.55, dp.y - dr * 0.16, dr * 1.1, dr * 0.32), UITheme.PANEL_2)
			"offline":
				draw_circle(dp, dr * 0.45, UITheme.PANEL_2)
			"idle":
				draw_circle(dp + Vector2(-dr * 0.35, -dr * 0.35), dr * 0.5, UITheme.PANEL_2)
