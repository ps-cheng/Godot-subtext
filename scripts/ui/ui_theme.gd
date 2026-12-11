class_name UITheme
extends RefCounted
## Central palette, fonts, font-size scale, responsive breakpoints and theme.
## Change colors, fonts and sizes HERE. See docs/UI說明.md.

# ---------------------------------------------------------------- palette

## Layer 1: material swatches, columns = 花漾 / 夜班 / 橘印.
## Layer 2: semantic roles. Layer 3: component finishes in build().
## These replace the rejected corporate/neon/archive palettes, not aliases.
const PALETTE_IDS := ["bloom", "nightshift", "risograph"]
const PALETTE_NAMES := ["花漾服務台", "夜班遊樂場", "橘印調查局"]
const DEFAULT_PALETTE := "bloom"
const PRIMITIVES := {
	"canvas": ["fff7e6", "241c38", "fff1d8"],
	"case_inset": ["f3eaff", "312744", "f7d9b0"],
	"case_soft": ["efe0ff", "3d2d53", "ffe8bd"],
	"case_left": ["bca0e9", "4d286a", "edbb82"],
	"case_right": ["a7ddc8", "1e484b", "f3d478"],
	"identity": ["ffd266", "543b6c", "f2b69b"],
	"section": ["d4eee0", "295357", "ffe3a0"],
	"control": ["fffcf4", "543d6b", "fff9eb"],
	"control_hover": ["fff2bd", "604575", "ffe8bd"],
	"control_well": ["e2d2f4", "37254e", "e9b77c"],
	"edge": ["79678d", "b397d2", "9b7051"],
	"hairline": ["a18cb6", "87659f", "bb8c61"],
	"ink": ["2e253d", "fff6e5", "352921"],
	"ink_secondary": ["483750", "d7cce9", "554437"],
	"ink_stamp": ["3e2f48", "eadfcf", "49382d"],
	"human": ["fffcf4", "533b50", "fff9eb"],
	"iris_ink": ["46267b", "d7ff85", "244f57"],
	"iris_well": ["d9ede5", "21464a", "d5e4d4"],
	"iris_stage": ["d1bcf6", "492783", "f6c58f"],
	"iris_edge": ["8872aa", "92ad58", "61827a"],
	"company_ink": ["712130", "ffbe9f", "813429"],
	"detective_ink": ["154e46", "f7d37e", "225344"],
	"detective_well": ["cbe3cb", "493c32", "d3dfbc"],
	"focus_ink": ["a11d75", "f8bdff", "86245b"],
	"selection_ink": ["2b5988", "9edfff", "275c89"],
	"success_ink": ["205332", "a5e4b3", "2c5431"],
	"warning_ink": ["63460f", "ffe18d", "68430d"],
	"danger_ink": ["8c2436", "ffb8b4", "872832"],
	"disabled_ink": ["503d59", "c6b8d3", "574536"],
	"lycoris_ink": ["942341", "ffabc5", "8c2440"],
	"lycoris_stage": ["ffd9dc", "582944", "f8cebd"],
}
const ROLES := {
	"BG": "canvas", "SURFACE": "canvas", "PANEL": "case_inset", "PANEL_2": "case_soft",
	"SESSION_RAIL": "case_left", "INSPECTOR_RAIL": "case_right", "HEADER": "identity",
	"SECTION_BAND": "section", "RAISED": "control", "RAISED_HI": "control_hover",
	"TRAY": "control_well", "FRAME": "edge", "LINE": "hairline",
	"TEXT": "ink", "TEXT_DIM": "ink_secondary", "STAMP": "ink_stamp",
	"ACCENT": "iris_ink", "ACCENT_DIM": "iris_edge", "AI_BUBBLE": "iris_well",
	"REASONING": "iris_stage", "HUMAN_BUBBLE": "human",
	"BRAND": "company_ink", "INVESTIGATION": "detective_ink", "INVESTIGATION_BG": "detective_well",
	"FOCUS": "focus_ink", "SELECTION": "selection_ink", "SUCCESS": "success_ink",
	"WARNING": "warning_ink", "DANGER": "danger_ink", "DISABLED": "disabled_ink",
	"LYCORIS": "lycoris_ink", "LYCORIS_BG": "lycoris_stage", "PERM": "warning_ink", "WARN": "danger_ink",
	"CLUE_FG": "detective_ink", "CLUE_BG": "detective_well",
}
## Finishes change silhouette, edge rhythm and physical depth, not layout.
const FINISHES := {
	"bloom": {"radius": 12, "bubble": 14, "edge": 2, "depth": 3, "kind": "enamel"},
	"nightshift": {"radius": 0, "bubble": 3, "edge": 1, "depth": 2, "kind": "arcade"},
	"risograph": {"radius": 2, "bubble": 2, "edge": 1, "depth": 0, "kind": "print"},
}

static func finish(key: String) -> Variant:
	return FINISHES[palette_id][key]

static func is_light() -> bool:
	return palette_id != "nightshift"

## State emphasis must darken ink on light surfaces, not wash it to white.
static func active_ink(c: Color) -> Color:
	return c.darkened(0.12) if is_light() else c.lightened(0.12)
static var palette_id := DEFAULT_PALETTE

static func resolve(role: String, palette := "") -> Color:
	assert(ROLES.has(role), "Unknown semantic color: " + role)
	var index := PALETTE_IDS.find(palette_id if palette == "" else palette)
	assert(index >= 0, "Unknown palette: " + palette)
	return Color(PRIMITIVES[ROLES[role]][index])

static func set_palette(id: String) -> void:
	palette_id = id if PALETTE_IDS.has(id) else DEFAULT_PALETTE

static func palette_name() -> String:
	return PALETTE_NAMES[PALETTE_IDS.find(palette_id)]

