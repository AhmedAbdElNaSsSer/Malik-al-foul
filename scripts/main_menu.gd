extends CanvasLayer

## Main menu overlay for «ملك الفول», drawn above the live 3D game world.
## Top bar: settings/info, sound mute toggle and cash. Continue (green) resumes the
## saved stage; New Game (gold) asks for confirmation before resetting progress.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const MenuWidgets := preload("res://scripts/ui/menu_widgets.gd")
const CoinIconScript := preload("res://scripts/ui/coin_icon.gd")
const GearIconScript := preload("res://scripts/ui/gear_icon.gd")
const SpeakerIconScript := preload("res://scripts/ui/speaker_icon.gd")
const PlayIconScript := preload("res://scripts/ui/play_icon.gd")
const StarIconScript := preload("res://scripts/ui/star_icon.gd")
const ConfirmDialogScript := preload("res://scripts/ui/confirm_dialog.gd")

const CONTINUE_GREEN := Color("#3F9E52")
const NEW_GAME_GOLD := Color("#E2B242")
const BROWN_WOOD := Color("#6E4A2A")
const BROWN_DARK := Color("#3A2A1D")
const SOUND_OPEN_TEXT := "الصوت: مفتوح"
const SOUND_MUTED_TEXT := "الصوت: مقفول"


class MenuBackdrop extends Control:
	## Warm vignette over the live 3D world plus the teal/gold bottom trim.

	const TOP := Color(0.10, 0.06, 0.035, 0.84)
	const MID_TOP := Color(0.10, 0.06, 0.035, 0.30)
	const MID_LOW := Color(0.09, 0.055, 0.03, 0.42)
	const BOTTOM := Color(0.07, 0.04, 0.02, 0.90)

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
		draw_rect(Rect2(0.0, s.y - 28.0, s.x, 6.0), Color(0.88, 0.70, 0.23, 0.95))
		draw_rect(Rect2(0.0, s.y - 22.0, s.x, 22.0), Color(0.14, 0.36, 0.34, 0.95))

	func _color_at(t: float) -> Color:
		if t < 0.42:
			return TOP.lerp(MID_TOP, t / 0.42)
		if t < 0.72:
			return MID_TOP.lerp(MID_LOW, (t - 0.42) / 0.30)
		return MID_LOW.lerp(BOTTOM, (t - 0.72) / 0.28)


var _fonts: Dictionary = {}
var _root: Control
var _wallet_label: Label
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
	_build_settings_modal()

	_confirm = ConfirmDialogScript.new()
	_confirm.name = "ConfirmDialog"
	_root.add_child(_confirm)
	_confirm.confirmed.connect(_on_new_game_confirmed)


func _build_top_bar() -> void:
	var bar := HBoxContainer.new()
	bar.name = "TopBar"
	bar.anchor_left = 0.0
	bar.anchor_right = 1.0
	bar.anchor_top = 0.0
	bar.anchor_bottom = 0.0
	bar.offset_left = 44.0
	bar.offset_top = 56.0
	bar.offset_right = -44.0
	bar.offset_bottom = 160.0
	bar.add_theme_constant_override("separation", 16)
	_root.add_child(bar)

	var gear_icon := GearIconScript.new()
	gear_icon.name = "GearIcon"
	_settings_btn = _make_square_button("SettingsButton", gear_icon, 58.0)
	_settings_btn.tooltip_text = "الإعدادات والمعلومات"
	_settings_btn.pressed.connect(_open_settings)
	bar.add_child(_settings_btn)

	_sound_icon = SpeakerIconScript.new()
	_sound_icon.name = "SpeakerIcon"
	_sound_btn = _make_square_button("SoundButton", _sound_icon, 58.0)
	_sound_btn.tooltip_text = "الصوت"
	_sound_btn.pressed.connect(_on_sound_pressed)
	bar.add_child(_sound_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(spacer)

	var wallet := PanelContainer.new()
	wallet.name = "WalletPill"
	wallet.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wallet.custom_minimum_size = Vector2(300.0, 104.0)
	wallet.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 28, 4, 3, 6))
	bar.add_child(wallet)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 26)
	margin.add_theme_constant_override("margin_bottom", 10)
	wallet.add_child(margin)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	margin.add_child(row)

	var coin := CoinIconScript.new()
	coin.affordable = true
	coin.custom_minimum_size = Vector2(60.0, 60.0)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(coin)

	_wallet_label = Label.new()
	_wallet_label.name = "CashLabel"
	_wallet_label.text = "0"
	_wallet_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_wallet_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_wallet_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	UIStyle.style_label(_wallet_label, _fonts.get("inter"), 46, UIStyle.INK, false)
	row.add_child(_wallet_label)

	_stage_pill = PanelContainer.new()
	_stage_pill.name = "StageBadge"
	_stage_pill.anchor_left = 1.0
	_stage_pill.anchor_right = 1.0
	_stage_pill.offset_left = -304.0
	_stage_pill.offset_right = -44.0
	_stage_pill.offset_top = 178.0
	_stage_pill.offset_bottom = 240.0
	_stage_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pill.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(Color("#6B4A2B"), UIStyle.CREAM, 26, 3, 2, 4))
	_root.add_child(_stage_pill)

	_stage_pill_label = Label.new()
	_stage_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_pill_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_pill_label.text = "المرحلة 1"
	UIStyle.style_label(_stage_pill_label, _fonts.get("cairo"), 30, UIStyle.CREAM, true)
	_stage_pill.add_child(_stage_pill_label)


