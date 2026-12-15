extends Control

## Modal drawer for the 16-stage Branch Map, Branch 7-16 passive cash collection,
## and Prestige (Chain Generation & Perks).
## Uses SmoothScrollContainer with kinetic inertia and in-place row updates so
## scrolling never jitters, resets, or swallows drags on item buttons.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const BigNumberScript := preload("res://scripts/core/big_number.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")
const SmoothScrollScript := preload("res://scripts/ui/smooth_scroll_container.gd")

const CASH_REFRESH_INTERVAL := 0.15
const PERK_ORDER := ["start_helper", "offline_cap", "income_boost"]

const PERK_FALLBACK := {
	"start_helper": {"label": "بداية بصبي المحل", "star_cost": 2, "max_level": 1},
	"offline_cap": {"label": "سعة الأوفلاين", "star_cost": 1, "max_level": 2},
	"income_boost": {"label": "بركة السلسلة", "star_cost": 2, "max_level": 5},
}

const STAGE_FALLBACK_NAMES := [
	"عربية الفول",
	"الكشك",
	"المحل الصغير",
	"محل الحي",
	"المطعم الشعبي",
	"المطعم الكبير",
	"فرع وسط البلد",
	"فرع مصر الجديدة",
	"فرع المعادي",
	"السلسلة على النيل",
	"فرع المنيا - الكورنيش",
	"مطعم المنيا الكبير",
	"فرع الزمالك - القاهرة",
	"قصر الفول - القاهرة الجديدة",
	"فرع محطة الرمل - الإسكندرية",
	"إمبراطورية البحر - الإسكندرية",
]

signal closed()

var _fonts: Dictionary = {}
var _scroll: SmoothScrollScript
var _branches_box: VBoxContainer
var _prestige_box: VBoxContainer
var _passive_poll_accum: float = 0.0
var _cash_dirty: bool = false
var _cash_refresh_accum: float = 0.0
var _branch_rows: Array[Dictionary] = []

var _sb_card: StyleBoxFlat
var _sb_prestige_card: StyleBoxFlat
var _sb_badge_dark: StyleBoxFlat
var _sb_badge_teal: StyleBoxFlat
var _sb_badge_gold: StyleBoxFlat
var _sb_badge_locked: StyleBoxFlat
var _sb_btn_gold: StyleBoxFlat
var _sb_btn_gold_pressed: StyleBoxFlat
var _sb_btn_teal: StyleBoxFlat
var _sb_btn_teal_pressed: StyleBoxFlat
var _sb_btn_grey: StyleBoxFlat


func _ready() -> void:
	visible = false
	add_to_group("ui_modal")
	_fonts = UIStyle.get_fonts()
	_init_styleboxes()
	_build_ui()
	_build_branch_rows_once()
	_connect_game_signals()
	visibility_changed.connect(_on_visibility_changed)
	_refresh_all()


func _process(delta: float) -> void:
	if not visible:
		return
	if _cash_dirty:
		_cash_refresh_accum += delta
		if _cash_refresh_accum >= CASH_REFRESH_INTERVAL:
			_cash_refresh_accum = 0.0
			_cash_dirty = false
			_update_branch_rows_in_place()
	_passive_poll_accum += delta
	if _passive_poll_accum >= 1.0:
		_passive_poll_accum = 0.0
		_update_branch_rows_in_place()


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


func get_scroll_container() -> ScrollContainer:
	return _scroll


static func has_branch_notification() -> bool:
	var max_stages: int = Game.get_max_stage_count()
	for s in range(7, max_stages + 1):
		if Game.get_branch_passive_cash_bn(s).is_positive():
			return true
	return Game.can_prestige()


func _on_visibility_changed() -> void:
	if visible:
		_passive_poll_accum = 0.0
		_cash_dirty = false
		_cash_refresh_accum = 0.0
		if _scroll != null:
			_scroll.reset_scroll()
		_refresh_all()


