extends SceneTree
## Headless story check. Parses a chapter and auto-plays it several times
## with different choice strategies, printing the transcript.
##   Godot_console.exe --headless --path . -s res://tests/run_story.gd -- prologue [seed]

var runner: ChatRunner
var rng := RandomNumberGenerator.new()
var strategy := "first"
var steps := 0
var done := false


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var chapter := args[0] if args.size() > 0 else "prologue"
	var gs = root.get_node("GameState")
	var parser := ChatScriptParser.new()
	var data := parser.parse_file("res://story/zh_TW/%s.chat" % chapter)
	if parser.errors.size() > 0:
		for e in parser.errors:
			printerr("PARSE ERROR: ", e)
		quit(1)
		return
	print("parsed OK: %d top-level statements, %d clues, %d hypotheses" % [data.body.size(), data.defs.clues.size(), data.defs.hypotheses.size()])

	var failures := 0
	for strat in ["first", "last", "random"]:
		strategy = strat
		rng.seed = 7
		print("\n===== strategy: %s =====" % strat)
		gs.reset(data.defs)
		# Give every clue so condition-gated options are reachable in "last".
		if strat == "last":
			for id in data.defs.clues:
				gs.add_clue(id)
			for id in data.defs.hypotheses:
				gs.hypotheses[id] = true
			gs.opened_files["cal_chen"] = true
		runner = ChatRunner.new()
		root.add_child(runner)
		runner.message_requested.connect(_on_msg)
		runner.choices_requested.connect(_on_choices)
		runner.session_started.connect(func(c, t): print("--- session: %s %s" % [c.name, t]); runner.advance())
		runner.session_ended.connect(func(): print("--- session ended"); runner.advance())
		runner.wait_requested.connect(func(_s): runner.advance())
		runner.file_open_requested.connect(func(id): print("[open file %s]" % id); runner.advance())
		runner.script_error.connect(func(e): printerr("RUNTIME ERROR: ", e); failures += 1)
		runner.chapter_end_requested.connect(func(t, x): print("### CHAPTER END: %s / %s" % [t, x]); done = true)
		runner.game_over_requested.connect(func(t): print("### GAME OVER: %s" % t); done = true)
		runner.finished.connect(func(): done = true)
		done = false
		runner.start(data, "", gs)
		if not done:
			printerr("did not reach an end")
			failures += 1
		print("vars: ", gs.vars)
		runner.queue_free()
	print("\nRESULT: %s" % ("OK" if failures == 0 else "%d failures" % failures))
	quit(0 if failures == 0 else 1)


func _on_msg(m: Dictionary) -> void:
	var tag := ""
	if m.spans.size() > 0:
		tag = "  [clues: %s]" % ", ".join(m.spans.map(func(s): return s.id))
	print("%s(%s): %s%s" % [m.name, m.kind, m.text, tag])
	runner.advance()


func _on_choices(opts: Array) -> void:
	var labels := []
	for o in opts:
		labels.append("%s (%d)" % [o.text, o.cost])
	var i := 0
	match strategy:
		"last": i = opts.size() - 1
		"random": i = rng.randi_range(0, opts.size() - 1)
	print("  > choose [%d/%d] %s" % [i + 1, opts.size(), labels[i]])
	runner.choose(i)