# Compatibility names are semantic getters, never cached colors. ACCENT is
# exclusively IRIS; new components should name BRAND / INVESTIGATION / states.
static var BG: Color:
	get: return resolve("BG")
static var PANEL: Color:
	get: return resolve("PANEL")
static var PANEL_2: Color:
	get: return resolve("PANEL_2")
static var LINE: Color:
	get: return resolve("LINE")
static var TEXT: Color:
	get: return resolve("TEXT")
static var TEXT_DIM: Color:
	get: return resolve("TEXT_DIM")
static var STAMP: Color:
	get: return resolve("STAMP")
static var ACCENT: Color:
	get: return resolve("ACCENT")
static var ACCENT_DIM: Color:
	get: return resolve("ACCENT_DIM")
static var WARN: Color:
	get: return resolve("DANGER")
static var PERM: Color:
	get: return resolve("PERM")
static var HUMAN_BUBBLE: Color:
	get: return resolve("HUMAN_BUBBLE")
static var AI_BUBBLE: Color:
	get: return resolve("AI_BUBBLE")
static var CLUE_BG: Color:
	get: return resolve("CLUE_BG")
static var CLUE_FG: Color:
	get: return resolve("CLUE_FG")
static var SURFACE: Color:
	get: return resolve("SURFACE")
static var SESSION_RAIL: Color:
	get: return resolve("SESSION_RAIL")
static var INSPECTOR_RAIL: Color:
	get: return resolve("INSPECTOR_RAIL")
static var HEADER: Color:
	get: return resolve("HEADER")
static var REASONING: Color:
	get: return resolve("REASONING")
static var FRAME: Color:
	get: return resolve("FRAME")
static var SECTION_BAND: Color:
	get: return resolve("SECTION_BAND")
static var RAISED: Color:
	get: return resolve("RAISED")
static var RAISED_HI: Color:
	get: return resolve("RAISED_HI")
static var TRAY: Color:
	get: return resolve("TRAY")
static var BRAND: Color:
	get: return resolve("BRAND")
static var INVESTIGATION: Color:
	get: return resolve("INVESTIGATION")
static var INVESTIGATION_BG: Color:
	get: return resolve("INVESTIGATION_BG")
static var FOCUS: Color:
	get: return resolve("FOCUS")
static var SELECTION: Color:
	get: return resolve("SELECTION")
static var SUCCESS: Color:
	get: return resolve("SUCCESS")
static var WARNING: Color:
	get: return resolve("WARNING")
static var DANGER: Color:
	get: return resolve("DANGER")
static var DISABLED: Color:
	get: return resolve("DISABLED")
static var LYCORIS: Color:
	get: return resolve("LYCORIS")

# Achromatic rendering primitives (not theme roles): opacity is component-owned.
const INK := Color.BLACK
const LIGHT := Color.WHITE
const CLEAR := Color.TRANSPARENT
const COLUMN_SEAM := 6                       # dark physical gap, not another border
const CHAT_PAD := 14
const SCROLL_LANE := 12                      # stable clearance, even before overflow

## Avatar fill colors, picked per character id (stable). A character can
## override with `color=#rrggbb` in @character options.
const AVATAR_COLORS := [
	Color("3d7f8c"), Color("8c6a3d"), Color("6e4f8c"), Color("4f8c62"),
	Color("8c4f5e"), Color("4f66a0"), Color("8c8a3d"),
]
const GHOST_GREY := Color("55595f")  # "deceased / disabled" account look

## Presence dot colors (Discord-like). States: online, idle, dnd, offline.
const PRESENCE_ONLINE := Color("4cc38a")   # green
const PRESENCE_IDLE := Color("e0b84a")     # yellow
const PRESENCE_DND := Color("e05a5a")      # red
const PRESENCE_OFFLINE := Color("6b7480")  # grey


static func presence_color(state: String) -> Color:
	match state:
		"online":
			return PRESENCE_ONLINE
		"idle":
			return PRESENCE_IDLE
		"dnd":
			return PRESENCE_DND
		_:
			return PRESENCE_OFFLINE

## Presence DOTS retain their fixed familiar colors. Status TEXT is brighter
## on equipment rails; the written status/shape continues to carry meaning.
static func presence_text_color(state: String) -> Color:
	match state:
		"online": return SUCCESS
		"idle": return WARNING
		"dnd": return DANGER
		_: return STAMP


# ---------------------------------------------------------------- fonts
# ONE place for fonts. To swap a font: drop the file into assets/fonts/ and
# change the path below (or just overwrite the file). If a file is missing or
# not imported, the SystemFont fallback list is used instead.

const FONT_SANS_PATH := "res://assets/fonts/NotoSansTC-VF.ttf"
const FONT_MONO_PATH := "res://assets/fonts/JetBrainsMono-VF.ttf"
const SYSTEM_SANS := ["Noto Sans TC", "Microsoft JhengHei UI", "Microsoft JhengHei", "PingFang TC", "Noto Sans CJK TC", "sans-serif"]
const SYSTEM_MONO := ["JetBrains Mono", "Consolas", "Cascadia Mono", "Noto Sans Mono CJK TC", "monospace"]
## Variable-font weights (ignored by static fonts).
const WEIGHT_REGULAR := 400
const WEIGHT_BOLD := 700
const WGHT_TAG := 0x77676874  # OpenType axis tag "wght"

static var _font_cache := {}


static func sans(weight := WEIGHT_REGULAR) -> Font:
	return _make_font("sans", weight)


static func mono(weight := WEIGHT_REGULAR) -> Font:
	return _make_font("mono", weight)


## Narrative title font: the body sans (no new typeface), heavier and with
## extra letter spacing (px per glyph) — chapter titles, the current question,
## conclusions. See V_NARRATIVE / V_NARRATIVE_XL.
static func narrative(weight := 800, spacing := 2) -> Font:
	var key := "narr_%d_%d" % [weight, spacing]
	if _font_cache.has(key):
		return _font_cache[key]
	# a copy of the weighted sans (same file, axes and fallbacks) + spacing; a
	# FontVariation wrapping another one would lose the weight axis
	var fv: FontVariation = (sans(weight) as FontVariation).duplicate()
	fv.spacing_glyph = spacing
	_font_cache[key] = fv
	return fv


