class_name Hotspots
extends RefCounted
## Resolves the story's capture hotspots (`@hotspot clue | anchors | condition`)
## to rects on screen. Anchors are bound to UI ELEMENTS, never to screen
## coordinates: every capturable element is tagged with CaptureRules.tag(node,
## key) when it is built, and an anchor id (CaptureRules.parse_anchor) is
## matched against those tags at the moment of capture, so the layout can
## change freely (breakpoints, zoom, scrolling).
##
## Only what the player can see counts: the element must be visible, its rect
## is clipped by every clipping ancestor (scroll areas) and the window, and
## modal layers decide the scope (scope()).

var main: Control   # the main screen (duck-typed: _viewed, _file_id, _file_title, runner, overlays)


func _init(m: Control) -> void:
	main = m


func _gs() -> Node:
	return main.get_node("/root/GameState")


## All authored hotspots: [{clue, anchors: Array, cond, line}].
func all() -> Array:
	return _gs().defs.get("hotspots", [])


func is_active(h: Dictionary) -> bool:
	var c := String(h.get("cond", "")).strip_edges()
	return c == "" or main.runner.eval_condition(c)


## "none": something modal is open (board, thought history, drawer, title card,
## end overlay) -> nothing can be captured. "file": the file viewer is open ->
## only its content. "all": the chat screen (header, session list, messages).
func scope() -> String:
	if main.overlay.visible or main.board.is_open() or main.thought_box.is_history_open() \
			or main._drawer_open or main.support_covers_chat() or main._title_card.visible:
		return "none"
	if main.file_viewer.visible:
		return "file"
	return "all"


## On-screen rects of an anchor id right now: [{rect: Rect2, who: String}].
func resolve(anchor: String) -> Array:
	var a := CaptureRules.parse_anchor(anchor)
	if not a.ok:
		return []
	var sc := scope()
	if sc == "none":
		return []
	match a.type:
		"header":
			if sc != "all" or main._viewed.is_empty():
				return []
			if a.char != "" and String(main._viewed.char.id) != a.char:
				return []
			return _rects_for("header." + a.part, String(main._viewed.name))
		"sidebar":
			return [] if sc != "all" else _rects_for("sidebar:" + a.char)
		"msg":
			return [] if sc != "all" else _rects_for("msg:" + a.ref)
		"file", "calendar":
			if sc != "file" or (a.file != "" and a.file != main._file_id):
				return []
			var who := String(main._file_title)
			if a.type == "calendar":
				return _rects_for("calendar:" + a.when, who)
			if a.sub == "":
				return _rects_for("file.root", who)
			if a.sub.is_valid_int():
				var cells := _rects_for("file.row:" + a.sub, who)
				if cells.size() > 0:
					var u: Rect2 = cells[0].rect
					for c in cells:
						u = u.merge(c.rect)
					return [{"rect": u, "who": who}]
				return _paragraph(int(a.sub), who)
			return _rects_for("file.field:" + a.sub, who)
	return []


## Every active hotspot's visible rects: [{hotspot, rect, who}].
func targets() -> Array:
	var out: Array = []
	for h in all():
		if not is_active(h):
			continue
		for an in h.anchors:
			for t in resolve(String(an)):
				out.append({"hotspot": h, "rect": t.rect, "who": t.who})
	return out


## Targets under a point, smallest first (right-click).
func at_point(p: Vector2) -> Array:
	var out := targets().filter(func(t): return t.rect.has_point(p))
	out.sort_custom(func(x, y): return x.rect.get_area() < y.rect.get_area())
	return out


## Targets the selection fully contains (box capture).
func enclosed_by(sel: Rect2) -> Array:
	return targets().filter(func(t): return CaptureRules.encloses(sel, t.rect))


## True if the point is on a capturable element in scope (a right-click there
## without a hotspot is a miss).
func surface_at(p: Vector2) -> bool:
	var sc := scope()
	if sc == "none":
		return false
	for n in main.get_tree().get_nodes_in_group(CaptureRules.GROUP_SURFACE):
		if not (n is Control) or not main.is_ancestor_of(n):
			continue
		if (sc == "file") != main.file_viewer.is_ancestor_of(n):
			continue
		if visible_rect(n).has_point(p):
			return true
	return false


func _rects_for(key: String, who := "") -> Array:
	var out: Array = []
	for n in main.get_tree().get_nodes_in_group(CaptureRules.GROUP_ANCHOR):
		if not (n is Control) or not main.is_ancestor_of(n):
			continue
		if String(n.get_meta(CaptureRules.META_KEY, "")) != key:
			continue
		var r := visible_rect(n)
		if r.has_area():
			out.append({"rect": r, "who": who if who != "" else String(n.get_meta(CaptureRules.META_WHO, ""))})
	return out


## Line n (1-based) of the open file's body text: a sub-rect of the label.
func _paragraph(n: int, who: String) -> Array:
	for node in main.get_tree().get_nodes_in_group(CaptureRules.GROUP_ANCHOR):
		if not (node is RichTextLabel) or String(node.get_meta(CaptureRules.META_KEY, "")) != "file.body":
			continue
		var l: RichTextLabel = node
		var cnt := l.get_paragraph_count()
		if n < 1 or n > cnt:
			return []
		var y0 := l.get_paragraph_offset(n - 1)
		var y1 := l.get_paragraph_offset(n) if n < cnt else float(l.get_content_height())
		var g := l.get_global_rect()
		var r := visible_rect(l, Rect2(g.position + Vector2(0, y0), Vector2(g.size.x, maxf(y1 - y0, 1.0))))
		return [{"rect": r, "who": who}] if r.has_area() else []
	return []


## The part of `r` (default: the element's own rect) the player can see:
## clipped by every clipping ancestor (scroll areas, panels) and the window.
static func visible_rect(c: Control, r = null) -> Rect2:
	if not c.is_visible_in_tree():
		return Rect2()
	var rr: Rect2 = c.get_global_rect() if r == null else r
	var p := c.get_parent()
	while p != null:
		if p is Control and p.clip_contents:
			rr = rr.intersection(p.get_global_rect())
		p = p.get_parent()
	return rr.intersection(c.get_viewport_rect())
