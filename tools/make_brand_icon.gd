extends SceneTree
## Writes the app / window icon assets/brand/icon.svg from the logo mark's
## geometry (BrandMark.blades): the aperture on a dark rounded square.
## Re-run after changing BrandMark:
##   Godot_console.exe --headless --path . -s res://tools/make_brand_icon.gd
## (project.godot: application/config/icon = res://assets/brand/icon.svg)

const OUT := "res://assets/brand/icon.svg"
const S := 256.0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/brand"))
	var c := Vector2(S, S) * 0.5
	var r := S * 0.36
	var a := Color("6fd3e0")
	var m := BrandMark.new()
	m.color = a
	var tones := [a, m.tone_2()]
	m.free()
	var svg := "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\">\n" % [S, S, S, S]
	svg += "  <rect x=\"8\" y=\"8\" width=\"%d\" height=\"%d\" rx=\"52\" fill=\"#13161b\" stroke=\"#262b33\" stroke-width=\"4\"/>\n" % [S - 16, S - 16]
	var bl := BrandMark.blades(c, r, 24)
	for i in bl.size():
		var d := ""
		for k in bl[i].size():
			var p: Vector2 = bl[i][k]
			d += "%s%.2f %.2f " % ["M" if k == 0 else "L", p.x, p.y]
		svg += "  <path d=\"%sZ\" fill=\"#%s\"/>\n" % [d, (tones[i % 2] as Color).to_html(false)]
	svg += "  <circle cx=\"%.2f\" cy=\"%.2f\" r=\"%.2f\" fill=\"#%s\"/>\n" % [c.x, c.y, r * BrandMark.DOT, a.to_html(false)]
	svg += "</svg>\n"
	var f := FileAccess.open(OUT, FileAccess.WRITE)
	f.store_string(svg)
	f.close()
	print("wrote %s" % ProjectSettings.globalize_path(OUT))
	quit(0)