static func _make_font(kind: String, weight: int) -> Font:
	var key := "%s_%d" % [kind, weight]
	if _font_cache.has(key):
		return _font_cache[key]
	var is_mono := kind == "mono"
	var base: Font = _load_font(FONT_MONO_PATH if is_mono else FONT_SANS_PATH)
	if base == null:
		base = _system_font(SYSTEM_MONO if is_mono else SYSTEM_SANS)
	var fv := FontVariation.new()
	fv.base_font = base
	fv.variation_opentype = {WGHT_TAG: weight}
	# Fallback chain: mono lacks CJK -> bundled sans -> system fonts.
	var chain: Array[Font] = []
	if is_mono:
		var s := _load_font(FONT_SANS_PATH)
		if s != null:
			var sv := FontVariation.new()
			sv.base_font = s
			sv.variation_opentype = {WGHT_TAG: weight}
			chain.append(sv)
	chain.append(_system_font(SYSTEM_SANS))
	fv.fallbacks = chain
	_font_cache[key] = fv
	return fv


static func _load_font(path: String) -> Font:
	if path != "" and ResourceLoader.exists(path):
		var r = load(path)
		if r is Font:
			return r
	return null


static func _system_font(names: Array) -> SystemFont:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(names)
	return f


# ---------------------------------------------------------------- font-size scale
# Use these tokens everywhere instead of literal sizes.

const FS_XS := 13   # captions, timestamps, section labels, badges
const FS_S := 14    # secondary text, chips, inspector headers, history
const FS_M := 16    # body (default): chat, inspector lists, file rows
const FS_L := 20    # card titles, brand, token meter
const FS_XL := 28   # screen titles, overlays
## Thought text in the IRIS zone, per Layout (WIDE, MEDIUM, NARROW): about body + 2.
## Idle quips are IDLE_FS_DROP smaller.
const THOUGHT_FS := [18, 17, 16]
const IDLE_FS_DROP := 2

# ---------------------------------------------------------------- responsive layout
# Breakpoints are in LOGICAL pixels (window width / UI scale).
#   WIDE   >= BP_WIDE    : sidebar | chat | inspector (3 columns)
#   MEDIUM >= BP_MEDIUM  : same, narrower sidebar and inspector
#   NARROW <  BP_MEDIUM  : sidebar shrinks to avatars, inspector becomes a drawer

enum Layout { WIDE, MEDIUM, NARROW }

const BP_WIDE := 1280
const BP_MEDIUM := 960
const MIN_WINDOW := Vector2i(480, 520)
## Chat bubble max width, in CJK characters of body text (~ em).
const BUBBLE_MAX_CHARS := 60
## Fixed right-hand column of a choice for its cost (「11 Token」), px.
const CHOICE_COST_W := 84


static func layout_for(logical_width: float) -> int:
	if logical_width >= BP_WIDE:
		return Layout.WIDE
	if logical_width >= BP_MEDIUM:
		return Layout.MEDIUM
	return Layout.NARROW


static func metrics(mode: int) -> Dictionary:
	match mode:
		Layout.WIDE:
			return {"sidebar": 240, "inspector": 320, "gutter": 72, "pad": 18, "avatar": 48}
		Layout.MEDIUM:
			return {"sidebar": 208, "inspector": 264, "gutter": 48, "pad": 14, "avatar": 44}
		_:
			return {"sidebar": 72, "inspector": 320, "gutter": 20, "pad": 10, "avatar": 40}


static func bubble_max_width() -> float:
	return BUBBLE_MAX_CHARS * FS_M + 2 * 12.0


## Set > 0 to force the UI scale (tests / debugging).
static var scale_override := 0.0


## UI scale for the screen: DPI based, with a bump for unscaled 4K monitors.
static func auto_scale() -> float:
	if scale_override > 0.0:
		return scale_override
	var dpi := DisplayServer.screen_get_dpi()
	var s := 1.0
	if dpi > 0:
		s = roundf(float(dpi) / 96.0 * 4.0) / 4.0
	if s <= 1.0 and DisplayServer.screen_get_size().y >= 2000:
		s = 1.5
	return clampf(s, 1.0, 3.0)


# ---------------------------------------------------------------- theme type variations
# Assign with `node.theme_type_variation = UITheme.V_xxx`.

