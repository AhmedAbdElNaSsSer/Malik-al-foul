extends Control

## Modal drawer for Next Stage transform, Player, Station, Menu, Helper, and Decor upgrades.
## Styled with tin-plaque palette, RTL Arabic labels, Latin Inter digits, and CoinIcon on every price.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const StageProgress := preload("res://scripts/ui/stage_progress.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")
const LockIcon := preload("res://scripts/ui/lock_icon.gd")
const SmoothScrollScript := preload("res://scripts/ui/smooth_scroll_container.gd")

const TAB_PLAYER := "player"
const TAB_STATIONS := "stations"
const TAB_MENU := "menu"
const TAB_HELPERS := "helpers"
const TAB_DECOR := "decor"

const MENU_ORDER := [
	"foul_oil",
	"shakshuka_menu",
	"ghee_foul_menu",
	"stuffed_taameya_menu",
	"pastrami_menu",
	"vip_lounge",
	"royal_menu",
	"nile_terrace",
	"flagship_crown",
]

const MENU_FALLBACK_LABELS := {
	"foul_oil": "زيت حار",
	"shakshuka_menu": "شكشوكة",
	"ghee_foul_menu": "سمنة بلدي",
	"stuffed_taameya_menu": "طعمية محشية",
	"pastrami_menu": "فول بالبسطرمة",
	"vip_lounge": "ركن كبار الزوار",
	"royal_menu": "القائمة الملكية",
	"nile_terrace": "تراس النيل",
	"flagship_crown": "افتتاح السلسلة",
}

const MENU_DESCRIPTIONS := {
	"foul_oil": "خلطة زيت حار ترفع أسعار البيع",
	"shakshuka_menu": "إضافة شكشوكة للمنيو ترفع الدخل",
	"ghee_foul_menu": "فول بالسمنة البلدي يرفع الأسعار",
	"stuffed_taameya_menu": "طعمية محشية فاخرة ترفع الأسعار",
	"pastrami_menu": "فول بالبسطرمة يرفع أسعار المنيو",
	"vip_lounge": "ركن خاص لكبار الزوار يرفع الدخل",
	"royal_menu": "قائمة ملكية خاصة ترفع الأسعار",
	"nile_terrace": "تراس مطل على النيل يرفع الدخل",
	"flagship_crown": "تتويج سلسلة ملك الفول",
}

const STATION_ORDER := [
	"bakery", "taameya", "assembly", "counter", "tables",
	"potato", "egg", "pickles", "platter", "delivery"
]

const HELPER_ORDER := [
	"shop_boy", "server", "conveyor", "waiter", "delivery_rider",
	"manager_bakery", "manager_cart", "manager_kitchen",
	"branch_manager_7", "branch_manager_8", "branch_manager_9", "branch_manager_10"
]

const DECOR_ORDER := ["lights", "plants", "banners", "lanterns"]

const PLAYER_FALLBACK_LABELS := {
	"capacity": "سعة أكبر",
	"speed": "سرعة أكبر",
	"bakery_speed": "فرن أسرع",
	"production_speed": "تحضير أسرع",
	"collect_radius": "نطاق الجمع",
	"more_customers": "زباين أكتر",
	"tool_power": "قوة الأدوات",
}

const PLAYER_DESCRIPTIONS := {
	"capacity": "زيادة عدد الساندوتشات والخامات المحمولة",
	"speed": "زيادة سرعة حركة البيّاع داخل المحل",
	"bakery_speed": "تسريع خبز العيش في الفرن",
	"production_speed": "تسريع القلي وتحضير الساندوتشات",
	"collect_radius": "توسيع نطاق التقاط النقود تلقائياً",
	"more_customers": "زيادة سرعة قدوم الزباين وعددهم بالمحل",
	"tool_power": "زيادة كفاءة وسرعة التفاعل مع المحطات",
}

const STATION_FALLBACK_LABELS := {
	"bakery": "فرن العيش",
	"taameya": "طاسة الطعمية",
	"assembly": "ترابيزة التحضير",
	"counter": "الكاونتر",
	"tables": "الترابيزات",
	"potato": "قلاية البطاطس",
	"egg": "محطة البيض",
	"pickles": "ركن المخلل",
	"platter": "أطباق عائلية",
	"delivery": "الدليفري",
}

const AXIS_LABELS := {
	"speed": "سرعة",
	"capacity": "سعة",
	"quality": "جودة",
}

const HELPER_FALLBACK_LABELS := {
	"shop_boy": "صبي المحل",
	"server": "عامل التقديم",
	"conveyor": "سير متحرك",
	"waiter": "جرسون",
	"delivery_rider": "الدليفري",
	"manager_bakery": "معلم الفرن",
	"manager_cart": "معلم القدرة",
	"manager_kitchen": "معلم المطبخ",
	"branch_manager_7": "مدير وسط البلد",
	"branch_manager_8": "مدير مصر الجديدة",
	"branch_manager_9": "مدير المعادي",
	"branch_manager_10": "مدير المقر",
}

const DECOR_FALLBACK_LABELS := {
	"lights": "أضواء وزينة",
	"plants": "زرع وأشجار",
	"banners": "لافتات وقماش",
	"lanterns": "فوانيس القاهرة",
}

signal closed()

var _fonts: Dictionary = {}
var _active_tab: String = TAB_PLAYER
var _tab_buttons: Dictionary = {}
var _tab_labels: Dictionary = {}
var _scroll: SmoothScrollScript
var _list_box: VBoxContainer
var _decor_banner_lbl: Label
var _scroll_restore_token: int = 0
var _stage_card: PanelContainer
var _stage_title_lbl: Label
var _stage_sub_lbl: Label
var _stage_buy_widgets: Dictionary = {}
var _required_row := HBoxContainer.new()
var _required_buttons := {}
var _refresh_callbacks: Array[Callable] = []
var _unlocked_seen: Dictionary = {}
var _pending_focus_helper_id: String = ""

