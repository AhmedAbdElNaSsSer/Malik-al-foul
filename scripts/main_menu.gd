extends CanvasLayer

## Main menu overlay for «ملك الفول», drawn above the live 3D game world and
## styled after design/07-main-menu-ref.jpg: ornate cartouche title, dark pill
## counters with + badges, framed glossy buttons and a wooden bottom bar.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const MenuWidgets := preload("res://scripts/ui/menu_widgets.gd")
const CoinIconScript := preload("res://scripts/ui/coin_icon.gd")
const GemIconScript := preload("res://scripts/ui/gem_icon.gd")
const GearIconScript := preload("res://scripts/ui/gear_icon.gd")
const SpeakerIconScript := preload("res://scripts/ui/speaker_icon.gd")
const PlayIconScript := preload("res://scripts/ui/play_icon.gd")
const StarIconScript := preload("res://scripts/ui/star_icon.gd")
const CartIconScript := preload("res://scripts/ui/cart_icon.gd")
const TrophyIconScript := preload("res://scripts/ui/trophy_icon.gd")
const CornerRivetsScript := preload("res://scripts/ui/corner_rivets.gd")
const ConfirmDialogScript := preload("res://scripts/ui/confirm_dialog.gd")

const CONTINUE_GREEN := Color("#55B84A")
const NEW_GAME_GOLD := Color("#EFAE38")
const BROWN_WOOD := Color("#8E5F35")
const BROWN_DARK := Color("#3A2113")
const DARK_BTN := Color(0.16, 0.15, 0.17, 0.86)
const DARK_BTN_PRESSED := Color(0.11, 0.10, 0.12, 0.92)
const DARK_BTN_EDGE := Color(0.06, 0.05, 0.06, 0.92)
const PILL_BG := Color(0.16, 0.17, 0.22, 0.92)
const PILL_EDGE := Color(0.05, 0.06, 0.08, 0.95)
const BADGE_BG := Color("#9A6424")
const BADGE_EDGE := Color("#EFCB76")
const SOUND_OPEN_TEXT := "الصوت: مفتوح"
const SOUND_MUTED_TEXT := "الصوت: مقفول"


class MenuBackdrop extends Control:
	## Light golden-hour grading over the live 3D world; darker only at the top
	## edge and above the wooden bottom bar.

	const TOP := Color(0.14, 0.08, 0.04, 0.46)
	const CLEAR := Color(0.14, 0.08, 0.04, 0.0)
	const LOW := Color(0.10, 0.06, 0.03, 0.10)
	const BOTTOM := Color(0.08, 0.045, 0.02, 0.80)
	const WARM := Color(1.0, 0.72, 0.32, 0.10)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var s: Vector2 = size
		if s.x <= 1.0 or s.y <= 1.0:
			return
		var steps: int = 32
		for i in steps:
			var t0: float = float(i) / float(steps)
			var t1: float = float(i + 1) / float(steps)
			draw_rect(Rect2(0.0, s.y * t0, s.x, s.y * (t1 - t0) + 1.0), _color_at((t0 + t1) * 0.5))
		draw_rect(Rect2(0.0, 0.0, s.x, s.y), WARM)

	func _color_at(t: float) -> Color:
		if t < 0.16:
			return TOP.lerp(CLEAR, t / 0.16)
		if t < 0.78:
			return CLEAR.lerp(LOW, (t - 0.16) / 0.62)
		return LOW.lerp(BOTTOM, (t - 0.78) / 0.22)


