extends Control

## Main Menu overlay shown at game launch and when returning from the in-game pause sheet.
## Clean placeholder UI built strictly with existing UIStyle helpers (no visual redesign).
## - Uses current game title ("ملك الفول") without any new logo.
## - Shows "كمل" (Continue) ONLY when a valid save exists.
## - "لعبة جديدة" (New Game) starts directly when no save exists, or asks confirmation
##   ("متأكد؟ هتبدأ من الأول") when a valid save exists.
## - Includes Settings ("الإعدادات": sound/music toggles) and Credits ("الحقوق").

const UIStyle := preload("res://scripts/ui/ui_style.gd")

signal continue_requested()
signal new_game_requested()
signal credits_requested()

var _fonts: Dictionary = {}
var _save_info: Dictionary = {}

var _continue_btn: Button
var _new_game_btn: Button
var _new_game_lbl: Label
var _save_summary_lbl: Label
var _settings_btn: Button
var _credits_btn: Button

# Reset confirm dialog nodes
var _confirm_overlay: Control
var _confirm_dim: ColorRect
var _confirm_prompt_lbl: Label
var _confirm_save_lbl: Label
var _confirm_ok_btn: Button
var _confirm_cancel_btn: Button

# Settings dialog nodes (accessible from Main Menu)
var _settings_overlay: Control
var _settings_sound_btn: Button
var _settings_sound_state_lbl: Label
var _settings_music_btn: Button
var _settings_music_state_lbl: Label
var _settings_credits_btn: Button

var _sb_primary: StyleBoxFlat
var _sb_primary_pressed: StyleBoxFlat
var _sb_secondary: StyleBoxFlat
var _sb_secondary_pressed: StyleBoxFlat
var _sb_toggle_on: StyleBoxFlat
var _sb_toggle_on_pressed: StyleBoxFlat
var _sb_toggle_off: StyleBoxFlat
var _sb_toggle_off_pressed: StyleBoxFlat


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("ui_modal")
	_fonts = UIStyle.get_fonts()
	_init_styleboxes()
	_build_ui()
	_build_confirm_dialog()
	_build_settings_dialog()
	if Game.has_signal("settings_changed"):
		Game.settings_changed.connect(_on_settings_changed)
	refresh_save_state()
	_refresh_settings_view()


func open_menu() -> void:
	_hide_subdialogs()
	refresh_save_state()
	_refresh_settings_view()
	visible = true


func close_menu() -> void:
	_hide_subdialogs()
	visible = false


func refresh_save_state() -> void:
	_save_info = Game.inspect_save_file() if Game.has_method("inspect_save_file") else {"valid": false}
	var has_save: bool = bool(_save_info.get("valid", false))

	if _continue_btn != null:
		_continue_btn.visible = has_save

	if _new_game_btn != null and _new_game_lbl != null:
		if has_save:
			UIStyle.apply_button_styles(_new_game_btn, _sb_secondary, _sb_secondary_pressed)
			_new_game_lbl.add_theme_color_override("font_color", UIStyle.SIGN_YELLOW)
		else:
			UIStyle.apply_button_styles(_new_game_btn, _sb_primary, _sb_primary_pressed)
			_new_game_lbl.add_theme_color_override("font_color", UIStyle.INK)

	if _save_summary_lbl != null:
		if has_save:
			var stg: int = int(_save_info.get("stage", 1))
			var stg_name: String = str(_save_info.get("stage_name", "عربية الفول"))
			var cash_txt: String = str(_save_info.get("cash_text", "0"))
			_save_summary_lbl.text = "آخر حفظ: المرحلة %s · %s · %s" % [Game.format_number(stg), stg_name, cash_txt]
		else:
			_save_summary_lbl.text = "ابدأ من عربية الفول وابقى ملك الفول"


func is_confirm_dialog_visible() -> bool:
	return _confirm_overlay != null and _confirm_overlay.visible


func is_settings_dialog_visible() -> bool:
	return _settings_overlay != null and _settings_overlay.visible


func get_continue_button() -> Button:
	return _continue_btn


func get_new_game_button() -> Button:
	return _new_game_btn


func get_confirm_ok_button() -> Button:
	return _confirm_ok_btn


