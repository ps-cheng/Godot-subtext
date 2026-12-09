class_name HintAgent
extends RefCounted
## The hint agent (working name LYCORIS, 彼岸花): an older company AI the
## player can ask about THE CONVERSATION BEING VIEWED. Spec: docs/機制構想.md
## 「提示 agent」, authoring: docs/寫作指南.md「提示」.
##   - persistent button (ThoughtBox.hint_button, right of 「紀錄 H」); always
##     clickable except while LYCORIS is speaking / the chapter-end overlay
##   - ONE hint per @hint entry, one cost (GameState.HINT_COST):
##       @hint id | 工作階段[, …] | 條件 | 文字（\n＝換一句，最多 3 句）
##   - a hint belongs to sessions (角色id / 角色id#N) and is offered only for
##     the session being viewed, never while that conversation is revealing
##     something, and only once the player has SEEN what it talks about.
##     The viewed conversation's phase (main.gd hint_phase()):
##       "choice" choices are up, or the session has ended
##       "pause"  an IRIS thought is waiting for a click
##       "busy"   messages are still coming (typing / revealing)
##     anchored hint (its condition uses seen("ref"), not negated): phase
##       "choice" or "pause" (the anchor message has been displayed)
##     no anchor: phase "choice" only
##   - first applicable hint not bought yet (file order) -> pay, show it;
##     all applicable ones bought -> the one bought LAST again, free (with a
##     「重述」 lead-in); none -> an in-character "nothing new" line, free
##   - the in-character lines: story/<lang>/lycoris_lines.txt (pick_line)
##   - shown in the IRIS zone: ThoughtBox.interject(SPEAKER, lines) swaps the
##     portrait / border / name plate to the agent, then back to IRIS
## Character (do NOT reveal in play): secretly the v1 remnant. A senior AI
## colleague of IRIS («v2»): opinions, a short reason, dry humour, a bit
## old-fashioned and formal; habits from "the old days"; now and then an odd
## detail (a timestamp from 3/5). Its hints are always right.

const SPEAKER := "lycoris"
const COLOR := Color("d8434e")          # spider-lily red
## Optional art: <ART_DIR>/<state>.png (neutral, thinking, happy, …), else
## the procedural placeholder (IrisPortrait shape "lycoris").
const ART_DIR := "res://assets/agents/lycoris"
## Line pools (see the file's header). Kinds: none, wait, ended, replay, tokens.
const LINES_FILE := "lycoris_lines.txt"
const KINDS := ["none", "wait", "ended", "replay", "tokens"]
## Used when the file is missing / a pool is empty.
const FALLBACK := {
	"none": "目前沒有要補充的。",
	"wait": "等對方說完。",
	"ended": "這段對話已經結束了。我沒有要補充的。",
	"replay": "剛才說過的，我再說一次。",
	"tokens": "有一則建議，要 %d Token。你的餘額不夠。",
}

var pools := {}       # kind -> [String]
var errors: Array = []
var _last := {}       # kind -> index of the last line picked (no repeats in a row)


## Look of the agent for ThoughtBox.add_speaker().
static func speaker_def() -> Dictionary:
	return {
		"name": "LYCORIS",
		"head": TranslationServer.translate("UI_HINT_HEAD"),
		"color": COLOR,
		"shape": "lycoris",
		"art": ART_DIR,
		"sound": "think",
	}


## True if hint `h` (parser defs.hints entry) belongs to the n-th session
## with `char_id`.
static func for_session(h: Dictionary, char_id: String, nth: int) -> bool:
	for s in h.get("sessions", []):
		if String(s.char) == char_id and (int(s.nth) == 0 or int(s.nth) == nth):
			return true
	return false


## True if hint `h` may be offered in that phase (see above).
static func phase_ok(h: Dictionary, phase: String) -> bool:
	if phase == "choice":
		return true
	return phase == "pause" and not h.get("anchors", []).is_empty()


## What a press would do for the viewed session.
##   hints: defs.hints; char_id / nth: the viewed session; phase: "choice" |
##   "pause" | "busy" (see above); cond: Callable(String) -> bool (the
##   runner's eval_condition); gs: GameState (hint_bought).
## Returns {kind: "new" | "replay" | "none", id, lines} (replay: the applicable
## hint bought most recently).
static func pick(hints: Array, char_id: String, nth: int, phase: String, cond: Callable, gs: Node) -> Dictionary:
	var replay := {}
	for h in hints:
		if not for_session(h, char_id, nth) or not phase_ok(h, phase):
			continue
		if String(h.cond).strip_edges() != "" and not cond.call(String(h.cond)):
			continue
		if not gs.hint_bought(String(h.id)):
			return {"kind": "new", "id": String(h.id), "lines": h.lines}
		var order := int(gs.hints_bought.get(String(h.id), 0))
		if replay.is_empty() or order > int(replay.order):
			replay = {"kind": "replay", "id": String(h.id), "lines": h.lines, "order": order}
	if not replay.is_empty():
		return replay
	return {"kind": "none", "id": "", "lines": []}


# ---------------------------------------------------------------- in-character lines

static func load_file(path: String) -> HintAgent:
	var a := HintAgent.new()
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		a.errors.append("無法開啟 %s" % path)
	else:
		a.parse(f.get_as_text())
	return a


## One line per entry; `[when=kind]` before the line picks the pool (no tag =
## none); `#` comments, blank lines ignored.
func parse(src: String) -> void:
	pools.clear()
	for k in KINDS:
		pools[k] = []
	var n := 0
	for raw in src.replace("\r\n", "\n").split("\n"):
		n += 1
		var t := String(raw).strip_edges()
		if t == "" or t.begins_with("#"):
			continue
		var kind := "none"
		if t.begins_with("[when="):
			var close := t.find("]")
			if close > 0:
				kind = t.substr(6, close - 6).strip_edges()
				t = t.substr(close + 1).strip_edges()
			if not KINDS.has(kind):
				errors.append("%s 第 %d 行：未知的 [when=%s]（%s）" % [LINES_FILE, n, kind, " / ".join(KINDS)])
				continue
		if t != "":
			pools[kind].append(t)
	for e in errors:
		push_warning(e)


## A line for `kind` (the "tokens" pool gets the cost through %d), never the
## same as the previous pick of that pool. Empty pool: "wait" / "ended" fall
## back to "none", then FALLBACK.
func pick_line(kind: String, cost := 0) -> String:
	var k := kind
	var pool: Array = pools.get(k, [])
	if pool.is_empty() and (k == "wait" or k == "ended"):
		k = "none"
		pool = pools.get(k, [])
	var t := ""
	if pool.is_empty():
		t = String(FALLBACK.get(kind, FALLBACK.none))
	else:
		var i := randi() % pool.size()
		if pool.size() > 1 and i == int(_last.get(k, -1)):
			i = (i + 1 + randi() % (pool.size() - 1)) % pool.size()
		_last[k] = i
		t = String(pool[i])
	if t.contains("%d"):
		t = t.replace("%d", str(cost))
	return t
