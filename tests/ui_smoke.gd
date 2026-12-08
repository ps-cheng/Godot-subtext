extends SceneTree
## UI smoke test: loads the main scene in fast mode and clicks the last
## enabled choice whenever choices appear, until the chapter-end overlay shows.
##   Godot_console.exe --headless --path . -s res://tests/ui_smoke.gd

var main: Control
var frames := 0
var clicks := 0


func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)


func _process(_delta: float) -> bool:
	frames += 1
	if frames == 2:
		main._fast = true
		root.get_node("GameState").text_speed = 0.05
		# Open the calendar file via the inspector button, as a player would.
	if frames == 30:
		var fl: VBoxContainer = main.get_node("%FileList")
		for b in fl.get_children():
			if b is Button:
				b.pressed.emit()
		main._close_file()
	var box: VBoxContainer = main.get_node("%ChoiceBox")
	var btns := box.get_children().filter(func(b): return b is Button and not b.disabled and not b.is_queued_for_deletion())
	if btns.size() > 0 and frames % 5 == 0:
		var b: Button = btns.back()
		print("click: ", b.text)
		clicks += 1
		b.pressed.emit()
	var ov: Control = main.get_node("%Overlay")
	if ov.visible:
		print("OVERLAY: %s | %s" % [main.get_node("%OverlayTitle").text, main.get_node("%OverlayText").text])
		print("sessions: %d, clicks: %d, markable labels: %d" % [main._sessions.size(), clicks, main._markable.size()])
		print("vars: ", root.get_node("GameState").vars)
		quit(0)
		return true
	if frames > 20000:
		printerr("TIMEOUT — never reached overlay")
		quit(1)
		return true
	return false