class TitleCartouche extends Control:
	## Ornate Egyptian cartouche: dark wood frame with gold bevel, pointed crest,
	## side lobes, bottom point, mosaic band and dark chocolate inner field.

	const INK := Color("#24120A")
	const GOLD := Color("#D9A441")
	const WOOD := Color("#5B3417")
	const BAND := Color("#F1E0BC")
	const FIELD := Color("#38200F")
	const TEAL := Color("#2E9B94")
	const ORANGE := Color("#D7652C")
	const CREAM := Color("#F4E8CC")
	const GOLD_LIGHT := Color("#E9BC55")
	const SHADOW := Color(0.0, 0.0, 0.0, 0.30)

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 60.0 or h < 60.0:
			return
		for i in 3:
			var off: float = float(i + 1) * 5.0
			_fill_shape(Rect2(0.0, off, w, h), 62.0, 48.0, 30.0, 34.0, SHADOW)
		var layers := [
			[0.0, INK],
			[5.0, GOLD],
			[13.0, WOOD],
			[42.0, BAND],
			[76.0, FIELD],
		]
		for layer in layers:
			var inset: float = layer[0]
			_fill_shape(
				Rect2(inset, inset, w - inset * 2.0, h - inset * 2.0),
				maxf(12.0, 62.0 - inset * 0.5),
				maxf(6.0, 48.0 - inset * 1.2),
				maxf(8.0, 34.0 - inset * 0.55),
				maxf(8.0, 34.0 - inset * 0.5),
				layer[1]
			)
		_draw_mosaic()
		_draw_rivets()

	func _fill_shape(rect: Rect2, corner: float, crest: float, point: float, lobe: float, color: Color) -> void:
		draw_colored_polygon(_shape_points(rect, corner, crest, point, lobe), color)

	func _shape_points(rect: Rect2, corner: float, crest: float, point: float, lobe: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		var x0: float = rect.position.x
		var y0: float = rect.position.y
		var x1: float = rect.end.x
		var y1: float = rect.end.y
		var cx: float = (x0 + x1) * 0.5
		var cy: float = (y0 + y1) * 0.5
		var r: float = minf(corner, minf(rect.size.x, rect.size.y) * 0.42)
		var cw: float = maxf(10.0, crest * 0.95)
		var pw: float = maxf(8.0, point * 0.95)
		var lw: float = minf(lobe, rect.size.y * 0.2)

		pts.append(Vector2(x0 + r, y0))
		pts.append(Vector2(cx - cw, y0))
		for i in range(1, 7):
			var t: float = float(i) / 7.0
			pts.append(Vector2(lerpf(cx - cw, cx, t), y0 - crest * (1.0 - pow(1.0 - t, 2.0))))
		pts.append(Vector2(cx, y0 - crest))
		for i in range(1, 7):
			var t2: float = float(i) / 7.0
			pts.append(Vector2(lerpf(cx, cx + cw, t2), y0 - crest * (1.0 - pow(t2, 2.0))))
		pts.append(Vector2(cx + cw, y0))
		pts.append(Vector2(x1 - r, y0))
		for i in range(1, 5):
			var a: float = -PI * 0.5 + (PI * 0.5) * float(i) / 5.0
			pts.append(Vector2(x1 - r + cos(a) * r, y0 + r + sin(a) * r))
		pts.append(Vector2(x1, cy - lw))
		for i in range(1, 6):
			var a2: float = -PI * 0.5 + PI * float(i) / 6.0
			pts.append(Vector2(x1 + cos(a2) * lw, cy + sin(a2) * lw))
		pts.append(Vector2(x1, cy + lw))
		pts.append(Vector2(x1, y1 - r))
		for i in range(1, 5):
			var a3: float = (PI * 0.5) * float(i) / 5.0
			pts.append(Vector2(x1 - r + cos(a3) * r, y1 - r + sin(a3) * r))
		pts.append(Vector2(cx + pw, y1))
		pts.append(Vector2(cx + pw * 0.45, y1 + point * 0.55))
		pts.append(Vector2(cx, y1 + point))
		pts.append(Vector2(cx - pw * 0.45, y1 + point * 0.55))
		pts.append(Vector2(cx - pw, y1))
		pts.append(Vector2(x0 + r, y1))
		for i in range(1, 5):
			var a4: float = PI * 0.5 + (PI * 0.5) * float(i) / 5.0
			pts.append(Vector2(x0 + r + cos(a4) * r, y1 - r + sin(a4) * r))
		pts.append(Vector2(x0, cy + lw))
		for i in range(1, 6):
			var a5: float = PI * 0.5 + PI * float(i) / 6.0
			pts.append(Vector2(x0 + cos(a5) * lw, cy + sin(a5) * lw))
		pts.append(Vector2(x0, cy - lw))
		pts.append(Vector2(x0, y0 + r))
		for i in range(1, 5):
			var a6: float = PI + (PI * 0.5) * float(i) / 5.0
			pts.append(Vector2(x0 + r + cos(a6) * r, y0 + r + sin(a6) * r))
		return pts

	func _draw_mosaic() -> void:
		var inset: float = 59.0
		var x0: float = inset
		var y0: float = inset
		var x1: float = size.x - inset
		var y1: float = size.y - inset
		if x1 - x0 < 90.0 or y1 - y0 < 90.0:
			return
		var palette := [TEAL, GOLD_LIGHT, ORANGE, CREAM]
		var step: float = 36.0
		var idx: int = 0
		var count_x: int = int((x1 - x0 - 44.0) / step)
		var start_x: float = (x0 + x1) * 0.5 - float(count_x - 1) * step * 0.5
		for i in count_x:
			var x: float = start_x + float(i) * step
			_draw_tile(Vector2(x, y0), 12.5, palette[idx % 4])
			idx += 1
			_draw_tile(Vector2(x, y1), 12.5, palette[(idx + 1) % 4])
			idx += 1
		var count_y: int = int((y1 - y0 - 44.0) / step)
		if count_y > 0:
			var start_y: float = (y0 + y1) * 0.5 - float(count_y - 1) * step * 0.5
			for i in count_y:
				var y: float = start_y + float(i) * step
				_draw_tile(Vector2(x0, y), 12.5, palette[idx % 4])
				idx += 1
				_draw_tile(Vector2(x1, y), 12.5, palette[(idx + 1) % 4])
				idx += 1

	func _draw_tile(center: Vector2, half: float, color: Color) -> void:
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(0.0, -half - 3.5),
			center + Vector2(half + 3.5, 0.0),
			center + Vector2(0.0, half + 3.5),
			center + Vector2(-half - 3.5, 0.0),
		]), INK)
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(0.0, -half),
			center + Vector2(half, 0.0),
			center + Vector2(0.0, half),
			center + Vector2(-half, 0.0),
		]), color)

	func _draw_rivets() -> void:
		var w: float = size.x
		var h: float = size.y
		var ins: float = 27.0
		for p in [
			Vector2(ins, ins), Vector2(w - ins, ins),
			Vector2(ins, h - ins), Vector2(w - ins, h - ins),
			Vector2(ins, h * 0.5), Vector2(w - ins, h * 0.5),
		]:
			draw_circle(p, 10.0, INK)
			draw_circle(p, 7.5, GOLD_LIGHT)
			draw_circle(p - Vector2(2.2, 2.2), 2.6, Color(1.0, 1.0, 1.0, 0.6))


