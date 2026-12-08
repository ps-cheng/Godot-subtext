class_name BoardCards
extends RefCounted
## Card kinds of the inference board and the clue -> card data mapping.
##
## Every card gets a normalized data Dictionary:
##   {id, kind, title, desc, who, when, ...kind-specific keys}
## `kind` picks the card class from KINDS (default "text"; unknown -> "text").
## Where `kind` and the extra keys come from (later wins):
##   1. the clue definition  GameState.clue_def(id)        e.g. {kind: "image", image: "res://…"}
##   2. the clue's source    GameState.clue_sources[id].card  — for clues made at
##      runtime (a region selected on screen, a screenshot): add_clue(id,
##      {kind: "screen", who: …, when: …, card: {kind: "image", image: <Texture2D>}})
##
## Adding a kind: see docs/UI說明.md (推論板 → 新增卡片種類).

const KINDS := {
	"text": preload("res://scripts/ui/board/text_clue_card.gd"),
	"image": preload("res://scripts/ui/board/image_clue_card.gd"),
	"file": preload("res://scripts/ui/board/file_snippet_card.gd"),
	"hypothesis": preload("res://scripts/ui/board/hypothesis_card.gd"),
}
const DEFAULT_KIND := "text"
## Keys of a clue definition that are not passed through as card data.
const _DEF_KEYS := ["id", "name", "desc"]


static func has_kind(k: String) -> bool:
	return KINDS.has(k)


## A new, set-up card for the data (not yet in the tree).
static func create(d: Dictionary, width: float) -> BoardCard:
	var k := String(d.get("kind", DEFAULT_KIND))
	if not KINDS.has(k):
		push_warning("BoardCards: unknown card kind '%s' for '%s', using text" % [k, d.get("id", "")])
		k = DEFAULT_KIND
		d = d.duplicate()
		d.kind = k
	var c: BoardCard = KINDS[k].new()
	c.setup(d, width)
	return c


## The GameState autoload, looked up at runtime (so this class also compiles
## inside `-s` test scripts, where autoload names are not yet known).
static func _gs() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node("/root/GameState")


static func clue_data(id: String) -> Dictionary:
	var gs := _gs()
	var def: Dictionary = gs.clue_def(id)
	var src: Dictionary = gs.clue_sources.get(id, {})
	var d := {
		"id": id,
		"kind": DEFAULT_KIND,
		"title": String(def.get("name", id)),
		"desc": String(def.get("desc", "")),
		"who": String(src.get("who", "—")),
		"when": String(src.get("when", "")),
	}
	for k in def:
		if not _DEF_KEYS.has(k):
			d[k] = def[k]
	var over = src.get("card", {})
	if over is Dictionary:
		d.merge(over, true)
	return d


static func hypothesis_data(id: String) -> Dictionary:
	var def: Dictionary = _gs().hypothesis_def(id)
	var n: int = def.get("requires", []).size()
	return {
		"id": id,
		"kind": "hypothesis",
		"title": String(def.get("name", id)),
		"desc": String(def.get("desc", "")),
		"who": TranslationServer.translate("UI_BOARD_HYP"),
		"when": TranslationServer.translate("UI_BOARD_HYP_FROM") % n,
	}


## A typed / rubber-stamped label: mono XS text in a thin ink box.
static func stamp(text: String, ink: Color, bold := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ink, 0.06)
	sb.draw_center = true
	sb.border_color = Color(ink, 0.7)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(1)
	sb.content_margin_left = 5
	sb.content_margin_right = 5
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = text
	l.theme_type_variation = UITheme.V_MONO_DIM
	l.add_theme_color_override("font_color", ink)
	if bold:
		l.add_theme_font_override("font", UITheme.mono(UITheme.WEIGHT_BOLD))
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f: Font = UITheme.mono(UITheme.WEIGHT_BOLD if bold else UITheme.WEIGHT_REGULAR)
	p.set_meta("natural_w", ceilf(f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UITheme.FS_XS).x) + 2.0)
	p.add_child(l)
	return p


## Shrink-wraps a stamp to its text, but never wider than max_w (then "…").
static func fit_stamp(p: PanelContainer, max_w: float) -> void:
	if p == null or p.get_child_count() == 0:
		return
	var l: Label = p.get_child(0)
	l.custom_minimum_size.x = minf(float(p.get_meta("natural_w", 40.0)), maxf(max_w - 10.0, 20.0))
