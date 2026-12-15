extends Control

## Compact centered tin-plaque modal for Offline Earnings.
## Automatically opens when Game.offline_earnings_ready(amount, elapsed_sec) emits with amount > 0.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const BigNumberScript := preload("res://scripts/core/big_number.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")

signal closed()

var _fonts: Dictionary = {}
var _panel: PanelContainer
var _body_box: VBoxContainer
var _duration_lbl: Label
var _amount_lbl: Label
var _coin_icon: CoinIcon
var _claim_btn: Button
var _double_btn: Button

var _current_amount_bn: BigNumberScript = BigNumberScript.zero()
var _current_elapsed_sec: int = 0

var _sb_card: StyleBoxFlat
var _sb_pill_dark: StyleBoxFlat
var _sb_btn_teal: StyleBoxFlat
var _sb_btn_teal_pressed: StyleBoxFlat
var _sb_btn_gold: StyleBoxFlat
var _sb_btn_gold_pressed: StyleBoxFlat
var _sb_btn_grey: StyleBoxFlat


func _ready() -> void:
	visible = false
	add_to_group("ui_modal")
	_fonts = UIStyle.get_fonts()
	_init_styleboxes()
	_build_ui()
	_connect_game_signals()
	visibility_changed.connect(_on_visibility_changed)
	call_deferred("_check_pending_offline")


func open_drawer() -> void:
	_sync_from_game_if_needed()
	_refresh_view()
	if not visible:
		visible = true


func open() -> void:
	open_drawer()


func close_drawer() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func close() -> void:
	close_drawer()


func _on_visibility_changed() -> void:
	if visible:
		_sync_from_game_if_needed()
		_refresh_view()


func _init_styleboxes() -> void:
	_sb_card = UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 22, 3, 2, 4)
	_sb_pill_dark = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 16, 2, 0, 2)
	_sb_btn_teal = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.CREAM, 18, 3, 0, 4)
	_sb_btn_teal_pressed = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 18, 3, 0, 1)
	_sb_btn_gold = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 18, 3, 0, 4)
	_sb_btn_gold_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 18, 3, 0, 1)
	_sb_btn_grey = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 18, 3, 0, 3)


func _build_ui() -> void:
	var shell := UIStyle.build_modal_shell(self, "أرباح أثناء الغياب", _fonts, close_drawer)
	_panel = shell["panel"]
	_panel.custom_minimum_size = Vector2(860.0, 560.0)

	var dim: ColorRect = shell["dim"]
	dim.gui_input.connect(_on_dim_gui_input)

	var content_box: VBoxContainer = shell["content_box"]
	content_box.alignment = BoxContainer.ALIGNMENT_CENTER
	content_box.add_theme_constant_override("separation", 20)

	_body_box = content_box

	# Elapsed offline time plaque
	var time_pill := PanelContainer.new()
	time_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	time_pill.add_theme_stylebox_override("panel", _sb_pill_dark)
	content_box.add_child(time_pill)

	var t_margin := MarginContainer.new()
	t_margin.add_theme_constant_override("margin_left", 24)
	t_margin.add_theme_constant_override("margin_top", 10)
	t_margin.add_theme_constant_override("margin_right", 24)
	t_margin.add_theme_constant_override("margin_bottom", 10)
	time_pill.add_child(t_margin)

	var t_hbox := HBoxContainer.new()
	t_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	t_hbox.add_theme_constant_override("separation", 12)
	t_margin.add_child(t_hbox)

	_duration_lbl = Label.new()
	_duration_lbl.text = "00:00"
	UIStyle.style_label(_duration_lbl, _fonts.get("inter"), 30, UIStyle.SIGN_YELLOW, false)
	t_hbox.add_child(_duration_lbl)

	var time_ar := Label.new()
	time_ar.text = "مدة الغياب:"
	UIStyle.style_label(time_ar, _fonts.get("cairo"), 26, UIStyle.CREAM, true)
	t_hbox.add_child(time_ar)

	# Large earnings plaque with CoinIcon + Latin amount
	var earn_card := PanelContainer.new()
	earn_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	earn_card.add_theme_stylebox_override("panel", _sb_card)
	content_box.add_child(earn_card)

	var e_margin := MarginContainer.new()
	e_margin.add_theme_constant_override("margin_left", 24)
	e_margin.add_theme_constant_override("margin_top", 24)
	e_margin.add_theme_constant_override("margin_right", 24)
	e_margin.add_theme_constant_override("margin_bottom", 24)
	earn_card.add_child(e_margin)

	var e_vbox := VBoxContainer.new()
	e_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	e_vbox.add_theme_constant_override("separation", 10)
	e_margin.add_child(e_vbox)

	var sub_lbl := Label.new()
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.text = "المساعدون واصلوا العمل في غيابك"
	UIStyle.style_label(sub_lbl, _fonts.get("cairo"), 24, UIStyle.GREY_INK, true)
	e_vbox.add_child(sub_lbl)

	var amt_hbox := HBoxContainer.new()
	amt_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	amt_hbox.add_theme_constant_override("separation", 16)
	e_vbox.add_child(amt_hbox)

	_coin_icon = CoinIcon.new()
	_coin_icon.custom_minimum_size = Vector2(68.0, 68.0)
	_coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	amt_hbox.add_child(_coin_icon)

	_amount_lbl = Label.new()
	_amount_lbl.text = "+0"
	UIStyle.style_label(_amount_lbl, _fonts.get("inter"), 56, UIStyle.INK, false)
	amt_hbox.add_child(_amount_lbl)

	# Action buttons row: Claim & Double x2
	var btn_hbox := HBoxContainer.new()
	btn_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_hbox.add_theme_constant_override("separation", 16)
	content_box.add_child(btn_hbox)

	_claim_btn = Button.new()
	_claim_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_claim_btn.custom_minimum_size = Vector2(0.0, 86.0)
	_claim_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(_claim_btn, _sb_btn_teal, _sb_btn_teal_pressed, _sb_btn_grey)
	_claim_btn.pressed.connect(_on_claim_pressed)
	btn_hbox.add_child(_claim_btn)

	var claim_lbl := Label.new()
	claim_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	claim_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	claim_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	claim_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	claim_lbl.text = "استلام"
	UIStyle.style_label(claim_lbl, _fonts.get("cairo"), 30, UIStyle.CREAM, true)
	_claim_btn.add_child(claim_lbl)

	_double_btn = Button.new()
	_double_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_double_btn.custom_minimum_size = Vector2(0.0, 86.0)
	_double_btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(_double_btn, _sb_btn_gold, _sb_btn_gold_pressed, _sb_btn_grey)
	_double_btn.pressed.connect(_on_double_pressed)
	btn_hbox.add_child(_double_btn)

	var dbl_hbox := HBoxContainer.new()
	dbl_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dbl_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dbl_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	dbl_hbox.add_theme_constant_override("separation", 10)
	_double_btn.add_child(dbl_hbox)

	var dbl_x2 := Label.new()
	dbl_x2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dbl_x2.text = "x2"
	UIStyle.style_label(dbl_x2, _fonts.get("inter"), 30, UIStyle.RED, false)
	dbl_hbox.add_child(dbl_x2)

	var dbl_ar := Label.new()
	dbl_ar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dbl_ar.text = "مضاعفة"
	UIStyle.style_label(dbl_ar, _fonts.get("cairo"), 30, UIStyle.INK, true)
	dbl_hbox.add_child(dbl_ar)