class ParchmentRibbon extends Control:
	## Cream parchment ribbon with folded ends and a dark brown outline.

	const SHEET := Color("#F4E4C0")
	const SHEET_LIGHT := Color("#FCF2D6")
	const FOLD := Color("#D2B27C")
	const INK := Color("#3A2113")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 40.0 or h < 20.0:
			return
		var radius: int = 16
		var end_w: float = w * 0.15
		# Shadow
		_round_rect(Rect2(3.0, h * 0.14 + 8.0, w - 6.0, h * 0.82), radius + 4, Color(0.0, 0.0, 0.0, 0.30), Color.TRANSPARENT, 0)
		# Folded ends behind the sheet
		_round_rect(Rect2(0.0, h * 0.26, end_w + 10.0, h * 0.66), 12, FOLD, INK, 5)
		_round_rect(Rect2(w - end_w - 10.0, h * 0.26, end_w + 10.0, h * 0.66), 12, FOLD, INK, 5)
		# Fold shading on the tabs
		_round_rect(Rect2(6.0, h * 0.36, end_w - 8.0, h * 0.40), 8, Color(0.62, 0.48, 0.28, 0.45), Color.TRANSPARENT, 0)
		_round_rect(Rect2(w - end_w - 2.0, h * 0.36, end_w - 8.0, h * 0.40), 8, Color(0.62, 0.48, 0.28, 0.45), Color.TRANSPARENT, 0)
		# Main sheet
		_round_rect(Rect2(w * 0.06, 2.0, w * 0.88, h * 0.82), radius, SHEET, INK, 5)
		# Top highlight
		_round_rect(Rect2(w * 0.09, 8.0, w * 0.82, h * 0.22), 10, SHEET_LIGHT, Color.TRANSPARENT, 0)
		# Fold creases
		draw_line(Vector2(w * 0.17, 8.0), Vector2(w * 0.17, h * 0.82), Color(0.55, 0.40, 0.20, 0.45), 4.0)
		draw_line(Vector2(w * 0.83, 8.0), Vector2(w * 0.83, h * 0.82), Color(0.55, 0.40, 0.20, 0.45), 4.0)

	func _round_rect(rect: Rect2, radius: int, fill: Color, border: Color, border_w: int) -> void:
		var sb := StyleBoxFlat.new()
		sb.bg_color = fill
		sb.set_corner_radius_all(radius)
		if border_w > 0:
			sb.border_color = border
			sb.set_border_width_all(border_w)
		draw_style_box(sb, rect)


class WoodenBottomBar extends Control:
	## Wooden bar with a teal/gold top trim and horizontal grain.

	const WOOD := Color("#6E4220")
	const WOOD_DARK := Color("#4F2D14")
	const WOOD_LIGHT := Color("#8A5A2C")
	const TEAL := Color("#1F938C")
	const TEAL_DARK := Color("#0E4A46")
	const GOLD := Color("#E0B23A")

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		resized.connect(queue_redraw)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 10.0 or h < 10.0:
			return
		draw_rect(Rect2(0.0, -10.0, w, 10.0), Color(0.0, 0.0, 0.0, 0.30))
		draw_rect(Rect2(0.0, 18.0, w, h - 18.0), WOOD)
		var lines := [0.26, 0.42, 0.58, 0.74, 0.90]
		for i in lines.size():
			var y: float = 18.0 + (h - 18.0) * float(lines[i])
			if i % 2 == 0:
				draw_line(Vector2(0.0, y), Vector2(w, y), WOOD_DARK, 4.0)
			else:
				draw_line(Vector2(0.0, y), Vector2(w, y), WOOD_LIGHT, 3.0)
		for i in range(1, 8):
			var x: float = w * float(i) / 8.0 + 19.0 * float(i % 2)
			draw_line(Vector2(x, 24.0), Vector2(x, h), Color(0.25, 0.13, 0.05, 0.22), 3.0)
		# Teal top trim with a gold line under it
		draw_rect(Rect2(0.0, 0.0, w, 20.0), TEAL_DARK)
		draw_rect(Rect2(0.0, 2.0, w, 12.0), TEAL)
		draw_rect(Rect2(0.0, 15.0, w, 5.0), GOLD)
		draw_rect(Rect2(0.0, 20.0, w, 3.0), Color(0.16, 0.08, 0.03, 0.55))


var _fonts: Dictionary = {}
var _root: Control
var _wallet_label: Label
var _gem_label: Label
var _stage_pill: PanelContainer
var _stage_pill_label: Label
var _continue_frame: PanelContainer
var _continue_btn: Button
var _continue_label: Label
var _continue_icon: Control
var _continue_pill: PanelContainer
var _continue_pill_label: Label
var _new_game_btn: Button
var _settings_btn: Button
var _sound_btn: Button
var _sound_icon: Control
var _shop_btn: Button
var _achievements_btn: Button
var _confirm: Control
var _settings: Control
var _settings_sound_btn: Button
var _settings_sound_label: Label
var _settings_sound_icon: Control
var _settings_progress_lbl: Label
var _built: bool = false


func _ready() -> void:
	layer = 2
	if not is_in_group("main_menu"):
		add_to_group("main_menu")
	_fonts = UIStyle.get_fonts()
	_build()
	_root.visible = false
	Game.cash_changed.connect(_on_cash_changed)
	Game.stage_changed.connect(_on_stage_changed)
	Game.sound_changed.connect(_on_sound_changed)
	Game.daily_goals_updated.connect(_on_daily_goals_updated)
	_refresh_state()
	_refresh_sound_ui()
	_refresh_settings_info()


func is_open() -> bool:
	return _root != null and _root.visible


func open_menu() -> void:
	if _root == null:
		return
	if _confirm != null:
		_confirm.close()
	if _settings != null:
		_settings.visible = false
	_refresh_state()
	_refresh_sound_ui()
	_refresh_settings_info()
	_set_hud_visible(false)
	_root.visible = true
	var joystick := get_tree().get_first_node_in_group("joystick")
	if joystick != null:
		if joystick.has_method("register_modal"):
			joystick.call("register_modal", _root)
		if joystick.has_method("_reset_all_touch_state"):
			joystick.call("_reset_all_touch_state")