func get_confirm_cancel_button() -> Button:
	return _confirm_cancel_btn


func get_confirm_dim() -> ColorRect:
	return _confirm_dim


func get_confirm_prompt_label() -> Label:
	return _confirm_prompt_lbl


func get_settings_button() -> Button:
	return _settings_btn


func get_credits_button() -> Button:
	return _credits_btn


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if is_confirm_dialog_visible():
			get_viewport().set_input_as_handled()
			_close_confirm_dialog()
		elif is_settings_dialog_visible():
			get_viewport().set_input_as_handled()
			_close_settings_dialog()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		if is_confirm_dialog_visible():
			_close_confirm_dialog()
		elif is_settings_dialog_visible():
			_close_settings_dialog()


func _init_styleboxes() -> void:
	_sb_primary = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 26, 4, 3, 6)
	_sb_primary_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 26, 4, 0, 2)
	_sb_secondary = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 26, 4, 3, 6)
	_sb_secondary_pressed = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.INK, 26, 4, 0, 2)
	_sb_toggle_on = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.INK, 18, 3, 0, 3)
	_sb_toggle_on_pressed = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 18, 3, 0, 1)
	_sb_toggle_off = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 18, 3, 0, 2)
	_sb_toggle_off_pressed = UIStyle.make_plaque_style(UIStyle.GREY_COIN, UIStyle.GREY_INK, 18, 3, 0, 1)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	layout_direction = Control.LAYOUT_DIRECTION_LTR

	# Subtle dark scrim over the live 3D street backdrop for contrast
	var scrim := ColorRect.new()
	scrim.name = "MenuBackdropScrim"
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(UIStyle.INK.r, UIStyle.INK.g, UIStyle.INK.b, 0.42)
	scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(scrim)

	# Top bar: Settings (top-left) and Credits (top-right)
	_settings_btn = Button.new()
	_settings_btn.name = "MainMenuSettingsBtn"
	_settings_btn.anchor_left = 0.0
	_settings_btn.anchor_right = 0.0
	_settings_btn.offset_left = 44.0
	_settings_btn.offset_top = 64.0
	_settings_btn.offset_right = 236.0
	_settings_btn.offset_bottom = 148.0
	_settings_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_settings_btn,
		UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 20, 3, 2, 4),
		UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 0, 2)
	)
	_settings_btn.pressed.connect(_open_settings_dialog)
	add_child(_settings_btn)

	var set_lbl := Label.new()
	set_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	set_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	set_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_lbl.text = "الإعدادات"
	UIStyle.style_label(set_lbl, _fonts.get("cairo"), 26, UIStyle.INK, true)
	_settings_btn.add_child(set_lbl)

	_credits_btn = Button.new()
	_credits_btn.name = "MainMenuCreditsBtn"
	_credits_btn.anchor_left = 1.0
	_credits_btn.anchor_right = 1.0
	_credits_btn.offset_left = -224.0
	_credits_btn.offset_top = 64.0
	_credits_btn.offset_right = -44.0
	_credits_btn.offset_bottom = 148.0
	_credits_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_credits_btn,
		UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 20, 3, 2, 4),
		UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 0, 2)
	)
	_credits_btn.pressed.connect(_on_credits_pressed)
	add_child(_credits_btn)

	var cr_lbl := Label.new()
	cr_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cr_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cr_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cr_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cr_lbl.text = "الحقوق"
	UIStyle.style_label(cr_lbl, _fonts.get("cairo"), 26, UIStyle.INK, true)
	_credits_btn.add_child(cr_lbl)

	# Current game title sign plaque (existing style, no new logo)
	var title_box := CenterContainer.new()
	title_box.anchor_left = 0.0
	title_box.anchor_right = 1.0
	title_box.offset_top = 240.0
	title_box.offset_bottom = 520.0
	title_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(title_box)

	var title_plaque := PanelContainer.new()
	title_plaque.name = "GameTitlePlaque"
	title_plaque.custom_minimum_size = Vector2(740.0, 220.0)
	title_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_plaque.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 30, 6, 4, 8)
	)
	title_box.add_child(title_plaque)

	var t_margin := MarginContainer.new()
	t_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_margin.add_theme_constant_override("margin_left", 36)
	t_margin.add_theme_constant_override("margin_top", 24)
	t_margin.add_theme_constant_override("margin_right", 36)
	t_margin.add_theme_constant_override("margin_bottom", 24)
	title_plaque.add_child(t_margin)

	var t_vbox := VBoxContainer.new()
	t_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	t_vbox.add_theme_constant_override("separation", 6)
	t_margin.add_child(t_vbox)

	var sub_sign := Label.new()
	sub_sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_sign.text = "فول وطعمية"
	sub_sign.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(sub_sign, _fonts.get("cairo"), 30, UIStyle.CREAM, true)
	t_vbox.add_child(sub_sign)

	var main_title := Label.new()
	main_title.name = "GameTitleLabel"
	main_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
	main_title.text = "ملك الفول"
	main_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(main_title, _fonts.get("lalezar"), 96, UIStyle.SIGN_YELLOW, true)
	t_vbox.add_child(main_title)

	# Bottom action buttons stack
	var actions_center := CenterContainer.new()
	actions_center.anchor_left = 0.0
	actions_center.anchor_right = 1.0
	actions_center.anchor_top = 1.0
	actions_center.anchor_bottom = 1.0
	actions_center.offset_top = -660.0
	actions_center.offset_bottom = -200.0
	actions_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(actions_center)

	var btn_vbox := VBoxContainer.new()
	btn_vbox.name = "MenuButtons"
	btn_vbox.custom_minimum_size = Vector2(700.0, 0.0)
	btn_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_vbox.add_theme_constant_override("separation", 24)
	actions_center.add_child(btn_vbox)

	# Continue button ("كمل") — shown ONLY when a valid save exists
	_continue_btn = Button.new()
	_continue_btn.name = "ContinueBtn"
	_continue_btn.custom_minimum_size = Vector2(700.0, 128.0)
	_continue_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(_continue_btn, _sb_primary, _sb_primary_pressed)
	_continue_btn.pressed.connect(_on_continue_pressed)
	btn_vbox.add_child(_continue_btn)

	var cont_lbl := Label.new()
	cont_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cont_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cont_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cont_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cont_lbl.text = "كمل"
	UIStyle.style_label(cont_lbl, _fonts.get("lalezar"), 52, UIStyle.INK, true)
	_continue_btn.add_child(cont_lbl)

	# New Game button ("لعبة جديدة") — primary gold if no save, secondary teal if save exists
	_new_game_btn = Button.new()
	_new_game_btn.name = "NewGameBtn"
	_new_game_btn.custom_minimum_size = Vector2(700.0, 120.0)
	_new_game_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(_new_game_btn, _sb_primary, _sb_primary_pressed)
	_new_game_btn.pressed.connect(_on_new_game_pressed)
	btn_vbox.add_child(_new_game_btn)

	_new_game_lbl = Label.new()
	_new_game_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_new_game_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_new_game_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_new_game_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_game_lbl.text = "لعبة جديدة"
	UIStyle.style_label(_new_game_lbl, _fonts.get("lalezar"), 46, UIStyle.INK, true)
	_new_game_btn.add_child(_new_game_lbl)

	# Save info / tagline pill below buttons
	var summary_pill := PanelContainer.new()
	summary_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	summary_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	summary_pill.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(Color(UIStyle.INK.r, UIStyle.INK.g, UIStyle.INK.b, 0.78), UIStyle.CREAM, 18, 2, 0, 0)
	)
	btn_vbox.add_child(summary_pill)

	var sm_margin := MarginContainer.new()
	sm_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sm_margin.add_theme_constant_override("margin_left", 24)
	sm_margin.add_theme_constant_override("margin_top", 10)
	sm_margin.add_theme_constant_override("margin_right", 24)
	sm_margin.add_theme_constant_override("margin_bottom", 10)
	summary_pill.add_child(sm_margin)

	_save_summary_lbl = Label.new()
	_save_summary_lbl.name = "SaveSummaryLabel"
	_save_summary_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_save_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_summary_lbl.text = ""
	UIStyle.style_label(_save_summary_lbl, _fonts.get("cairo"), 26, UIStyle.CREAM, true)
	sm_margin.add_child(_save_summary_lbl)