const V_CAPTION := &"Caption"          # Label: XS dim
const V_META := &"Meta"                # Label: S dim
const V_SECTION := &"Section"          # Label: XS dim mono
const V_TITLE := &"Title"              # Label: XL bold
const V_TITLE_MONO := &"TitleMono"      # Label: XL bold mono accent (session date card)
const V_BRAND_SMALL := &"BrandSmall"    # Label: S bold mono accent (collapsed sidebar)
const V_HEADING := &"Heading"          # Label: L bold
const V_BRAND := &"Brand"              # Label: L bold mono accent
const V_MONO := &"MonoLabel"           # Label: S mono
const V_MONO_DIM := &"MonoDim"         # Label: XS mono dim
const V_THINK := &"Think"              # Label: S mono accent
const V_SYS := &"SysLine"              # Label: XS mono dim
const V_BUBBLE_NAME := &"BubbleName"   # Label: XS dim
const V_BUBBLE_NAME_AI := &"BubbleNameAI"  # Label: XS mono accent
const V_CHIP_PANEL := &"ChipPanel"     # PanelContainer
const V_CHIP_LABEL := &"ChipLabel"     # Label: XS mono
const V_CARD := &"Card"                # PanelContainer: raised header card
const V_BUBBLE_AI := &"BubbleAI"       # PanelContainer
const V_BUBBLE_HUMAN := &"BubbleHuman" # PanelContainer
const V_ROW_AI := &"RowAI"             # MarginContainer (bubble row, aligned right)
const V_ROW_HUMAN := &"RowHuman"       # MarginContainer (bubble row, aligned left)
const V_BOARD_PANEL := &"BoardPanel"
const V_FILE_PANEL := &"FilePanel"     # PanelContainer
const V_DRAWER := &"Drawer"            # PanelContainer
const V_OVERLAY := &"OverlayPanel"     # PanelContainer
const V_CAL_EVENT := &"CalEvent"       # PanelContainer
const V_CAL_HEAD := &"CalHead"         # PanelContainer
const V_TABLE_HEAD := &"TableHead"     # PanelContainer
const V_TABLE_CELL := &"TableCell"     # PanelContainer
const V_TEXT_MONO := &"TextMono"       # RichTextLabel: mono S/M
const V_TEXT_SMALL := &"TextSmall"     # RichTextLabel: S
const V_TEXT_IRIS := &"TextIris"       # RichTextLabel: IRIS console output (mono M)
const V_BLOCK_AI := &"BlockAI"         # PanelContainer: flat console block, cyan left rule
const V_BLOCK_THINK := &"BlockThink"   # PanelContainer: dim, dashed-look left rule (internal monologue)
const V_ROW_THINK := &"RowThink"       # MarginContainer: indented thinking row
const V_IRIS_PREFIX := &"IrisPrefix"   # Label: ">" prompt, mono accent bold
const V_TEXT_THINK := &"TextThink"     # RichTextLabel: IRIS thought (mono S, cyan) in the thought history
const V_THOUGHT := &"TextThought"     # RichTextLabel: a thought in the IRIS zone (big, sans; size per layout)
const V_THOUGHT_PREFIX := &"ThoughtPrefix"  # Label: the "›" before a thought in the IRIS zone
const V_IDLE := &"IrisIdle"            # Label: IRIS zone idle quip (dim; size per layout)
const V_LINK := &"TextLink"          # Button: small flat mono text link (IRIS zone 「紀錄」)
const V_CANDIDATE := &"Candidate"      # Button: a choice = a draft decision (ChoiceButton)
const V_CHOICE_COST := &"ChoiceCost"   # Label: 「11 Token」 in the choice's fixed right column
const V_CHOICE_TAG := &"ChoiceTag"     # Label: 「由推論解鎖：…」 on top of a newly unlocked choice
const V_CHOICE_HEAD := &"ChoiceHead"   # Label: the caption above the choices
const V_CHOICE_TRAY := &"ChoiceTray"   # Panel: the lit tray behind the choices
const V_SURFACE := &"Surface"          # PanelContainer: the chat column (darkest reading surface)
const V_SESSION_RAIL := &"SessionRail"
const V_INSPECTOR_RAIL := &"InspectorRail"
const V_SESSION := &"SessionButton"     # selected session != keyboard focus
const V_STAMP := &"Stamp"              # Label: timestamps / times players compare (XS mono, STAMP)
const V_NARRATIVE := &"Narrative"      # Label: narrative title (current question, conclusions): L, heavy, spaced
const V_NARRATIVE_XL := &"NarrativeXL" # Label: chapter title: XL, heavy, wide spacing
const V_QUESTION_TAG := &"QuestionTag" # Label: 「目前的疑問」 caption (XS mono, spaced)
# inspector (right panel / narrow drawer), see InspectorRows + ToolTile
const V_INSP_HEAD := &"InspHead"       # Label: section header (S bold)
const V_BADGE := &"Badge"              # PanelContainer: count pill next to a header
const V_BADGE_LABEL := &"BadgeLabel"   # Label: the count (XS mono accent)
const V_TOKEN_VALUE := &"TokenValue"   # Label: token meter number (L mono accent bold)
const V_TOOL := &"Tool"                # Button: tool tile (glyph + key + short label)
const V_HELP := &"Help"                # Button: LYCORIS's 「助手」 button (accent fill, square corners)
const V_LIST_ITEM := &"ListItem"       # Label: clue / file name (M)
const V_HYP_ROW := &"HypRow"           # PanelContainer: hypothesis (investigation left rule)
const V_HYP_MARK := &"HypMark"         # Label: the ◆ before a hypothesis
const V_HYP_ITEM := &"HypItem"         # Label: hypothesis name (M, investigation paper)
const V_FILE_ROW := &"FileRow"         # Button: clickable file row (flat, hover tint)
const V_FILE_COST := &"FileCost"       # Label: a file's token cost, right-aligned (S mono)
const V_EMPTY := &"Empty"              # Label: 「（無）」 empty state (XS, dimmer)
const V_BCARD := &"BoardCard"          # PanelContainer: evidence card
const V_BCARD_SEL := &"BoardCardSel"   # selected / in the draft
const V_BCARD_HYP := &"BoardCardHyp"   # hypothesis node
const V_BCARD_HYP_SEL := &"BoardCardHypSel"
const V_BCARD_BAD := &"BoardCardBad"   # failed inference flash
const V_BOARD_CANVAS := &"BoardCanvas" # PanelContainer: board surface

# ---------------------------------------------------------------- stylebox helper