func _connect_game_signals() -> void:
	Game.offline_earnings_ready.connect(_on_offline_earnings_ready)
	if Game.has_signal("game_reset"):
		Game.game_reset.connect(_on_game_reset)


func _on_game_reset() -> void:
	_current_amount_bn = BigNumberScript.zero()
	_current_elapsed_sec = 0
	if visible:
		close_drawer()


func _check_pending_offline() -> void:
	if Game.has_method("is_in_main_menu") and bool(Game.call("is_in_main_menu")):
		return
	var pending_bn: BigNumberScript = Game.get_pending_offline_cash_bn()
	if pending_bn.is_positive():
		_current_amount_bn = pending_bn
		_current_elapsed_sec = maxi(0, Game.get_pending_offline_elapsed())
		_refresh_view()
		var hud := get_parent().get_parent().get_parent() if get_parent() != null else null
		if hud != null and hud.has_method("close_all_modals"):
			hud.call("close_all_modals", self)
		visible = true


func _on_offline_earnings_ready(amount: int, elapsed_sec: int) -> void:
	if Game.has_method("is_in_main_menu") and bool(Game.call("is_in_main_menu")):
		return
	var pending_bn: BigNumberScript = Game.get_pending_offline_cash_bn()
	var amount_bn: BigNumberScript = pending_bn if pending_bn.is_positive() else BigNumberScript.from_int(amount)
	if not amount_bn.is_positive():
		return
	_current_amount_bn = amount_bn
	_current_elapsed_sec = maxi(0, elapsed_sec)
	_refresh_view()
	var hud := get_parent().get_parent().get_parent() if get_parent() != null else null
	if hud != null and hud.has_method("close_all_modals"):
		hud.call("close_all_modals", self)
	visible = true


func _sync_from_game_if_needed() -> void:
	var pending_bn: BigNumberScript = Game.get_pending_offline_cash_bn()
	if pending_bn.is_positive():
		_current_amount_bn = pending_bn
		_current_elapsed_sec = Game.get_pending_offline_elapsed()


func _refresh_view() -> void:
	var total_mins: int = maxi(0, _current_elapsed_sec / 60)
	var hours: int = total_mins / 60
	var mins: int = total_mins % 60
	_duration_lbl.text = "%02d:%02d" % [hours, mins]
	_amount_lbl.text = "+%s" % Game.format_number(_current_amount_bn)
	_coin_icon.affordable = true


func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			close_drawer()


func _on_claim_pressed() -> void:
	Game.claim_offline_earnings(false)
	_current_amount_bn = BigNumberScript.zero()
	_current_elapsed_sec = 0
	close_drawer()


func _on_double_pressed() -> void:
	Game.claim_offline_earnings(true)
	_current_amount_bn = BigNumberScript.zero()
	_current_elapsed_sec = 0
	close_drawer()
