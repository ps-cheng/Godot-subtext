class_name UITheme
extends RefCounted
## Central palette, fonts, font-size scale, responsive breakpoints and theme.
## Change colors, fonts and sizes HERE. See docs/UI說明.md.

# ---------------------------------------------------------------- palette

const BG := Color("0c0e11")
const PANEL := Color("13161b")
const PANEL_2 := Color("1a1e24")
const LINE := Color("262b33")
const TEXT := Color("c9ced6")
const TEXT_DIM := Color("6b7480")
const ACCENT := Color("6fd3e0")      # IRIS / cold cyan
const ACCENT_DIM := Color("2c5a61")
const WARN := Color("e05a5a")
const PERM := Color("e0c36f")       # permission-unlocked options
const HUMAN_BUBBLE := Color("1d2128")
const AI_BUBBLE := Color("10272b")
const CLUE_BG := Color("6fd3e0", 0.22)
const CLUE_FG := Color("bff3fa")
## Text players compare (timestamps, sources, calendar times): brighter than
## TEXT_DIM so it reads at FS_XS (contrast >= 4.5 : 1 on PANEL / BG).
const STAMP := Color("98a1ac")

# ---- lightness layers (same palette, only lighter / darker): the reading
# surface is darkest, rails a step up, things you can operate float above.
const SURFACE := BG                         # recessed transcript
const SESSION_RAIL := Color("181e26")        # navigation equipment, depth 1
const INSPECTOR_RAIL := Color("202832")      # evidence equipment, depth 2
const HEADER := Color("28333f")              # caller identity plate
const REASONING := Color("182730")           # private channel, full-width band
const FRAME := Color("465362")               # structural rim (not an action accent)
const SECTION_BAND := Color("2a3541")        # inset section identity strips
const RAISED := Color("303c49")              # draft decisions, above their tray
const RAISED_HI := Color("3b4b5b")
const TRAY := Color("25313d")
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
const V_LIST_ITEM := &"ListItem"       # Label: clue / file name (M)
const V_HYP_ROW := &"HypRow"           # PanelContainer: hypothesis (cyan left rule)
const V_HYP_MARK := &"HypMark"         # Label: the ◆ before a hypothesis
const V_HYP_ITEM := &"HypItem"         # Label: hypothesis name (M, cyan-tinted)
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
	t.set_color("selection_color", "RichTextLabel", Color(ACCENT, 0.35))
	t.set_font("normal_font", "RichTextLabel", sans())
	t.set_font("bold_font", "RichTextLabel", sans(WEIGHT_BOLD))
	t.set_font("mono_font", "RichTextLabel", mono())
	t.set_font_size("normal_font_size", "RichTextLabel", FS_M)
	t.set_font_size("bold_font_size", "RichTextLabel", FS_M)
	t.set_font_size("mono_font_size", "RichTextLabel", FS_S)

	t.set_stylebox("panel", "PanelContainer", box(PANEL, 0, Color(0, 0, 0, 0), 14))
	t.set_stylebox("panel", "Panel", box(PANEL, 0))

	t.set_stylebox("normal", "Button", _raised(box(PANEL_2, 4, LINE, 10)))
	t.set_stylebox("hover", "Button", _raised(box(Color("20262e"), 4, ACCENT_DIM, 10)))
	t.set_stylebox("pressed", "Button", box(ACCENT_DIM, 4, ACCENT, 10))
	t.set_stylebox("disabled", "Button", box(PANEL, 4, LINE, 10))
	t.set_stylebox("focus", "Button", _focus_box())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", TEXT_DIM)

	var bar_bg := box(PANEL_2, 2, Color(0, 0, 0, 0), 0)
	var bar_fg := box(ACCENT, 2, Color(0, 0, 0, 0), 0)
	t.set_stylebox("background", "ProgressBar", bar_bg)
	t.set_stylebox("fill", "ProgressBar", bar_fg)
	t.set_font_size("font_size", "ProgressBar", 1)
	t.set_color("font_color", "ProgressBar", Color(0, 0, 0, 0))

	# scrollbars: thin, dim, cyan when grabbed
	for sb_type in ["VScrollBar", "HScrollBar"]:
		var track := StyleBoxEmpty.new()
		track.content_margin_left = 3
		track.content_margin_right = 3
		track.content_margin_top = 3
		track.content_margin_bottom = 3
		t.set_stylebox("scroll", sb_type, track)
		t.set_stylebox("scroll_focus", sb_type, track)
		t.set_stylebox("grabber", sb_type, box(Color("2f3640"), 3, Color(0, 0, 0, 0), 0))
		t.set_stylebox("grabber_highlight", sb_type, box(Color("3d4652"), 3, Color(0, 0, 0, 0), 0))
		t.set_stylebox("grabber_pressed", sb_type, box(ACCENT_DIM, 3, Color(0, 0, 0, 0), 0))

	var sep := StyleBoxLine.new()
	sep.color = LINE
	t.set_stylebox("separator", "HSeparator", sep)
	t.set_constant("separation", "HSeparator", 12)

	# ---- label variations
	_label_var(t, V_CAPTION, FS_XS, TEXT_DIM)
	_label_var(t, V_META, FS_S, TEXT_DIM)
	_label_var(t, V_SECTION, FS_XS, STAMP, true, WEIGHT_BOLD)
	_label_var(t, V_TITLE, FS_XL, ACCENT, false, WEIGHT_BOLD)
	_label_var(t, V_TITLE_MONO, FS_XL, ACCENT, true, WEIGHT_BOLD)
	_label_var(t, V_HEADING, FS_L, TEXT, false, WEIGHT_BOLD)
	_label_var(t, V_BRAND, FS_L, ACCENT, true, WEIGHT_BOLD)
	_label_var(t, V_BRAND_SMALL, FS_S, ACCENT, true, WEIGHT_BOLD)
	_label_var(t, V_MONO, FS_S, TEXT, true)
	_label_var(t, V_MONO_DIM, FS_XS, TEXT_DIM, true)
	_label_var(t, V_THINK, FS_S, Color(ACCENT, 0.75), true)
	_label_var(t, V_SYS, FS_XS, TEXT_DIM, true)
	_label_var(t, V_BUBBLE_NAME, FS_XS, TEXT_DIM)
	_label_var(t, V_BUBBLE_NAME_AI, FS_XS, ACCENT, true)
	_label_var(t, V_CHIP_LABEL, FS_XS, TEXT, true)
	_label_var(t, V_STAMP, FS_XS, STAMP, true)
	_label_var(t, V_QUESTION_TAG, FS_XS, Color(ACCENT, 0.85), true, WEIGHT_BOLD)
	t.set_type_variation(V_NARRATIVE, "Label")
	t.set_font("font", V_NARRATIVE, narrative(800, 2))
	t.set_font_size("font_size", V_NARRATIVE, FS_L)
	t.set_color("font_color", V_NARRATIVE, Color("e8ecf1"))
	t.set_constant("line_spacing", V_NARRATIVE, 6)
	t.set_type_variation(V_NARRATIVE_XL, "Label")
	t.set_font("font", V_NARRATIVE_XL, narrative(800, 6))
	t.set_font_size("font_size", V_NARRATIVE_XL, FS_XL)
	t.set_color("font_color", V_NARRATIVE_XL, ACCENT)

	# ---- panel variations
	_panel_var(t, V_CHIP_PANEL, box(PANEL_2, 10, LINE, 8))
	t.get_stylebox("panel", V_CHIP_PANEL).content_margin_top = 1
	t.get_stylebox("panel", V_CHIP_PANEL).content_margin_bottom = 1
	var card := _raised(box(HEADER, 6, FRAME, 14))
	card.border_width_top = 2
	_panel_var(t, V_CARD, card)
	_panel_var(t, V_BUBBLE_AI, box(AI_BUBBLE, 8, Color(ACCENT, 0.25), 12))
	_panel_var(t, V_BUBBLE_HUMAN, box(HUMAN_BUBBLE, 8, Color(0, 0, 0, 0), 12))
	_panel_var(t, V_FILE_PANEL, box(PANEL_2, 6, ACCENT_DIM, 18))
	_panel_var(t, V_DRAWER, _rail_box(INSPECTOR_RAIL, true))
	_panel_var(t, V_OVERLAY, box(Color(BG, 0.96), 0))
	_panel_var(t, V_CAL_EVENT, box(Color(ACCENT_DIM, 0.55), 4, ACCENT_DIM, 5))
	_panel_var(t, V_CAL_HEAD, box(PANEL, 0, LINE, 4))
	_panel_var(t, V_TABLE_HEAD, box(PANEL, 0, LINE, 8))
	_panel_var(t, V_TABLE_CELL, box(Color(0, 0, 0, 0), 0, LINE, 8))
	_panel_var(t, V_SURFACE, box(SURFACE, 0, Color(0, 0, 0, 0), CHAT_PAD))
	_panel_var(t, V_SESSION_RAIL, _rail_box(SESSION_RAIL, false))
	_panel_var(t, V_INSPECTOR_RAIL, _rail_box(INSPECTOR_RAIL, true))
	# Session selection is a stable inset plate + left marker, not a focus ring.
	t.set_type_variation(V_SESSION, "Button")
	t.set_stylebox("normal", V_SESSION, box(SESSION_RAIL, 3, LINE, 10))
	t.set_stylebox("hover", V_SESSION, box(HEADER, 3, FRAME, 10))
	var selected := box(HEADER, 3, FRAME, 10)
	selected.border_width_left = 3
	t.set_stylebox("pressed", V_SESSION, selected)
	t.set_stylebox("hover_pressed", V_SESSION, selected)
	t.set_stylebox("focus", V_SESSION, _focus_box())

	# ---- IRIS console look: flat blocks, mono text, no rounded bubble
	_panel_var(t, V_BLOCK_AI, _rule_box(Color(AI_BUBBLE, 0.55), ACCENT, 2, 12))
	_panel_var(t, V_BLOCK_THINK, _rule_box(Color(0, 0, 0, 0), Color(ACCENT, 0.35), 1, 10))
	_label_var(t, V_IRIS_PREFIX, FS_M, ACCENT, true, WEIGHT_BOLD)
	t.set_type_variation(V_TEXT_IRIS, "RichTextLabel")
	t.set_font("normal_font", V_TEXT_IRIS, mono())
	t.set_font_size("normal_font_size", V_TEXT_IRIS, FS_M)
	t.set_font("bold_font", V_TEXT_IRIS, mono(WEIGHT_BOLD))
	t.set_font_size("bold_font_size", V_TEXT_IRIS, FS_M)
	t.set_color("default_color", V_TEXT_IRIS, TEXT)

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
	_label_var(t, V_IDLE, FS_M, Color(TEXT_DIM, 0.85))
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
	var badge := box(Color(ACCENT_DIM, 0.35), 8, Color(0, 0, 0, 0), 7)
	badge.content_margin_top = 0
	badge.content_margin_bottom = 1
	_panel_var(t, V_BADGE, badge)
	_label_var(t, V_BADGE_LABEL, FS_XS, ACCENT, true)
	_label_var(t, V_TOKEN_VALUE, FS_L, ACCENT, true, WEIGHT_BOLD)
	_label_var(t, V_LIST_ITEM, FS_M, TEXT)
	_label_var(t, V_HYP_MARK, FS_S, ACCENT, true)
	_label_var(t, V_HYP_ITEM, FS_M, TEXT.lerp(ACCENT, 0.45))
	t.set_font("font", V_HYP_ITEM, narrative(600, 1))   # conclusions read as narrative titles
	_label_var(t, V_FILE_COST, FS_S, TEXT.lerp(TEXT_DIM, 0.3), true)
	_label_var(t, V_EMPTY, FS_XS, Color(TEXT_DIM, 0.75))
	_panel_var(t, V_HYP_ROW, _rule_box(Color(ACCENT, 0.06), ACCENT, 2, 9))
	t.set_type_variation(V_TOOL, "Button")
	t.set_font_size("font_size", V_TOOL, FS_S)
	t.set_color("font_color", V_TOOL, TEXT.lerp(TEXT_DIM, 0.2))
	t.set_color("font_hover_color", V_TOOL, Color.WHITE)
	t.set_color("font_pressed_color", V_TOOL, Color.WHITE)
	t.set_stylebox("normal", V_TOOL, _tool_box(Color("161a20"), LINE))
	t.set_stylebox("hover", V_TOOL, _tool_box(Color("1b2229"), ACCENT_DIM))
	t.set_stylebox("pressed", V_TOOL, _tool_box(Color(ACCENT_DIM, 0.6), ACCENT))
	t.set_stylebox("disabled", V_TOOL, _tool_box(PANEL, LINE))
	t.set_stylebox("focus", V_TOOL, _focus_box())
	t.set_type_variation(V_FILE_ROW, "Button")
	var fr_n := _rule_box(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 2, 8)
	var fr_h := _rule_box(Color("1a2027"), ACCENT_DIM, 2, 8)
	var fr_p := _rule_box(Color(ACCENT_DIM, 0.45), ACCENT, 2, 8)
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
	t.set_color("font_hover_color", V_CANDIDATE, Color.WHITE)
	t.set_color("font_pressed_color", V_CANDIDATE, Color.WHITE)
	t.set_color("font_focus_color", V_CANDIDATE, Color.WHITE)
	t.set_color("font_disabled_color", V_CANDIDATE, Color(TEXT_DIM, 0.8))
	t.set_stylebox("normal", V_CANDIDATE, _choice_box(RAISED, Color("38414d"), true))
	t.set_stylebox("hover", V_CANDIDATE, _choice_box(RAISED_HI, Color(ACCENT, 0.8), true))
	t.set_stylebox("pressed", V_CANDIDATE, _choice_box(Color(ACCENT_DIM, 0.7), ACCENT, false))
	t.set_stylebox("hover_pressed", V_CANDIDATE, _choice_box(Color(ACCENT_DIM, 0.7), ACCENT, false))
	t.set_stylebox("disabled", V_CANDIDATE, _choice_box(Color(BG, 0.7), LINE, false))
	var cfocus := _choice_box(Color(0, 0, 0, 0), Color(ACCENT, 0.55), false)
	cfocus.draw_center = false
	t.set_stylebox("focus", V_CANDIDATE, cfocus)
	# Costs remain comparison-critical even on the brighter hovered draft.
	_label_var(t, V_CHOICE_COST, FS_S, TEXT, true)
	_label_var(t, V_CHOICE_TAG, FS_XS, ACCENT, false, WEIGHT_BOLD)
	_label_var(t, V_CHOICE_HEAD, FS_XS, STAMP, true)
	t.set_type_variation(V_CHOICE_TRAY, "Panel")
	var tray := box(TRAY, 4, FRAME, 0)
	tray.border_width_top = 2
	tray.shadow_color = Color(0, 0, 0, 0.5)
	tray.shadow_size = 5
	tray.shadow_offset = Vector2(0, -2)
	tray.expand_margin_left = 8
	tray.expand_margin_right = 8
	tray.expand_margin_top = 8
	tray.expand_margin_bottom = 4
	t.set_stylebox("panel", V_CHOICE_TRAY, tray)

	# ---- evidence board
	_panel_var(t, V_BCARD, box(PANEL_2, 4, LINE, 8))
	_panel_var(t, V_BCARD_SEL, box(PANEL_2.lerp(ACCENT_DIM, 0.45), 4, ACCENT, 8))
	_panel_var(t, V_BCARD_HYP, box(AI_BUBBLE, 4, ACCENT_DIM, 8))
	_panel_var(t, V_BCARD_HYP_SEL, box(AI_BUBBLE.lerp(ACCENT_DIM, 0.6), 4, ACCENT, 8))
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
	var s := box(Color.TRANSPARENT, 4, ACCENT, 0)
	s.draw_center = false
	s.set_border_width_all(2)
	return s


## Small downward shadow only on raised identity plates / controls.
static func _raised(s: StyleBoxFlat) -> StyleBoxFlat:
	s.shadow_color = Color(0, 0, 0, 0.35)
	s.shadow_size = 3
	s.shadow_offset = Vector2(0, 1)
	return s


## A choice: outlined + raised; content leaves the fixed cost column free.
static func _choice_box(bg: Color, border: Color, lifted: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(1)
	s.set_corner_radius_all(6)
	s.content_margin_left = 16
	s.content_margin_right = CHOICE_COST_W + 6
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	if lifted:
		_raised(s)
	return s


## Tool tile: rounded, room on top for the glyph + key hint (ToolTile).
static func _tool_box(bg: Color, border: Color) -> StyleBoxFlat:
	var s := box(bg, 6, border, 9)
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
