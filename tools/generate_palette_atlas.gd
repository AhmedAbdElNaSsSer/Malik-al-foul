extends SceneTree

## Generates assets/textures/tex_atlas_palette_1024.png from data/palette_atlas.json.
## Run: godot --headless --path . --script tools/generate_palette_atlas.gd

const DATA_PATH := "res://data/palette_atlas.json"
const OUT_PATH := "res://assets/textures/tex_atlas_palette_1024.png"


func _init() -> void:
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		push_error("Failed to open " + DATA_PATH)
		quit(1)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		push_error("Invalid JSON in " + DATA_PATH)
		quit(1)
		return

	var d := parsed as Dictionary
	var tex_size := int(d.get("size", 1024))
	var cols := int(d.get("cols", 8))
	var rows := int(d.get("rows", 8))
	var cell_w := tex_size / cols
	var cell_h := tex_size / rows

	var img := Image.create(tex_size, tex_size, false, Image.FORMAT_RGBA8)
	img.fill(Color.html("#2A211B"))

	var swatches: Array = d.get("swatches", [])
	for entry in swatches:
		if not (entry is Dictionary):
			continue
		var sd := entry as Dictionary
		var col := int(sd.get("col", 0))
		var row := int(sd.get("row", 0))
		var base := Color.html(str(sd.get("hex", "#FFFFFF")))
		var x0 := col * cell_w
		var y0 := row * cell_h
		var pad := 4
		for py in range(cell_h):
			var clamped_y := clampi(py, pad, cell_h - 1 - pad)
			var t := float(clamped_y - pad) / float(maxi(1, cell_h - 1 - 2 * pad))
			# Subtle vertical gradient: slightly brighter at top, slightly darker at bottom.
			var factor := lerpf(1.06, 0.86, t)
			var c := Color(
				clampf(base.r * factor, 0.0, 1.0),
				clampf(base.g * factor, 0.0, 1.0),
				clampf(base.b * factor, 0.0, 1.0),
				1.0
			)
			for px in range(cell_w):
				img.set_pixel(x0 + px, y0 + py, c)

	var dir := DirAccess.open("res://")
	if dir != null and not dir.dir_exists("assets/textures"):
		dir.make_dir_recursive("assets/textures")

	var err := img.save_png(OUT_PATH)
	if err != OK:
		push_error("Failed to save PNG: " + str(err))
		quit(1)
		return

	print("Generated %s (%dx%d, %d swatches)" % [OUT_PATH, tex_size, tex_size, swatches.size()])
	quit(0)