func _build_confirm_dialog() -> void:
	_confirm_overlay = Control.new()
	_confirm_overlay.name = "NewGameConfirmDialog"
	_confirm_overlay.visible = false
	_confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_confirm_overlay)

	_confirm_dim = ColorRect.new()
	_confirm_dim.name = "ConfirmDim"
	_confirm_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_dim.color = Color(UIStyle.INK.r, UIStyle.INK.g, UIStyle.INK.b, 0.68)
	_confirm_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_confirm_dim.gui_input.connect(_on_confirm_dim_gui_input)
	_confirm_overlay.add_child(_confirm_dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_confirm_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "ConfirmPanel"
	panel.custom_minimum_size = Vector2(860.0, 0.0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 28, 4, 4, 8))
	center.add_child(panel)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)
	panel.add_child(outer)

	var header := PanelContainer.new()
	var header_sb := UIStyle.make_plaque_style(UIStyle.RED, UIStyle.INK, 24, 0, 0, 0)
	header_sb.corner_radius_bottom_left = 0
	header_sb.corner_radius_bottom_right = 0
	header.add_theme_stylebox_override("panel", header_sb)
	outer.add_child(header)

	var h_margin := MarginContainer.new()
	h_margin.add_theme_constant_override("margin_left", 24)
	h_margin.add_theme_constant_override("margin_top", 18)
	h_margin.add_theme_constant_override("margin_right", 24)
	h_margin.add_theme_constant_override("margin_bottom", 18)
	header.add_child(h_margin)

	var h_title := Label.new()
	h_title.text = "لعبة جديدة؟"
	h_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(h_title, _fonts.get("lalezar"), 44, UIStyle.CREAM, true)
	h_margin.add_child(h_title)

	var b_margin := MarginContainer.new()
	b_margin.add_theme_constant_override("margin_left", 28)
	b_margin.add_theme_constant_override("margin_top", 26)
	b_margin.add_theme_constant_override("margin_right", 28)
	b_margin.add_theme_constant_override("margin_bottom", 28)
	outer.add_child(b_margin)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 20)
	b_margin.add_child(body)

	# Owner-mandated confirmation text
	_confirm_prompt_lbl = Label.new()
	_confirm_prompt_lbl.name = "ConfirmPromptLabel"
	_confirm_prompt_lbl.text = "متأكد؟ هتبدأ من الأول"
	_confirm_prompt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_prompt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIStyle.style_label(_confirm_prompt_lbl, _fonts.get("lalezar"), 48, UIStyle.RED, true)
	body.add_child(_confirm_prompt_lbl)

	var warn_lbl := Label.new()
	warn_lbl.text = "لو بدأت لعبة جديدة، المراحل والترقيات والفلوس واللبس اللي فتحته هيتمسحوا."
	warn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIStyle.style_label(warn_lbl, _fonts.get("cairo"), 26, UIStyle.INK, true)
	body.add_child(warn_lbl)

	# Current save info card
	var cur_card := PanelContainer.new()
	cur_card.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 18, 3, 0, 2))
	body.add_child(cur_card)

	var c_margin := MarginContainer.new()
	c_margin.add_theme_constant_override("margin_left", 20)
	c_margin.add_theme_constant_override("margin_top", 14)
	c_margin.add_theme_constant_override("margin_right", 20)
	c_margin.add_theme_constant_override("margin_bottom", 14)
	cur_card.add_child(c_margin)

	var c_vbox := VBoxContainer.new()
	c_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	c_vbox.add_theme_constant_override("separation", 4)
	c_margin.add_child(c_vbox)

	var cur_hdr := Label.new()
	cur_hdr.text = "الحفظ الحالي"
	cur_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(cur_hdr, _fonts.get("cairo"), 22, UIStyle.GREY_INK, true)
	c_vbox.add_child(cur_hdr)

	_confirm_save_lbl = Label.new()
	_confirm_save_lbl.text = ""
	_confirm_save_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(_confirm_save_lbl, _fonts.get("cairo"), 28, UIStyle.DARK_GREEN, true)
	c_vbox.add_child(_confirm_save_lbl)

	# Confirm (destructive red)
	_confirm_ok_btn = Button.new()
	_confirm_ok_btn.name = "ConfirmNewGameBtn"
	_confirm_ok_btn.custom_minimum_size = Vector2(0.0, 100.0)
	_confirm_ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_ok_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_confirm_ok_btn,
		UIStyle.make_plaque_style(UIStyle.RED, UIStyle.INK, 20, 4, 2, 5),
		UIStyle.make_plaque_style(Color("#963123"), UIStyle.INK, 20, 4, 0, 2)
	)
	_confirm_ok_btn.pressed.connect(_on_confirm_ok_pressed)
	body.add_child(_confirm_ok_btn)

	var ok_lbl := Label.new()
	ok_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ok_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ok_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ok_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ok_lbl.text = "امسح وابدأ من جديد"
	UIStyle.style_label(ok_lbl, _fonts.get("cairo"), 32, UIStyle.CREAM, true)
	_confirm_ok_btn.add_child(ok_lbl)

	# Cancel (safe cream)
	_confirm_cancel_btn = Button.new()
	_confirm_cancel_btn.name = "CancelNewGameBtn"
	_confirm_cancel_btn.custom_minimum_size = Vector2(0.0, 96.0)
	_confirm_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_confirm_cancel_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_confirm_cancel_btn,
		UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 0, 3),
		UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.INK, 20, 3, 0, 1)
	)
	_confirm_cancel_btn.pressed.connect(_close_confirm_dialog)
	body.add_child(_confirm_cancel_btn)

	var cancel_lbl := Label.new()
	cancel_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cancel_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cancel_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cancel_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cancel_lbl.text = "إلغاء"
	UIStyle.style_label(cancel_lbl, _fonts.get("cairo"), 32, UIStyle.INK, true)
	_confirm_cancel_btn.add_child(cancel_lbl)


