extends Control

## Modal drawer for Daily Goals, Daily Streak, Decor Tokens, and manual Rush Hour trigger.
## Styled with tin-plaque palette, RTL Arabic labels, Latin Inter digits, and CoinIcon on rewards.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const BigNumberScript := preload("res://scripts/core/big_number.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")
const SmoothScrollScript := preload("res://scripts/ui/smooth_scroll_container.gd")

const RUSH_MANUAL_COOLDOWN_SEC := 60.0

signal closed()

var _fonts: Dictionary = {}
var _streak_num_lbl: Label
var _tokens_num_lbl: Label
var _scroll: SmoothScrollScript
var _goals_box: VBoxContainer
var _rush_btn: Button
var _rush_title_lbl: Label
var _rush_timer_lbl: Label

var _manual_rush_cooldown: float = 0.0
var _last_rush_display_sec: int = -1
var _rush_was_active: bool = false

var _sb_card: StyleBoxFlat
var _sb_info_pill: StyleBoxFlat
var _sb_bar_bg: StyleBoxFlat
var _sb_bar_fill: StyleBoxFlat
var _sb_btn_gold: StyleBoxFlat
var _sb_btn_gold_pressed: StyleBoxFlat
var _sb_btn_grey: StyleBoxFlat
var _sb_btn_claimed: StyleBoxFlat
var _sb_btn_rush: StyleBoxFlat
var _sb_btn_rush_pressed: StyleBoxFlat


func _ready() -> void:
	visible = false
	add_to_group("ui_modal")
	_fonts = UIStyle.get_fonts()
	_init_styleboxes()
	_build_ui()
	_connect_game_signals()
	visibility_changed.connect(_on_visibility_changed)
	_rush_was_active = Game.is_rush_hour_active()
	_refresh_all()


func _process(delta: float) -> void:
	var active: bool = Game.is_rush_hour_active()
	if not active and _manual_rush_cooldown > 0.0:
		_manual_rush_cooldown = maxf(0.0, _manual_rush_cooldown - delta)
	if visible:
		var display_sec: int = ceili(Game._rush_remaining) if active else ceili(_manual_rush_cooldown)
		if display_sec != _last_rush_display_sec or active != _rush_was_active:
			_last_rush_display_sec = display_sec
			_rush_was_active = active
			_refresh_rush_button()


func open_drawer() -> void:
	if not visible:
		visible = true
	else:
		_refresh_all()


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
		if _scroll != null:
			_scroll.reset_scroll()
		_refresh_all()


static func has_claimable_goal() -> bool:
	var goals: Array = Game.get_daily_goals()
	for g in goals:
		if g is Dictionary:
			var d: Dictionary = g
			if not bool(d.get("claimed", false)) and int(d.get("progress", 0)) >= int(d.get("target", 1)):
				return true
	return false


func _init_styleboxes() -> void:
	_sb_card = UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 2, 4)
	_sb_info_pill = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.INK, 16, 3, 0, 2)
	_sb_bar_bg = UIStyle.make_plaque_style(Color("#D7CCB4"), UIStyle.INK, 10, 2, 0, 0)
	_sb_bar_fill = UIStyle.make_plaque_style(UIStyle.TEAL, Color.TRANSPARENT, 8, 0, 0, 0)

	_sb_btn_gold = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 16, 3, 0, 4)
	_sb_btn_gold_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 16, 3, 0, 1)
	_sb_btn_grey = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 16, 3, 0, 3)
	_sb_btn_claimed = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.CREAM, 16, 3, 0, 2)

	_sb_btn_rush = UIStyle.make_plaque_style(UIStyle.RED, UIStyle.GOLD, 18, 3, 2, 4)
	_sb_btn_rush_pressed = UIStyle.make_plaque_style(Color("#963123"), UIStyle.GOLD, 18, 3, 0, 1)


