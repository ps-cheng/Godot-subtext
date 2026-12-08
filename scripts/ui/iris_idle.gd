class_name IrisIdle
extends RefCounted
## Idle quips of the IRIS zone: shown when there is no current thought.
## Data: story/<locale>/iris_idle.txt — one quip per line, `#` = comment.
## Optional tags in front of the text (format: docs/寫作指南.md「IRIS 閒置台詞」):
##   [ch=0]        only in chapter 0 (the prologue). Lists: [ch=0,1]; from N on: [ch=2+]
##   [mood=calm]   only while iris_mood is one of these: [mood=calm,cold]
##   [face=happy]  portrait state while this quip is shown (IrisPortrait.STATES)
## pick() never returns the same line twice in a row (if there is a choice).

const TAGS := ["ch", "mood", "face"]

## [{text, ch: Array[int], ch_from: int (-1 = none), mood: Array, face: String}]
var lines: Array = []
var errors: Array = []
var _last := -1


static func load_file(path: String) -> IrisIdle:
	var idle := IrisIdle.new()
	if not FileAccess.file_exists(path):
		idle.errors.append("找不到 %s" % path)
		return idle
	idle.parse(FileAccess.get_file_as_string(path))
	return idle


func parse(src: String) -> void:
	lines.clear()
	errors.clear()
	var re := RegEx.new()
	re.compile("^\\[(\\w+)=([^\\]]*)\\]\\s*")
	var n := 0
	for raw in src.split("\n"):
		n += 1
		var s := String(raw).strip_edges()
		if s == "" or s.begins_with("#"):
			continue
		var e := {"text": "", "ch": [], "ch_from": -1, "mood": [], "face": ""}
		var m := re.search(s)
		while m != null:
			var k := m.get_string(1)
			var v := m.get_string(2).strip_edges()
			match k:
				"ch":
					if v.ends_with("+"):
						e.ch_from = int(v.trim_suffix("+"))
					else:
						for part in v.split(","):
							e.ch.append(int(part.strip_edges()))
				"mood":
					for part in v.split(","):
						e.mood.append(part.strip_edges())
				"face":
					if IrisPortrait.STATES.has(v):
						e.face = v
					else:
						errors.append("第 %d 行：face 必須是 %s" % [n, " / ".join(IrisPortrait.STATES)])
				_:
					errors.append("第 %d 行：不認得的標籤 [%s=…]" % [n, k])
			s = s.substr(m.get_end())
			m = re.search(s)
		if s == "":
			errors.append("第 %d 行：只有標籤沒有台詞" % n)
			continue
		e.text = s
		lines.append(e)


func matches(e: Dictionary, chapter: int, mood: String) -> bool:
	if not e.ch.is_empty() and not e.ch.has(chapter):
		return false
	if e.ch_from >= 0 and chapter < e.ch_from:
		return false
	if not e.mood.is_empty() and not e.mood.has(mood):
		return false
	return true


## Indices of the lines usable now.
func candidates(chapter: int, mood: String) -> Array:
	var out: Array = []
	for i in lines.size():
		if matches(lines[i], chapter, mood):
			out.append(i)
	return out


## A random usable line ({} if none), never the previous one when there is
## another choice.
func pick(chapter: int, mood: String) -> Dictionary:
	var c := candidates(chapter, mood)
	if c.is_empty():
		return {}
	if c.size() > 1:
		c.erase(_last)
	_last = c[randi() % c.size()]
	return lines[_last]
