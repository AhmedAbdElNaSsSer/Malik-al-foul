extends Control

## In-game Pause Sheet ("إيقاف مؤقت") opened by the HUD ☰ menu button.
## Freezes gameplay while open; contains Resume ("كمّل اللعب"), Settings toggles
## ("الصوت" / "الموسيقى"), Credits ("الحقوق"), and Return to Main Menu ("القائمة الرئيسية")
## which autosaves before returning.

const UIStyle := preload("res://scripts/ui/ui_style.gd")

signal resume_requested()
signal main_menu_requested()
signal credits_requested()

var _fonts: Dictionary = {}
var _panel: PanelContainer
var _resume_btn: Button
var _sound_btn: Button
var _sound_state_lbl: Label
var _music_btn: Button
var _music_state_lbl: Label
var _credits_btn: Button
var _main_menu_btn: Button
var _save_error_box: PanelContainer
var _retry_save_btn: Button
var _leave_unsaved_btn: Button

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
	if Game.has_signal("settings_changed"):
		Game.settings_changed.connect(_on_settings_changed)
	_refresh_settings_view()


func open_sheet() -> void:
	if _save_error_box != null:
		_save_error_box.visible = false
	_refresh_settings_view()
	visible = true


func close_sheet() -> void:
	if not visible:
		return
	visible = false


func get_resume_button() -> Button:
	return _resume_btn


func get_sound_button() -> Button:
	return _sound_btn


func get_music_button() -> Button:
	return _music_btn


func get_credits_button() -> Button:
	return _credits_btn


func get_main_menu_button() -> Button:
	return _main_menu_btn


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_resume_pressed()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and visible:
		_on_resume_pressed()


func _init_styleboxes() -> void:
	_sb_toggle_on = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.INK, 18, 3, 0, 3)
	_sb_toggle_on_pressed = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 18, 3, 0, 1)
	_sb_toggle_off = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 18, 3, 0, 2)
	_sb_toggle_off_pressed = UIStyle.make_plaque_style(UIStyle.GREY_COIN, UIStyle.GREY_INK, 18, 3, 0, 1)