func _build_ui() -> void:
	var shell := UIStyle.build_modal_shell(self, "المهام اليومية", _fonts, close_drawer)
	var dim: ColorRect = shell["dim"]
	dim.gui_input.connect(_on_dim_gui_input)

	var content_box: VBoxContainer = shell["content_box"]

	# Top info strip: Decor tokens & Daily streak
	var info_row := HBoxContainer.new()
	info_row.add_theme_constant_override("separation", 14)
	content_box.add_child(info_row)

	var tok_pill := _make_info_pill("رموز الديكور:")
	_tokens_num_lbl = tok_pill["num_label"]
	info_row.add_child(tok_pill["panel"])

	var streak_pill := _make_info_pill("سلسلة الأيام:")
	_streak_num_lbl = streak_pill["num_label"]
	info_row.add_child(streak_pill["panel"])

	# Scrollable list of the 3 daily goals
	_scroll = SmoothScrollScript.new()
	_scroll.name = "GoalsScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0.0, 420.0)
	content_box.add_child(_scroll)

	_goals_box = VBoxContainer.new()
	_goals_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_goals_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_goals_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_goals_box.add_theme_constant_override("separation", 16)
	_scroll.add_child(_goals_box)

	# Bottom compact Rush Hour trigger bar
	var rush_bar := PanelContainer.new()
	rush_bar.add_theme_stylebox_override("panel", _sb_card)
	content_box.add_child(rush_bar)

	var rush_margin := MarginContainer.new()
	rush_margin.add_theme_constant_override("margin_left", 18)
	rush_margin.add_theme_constant_override("margin_top", 14)
	rush_margin.add_theme_constant_override("margin_right", 18)
	rush_margin.add_theme_constant_override("margin_bottom", 14)
	rush_bar.add_child(rush_margin)

	var rush_hbox := HBoxContainer.new()
	rush_hbox.add_theme_constant_override("separation", 16)
	rush_margin.add_child(rush_hbox)

	_rush_btn = Button.new()
	_rush_btn.custom_minimum_size = Vector2(240.0, 74.0)
	_rush_btn.focus_mode = Control.FOCUS_NONE
	_rush_btn.pressed.connect(_on_rush_pressed)
	rush_hbox.add_child(_rush_btn)

	var rush_btn_hbox := HBoxContainer.new()
	rush_btn_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rush_btn_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rush_btn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rush_btn_hbox.add_theme_constant_override("separation", 10)
	_rush_btn.add_child(rush_btn_hbox)

	_rush_timer_lbl = Label.new()
	_rush_timer_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(_rush_timer_lbl, _fonts.get("inter"), 22, UIStyle.CREAM, false)
	rush_btn_hbox.add_child(_rush_timer_lbl)

	_rush_title_lbl = Label.new()
	_rush_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush_title_lbl.text = "بدء الزحمة"
	UIStyle.style_label(_rush_title_lbl, _fonts.get("cairo"), 28, UIStyle.SIGN_YELLOW, true)
	rush_btn_hbox.add_child(_rush_title_lbl)

	var rush_info_vbox := VBoxContainer.new()
	rush_info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rush_info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	rush_hbox.add_child(rush_info_vbox)

	var rush_desc_row := HBoxContainer.new()
	rush_desc_row.alignment = BoxContainer.ALIGNMENT_END
	rush_desc_row.add_theme_constant_override("separation", 8)
	rush_info_vbox.add_child(rush_desc_row)

	var rush_mult_lbl := Label.new()
	rush_mult_lbl.text = "x2"
	UIStyle.style_label(rush_mult_lbl, _fonts.get("inter"), 26, UIStyle.RED, false)
	rush_desc_row.add_child(rush_mult_lbl)

	var rush_name_lbl := Label.new()
	rush_name_lbl.text = "زحمة الفطار"
	UIStyle.style_label(rush_name_lbl, _fonts.get("cairo"), 28, UIStyle.INK, true)
	rush_desc_row.add_child(rush_name_lbl)

	var rush_hint_lbl := Label.new()
	rush_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rush_hint_lbl.text = "مضاعفة أسعار الطلبات أثناء الزحمة"
	UIStyle.style_label(rush_hint_lbl, _fonts.get("cairo"), 20, UIStyle.GREY_INK, true)
	rush_info_vbox.add_child(rush_hint_lbl)


func _connect_game_signals() -> void:
	Game.daily_goals_updated.connect(_on_daily_updated)
	Game.cash_changed.connect(_on_cash_changed)
	Game.rush_hour_changed.connect(_on_rush_hour_changed)
	Game.stage_changed.connect(_on_stage_changed)


func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			close_drawer()


func _on_daily_updated() -> void:
	if visible:
		_refresh_all()


func _on_cash_changed(_total: int) -> void:
	if visible:
		_tokens_num_lbl.text = Game.format_number(Game.decor_tokens)


func _on_rush_hour_changed(active: bool, _remaining: float, _mult: float) -> void:
	_rush_was_active = active
	if not active:
		_manual_rush_cooldown = RUSH_MANUAL_COOLDOWN_SEC
	if visible:
		_refresh_rush_button()


func _on_stage_changed(_stage_num: int, _name: String, _is_transform: bool) -> void:
	if visible:
		_refresh_all()