func _build_settings_dialog() -> void:
	_settings_overlay = Control.new()
	_settings_overlay.name = "MainMenuSettingsDialog"
	_settings_overlay.visible = false
	add_child(_settings_overlay)

	var shell := UIStyle.build_modal_shell(_settings_overlay, "الإعدادات", _fonts, _close_settings_dialog)
	var panel: PanelContainer = shell["panel"]
	panel.custom_minimum_size = Vector2(840.0, 560.0)

	var dim: ColorRect = shell["dim"]
	dim.gui_input.connect(_on_settings_dim_gui_input)

	var content_box: VBoxContainer = shell["content_box"]
	content_box.alignment = BoxContainer.ALIGNMENT_CENTER
	content_box.add_theme_constant_override("separation", 20)

	var toggles_hbox := HBoxContainer.new()
	toggles_hbox.add_theme_constant_override("separation", 16)
	content_box.add_child(toggles_hbox)

	var music_pair := _make_toggle_button("MenuMusicToggleBtn", "الموسيقى", _on_music_toggled)
	_settings_music_btn = music_pair["btn"]
	_settings_music_state_lbl = music_pair["state_lbl"]
	toggles_hbox.add_child(_settings_music_btn)

	var sound_pair := _make_toggle_button("MenuSoundToggleBtn", "الصوت", _on_sound_toggled)
	_settings_sound_btn = sound_pair["btn"]
	_settings_sound_state_lbl = sound_pair["state_lbl"]
	toggles_hbox.add_child(_settings_sound_btn)

	_settings_credits_btn = Button.new()
	_settings_credits_btn.name = "SettingsCreditsBtn"
	_settings_credits_btn.custom_minimum_size = Vector2(0.0, 92.0)
	_settings_credits_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_settings_credits_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_settings_credits_btn,
		UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 20, 3, 2, 4),
		UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.INK, 20, 3, 0, 2)
	)
	_settings_credits_btn.pressed.connect(_on_settings_credits_pressed)
	content_box.add_child(_settings_credits_btn)

	var sc_lbl := Label.new()
	sc_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sc_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sc_lbl.text = "الحقوق"
	UIStyle.style_label(sc_lbl, _fonts.get("cairo"), 30, UIStyle.SIGN_YELLOW, true)
	_settings_credits_btn.add_child(sc_lbl)