func _init_styleboxes() -> void:
	_sb_card = UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 2, 4)
	_sb_prestige_card = UIStyle.make_plaque_style(Color("#EADBC0"), UIStyle.DARK_GREEN, 22, 3, 2, 4)
	_sb_badge_dark = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 14, 2, 0, 0)
	_sb_badge_teal = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.CREAM, 14, 2, 0, 0)
	_sb_badge_gold = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 14, 2, 0, 0)
	_sb_badge_locked = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 14, 2, 0, 0)

	_sb_btn_gold = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 16, 3, 0, 4)
	_sb_btn_gold_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 16, 3, 0, 1)
	_sb_btn_teal = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.CREAM, 16, 3, 0, 4)
	_sb_btn_teal_pressed = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 16, 3, 0, 1)
	_sb_btn_grey = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 16, 3, 0, 3)


func _build_ui() -> void:
	var shell := UIStyle.build_modal_shell(self, "خريطة الفروع", _fonts, close_drawer)
	var dim: ColorRect = shell["dim"]
	dim.gui_input.connect(_on_dim_gui_input)

	var content_box: VBoxContainer = shell["content_box"]

	_scroll = SmoothScrollScript.new()
	_scroll.name = "BranchesScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0.0, 420.0)
	content_box.add_child(_scroll)

	_branches_box = VBoxContainer.new()
	_branches_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_branches_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_branches_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_branches_box.add_theme_constant_override("separation", 12)
	_scroll.add_child(_branches_box)

	var prestige_panel := PanelContainer.new()
	prestige_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prestige_panel.add_theme_stylebox_override("panel", _sb_prestige_card)
	content_box.add_child(prestige_panel)

	var p_margin := MarginContainer.new()
	p_margin.add_theme_constant_override("margin_left", 18)
	p_margin.add_theme_constant_override("margin_top", 14)
	p_margin.add_theme_constant_override("margin_right", 18)
	p_margin.add_theme_constant_override("margin_bottom", 14)
	prestige_panel.add_child(p_margin)

	_prestige_box = VBoxContainer.new()
	_prestige_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prestige_box.add_theme_constant_override("separation", 10)
	p_margin.add_child(_prestige_box)


func _connect_game_signals() -> void:
	Game.stage_changed.connect(_on_stage_changed)
	Game.cash_changed.connect(_on_cash_changed)
	Game.prestige_completed.connect(_on_prestige_completed)


func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			close_drawer()


func _on_stage_changed(_stage_number: int, _stage_name: String, _is_transform: bool) -> void:
	if visible:
		_refresh_all()


func _on_cash_changed(_total: int) -> void:
	if visible:
		_cash_dirty = true


func _on_prestige_completed(_gen: int, _mult: float) -> void:
	if visible:
		_refresh_all()


func _refresh_all() -> void:
	_update_branch_rows_in_place()
	_rebuild_prestige()


