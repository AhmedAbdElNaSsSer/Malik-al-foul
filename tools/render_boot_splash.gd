extends SceneTree

const ICON_PATH := "res://icon.svg"
const OUT_DIR := "res://assets/branding"
const OUT_PATH := "res://assets/branding/boot_splash.png"
const CANVAS_W := 1080
const CANVAS_H := 1920
const SVG_SCALE := 5.0 # 128 * 5 = 640 px
const BG_HEX := "#1F4F4C"


func _init() -> void:
	var svg_text := FileAccess.get_file_as_string(ICON_PATH)
	if svg_text.is_empty():
		push_error("Failed to read SVG at %s (err=%d)" % [ICON_PATH, FileAccess.get_open_error()])
		quit(1)
		return

	var logo := Image.new()
	var err := logo.load_svg_from_string(svg_text, SVG_SCALE)
	if err != OK:
		push_error("Failed to rasterize SVG %s (err=%d)" % [ICON_PATH, err])
		quit(1)
		return

	if logo.get_format() != Image.FORMAT_RGBA8:
		logo.convert(Image.FORMAT_RGBA8)

	var canvas := Image.create_empty(CANVAS_W, CANVAS_H, false, Image.FORMAT_RGBA8)
	canvas.fill(Color.html(BG_HEX))

	var dst := Vector2i((CANVAS_W - logo.get_width()) / 2, (CANVAS_H - logo.get_height()) / 2)
	canvas.blend_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), dst)

	var abs_dir := ProjectSettings.globalize_path(OUT_DIR)
	var mk_err := DirAccess.make_dir_recursive_absolute(abs_dir)
	if mk_err != OK:
		push_error("Failed to create output directory %s (err=%d)" % [abs_dir, mk_err])
		quit(1)
		return

	var save_err := canvas.save_png(OUT_PATH)
	if save_err != OK:
		push_error("Failed to save boot splash PNG to %s (err=%d)" % [OUT_PATH, save_err])
		quit(1)
		return

	print("Saved boot splash: %s (%dx%d, logo %dx%d at %s)" % [
		OUT_PATH, canvas.get_width(), canvas.get_height(),
		logo.get_width(), logo.get_height(), str(dst)
	])
	quit(0)
