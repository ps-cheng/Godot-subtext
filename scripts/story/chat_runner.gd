class_name ChatRunner
extends Node
## Executes a parsed .chat script.
## Step machine: the runner emits a request, then stops until the UI calls
## advance() (after showing a message / waiting) or choose(index).
##
## Public methods below the "script commands" line can be called from scripts
## with `do ...` and used inside conditions (`[if has("x")]`).

signal message_requested(msg: Dictionary)
signal choices_requested(options: Array)
signal wait_requested(seconds: float)
signal session_started(character: Dictionary, time_text: String)
signal session_ended
signal clock_changed(time_text: String)
signal status_changed(status_text: String)
signal file_open_requested(file_id: String)
signal game_over_requested(text: String)
signal chapter_end_requested(title: String, text: String)
signal script_error(text: String)
signal iris_mood_changed(mood: String)
signal iris_quiet_changed(quiet: bool)
signal finished

## Allowed `do iris_mood(...)` names (colours: ThoughtBox.MOODS).
const IRIS_MOODS := ["calm", "cold", "uneasy", "alert"]

var data := {}
var gs: Node  # the GameState autoload (looked up so tests can run with -s)
var _stack: Array = []        # frames: {block: Array, i: int}
var _pending_options: Array = []
var _blocked := false         # a `do` command asked the UI to respond
var _halted := false
var _busy := false
var _again := false


func start(script_data: Dictionary, label := "", state: Node = null) -> void:
	data = script_data
	gs = state if state != null else get_node("/root/GameState")
	_halted = false
	_stack = [{"block": data.body, "i": 0}]
	if label != "":
		_jump(label)
	_continue()


## UI calls this when a message has been shown or a wait has elapsed.
func advance() -> void:
	_continue()


func choose(index: int) -> void:
	if index < 0 or index >= _pending_options.size():
		return
	var opt: Dictionary = _pending_options[index]
	_pending_options = []
	gs.spend(int(opt.cost))
	_stack.append({"block": opt.body, "i": 0})
	_continue()


func is_halted() -> bool:
	return _halted


# ---------------------------------------------------------------- core loop

func _continue() -> void:
	if _busy:
		_again = true  # called from a synchronous signal handler; resume after this pass
		return
	_busy = true
	_again = true
	while _again and not _halted:
		_again = false
		_run_until_blocked()
	_busy = false


func _run_until_blocked() -> void:
	while not _halted:
		var st = _next_statement()
		if st == null:
			_halted = true
			finished.emit()
			break
		match st.type:
			"label":
				pass
			"jump":
				if st.target == "END":
					_halted = true
					finished.emit()
				else:
					_jump(st.target)
			"set":
				_exec_set(st)
			"do":
				_blocked = false
				_eval(st.expr, st.line)
				if _blocked or _halted:
					break
			"if":
				var body = st["else"]
				for br in st.branches:
					if _truthy(_eval(br.cond, st.line)):
						body = br.body
						break
				_stack.append({"block": body, "i": 0})
			"msg":
				message_requested.emit(_build_message(st))
				break
			"choice":
				_offer_choices(st)
				break


func _next_statement():
	while _stack.size() > 0:
		var fr: Dictionary = _stack.back()
		if fr.i < fr.block.size():
			var st = fr.block[fr.i]
			fr.i += 1
			return st
		_stack.pop_back()
	return null


func _jump(label: String) -> void:
	if not data.labels.has(label):
		_error("找不到標籤 ~ %s" % label)
		_halted = true
		return
	_stack = [{"block": data.body, "i": int(data.labels[label]) + 1}]


func _offer_choices(st: Dictionary) -> void:
	var shown: Array = []
	for o in st.options:
		if o.cond == "" or _truthy(_eval(o.cond, o.line)):
			shown.append(o)
	if shown.is_empty():
		_error("第 %d 行：沒有任何可選的選項" % st.line)
		_halted = true
		return
	_pending_options = shown
	var view: Array = []
	for o in shown:
		view.append({
			"text": o.text,
			"cost": o.cost,
			"affordable": int(o.cost) <= gs.tokens(),
			"unlocked_by_condition": o.cond != "",
			"deduction": o.cond.contains("has("),
			"perms": _perms_in(o.cond),
			"has": _has_in(o.cond),          # ids tested with has("…") (e.g. a hypothesis that unlocked it)
			"key": "%s:%d" % [data.get("source", ""), int(o.line)],   # stable id of this option in the script
		})
	choices_requested.emit(view)