static func box(bg: Color, radius := 6, border := Color(0, 0, 0, 0), pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(radius)
	if border.a > 0:
		s.border_color = border
		s.set_border_width_all(1)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	return s


# ---------------------------------------------------------------- theme

static func build() -> Theme:
	var t := Theme.new()
	t.default_font = sans()
	t.default_font_size = FS_M

	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_color("selection_color", "RichTextLabel", Color(SELECTION, 0.35))
	t.set_font("normal_font", "RichTextLabel", sans())
	t.set_font("bold_font", "RichTextLabel", sans(WEIGHT_BOLD))
	t.set_font("mono_font", "RichTextLabel", mono())
	t.set_font_size("normal_font_size", "RichTextLabel", FS_M)
	t.set_font_size("bold_font_size", "RichTextLabel", FS_M)
	t.set_font_size("mono_font_size", "RichTextLabel", FS_S)

	t.set_stylebox("panel", "PanelContainer", box(PANEL, 0, Color(0, 0, 0, 0), 14))
	t.set_stylebox("panel", "Panel", box(PANEL, 0))

	t.set_stylebox("normal", "Button", _raised(box(RAISED, finish("radius"), FRAME, 10)))
	t.set_stylebox("hover", "Button", _raised(box(RAISED_HI, finish("radius"), SELECTION, 10)))
	t.set_stylebox("pressed", "Button", box(TRAY, finish("radius"), SELECTION, 10))
	t.set_stylebox("disabled", "Button", box(PANEL, finish("radius"), LINE, 10))
	t.set_stylebox("focus", "Button", _focus_box())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", active_ink(TEXT))
	t.set_color("font_pressed_color", "Button", active_ink(TEXT))
	t.set_color("font_focus_color", "Button", TEXT)
	t.set_color("font_disabled_color", "Button", DISABLED)
	# Engine tooltips must share the same local material and readable ink.
	t.set_stylebox("panel", "TooltipPanel", _frame_box(RAISED, FRAME, 10))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_font("font", "TooltipLabel", sans())
	t.set_font_size("font_size", "TooltipLabel", FS_S)

	var bar_bg := box(PANEL_2, 2, Color(0, 0, 0, 0), 0)
	var bar_fg := box(SUCCESS, 2, Color(0, 0, 0, 0), 0)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fg)
	t.set_font_size("font_size", "ProgressBar", 1)
	t.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))

	# scrollbars: thin, dim, selection blue when grabbed
	for sb_type in ["VScrollBar", "HScrollBar"]:
		var track := StyleBoxEmpty.new()
		track.content_margin_left = 3
		track.content_margin_right = 3
		track.content_margin_top = 3
		track.content_margin_bottom = 3
		t.set_stylebox("scroll", sb_type, track)
		t.set_stylebox("scroll_focus", sb_type, track)
		t.set_stylebox("grabber", sb_type, box(FRAME, 3, Color(0, 0, 0, 0), 0))
		t.set_stylebox("grabber_highlight", sb_type, box(STAMP, 3, Color(0, 0, 0, 0), 0))
		t.set_stylebox("grabber_pressed", sb_type, box(SELECTION, 3, Color(0, 0, 0, 0), 0))

	var sep := StyleBoxLine.new()
	sep.color = LINE
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 12)

	# ---- label variations
	_label_var(t, V_CAPTION, FS_XS, TEXT_DIM)
	_label_var(t, V_META, FS_S, TEXT_DIM)
	_label_var(t, V_SECTION, FS_XS, STAMP, true, WEIGHT_BOLD)
	_label_var(t, V_TITLE, FS_XL, BRAND, false, WEIGHT_BOLD)
	_label_var(t, V_TITLE_MONO, FS_XL, BRAND, true, WEIGHT_BOLD)
	_label_var(t, V_HEADING, FS_L, TEXT, false, WEIGHT_BOLD)
	_label_var(t, V_BRAND, FS_L, ACCENT, true, WEIGHT_BOLD)
	_label_var(t, V_BRAND_SMALL, FS_S, ACCENT, true, WEIGHT_BOLD)
	_label_var(t, V_MONO, FS_S, TEXT, true)
	_label_var(t, V_MONO_DIM, FS_XS, TEXT_DIM, true)
	_label_var(t, V_THINK, FS_S, ACCENT, true)
	_label_var(t, V_SYS, FS_XS, TEXT_DIM, true)
	_label_var(t, V_BUBBLE_NAME, FS_XS, STAMP)
	_label_var(t, V_BUBBLE_NAME_AI, FS_XS, ACCENT, true)
	_label_var(t, V_CHIP_LABEL, FS_XS, TEXT, true)
	_label_var(t, V_STAMP, FS_XS, STAMP, true)
	_label_var(t, V_QUESTION_TAG, FS_XS, INVESTIGATION, true, WEIGHT_BOLD)
	t.set_type_variation(V_NARRATIVE, "Label")
	t.set_font("font", V_NARRATIVE, narrative(800, 2))
	t.set_font_size("font_size", V_NARRATIVE, FS_L)
	t.set_color("font_color", V_NARRATIVE, INVESTIGATION)
	t.set_constant("line_spacing", V_NARRATIVE, 6)
	t.set_type_variation(V_NARRATIVE_XL, "Label")
	t.set_font("font", V_NARRATIVE_XL, narrative(800, 6))
	t.set_font_size("font_size", V_NARRATIVE_XL, FS_XL)
	t.set_color("font_color", V_NARRATIVE_XL, BRAND)

	# ---- panel variations
	_panel_var(t, V_CHIP_PANEL, box(PANEL_2, 10, LINE, 8))
	t.get_stylebox("panel", V_CHIP_PANEL).content_margin_top = 1
	t.get_stylebox("panel", V_CHIP_PANEL).content_margin_bottom = 1
	var card := _raised(_frame_box(HEADER, BRAND, 14))
	card.border_width_top = 4 if finish("kind") == "enamel" else 2
	card.border_width_bottom = 3 if finish("kind") == "print" else card.border_width_bottom
	_panel_var(t, V_CARD, card)
	_panel_var(t, V_BUBBLE_AI, box(AI_BUBBLE, finish("bubble"), ACCENT_DIM, 12))
	var human := box(HUMAN_BUBBLE, finish("bubble"), LINE, 12)
	if finish("kind") == "enamel":
		human.corner_radius_top_left = 3
	_panel_var(t, V_BUBBLE_HUMAN, human)
	_panel_var(t, V_BOARD_PANEL, _frame_box(PANEL_2, INVESTIGATION, 18))
	_panel_var(t, V_FILE_PANEL, _frame_box(PANEL_2, BRAND, 18))
	_panel_var(t, V_DRAWER, _rail_box(INSPECTOR_RAIL, true))
	_panel_var(t, V_OVERLAY, box(Color(BG, 0.96), 0))
	_panel_var(t, V_CAL_EVENT, box(PANEL_2, 4, BRAND, 5))
	_panel_var(t, V_CAL_HEAD, box(PANEL, 0, BRAND, 4))
	_panel_var(t, V_TABLE_HEAD, box(PANEL, 0, BRAND, 8))
	_panel_var(t, V_TABLE_CELL, box(Color(0, 0, 0, 0), 0, LINE, 8))
	_panel_var(t, V_SURFACE, box(SURFACE, 0, Color(0, 0, 0, 0), CHAT_PAD))
	_panel_var(t, V_SESSION_RAIL, _rail_box(SESSION_RAIL, false))
	_panel_var(t, V_INSPECTOR_RAIL, _rail_box(INSPECTOR_RAIL, true))
	# Session selection is a stable inset plate + left marker, not a focus ring.
	t.set_type_variation(V_SESSION, "Button")
	t.set_stylebox("normal", V_SESSION, box(SESSION_RAIL, finish("radius"), LINE, 10))
	t.set_stylebox("hover", V_SESSION, box(RAISED, finish("radius"), FRAME, 10))
	var selected := box(RAISED_HI, finish("radius"), SELECTION, 10)
	selected.border_width_left = 4
	t.set_stylebox("pressed", V_SESSION, selected)
	t.set_stylebox("hover_pressed", V_SESSION, selected)
	t.set_stylebox("focus", V_SESSION, _focus_box())

	# ---- IRIS console look: flat blocks, mono text, no rounded bubble
	_panel_var(t, V_BLOCK_AI, _rule_box(AI_BUBBLE, ACCENT, 3, 12))
	_panel_var(t, V_BLOCK_THINK, _rule_box(Color(0, 0, 0, 0), Color(ACCENT, 0.35), 1, 10))
	_label_var(t, V_IRIS_PREFIX, FS_M, ACCENT, true, WEIGHT_BOLD)
	t.set_type_variation(V_TEXT_IRIS, "RichTextLabel")
	t.set_font("normal_font", V_TEXT_IRIS, mono())
	t.set_font_size("normal_font_size", V_TEXT_IRIS, FS_M)
	t.set_font("bold_font", V_TEXT_IRIS, mono(WEIGHT_BOLD))
	t.set_font_size("bold_font_size", V_TEXT_IRIS, FS_M)
	t.set_color("default_color", V_TEXT_IRIS, TEXT.lerp(ACCENT, 0.2))

	# ---- IRIS zone (scripts/ui/thought_box.gd)
	t.set_type_variation(V_TEXT_THINK, "RichTextLabel")
	t.set_font("normal_font", V_TEXT_THINK, mono())
	t.set_font_size("normal_font_size", V_TEXT_THINK, FS_S)
	t.set_font("bold_font", V_TEXT_THINK, mono(WEIGHT_BOLD))
	t.set_font_size("bold_font_size", V_TEXT_THINK, FS_S)
	t.set_color("default_color", V_TEXT_THINK, Color(ACCENT, 0.88).lerp(TEXT, 0.25))
	t.set_type_variation(V_THOUGHT, "RichTextLabel")
	t.set_font("normal_font", V_THOUGHT, sans())
	t.set_font("bold_font", V_THOUGHT, sans(WEIGHT_BOLD))
	t.set_color("default_color", V_THOUGHT, TEXT.lerp(ACCENT, 0.22))
	t.set_constant("line_separation", V_THOUGHT, 4)
	_label_var(t, V_THOUGHT_PREFIX, FS_M, ACCENT, true, WEIGHT_BOLD)
	_label_var(t, V_IDLE, FS_M, TEXT_DIM)
	t.set_type_variation(V_LINK, "Button")
	t.set_font("font", V_LINK, mono())
	t.set_font_size("font_size", V_LINK, FS_XS)
	t.set_color("font_color", V_LINK, TEXT_DIM)
	t.set_color("font_hover_color", V_LINK, ACCENT)
	t.set_color("font_pressed_color", V_LINK, ACCENT)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var e := StyleBoxEmpty.new()
		e.content_margin_left = 4
		e.content_margin_right = 0
		t.set_stylebox(st, V_LINK, e)

	t.set_stylebox("focus", V_LINK, _focus_box())

	# ---- inspector: section bands identify groups; data rows remain unboxed
	_label_var(t, V_INSP_HEAD, FS_S, TEXT.lerp(TEXT_DIM, 0.15), false, WEIGHT_BOLD)
	var badge := box(PANEL, 8, Color(0, 0, 0, 0), 7)
	badge.content_margin_top = 0
	badge.content_margin_bottom = 1
	_panel_var(t, V_BADGE, badge)
	_label_var(t, V_BADGE_LABEL, FS_XS, INVESTIGATION, true)
	_label_var(t, V_TOKEN_VALUE, FS_L, SUCCESS, true, WEIGHT_BOLD)
	_label_var(t, V_LIST_ITEM, FS_M, TEXT)
	_label_var(t, V_HYP_MARK, FS_S, INVESTIGATION, true)
	_label_var(t, V_HYP_ITEM, FS_M, INVESTIGATION)
	t.set_font("font", V_HYP_ITEM, narrative(600, 1))   # conclusions read as narrative titles
	_label_var(t, V_FILE_COST, FS_S, TEXT.lerp(TEXT_DIM, 0.3), true)
	_label_var(t, V_EMPTY, FS_XS, TEXT_DIM)
	_panel_var(t, V_HYP_ROW, _rule_box(PANEL, INVESTIGATION, 2, 9))
	t.set_type_variation(V_TOOL, "Button")
	t.set_font_size("font_size", V_TOOL, FS_S)
	t.set_color("font_color", V_TOOL, TEXT.lerp(TEXT_DIM, 0.2))
	t.set_color("font_hover_color", V_TOOL, active_ink(TEXT))
	t.set_color("font_pressed_color", V_TOOL, active_ink(TEXT))
	t.set_stylebox("normal", V_TOOL, _tool_box(PANEL, LINE))
	t.set_stylebox("hover", V_TOOL, _tool_box(HEADER, INVESTIGATION))
	t.set_stylebox("pressed", V_TOOL, _tool_box(PANEL_2, SELECTION))
	t.set_stylebox("disabled", V_TOOL, _tool_box(PANEL, LINE))
	t.set_stylebox("focus", V_TOOL, _focus_box())
	t.set_type_variation(V_HELP, "Button")
	t.set_font_size("font_size", V_HELP, FS_S)
	t.set_font("font", V_HELP, sans(WEIGHT_BOLD))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		t.set_color(k, V_HELP, help_ink(false))
	t.set_color("font_disabled_color", V_HELP, help_ink(true))
	t.set_stylebox("normal", V_HELP, _help_box(LYCORIS, LYCORIS.darkened(0.25)))
	t.set_stylebox("hover", V_HELP, _help_box(LYCORIS.lightened(0.12) if not is_light() else LYCORIS.lightened(0.14), TEXT))
	t.set_stylebox("pressed", V_HELP, _help_box(LYCORIS.darkened(0.2), LYCORIS.darkened(0.4)))
	t.set_stylebox("disabled", V_HELP, _help_box(PANEL, LYCORIS.lerp(PANEL, 0.55)))
	t.set_stylebox("focus", V_HELP, _focus_box())
	t.set_type_variation(V_FILE_ROW, "Button")
	var fr_n := _rule_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 8)
	var fr_h := _rule_box(HEADER, BRAND, 2, 8)
	var fr_p := _rule_box(PANEL_2, SELECTION, 2, 8)
	for s in [fr_n, fr_h, fr_p]:
		s.content_margin_top = 7
		s.content_margin_bottom = 7
		s.set_corner_radius_all(4)
	t.set_stylebox("normal", V_FILE_ROW, fr_n)
	t.set_stylebox("hover", V_FILE_ROW, fr_h)
	t.set_stylebox("pressed", V_FILE_ROW, fr_p)
	t.set_stylebox("hover_pressed", V_FILE_ROW, fr_p)
	t.set_stylebox("disabled", V_FILE_ROW, fr_n)
	t.set_stylebox("focus", V_FILE_ROW, _focus_box())

	# ---- choices: draft decisions (ChoiceButton) — outlined, raised, sans;
	# NOT the IRIS console look (mono + cyan left rule) of what was already sent
	t.set_type_variation(V_CANDIDATE, "Button")
	t.set_font("font", V_CANDIDATE, sans())
	t.set_font_size("font_size", V_CANDIDATE, FS_M)
	t.set_color("font_color", V_CANDIDATE, TEXT)
	t.set_color("font_hover_color", V_CANDIDATE, active_ink(TEXT))
	t.set_color("font_pressed_color", V_CANDIDATE, active_ink(TEXT))
	t.set_color("font_focus_color", V_CANDIDATE, TEXT)
	t.set_color("font_disabled_color", V_CANDIDATE, DISABLED)
	t.set_stylebox("normal", V_CANDIDATE, _choice_box(RAISED, FRAME, true))
	t.set_stylebox("hover", V_CANDIDATE, _choice_box(RAISED_HI, SELECTION, true))
	t.set_stylebox("pressed", V_CANDIDATE, _choice_box(PANEL_2, SELECTION, false))
	t.set_stylebox("hover_pressed", V_CANDIDATE, _choice_box(PANEL_2, SELECTION, false))
	t.set_stylebox("disabled", V_CANDIDATE, _choice_box(Color(BG, 0.7), LINE, false))
	var cfocus := _choice_box(CLEAR, FOCUS, false)
	cfocus.draw_center = false
	cfocus.set_border_width_all(2)
	t.set_stylebox("focus", V_CANDIDATE, cfocus)
	# Costs remain comparison-critical even on the brighter hovered draft.
	_label_var(t, V_CHOICE_COST, FS_S, TEXT, true)
	_label_var(t, V_CHOICE_TAG, FS_XS, INVESTIGATION, false, WEIGHT_BOLD)
	_label_var(t, V_CHOICE_HEAD, FS_XS, STAMP, true)
	t.set_type_variation(V_CHOICE_TRAY, "Panel")
	var tray := box(TRAY, finish("radius"), FRAME, 0)
	tray.border_width_top = 3
	tray.shadow_color = Color(INK, 0.12 if is_light() else 0.5)
	tray.shadow_size = 5
	tray.shadow_offset = Vector2(0, -2)
	tray.expand_margin_left = 8
	tray.expand_margin_right = 8
	tray.expand_margin_top = 8
	tray.expand_margin_bottom = 4
	t.set_stylebox("panel", V_CHOICE_TRAY, tray)

	# ---- evidence board
	_panel_var(t, V_BCARD, box(PANEL_2, 4, LINE, 8))
	_panel_var(t, V_BCARD_SEL, box(PANEL_2, 4, SELECTION, 8))
	_panel_var(t, V_BCARD_HYP, box(INVESTIGATION_BG, 4, INVESTIGATION, 8))
	_panel_var(t, V_BCARD_HYP_SEL, box(INVESTIGATION_BG, 4, SELECTION, 8))
	_panel_var(t, V_BCARD_BAD, box(PANEL_2.lerp(WARN, 0.25), 4, WARN, 8))
	_panel_var(t, V_BOARD_CANVAS, box(BG, 2, LINE, 0))

	# ---- bubble rows: side gutter set by apply_layout()
	t.set_type_variation(V_ROW_AI, "MarginContainer")
	t.set_type_variation(V_ROW_HUMAN, "MarginContainer")
	t.set_type_variation(V_ROW_THINK, "MarginContainer")
	t.set_constant("margin_left", V_ROW_THINK, 14)

	# ---- rich text variations
	t.set_type_variation(V_TEXT_MONO, "RichTextLabel")
	t.set_font("normal_font", V_TEXT_MONO, mono())
	t.set_font_size("normal_font_size", V_TEXT_MONO, FS_S)
	t.set_font("bold_font", V_TEXT_MONO, mono(WEIGHT_BOLD))
	t.set_font_size("bold_font_size", V_TEXT_MONO, FS_S)
	t.set_type_variation(V_TEXT_SMALL, "RichTextLabel")
	t.set_font_size("normal_font_size", V_TEXT_SMALL, FS_S)
	t.set_font_size("bold_font_size", V_TEXT_SMALL, FS_S)

	apply_layout(t, Layout.WIDE)
	return t


