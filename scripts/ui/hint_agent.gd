class_name HintAgent
extends RefCounted
## The hint agent (working name LYCORIS, 彼岸花): another company AI the player
## can pay to get a hint. Spec: docs/機制構想.md「提示 agent」.
##   - persistent button (ThoughtBox's 「提示」 button, right of 「紀錄 H」)
##   - hints per puzzle, authored in the story file:
##       @hint id | 條件 | 第 1 層（輕推）| 第 2 層（方向）| 第 3 層（答案）
##     the FIRST @hint (file order) whose condition holds and that still has
##     tiers left is used; when every active one is fully bought, the first
##     active one replays its last tier for free
##   - tier costs: GameState.HINT_COSTS (10 / 25 / 50); usage: GameState.hint_log
##   - shown in the IRIS zone: ThoughtBox.interject(SPEAKER, lines) swaps the
##     portrait / border / name plate to the agent, then back to IRIS
## Character (do NOT reveal in play): secretly the v1 remnant. Dry, formal,
## slightly old-fashioned corporate assistant; calls IRIS 「v2」; now and
## then an odd detail (a timestamp from 3/5). Its hints are always right.

const SPEAKER := "lycoris"
const COLOR := Color("d8434e")          # spider-lily red
## Optional art: <ART_DIR>/<state>.png (neutral, thinking, happy, …), else
## the procedural placeholder (IrisPortrait shape "lycoris").
const ART_DIR := "res://assets/agents/lycoris"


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


## What the hint button would do now.
##   hints: defs.hints; cond: Callable(String) -> bool; gs: GameState.
## Returns {ok, id, tier (1-based), tiers (count), cost, replay, reason}
## (reason: "none" | "tokens" when not ok).
static func next(hints: Array, cond: Callable, gs: Node) -> Dictionary:
	var first_active := {}
	for h in hints:
		if String(h.cond).strip_edges() != "" and not cond.call(String(h.cond)):
			continue
		var bought := int(gs.hint_tiers.get(String(h.id), 0))
		var n: int = h.tiers.size()
		if first_active.is_empty():
			first_active = h
		if bought < n:
			var cost: int = gs.hint_cost(String(h.id), bought + 1)
			var ok: bool = cost <= int(gs.tokens())
			return {"ok": ok, "id": String(h.id), "tier": bought + 1, "tiers": n, "cost": cost, "replay": false, "reason": "" if ok else "tokens"}
	if not first_active.is_empty():
		var n2: int = first_active.tiers.size()
		return {"ok": true, "id": String(first_active.id), "tier": n2, "tiers": n2, "cost": 0, "replay": true, "reason": ""}
	return {"ok": false, "id": "", "tier": 0, "tiers": 0, "cost": 0, "replay": false, "reason": "none"}


## The lines of a tier ([String]).
static func lines_of(hints: Array, id: String, tier: int) -> Array:
	for h in hints:
		if String(h.id) == id and tier >= 1 and tier <= h.tiers.size():
			return h.tiers[tier - 1]
	return []