func _on_rush_pressed() -> void:
	if Game.is_rush_hour_active() or _manual_rush_cooldown > 0.0:
		return
	_manual_rush_cooldown = RUSH_MANUAL_COOLDOWN_SEC
	Game.trigger_rush_hour(25.0)
	_refresh_rush_button()


func _refresh_all() -> void:
	_streak_num_lbl.text = Game.format_number(Game.get_daily_streak())
	_tokens_num_lbl.text = Game.format_number(Game.decor_tokens)
	_rebuild_goals()
	_refresh_rush_button()


func _rebuild_goals() -> void:
	for child in _goals_box.get_children():
		_goals_box.remove_child(child)
		child.queue_free()

	var goals: Array = Game.get_daily_goals()
	for i in range(goals.size()):
		var g_var: Variant = goals[i]
		if not (g_var is Dictionary):
			continue
		var g: Dictionary = g_var
		var desc_ar: String = str(g.get("label", ""))
		var progress_bn := BigNumberScript.from_variant(g.get("progress", 0))
		var target_bn := BigNumberScript.max_bn(BigNumberScript.from_variant(g.get("target", 1)), BigNumberScript.from_int(1))
		var reward_cash_bn := BigNumberScript.from_variant(g.get("reward_cash", 50))
		var reward_tokens: int = int(g.get("reward_tokens", 1))
		var claimed: bool = bool(g.get("claimed", false))
		var ready: bool = (not claimed) and progress_bn.gte(target_bn)

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", _sb_card)
		_goals_box.add_child(card)

		var margin := MarginContainer.new()
		margin.add_theme_constant_override("margin_left", 18)
		margin.add_theme_constant_override("margin_top", 16)
		margin.add_theme_constant_override("margin_right", 18)
		margin.add_theme_constant_override("margin_bottom", 16)
		card.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 16)
		margin.add_child(hbox)

		# Claim button on left
		var claim_btn := Button.new()
		claim_btn.custom_minimum_size = Vector2(180.0, 78.0)
		claim_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		claim_btn.focus_mode = Control.FOCUS_NONE
		claim_btn.disabled = not ready
		var goal_idx: int = i
		claim_btn.pressed.connect(func() -> void:
			if _scroll != null and _scroll.should_ignore_button_press():
				return
			Game.claim_daily_goal(goal_idx)
		)
		if claimed:
			UIStyle.apply_button_styles(claim_btn, _sb_btn_claimed, _sb_btn_claimed, _sb_btn_claimed)
		elif ready:
			UIStyle.apply_button_styles(claim_btn, _sb_btn_gold, _sb_btn_gold_pressed, _sb_btn_grey)
		else:
			UIStyle.apply_button_styles(claim_btn, _sb_btn_grey, _sb_btn_grey, _sb_btn_grey)
		hbox.add_child(claim_btn)

		var claim_lbl := Label.new()
		claim_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		claim_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		claim_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		claim_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		claim_lbl.text = "تم الاستلام" if claimed else "استلام"
		var btn_col: Color = UIStyle.CREAM if claimed else (UIStyle.INK if ready else UIStyle.GREY_INK)
		UIStyle.style_label(claim_lbl, _fonts.get("cairo"), 26, btn_col, true)
		claim_btn.add_child(claim_lbl)

		# Reward chip
		var reward_box := VBoxContainer.new()
		reward_box.alignment = BoxContainer.ALIGNMENT_CENTER
		reward_box.add_theme_constant_override("separation", 4)
		hbox.add_child(reward_box)

		var cash_row := HBoxContainer.new()
		cash_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cash_row.add_theme_constant_override("separation", 6)
		reward_box.add_child(cash_row)

		var coin := CoinIcon.new()
		coin.custom_minimum_size = Vector2(28.0, 28.0)
		coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cash_row.add_child(coin)

		var rew_cash_lbl := Label.new()
		rew_cash_lbl.text = Game.format_number(reward_cash_bn)
		UIStyle.style_label(rew_cash_lbl, _fonts.get("inter"), 24, UIStyle.INK, false)
		cash_row.add_child(rew_cash_lbl)

		if reward_tokens > 0:
			var tok_row := HBoxContainer.new()
			tok_row.alignment = BoxContainer.ALIGNMENT_CENTER
			tok_row.add_theme_constant_override("separation", 4)
			reward_box.add_child(tok_row)

			var tok_num := Label.new()
			tok_num.text = "+%s" % Game.format_number(reward_tokens)
			UIStyle.style_label(tok_num, _fonts.get("inter"), 20, UIStyle.DARK_GREEN, false)
			tok_row.add_child(tok_num)

			var tok_ar := Label.new()
			tok_ar.text = "رمز"
			UIStyle.style_label(tok_ar, _fonts.get("cairo"), 20, UIStyle.DARK_GREEN, true)
			tok_row.add_child(tok_ar)

		# Description & progress bar on right
		var info_vbox := VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vbox.add_theme_constant_override("separation", 8)
		hbox.add_child(info_vbox)

		var desc_lbl := Label.new()
		desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		desc_lbl.text = desc_ar
		UIStyle.style_label(desc_lbl, _fonts.get("cairo"), 28, UIStyle.INK, true)
		info_vbox.add_child(desc_lbl)

		var prog_row := HBoxContainer.new()
		prog_row.add_theme_constant_override("separation", 12)
		info_vbox.add_child(prog_row)

		var clamped_prog_bn := BigNumberScript.min_bn(progress_bn, target_bn)
		var prog_lbl := Label.new()
		prog_lbl.text = "%s / %s" % [Game.format_number(clamped_prog_bn), Game.format_number(target_bn)]
		UIStyle.style_label(prog_lbl, _fonts.get("inter"), 22, UIStyle.DARK_GREEN, false)
		prog_row.add_child(prog_lbl)

		var ratio: float = clampf(clamped_prog_bn.div(target_bn).to_float(), 0.0, 1.0)
		var bar := ProgressBar.new()
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.custom_minimum_size = Vector2(0.0, 22.0)
		bar.min_value = 0.0
		bar.max_value = 100.0
		bar.value = ratio * 100.0
		bar.show_percentage = false
		bar.add_theme_stylebox_override("background", _sb_bar_bg)
		bar.add_theme_stylebox_override("fill", _sb_bar_fill)
		prog_row.add_child(bar)

	_apply_scroll_mouse_filters(_goals_box)


