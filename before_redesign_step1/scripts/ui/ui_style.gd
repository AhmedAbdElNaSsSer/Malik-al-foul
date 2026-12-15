extends RefCounted

## Shared palette, typography, and StyleBox builders matching design/specs.md and 05-hud.png.

const CREAM := Color("#F4E8CC")
const CART_CREAM := Color("#EFE2C4")
const INK := Color("#2A211B")
const DARK_GREEN := Color("#1F4F4C")
const TEAL := Color("#2E7A74")
const GOLD := Color("#E0B23A")
const COIN_RIM := Color("#C28E24")
const SIGN_YELLOW := Color("#F2D27A")
const RED := Color("#B8402F")

const GREY_FILL := Color("#C6C0B2")
const GREY_COIN := Color("#B5AFA2")
const GREY_COIN_RIM := Color("#948E82")
const GREY_COIN_INNER := Color("#CBC6BA")
const GREY_INK := Color("#5A544C")

const FONT_DIR := "res://assets/fonts"

static var _fonts_loaded: bool = false
static var _font_lalezar: Font = null
static var _font_cairo: Font = null
static var _font_inter: Font = null


static func get_fonts() -> Dictionary:
	if not _fonts_loaded:
		_fonts_loaded = true
		_font_lalezar = _find_font(["Lalezar-Regular.ttf", "Lalezar.ttf"], "lalezar")
		_font_cairo = _find_font(["Cairo-VariableFont_slnt,wght.ttf", "Cairo-Bold.ttf", "Cairo.ttf"], "cairo")
		_font_inter = _find_font(["Inter-VariableFont_opsz,wght.ttf", "Inter-Bold.ttf", "Inter.ttf"], "inter")
	return {
		"lalezar": _font_lalezar,
		"cairo": _font_cairo,
		"inter": _font_inter,
	}


static func _find_font(candidates: Array[String], prefix: String) -> Font:
	for fname in candidates:
		var path := FONT_DIR.path_join(fname)
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res is Font:
				return res as Font

	if DirAccess.dir_exists_absolute(FONT_DIR):
		var dir := DirAccess.open(FONT_DIR)
		if dir != null:
			dir.list_dir_begin()
			var entry: String = dir.get_next()
			while not entry.is_empty():
				if not dir.current_is_dir():
					var lower := entry.to_lower()
					if lower.begins_with(prefix) and (lower.ends_with(".ttf") or lower.ends_with(".otf")):
						var full_path := FONT_DIR.path_join(entry)
						var res: Resource = load(full_path)
						if res is Font:
							dir.list_dir_end()
							return res as Font
				entry = dir.get_next()
			dir.list_dir_end()

	return ThemeDB.fallback_font


static func make_plaque_style(
	bg: Color,
	border: Color,
	radius: int,
	border_w: int = 4,
	shadow_size: int = 0,
	shadow_offset_y: int = 5
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow_size > 0 or shadow_offset_y > 0:
		sb.shadow_color = Color(INK.r, INK.g, INK.b, 0.35)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, float(shadow_offset_y))
	return sb