## Re-applies the layout-dependent theme constants (bubble row gutters).
static func apply_layout(t: Theme, mode: int) -> void:
	# The 72px avatar rail cannot keep desktop 14px padding AND the session
	# button's 8px inner insets: that clips a 34px portrait. Reflow padding,
	# never shrink the avatar or change the locked column width.
	var rail := t.get_stylebox("panel", V_SESSION_RAIL) as StyleBoxFlat
	rail.content_margin_left = 7 if mode == Layout.NARROW else CHAT_PAD
	rail.content_margin_right = rail.content_margin_left
	var g: int = metrics(mode).gutter
	# IRIS output is a content-width console block aligned to the right
	t.set_constant("margin_left", V_ROW_AI, g)
	t.set_constant("margin_right", V_ROW_AI, 0)
	t.set_constant("margin_left", V_ROW_HUMAN, 0)
	t.set_constant("margin_right", V_ROW_HUMAN, g)
	# IRIS zone: game-dialogue sized thoughts
	var fs: int = THOUGHT_FS[mode]
	t.set_font_size("normal_font_size", V_THOUGHT, fs)
	t.set_font_size("bold_font_size", V_THOUGHT, fs)
	t.set_font_size("font_size", V_THOUGHT_PREFIX, fs)
	t.set_font_size("font_size", V_IDLE, fs - IDLE_FS_DROP)


