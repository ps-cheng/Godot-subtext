class_name FileDoc
extends RefCounted
## Parses a story file (story/<locale>/files/*) into a typed document.
## Format reference: docs/寫作指南.md「檔案類型」.
##
## A file may start with a front-matter block:
##     ---
##     type: calendar        (text | calendar | email | table; default text)
##     key: value
##     ---
## Files without front matter are plain text (backward compatible).
## Clue markup [clue=id]…[/clue] works in every type.

const TYPES := ["text", "calendar", "email", "table"]
const DEFAULT_YEAR := 2021  # only used to compute weekdays (3/15 is a Monday there)

static var _re_event: RegEx


## The file type from a file's front matter only ("text" when none / unknown /
## unreadable). Cheap: for icons (the inspector's file rows).
static func peek_type(path: String) -> String:
	var fa := FileAccess.open(path, FileAccess.READ)
	if fa == null:
		return "text"
	var in_front := false
	var n := 0
	while not fa.eof_reached() and n < 40:
		n += 1
		var line := fa.get_line().strip_edges()
		if line == "" and not in_front:
			continue
		if line == "---":
			if in_front:
				break
			in_front = true
			continue
		if not in_front:
			break
		var kv := _split_kv(line)
		if not kv.is_empty() and kv[0] == "type":
			var t := String(kv[1]).to_lower()
			return t if TYPES.has(t) else "text"
	return "text"


## Returns {type, meta, body:{text,spans}, events, columns, aligns, rows, fields, errors}.
static func parse(raw: String, rich: ChatScriptParser) -> Dictionary:
	var doc := {"type": "text", "meta": {}, "body": {"text": "", "spans": []}, "events": [], "columns": [], "aligns": [], "rows": [], "fields": [], "errors": []}
	var lines := raw.replace("\r\n", "\n").split("\n")
	var start := 0
	while start < lines.size() and lines[start].strip_edges() == "":
		start += 1
	if start < lines.size() and lines[start].strip_edges() == "---":
		var end := -1
		for i in range(start + 1, lines.size()):
			if lines[i].strip_edges() == "---":
				end = i
				break
		if end < 0:
			doc.errors.append("front matter 沒有結尾的 ---")
		else:
			for i in range(start + 1, end):
				var kv := _split_kv(lines[i])
				if not kv.is_empty():
					doc.meta[kv[0]] = kv[1]
			start = end + 1
	var body_lines: Array = []
	for i in range(start, lines.size()):
		body_lines.append(lines[i])
	var t: String = String(doc.meta.get("type", "text")).to_lower()
	if not TYPES.has(t):
		doc.errors.append("未知的檔案類型「%s」，改用 text" % t)
		t = "text"
	doc.type = t
	match t:
		"calendar":
			_parse_calendar(doc, body_lines, rich)
		"table":
			_parse_table(doc, body_lines, rich)
		"email":
			_parse_email(doc, body_lines, rich)
	var body_text := "\n".join(body_lines).strip_edges(true, false)
	doc.body = rich.parse_rich(body_text if t != "calendar" and t != "table" else "")
	return doc


static func _split_kv(line: String) -> Array:
	var s := line.strip_edges()
	if s == "" or s.begins_with("#"):
		return []
	var a := s.find(":")
	var b := s.find("：")
	var c := a
	if c < 0 or (b >= 0 and b < c):
		c = b
	if c <= 0:
		return []
	return [s.substr(0, c).strip_edges().to_lower(), s.substr(c + 1).strip_edges()]


# ---------------------------------------------------------------- email

static func _parse_email(doc: Dictionary, body_lines: Array, rich: ChatScriptParser) -> void:
	for k in ["from", "to", "cc", "date", "subject"]:
		if doc.meta.has(k):
			doc.fields.append({"key": k, "rich": rich.parse_rich(String(doc.meta[k]))})
	# The body is whatever follows the front matter.
	# (Order of fields is fixed: from, to, cc, date, subject.)


# ---------------------------------------------------------------- table

static func _parse_table(doc: Dictionary, body_lines: Array, rich: ChatScriptParser) -> void:
	var cols: Array = _cells(String(doc.meta.get("columns", "")))
	doc.columns = cols
	var aligns: Array = []
	for a in _cells(String(doc.meta.get("align", ""))):
		aligns.append(String(a).to_lower())
	while aligns.size() < cols.size():
		aligns.append("left")
	doc.aligns = aligns
	for ln in body_lines:
		var s := String(ln).strip_edges()
		if s == "" or s.begins_with("#"):
			continue
		var row: Array = []
		for c in _cells(s):
			row.append(rich.parse_rich(c))
		while row.size() < cols.size():
			row.append(rich.parse_rich(""))
		doc.rows.append(row)


static func _cells(s: String) -> Array:
	var out: Array = []
	if s.strip_edges() == "":
		return out
	for c in s.replace("｜", "|").split("|"):
		out.append(c.strip_edges())
	return out


# ---------------------------------------------------------------- calendar

## Event line:  3/4 18:00-18:30 | 標題      (end time optional, default +60 min;
## the weekday after the date, e.g. 3/4（四）, is allowed and ignored)
static func _parse_calendar(doc: Dictionary, body_lines: Array, rich: ChatScriptParser) -> void:
	if _re_event == null:
		_re_event = RegEx.new()
		_re_event.compile("^(\\d{1,2})/(\\d{1,2})(?:（.）|\\(.\\))?\\s+(\\d{1,2}):(\\d{2})(?:\\s*[-~–—]\\s*(\\d{1,2}):(\\d{2}))?\\s*[|｜]\\s*(.+)$")
	var year := int(doc.meta.get("year", DEFAULT_YEAR))
	doc.meta["year"] = year
	for ln in body_lines:
		var s := String(ln).strip_edges()
		if s == "" or s.begins_with("#"):
			continue
		var m := _re_event.search(s)
		if m == null:
			doc.errors.append("看不懂的行事曆列：%s" % s)
			continue
		var smin := int(m.get_string(3)) * 60 + int(m.get_string(4))
		var emin := smin + 60
		if m.get_string(5) != "":
			emin = int(m.get_string(5)) * 60 + int(m.get_string(6))
			if emin <= smin:
				emin = smin + 30
		var mon := int(m.get_string(1))
		var day := int(m.get_string(2))
		doc.events.append({
			"month": mon, "day": day, "start": smin, "end": emin,
			"rich": rich.parse_rich(m.get_string(7)),
			"monday": monday_of(year, mon, day),
			"col": weekday_col(year, mon, day),
		})


static func _day_unix(year: int, month: int, day: int) -> int:
	return Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": day, "hour": 0, "minute": 0, "second": 0})


## 0 = Monday … 6 = Sunday
static func weekday_col(year: int, month: int, day: int) -> int:
	var wd: int = Time.get_datetime_dict_from_unix_time(_day_unix(year, month, day)).weekday  # 0 = Sunday
	return (wd + 6) % 7


## Unix time (midnight) of the Monday of the week containing the date.
static func monday_of(year: int, month: int, day: int) -> int:
	return _day_unix(year, month, day) - weekday_col(year, month, day) * 86400


static func md_of(unix: int) -> String:
	var d := Time.get_datetime_dict_from_unix_time(unix)
	return "%d/%d" % [d.month, d.day]