func _make_toggle_button(btn_name: String, label_ar: String, callback: Callable) -> Dictionary:
	var btn := Button.new()
	btn.name = btn_name
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, 92.0)
	btn.focus_mode = Control.FOCUS_NONE
	btn.pressed.connect(callback)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 8)
	btn.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 12)
	margin.add_child(hbox)

	var state_lbl := Label.new()
	state_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	state_lbl.text = "ON"
	UIStyle.style_label(state_lbl, _fonts.get("inter"), 24, UIStyle.SIGN_YELLOW, false)
	hbox.add_child(state_lbl)

	var title_lbl := Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.text = label_ar
	UIStyle.style_label(title_lbl, _fonts.get("cairo"), 28, UIStyle.CREAM, true)
	hbox.add_child(title_lbl)

	return {"btn": btn, "state_lbl": state_lbl}


func _refresh_settings_view() -> void:
	var snd: bool = Game.is_sound_enabled() if Game.has_method("is_sound_enabled") else true
	var mus: bool = Game.is_music_enabled() if Game.has_method("is_music_enabled") else true
	_apply_toggle_visual(_settings_sound_btn, _settings_sound_state_lbl, snd)
	_apply_toggle_visual(_settings_music_btn, _settings_music_state_lbl, mus)


func _apply_toggle_visual(btn: Button, state_lbl: Label, enabled: bool) -> void:
	if btn == null or state_lbl == null:
		return
	if enabled:
		UIStyle.apply_button_styles(btn, _sb_toggle_on, _sb_toggle_on_pressed)
		state_lbl.text = "ON"
		state_lbl.add_theme_color_override("font_color", UIStyle.SIGN_YELLOW)
	else:
		UIStyle.apply_button_styles(btn, _sb_toggle_off, _sb_toggle_off_pressed)
		state_lbl.text = "OFF"
		state_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)