## Permission names used in a condition, e.g. perm("finance") -> ["finance"].
func _perms_in(cond: String) -> Array:
	var out: Array = []
	var re := RegEx.new()
	re.compile("perm\\(\\s*\"([^\"]+)\"\\s*\\)")
	for m in re.search_all(cond):
		out.append(m.get_string(1))
	return out


## Ids tested in a condition with has("…"), e.g. has("h1") and has("x") -> ["h1", "x"].
func _has_in(cond: String) -> Array:
	var out: Array = []
	var re := RegEx.new()
	re.compile("(?<![\\w.])has\\(\\s*\"([^\"]+)\"\\s*\\)")
	for m in re.search_all(cond):
		out.append(m.get_string(1))
	return out


func _build_message(st: Dictionary) -> Dictionary:
	var speaker: String = st.speaker
	var kind := "human"
	var name := speaker
	match speaker:
		"AI", "ai", "IRIS":
			kind = "ai"
			name = "IRIS"
		"系統", "sys", "system":
			kind = "sys"
		"思考", "think":
			kind = "think"
		_:
			var ch := _find_character(speaker)
			if not ch.is_empty():
				name = ch.name
				speaker = ch.id
	var text: String = st.text
	if kind == "ai" and text.begins_with("「") and text.ends_with("」"):
		text = text.substr(1, text.length() - 2)  # choice labels quote speech; bubbles don't
	return {"kind": kind, "speaker": speaker, "name": name, "text": text, "spans": st.spans, "attrs": st.attrs}


func _find_character(s: String) -> Dictionary:
	var chars: Dictionary = data.defs.characters
	if chars.has(s):
		return chars[s]
	for c in chars.values():
		if c.name == s:
			return c
	return {}


# ---------------------------------------------------------------- expressions

func _eval(expr_str: String, line: int) -> Variant:
	var e := Expression.new()
	var names := PackedStringArray(gs.vars.keys())
	if e.parse(expr_str, names) != OK:
		_error("第 %d 行：運算式錯誤「%s」：%s" % [line, expr_str, e.get_error_text()])
		return null
	var r = e.execute(gs.vars.values(), self, false)
	if e.has_execute_failed():
		_error("第 %d 行：執行失敗「%s」：%s" % [line, expr_str, e.get_error_text()])
		return null
	return r


func _exec_set(st: Dictionary) -> void:
	var v = _eval(st.expr, st.line)
	if v == null:
		return
	var name: String = st.var
	match st.op:
		"=":
			gs.set_var(name, v)
		"+=":
			gs.set_var(name, gs.get_var(name, 0) + v)
		"-=":
			gs.set_var(name, gs.get_var(name, 0) - v)


static func _truthy(v: Variant) -> bool:
	return v != null and bool(v)


func _error(t: String) -> void:
	var msg := "%s — %s" % [data.get("source", ""), t]
	push_error(msg)
	script_error.emit(msg)


# ================================================================ script commands
# Usable in `do ...` lines and conditions.

## True if a clue, hypothesis or opened file with this id exists.
func has(id: String) -> bool:
	return gs.has_item(id)


## True if the current session has this permission.
func perm(p: String) -> bool:
	return gs.has_perm(p)


func get_v(name: String) -> Variant:
	return gs.get_var(name)


## True if the character's presence is `state` (online / idle / dnd / offline).
## For conditions, e.g. a hotspot: presence_is("chen", "online")
func presence_is(char_id: String, state: String) -> bool:
	return String(gs.presence_of(char_id).state) == state


## True once a session with this character has begun in this chapter.
## For conditions, e.g. a @hint: met("xu")
func met(char_id: String) -> bool:
	return gs.sessions_met.has(char_id)


## True while the running session is with this character (not ended yet).
func current(char_id: String) -> bool:
	return bool(gs.session_open) and String(gs.current_character.get("id", "")) == char_id