func _build_ui() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	layout_direction = Control.LAYOUT_DIRECTION_LTR

	var dim := ColorRect.new()
	dim.name = "PauseDim"
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(UIStyle.INK.r, UIStyle.INK.g, UIStyle.INK.b, 0.58)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	dim.gui_input.connect(_on_dim_gui_input)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "PausePanel"
	_panel.custom_minimum_size = Vector2(880.0, 0.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 28, 4, 4, 8))
	center.add_child(_panel)

	var outer_vbox := VBoxContainer.new()
	outer_vbox.add_theme_constant_override("separation", 0)
	_panel.add_child(outer_vbox)

	# Dark-green header plaque
	var header := PanelContainer.new()
	var header_sb := UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 24, 0, 0, 0)
	header_sb.corner_radius_bottom_left = 0
	header_sb.corner_radius_bottom_right = 0
	header.add_theme_stylebox_override("panel", header_sb)
	outer_vbox.add_child(header)

	var h_margin := MarginContainer.new()
	h_margin.add_theme_constant_override("margin_left", 24)
	h_margin.add_theme_constant_override("margin_top", 20)
	h_margin.add_theme_constant_override("margin_right", 24)
	h_margin.add_theme_constant_override("margin_bottom", 20)
	header.add_child(h_margin)

	var h_vbox := VBoxContainer.new()
	h_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	h_vbox.add_theme_constant_override("separation", 4)
	h_margin.add_child(h_vbox)

	var title_lbl := Label.new()
	title_lbl.text = "إيقاف مؤقت"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(title_lbl, _fonts.get("lalezar"), 48, UIStyle.SIGN_YELLOW, true)
	h_vbox.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "اللعبة واقفة مؤقتاً والحفظ بيتم تلقائياً"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(sub_lbl, _fonts.get("cairo"), 22, UIStyle.CREAM, true)
	h_vbox.add_child(sub_lbl)

	# Body
	var body_margin := MarginContainer.new()
	body_margin.add_theme_constant_override("margin_left", 28)
	body_margin.add_theme_constant_override("margin_top", 26)
	body_margin.add_theme_constant_override("margin_right", 28)
	body_margin.add_theme_constant_override("margin_bottom", 28)
	outer_vbox.add_child(body_margin)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 18)
	body_margin.add_child(body)

	# 1. Primary Resume button ("كمّل اللعب")
	_resume_btn = Button.new()
	_resume_btn.name = "ResumeBtn"
	_resume_btn.custom_minimum_size = Vector2(0.0, 104.0)
	_resume_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resume_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_resume_btn,
		UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 22, 4, 2, 5),
		UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 22, 4, 0, 2)
	)
	_resume_btn.pressed.connect(_on_resume_pressed)
	body.add_child(_resume_btn)

	var resume_lbl := Label.new()
	resume_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resume_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	resume_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	resume_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resume_lbl.text = "كمّل اللعب"
	UIStyle.style_label(resume_lbl, _fonts.get("cairo"), 36, UIStyle.INK, true)
	_resume_btn.add_child(resume_lbl)

	# 2. Settings toggles card (Sound & Music)
	var settings_card := PanelContainer.new()
	settings_card.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 0, 2))
	body.add_child(settings_card)

	var s_margin := MarginContainer.new()
	s_margin.add_theme_constant_override("margin_left", 18)
	s_margin.add_theme_constant_override("margin_top", 16)
	s_margin.add_theme_constant_override("margin_right", 18)
	s_margin.add_theme_constant_override("margin_bottom", 16)
	settings_card.add_child(s_margin)

	var s_vbox := VBoxContainer.new()
	s_vbox.add_theme_constant_override("separation", 12)
	s_margin.add_child(s_vbox)

	var settings_hdr := Label.new()
	settings_hdr.text = "الإعدادات"
	settings_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIStyle.style_label(settings_hdr, _fonts.get("cairo"), 26, UIStyle.DARK_GREEN, true)
	s_vbox.add_child(settings_hdr)

	var toggles_hbox := HBoxContainer.new()
	toggles_hbox.add_theme_constant_override("separation", 14)
	s_vbox.add_child(toggles_hbox)

	var music_pair := _make_toggle_button("MusicToggleBtn", "الموسيقى", _on_music_toggled)
	_music_btn = music_pair["btn"]
	_music_state_lbl = music_pair["state_lbl"]
	toggles_hbox.add_child(_music_btn)

	var sound_pair := _make_toggle_button("SoundToggleBtn", "الصوت", _on_sound_toggled)
	_sound_btn = sound_pair["btn"]
	_sound_state_lbl = sound_pair["state_lbl"]
	toggles_hbox.add_child(_sound_btn)

	# 3. Credits button ("الحقوق")
	_credits_btn = Button.new()
	_credits_btn.name = "PauseCreditsBtn"
	_credits_btn.custom_minimum_size = Vector2(0.0, 88.0)
	_credits_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_credits_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_credits_btn,
		UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 2, 4),
		UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.INK, 20, 3, 0, 2)
	)
	_credits_btn.pressed.connect(_on_credits_pressed)
	body.add_child(_credits_btn)

	var cred_lbl := Label.new()
	cred_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cred_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cred_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cred_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cred_lbl.text = "الحقوق"
	UIStyle.style_label(cred_lbl, _fonts.get("cairo"), 30, UIStyle.INK, true)
	_credits_btn.add_child(cred_lbl)

	# 4. Return to Main Menu button ("القائمة الرئيسية")
	_main_menu_btn = Button.new()
	_main_menu_btn.name = "ReturnMainMenuBtn"
	_main_menu_btn.custom_minimum_size = Vector2(0.0, 96.0)
	_main_menu_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_main_menu_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_main_menu_btn,
		UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 20, 4, 2, 5),
		UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.INK, 20, 4, 0, 2)
	)
	_main_menu_btn.pressed.connect(_on_main_menu_pressed)
	body.add_child(_main_menu_btn)

	var mm_lbl := Label.new()
	mm_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mm_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mm_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mm_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mm_lbl.text = "القائمة الرئيسية"
	UIStyle.style_label(mm_lbl, _fonts.get("cairo"), 32, UIStyle.SIGN_YELLOW, true)
	_main_menu_btn.add_child(mm_lbl)

	var note_lbl := Label.new()
	note_lbl.text = "تقدمك بيتحفظ قبل الرجوع للقائمة الرئيسية"
	note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(note_lbl, _fonts.get("cairo"), 22, UIStyle.GREY_INK, true)
	body.add_child(note_lbl)

	# Save failure inline fallback banner (hidden unless save_game() fails)
	_save_error_box = PanelContainer.new()
	_save_error_box.name = "SaveErrorBox"
	_save_error_box.visible = false
	_save_error_box.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(Color("#FDE8E4"), UIStyle.RED, 16, 3, 0, 2))
	body.add_child(_save_error_box)

	var err_margin := MarginContainer.new()
	err_margin.add_theme_constant_override("margin_left", 16)
	err_margin.add_theme_constant_override("margin_top", 12)
	err_margin.add_theme_constant_override("margin_right", 16)
	err_margin.add_theme_constant_override("margin_bottom", 12)
	_save_error_box.add_child(err_margin)

	var err_vbox := VBoxContainer.new()
	err_vbox.add_theme_constant_override("separation", 10)
	err_margin.add_child(err_vbox)

	var err_lbl := Label.new()
	err_lbl.text = "مقدرناش نحفظ، حاول تاني"
	err_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UIStyle.style_label(err_lbl, _fonts.get("cairo"), 24, UIStyle.RED, true)
	err_vbox.add_child(err_lbl)

	var err_btns := HBoxContainer.new()
	err_btns.add_theme_constant_override("separation", 12)
	err_vbox.add_child(err_btns)

	_leave_unsaved_btn = Button.new()
	_leave_unsaved_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_leave_unsaved_btn.custom_minimum_size = Vector2(0.0, 68.0)
	_leave_unsaved_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_leave_unsaved_btn,
		UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 14, 2, 0, 2),
		UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.INK, 14, 2, 0, 1)
	)
	_leave_unsaved_btn.pressed.connect(_on_leave_unsaved_pressed)
	err_btns.add_child(_leave_unsaved_btn)

	var lu_lbl := Label.new()
	lu_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lu_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lu_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lu_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lu_lbl.text = "ارجع للقائمة من غير حفظ"
	UIStyle.style_label(lu_lbl, _fonts.get("cairo"), 20, UIStyle.INK, true)
	_leave_unsaved_btn.add_child(lu_lbl)

	_retry_save_btn = Button.new()
	_retry_save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_retry_save_btn.custom_minimum_size = Vector2(0.0, 68.0)
	_retry_save_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_retry_save_btn,
		UIStyle.make_plaque_style(UIStyle.RED, UIStyle.CREAM, 14, 2, 0, 2),
		UIStyle.make_plaque_style(Color("#963123"), UIStyle.CREAM, 14, 2, 0, 1)
	)
	_retry_save_btn.pressed.connect(_on_main_menu_pressed)
	err_btns.add_child(_retry_save_btn)

	var rt_lbl := Label.new()
	rt_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rt_lbl.text = "حاول تاني"
	UIStyle.style_label(rt_lbl, _fonts.get("cairo"), 22, UIStyle.CREAM, true)
	_retry_save_btn.add_child(rt_lbl)


