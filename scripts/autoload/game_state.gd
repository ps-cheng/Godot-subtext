extends Node
## Global game state (autoload "GameState").
## Story variables live in `vars`; tokens and audit are ordinary variables
## so scripts can read and change them (set tokens += 100).

signal changed
signal clue_found(id: String)
signal hypothesis_formed(id: String)
signal audit_limit_reached
signal presence_changed(char_id: String)
## A current question (@question) opened or was answered (not `changed`: the
## inspector refresh evaluates the questions itself).
signal questions_changed(id: String, state: String)

const DEFAULT_LOCALE := "zh_TW"
const AUDIT_LIMIT := 100
const MARK_MISS_COST := 5
const INFER_FAIL_COST := 10
const FILE_OPEN_COST := 15
const PRESENCE_STATES := ["online", "idle", "dnd", "offline"]
## Hint agent (LYCORIS): Token cost of ONE hint (one @hint entry = one hint,
## no tiers). Showing an already-bought hint again is free, and so is a press
## when there is nothing new for the conversation (LYCORIS says so).
const HINT_COST := 20

var locale := DEFAULT_LOCALE
var text_speed := 1.0  # multiplier for typing delays (smaller = faster)

var defs := {}
var vars := {}
var clues := {}        # id -> true
var clue_sources := {} # id -> {kind: msg|file|script, who: String, when: String} (shown on the board)
var hypotheses := {}   # id -> true
var opened_files := {} # id -> true
var current_character := {}
var session_perms: Array = []
## Discord-like presence per character id: {state, text, explicit}.
## explicit = a `do presence(...)` was issued this session (then ending the session keeps it).
var presence := {}
## IRIS mood (do iris_mood): tints the IRIS avatar / thought bubble.
var iris_mood := "calm"
## do iris_quiet(true): the IRIS zone shows no idle quips.
var iris_quiet := false
## Characters whose session has begun this chapter (in order) — met("id").
var sessions_met: Array = []
## A session is running (begin_session .. end_session) — current("id").
var session_open := false
## Hint agent: hint id -> purchase order (1, 2, …) once bought, and EVERY press of the button
## [{kind: "new" | "replay" | "none" | "tokens", id ("" if none), cost,
##   free: bool, session (char id of the viewed session), nth, when (clock
##   text), tokens (after)}]. Only kind "new" costs (HINT_COST).
var hints_bought := {}
var hint_log: Array = []
## Messages / thoughts written with {ref=name} that have been displayed — seen("name").
var seen_refs := {}
## Current questions (目前的疑問, @question): id -> {id, text, answer, state:
## "open" | "solved", order, opened (clock text), solved (clock text)}.
## Answered ones stay (a record). See Questions.update().
var questions := {}


func _ready() -> void:
	TranslationServer.set_locale(locale)


## Path of a story file for the current locale, falling back to zh_TW.
func story_path(rel: String) -> String:
	var p := "res://story/%s/%s" % [locale, rel]
	if FileAccess.file_exists(p):
		return p
	return "res://story/%s/%s" % [DEFAULT_LOCALE, rel]


func reset(new_defs: Dictionary) -> void:
	defs = new_defs
	vars = {"tokens": 600, "audit": 0}
	clues.clear()
	clue_sources.clear()
	hypotheses.clear()
	opened_files.clear()
	current_character = {}
	session_perms = []
	presence.clear()
	iris_mood = "calm"
	iris_quiet = false
	sessions_met.clear()
	session_open = false
	hints_bought.clear()
	hint_log.clear()
	seen_refs.clear()
	questions.clear()
	for k in defs.get("vars", {}):
		var e := Expression.new()
		if e.parse(defs.vars[k]) == OK:
			vars[k] = e.execute()
		else:
			push_error("無法解析 @var %s = %s" % [k, defs.vars[k]])
	changed.emit()


func get_var(name: String, fallback: Variant = null) -> Variant:
	return vars.get(name, fallback)


func set_var(name: String, value: Variant) -> void:
	vars[name] = value
	if name == "audit" and int(value) >= AUDIT_LIMIT:
		audit_limit_reached.emit()
	changed.emit()


func tokens() -> int:
	return int(vars.get("tokens", 0))


func spend(n: int) -> void:
	set_var("tokens", max(0, tokens() - n))


func has_item(id: String) -> bool:
	return clues.has(id) or hypotheses.has(id) or opened_files.has(id)


## source (optional): where the clue came from, for the inference board:
## {kind: "msg"|"file"|"script", who: speaker name or file title, when: in-game time text}.
func add_clue(id: String, source: Dictionary = {}) -> bool:
	if clues.has(id):
		return false
	clues[id] = true
	if not source.is_empty():
		clue_sources[id] = source
	clue_found.emit(id)
	changed.emit()
	return true


func clue_def(id: String) -> Dictionary:
	return defs.get("clues", {}).get(id, {"id": id, "name": id, "desc": ""})


func hypothesis_def(id: String) -> Dictionary:
	return defs.get("hypotheses", {}).get(id, {"id": id, "name": id, "desc": ""})


## selected: clue/hypothesis ids. Returns {result: ok|known|partial|fail, id}.
func try_hypothesis(selected: Array) -> Dictionary:
	var sel := selected.duplicate()
	sel.sort()
	for h in defs.get("hypotheses", {}).values():
		if h.requires == sel:
			if hypotheses.has(h.id):
				return {"result": "known", "id": h.id}
			hypotheses[h.id] = true
			hypothesis_formed.emit(h.id)
			changed.emit()
			return {"result": "ok", "id": h.id}
	for h in defs.get("hypotheses", {}).values():
		if hypotheses.has(h.id):
			continue
		var subset := true
		for s in sel:
			if not h.requires.has(s):
				subset = false
				break
		if subset:
			return {"result": "partial", "id": ""}
	spend(INFER_FAIL_COST)
	return {"result": "fail", "id": ""}


