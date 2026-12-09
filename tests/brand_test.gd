extends SceneTree
## Sidebar logo (BrandLogo + BrandMark): WIDE = mark + 「IRIS」 + v2 badge +
## subtitle; MEDIUM = no subtitle; NARROW (72 px) = the mark only, centred;
## the mark is vector-drawn (no logo file) and fits the sidebar; the app icon
## setting points at an existing file (headless).
##   Godot_console.exe --headless --path . -s res://tests/brand_test.gd

var fails := 0


func check(cond: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", what])
	if not cond:
		fails += 1


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	UITheme.scale_override = 1.0
	await _frames(2)
	root.size = Vector2i(1280, 720)
	var main: Control = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _frames(6)
	var brand := main.get_node("%Brand") as BrandLogo
	check(brand != null, "%Brand is a BrandLogo")
	var has_file := BrandLogo.logo_texture() != null
	check(has_file or brand.mark is BrandMark, "no assets/brand/logo.* -> the vector mark (BrandMark) (file: %s)" % has_file)
	var sidebar: Control = main.sidebar
	var sr := sidebar.get_global_rect()
	# WIDE
	check(brand.mark.is_visible_in_tree() and brand.wordmark.is_visible_in_tree() and brand.badge.is_visible_in_tree() and brand.subtitle.is_visible_in_tree(), "WIDE: mark + IRIS + v2 + subtitle")
	check(brand.wordmark.text == "IRIS" and (brand.badge.get_child(0) as Label).text == "v2" and brand.subtitle.text == tr("UI_BRAND_SUB"), "texts: IRIS / v2 / %s" % brand.subtitle.text)
	var mr := brand.mark.get_global_rect()
	check(mr.size.x >= 24 and is_equal_approx(mr.size.x, mr.size.y) and sr.encloses(mr), "mark square, >= 24 px, inside the sidebar (%s)" % mr)
	var wr := brand.get_global_rect()
	check(sr.grow(0.5).encloses(wr), "the whole brand fits the WIDE sidebar (%s in %s)" % [wr, sr])
	# MEDIUM
	root.size = Vector2i(1024, 720)
	await _frames(6)
	check(brand.wordmark.is_visible_in_tree() and not brand.subtitle.is_visible_in_tree(), "MEDIUM: wordmark, no subtitle")
	check(sidebar.get_global_rect().grow(0.5).encloses(brand.get_global_rect()), "fits the MEDIUM sidebar")
	# NARROW
	root.size = Vector2i(520, 760)
	await _frames(6)
	sr = sidebar.get_global_rect()
	mr = brand.mark.get_global_rect()
	check(brand.mark.is_visible_in_tree() and not brand.wordmark.is_visible_in_tree() and not brand.badge.is_visible_in_tree(), "NARROW: the mark only")
	check(sr.size.x <= 73 and sr.encloses(mr) and absf(mr.get_center().x - sr.get_center().x) <= 1.5, "NARROW: mark centred in the 72 px sidebar (%s in %s)" % [mr, sr])
	check(brand.tooltip_text.contains("IRIS v2"), "NARROW: tooltip names it (%s)" % brand.tooltip_text)
	# the mark itself
	var bl := BrandMark.blades(Vector2.ZERO, 100.0)
	check(bl.size() == BrandMark.BLADES and bl.all(func(p): return p.size() >= 4), "6 blade polygons")
	var touching := 0
	for i in bl.size():
		for j in range(i + 1, bl.size()):
			if not Geometry2D.intersect_polygons(bl[i], bl[j]).is_empty():
				touching += 1
	check(touching == 0, "blades do not overlap (gaps between them)")
	var icon := String(ProjectSettings.get_setting("application/config/icon", ""))
	check(icon != "" and ResourceLoader.exists(icon), "app icon set and present (%s)" % icon)
	print("\nRESULT: %s" % ("OK" if fails == 0 else "%d failures" % fails))
	quit(0 if fails == 0 else 1)