var _sb_tab_active: StyleBoxFlat
var _sb_tab_idle: StyleBoxFlat
var _sb_tab_pressed: StyleBoxFlat
var _sb_card: StyleBoxFlat
var _sb_stage_card: StyleBoxFlat
var _sb_btn_gold: StyleBoxFlat
var _sb_btn_gold_pressed: StyleBoxFlat
var _sb_btn_grey: StyleBoxFlat
var _sb_btn_owned: StyleBoxFlat
var _sb_badge_dark: StyleBoxFlat
var _sb_badge_locked: StyleBoxFlat


func _ready() -> void:
	visible = false
	add_to_group("ui_modal")
	_fonts = UIStyle.get_fonts()
	_init_styleboxes()
	_build_ui()
	_connect_game_signals()
	visibility_changed.connect(_on_visibility_changed)
	_sync_seen_unlocks_initial()
	_rebuild_list()


func open_drawer(tab_id: String = "") -> void:
	var tab_changed: bool = (not tab_id.is_empty()) and (tab_id != _active_tab)
	if not tab_id.is_empty():
		_active_tab = tab_id
	if not visible:
		visible = true
	else:
		_update_tab_styles()
		_rebuild_list(tab_changed)


func open(tab_id: String = "") -> void:
	open_drawer(tab_id)


func close_drawer() -> void:
	if not visible:
		return
	visible = false
	closed.emit()
	_focus_pending_helper_if_any()


func close() -> void:
	close_drawer()


func _on_visibility_changed() -> void:
	if visible:
		_update_tab_styles()
		_rebuild_list(true)


func _init_styleboxes() -> void:
	_sb_tab_active = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 16, 3, 0, 3)
	_sb_tab_idle = UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 16, 3, 0, 2)
	_sb_tab_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 16, 3, 0, 1)

	_sb_card = UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 3, 2, 4)
	_sb_stage_card = UIStyle.make_plaque_style(Color("#EADBC0"), UIStyle.DARK_GREEN, 20, 3, 2, 4)

	_sb_btn_gold = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 16, 3, 0, 4)
	_sb_btn_gold_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 16, 3, 0, 1)
	_sb_btn_grey = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 16, 3, 0, 3)
	_sb_btn_owned = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.CREAM, 16, 3, 0, 2)

	_sb_badge_dark = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 12, 2, 0, 0)
	_sb_badge_locked = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 12, 2, 0, 0)


func _build_ui() -> void:
	var shell := UIStyle.build_modal_shell(self, "الترقيات", _fonts, close_drawer)
	var dim: ColorRect = shell["dim"]
	dim.gui_input.connect(_on_dim_gui_input)

	var content_box: VBoxContainer = shell["content_box"]

	_build_next_stage_card(content_box)

	# 5 tab buttons
	var tab_row := HBoxContainer.new()
	tab_row.add_theme_constant_override("separation", 8)
	content_box.add_child(tab_row)

	var tabs := [
		[TAB_PLAYER, "اللاعب"],
		[TAB_STATIONS, "المحطات"],
		[TAB_MENU, "المنيو"],
		[TAB_HELPERS, "المساعدين"],
		[TAB_DECOR, "ديكور"],
	]
	for t in tabs:
		var t_id: String = t[0]
		var t_label: String = t[1]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 68.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			_active_tab = t_id
			_update_tab_styles()
			_rebuild_list(true)
		)
		tab_row.add_child(btn)

		var lbl := Label.new()
		lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = t_label
		UIStyle.style_label(lbl, _fonts.get("cairo"), 24, UIStyle.INK, true)
		btn.add_child(lbl)

		_tab_buttons[t_id] = btn
		_tab_labels[t_id] = lbl

	# Scroll list
	_scroll = SmoothScrollScript.new()
	_scroll.name = "UpgradesScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0.0, 480.0)
	content_box.add_child(_scroll)

	_list_box = VBoxContainer.new()
	_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_list_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_list_box.add_theme_constant_override("separation", 14)
	_scroll.add_child(_list_box)

	_update_tab_styles()


func _connect_game_signals() -> void:
	Game.cash_changed.connect(_on_cash_changed)
	Game.upgrade_changed.connect(_on_any_progression_changed)
	Game.station_upgraded.connect(_on_station_changed)
	Game.helper_unlocked.connect(_on_any_progression_changed)
	Game.decor_unlocked.connect(_on_decor_changed)
	Game.stage_changed.connect(_on_stage_changed)
	Game.pad_completed.connect(_on_any_progression_changed)
	Game.daily_goals_updated.connect(_on_daily_updated)


func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			close_drawer()


func _on_cash_changed(_total: int) -> void:
	if not visible:
		return
	_refresh_next_stage_card()
	for cb in _refresh_callbacks:
		if cb.is_valid():
			cb.call()


func _on_any_progression_changed(_a = null, _b = null) -> void:
	if visible:
		_rebuild_list()


func _on_station_changed(_st: String, _axis: String, _lvl: int) -> void:
	if visible:
		_rebuild_list()


func _on_decor_changed(_stage: int, _decor: String) -> void:
	if visible:
		_rebuild_list()


func _on_stage_changed(stage_num: int, _name: String, _is_transform: bool) -> void:
	if stage_num == 1 and Game.get_player_level() == 1:
		_sync_seen_unlocks_initial()
	if visible:
		_rebuild_list()


func _on_daily_updated() -> void:
	if visible and _active_tab == TAB_DECOR:
		_rebuild_list()


func _update_tab_styles() -> void:
	for t_id in _tab_buttons.keys():
		var btn: Button = _tab_buttons[t_id]
		var lbl: Label = _tab_labels[t_id]
		var active: bool = (t_id == _active_tab)
		UIStyle.apply_button_styles(btn, _sb_tab_active if active else _sb_tab_idle, _sb_tab_pressed)
		lbl.add_theme_color_override("font_color", UIStyle.INK)