func close_menu() -> void:
	if _root == null:
		return
	if _confirm != null:
		_confirm.close()
	if _settings != null:
		_settings.visible = false
	_root.visible = false
	_set_hud_visible(true)


func _build() -> void:
	if _built:
		return
	_built = true

	_root = Control.new()
	_root.name = "Root"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_root.add_to_group("ui_modal")
	add_child(_root)

	var backdrop := MenuBackdrop.new()
	backdrop.name = "Backdrop"
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.add_child(backdrop)

	_build_top_bar()
	_build_title_plaque()
	_build_action_buttons()
	_build_bottom_bar()
	_build_settings_modal()

	_confirm = ConfirmDialogScript.new()
	_confirm.name = "ConfirmDialog"
	_root.add_child(_confirm)
	_confirm.confirmed.connect(_on_new_game_confirmed)


func _build_top_bar() -> void:
	# Top-left: dark charcoal rounded-square utility buttons
	var gear_icon := GearIconScript.new()
	gear_icon.name = "GearIcon"
	gear_icon.icon_color = Color("#FFF6E4")
	_settings_btn = _make_square_button("SettingsButton", gear_icon, 54.0)
	_settings_btn.tooltip_text = "الإعدادات والمعلومات"
	_settings_btn.pressed.connect(_open_settings)
	_root.add_child(_settings_btn)
	_settings_btn.position = Vector2(36.0, 34.0)
	_settings_btn.size = Vector2(96.0, 96.0)

	_sound_icon = SpeakerIconScript.new()
	_sound_icon.name = "SpeakerIcon"
	_sound_icon.icon_color = Color("#FFF6E4")
	_sound_icon.muted_color = Color("#FF6B5E")
	_sound_btn = _make_square_button("SoundButton", _sound_icon, 54.0)
	_sound_btn.tooltip_text = "الصوت"
	_sound_btn.pressed.connect(_on_sound_pressed)
	_root.add_child(_sound_btn)
	_sound_btn.position = Vector2(148.0, 34.0)
	_sound_btn.size = Vector2(96.0, 96.0)

	# Top-right: coin + gem counters in dark slate capsules
	var row := HBoxContainer.new()
	row.name = "TopRight"
	row.anchor_left = 1.0
	row.anchor_right = 1.0
	row.anchor_top = 0.0
	row.anchor_bottom = 0.0
	row.offset_left = -690.0
	row.offset_right = -30.0
	row.offset_top = 34.0
	row.offset_bottom = 126.0
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 14)
	_root.add_child(row)

	var pill_style := UIStyle.make_plaque_style(PILL_BG, PILL_EDGE, 46, 3, 4, 6)

	# Coin pill (cash)
	var coin_pill := PanelContainer.new()
	coin_pill.name = "CoinPill"
	coin_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_pill.custom_minimum_size = Vector2(0.0, 88.0)
	coin_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_pill.add_theme_stylebox_override("panel", pill_style)
	row.add_child(coin_pill)
	var coin_margin := MarginContainer.new()
	coin_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_margin.add_theme_constant_override("margin_left", 8)
	coin_margin.add_theme_constant_override("margin_right", 26)
	coin_margin.add_theme_constant_override("margin_top", 8)
	coin_margin.add_theme_constant_override("margin_bottom", 8)
	coin_pill.add_child(coin_margin)
	var coin_row := HBoxContainer.new()
	coin_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coin_row.add_theme_constant_override("separation", 8)
	coin_margin.add_child(coin_row)
	var coin_slot := Control.new()
	coin_slot.custom_minimum_size = Vector2(76.0, 70.0)
	coin_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_row.add_child(coin_slot)
	var coin := CoinIconScript.new()
	coin.name = "CoinIcon"
	coin.affordable = true
	coin.position = Vector2(0.0, 4.0)
	coin.size = Vector2(62.0, 62.0)
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_slot.add_child(coin)
	var coin_plus := _make_plus_badge()
	coin_plus.position = Vector2(40.0, 36.0)
	coin_slot.add_child(coin_plus)
	_wallet_label = Label.new()
	_wallet_label.name = "CashLabel"
	_wallet_label.text = "0"
	_wallet_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIStyle.style_label(_wallet_label, _fonts.get("inter"), 40, UIStyle.CREAM, false)
	_add_text_shadow(_wallet_label, 3, 5)
	coin_row.add_child(_wallet_label)

	# Gem pill (decor tokens)
	var gem_pill := PanelContainer.new()
	gem_pill.name = "GemPill"
	gem_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gem_pill.custom_minimum_size = Vector2(0.0, 88.0)
	gem_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem_pill.add_theme_stylebox_override("panel", pill_style)
	row.add_child(gem_pill)
	var gem_margin := MarginContainer.new()
	gem_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem_margin.add_theme_constant_override("margin_left", 8)
	gem_margin.add_theme_constant_override("margin_right", 24)
	gem_margin.add_theme_constant_override("margin_top", 8)
	gem_margin.add_theme_constant_override("margin_bottom", 8)
	gem_pill.add_child(gem_margin)
	var gem_row := HBoxContainer.new()
	gem_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem_row.alignment = BoxContainer.ALIGNMENT_CENTER
	gem_row.add_theme_constant_override("separation", 8)
	gem_margin.add_child(gem_row)
	var gem_slot := Control.new()
	gem_slot.custom_minimum_size = Vector2(72.0, 70.0)
	gem_slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	gem_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem_row.add_child(gem_slot)
	var gem := GemIconScript.new()
	gem.name = "GemIcon"
	gem.position = Vector2(2.0, 6.0)
	gem.size = Vector2(58.0, 58.0)
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gem_slot.add_child(gem)
	var gem_plus := _make_plus_badge()
	gem_plus.position = Vector2(38.0, 38.0)
	gem_slot.add_child(gem_plus)
	_gem_label = Label.new()
	_gem_label.name = "GemLabel"
	_gem_label.text = "0"
	_gem_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIStyle.style_label(_gem_label, _fonts.get("inter"), 40, UIStyle.CREAM, false)
	_add_text_shadow(_gem_label, 3, 5)
	gem_row.add_child(_gem_label)

	# Saved stage badge below the counters
	_stage_pill = PanelContainer.new()
	_stage_pill.name = "StageBadge"
	_stage_pill.anchor_left = 1.0
	_stage_pill.anchor_right = 1.0
	_stage_pill.anchor_top = 0.0
	_stage_pill.anchor_bottom = 0.0
	_stage_pill.offset_left = -242.0
	_stage_pill.offset_right = -30.0
	_stage_pill.offset_top = 138.0
	_stage_pill.offset_bottom = 204.0
	_stage_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pill.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(BADGE_BG, BADGE_EDGE, 32, 3, 3, 5))
	_root.add_child(_stage_pill)

	_stage_pill_label = Label.new()
	_stage_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_pill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_pill_label.text = "المرحلة 1"
	UIStyle.style_label(_stage_pill_label, _fonts.get("cairo"), 30, UIStyle.CREAM, true)
	_add_text_shadow(_stage_pill_label, 2, 4)
	_stage_pill.add_child(_stage_pill_label)