func _clear_children(box: Control) -> void:
	for child in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _build_branch_rows_once() -> void:
	_branch_rows.clear()
	_clear_children(_branches_box)

	var max_stages: int = Game.get_max_stage_count()
	for s in range(1, max_stages + 1):
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_theme_stylebox_override("panel", _sb_card)
		_branches_box.add_child(card)

		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 16)
		margin.add_theme_constant_override("margin_top", 12)
		margin.add_theme_constant_override("margin_right", 16)
		margin.add_theme_constant_override("margin_bottom", 12)
		card.add_child(margin)

		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 12)
		margin.add_child(hbox)

		# Left action controls: Switch / Current / Locked + Passive Collect for 7..10
		var actions_hbox := HBoxContainer.new()
		actions_hbox.mouse_filter = Control.MOUSE_FILTER_PASS
		actions_hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		actions_hbox.add_theme_constant_override("separation", 10)
		hbox.add_child(actions_hbox)

		var cur_pill := _make_pill("الحالي", _sb_badge_teal, UIStyle.CREAM, Vector2(126.0, 56.0))
		cur_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		actions_hbox.add_child(cur_pill)

		var switch_btn := _make_text_button("انتقال", _sb_btn_teal, _sb_btn_teal_pressed, UIStyle.CREAM, Vector2(126.0, 56.0))
		switch_btn.name = "SwitchBtn_%d" % s
		switch_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		var target_stage: int = s
		switch_btn.pressed.connect(func() -> void:
			if _scroll != null and _scroll.should_ignore_button_press():
				return
			Game.switch_stage(target_stage)
		)
		actions_hbox.add_child(switch_btn)

		var lock_pill := _make_pill("مقفل", _sb_badge_locked, UIStyle.GREY_INK, Vector2(126.0, 56.0))
		lock_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		actions_hbox.add_child(lock_pill)

		var collect_btn: Button = null
		var collect_amt_lbl: Label = null
		if s >= 7:
			collect_btn = Button.new()
			collect_btn.name = "CollectBtn_%d" % s
			collect_btn.custom_minimum_size = Vector2(180.0, 56.0)
			collect_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			collect_btn.focus_mode = Control.FOCUS_NONE
			collect_btn.mouse_filter = Control.MOUSE_FILTER_PASS
			UIStyle.apply_button_styles(collect_btn, _sb_btn_gold, _sb_btn_gold_pressed, _sb_btn_grey)
			var branch_s: int = s
			collect_btn.pressed.connect(func() -> void:
				if _scroll != null and _scroll.should_ignore_button_press():
					return
				Game.collect_branch_passive_cash(branch_s)
				_update_branch_rows_in_place()
			)
			actions_hbox.add_child(collect_btn)

			var c_hbox := HBoxContainer.new()
			c_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			c_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
			c_hbox.add_theme_constant_override("separation", 6)
			collect_btn.add_child(c_hbox)

			var coin := CoinIcon.new()
			coin.custom_minimum_size = Vector2(24.0, 24.0)
			coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c_hbox.add_child(coin)

			collect_amt_lbl = Label.new()
			collect_amt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			collect_amt_lbl.text = "0"
			UIStyle.style_label(collect_amt_lbl, _fonts.get("inter"), 20, UIStyle.INK, false)
			c_hbox.add_child(collect_amt_lbl)

			var col_lbl := Label.new()
			col_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col_lbl.text = "جمع"
			UIStyle.style_label(col_lbl, _fonts.get("cairo"), 22, UIStyle.INK, true)
			c_hbox.add_child(col_lbl)

		# Right side: Stage Arabic name + status + stage number badge
		var info_vbox := VBoxContainer.new()
		info_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vbox.add_theme_constant_override("separation", 2)
		hbox.add_child(info_vbox)

		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIStyle.style_label(name_lbl, _fonts.get("cairo"), 28, UIStyle.INK, true)
		info_vbox.add_child(name_lbl)

		var status_lbl := Label.new()
		status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIStyle.style_label(status_lbl, _fonts.get("cairo"), 19, UIStyle.GREY_INK, true)
		info_vbox.add_child(status_lbl)

		var num_badge := PanelContainer.new()
		num_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_badge.custom_minimum_size = Vector2(54.0, 54.0)
		num_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hbox.add_child(num_badge)

		var num_lbl := Label.new()
		num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		num_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		num_lbl.text = Game.format_number(s)
		UIStyle.style_label(num_lbl, _fonts.get("inter"), 26, UIStyle.INK, false)
		num_badge.add_child(num_lbl)

		_branch_rows.append({
			"stage": s,
			"cur_pill": cur_pill,
			"switch_btn": switch_btn,
			"lock_pill": lock_pill,
			"collect_btn": collect_btn,
			"collect_amt_lbl": collect_amt_lbl,
			"name_lbl": name_lbl,
			"status_lbl": status_lbl,
			"num_badge": num_badge,
			"num_lbl": num_lbl,
		})


