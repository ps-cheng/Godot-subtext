class_name Questions
extends RefCounted
## Current questions (目前的疑問): authored with
##   @question id | 問句 | 開啟條件 | 解答條件 | 解答（可省略）
## (docs/寫作指南.md「目前的疑問」). A question appears on the board once its
## open condition is true (empty = from the start) and is answered once its
## solve condition is true (empty = not in this chapter); answered questions
## stay as a record. Both are monotonic: a question never closes again.
## State lives in GameState.questions; main.gd calls update() whenever the
## state may have changed (GameState.changed, presence, session start).


## Opens / answers what the conditions allow now. eval(cond) -> bool.
## Returns {opened: [id…], solved: [id…]}.
static func update(defs_q: Array, eval: Callable, gs: Object, when := "") -> Dictionary:
	var opened: Array = []
	var solved: Array = []
	for q in defs_q:
		var id := String(q.id)
		if not gs.questions.has(id):
			if String(q.open) != "" and not eval.call(String(q.open)):
				continue
			gs.open_question(q, when)
			opened.append(id)
		if gs.questions[id].state == "open" and String(q.solve) != "" and eval.call(String(q.solve)):
			gs.solve_question(id, when)
			solved.append(id)
	return {"opened": opened, "solved": solved}