func _apply_scroll_mouse_filters(node: Node) -> void:
	for child in node.get_children():
		if child is Control:
			var ctrl := child as Control
			if ctrl is BaseButton:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
			elif ctrl is PanelContainer or ctrl is BoxContainer or ctrl is MarginContainer:
				ctrl.mouse_filter = Control.MOUSE_FILTER_PASS
			else:
				ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if not (ctrl is BaseButton):
				_apply_scroll_mouse_filters(ctrl)


func _refresh_rush_button() -> void:
	var active: bool = Game.is_rush_hour_active()
	if active:
		var rem: int = maxi(0, ceili(Game._rush_remaining))
		_rush_btn.disabled = true
		UIStyle.apply_button_styles(_rush_btn, _sb_btn_grey, _sb_btn_grey, _sb_btn_grey)
		_rush_title_lbl.text = "الزحمة نشطة"
		_rush_title_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)
		_rush_timer_lbl.visible = true
		_rush_timer_lbl.text = _format_mm_ss(rem)
		_rush_timer_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)
	elif _manual_rush_cooldown > 0.0:
		var cd: int = maxi(1, ceili(_manual_rush_cooldown))
		_rush_btn.disabled = true
		UIStyle.apply_button_styles(_rush_btn, _sb_btn_grey, _sb_btn_grey, _sb_btn_grey)
		_rush_title_lbl.text = "بدء الزحمة"
		_rush_title_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)
		_rush_timer_lbl.visible = true
		_rush_timer_lbl.text = _format_mm_ss(cd)
		_rush_timer_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)
	else:
		_rush_btn.disabled = false
		UIStyle.apply_button_styles(_rush_btn, _sb_btn_rush, _sb_btn_rush_pressed, _sb_btn_grey)
		_rush_title_lbl.text = "بدء الزحمة"
		_rush_title_lbl.add_theme_color_override("font_color", UIStyle.SIGN_YELLOW)
		_rush_timer_lbl.visible = false


func _make_info_pill(title_ar: String) -> Dictionary:
	var pill := PanelContainer.new()
	pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pill.add_theme_stylebox_override("panel", _sb_info_pill)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_bottom", 10)
	pill.add_child(m)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 10)
	m.add_child(hbox)

	var num_lbl := Label.new()
	num_lbl.text = "0"
	UIStyle.style_label(num_lbl, _fonts.get("inter"), 30, UIStyle.SIGN_YELLOW, false)
	hbox.add_child(num_lbl)

	var ar_lbl := Label.new()
	ar_lbl.text = title_ar
	UIStyle.style_label(ar_lbl, _fonts.get("cairo"), 26, UIStyle.CREAM, true)
	hbox.add_child(ar_lbl)

	return {"panel": pill, "num_label": num_lbl}


func _format_mm_ss(total_sec: int) -> String:
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	return "%d:%02d" % [mins, secs]
