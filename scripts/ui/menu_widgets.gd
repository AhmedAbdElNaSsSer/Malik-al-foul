extends RefCounted

## Shared builders for the main menu and in-game pause modal: compact modal frames and tactile buttons.

const UIStyle := preload("res://scripts/ui/ui_style.gd")


static func build_modal(backdrop: Control, title_ar: String, panel_width: float, on_close: Callable) -> Dictionary:
	## Adds a dim layer and a centered cream panel with a dark-green header to `backdrop`.
	## Returns {"dim", "panel", "content", "header_title", "close_btn"}.
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.layout_direction = Control.LAYOUT_DIRECTION_LTR

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(UIStyle.INK.r, UIStyle.INK.g, UIStyle.INK.b, 0.62)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(panel_width, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 30, 5, 6, 10))
	center.add_child(panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	panel.add_child(outer)

	var header := PanelContainer.new()
	var header_sb := UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 24, 0, 0, 0)
	header_sb.corner_radius_bottom_left = 0
	header_sb.corner_radius_bottom_right = 0
	header.add_theme_stylebox_override("panel", header_sb)
	outer.add_child(header)

	var header_margin := MarginContainer.new()
	header_margin.add_theme_constant_override("margin_left", 22)
	header_margin.add_theme_constant_override("margin_top", 14)
	header_margin.add_theme_constant_override("margin_right", 22)
	header_margin.add_theme_constant_override("margin_bottom", 14)
	header.add_child(header_margin)

	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 14)
	header_margin.add_child(header_row)

	var fonts := UIStyle.get_fonts()

	var close_btn := Button.new()
	close_btn.name = "CloseBtn"
	close_btn.focus_mode = Control.FOCUS_NONE
	close_btn.custom_minimum_size = Vector2(60.0, 56.0)
	UIStyle.apply_button_styles(
		close_btn,
		UIStyle.make_plaque_style(UIStyle.RED, UIStyle.CREAM, 16, 3, 0, 3),
		UIStyle.make_plaque_style(Color("#963123"), UIStyle.CREAM, 16, 3, 0, 1)
	)
	if on_close.is_valid():
		close_btn.pressed.connect(on_close)
	header_row.add_child(close_btn)

	var x_lbl := Label.new()
	x_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	x_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	x_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	x_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	x_lbl.text = "X"
	UIStyle.style_label(x_lbl, fonts.get("inter"), 28, UIStyle.CREAM, false)
	close_btn.add_child(x_lbl)

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_lbl.text = title_ar
	UIStyle.style_label(title_lbl, fonts.get("lalezar"), 46, UIStyle.SIGN_YELLOW, true)
	header_row.add_child(title_lbl)

	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 26)
	body_margin.add_theme_constant_override("margin_top", 22)
	body_margin.add_theme_constant_override("margin_right", 26)
	body_margin.add_theme_constant_override("margin_bottom", 26)
	outer.add_child(body_margin)

	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 16)
	body_margin.add_child(content)

	return {
		"dim": dim,
		"panel": panel,
		"content": content,
		"header_title": title_lbl,
		"close_btn": close_btn,
	}


static func style_button(
	btn: Button,
	font: Font,
	font_size: int,
	bg: Color,
	fg: Color,
	radius: int,
	height: float,
	outline: int = 0
) -> void:
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(0.0, height)
	var normal := UIStyle.make_plaque_style(bg, UIStyle.INK, radius, 4, 3, 5)
	var pressed := UIStyle.make_plaque_style(bg.darkened(0.17), UIStyle.INK, radius, 4, 0, 2)
	UIStyle.apply_button_styles(btn, normal, pressed)
	if font != null:
		btn.add_theme_font_override("font", font)
	btn.add_theme_font_size_override("font_size", font_size)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_disabled_color"]:
		btn.add_theme_color_override(key, fg)
	btn.add_theme_color_override("font_outline_color", UIStyle.INK)
	btn.add_theme_constant_override("outline_size", outline)


static func make_text_button(
	text: String,
	font: Font,
	font_size: int,
	bg: Color,
	fg: Color,
	height: float,
	radius: int = 24,
	outline: int = 0
) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.text_direction = Control.TEXT_DIRECTION_RTL
	btn.language = "ar"
	style_button(btn, font, font_size, bg, fg, radius, height, outline)
	return btn


static func make_icon_button(
	text: String,
	font: Font,
	font_size: int,
	bg: Color,
	fg: Color,
	height: float,
	radius: int,
	icon_node: Control,
	icon_size: float,
	outline: int = 0
) -> Dictionary:
	## Button whose visible content is an icon control beside an Arabic label.
	## Returns {"button", "label", "icon"} so callers can restyle or retranslate it.
	var btn := Button.new()
	style_button(btn, font, font_size, bg, fg, radius, height, outline)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	btn.add_child(row)

	icon_node.custom_minimum_size = Vector2(icon_size, icon_size)
	icon_node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(icon_node)

	var lbl := Label.new()
	lbl.name = "Label"
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = text
	UIStyle.style_label(lbl, font, font_size, fg, true)
	if outline > 0:
		lbl.add_theme_color_override("font_outline_color", UIStyle.INK)
		lbl.add_theme_constant_override("outline_size", outline)
	row.add_child(lbl)

	return {"button": btn, "label": lbl, "icon": icon_node}
