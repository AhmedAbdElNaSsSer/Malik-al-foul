extends SceneTree


func _init() -> void:
	var path: String = str(ProjectSettings.get_setting("application/boot_splash/image", ""))
	var show_image: bool = bool(ProjectSettings.get_setting("application/boot_splash/show_image", false))
	var stretch_mode: int = int(ProjectSettings.get_setting("application/boot_splash/stretch_mode", -1))
	var use_filter: bool = bool(ProjectSettings.get_setting("application/boot_splash/use_filter", false))
	var bg_color: Color = ProjectSettings.get_setting("application/boot_splash/bg_color", Color.BLACK)

	print("boot_splash/image = %s" % path)
	print("boot_splash/show_image = %s" % str(show_image))
	print("boot_splash/stretch_mode = %d" % stretch_mode)
	print("boot_splash/use_filter = %s" % str(use_filter))
	print("boot_splash/bg_color = %s (#%s)" % [str(bg_color), bg_color.to_html(false).to_upper()])

	var img := Image.load_from_file(ProjectSettings.globalize_path(path))
	if img == null or img.is_empty():
		push_error("Failed to load boot_splash image from %s" % path)
		quit(1)
		return

	var size := img.get_size()
	var corner := img.get_pixel(0, 0)
	var center := img.get_pixel(size.x / 2, size.y / 2)
	var expected_bg := Color.html("#1F4F4C")

	var size_ok := (size == Vector2i(1080, 1920))
	var corner_ok := (corner.to_html(false).to_upper() == "1F4F4C")
	var center_not_bg := (center.to_html(false).to_upper() != expected_bg.to_html(false).to_upper())

	print("image size = %dx%d (ok=%s)" % [size.x, size.y, str(size_ok)])
	print("corner (0,0) = #%s (equals #1F4F4C: %s)" % [corner.to_html(false).to_upper(), str(corner_ok)])
	print("center (%d,%d) = #%s (not bg: %s)" % [size.x / 2, size.y / 2, center.to_html(false).to_upper(), str(center_not_bg)])

	if not (size_ok and corner_ok and center_not_bg and show_image and stretch_mode == 1 and use_filter):
		push_error("Boot splash verification failed")
		quit(1)
		return

	print("PASS: boot splash verified")
	quit(0)
