class_name ChatScriptParser
extends RefCounted
## Parses a .chat story script into a statement tree.
## Format reference: docs/寫作指南.md

const INDENT_SPACES := 4

var errors: Array[String] = []
var defs := {
	"vars": {},        # name -> expression string
	"characters": {},  # id -> {id, name, role, perms:Array, opts:Dictionary}
	"clues": {},       # id -> {id, name, desc, [kind, image, caption, snippet …]} (4th column options)
	"hypotheses": {},  # id -> {id, requires:Array, name, desc}
	"files": {},       # id -> {id, title, perm, path} (type is declared inside the file)
	"hotspots": [],    # [{clue, anchors: Array, cond, line}] — capture targets (see CaptureRules)
	"reviews": [],     # [{char, nth (0 = every session), text, spans, cond, line}] — IRIS zone, ended session viewed
	"hints": [],       # [{id, sessions: [{char, nth (0 = every)}], cond, lines: [String], anchors: [ref], line}] — the hint agent (HintAgent), file order = priority
	"questions": [],   # [{id, text, open, solve, answer, line}] — 目前的疑問 on the board (Questions), file order
}

## Most click-through lines a @hint may have (\n splits). Cost: GameState.HINT_COST.
const HINT_MAX_LINES := 3

## Card kinds a clue may declare with `kind=` (board/board_cards.gd KINDS minus "hypothesis").
const CLUE_KINDS := ["text", "image", "file"]

var _source := "<string>"
var _re_clue := RegEx.new()
var _re_attrs := RegEx.new()
var _re_cond := RegEx.new()
var _re_set := RegEx.new()


func _init() -> void:
	_re_clue.compile("\\[clue=([\\w\\-]+)\\](.*?)\\[/clue\\]")
	_re_attrs.compile("\\{([^{}]*)\\}\\s*$")
	_re_cond.compile("\\[if\\s+(.+?)\\]\\s*$")
	_re_set.compile("^(\\w+)\\s*(\\+=|-=|=)\\s*(.+)$")