func _make_square_button(btn_name: String, icon: Control, icon_size: float) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(96.0, 96.0)
	UIStyle.apply_button_styles(
		btn,
		UIStyle.make_plaque_style(DARK_BTN, DARK_BTN_EDGE, 24, 3, 4, 6),
		UIStyle.make_plaque_style(DARK_BTN_PRESSED, DARK_BTN_EDGE, 24, 3, 0, 2)
	)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2((96.0 - icon_size) * 0.5, (96.0 - icon_size) * 0.5)
	icon.size = Vector2(icon_size, icon_size)
	btn.add_child(icon)
	var hl := Panel.new()
	hl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hl.anchor_left = 0.0
	hl.anchor_right = 1.0
	hl.anchor_top = 0.0
	hl.anchor_bottom = 0.0
	hl.offset_left = 10.0
	hl.offset_right = -10.0
	hl.offset_top = 8.0
	hl.offset_bottom = 30.0
	hl.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(Color(1.0, 1.0, 1.0, 0.10), Color.TRANSPARENT, 14, 0, 0, 0))
	btn.add_child(hl)
	return btn


func _make_plus_badge() -> Control:
	var badge := Panel.new()
	badge.name = "PlusBadge"
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.size = Vector2(30.0, 30.0)
	badge.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(Color("#45C24E"), UIStyle.INK, 15, 2, 0, 0))
	var lbl := Label.new()
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.offset_top = -2.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "+"
	UIStyle.style_label(lbl, _fonts.get("inter"), 22, UIStyle.CREAM, false)
	badge.add_child(lbl)
	return badge


func _add_text_shadow(lbl: Label, offset_y: int, size: int) -> void:
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	lbl.add_theme_constant_override("shadow_offset_x", 0)
	lbl.add_theme_constant_override("shadow_offset_y", offset_y)
	lbl.add_theme_constant_override("shadow_outline_size", size)


func _build_title_plaque() -> void:
	var cartouche := TitleCartouche.new()
	cartouche.name = "TitlePlaque"
	cartouche.anchor_left = 0.5
	cartouche.anchor_right = 0.5
	cartouche.anchor_top = 0.0
	cartouche.anchor_bottom = 0.0
	cartouche.offset_left = -300.0
	cartouche.offset_right = 300.0
	cartouche.offset_top = 132.0
	cartouche.offset_bottom = 644.0
	_root.add_child(cartouche)

	# 3D extruded gold title: dark extrusion layer under the gold face
	var title_ext := Label.new()
	title_ext.name = "TitleExtrusion"
	title_ext.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title_ext.offset_left = 88.0
	title_ext.offset_right = -88.0
	title_ext.offset_top = 78.0
	title_ext.offset_bottom = -118.0
	title_ext.text = "ملك\nالفول"
	title_ext.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_ext.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_ext.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(title_ext, _fonts.get("lalezar"), 120, Color("#5A2410"), true)
	title_ext.add_theme_constant_override("line_spacing", -48)
	title_ext.add_theme_color_override("font_outline_color", Color("#35140A"))
	title_ext.add_theme_constant_override("outline_size", 14)
	title_ext.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.38))
	title_ext.add_theme_constant_override("shadow_offset_x", 0)
	title_ext.add_theme_constant_override("shadow_offset_y", 8)
	title_ext.add_theme_constant_override("shadow_outline_size", 6)
	cartouche.add_child(title_ext)

	var title := Label.new()
	title.name = "TitleLabel"
	title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	title.offset_left = 88.0
	title.offset_right = -88.0
	title.offset_top = 66.0
	title.offset_bottom = -130.0
	title.text = "ملك\nالفول"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(title, _fonts.get("lalezar"), 120, Color("#F8CE5C"), true)
	title.add_theme_constant_override("line_spacing", -48)
	title.add_theme_color_override("font_outline_color", Color("#8A4214"))
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_shadow_color", Color(0.12, 0.05, 0.0, 0.5))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 6)
	title.add_theme_constant_override("shadow_outline_size", 4)
	cartouche.add_child(title)

	# Parchment ribbon with the subtitle
	var ribbon := ParchmentRibbon.new()
	ribbon.name = "Ribbon"
	ribbon.anchor_left = 0.5
	ribbon.anchor_right = 0.5
	ribbon.anchor_top = 1.0
	ribbon.anchor_bottom = 1.0
	ribbon.offset_left = -215.0
	ribbon.offset_right = 215.0
	ribbon.offset_top = -76.0
	ribbon.offset_bottom = 18.0
	ribbon.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cartouche.add_child(ribbon)

	var subtitle := Label.new()
	subtitle.name = "SubtitleLabel"
	subtitle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	subtitle.offset_top = -2.0
	subtitle.offset_bottom = -16.0
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.text = "فول وطعمية"
	UIStyle.style_label(subtitle, _fonts.get("lalezar"), 46, Color("#4A2A12"), true)
	ribbon.add_child(subtitle)


