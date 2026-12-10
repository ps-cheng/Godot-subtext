class_name BrandLogo
extends HBoxContainer
## Top-left brand: the logo mark (BrandMark, vector aperture) + the wordmark
## 「IRIS」 (heavy, letter-spaced) with a small 「v2」 badge, and at WIDE the
## subtitle 「維序醫療 內部助理」. NARROW (72 px sidebar): the mark only,
## centred. See docs/UI說明.md「Logo」.
## Swappable art: if assets/brand/logo.svg or logo.png exists, it replaces
## the drawn mark (the wordmark stays).

const LOGO_FILES := ["res://assets/brand/logo.svg", "res://assets/brand/logo.png"]
## Mark size (logical px) per Layout (WIDE, MEDIUM, NARROW).
const MARK_SIZE := [30, 28, 34]

var mark: Control              # BrandMark, or a TextureRect with the logo file
var wordmark: Label            # 「IRIS」
var badge: PanelContainer      # 「v2」
var subtitle: Label            # 「維序醫療 內部助理」 (WIDE only)
var _text_box: VBoxContainer
var _mode := -1


func _ready() -> void:
	if mark != null:
		return
	name = "Brand"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 10)
	alignment = BoxContainer.ALIGNMENT_BEGIN
	var tex := logo_texture()
	if tex != null:
		var tr_ := TextureRect.new()
		tr_.texture = tex
		tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark = tr_
	else:
		var m := BrandMark.new()
		m.color = UITheme.ACCENT
		mark = m
	mark.name = "Mark"
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_child(mark)

	_text_box = VBoxContainer.new()
	_text_box.name = "Wordmark"
	_text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_text_box.add_theme_constant_override("separation", -1)
	add_child(_text_box)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", 7)
	_text_box.add_child(row)
	wordmark = Label.new()
	wordmark.text = "IRIS"
	wordmark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wordmark.add_theme_font_override("font", UITheme.narrative(800, 4))
	wordmark.add_theme_font_size_override("font_size", UITheme.FS_L)
	wordmark.add_theme_color_override("font_color", UITheme.ACCENT)
	wordmark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(wordmark)
	badge = PanelContainer.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(UITheme.ACCENT_DIM, 0.45)
	sb.border_color = Color(UITheme.ACCENT, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 0
	sb.content_margin_bottom = 1
	badge.add_theme_stylebox_override("panel", sb)
	var v := Label.new()
	v.text = "v2"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_font_override("font", UITheme.mono(UITheme.WEIGHT_BOLD))
	v.add_theme_font_size_override("font_size", UITheme.FS_XS)   # 13 px: the minimum text size
	v.add_theme_color_override("font_color", UITheme.ACCENT)
	badge.add_child(v)
	row.add_child(badge)
	subtitle = Label.new()
	subtitle.text = tr("UI_BRAND_SUB")
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.theme_type_variation = UITheme.V_CAPTION
	subtitle.add_theme_font_override("font", UITheme.narrative(500, 1))
	_text_box.add_child(subtitle)
	refresh_palette()
	set_mode(UITheme.Layout.WIDE)


func refresh_palette() -> void:
	if mark is BrandMark:
		mark.color = UITheme.ACCENT
	wordmark.add_theme_color_override("font_color", UITheme.ACCENT)
	badge.get_child(0).add_theme_color_override("font_color", UITheme.ACCENT)
	var sb := badge.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	sb.bg_color = UITheme.PANEL
	sb.border_color = Color(UITheme.ACCENT, 0.55)
	sb.set_corner_radius_all(UITheme.finish("radius") / 2)
	badge.add_theme_stylebox_override("panel", sb)
	subtitle.add_theme_color_override("font_color", UITheme.BRAND)


## The swappable logo file (svg first, then png), or null.
static func logo_texture() -> Texture2D:
	for p in LOGO_FILES:
		if ResourceLoader.exists(p):
			var t = load(p)
			if t is Texture2D:
				return t
	return null


## Layout: NARROW = mark only (centred); WIDE adds the subtitle.
func set_mode(mode: int) -> void:
	if mark == null:
		_ready()
	_mode = mode
	var narrow := mode == UITheme.Layout.NARROW
	var s: int = MARK_SIZE[clampi(mode, 0, MARK_SIZE.size() - 1)]
	mark.custom_minimum_size = Vector2(s, s)
	_text_box.visible = not narrow
	subtitle.visible = mode == UITheme.Layout.WIDE
	alignment = BoxContainer.ALIGNMENT_CENTER if narrow else BoxContainer.ALIGNMENT_BEGIN
	tooltip_text = "IRIS v2　%s" % tr("UI_BRAND_SUB") if narrow else ""
	mouse_filter = Control.MOUSE_FILTER_PASS if narrow else Control.MOUSE_FILTER_IGNORE


func mode() -> int:
	return _mode