static func make_subtle_inset_style(
	bg: Color,
	border: Color,
	radius: int,
	border_w: int = 2
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.corner_detail = 6
	return sb


static func style_line_edit(
	le: LineEdit,
	font: Font,
	font_size: int,
	color: Color
) -> void:
	if font != null:
		le.add_theme_font_override("font", font)
	le.add_theme_font_size_override("font_size", font_size)
	le.add_theme_color_override("font_color", color)
	le.add_theme_color_override("font_placeholder_color", Color(GREY_INK.r, GREY_INK.g, GREY_INK.b, 0.72))
	le.add_theme_color_override("caret_color", DARK_GREEN)
	le.text_direction = Control.TEXT_DIRECTION_RTL
	le.language = "ar"
	le.alignment = HORIZONTAL_ALIGNMENT_RIGHT

	var normal_sb := make_subtle_inset_style(CREAM, INK, 14, 2)
	normal_sb.content_margin_left = 16.0
	normal_sb.content_margin_right = 16.0
	normal_sb.content_margin_top = 10.0
	normal_sb.content_margin_bottom = 10.0

	var focus_sb := make_subtle_inset_style(Color("#FFFDF7"), TEAL, 14, 3)
	focus_sb.content_margin_left = 16.0
	focus_sb.content_margin_right = 16.0
	focus_sb.content_margin_top = 10.0
	focus_sb.content_margin_bottom = 10.0

	le.add_theme_stylebox_override("normal", normal_sb)
	le.add_theme_stylebox_override("focus", focus_sb)
	le.add_theme_stylebox_override("read_only", normal_sb)


static func style_label(
	lbl: Label,
	font: Font,
	font_size: int,
	color: Color,
	rtl: bool = false
) -> void:
	if font != null:
		lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	if rtl:
		lbl.text_direction = Control.TEXT_DIRECTION_RTL
		lbl.language = "ar"
	else:
		lbl.text_direction = Control.TEXT_DIRECTION_LTR
		lbl.language = "en"


static func apply_button_styles(
	btn: Button,
	normal_sb: StyleBox,
	pressed_sb: StyleBox,
	disabled_sb: StyleBox = null
) -> void:
	var dis: StyleBox = disabled_sb if disabled_sb != null else normal_sb
	btn.add_theme_stylebox_override("normal", normal_sb)
	btn.add_theme_stylebox_override("hover", normal_sb)
	btn.add_theme_stylebox_override("focus", normal_sb)
	btn.add_theme_stylebox_override("pressed", pressed_sb)
	btn.add_theme_stylebox_override("disabled", dis)


static func build_modal_shell(
	backdrop: Control,
	title_text: String,
	fonts: Dictionary,
	on_close: Callable
) -> Dictionary:
	## Builds a centered cream tin-plaque modal with dark-green header and close X button.
	## Returns {"panel", "content_box", "header_right", "close_btn"}.
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.layout_direction = Control.LAYOUT_DIRECTION_LTR

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(INK.r, INK.g, INK.b, 0.56)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	backdrop.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backdrop.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(960.0, 1280.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", make_plaque_style(CREAM, INK, 28, 4, 4, 8))
	center.add_child(panel)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 0)
	panel.add_child(outer_vbox)

	# Dark-green header plaque
	var header := PanelContainer.new()
	var header_sb := make_plaque_style(DARK_GREEN, INK, 24, 0, 0, 0)
	header_sb.corner_radius_bottom_left = 0
	header_sb.corner_radius_bottom_right = 0
	header.add_theme_stylebox_override("panel", header_sb)
	outer_vbox.add_child(header)

	var header_margin := MarginContainer.new()
	header_margin.add_theme_constant_override("margin_left", 24)
	header_margin.add_theme_constant_override("margin_top", 18)
	header_margin.add_theme_constant_override("margin_right", 24)
	header_margin.add_theme_constant_override("margin_bottom", 18)
	header.add_child(header_margin)

	var header_hbox := HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 16)
	header_margin.add_child(header_hbox)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(64.0, 60.0)
	close_btn.focus_mode = Control.FOCUS_NONE
	apply_button_styles(
		close_btn,
		make_plaque_style(RED, CREAM, 16, 3, 0, 3),
		make_plaque_style(Color("#963123"), CREAM, 16, 3, 0, 1)
	)
	close_btn.pressed.connect(on_close)
	header_hbox.add_child(close_btn)

	var close_lbl := Label.new()
	close_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	close_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	close_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	close_lbl.text = "X"
	style_label(close_lbl, fonts.get("inter"), 30, CREAM, false)
	close_btn.add_child(close_lbl)

	var header_right := HBoxContainer.new()
	header_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_right.alignment = BoxContainer.ALIGNMENT_END
	header_right.add_theme_constant_override("separation", 14)
	header_hbox.add_child(header_right)

	var title_lbl := Label.new()
	title_lbl.text = title_text
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	style_label(title_lbl, fonts.get("lalezar"), 44, SIGN_YELLOW, true)
	header_right.add_child(title_lbl)

	var body_margin := MarginContainer.new()
	body_margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_margin.add_theme_constant_override("margin_left", 24)
	body_margin.add_theme_constant_override("margin_top", 20)
	body_margin.add_theme_constant_override("margin_right", 24)
	body_margin.add_theme_constant_override("margin_bottom", 24)
	outer_vbox.add_child(body_margin)

	var content_box := VBoxContainer.new()
	content_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 16)
	body_margin.add_child(content_box)

	return {
		"dim": dim,
		"panel": panel,
		"header_right": header_right,
		"content_box": content_box,
		"close_btn": close_btn,
	}
