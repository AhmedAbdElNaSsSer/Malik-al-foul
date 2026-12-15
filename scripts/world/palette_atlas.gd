@tool
class_name PaletteAtlas
extends RefCounted

## Palette atlas lookup and nearest-color swatch mapping for tex_atlas_palette_1024.png.

const DATA_PATH := "res://data/palette_atlas.json"
const TEXTURE_PATH := "res://assets/textures/tex_atlas_palette_1024.png"

static var _loaded: bool = false
static var _cols: int = 8
static var _rows: int = 8
static var _swatches: Array[Dictionary] = []
static var _by_name: Dictionary = {}


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var f := FileAccess.open(DATA_PATH, FileAccess.READ)
	if f == null:
		push_error("PaletteAtlas: failed to open %s" % DATA_PATH)
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		push_error("PaletteAtlas: invalid JSON in %s" % DATA_PATH)
		return
	var d := parsed as Dictionary
	_cols = maxi(1, int(d.get("cols", 8)))
	_rows = maxi(1, int(d.get("rows", 8)))
	_swatches.clear()
	_by_name.clear()
	for entry in d.get("swatches", []):
		if not (entry is Dictionary):
			continue
		var sd := entry as Dictionary
		var sname := str(sd.get("name", ""))
		var hex := str(sd.get("hex", "#FFFFFF"))
		var col := int(sd.get("col", 0))
		var row := int(sd.get("row", 0))
		var color := Color.html(hex)
		var rec := {
			"name": sname,
			"hex": hex,
			"color": color,
			"col": col,
			"row": row,
			"uv": Vector2((float(col) + 0.5) / float(_cols), (float(row) + 0.5) / float(_rows)),
		}
		_swatches.append(rec)
		_by_name[sname] = rec


static func get_cols() -> int:
	_ensure_loaded()
	return _cols


static func get_rows() -> int:
	_ensure_loaded()
	return _rows


static func get_swatch_names() -> PackedStringArray:
	_ensure_loaded()
	var out := PackedStringArray()
	for s in _swatches:
		out.append(str(s["name"]))
	return out


static func get_swatch_uv(swatch_name: String) -> Vector2:
	_ensure_loaded()
	if _by_name.has(swatch_name):
		return _by_name[swatch_name]["uv"]
	return Vector2(0.5 / float(_cols), 0.5 / float(_rows))


static func get_swatch_color(swatch_name: String) -> Color:
	_ensure_loaded()
	if _by_name.has(swatch_name):
		return _by_name[swatch_name]["color"]
	return Color.WHITE


static func find_nearest_swatch_name(color: Color) -> String:
	_ensure_loaded()
	if _swatches.is_empty():
		return "warm_grey"
	var best_name := str(_swatches[0]["name"])
	var best_dist := INF
	# Weight perceptual luminance/hue in linear-ish RGB space.
	for s in _swatches:
		var c: Color = s["color"]
		var dr := color.r - c.r
		var dg := color.g - c.g
		var db := color.b - c.b
		var dist := dr * dr * 0.30 + dg * dg * 0.59 + db * db * 0.11
		if dist < best_dist:
			best_dist = dist
			best_name = str(s["name"])
	return best_name


static func get_uv_for_color(color: Color) -> Vector2:
	return get_swatch_uv(find_nearest_swatch_name(color))