func _make_toggle_button(btn_name: String, label_ar: String, callback: Callable) -> Dictionary:
	var btn := Button.new()
	btn.name = btn_name
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0.0, 86.0)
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

	return {"btn": btn, "state_lbl": state_lbl, "title_lbl": title_lbl}


func _refresh_settings_view() -> void:
	var snd: bool = Game.is_sound_enabled() if Game.has_method("is_sound_enabled") else true
	var mus: bool = Game.is_music_enabled() if Game.has_method("is_music_enabled") else true
	_apply_toggle_visual(_sound_btn, _sound_state_lbl, snd)
	_apply_toggle_visual(_music_btn, _music_state_lbl, mus)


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


func _on_settings_changed(_snd: bool, _mus: bool) -> void:
	_refresh_settings_view()


func _on_sound_toggled() -> void:
	var cur: bool = Game.is_sound_enabled() if Game.has_method("is_sound_enabled") else true
	Game.set_sound_enabled(not cur)


func _on_music_toggled() -> void:
	var cur: bool = Game.is_music_enabled() if Game.has_method("is_music_enabled") else true
	Game.set_music_enabled(not cur)


func _on_resume_pressed() -> void:
	close_sheet()
	resume_requested.emit()


func _on_credits_pressed() -> void:
	credits_requested.emit()


func _on_main_menu_pressed() -> void:
	var saved: bool = bool(Game.save_game())
	if not saved:
		if _save_error_box != null:
			_save_error_box.visible = true
		return
	close_sheet()
	main_menu_requested.emit()


func _on_leave_unsaved_pressed() -> void:
	close_sheet()
	main_menu_requested.emit()


func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			accept_event()
			_on_resume_pressed()
	elif event is InputEventScreenTouch:
		var st := event as InputEventScreenTouch
		if st.pressed:
			accept_event()
			_on_resume_pressed()