## True once the message / thought written with {ref=name} has been displayed
## (this chapter). The anchor of a @hint: seen("lin_seat").
func seen(ref: String) -> bool:
	return gs.seen_refs.has(ref)


## Hint agent: the player bought hint `id`.  [if hint_bought("h_seat")]
func hint_bought(id: String) -> bool:
	return gs.hints_bought.has(id)


## Hint agent: number of PAID hints this chapter (free presses do not count).
func hints_used() -> int:
	return gs.hints_paid()


## Evaluates a condition like an option's [if …] (used for @hotspot conditions).
## Empty = true. Errors are reported like any script error and count as false.
func eval_condition(cond: String) -> bool:
	if cond.strip_edges() == "" or data.is_empty():
		return cond.strip_edges() == ""
	return _truthy(_eval(cond, 0))


## Starts a new session with a character. Blocks until the UI calls advance().
## time_text: the in-game clock shown in the header, e.g. "3/16（二）02:13".
## options: extra display options for this session only, e.g. "ghost" or
## "status=帳號狀態：已停用" (merged over the character's own options).
func session(char_id: String, time_text := "", options := "") -> void:
	if not data.defs.characters.has(char_id):
		_error("未定義的角色：%s" % char_id)
	gs.begin_session(char_id, ChatScriptParser.parse_options(options))
	_blocked = true
	session_started.emit(gs.current_character, time_text)


## Sets the in-game clock of the current session (time passes). Non-blocking.
func time(time_text: String) -> void:
	clock_changed.emit(time_text)


## Sets the status line under the caller's name. "" restores the default.
func status(status_text := "") -> void:
	if not gs.current_character.is_empty():
		gs.set_presence_text(String(gs.current_character.id), status_text)
	status_changed.emit(status_text)


## Discord-like presence: state = online | idle | dnd | offline, status_text = custom
## status ("" = the state's default label), char_id = whose (default: the current caller).
## Non-blocking. Examples: do presence("online")  /  do presence("dnd", "會議中")
func presence(state: String, status_text := "", char_id := "") -> void:
	var id := char_id if char_id != "" else String(gs.current_character.get("id", ""))
	if id == "" or not data.defs.characters.has(id):
		_error("presence：未定義的角色「%s」" % id)
		return
	if not gs.set_presence(id, state, status_text):
		_error("presence：狀態必須是 online / idle / dnd / offline，不是「%s」" % state)


func end_session() -> void:
	_blocked = true
	if not gs.current_character.is_empty():
		gs.end_session_presence(String(gs.current_character.id))
	session_ended.emit()


func wait(seconds: float) -> void:
	_blocked = true
	wait_requested.emit(seconds)


func give_clue(id: String) -> void:
	gs.add_clue(id)


func grant(p: String) -> void:
	gs.grant(p)


func revoke(p: String) -> void:
	gs.revoke(p)


## Opens a file in the viewer (the AI looks at it as part of a reply). No token cost.
func open_file(id: String) -> void:
	if not data.defs.files.has(id):
		_error("未定義的檔案：%s" % id)
		return
	gs.opened_files[id] = true
	_blocked = true
	file_open_requested.emit(id)


## IRIS's mood: tints the IRIS avatar and thought bubble (calm / cold / uneasy /
## alert). Non-blocking. Example: do iris_mood("uneasy")
func iris_mood(mood: String) -> void:
	if not IRIS_MOODS.has(mood):
		_error("iris_mood：必須是 %s，不是「%s」" % [" / ".join(IRIS_MOODS), mood])
		return
	if "iris_mood" in gs:
		gs.iris_mood = mood
	iris_mood_changed.emit(mood)


## Tense moments: no idle quips in the IRIS zone ("……" instead) until
## do iris_quiet(false). Non-blocking. Thoughts are still shown.
func iris_quiet(on := true) -> void:
	if "iris_quiet" in gs:
		gs.iris_quiet = bool(on)
	iris_quiet_changed.emit(bool(on))


func game_over(text := "") -> void:
	_halted = true
	game_over_requested.emit(text)


func chapter_end(title := "", text := "") -> void:
	_halted = true
	chapter_end_requested.emit(title, text)