func _add_gloss(btn: Button, ratio: float, side: float, top: float, radius: int) -> void:
	## Translucent top highlight strip that makes a button face look glossy.
	var gloss := Panel.new()
	gloss.name = "Gloss"
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gloss.anchor_left = 0.0
	gloss.anchor_right = 1.0
	gloss.anchor_top = 0.0
	gloss.anchor_bottom = ratio
	gloss.offset_left = side
	gloss.offset_right = -side
	gloss.offset_top = top
	gloss.offset_bottom = 0.0
	gloss.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(Color(1.0, 1.0, 1.0, 0.16), Color.TRANSPARENT, radius, 0, 0, 0))
	btn.add_child(gloss)


func _build_action_buttons() -> void:
	# Primary: «استمرار اللعب» — teal rim, brown wood frame with rivets, glossy green face
	_continue_frame = PanelContainer.new()
	_continue_frame.name = "ContinueFrame"
	_continue_frame.anchor_left = 0.5
	_continue_frame.anchor_right = 0.5
	_continue_frame.anchor_top = 1.0
	_continue_frame.anchor_bottom = 1.0
	_continue_frame.offset_left = -345.0
	_continue_frame.offset_right = 345.0
	_continue_frame.offset_top = -384.0
	_continue_frame.offset_bottom = -384.0
	_continue_frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_continue_frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_continue_frame.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(Color("#0F514D"), Color("#092B29"), 43, 3, 7, 12))
	_root.add_child(_continue_frame)

	var teal_margin := MarginContainer.new()
	teal_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	teal_margin.add_theme_constant_override("margin_left", 6)
	teal_margin.add_theme_constant_override("margin_top", 6)
	teal_margin.add_theme_constant_override("margin_right", 6)
	teal_margin.add_theme_constant_override("margin_bottom", 6)
	_continue_frame.add_child(teal_margin)

	var teal_panel := PanelContainer.new()
	teal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	teal_panel.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(Color("#2BA69F"), Color("#17615C"), 37, 3, 0, 0))
	teal_margin.add_child(teal_panel)

	var teal_inner := MarginContainer.new()
	teal_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	teal_inner.add_theme_constant_override("margin_left", 10)
	teal_inner.add_theme_constant_override("margin_top", 10)
	teal_inner.add_theme_constant_override("margin_right", 10)
	teal_inner.add_theme_constant_override("margin_bottom", 10)
	teal_panel.add_child(teal_inner)

	var wood := PanelContainer.new()
	wood.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(BROWN_WOOD, Color("#D9A441"), 28, 4, 0, 0))
	teal_inner.add_child(wood)

	var wood_margin := MarginContainer.new()
	wood_margin.add_theme_constant_override("margin_left", 24)
	wood_margin.add_theme_constant_override("margin_top", 22)
	wood_margin.add_theme_constant_override("margin_right", 24)
	wood_margin.add_theme_constant_override("margin_bottom", 20)
	wood.add_child(wood_margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	wood_margin.add_child(col)

	_continue_icon = PlayIconScript.new()
	_continue_icon.name = "PlayIcon"
	_continue_icon.icon_color = Color("#FFD95A")
	_continue_icon.outline_color = Color("#3A2113")
	var continue_row := MenuWidgets.make_icon_button(
		"استمرار اللعب", _fonts.get("lalezar"), 58, CONTINUE_GREEN, UIStyle.CREAM, 168.0, 26, _continue_icon, 66.0, 8
	)
	_continue_btn = continue_row["button"]
	_continue_label = continue_row["label"]
	_continue_btn.name = "ContinueButton"
	_add_gloss(_continue_btn, 0.32, 10.0, 8.0, 20)
	_continue_btn.pressed.connect(_on_continue_pressed)
	col.add_child(_continue_btn)

	var pill_center := CenterContainer.new()
	col.add_child(pill_center)

	_continue_pill = PanelContainer.new()
	_continue_pill.name = "ContinueStageBadge"
	var pill_sb := UIStyle.make_plaque_style(Color("#F4E4C0"), Color("#3A2113"), 24, 3, 2, 4)
	pill_sb.content_margin_left = 34.0
	pill_sb.content_margin_right = 34.0
	pill_sb.content_margin_top = 2.0
	pill_sb.content_margin_bottom = 6.0
	_continue_pill.add_theme_stylebox_override("panel", pill_sb)
	pill_center.add_child(_continue_pill)

	_continue_pill_label = Label.new()
	_continue_pill_label.name = "ContinueStageLabel"
	_continue_pill_label.text = "المرحلة 1 - عربية الفول"
	_continue_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(_continue_pill_label, _fonts.get("cairo"), 30, Color("#4A2A12"), true)
	_continue_pill.add_child(_continue_pill_label)

	var rivets := CornerRivetsScript.new()
	rivets.name = "Rivets"
	rivets.inset = 25.0
	rivets.radius = 8.0
	rivets.side_mids = false
	rivets.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wood.add_child(rivets)

	# Secondary: «لعبة جديدة» — gold rim and glossy amber face with star
	var new_game_frame := PanelContainer.new()
	new_game_frame.name = "NewGameFrame"
	new_game_frame.anchor_left = 0.5
	new_game_frame.anchor_right = 0.5
	new_game_frame.anchor_top = 1.0
	new_game_frame.anchor_bottom = 1.0
	new_game_frame.offset_left = -285.0
	new_game_frame.offset_right = 285.0
	new_game_frame.offset_top = -212.0
	new_game_frame.offset_bottom = -212.0
	new_game_frame.grow_horizontal = Control.GROW_DIRECTION_BOTH
	new_game_frame.grow_vertical = Control.GROW_DIRECTION_BEGIN
	new_game_frame.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(Color("#8A5518"), Color("#47280B"), 40, 4, 7, 10))
	_root.add_child(new_game_frame)

	var new_margin := MarginContainer.new()
	new_margin.add_theme_constant_override("margin_left", 10)
	new_margin.add_theme_constant_override("margin_top", 10)
	new_margin.add_theme_constant_override("margin_right", 10)
	new_margin.add_theme_constant_override("margin_bottom", 10)
	new_game_frame.add_child(new_margin)

	var star := StarIconScript.new()
	star.name = "StarIcon"
	star.sparkles = true
	star.icon_color = Color("#FFF0A8")
	star.outline_color = Color("#6B3D10")
	var new_row := MenuWidgets.make_icon_button(
		"لعبة جديدة", _fonts.get("lalezar"), 54, NEW_GAME_GOLD, UIStyle.CREAM, 136.0, 28, star, 62.0, 8
	)
	_new_game_btn = new_row["button"]
	_new_game_btn.name = "NewGameButton"
	_add_gloss(_new_game_btn, 0.32, 10.0, 8.0, 22)
	_new_game_btn.pressed.connect(_on_new_game_pressed)
	new_margin.add_child(_new_game_btn)