func _update_branch_rows_in_place() -> void:
	for i in range(_branch_rows.size()):
		var row: Dictionary = _branch_rows[i]
		var s: int = int(row["stage"])
		var cfg: Dictionary = Game.get_stage_config(s)
		var fallback_name: String = STAGE_FALLBACK_NAMES[s - 1] if (s - 1) < STAGE_FALLBACK_NAMES.size() else ("الفرع %s" % Game.format_number(s))
		var stage_name: String = str(cfg.get("name", fallback_name))
		var city_name: String = str(cfg.get("city", ""))
		var is_unlocked: bool = (s <= Game.max_stage_unlocked)
		var is_current: bool = (s == Game.current_stage)
		var passive_cash_bn: BigNumberScript = Game.get_branch_passive_cash_bn(s) if s >= 7 else BigNumberScript.zero()

		(row["cur_pill"] as Control).visible = is_current
		(row["switch_btn"] as Control).visible = (not is_current) and is_unlocked
		(row["lock_pill"] as Control).visible = (not is_current) and (not is_unlocked)

		var collect_btn: Button = row["collect_btn"] as Button
		if collect_btn != null:
			var show_collect: bool = (s >= 7 and passive_cash_bn.is_positive())
			collect_btn.visible = show_collect
			if show_collect:
				(row["collect_amt_lbl"] as Label).text = Game.format_number(passive_cash_bn)

		var name_lbl: Label = row["name_lbl"] as Label
		name_lbl.text = stage_name
		name_lbl.add_theme_color_override("font_color", UIStyle.INK if is_unlocked else UIStyle.GREY_INK)

		var status_lbl: Label = row["status_lbl"] as Label
		var city_suffix: String = (" — %s" % city_name) if not city_name.is_empty() else ""
		if is_current:
			status_lbl.text = "الفرع الحالي%s" % city_suffix
			status_lbl.add_theme_color_override("font_color", UIStyle.TEAL)
		elif is_unlocked:
			status_lbl.text = "مفتوح%s" % city_suffix
			status_lbl.add_theme_color_override("font_color", UIStyle.DARK_GREEN)
		else:
			status_lbl.text = "مقفل%s" % city_suffix
			status_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)

		var num_badge: PanelContainer = row["num_badge"] as PanelContainer
		num_badge.add_theme_stylebox_override(
			"panel",
			_sb_badge_gold if is_current else (_sb_badge_dark if is_unlocked else _sb_badge_locked)
		)
		var num_lbl: Label = row["num_lbl"] as Label
		num_lbl.add_theme_color_override(
			"font_color",
			UIStyle.INK if is_current else (UIStyle.SIGN_YELLOW if is_unlocked else UIStyle.GREY_INK)
		)