func parse_file(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		errors.append("無法開啟劇本：%s" % path)
		return {}
	return parse_text(f.get_as_text(), path)


func parse_text(src: String, source_name := "<string>") -> Dictionary:
	_source = source_name
	var lines: Array = []
	var raw := src.replace("\r\n", "\n").split("\n")
	for i in raw.size():
		var line: String = raw[i]
		var stripped := line.strip_edges()
		if stripped == "" or stripped.begins_with("#") or stripped.begins_with("//"):
			continue
		var indent := 0
		var j := 0
		while j < line.length():
			if line[j] == "\t":
				indent += 1
				j += 1
			elif line.substr(j, INDENT_SPACES) == "    ":
				indent += 1
				j += INDENT_SPACES
			else:
				break
		lines.append({"indent": indent, "text": stripped, "line": i + 1})

	var pos := [0]
	var body := _parse_block(lines, pos, 0)
	var labels := {}
	for k in body.size():
		if body[k].type == "label":
			labels[body[k].name] = k
	_validate(body, labels)
	return {"body": body, "labels": labels, "defs": defs, "source": source_name}


# ---------------------------------------------------------------- rich text

## Strips [clue=id]..[/clue] markup. Returns {text, spans:[{id, from, to}]}.
## Also turns a literal "\n" into a newline.
func parse_rich(text: String) -> Dictionary:
	text = text.replace("\\n", "\n")
	var plain := ""
	var spans: Array = []
	var last := 0
	for m in _re_clue.search_all(text):
		plain += text.substr(last, m.get_start() - last)
		var from := plain.length()
		plain += m.get_string(2)
		spans.append({"id": m.get_string(1), "from": from, "to": plain.length()})
		last = m.get_end()
	plain += text.substr(last)
	return {"text": plain, "spans": spans}


# ---------------------------------------------------------------- blocks

func _parse_block(lines: Array, pos: Array, indent: int) -> Array:
	var out: Array = []
	while pos[0] < lines.size():
		var ln: Dictionary = lines[pos[0]]
		if ln.indent < indent:
			break
		if ln.indent > indent:
			_err(ln, "多餘的縮排")
			pos[0] += 1
			continue
		var t: String = ln.text

		if t.begins_with("@"):
			if indent != 0:
				_err(ln, "@ 定義只能放在最外層")
			_parse_def(ln)
			pos[0] += 1
		elif t.begins_with("~"):
			if indent != 0:
				_err(ln, "標籤 ~ 只能放在最外層")
			out.append({"type": "label", "name": t.substr(1).strip_edges(), "line": ln.line})
			pos[0] += 1
		elif t.begins_with("=>"):
			out.append({"type": "jump", "target": t.substr(2).strip_edges(), "line": ln.line})
			pos[0] += 1
		elif t.begins_with("- "):
			var opts: Array = []
			while pos[0] < lines.size() and lines[pos[0]].indent == indent and String(lines[pos[0]].text).begins_with("- "):
				var oln: Dictionary = lines[pos[0]]
				pos[0] += 1
				var opt := _parse_option(oln)
				var obody := _parse_block(lines, pos, indent + 1)
				opt.body = _finish_option_body(opt, obody, oln.line)
				opts.append(opt)
			out.append({"type": "choice", "options": opts, "line": ln.line})
		elif t.begins_with("if ") or t.begins_with("if("):
			pos[0] += 1
			var node := {"type": "if", "branches": [], "else": [], "line": ln.line}
			node.branches.append({"cond": _strip_colon(t.substr(2)), "body": _parse_block(lines, pos, indent + 1)})
			while pos[0] < lines.size() and lines[pos[0]].indent == indent:
				var t2: String = lines[pos[0]].text
				if t2.begins_with("elif "):
					pos[0] += 1
					node.branches.append({"cond": _strip_colon(t2.substr(4)), "body": _parse_block(lines, pos, indent + 1)})
				elif t2 == "else" or t2 == "else:":
					pos[0] += 1
					node["else"] = _parse_block(lines, pos, indent + 1)
				else:
					break
			out.append(node)
		elif t.begins_with("set "):
			var m := _re_set.search(t.substr(4).strip_edges())
			if m == null:
				_err(ln, "set 格式錯誤，應為：set 變數 += 數值")
			else:
				out.append({"type": "set", "var": m.get_string(1), "op": m.get_string(2), "expr": m.get_string(3).strip_edges(), "line": ln.line})
			pos[0] += 1
		elif t.begins_with("do "):
			out.append({"type": "do", "expr": t.substr(3).strip_edges(), "line": ln.line})
			pos[0] += 1
		else:
			var msg := _parse_message(ln)
			if msg.is_empty():
				_err(ln, "看不懂這一行（訊息需要「說話者: 內容」）")
			else:
				out.append(msg)
			pos[0] += 1
	return out


func _parse_message(ln: Dictionary) -> Dictionary:
	var t: String = ln.text
	var a := t.find(":")
	var b := t.find("：")
	var c := a
	if c < 0 or (b >= 0 and b < c):
		c = b
	if c <= 0:
		return {}
	var speaker := t.substr(0, c).strip_edges()
	if speaker.contains(" ") or speaker.length() > 16:
		return {}
	var rest := t.substr(c + 1).strip_edges()
	var attrs := {}
	var am := _re_attrs.search(rest)
	if am != null:
		attrs = _parse_attrs(am.get_string(1), ln)
		rest = rest.substr(0, am.get_start()).strip_edges()
	var rich := parse_rich(rest)
	return {"type": "msg", "speaker": speaker, "text": rich.text, "spans": rich.spans, "attrs": attrs, "line": ln.line}


func _parse_option(ln: Dictionary) -> Dictionary:
	var t: String = String(ln.text).substr(2).strip_edges()
	var attrs := {}
	var am := _re_attrs.search(t)
	if am != null:
		attrs = _parse_attrs(am.get_string(1), ln)
		t = t.substr(0, am.get_start()).strip_edges()
	var cond := ""
	var cm := _re_cond.search(t)
	if cm != null:
		cond = cm.get_string(1).strip_edges()
		t = t.substr(0, cm.get_start()).strip_edges()
	# A condition may also be written first: - [if x] text
	if t.begins_with("[if "):
		var close := t.find("]")
		if close > 0:
			cond = t.substr(4, close - 4).strip_edges()
			t = t.substr(close + 1).strip_edges()
	return {"text": t, "cond": cond, "attrs": attrs, "line": ln.line}


## The chosen option's text is spoken by the AI unless the body starts with an
## AI line, or the option is marked {silent}.
func _finish_option_body(opt: Dictionary, body: Array, line: int) -> Array:
	var silent: bool = opt.attrs.has("silent")
	var starts_with_ai: bool = body.size() > 0 and body[0].type == "msg" and _is_ai_speaker(body[0].speaker)
	if not silent and not starts_with_ai:
		var rich := parse_rich(opt.text)
		body.push_front({"type": "msg", "speaker": "AI", "text": rich.text, "spans": [], "attrs": {}, "line": line})
	if opt.attrs.has("cost"):
		opt.cost = int(opt.attrs.cost)
	else:
		var chars := 0
		for st in body:
			if st.type == "msg" and _is_ai_speaker(st.speaker):
				chars += String(st.text).length()
		opt.cost = 0 if chars == 0 else 5 + int(ceil(chars / 4.0))
	return body


static func _is_ai_speaker(s: String) -> bool:
	return s == "AI" or s == "ai" or s == "IRIS"


func _parse_attrs(s: String, _ln: Dictionary) -> Dictionary:
	return parse_options(s)


## "ghost, color=#8899aa, status=…" -> {ghost: true, color: "#8899aa", status: "…"}
static func parse_options(s: String) -> Dictionary:
	var d := {}
	for part in s.split(",", false):
		var p := part.strip_edges()
		if p == "":
			continue
		var eq := p.find("=")
		if eq < 0:
			d[p] = true
			continue
		var k := p.substr(0, eq).strip_edges()
		var v := p.substr(eq + 1).strip_edges()
		if v.is_valid_float():
			d[k] = v.to_float()
		else:
			d[k] = v.trim_prefix("\"").trim_suffix("\"")
	return d


# ---------------------------------------------------------------- definitions

func _parse_def(ln: Dictionary) -> void:
	var t: String = String(ln.text).substr(1)
	var sp := t.find(" ")
	if sp < 0:
		_err(ln, "定義不完整")
		return
	var kind := t.substr(0, sp)
	var rest := t.substr(sp + 1).strip_edges()
	var cols: Array = []
	for c in rest.split("|"):
		cols.append(c.strip_edges())
	match kind:
		"var":
			var eq := rest.find("=")
			if eq < 0:
				_err(ln, "@var 需要初始值：@var 名稱 = 數值")
				return
			defs.vars[rest.substr(0, eq).strip_edges()] = rest.substr(eq + 1).strip_edges()
		"character":
			var perms: Array = []
			if cols.size() > 3:
				for p in String(cols[3]).split(",", false):
					perms.append(p.strip_edges())
			var opts := {}
			if cols.size() > 4:
				opts = parse_options(String(cols[4]))
			defs.characters[cols[0]] = {"id": cols[0], "name": _col(cols, 1, cols[0]), "role": _col(cols, 2, ""), "perms": perms, "opts": opts}
		"clue":
			var d := {"id": cols[0], "name": _col(cols, 1, cols[0]), "desc": _col(cols, 2, "")}
			# 4th column: card options, e.g. `kind=image, image=res://…, caption=…`
			if cols.size() > 3 and String(cols[3]) != "":
				var o := parse_options(String(cols[3]))
				for k in o:
					if not ["id", "name", "desc"].has(k):
						d[k] = o[k] if not (o[k] is float) else str(o[k])
				if d.has("kind") and not CLUE_KINDS.has(String(d.kind)):
					_err(ln, "@clue %s：kind 必須是 %s，不是「%s」" % [cols[0], " / ".join(CLUE_KINDS), d.kind])
			defs.clues[cols[0]] = d
		"hotspot":
			# @hotspot 線索id | 錨點[, 錨點…] | 條件（可省略）
			if cols.size() < 2 or String(cols[0]) == "" or String(cols[1]) == "":
				_err(ln, "@hotspot 格式：@hotspot 線索id | 錨點 | 條件（可省略）")
				return
			var anchors: Array = []
			for a in String(cols[1]).split(",", false):
				var an := String(a).strip_edges()
				var pa := CaptureRules.parse_anchor(an)
				if not pa.ok:
					_err(ln, "@hotspot %s：%s" % [cols[0], pa.error])
				anchors.append(an)
			defs.hotspots.append({"clue": cols[0], "anchors": anchors, "cond": _col(cols, 2, ""), "line": ln.line})
		"review":
			# @review 工作階段 | 思考內容 | 條件（可省略）   工作階段 = 角色id 或 角色id#N（第 N 次）
			if cols.size() < 2 or String(cols[0]) == "" or String(cols[1]) == "":
				_err(ln, "@review 格式：@review 角色id[#N] | 思考內容 | 條件（可省略）")
				return
			var ses := _parse_session_ref(String(cols[0]))
			if ses.is_empty():
				_err(ln, "@review %s：#後面要是 1 以上的數字（第幾次工作階段）" % cols[0])
				return
			var rich := parse_rich(String(cols[1]))
			defs.reviews.append({"char": ses.char, "nth": ses.nth, "text": rich.text, "spans": rich.spans, "cond": _col(cols, 2, ""), "line": ln.line})
		"hint":
			# @hint id | 工作階段[, …] | 條件（可空白）| 文字（\n＝換一句，最多 3 句）
			#   工作階段 = 角色id 或 角色id#N；錨點寫在條件裡：seen("訊息ref")
			var fmt := "@hint 格式：@hint id | 工作階段 | 條件 | 文字"
			if cols.size() < 4 or String(cols[0]) == "" or String(cols[1]) == "" or String(cols[3]) == "":
				_err(ln, fmt)
				return
			if cols.size() > 4:
				_err(ln, "@hint %s：只有一段文字（沒有分層；`|` 不能出現在內容裡）。%s" % [cols[0], fmt])
				return
			for h in defs.hints:
				if h.id == cols[0]:
					_err(ln, "@hint %s：id 重複" % cols[0])
					return
			var sessions: Array = []
			for part in String(cols[1]).split(",", false):
				var ses := _parse_session_ref(String(part).strip_edges())
				if ses.is_empty():
					_err(ln, "@hint %s：工作階段「%s」要是 角色id 或 角色id#N" % [cols[0], String(part).strip_edges()])
					return
				sessions.append(ses)
			var hlines: Array = []
			for tl in parse_rich(String(cols[3])).text.split("\n", false):
				if String(tl).strip_edges() != "":
					hlines.append(String(tl).strip_edges())
			if hlines.size() > HINT_MAX_LINES:
				_err(ln, "@hint %s：最多 %d 句（玩家點 %d 次），現在有 %d 句" % [cols[0], HINT_MAX_LINES, HINT_MAX_LINES, hlines.size()])
				return
			var cond := String(cols[2])
			defs.hints.append({"id": cols[0], "sessions": sessions, "cond": cond, "lines": hlines, "anchors": seen_refs_in(cond), "line": ln.line})
		"question":
			# @question id | 問句 | 開啟條件（空白＝一開始就有）| 解答條件（空白＝這章不會解開）| 解答（可省略）
			if cols.size() < 2 or String(cols[0]) == "" or String(cols[1]) == "":
				_err(ln, "@question 格式：@question id | 問句 | 開啟條件 | 解答條件 | 解答（可省略）")
				return
			for q in defs.questions:
				if q.id == cols[0]:
					_err(ln, "@question %s：id 重複" % cols[0])
					return
			defs.questions.append({"id": cols[0], "text": String(cols[1]), "open": _col(cols, 2, ""), "solve": _col(cols, 3, ""), "answer": _col(cols, 4, ""), "line": ln.line})
		"hypothesis":
			var head: String = cols[0]
			var eq := head.find("=")
			if eq < 0:
				_err(ln, "@hypothesis 格式：@hypothesis id = 線索A + 線索B | 名稱 | 說明")
				return
			var hid := head.substr(0, eq).strip_edges()
			var req: Array = []
			for r in head.substr(eq + 1).split("+", false):
				req.append(r.strip_edges())
			req.sort()
			defs.hypotheses[hid] = {"id": hid, "requires": req, "name": _col(cols, 1, hid), "desc": _col(cols, 2, "")}
		"file":
			defs.files[cols[0]] = {"id": cols[0], "title": _col(cols, 1, cols[0]), "perm": _col(cols, 2, ""), "path": _col(cols, 3, "")}
		_:
			_err(ln, "未知的定義：@%s" % kind)


## "lin" -> {char: "lin", nth: 0 (every session)}; "chen#2" -> {char: "chen",
## nth: 2}; {} when malformed.
static func _parse_session_ref(s: String) -> Dictionary:
	var who := s.strip_edges()
	var nth := 0
	var sharp := who.find("#")
	if sharp >= 0:
		var n_txt := who.substr(sharp + 1).strip_edges()
		who = who.substr(0, sharp).strip_edges()
		if not n_txt.is_valid_int() or int(n_txt) < 1:
			return {}
		nth = int(n_txt)
	if who == "" or who.contains(" "):
		return {}
	return {"char": who, "nth": nth}


## Refs a condition tests POSITIVELY with seen("…") — the anchors of a @hint
## (`not seen("x")` / `!seen("x")` is a plain condition, not an anchor).
static func seen_refs_in(cond: String) -> Array:
	var out: Array = []
	var re := RegEx.new()
	re.compile("(?<![\\w.])seen\\(\\s*\"([^\"]+)\"\\s*\\)")
	for m in re.search_all(cond):
		var before := cond.substr(0, m.get_start()).strip_edges()
		if before.ends_with("!") or before == "not" or before.ends_with(" not") or before.ends_with("(not"):
			continue
		out.append(m.get_string(1))
	return out


static func _col(cols: Array, i: int, fallback: String) -> String:
	return cols[i] if cols.size() > i and String(cols[i]) != "" else fallback


static func _strip_colon(s: String) -> String:
	s = s.strip_edges()
	if s.ends_with(":") or s.ends_with("："):
		s = s.substr(0, s.length() - 1)
	return s.strip_edges()


# ---------------------------------------------------------------- validation

func _validate(body: Array, labels: Dictionary) -> void:
	for h in defs.hypotheses.values():
		for r in h.requires:
			if not defs.clues.has(r) and not defs.hypotheses.has(r):
				errors.append("%s: 推論 %s 需要未定義的線索 %s" % [_source, h.id, r])
	for hs in defs.hotspots:
		if not defs.clues.has(hs.clue):
			errors.append("%s:%d: 熱區用到未定義的線索 %s" % [_source, hs.line, hs.clue])
	for rv in defs.reviews:
		if not defs.characters.has(rv.char):
			errors.append("%s:%d: @review 用到未定義的角色 %s" % [_source, rv.line, rv.char])
		for sp in rv.spans:
			if not defs.clues.has(sp.id):
				errors.append("%s:%d: 未定義的線索 %s" % [_source, rv.line, sp.id])
	_validate_block(body, labels)
	var refs := {}
	_collect_refs(body, refs)
	for h in defs.hints:
		for s in h.sessions:
			if not defs.characters.has(s.char):
				errors.append("%s:%d: @hint %s 用到未定義的角色 %s" % [_source, h.line, h.id, s.char])
		for r in h.anchors:
			if not refs.has(r):
				errors.append("%s:%d: @hint %s：seen(\"%s\") 找不到寫了 {ref=%s} 的訊息" % [_source, h.line, h.id, r, r])


## Every {ref=name} written on a message (any depth) -> refs[name] = true.
func _collect_refs(block: Array, refs: Dictionary) -> void:
	for st in block:
		match st.type:
			"msg":
				var r = st.attrs.get("ref", "")
				if r is float:
					r = str(int(r)) if r == floorf(r) else str(r)
				if String(r) != "":
					refs[String(r)] = true
			"choice":
				for o in st.options:
					_collect_refs(o.body, refs)
			"if":
				for br in st.branches:
					_collect_refs(br.body, refs)
				_collect_refs(st["else"], refs)


func _validate_block(block: Array, labels: Dictionary) -> void:
	for st in block:
		match st.type:
			"jump":
				if st.target != "END" and not labels.has(st.target):
					errors.append("%s:%d: 找不到標籤 ~ %s" % [_source, st.line, st.target])
			"msg":
				for sp in st.spans:
					if not defs.clues.has(sp.id):
						errors.append("%s:%d: 未定義的線索 %s" % [_source, st.line, sp.id])
			"choice":
				for o in st.options:
					_validate_block(o.body, labels)
			"if":
				for br in st.branches:
					_validate_block(br.body, labels)
				_validate_block(st["else"], labels)


func _err(ln: Dictionary, msg: String) -> void:
	errors.append("%s:%d: %s" % [_source, ln.line, msg])