## Flat block with a coloured rule on the left edge only (console look).
static func _rule_box(bg: Color, rule_color: Color, rule_w: int, pad: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = rule_color
	s.border_width_left = rule_w
	s.content_margin_left = pad + rule_w
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.6
	s.content_margin_bottom = pad * 0.6
	return s


## Structural equipment rails: one rim facing the transcript gutter.
static func _rail_box(fill: Color, right_rail: bool) -> StyleBoxFlat:
	var s := box(fill, 0, FRAME, CHAT_PAD)
	s.border_width_top = 0
	s.border_width_bottom = 0
	s.border_width_left = 1 if right_rail else 0
	s.border_width_right = 0 if right_rail else 1
	return s


static func _focus_box() -> StyleBoxFlat:
	var s := box(CLEAR, finish("radius"), FOCUS, 0)
	s.draw_center = false
	s.set_border_width_all(2)
	return s


## Small downward shadow only on raised identity plates / controls.
static func _raised(s: StyleBoxFlat) -> StyleBoxFlat:
	var depth: int = finish("depth")
	s.shadow_color = Color(TEXT if is_light() else INK, 0.18 if is_light() else 0.4)
	s.shadow_size = depth
	s.shadow_offset = Vector2(depth, depth)
	return s


static func _frame_box(fill: Color, edge: Color, pad: int) -> StyleBoxFlat:
	var s := box(fill, finish("radius"), edge, pad)
	s.set_border_width_all(finish("edge"))
	s.border_width_top = 4
	return s


## A choice: outlined + raised; content leaves the fixed cost column free.
static func _choice_box(bg: Color, border: Color, lifted: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(finish("edge"))
	s.set_corner_radius_all(finish("radius"))
	s.content_margin_left = 16
	s.content_margin_right = CHOICE_COST_W + 6
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	if lifted:
		_raised(s)
	return s


## Tool tile: rounded, room on top for the glyph + key hint (ToolTile).
## 「助手」 button: square corners (<= 3px), room on the left for the mark.
static func _help_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := box(bg, mini(int(finish("radius")), 3), border, 10)
	s.content_margin_left = 8 + 16 + 6
	s.content_margin_right = 10
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	return s


## Ink on the 「助手」 button's fill: dark on a light fill, light on a dark one
## (the LYCORIS accent is dark red on bloom, light pink on nightshift).
static func help_ink(dim: bool) -> Color:
	if dim:
		return LYCORIS.lerp(PANEL, 0.45)
	return Color(0.1, 0.05, 0.07) if LYCORIS.get_luminance() > 0.45 else Color(1, 0.97, 0.98)


static func _tool_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := box(bg, finish("radius"), border, 9)
	s.content_margin_top = 30
	s.content_margin_bottom = 7
	return s


static func _label_var(t: Theme, name: StringName, size: int, color: Color, use_mono := false, weight := WEIGHT_REGULAR) -> void:
	t.set_type_variation(name, "Label")
	t.set_font("font", name, mono(weight) if use_mono else sans(weight))
	t.set_font_size("font_size", name, size)
	t.set_color("font_color", name, color)


static func _panel_var(t: Theme, name: StringName, sb: StyleBox) -> void:
	t.set_type_variation(name, "PanelContainer")
	t.set_stylebox("panel", name, sb)