func _rebuild_prestige() -> void:
	_clear_children(_prestige_box)

	var gen_num: int = Game.prestige_count + 1
	var gen_info: Dictionary = Game.get_prestige_generation_info()
	var gen_title: String = str(gen_info.get("title", "الجيل %s" % Game.format_number(gen_num)))
	var mult: float = Game.get_prestige_multiplier()
	var stars: int = Game.prestige_currency
	var total_stars: int = Game.total_stars_earned
	var can_pres: bool = Game.can_prestige()
	var reward_stars: int = Game.get_prestige_reward()

	# Header row: Stars, Multiplier, Generation
	var header_hbox := HBoxContainer.new()
	header_hbox.add_theme_constant_override("separation", 10)
	_prestige_box.add_child(header_hbox)

	var stars_pill := _make_stat_pill("نجوم:", "%s (%s)" % [Game.format_number(stars), Game.format_number(total_stars)], _sb_badge_dark, UIStyle.SIGN_YELLOW)
	header_hbox.add_child(stars_pill)

	var mult_pill := _make_stat_pill("المضاعف:", "x%.2f" % mult, _sb_badge_teal, UIStyle.CREAM)
	header_hbox.add_child(mult_pill)

	var gen_pill := _make_stat_pill("الجيل", "%s / %s" % [Game.format_number(gen_num), Game.format_number(6)], _sb_badge_gold, UIStyle.INK)
	header_hbox.add_child(gen_pill)

	var p_title := Label.new()
	p_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	p_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p_title.text = gen_title
	UIStyle.style_label(p_title, _fonts.get("cairo"), 22, UIStyle.DARK_GREEN, true)
	header_hbox.add_child(p_title)

	# Lifetime earnings & Prestige reset explanation
	var info_hbox := HBoxContainer.new()
	info_hbox.add_theme_constant_override("separation", 12)
	_prestige_box.add_child(info_hbox)

	var life_pill := _make_stat_pill("إجمالي الأرباح:", Game.format_number(Game.lifetime_earnings_bn), _sb_badge_dark, UIStyle.CREAM)
	info_hbox.add_child(life_pill)

	var note_lbl := Label.new()
	note_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note_lbl.text = "يبدأ جيل جديد بتصفير النقود والأكل مع الاحتفاظ بالنجوم والمزايا"
	UIStyle.style_label(note_lbl, _fonts.get("cairo"), 18, UIStyle.GREY_INK, true)
	info_hbox.add_child(note_lbl)

	# Prestige trigger row
	var action_hbox := HBoxContainer.new()
	action_hbox.add_theme_constant_override("separation", 12)
	_prestige_box.add_child(action_hbox)

	var pres_btn := Button.new()
	pres_btn.custom_minimum_size = Vector2(280.0, 62.0)
	pres_btn.focus_mode = Control.FOCUS_NONE
	pres_btn.disabled = not can_pres
	UIStyle.apply_button_styles(
		pres_btn,
		_sb_btn_gold if can_pres else _sb_btn_grey,
		_sb_btn_gold_pressed if can_pres else _sb_btn_grey,
		_sb_btn_grey
	)
	pres_btn.pressed.connect(func() -> void:
		Game.do_prestige()
	)
	action_hbox.add_child(pres_btn)

	var pbtn_hbox := HBoxContainer.new()
	pbtn_hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pbtn_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pbtn_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	pbtn_hbox.add_theme_constant_override("separation", 8)
	pres_btn.add_child(pbtn_hbox)

	if can_pres:
		var rew_lbl := Label.new()
		rew_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rew_lbl.text = "+%s" % Game.format_number(reward_stars)
		UIStyle.style_label(rew_lbl, _fonts.get("inter"), 22, UIStyle.DARK_GREEN, false)
		pbtn_hbox.add_child(rew_lbl)

	var pbtn_lbl := Label.new()
	pbtn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pbtn_lbl.text = "بدء جيل جديد"
	UIStyle.style_label(pbtn_lbl, _fonts.get("cairo"), 24, UIStyle.INK if can_pres else UIStyle.GREY_INK, true)
	pbtn_hbox.add_child(pbtn_lbl)

	var hint_hbox := HBoxContainer.new()
	hint_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_hbox.alignment = BoxContainer.ALIGNMENT_END
	hint_hbox.add_theme_constant_override("separation", 6)
	action_hbox.add_child(hint_hbox)

	if can_pres:
		var ready_num := Label.new()
		ready_num.text = "+%s" % Game.format_number(reward_stars)
		UIStyle.style_label(ready_num, _fonts.get("inter"), 22, UIStyle.DARK_GREEN, false)
		hint_hbox.add_child(ready_num)

		var ready_ar := Label.new()
		ready_ar.text = "نجمة عند بدء جيل جديد"
		UIStyle.style_label(ready_ar, _fonts.get("cairo"), 22, UIStyle.DARK_GREEN, true)
		hint_hbox.add_child(ready_ar)
	else:
		var stage_num_lbl := Label.new()
		stage_num_lbl.text = Game.format_number(7)
		UIStyle.style_label(stage_num_lbl, _fonts.get("inter"), 22, UIStyle.GREY_INK, false)
		hint_hbox.add_child(stage_num_lbl)

		var hint_ar := Label.new()
		hint_ar.text = "متاح في المرحلة"
		UIStyle.style_label(hint_ar, _fonts.get("cairo"), 22, UIStyle.GREY_INK, true)
		hint_hbox.add_child(hint_ar)

	# 3 permanent Prestige Perks
	for perk_id in PERK_ORDER:
		var cfg: Dictionary = Game._prestige_perks_cfg.get(perk_id, PERK_FALLBACK.get(perk_id, {}))
		var label_ar: String = str(cfg.get("label", perk_id))
		var star_cost: int = int(cfg.get("star_cost", 1))
		var max_lvl: int = int(cfg.get("max_level", 1))
		var cur_lvl: int = Game.prestige_perk_level(perk_id)
		var maxed: bool = cur_lvl >= max_lvl
		var can_buy: bool = (not maxed) and (stars >= star_cost)

		var row_panel := PanelContainer.new()
		row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_panel.add_theme_stylebox_override("panel", _sb_card)
		_prestige_box.add_child(row_panel)

		var r_margin := MarginContainer.new()
		r_margin.add_theme_constant_override("margin_left", 14)
		r_margin.add_theme_constant_override("margin_top", 8)
		r_margin.add_theme_constant_override("margin_right", 14)
		r_margin.add_theme_constant_override("margin_bottom", 8)
		row_panel.add_child(r_margin)

		var r_hbox := HBoxContainer.new()
		r_hbox.add_theme_constant_override("separation", 10)
		r_margin.add_child(r_hbox)

		if maxed:
			var max_pill := _make_pill("MAX", _sb_badge_teal, UIStyle.CREAM, Vector2(140.0, 48.0), false)
			r_hbox.add_child(max_pill)
		else:
			var buy_btn := Button.new()
			buy_btn.custom_minimum_size = Vector2(140.0, 48.0)
			buy_btn.focus_mode = Control.FOCUS_NONE
			buy_btn.disabled = not can_buy
			UIStyle.apply_button_styles(
				buy_btn,
				_sb_btn_gold if can_buy else _sb_btn_grey,
				_sb_btn_gold_pressed if can_buy else _sb_btn_grey,
				_sb_btn_grey
			)
			var pid: String = perk_id
			buy_btn.pressed.connect(func() -> void:
				if Game.buy_prestige_perk(pid):
					_rebuild_prestige()
			)
			r_hbox.add_child(buy_btn)

			var bhbox := HBoxContainer.new()
			bhbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			bhbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bhbox.alignment = BoxContainer.ALIGNMENT_CENTER
			bhbox.add_theme_constant_override("separation", 6)
			buy_btn.add_child(bhbox)

			var cost_num := Label.new()
			cost_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cost_num.text = Game.format_number(star_cost)
			UIStyle.style_label(cost_num, _fonts.get("inter"), 22, UIStyle.INK if can_buy else UIStyle.GREY_INK, false)
			bhbox.add_child(cost_num)

			var cost_ar := Label.new()
			cost_ar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cost_ar.text = "نجمة"
			UIStyle.style_label(cost_ar, _fonts.get("cairo"), 20, UIStyle.INK if can_buy else UIStyle.GREY_INK, true)
			bhbox.add_child(cost_ar)

		var lv_pill := _make_pill(
			"Lv %s/%s" % [Game.format_number(cur_lvl), Game.format_number(max_lvl)],
			_sb_badge_dark,
			UIStyle.CREAM,
			Vector2(104.0, 44.0),
			false
		)
		r_hbox.add_child(lv_pill)

		var perk_lbl := Label.new()
		perk_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		perk_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		perk_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		perk_lbl.text = label_ar
		UIStyle.style_label(perk_lbl, _fonts.get("cairo"), 22, UIStyle.INK, true)
		r_hbox.add_child(perk_lbl)