func _make_square_button(btn_name: String, icon: Control, icon_size: float) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(104.0, 104.0)
	UIStyle.apply_button_styles(
		btn,
		UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 24, 4, 3, 6),
		UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.CREAM, 24, 4, 0, 2)
	)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.position = Vector2((104.0 - icon_size) * 0.5, (104.0 - icon_size) * 0.5)
	icon.size = Vector2(icon_size, icon_size)
	btn.add_child(icon)
	return btn


func _build_title_plaque() -> void:
	var plaque := PanelContainer.new()
	plaque.name = "TitlePlaque"
	plaque.anchor_left = 0.5
	plaque.anchor_right = 0.5
	plaque.offset_left = -452.0
	plaque.offset_right = 452.0
	plaque.offset_top = 392.0
	plaque.offset_bottom = 392.0
	plaque.grow_horizontal = Control.GROW_DIRECTION_BOTH
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.INK, 44, 5, 8, 12))
	_root.add_child(plaque)

	var rim_margin := MarginContainer.new()
	rim_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rim_margin.add_theme_constant_override("margin_left", 14)
	rim_margin.add_theme_constant_override("margin_top", 14)
	rim_margin.add_theme_constant_override("margin_right", 14)
	rim_margin.add_theme_constant_override("margin_bottom", 14)
	plaque.add_child(rim_margin)

	var inner := PanelContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(BROWN_DARK, UIStyle.GOLD, 34, 4, 0, 0))
	rim_margin.add_child(inner)

	var inner_margin := MarginContainer.new()
	inner_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_margin.add_theme_constant_override("margin_left", 40)
	inner_margin.add_theme_constant_override("margin_top", 26)
	inner_margin.add_theme_constant_override("margin_right", 40)
	inner_margin.add_theme_constant_override("margin_bottom", 30)
	inner.add_child(inner_margin)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 10)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_margin.add_child(col)

	col.add_child(_build_mosaic_row())

	var title := Label.new()
	title.name = "TitleLabel"
	title.text = "ملك الفول"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(title, _fonts.get("lalezar"), 140, UIStyle.SIGN_YELLOW, true)
	title.add_theme_color_override("font_outline_color", UIStyle.INK)
	title.add_theme_constant_override("outline_size", 16)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 10)
	title.add_theme_constant_override("shadow_outline_size", 8)
	col.add_child(title)

	var ribbon_center := CenterContainer.new()
	ribbon_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(ribbon_center)

	var ribbon := PanelContainer.new()
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ribbon_sb := UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 24, 3, 2, 4)
	ribbon_sb.content_margin_left = 46.0
	ribbon_sb.content_margin_right = 46.0
	ribbon_sb.content_margin_top = 4.0
	ribbon_sb.content_margin_bottom = 6.0
	ribbon.add_theme_stylebox_override("panel", ribbon_sb)
	ribbon_center.add_child(ribbon)

	var subtitle := Label.new()
	subtitle.text = "فول وطعمية"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(subtitle, _fonts.get("lalezar"), 46, Color("#5A3A1E"), true)
	ribbon.add_child(subtitle)

	col.add_child(_build_mosaic_row())


func _build_mosaic_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var colors := [UIStyle.TEAL, UIStyle.GOLD, UIStyle.RED, UIStyle.CREAM, UIStyle.GOLD, UIStyle.TEAL, UIStyle.CREAM, UIStyle.RED, UIStyle.TEAL, UIStyle.GOLD]
	for col in colors:
		var tile := Panel.new()
		tile.custom_minimum_size = Vector2(24.0, 24.0)
		tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(col, UIStyle.INK, 5, 2, 0, 0))
		row.add_child(tile)
	return row