func _build_bottom_bar() -> void:
	var bar := WoodenBottomBar.new()
	bar.name = "BottomBar"
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 1.0
	bar.anchor_bottom = 1.0
	bar.offset_left = 0.0
	bar.offset_right = 0.0
	bar.offset_top = -154.0
	bar.offset_bottom = 0.0
	bar.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.add_child(bar)

	var bar_row := HBoxContainer.new()
	bar_row.name = "BarButtons"
	bar_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar_row.offset_top = 40.0
	bar_row.offset_bottom = -20.0
	bar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar_row.add_theme_constant_override("separation", 26)
	bar.add_child(bar_row)

	var cart := CartIconScript.new()
	cart.name = "CartIcon"
	cart.icon_color = Color("#F2C76A")
	var shop_row := MenuWidgets.make_icon_button("المتجر", _fonts.get("lalezar"), 40, Color("#A9723F"), UIStyle.CREAM, 88.0, 22, cart, 44.0, 4)
	_shop_btn = shop_row["button"]
	_shop_btn.name = "ShopButton"
	_restyle_nav_button(_shop_btn)
	_shop_btn.pressed.connect(_on_shop_pressed)
	bar_row.add_child(_shop_btn)

	var trophy := TrophyIconScript.new()
	trophy.name = "TrophyIcon"
	trophy.icon_color = Color("#F2C76A")
	var ach_row := MenuWidgets.make_icon_button("الإنجازات", _fonts.get("lalezar"), 40, Color("#A9723F"), UIStyle.CREAM, 88.0, 22, trophy, 44.0, 4)
	_achievements_btn = ach_row["button"]
	_achievements_btn.name = "AchievementsButton"
	_restyle_nav_button(_achievements_btn)
	_achievements_btn.pressed.connect(_on_achievements_pressed)
	bar_row.add_child(_achievements_btn)


func _restyle_nav_button(btn: Button) -> void:
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.custom_minimum_size.x = 272.0
	UIStyle.apply_button_styles(
		btn,
		UIStyle.make_plaque_style(Color("#A9723F"), Color("#E0B45F"), 22, 4, 3, 5),
		UIStyle.make_plaque_style(Color("#8E5E32"), Color("#E0B45F"), 22, 4, 0, 2)
	)


