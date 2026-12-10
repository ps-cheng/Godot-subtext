class_name ImageClueCard
extends BoardCard
## kind "image": an instant photo — the picture, a hand caption (clue name) and
## the source line. Data: `image` = Texture2D or a res:// / user:// path.
## Used for photos, screenshots, regions selected on screen.

const PHOTO_RATIO := 0.62   # photo height / photo width

var photo: TextureRect
var caption_label: Label
var source_label: Label


func card_height(w: float) -> float:
	return _photo_h(w) + 92.0


func _photo_h(w: float) -> float:
	return roundf((w - PAD - (PORT_W + 2.0)) * PHOTO_RATIO)


func _paper_color() -> Color:
	return BoardStyle.PAPER_PHOTO


func _build(d: Dictionary) -> void:
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 3)
	add_child(v)
	photo = TextureRect.new()
	photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	photo.clip_contents = true
	photo.texture = load_texture(d.get("image", null))
	v.add_child(photo)
	caption_label = _ink_label(String(d.get("caption", d.get("title", ""))), &"", BoardStyle.INK)
	caption_label.add_theme_font_override("font", UITheme.sans(600))
	caption_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption_label.max_lines_visible = 2
	caption_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(caption_label)
	var src := String(d.get("who", "—"))
	if String(d.get("when", "")) != "":
		src += " · " + String(d.when)
	source_label = _ink_label(src, UITheme.V_MONO_DIM, BoardStyle.INK_STAMP)
	v.add_child(source_label)


func set_card_width(w: float) -> void:
	super.set_card_width(w)
	if photo != null:
		photo.custom_minimum_size = Vector2(0, _photo_h(w))


## Texture2D, or a path: imported resources load normally, plain image files
## (e.g. a screenshot saved under user://) are read directly.
static func load_texture(src: Variant) -> Texture2D:
	if src is Texture2D:
		return src
	if src is Image:
		return ImageTexture.create_from_image(src)
	var path := String(src) if src != null else ""
	if path == "":
		return null
	if ResourceLoader.exists(path):
		var r = load(path)
		if r is Texture2D:
			return r
	if FileAccess.file_exists(path):
		var img := Image.load_from_file(path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	push_warning("ImageClueCard: cannot load image '%s'" % path)
	return null


## Dark photo well behind the picture (and a placeholder cross if missing).
func _draw_paper(_r: Rect2) -> void:
	if photo == null:
		return
	var pr := Rect2(photo.position + photo.get_parent().position, photo.size)
	draw_rect(pr.grow(1.0), BoardStyle.PHOTO_WELL)
	if photo.texture == null:
		draw_line(pr.position, pr.end, Color(1, 1, 1, 0.12), 1.0, true)
		draw_line(Vector2(pr.position.x, pr.end.y), Vector2(pr.end.x, pr.position.y), Color(1, 1, 1, 0.12), 1.0, true)