func _make_pill(
	text: String,
	sb: StyleBoxFlat,
	col: Color,
	min_size: Vector2,
	rtl: bool = true
) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.custom_minimum_size = min_size
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = text
	UIStyle.style_label(lbl, _fonts.get("cairo") if rtl else _fonts.get("inter"), 22, col, rtl)
	pill.add_child(lbl)
	return pill


func _make_text_button(
	text: String,
	normal_sb: StyleBoxFlat,
	pressed_sb: StyleBoxFlat,
	col: Color,
	min_size: Vector2
) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = min_size
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(btn, normal_sb, pressed_sb, _sb_btn_grey)

	var lbl := Label.new()
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	UIStyle.style_label(lbl, _fonts.get("cairo"), 24, col, true)
	btn.add_child(lbl)
	return btn


func _make_stat_pill(ar_text: String, val_text: String, sb: StyleBoxFlat, val_col: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pill.add_theme_stylebox_override("panel", sb)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 12)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_bottom", 6)
	pill.add_child(m)

	var hbox := HBoxContainer.new()
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 6)
	m.add_child(hbox)

	var val_lbl := Label.new()
	val_lbl.text = val_text
	UIStyle.style_label(val_lbl, _fonts.get("inter"), 22, val_col, false)
	hbox.add_child(val_lbl)

	var ar_lbl := Label.new()
	ar_lbl.text = ar_text
	UIStyle.style_label(ar_lbl, _fonts.get("cairo"), 20, UIStyle.CREAM if sb != _sb_badge_gold else UIStyle.INK, true)
	hbox.add_child(ar_lbl)

	return pill