func _build_settings_modal() -> void:
	_settings = Control.new()
	_settings.name = "SettingsModal"
	_root.add_child(_settings)
	var frame := MenuWidgets.build_modal(_settings, "الإعدادات والمعلومات", 840.0, _close_settings)
	var content: VBoxContainer = frame["content"]

	_settings_sound_icon = SpeakerIconScript.new()
	_settings_sound_icon.name = "SettingsSpeakerIcon"
	var sound_row := MenuWidgets.make_icon_button(
		SOUND_OPEN_TEXT, _fonts.get("cairo"), 32, UIStyle.DARK_GREEN, UIStyle.CREAM, 104.0, 22, _settings_sound_icon, 52.0
	)
	_settings_sound_btn = sound_row["button"]
	_settings_sound_label = sound_row["label"]
	_settings_sound_btn.name = "SettingsSoundButton"
	_settings_sound_btn.pressed.connect(_on_sound_pressed)
	content.add_child(_settings_sound_btn)

	var info := PanelContainer.new()
	info.name = "InfoPanel"
	info.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(Color("#E9D9B6"), UIStyle.INK, 22, 3, 0, 0))
	content.add_child(info)

	var info_margin := MarginContainer.new()
	info_margin.add_theme_constant_override("margin_left", 24)
	info_margin.add_theme_constant_override("margin_top", 18)
	info_margin.add_theme_constant_override("margin_right", 24)
	info_margin.add_theme_constant_override("margin_bottom", 18)
	info.add_child(info_margin)

	var info_col := VBoxContainer.new()
	info_col.add_theme_constant_override("separation", 8)
	info_margin.add_child(info_col)

	var game_title := Label.new()
	game_title.text = "ملك الفول"
	game_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(game_title, _fonts.get("lalezar"), 44, UIStyle.DARK_GREEN, true)
	info_col.add_child(game_title)

	var tagline := Label.new()
	tagline.text = "فول وطعمية على أصوله!"
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(tagline, _fonts.get("cairo"), 28, UIStyle.INK, true)
	info_col.add_child(tagline)

	_settings_progress_lbl = Label.new()
	_settings_progress_lbl.name = "ProgressLabel"
	_settings_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(_settings_progress_lbl, _fonts.get("cairo"), 26, Color("#4A3A2A"), true)
	info_col.add_child(_settings_progress_lbl)

	var version := Label.new()
	version.text = "الإصدار 1.0"
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(version, _fonts.get("cairo"), 24, UIStyle.GREY_INK, true)
	info_col.add_child(version)

	var ok_btn := MenuWidgets.make_text_button("تمام", _fonts.get("lalezar"), 42, UIStyle.DARK_GREEN, UIStyle.CREAM, 104.0, 22, 0)
	ok_btn.name = "SettingsOkButton"
	ok_btn.pressed.connect(_close_settings)
	content.add_child(ok_btn)

	_settings.visible = false


func _refresh_state() -> void:
	if _wallet_label == null:
		return
	var has_save: bool = Game.has_save()
	_wallet_label.text = Game.format_number(Game.cash)
	_gem_label.text = Game.format_number(Game.decor_tokens)
	_continue_btn.disabled = not has_save
	_continue_pill.visible = has_save
	_stage_pill.visible = has_save
	var stage_num_text := Game.format_number(Game.get_stage_number())
	var stage_text := "المرحلة %s" % stage_num_text
	var pill_text := "المرحلة %s - %s" % [stage_num_text, Game.get_stage_name()]
	_continue_pill_label.text = pill_text
	_stage_pill_label.text = stage_text
	if has_save:
		MenuWidgets.style_button(_continue_btn, _fonts.get("lalezar"), 58, CONTINUE_GREEN, UIStyle.CREAM, 26, 168.0, 8)
		_continue_label.add_theme_color_override("font_color", UIStyle.CREAM)
		_continue_label.add_theme_color_override("font_outline_color", UIStyle.INK)
		_continue_label.add_theme_constant_override("outline_size", 8)
		_continue_icon.modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		MenuWidgets.style_button(_continue_btn, _fonts.get("lalezar"), 58, UIStyle.GREY_FILL, UIStyle.GREY_INK, 26, 168.0, 0)
		_continue_label.add_theme_color_override("font_color", UIStyle.GREY_INK)
		_continue_label.add_theme_constant_override("outline_size", 0)
		_continue_icon.modulate = Color(1.0, 1.0, 1.0, 0.42)


func _refresh_sound_ui() -> void:
	var enabled: bool = Game.sound_enabled
	if _sound_icon != null:
		_sound_icon.muted = not enabled
	if _settings_sound_label != null:
		_settings_sound_label.text = SOUND_OPEN_TEXT if enabled else SOUND_MUTED_TEXT
	if _settings_sound_icon != null:
		_settings_sound_icon.muted = not enabled


func _refresh_settings_info() -> void:
	if _settings_progress_lbl == null:
		return
	if Game.has_save():
		_settings_progress_lbl.text = "المرحلة الحالية: %s\nالكاش: %s" % [
			Game.format_number(Game.get_stage_number()),
			Game.format_number(Game.cash),
		]
	else:
		_settings_progress_lbl.text = "لسه مفيش تقدم محفوظ\nالكاش: %s" % Game.format_number(Game.cash)


func _open_settings() -> void:
	_refresh_settings_info()
	_settings.visible = true


func _close_settings() -> void:
	_settings.visible = false


func _on_continue_pressed() -> void:
	close_menu()


func _on_new_game_pressed() -> void:
	if Game.has_progress():
		_confirm.open()
	else:
		_begin_new_game()


func _on_new_game_confirmed() -> void:
	_begin_new_game()


func _begin_new_game() -> void:
	close_menu()
	Game.start_new_game()


func _on_shop_pressed() -> void:
	_close_menu_and_open_drawer("upgrades")


func _on_achievements_pressed() -> void:
	_close_menu_and_open_drawer("daily_goals")


func _close_menu_and_open_drawer(drawer_id: String) -> void:
	close_menu()
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("open_drawer_by_id"):
		hud.call("open_drawer_by_id", drawer_id)


func _on_sound_pressed() -> void:
	Game.toggle_sound()


func _on_sound_changed(_enabled: bool) -> void:
	_refresh_sound_ui()


func _on_cash_changed(_total: int) -> void:
	if _wallet_label == null:
		return
	_wallet_label.text = Game.format_number(Game.cash)
	_refresh_settings_info()


func _on_daily_goals_updated() -> void:
	if _gem_label != null:
		_gem_label.text = Game.format_number(Game.decor_tokens)


func _on_stage_changed(_stage_number: int, _stage_name: String, _is_transform: bool) -> void:
	_refresh_state()
	_refresh_settings_info()


func _set_hud_visible(show_hud: bool) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("set_hud_visible"):
		hud.call("set_hud_visible", show_hud)