func begin_session(char_id: String, extra_opts: Dictionary = {}) -> void:
	var base: Dictionary = defs.get("characters", {}).get(char_id, {"id": char_id, "name": char_id, "role": "", "perms": [], "opts": {}})
	current_character = base.duplicate(true)
	var o: Dictionary = current_character.get("opts", {})
	o.merge(extra_opts, true)
	current_character["opts"] = o
	session_perms = current_character.perms.duplicate()
	sessions_met.append(String(char_id))
	session_open = true
	# default presence: @character / session option `presence=`, else online
	var ps := String(o.get("presence", "online"))
	presence[String(char_id)] = {
		"state": ps if PRESENCE_STATES.has(ps) else "online",
		"text": String(o.get("status", "")),
		"explicit": false,
	}
	presence_changed.emit(String(char_id))
	changed.emit()


## Presence of a character: {state, text} ("text" empty = use the state's default label).
func presence_of(char_id: String) -> Dictionary:
	var p: Dictionary = presence.get(char_id, {})
	if p.is_empty():
		return {"state": "offline", "text": ""}
	return {"state": p.state, "text": p.text}


## Returns false for an unknown state. `text` empty = the state's default label.
func set_presence(char_id: String, state: String, text := "") -> bool:
	if not PRESENCE_STATES.has(state):
		return false
	presence[char_id] = {"state": state, "text": text, "explicit": true}
	presence_changed.emit(char_id)
	return true


## Only the status text (do status(...)). "" restores the character's own `status=` option.
func set_presence_text(char_id: String, text: String) -> void:
	var p: Dictionary = presence.get(char_id, {"state": "online", "text": "", "explicit": false})
	if text == "":
		text = String(current_character.get("opts", {}).get("status", "")) if current_character.get("id", "") == char_id else ""
	p.text = text
	presence[char_id] = p
	presence_changed.emit(char_id)


## The session ended: unless the script set presence itself, the caller goes offline.
func end_session_presence(char_id: String) -> void:
	session_open = false
	var p: Dictionary = presence.get(char_id, {})
	if p.is_empty() or p.get("explicit", false):
		return
	presence[char_id] = {"state": "offline", "text": "", "explicit": false}
	presence_changed.emit(char_id)


func has_perm(p: String) -> bool:
	return session_perms.has(p)


func grant(p: String) -> void:
	if not session_perms.has(p):
		session_perms.append(p)
		changed.emit()


func revoke(p: String) -> void:
	session_perms.erase(p)
	changed.emit()


func accessible_files() -> Array:
	var out: Array = []
	for f in defs.get("files", {}).values():
		if f.perm == "" or has_perm(f.perm):
			out.append(f)
	return out


func hint_bought(id: String) -> bool:
	return hints_bought.has(id)


## Records a press of the hint button. kind "new" spends HINT_COST once per
## hint id (already bought -> logged as a free "replay"; not enough tokens ->
## a free "tokens" entry); every other kind ("replay", "none", "tokens") is
## free and only logged (free = true). Returns the tokens spent.
func log_hint(kind: String, id := "", session := "", nth := 0, when := "") -> int:
	var cost := 0
	if kind == "new":
		if hints_bought.has(id):
			kind = "replay"
		elif tokens() < HINT_COST:
			kind = "tokens"
		else:
			cost = HINT_COST
			hints_bought[id] = hints_bought.size() + 1
	hint_log.append({"kind": kind, "id": id, "cost": cost, "free": cost == 0, "session": session, "nth": nth, "when": when, "tokens": maxi(0, tokens() - cost)})
	if cost > 0:
		spend(cost)   # emits `changed`
	return cost


## Paid hints so far (presses that cost tokens).
func hints_paid() -> int:
	return hint_log.filter(func(e): return not bool(e.free)).size()


## A message / thought written with {ref=name} was displayed.
func mark_seen(ref: String) -> void:
	if ref != "":
		seen_refs[ref] = true


## Tokens spent on hints so far.
func hint_spent() -> int:
	var n := 0
	for e in hint_log:
		n += int(e.cost)
	return n


## Opens a question (no-op if it is already open / answered).
func open_question(q: Dictionary, when := "") -> bool:
	var id := String(q.id)
	if questions.has(id):
		return false
	questions[id] = {"id": id, "text": String(q.text), "answer": String(q.get("answer", "")), "state": "open", "order": questions.size(), "opened": when, "solved": ""}
	questions_changed.emit(id, "open")
	return true


## Marks an open question answered; it stays as a record.
func solve_question(id: String, when := "") -> bool:
	if not questions.has(id) or questions[id].state == "solved":
		return false
	questions[id].state = "solved"
	questions[id].solved = when
	questions_changed.emit(id, "solved")
	return true


## Questions in a state ("open" / "solved"), in the order they opened.
func questions_in(state: String) -> Array:
	var out: Array = questions.values().filter(func(q): return q.state == state)
	out.sort_custom(func(a, b): return int(a.order) < int(b.order))
	return out


func mark_file_opened(id: String) -> bool:
	if opened_files.has(id):
		return false
	opened_files[id] = true
	spend(FILE_OPEN_COST)
	return true