func _rebuild_list(reset_scroll_pos: bool = false) -> void:
	_refresh_next_stage_card()
	_scroll_restore_token += 1
	var restore_token: int = _scroll_restore_token
	var prev_scroll_y: float = _scroll.get_scroll_y() if (_scroll != null and not reset_scroll_pos) else 0.0
	_refresh_callbacks.clear()
	_decor_banner_lbl = null
	for child in _list_box.get_children():
		_list_box.remove_child(child)
		child.queue_free()

	match _active_tab:
		TAB_PLAYER:
			_build_player_tab()
		TAB_STATIONS:
			_build_stations_tab()
		TAB_MENU:
			_build_menu_tab()
		TAB_HELPERS:
			_build_helpers_tab()
		TAB_DECOR:
			_build_decor_tab()

	_apply_scroll_mouse_filters(_list_box)
	if _scroll != null:
		if reset_scroll_pos:
			_scroll.reset_scroll()
		else:
			call_deferred("_restore_scroll_y_if_current", restore_token, prev_scroll_y)


func _restore_scroll_y_if_current(token: int, scroll_y: float) -> void:
	if token == _scroll_restore_token and _scroll != null:
		_scroll.set_scroll_y(scroll_y)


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


func _build_player_tab() -> void:
	var track_ids := ["capacity", "bakery_speed", "production_speed", "speed", "collect_radius", "more_customers", "tool_power"]
	for up_id in track_ids:
		var cfg: Dictionary = Game._upgrades_cfg.get(up_id, {})
		var title_ar: String = str(cfg.get("label", PLAYER_FALLBACK_LABELS.get(up_id, up_id)))
		var desc_ar: String = str(PLAYER_DESCRIPTIONS.get(up_id, ""))
		var req_level: int = Game.get_upgrade_unlock_level(up_id)
		var unlocked: bool = Game.is_upgrade_unlocked_for_level(up_id)

		var card := _make_card_panel()
		_list_box.add_child(card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		card.add_child(_wrap_card_margin(hbox))

		if not unlocked:
			hbox.add_child(_make_lock_pill(req_level))
		else:
			var buy_widgets := _make_price_button(Vector2(210.0, 78.0))
			var buy_btn: Button = buy_widgets["button"]
			buy_btn.pressed.connect(func() -> void:
				if _scroll != null and _scroll.should_ignore_button_press():
					return
				Game.buy_upgrade(up_id)
			)
			hbox.add_child(buy_btn)

			var lv_badge := _make_level_badge()
			hbox.add_child(lv_badge["panel"])

			var updater := func() -> void:
				var lvl: int = Game.upgrade_level(up_id)
				var maxed: bool = Game.is_upgrade_maxed(up_id)
				var cost: int = Game.upgrade_cost(up_id)
				var affordable: bool = (not maxed) and (Game.cash >= cost)
				(lv_badge["label"] as Label).text = "Lv %s" % Game.format_number(lvl)
				_update_price_button(buy_widgets, maxed, affordable, cost)
			updater.call()
			_refresh_callbacks.append(updater)
			_trigger_unlock_feedback_if_new(card, "player:" + up_id, req_level)

		var info_box := VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_box.alignment = BoxContainer.ALIGNMENT_CENTER
		info_box.add_theme_constant_override("separation", 2)
		hbox.add_child(info_box)

		var title_lbl := Label.new()
		title_lbl.text = title_ar
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIStyle.style_label(title_lbl, _fonts.get("cairo"), 30, UIStyle.INK if unlocked else UIStyle.GREY_INK, true)
		info_box.add_child(title_lbl)

		if not desc_ar.is_empty():
			var desc_lbl := Label.new()
			desc_lbl.text = desc_ar
			desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			UIStyle.style_label(desc_lbl, _fonts.get("cairo"), 20, UIStyle.GREY_INK, true)
			info_box.add_child(desc_lbl)


func _build_stations_tab() -> void:
	for st_id in STATION_ORDER:
		var st_cfg: Dictionary = Game._stations_cfg.get(st_id, {})
		var st_label: String = str(st_cfg.get("label", STATION_FALLBACK_LABELS.get(st_id, st_id)))
		var req_level: int = Game.get_station_unlock_level(st_id)
		var level_ok: bool = Game.is_station_unlocked_for_level(st_id)
		var station_open: bool = level_ok and Game.is_station_unlocked(st_id)

		var card := _make_card_panel()
		_list_box.add_child(card)

		if not level_ok or not station_open:
			var hbox := HBoxContainer.new()
			hbox.add_theme_constant_override("separation", 14)
			card.add_child(_wrap_card_margin(hbox))

			if not level_ok:
				hbox.add_child(_make_lock_pill(req_level))
				var name_lbl := Label.new()
				name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
				name_lbl.text = st_label
				UIStyle.style_label(name_lbl, _fonts.get("cairo"), 30, UIStyle.GREY_INK, true)
				hbox.add_child(name_lbl)
			else:
				var unlock_widgets := _make_price_button(Vector2(210.0, 78.0))
				var unlock_btn: Button = unlock_widgets["button"]
				unlock_btn.name = "UnlockStation_%s" % st_id
				unlock_btn.pressed.connect(func() -> void:
					if _scroll != null and _scroll.should_ignore_button_press():
						return
					Game.buy_station_unlock(st_id)
				)
				hbox.add_child(unlock_btn)

				var unlock_updater := func() -> void:
					var cost: int = Game.get_station_unlock_cost(st_id)
					var pid: String = Game.get_station_unlock_pad_id(st_id)
					var gate_ok: bool = pid.is_empty() or Game.is_pad_soft_gate_met(pid)
					var affordable: bool = gate_ok and Game.cash >= cost
					_update_price_button(unlock_widgets, false, affordable, cost)
				unlock_updater.call()
				_refresh_callbacks.append(unlock_updater)

				var info_box := VBoxContainer.new()
				info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				info_box.alignment = BoxContainer.ALIGNMENT_CENTER
				info_box.add_theme_constant_override("separation", 2)
				hbox.add_child(info_box)

				var name_lbl := Label.new()
				name_lbl.text = st_label
				name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				UIStyle.style_label(name_lbl, _fonts.get("cairo"), 30, UIStyle.INK, true)
				info_box.add_child(name_lbl)

				var sub_lbl := Label.new()
				sub_lbl.text = "فتح المحطة"
				sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
				UIStyle.style_label(sub_lbl, _fonts.get("cairo"), 20, UIStyle.GREY_INK, true)
				info_box.add_child(sub_lbl)
			continue

		_trigger_unlock_feedback_if_new(card, "station:" + st_id, req_level)

		var vbox := VBoxContainer.new()
		vbox.add_theme_constant_override("separation", 12)
		card.add_child(_wrap_card_margin(vbox))

		var top_row := HBoxContainer.new()
		top_row.add_theme_constant_override("separation", 12)
		vbox.add_child(top_row)

		var tier_box := HBoxContainer.new()
		tier_box.add_theme_constant_override("separation", 6)
		top_row.add_child(tier_box)

		var tier_num_lbl := Label.new()
		tier_num_lbl.text = Game.format_number(Game.get_station_visual_tier(st_id))
		UIStyle.style_label(tier_num_lbl, _fonts.get("inter"), 22, UIStyle.DARK_GREEN, false)
		tier_box.add_child(tier_num_lbl)

		var tier_ar_lbl := Label.new()
		tier_ar_lbl.text = "المستوى"
		UIStyle.style_label(tier_ar_lbl, _fonts.get("cairo"), 22, UIStyle.DARK_GREEN, true)
		tier_box.add_child(tier_ar_lbl)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		name_lbl.text = st_label
		UIStyle.style_label(name_lbl, _fonts.get("cairo"), 30, UIStyle.INK, true)
		top_row.add_child(name_lbl)

		var axes_row := HBoxContainer.new()
		axes_row.add_theme_constant_override("separation", 10)
		vbox.add_child(axes_row)

		for axis in ["quality", "capacity", "speed"]:
			var axis_btn := Button.new()
			axis_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			axis_btn.custom_minimum_size = Vector2(0.0, 108.0)
			axis_btn.focus_mode = Control.FOCUS_NONE
			axis_btn.pressed.connect(func() -> void:
				if _scroll != null and _scroll.should_ignore_button_press():
					return
				Game.buy_station_upgrade(st_id, axis)
			)
			axes_row.add_child(axis_btn)

			var axis_margin := MarginContainer.new()
			axis_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			axis_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			axis_margin.add_theme_constant_override("margin_left", 8)
			axis_margin.add_theme_constant_override("margin_top", 8)
			axis_margin.add_theme_constant_override("margin_right", 8)
			axis_margin.add_theme_constant_override("margin_bottom", 8)
			axis_btn.add_child(axis_margin)

			var axis_vbox := VBoxContainer.new()
			axis_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			axis_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
			axis_vbox.add_theme_constant_override("separation", 2)
			axis_margin.add_child(axis_vbox)

			var top_axis := HBoxContainer.new()
			top_axis.mouse_filter = Control.MOUSE_FILTER_IGNORE
			top_axis.alignment = BoxContainer.ALIGNMENT_CENTER
			top_axis.add_theme_constant_override("separation", 8)
			axis_vbox.add_child(top_axis)

			var ax_lv_lbl := Label.new()
			ax_lv_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIStyle.style_label(ax_lv_lbl, _fonts.get("inter"), 20, UIStyle.DARK_GREEN, false)
			top_axis.add_child(ax_lv_lbl)

			var ax_name_lbl := Label.new()
			ax_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			ax_name_lbl.text = str(AXIS_LABELS.get(axis, axis))
			UIStyle.style_label(ax_name_lbl, _fonts.get("cairo"), 24, UIStyle.INK, true)
			top_axis.add_child(ax_name_lbl)

			var price_row := HBoxContainer.new()
			price_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			price_row.alignment = BoxContainer.ALIGNMENT_CENTER
			price_row.add_theme_constant_override("separation", 6)
			axis_vbox.add_child(price_row)

			var coin := CoinIcon.new()
			coin.custom_minimum_size = Vector2(26.0, 26.0)
			coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			price_row.add_child(coin)

			var price_lbl := Label.new()
			price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			UIStyle.style_label(price_lbl, _fonts.get("inter"), 24, UIStyle.INK, false)
			price_row.add_child(price_lbl)

			var updater := func() -> void:
				var lvl: int = Game.station_level(st_id, axis)
				var maxed: bool = Game.is_station_upgrade_maxed(st_id, axis)
				var cost: int = Game.station_upgrade_cost(st_id, axis)
				var affordable: bool = (not maxed) and (Game.cash >= cost)
				ax_lv_lbl.text = "Lv %s" % Game.format_number(lvl)
				price_lbl.text = "MAX" if maxed else Game.format_number(cost)
				coin.visible = not maxed
				coin.affordable = affordable
				axis_btn.disabled = maxed or not affordable
				UIStyle.apply_button_styles(
					axis_btn,
					_sb_btn_gold if affordable else _sb_btn_grey,
					_sb_btn_gold_pressed if affordable else _sb_btn_grey,
					_sb_btn_grey
				)
				var col: Color = UIStyle.INK if affordable else UIStyle.GREY_INK
				ax_name_lbl.add_theme_color_override("font_color", col)
				price_lbl.add_theme_color_override("font_color", col)
				ax_lv_lbl.add_theme_color_override("font_color", UIStyle.DARK_GREEN if affordable else UIStyle.GREY_INK)
			updater.call()
			_refresh_callbacks.append(updater)


func _build_helpers_tab() -> void:
	for h_id in HELPER_ORDER:
		var cfg: Dictionary = Game._helpers_cfg.get(h_id, {})
		if cfg.is_empty():
			continue
		var req_level: int = Game.get_helper_unlock_level(h_id)
		var h_label: String = str(cfg.get("label", HELPER_FALLBACK_LABELS.get(h_id, h_id)))
		var h_role: String = str(cfg.get("role", ""))
		if Game.current_stage == 3 and h_id == "server":
			h_role = "بيقدّم الطلبات أسرع ويشيل ساندوتشات أكتر"
		var max_lvl: int = int(cfg.get("max_level", 5))
		var unlocked: bool = Game.is_helper_unlocked_for_level(h_id)

		var card := _make_card_panel()
		_list_box.add_child(card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		card.add_child(_wrap_card_margin(hbox))

		if not unlocked:
			hbox.add_child(_make_lock_pill(req_level))
		else:
			var buy_widgets := _make_price_button(Vector2(210.0, 78.0))
			var buy_btn: Button = buy_widgets["button"]
			buy_btn.pressed.connect(func() -> void:
				if _scroll != null and _scroll.should_ignore_button_press():
					return
				var was_unowned := Game.helper_level(h_id) == 0
				if Game.buy_helper_upgrade(h_id) and was_unowned:
					_pending_focus_helper_id = h_id
			)
			hbox.add_child(buy_btn)

			var lv_badge := _make_level_badge()
			hbox.add_child(lv_badge["panel"])

			var updater := func() -> void:
				var lvl: int = Game.helper_level(h_id)
				var maxed: bool = Game.is_helper_maxed(h_id)
				var cost: int = Game.helper_upgrade_cost(h_id)
				var affordable: bool = (not maxed) and (Game.cash >= cost)
				(lv_badge["label"] as Label).text = "Lv %s/%s" % [Game.format_number(lvl), Game.format_number(max_lvl)]
				_update_price_button(buy_widgets, maxed, affordable, cost)
			updater.call()
			_refresh_callbacks.append(updater)
			_trigger_unlock_feedback_if_new(card, "helper:" + h_id, req_level)

		var info_box := VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_box.alignment = BoxContainer.ALIGNMENT_CENTER
		info_box.add_theme_constant_override("separation", 2)
		hbox.add_child(info_box)

		var title_lbl := Label.new()
		title_lbl.text = h_label
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIStyle.style_label(title_lbl, _fonts.get("cairo"), 30, UIStyle.INK if unlocked else UIStyle.GREY_INK, true)
		info_box.add_child(title_lbl)

		if not h_role.is_empty():
			var role_lbl := Label.new()
			role_lbl.text = h_role
			role_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			role_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			UIStyle.style_label(role_lbl, _fonts.get("cairo"), 20, UIStyle.GREY_INK, true)
			info_box.add_child(role_lbl)


func _build_decor_tab() -> void:
	var stage_num: int = Game.current_stage

	var top_pill := PanelContainer.new()
	top_pill.add_theme_stylebox_override("panel", _sb_badge_dark)
	_list_box.add_child(top_pill)

	var top_margin := MarginContainer.new()
	top_margin.add_theme_constant_override("margin_left", 18)
	top_margin.add_theme_constant_override("margin_top", 12)
	top_margin.add_theme_constant_override("margin_right", 18)
	top_margin.add_theme_constant_override("margin_bottom", 12)
	top_pill.add_child(top_margin)

	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 16)
	top_margin.add_child(top_hbox)

	var tok_box := HBoxContainer.new()
	tok_box.add_theme_constant_override("separation", 6)
	top_hbox.add_child(tok_box)

	var token_lbl := Label.new()
	UIStyle.style_label(token_lbl, _fonts.get("inter"), 26, UIStyle.SIGN_YELLOW, false)
	tok_box.add_child(token_lbl)

	var token_title_lbl := Label.new()
	token_title_lbl.text = "رموز:"
	UIStyle.style_label(token_title_lbl, _fonts.get("cairo"), 24, UIStyle.SIGN_YELLOW, true)
	tok_box.add_child(token_title_lbl)

	var bonus_pct: int = int(round((Game.get_decor_bonus_mult() - 1.0) * 100.0))
	var bonus_num_lbl := Label.new()
	bonus_num_lbl.text = "+%s%%" % Game.format_number(bonus_pct)
	UIStyle.style_label(bonus_num_lbl, _fonts.get("inter"), 24, UIStyle.SIGN_YELLOW, false)
	top_hbox.add_child(bonus_num_lbl)

	var banner_lbl := Label.new()
	banner_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	banner_lbl.text = "ديكور %s" % Game.get_stage_name()
	UIStyle.style_label(banner_lbl, _fonts.get("cairo"), 24, UIStyle.CREAM, true)
	top_hbox.add_child(banner_lbl)
	_decor_banner_lbl = banner_lbl

	var update_tokens := func() -> void:
		token_lbl.text = Game.format_number(Game.decor_tokens)
	update_tokens.call()
	_refresh_callbacks.append(update_tokens)

	for d_id in DECOR_ORDER:
		var cfg: Dictionary = Game._decor_cfg.get(d_id, {})
		if cfg.is_empty():
			continue
		var d_label: String = str(cfg.get("label", DECOR_FALLBACK_LABELS.get(d_id, d_id)))
		var cash_cost: int = int(cfg.get("cash_cost", 100)) * stage_num
		var token_cost: int = int(cfg.get("token_cost", 1))
		var bonus: int = int(round(float(cfg.get("bonus", 0.02)) * 100.0))
		var req_level: int = Game.get_decor_unlock_level(d_id)
		var level_ok: bool = Game.is_decor_unlocked_for_level(d_id)

		var card := _make_card_panel()
		_list_box.add_child(card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		card.add_child(_wrap_card_margin(hbox))

		var owned: bool = Game.is_decor_unlocked(stage_num, d_id)
		if not level_ok:
			hbox.add_child(_make_lock_pill(req_level))
		elif owned:
			var owned_pill := PanelContainer.new()
			owned_pill.custom_minimum_size = Vector2(210.0, 74.0)
			owned_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			owned_pill.add_theme_stylebox_override("panel", _sb_btn_owned)
			hbox.add_child(owned_pill)

			var owned_lbl := Label.new()
			owned_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			owned_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			owned_lbl.text = "مفعل"
			UIStyle.style_label(owned_lbl, _fonts.get("cairo"), 26, UIStyle.CREAM, true)
			owned_pill.add_child(owned_lbl)
		else:
			var buy_btn := Button.new()
			buy_btn.custom_minimum_size = Vector2(230.0, 82.0)
			buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			buy_btn.focus_mode = Control.FOCUS_NONE
			buy_btn.pressed.connect(func() -> void:
				if _scroll != null and _scroll.should_ignore_button_press():
					return
				Game.buy_decor(stage_num, d_id)
			)
			hbox.add_child(buy_btn)

			var btn_vbox := VBoxContainer.new()
			btn_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			btn_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
			btn_vbox.add_theme_constant_override("separation", 2)
			buy_btn.add_child(btn_vbox)

			var cash_row := HBoxContainer.new()
			cash_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cash_row.alignment = BoxContainer.ALIGNMENT_CENTER
			cash_row.add_theme_constant_override("separation", 6)
			btn_vbox.add_child(cash_row)

			var coin := CoinIcon.new()
			coin.custom_minimum_size = Vector2(26.0, 26.0)
			coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cash_row.add_child(coin)

			var cash_lbl := Label.new()
			cash_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			cash_lbl.text = Game.format_number(cash_cost)
			UIStyle.style_label(cash_lbl, _fonts.get("inter"), 24, UIStyle.INK, false)
			cash_row.add_child(cash_lbl)

			var tok_row := HBoxContainer.new()
			tok_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tok_row.alignment = BoxContainer.ALIGNMENT_CENTER
			tok_row.add_theme_constant_override("separation", 4)
			btn_vbox.add_child(tok_row)

			var tok_num_lbl := Label.new()
			tok_num_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tok_num_lbl.text = Game.format_number(token_cost)
			UIStyle.style_label(tok_num_lbl, _fonts.get("inter"), 18, UIStyle.DARK_GREEN, false)
			tok_row.add_child(tok_num_lbl)

			var tok_ar_lbl := Label.new()
			tok_ar_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tok_ar_lbl.text = "رمز"
			UIStyle.style_label(tok_ar_lbl, _fonts.get("cairo"), 18, UIStyle.DARK_GREEN, true)
			tok_row.add_child(tok_ar_lbl)

			var updater := func() -> void:
				var can_buy: bool = (Game.cash >= cash_cost) and (Game.decor_tokens >= token_cost)
				buy_btn.disabled = not can_buy
				coin.affordable = can_buy
				UIStyle.apply_button_styles(
					buy_btn,
					_sb_btn_gold if can_buy else _sb_btn_grey,
					_sb_btn_gold_pressed if can_buy else _sb_btn_grey,
					_sb_btn_grey
				)
				var col: Color = UIStyle.INK if can_buy else UIStyle.GREY_INK
				cash_lbl.add_theme_color_override("font_color", col)
				var tcol: Color = UIStyle.DARK_GREEN if can_buy else UIStyle.GREY_INK
				tok_num_lbl.add_theme_color_override("font_color", tcol)
				tok_ar_lbl.add_theme_color_override("font_color", tcol)
			updater.call()
			_refresh_callbacks.append(updater)
			_trigger_unlock_feedback_if_new(card, "decor:" + d_id, req_level)

		var bonus_pill := PanelContainer.new()
		bonus_pill.custom_minimum_size = Vector2(92.0, 52.0)
		bonus_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bonus_pill.add_theme_stylebox_override("panel", _sb_badge_dark if level_ok else _sb_badge_locked)
		hbox.add_child(bonus_pill)

		var bonus_lbl := Label.new()
		bonus_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bonus_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bonus_lbl.text = "+%s%%" % Game.format_number(bonus)
		UIStyle.style_label(bonus_lbl, _fonts.get("inter"), 24, UIStyle.SIGN_YELLOW if level_ok else UIStyle.GREY_INK, false)
		bonus_pill.add_child(bonus_lbl)

		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_lbl.text = d_label
		UIStyle.style_label(title_lbl, _fonts.get("cairo"), 30, UIStyle.INK if level_ok else UIStyle.GREY_INK, true)
		hbox.add_child(title_lbl)


func _make_lock_pill(req_level: int) -> PanelContainer:
	var lock_pill := PanelContainer.new()
	lock_pill.name = "LockPill"
	lock_pill.custom_minimum_size = Vector2(246.0, 74.0)
	lock_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lock_pill.add_theme_stylebox_override("panel", _sb_badge_locked)

	var lock_margin := MarginContainer.new()
	lock_margin.add_theme_constant_override("margin_left", 12)
	lock_margin.add_theme_constant_override("margin_top", 8)
	lock_margin.add_theme_constant_override("margin_right", 12)
	lock_margin.add_theme_constant_override("margin_bottom", 8)
	lock_pill.add_child(lock_margin)

	var lock_hbox := HBoxContainer.new()
	lock_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	lock_hbox.add_theme_constant_override("separation", 8)
	lock_margin.add_child(lock_hbox)

	var icon := LockIcon.new()
	icon.name = "LockIcon"
	icon.custom_minimum_size = Vector2(26.0, 26.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lock_hbox.add_child(icon)

	var lock_lbl := Label.new()
	lock_lbl.name = "UnlockLevelLabel"
	lock_lbl.text = "يفتح في لفل %s" % Game.format_number(req_level)
	UIStyle.style_label(lock_lbl, _fonts.get("cairo"), 22, UIStyle.GREY_INK, true)
	lock_hbox.add_child(lock_lbl)

	return lock_pill


func _build_next_stage_card(parent: VBoxContainer) -> void:
	_stage_card = PanelContainer.new()
	_stage_card.name = "NextStageCard"
	_stage_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_card.add_theme_stylebox_override("panel", _sb_stage_card)
	parent.add_child(_stage_card)

	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", 10)
	_stage_card.add_child(_wrap_card_margin(body))
	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	body.add_child(hbox)

	_stage_buy_widgets = _make_price_button(Vector2(210.0, 76.0))
	var buy_btn: Button = _stage_buy_widgets["button"]
	buy_btn.name = "NextStageButton"
	buy_btn.pressed.connect(func() -> void:
		if Game.buy_stage_transform():
			close_drawer()
	)
	hbox.add_child(buy_btn)

	var info_box := VBoxContainer.new()
	info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_box.alignment = BoxContainer.ALIGNMENT_CENTER
	info_box.add_theme_constant_override("separation", 2)
	hbox.add_child(info_box)

	_stage_title_lbl = Label.new()
	_stage_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIStyle.style_label(_stage_title_lbl, _fonts.get("cairo"), 28, UIStyle.INK, true)
	info_box.add_child(_stage_title_lbl)

	_stage_sub_lbl = Label.new()
	_stage_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	UIStyle.style_label(_stage_sub_lbl, _fonts.get("cairo"), 20, UIStyle.DARK_GREEN, true)
	info_box.add_child(_stage_sub_lbl)
	body.add_child(StageProgress.new())
	_required_row.layout_direction = Control.LAYOUT_DIRECTION_RTL
	_required_row.add_theme_constant_override("separation", 20)
	body.add_child(_required_row)


func _refresh_stage_upgrades(pid: String) -> void:
	var ids := Game.get_transform_requirements(pid)
	_required_row.visible = not ids.is_empty()
	if ids.is_empty():
		return
	_stage_sub_lbl.text = "كمّل الترقيات دي عشان تفتح المحل" if not Game.is_pad_soft_gate_met(pid) else "جاهز تفتح محل الحي"
	for id in ids:
		if not _required_buttons.has(id):
			var column := VBoxContainer.new()
			column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_required_row.add_child(column)
			var title := Label.new()
			title.text = Game.get_pad_label(id)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			UIStyle.style_label(title, _fonts.cairo, 26, UIStyle.INK, true)
			column.add_child(title)
			var widgets := _make_price_button(Vector2(180, 68))
			var button: Button = widgets.button
			button.name = "BuyStage_" + id
			button.pressed.connect(Game.buy_stage_upgrade.bind(id))
			column.add_child(button)
			_required_buttons[id] = widgets
		var buy: Dictionary = _required_buttons[id]
		var done := Game.is_stage_upgrade_done(id)
		var cost := Game.get_pad_remaining_cost(id)
		_update_price_button(buy, done, not done and Game.cash >= cost, cost)
		if done:
			UIStyle.style_label(buy.label, _fonts.cairo, 26, UIStyle.DARK_GREEN, true)
			buy.label.text = "تمت"
		else:
			UIStyle.style_label(buy.label, _fonts.inter, 26, UIStyle.INK if Game.cash >= cost else UIStyle.GREY_INK)


func _refresh_next_stage_card() -> void:
	if _stage_card == null:
		return
	var pid := Game.get_pending_stage_transform()
	if pid.is_empty():
		_stage_card.visible = false
		return
	_stage_card.visible = true
	var pad_cfg: Dictionary = Game._pads_cfg.get(pid, {})
	var next_stage: int = int(pad_cfg.get("next_stage", Game.current_stage + 1))
	var stage_label: String = Game.get_pad_label(pid)
	if stage_label.is_empty():
		stage_label = str(Game.get_stage_config(next_stage).get("name", ""))
	_stage_title_lbl.text = "المرحلة الجاية: %s" % stage_label
	_stage_sub_lbl.text = "فتح المرحلة %s وتطوير المحل" % Game.format_number(next_stage)
	_refresh_stage_upgrades(pid)
	var cost: int = Game.get_pad_remaining_cost(pid)
	var affordable: bool = Game.is_pad_soft_gate_met(pid) and (Game.cash >= cost)
	_update_price_button(_stage_buy_widgets, false, affordable, cost)


func _build_menu_tab() -> void:
	for up_id in MENU_ORDER:
		var cfg: Dictionary = Game._upgrades_cfg.get(up_id, {})
		if cfg.is_empty():
			continue
		var title_ar: String = str(cfg.get("label", MENU_FALLBACK_LABELS.get(up_id, up_id)))
		var bonus_pct: int = int(round(float(cfg.get("price_bonus", 0.0)) * 100.0))
		var base_desc: String = str(MENU_DESCRIPTIONS.get(up_id, ""))
		var desc_ar: String = "%s (+%s%% لكل مستوى)" % [base_desc, Game.format_number(bonus_pct)] if bonus_pct > 0 else base_desc
		var req_level: int = Game.get_upgrade_unlock_level(up_id)
		var max_lvl: int = int(cfg.get("max_level", 5))
		var unlocked: bool = Game.is_upgrade_unlocked_for_level(up_id)

		var card := _make_card_panel()
		_list_box.add_child(card)

		var hbox := HBoxContainer.new()
		hbox.add_theme_constant_override("separation", 14)
		card.add_child(_wrap_card_margin(hbox))

		if not unlocked:
			hbox.add_child(_make_lock_pill(req_level))
		else:
			var buy_widgets := _make_price_button(Vector2(210.0, 78.0))
			var buy_btn: Button = buy_widgets["button"]
			buy_btn.name = "BuyMenu_%s" % up_id
			buy_btn.pressed.connect(func() -> void:
				if _scroll != null and _scroll.should_ignore_button_press():
					return
				Game.buy_upgrade(up_id)
			)
			hbox.add_child(buy_btn)

			var lv_badge := _make_level_badge()
			hbox.add_child(lv_badge["panel"])

			var updater := func() -> void:
				var lvl: int = Game.upgrade_level(up_id)
				var maxed: bool = Game.is_upgrade_maxed(up_id)
				var cost: int = Game.upgrade_cost(up_id)
				var affordable: bool = (not maxed) and (Game.cash >= cost)
				(lv_badge["label"] as Label).text = "Lv %s/%s" % [Game.format_number(lvl), Game.format_number(max_lvl)]
				_update_price_button(buy_widgets, maxed, affordable, cost)
			updater.call()
			_refresh_callbacks.append(updater)
			_trigger_unlock_feedback_if_new(card, "menu:" + up_id, req_level)

		var info_box := VBoxContainer.new()
		info_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_box.alignment = BoxContainer.ALIGNMENT_CENTER
		info_box.add_theme_constant_override("separation", 2)
		hbox.add_child(info_box)

		var title_lbl := Label.new()
		title_lbl.text = title_ar
		title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		UIStyle.style_label(title_lbl, _fonts.get("cairo"), 30, UIStyle.INK if unlocked else UIStyle.GREY_INK, true)
		info_box.add_child(title_lbl)

		if not desc_ar.is_empty():
			var desc_lbl := Label.new()
			desc_lbl.text = desc_ar
			desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			UIStyle.style_label(desc_lbl, _fonts.get("cairo"), 20, UIStyle.GREY_INK, true)
			info_box.add_child(desc_lbl)


func _sync_seen_unlocks_initial() -> void:
	_unlocked_seen.clear()
	for up_id in ["capacity", "bakery_speed", "production_speed", "speed", "collect_radius", "more_customers", "tool_power"]:
		if Game.is_upgrade_unlocked_for_level(up_id):
			_unlocked_seen["player:" + up_id] = true
	for up_id in MENU_ORDER:
		if Game.is_upgrade_unlocked_for_level(up_id):
			_unlocked_seen["menu:" + up_id] = true
	for st_id in STATION_ORDER:
		if Game.is_station_unlocked_for_level(st_id) and Game.is_station_unlocked(st_id):
			_unlocked_seen["station:" + st_id] = true
	for h_id in HELPER_ORDER:
		if Game.is_helper_unlocked_for_level(h_id):
			_unlocked_seen["helper:" + h_id] = true
	for d_id in DECOR_ORDER:
		if Game.is_decor_unlocked_for_level(d_id):
			_unlocked_seen["decor:" + d_id] = true


func _trigger_unlock_feedback_if_new(card: Control, key: String, req_level: int) -> void:
	if req_level <= 1:
		_unlocked_seen[key] = true
		return
	if bool(_unlocked_seen.get(key, false)):
		return
	_unlocked_seen[key] = true
	if not is_visible_in_tree():
		return
	card.modulate = Color(1.20, 1.14, 0.82, 1.0)
	card.scale = Vector2(0.95, 0.95)
	card.call_deferred("set_pivot_offset", card.size * 0.5)
	var tw := card.create_tween()
	tw.set_parallel(true)
	tw.tween_property(card, "scale", Vector2(1.03, 1.03), 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(card, "modulate", Color.WHITE, 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_property(card, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _focus_pending_helper_if_any() -> void:
	if _pending_focus_helper_id.is_empty():
		return
	var h_id := _pending_focus_helper_id
	_pending_focus_helper_id = ""
	var helpers_node := get_tree().get_first_node_in_group("helpers")
	if helpers_node == null or not helpers_node.has_method("get_helper"):
		return
	var h_node := helpers_node.call("get_helper", h_id) as Node3D
	if h_node == null or not h_node.is_visible_in_tree():
		return
	if "_bounce_timer" in h_node:
		h_node.set("_bounce_timer", 0.55)
	var focus_pos: Vector3 = h_node.global_position
	if h_id == "conveyor":
		var loop_node := get_tree().get_first_node_in_group("loop")
		if loop_node != null and loop_node.has_method("get_cooking"):
			var cooking_node := loop_node.call("get_cooking") as Node3D
			if cooking_node != null:
				focus_pos = cooking_node.global_position
	var cam_rig := get_tree().get_first_node_in_group("camera_rig")
	if cam_rig != null and cam_rig.has_method("pan_briefly_to"):
		cam_rig.call("pan_briefly_to", focus_pos, 0.50)


func _make_card_panel() -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", _sb_card)
	return card


func _wrap_card_margin(child: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 18)
	m.add_theme_constant_override("margin_top", 14)
	m.add_theme_constant_override("margin_right", 18)
	m.add_theme_constant_override("margin_bottom", 14)
	m.add_child(child)
	return m


func _make_level_badge() -> Dictionary:
	var badge := PanelContainer.new()
	badge.custom_minimum_size = Vector2(104.0, 50.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.add_theme_stylebox_override("panel", _sb_badge_dark)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 10)
	m.add_theme_constant_override("margin_top", 4)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_bottom", 4)
	badge.add_child(m)

	var lbl := Label.new()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIStyle.style_label(lbl, _fonts.get("inter"), 22, UIStyle.CREAM, false)
	m.add_child(lbl)

	return {"panel": badge, "label": lbl}


func _make_price_button(min_size: Vector2) -> Dictionary:
	var btn := Button.new()
	btn.custom_minimum_size = min_size
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_NONE

	var hbox := HBoxContainer.new()
	hbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 8)
	btn.add_child(hbox)

	var coin := CoinIcon.new()
	coin.custom_minimum_size = Vector2(30.0, 30.0)
	coin.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_child(coin)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(lbl, _fonts.get("inter"), 26, UIStyle.INK, false)
	hbox.add_child(lbl)

	return {"button": btn, "coin": coin, "label": lbl}


func _update_price_button(widgets: Dictionary, maxed: bool, affordable: bool, cost: int) -> void:
	var btn: Button = widgets["button"]
	var coin: CoinIcon = widgets["coin"]
	var lbl: Label = widgets["label"]

	lbl.text = "MAX" if maxed else Game.format_number(cost)
	coin.visible = not maxed
	coin.affordable = affordable
	btn.disabled = maxed or not affordable
	UIStyle.apply_button_styles(
		btn,
		_sb_btn_gold if affordable else _sb_btn_grey,
		_sb_btn_gold_pressed if affordable else _sb_btn_grey,
		_sb_btn_grey
	)
	lbl.add_theme_color_override("font_color", UIStyle.INK if affordable else UIStyle.GREY_INK)