func _hide_subdialogs() -> void:
	if _confirm_overlay != null:
		_confirm_overlay.visible = false
	if _settings_overlay != null:
		_settings_overlay.visible = false


func _open_confirm_dialog() -> void:
	var stg: int = int(_save_info.get("stage", 1))
	var stg_name: String = str(_save_info.get("stage_name", "عربية الفول"))
	var cash_txt: String = str(_save_info.get("cash_text", "0"))
	if _confirm_save_lbl != null:
		_confirm_save_lbl.text = "المرحلة %s · %s · %s" % [Game.format_number(stg), stg_name, cash_txt]
	if _confirm_overlay != null:
		_confirm_overlay.visible = true


func _close_confirm_dialog() -> void:
	if _confirm_overlay != null:
		_confirm_overlay.visible = false


func _open_settings_dialog() -> void:
	_refresh_settings_view()
	if _settings_overlay != null:
		_settings_overlay.visible = true


func _close_settings_dialog() -> void:
	if _settings_overlay != null:
		_settings_overlay.visible = false


func _on_continue_pressed() -> void:
	continue_requested.emit()


func _on_new_game_pressed() -> void:
	refresh_save_state()
	if bool(_save_info.get("valid", false)):
		_open_confirm_dialog()
	else:
		new_game_requested.emit()


func _on_confirm_ok_pressed() -> void:
	_close_confirm_dialog()
	new_game_requested.emit()


func _on_credits_pressed() -> void:
	credits_requested.emit()


func _on_settings_credits_pressed() -> void:
	_close_settings_dialog()
	credits_requested.emit()


func _on_sound_toggled() -> void:
	var cur: bool = Game.is_sound_enabled() if Game.has_method("is_sound_enabled") else true
	Game.set_sound_enabled(not cur)


func _on_music_toggled() -> void:
	var cur: bool = Game.is_music_enabled() if Game.has_method("is_music_enabled") else true
	Game.set_music_enabled(not cur)


func _on_settings_changed(_snd: bool, _mus: bool) -> void:
	_refresh_settings_view()


func _on_confirm_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			accept_event()
			_close_confirm_dialog()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			accept_event()
			_close_confirm_dialog()


func _on_settings_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			accept_event()
			_close_settings_dialog()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			accept_event()
			_close_settings_dialog()
