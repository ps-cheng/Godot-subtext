class_name CaptureRules
extends RefCounted
## 擷取 (capture): the numbers, the containment rule and the anchor-id grammar.
## ONE place for the constants — documented in docs/寫作指南.md「數值設計」.
## Runtime resolution of anchors to on-screen rects: Hotspots (hotspots.gd).
##
## Ways to capture a non-text clue (an authored @hotspot):
##   * right-click the element  -> free on a hit, MISS_COST on a capturable
##     element without an active hotspot (clicks on empty background do nothing)
##   * C (capture mode) + drag a rectangle -> costs cost(rect) tokens; success
##     iff the rect FULLY contains a hotspot element's rect; a miss costs
##     MISS_COST more; a rect over MAX_AREA of the viewport cannot be confirmed.

const MAX_AREA := 0.25          # biggest rect: 25 % of the viewport area
const COST_PER_SCREEN := 100.0  # tokens for a rect as big as the viewport (= 1 per 1 %)
const MIN_COST := 2             # cheapest box capture
const MISS_COST := 5            # box miss (on top of the area cost) / right-click miss (= GameState.MARK_MISS_COST)
const MIN_DRAG := 8.0           # px: a smaller drag counts as a click (nothing happens, free)
const SLACK := 2.0              # px of tolerance for "fully contains"
const SHOT_PAD := 10.0          # px around the element for a right-click screenshot
const SHOT_MAX_W := 640         # captured images are scaled down to this width (px)

## Node metadata / groups set by tag(): elements that can carry a hotspot.
const META_KEY := &"capture_anchor"
const META_WHO := &"capture_who"
const GROUP_ANCHOR := &"capture_anchor"
const GROUP_SURFACE := &"capture_surface"

const HEADER_PARTS := ["avatar", "status", "name", "clock"]


# ---------------------------------------------------------------- cost / size

static func area_fraction(r: Rect2, viewport: Vector2) -> float:
	var va := viewport.x * viewport.y
	if va <= 0.0:
		return 0.0
	var a := r.abs()
	return a.size.x * a.size.y / va


static func is_oversize(r: Rect2, viewport: Vector2) -> bool:
	return area_fraction(r, viewport) > MAX_AREA


## Tokens a box capture of this rect costs (paid whether it hits or not).
static func cost(r: Rect2, viewport: Vector2) -> int:
	return maxi(MIN_COST, ceili(area_fraction(r, viewport) * COST_PER_SCREEN - 0.0001))


static func is_click(r: Rect2) -> bool:
	var a := r.abs()
	return a.size.x < MIN_DRAG or a.size.y < MIN_DRAG


## The selection fully contains the target (with SLACK px of tolerance).
static func encloses(sel: Rect2, target: Rect2) -> bool:
	return target.has_area() and sel.abs().grow(SLACK).encloses(target)


# ---------------------------------------------------------------- element tags

## Marks a UI element as a capture anchor `key` (see parse_anchor for the ids
## authors write; keys are the element side: "header.status", "sidebar:chen",
## "msg:<ref>", "file.root", "file.body", "file.row:<n>", "file.field:<f>",
## "calendar:<M/D>", "calendar:<M/D HH:MM>"). who = source label for the card.
static func tag(node: Control, key: String, who := "") -> void:
	node.set_meta(META_KEY, key)
	if who != "":
		node.set_meta(META_WHO, who)
	node.add_to_group(GROUP_ANCHOR)
	node.add_to_group(GROUP_SURFACE)


## A capturable surface without an anchor id: right-clicking it with no
## hotspot there is a miss (costs MISS_COST).
static func tag_surface(node: Control) -> void:
	node.add_to_group(GROUP_SURFACE)


# ---------------------------------------------------------------- anchor ids

## Parses an author-facing anchor id. Returns {ok, error, type, ...}:
##   header.<part> / header:<char>.<part>     part: avatar | status | name | clock
##   sidebar:<char>                           the character's avatar in the session list
##   msg:<ref>                                a message written with {ref=<ref>}
##   file:<file_id>                           the whole open file
##   file:<file_id>:<n>                       line n of the text (1-based) / row n of a table
##   file:<file_id>:<field>                   email header field: from | to | cc | date | subject
##   calendar:<M/D>                           a day column header of an open calendar
##   calendar:<M/D HH:MM>                     the event starting then
##   calendar:<file_id>:<M/D[ HH:MM]>         same, only in that file
static func parse_anchor(s: String) -> Dictionary:
	s = s.strip_edges()
	var bad := func(msg: String) -> Dictionary: return {"ok": false, "error": msg, "type": ""}
	if s.begins_with("header"):
		var rest := s.substr(6)
		var ch := ""
		if rest.begins_with(":"):
			var dot := rest.find(".")
			if dot < 0:
				return bad.call("header 錨點格式：header:<角色>.<部位>")
			ch = rest.substr(1, dot - 1)
			rest = rest.substr(dot)
		if not rest.begins_with("."):
			return bad.call("header 錨點格式：header.<部位>")
		var part := rest.substr(1)
		if not HEADER_PARTS.has(part):
			return bad.call("header 的部位必須是 %s，不是「%s」" % [" / ".join(HEADER_PARTS), part])
		return {"ok": true, "error": "", "type": "header", "char": ch, "part": part}
	var c := s.find(":")
	if c < 0:
		return bad.call("看不懂的錨點「%s」" % s)
	var kind := s.substr(0, c)
	var arg := s.substr(c + 1).strip_edges()
	if arg == "":
		return bad.call("錨點「%s」缺少內容" % s)
	match kind:
		"sidebar":
			return {"ok": true, "error": "", "type": "sidebar", "char": arg}
		"msg":
			return {"ok": true, "error": "", "type": "msg", "ref": arg}
		"file":
			var parts := arg.split(":", true, 1)
			return {"ok": true, "error": "", "type": "file", "file": parts[0].strip_edges(), "sub": parts[1].strip_edges() if parts.size() > 1 else ""}
		"calendar":
			var file := ""
			var when := arg
			var re := RegEx.create_from_string("^([A-Za-z_][\\w\\-]*):(.+)$")
			var m := re.search(arg)
			if m != null:
				file = m.get_string(1)
				when = m.get_string(2)
			var norm := normalize_when(when)
			if norm == "":
				return bad.call("calendar 錨點的時間格式：月/日 或 月/日 時:分（例：3/5 21:00）")
			return {"ok": true, "error": "", "type": "calendar", "file": file, "when": norm}
	return bad.call("未知的錨點種類「%s」（可用：header、sidebar、msg、file、calendar）" % kind)


## "3/05 9:00" -> "3/5 09:00"; "3/5" -> "3/5"; invalid -> "".
static func normalize_when(s: String) -> String:
	var re := RegEx.create_from_string("^\\s*(\\d{1,2})/(\\d{1,2})(?:\\s+(\\d{1,2}):(\\d{2}))?\\s*$")
	var m := re.search(s)
	if m == null:
		return ""
	var out := "%d/%d" % [int(m.get_string(1)), int(m.get_string(2))]
	if m.get_string(3) != "":
		out += " %02d:%02d" % [int(m.get_string(3)), int(m.get_string(4))]
	return out