func _build_action_buttons() -> void:
	var bottom := VBoxContainer.new()
	bottom.name = "BottomBox"
	bottom.anchor_left = 0.5
	bottom.anchor_right = 0.5
	bottom.anchor_top = 1.0
	bottom.anchor_bottom = 1.0
	bottom.offset_left = -440.0
	bottom.offset_right = 440.0
	bottom.offset_top = -720.0
	bottom.offset_bottom = -168.0
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.add_theme_constant_override("separation", 28)
	_root.add_child(bottom)

	# Primary: «استمرار اللعب» (teal rim, brown wood frame, glossy green button, cream stage pill)
	_continue_frame = PanelContainer.new()
	_continue_frame.name = "ContinueFrame"
	_continue_frame.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.INK, 42, 5, 6, 10))
	bottom.add_child(_continue_frame)

	var rim_margin := MarginContainer.new()
	rim_margin.add_theme_constant_override("margin_left", 14)
	rim_margin.add_theme_constant_override("margin_top", 14)
	rim_margin.add_theme_constant_override("margin_right", 14)
	rim_margin.add_theme_constant_override("margin_bottom", 14)
	_continue_frame.add_child(rim_margin)

	var wood := PanelContainer.new()
	wood.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(BROWN_WOOD, Color("#2A1B10"), 32, 4, 0, 0))
	rim_margin.add_child(wood)

	var wood_margin := MarginContainer.new()
	wood_margin.add_theme_constant_override("margin_left", 12)
	wood_margin.add_theme_constant_override("margin_top", 12)
	wood_margin.add_theme_constant_override("margin_right", 12)
	wood_margin.add_theme_constant_override("margin_bottom", 12)
	wood.add_child(wood_margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	wood_margin.add_child(col)

	_continue_icon = PlayIconScript.new()
	_continue_icon.icon_color = UIStyle.GOLD
	var continue_row := MenuWidgets.make_icon_button(
		"استمرار اللعب", _fonts.get("lalezar"), 54, CONTINUE_GREEN, UIStyle.CREAM, 150.0, 22, _continue_icon, 58.0, 8
	)
	_continue_btn = continue_row["button"]
	_continue_label = continue_row["label"]
	_continue_btn.name = "ContinueButton"
	_continue_btn.pressed.connect(_on_continue_pressed)
	col.add_child(_continue_btn)

	var pill_center := CenterContainer.new()
	col.add_child(pill_center)

	_continue_pill = PanelContainer.new()
	_continue_pill.name = "ContinueStageBadge"
	var pill_sb := UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 22, 3, 1, 3)
	pill_sb.content_margin_left = 36.0
	pill_sb.content_margin_right = 36.0
	pill_sb.content_margin_top = 4.0
	pill_sb.content_margin_bottom = 6.0
	_continue_pill.add_theme_stylebox_override("panel", pill_sb)
	pill_center.add_child(_continue_pill)

	_continue_pill_label = Label.new()
	_continue_pill_label.name = "ContinueStageLabel"
	_continue_pill_label.text = "المرحلة 1"
	_continue_pill_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(_continue_pill_label, _fonts.get("cairo"), 30, UIStyle.INK, true)
	_continue_pill.add_child(_continue_pill_label)

	# Secondary: «لعبة جديدة» (gold rim, glossy gold button with star)
	var new_game_frame := PanelContainer.new()
	new_game_frame.name = "NewGameFrame"
	new_game_frame.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 38, 5, 5, 8))
	bottom.add_child(new_game_frame)

	var new_margin := MarginContainer.new()
	new_margin.add_theme_constant_override("margin_left", 10)
	new_margin.add_theme_constant_override("margin_top", 10)
	new_margin.add_theme_constant_override("margin_right", 10)
	new_margin.add_theme_constant_override("margin_bottom", 10)
	new_game_frame.add_child(new_margin)

	var star := StarIconScript.new()
	star.icon_color = Color("#FFF1C9")
	star.outline_color = UIStyle.INK
	var new_row := MenuWidgets.make_icon_button(
		"لعبة جديدة", _fonts.get("lalezar"), 52, NEW_GAME_GOLD, UIStyle.CREAM, 140.0, 24, star, 54.0, 8
	)
	_new_game_btn = new_row["button"]
	_new_game_btn.name = "NewGameButton"
	_new_game_btn.pressed.connect(_on_new_game_pressed)
	new_margin.add_child(_new_game_btn)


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
	_continue_btn.disabled = not has_save
	_continue_pill.visible = has_save
	_stage_pill.visible = has_save
	var stage_text := "المرحلة %s" % Game.format_number(Game.get_stage_number())
	_continue_pill_label.text = stage_text
	_stage_pill_label.text = stage_text
	if has_save:
		MenuWidgets.style_button(_continue_btn, _fonts.get("lalezar"), 54, CONTINUE_GREEN, UIStyle.CREAM, 22, 150.0, 8)
		_continue_label.add_theme_color_override("font_color", UIStyle.CREAM)
		_continue_label.add_theme_color_override("font_outline_color", UIStyle.INK)
		_continue_label.add_theme_constant_override("outline_size", 8)
		_continue_icon.modulate = Color(1.0, 1.0, 1.0, 1.0)
	else:
		MenuWidgets.style_button(_continue_btn, _fonts.get("lalezar"), 54, UIStyle.GREY_FILL, UIStyle.GREY_INK, 22, 150.0, 0)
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


func _on_sound_pressed() -> void:
	Game.toggle_sound()


func _on_sound_changed(_enabled: bool) -> void:
	_refresh_sound_ui()


func _on_cash_changed(_total: int) -> void:
	if _wallet_label == null:
		return
	_wallet_label.text = Game.format_number(Game.cash)
	_refresh_settings_info()


func _on_stage_changed(_stage_number: int, _stage_name: String, _is_transform: bool) -> void:
	_refresh_state()
	_refresh_settings_info()


func _set_hud_visible(show_hud: bool) -> void:
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null and hud.has_method("set_hud_visible"):
		hud.call("set_hud_visible", show_hud)
