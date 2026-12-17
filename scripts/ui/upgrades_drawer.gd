extends Control

## Modal drawer for non-ground upgrades (service, player, sub_menu, helpers, decor, extras)
## plus the live "المرحلة الجاية" next-stage requirements card.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const BigNumberScript := preload("res://scripts/core/big_number.gd")
const UpgradeEntryScript := preload("res://scripts/core/upgrade_entry.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")
const LockIcon := preload("res://scripts/ui/lock_icon.gd")
const SmoothScrollScript := preload("res://scripts/ui/smooth_scroll_container.gd")

const UI_REFRESH_INTERVAL := 0.12
const ROW_CAP_STEP := 60

const TAB_DEFS: Array[Dictionary] = [
	{"id": "service", "label": "الخدمة", "clusters": ["service"]},
	{"id": "player", "label": "أنا", "clusters": ["player"]},
	{"id": "sub_menu", "label": "المنيو", "clusters": ["sub_menu"]},
	{"id": "helpers", "label": "المساعدين", "clusters": ["helpers"]},
	{"id": "decor", "label": "الديكور", "clusters": ["decor"]},
	{"id": "extras", "label": "إضافات", "clusters": ["extras_west", "extras_east"]},
]

signal closed()

var _fonts: Dictionary = {}
var _tabs: Array[Dictionary] = []
var _active_tab: String = ""
var _row_limit: int = ROW_CAP_STEP
var _tab_buttons: Dictionary = {}
var _tab_labels: Dictionary = {}

var _next_card: PanelContainer
var _next_pct_lbl: Label
var _next_bar: ProgressBar
var _next_missing_lbl: Label

var _scroll: SmoothScrollScript
var _rows_box: VBoxContainer
var _row_items: Array[Dictionary] = []

var _refresh_accum: float = 0.0
var _state_dirty: bool = false
var _rows_dirty: bool = false

var _sb_tab_active: StyleBoxFlat
var _sb_tab_idle: StyleBoxFlat
var _sb_tab_pressed: StyleBoxFlat
var _sb_card: StyleBoxFlat
var _sb_row: StyleBoxFlat
var _sb_bar_bg: StyleBoxFlat
var _sb_bar_fill: StyleBoxFlat
var _sb_bar_fill_ready: StyleBoxFlat
var _sb_btn_gold: StyleBoxFlat
var _sb_btn_gold_pressed: StyleBoxFlat
var _sb_btn_grey: StyleBoxFlat
var _sb_btn_maxed: StyleBoxFlat


func _ready() -> void:
	visible = false
	add_to_group("ui_modal")
	_fonts = UIStyle.get_fonts()
	_init_tabs()
	_init_styleboxes()
	_build_ui()
	_connect_game_signals()
	visibility_changed.connect(_on_visibility_changed)
	_refresh_all()


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh_accum += delta
	if _refresh_accum < UI_REFRESH_INTERVAL:
		return
	_refresh_accum = 0.0
	if _rows_dirty:
		_rows_dirty = false
		_state_dirty = false
		_rebuild_rows()
		_refresh_next_stage_card()
	elif _state_dirty:
		_state_dirty = false
		_refresh_row_states()
		_refresh_next_stage_card()
	else:
		_refresh_next_stage_card()


func open_drawer(tab_id: String = "") -> void:
	if not tab_id.is_empty():
		var resolved: String = get_tab_id_for_cluster(tab_id)
		if not resolved.is_empty():
			_active_tab = resolved
			_row_limit = ROW_CAP_STEP
			_rows_dirty = true
	if not visible:
		visible = true
	else:
		_update_tab_styles()
		_refresh_all()


func open(tab_id: String = "") -> void:
	open_drawer(tab_id)


func close_drawer() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


func close() -> void:
	close_drawer()


func get_tab_ids() -> Array[String]:
	var ids: Array[String] = []
	for t in _tabs:
		ids.append(str(t["id"]))
	return ids


func get_active_tab() -> String:
	return _active_tab


func get_tab_id_for_cluster(cluster_or_tab: String) -> String:
	for t in _tabs:
		if str(t["id"]) == cluster_or_tab:
			return str(t["id"])
		var clus: Array = t["clusters"]
		if clus.has(cluster_or_tab):
			return str(t["id"])
	return ""


func get_rendered_row_count() -> int:
	return _row_items.size()


func _init_tabs() -> void:
	_tabs.clear()
	var ground: Array = Game.get_ground_pad_clusters() if Game.has_method("get_ground_pad_clusters") else ["bakery", "taameya", "cart"]
	for t_def in TAB_DEFS:
		var clusters: Array[String] = []
		for c in (t_def["clusters"] as Array):
			var cs: String = str(c)
			if not ground.has(cs):
				clusters.append(cs)
		if not clusters.is_empty():
			_tabs.append({
				"id": str(t_def["id"]),
				"label": str(t_def["label"]),
				"clusters": clusters,
			})
	if not _tabs.is_empty():
		_active_tab = str(_tabs[0]["id"])


func _init_styleboxes() -> void:
	_sb_tab_active = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 14, 3, 0, 3)
	_sb_tab_idle = UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 14, 3, 0, 2)
	_sb_tab_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 14, 3, 0, 1)
	_sb_card = UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 18, 3, 2, 4)
	_sb_row = UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 16, 3, 0, 3)
	_sb_bar_bg = UIStyle.make_plaque_style(Color("#D7CCB4"), UIStyle.INK, 10, 2, 0, 0)
	_sb_bar_fill = UIStyle.make_plaque_style(UIStyle.TEAL, Color.TRANSPARENT, 8, 0, 0, 0)
	_sb_bar_fill_ready = UIStyle.make_plaque_style(UIStyle.GOLD, Color.TRANSPARENT, 8, 0, 0, 0)

	_sb_btn_gold = UIStyle.make_plaque_style(UIStyle.GOLD, UIStyle.INK, 14, 3, 0, 3)
	_sb_btn_gold_pressed = UIStyle.make_plaque_style(UIStyle.COIN_RIM, UIStyle.INK, 14, 3, 0, 1)
	_sb_btn_grey = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 14, 3, 0, 2)
	_sb_btn_maxed = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.CREAM, 14, 3, 0, 2)


func _build_ui() -> void:
	var shell := UIStyle.build_modal_shell(self, "الترقيات", _fonts, close_drawer)
	var dim: ColorRect = shell["dim"]
	dim.gui_input.connect(_on_dim_gui_input)

	var content_box: VBoxContainer = shell["content_box"]

	# Top card: «المرحلة الجاية»
	_next_card = PanelContainer.new()
	_next_card.name = "NextStageCard"
	_next_card.add_theme_stylebox_override("panel", _sb_card)
	content_box.add_child(_next_card)

	var next_margin := MarginContainer.new()
	next_margin.add_theme_constant_override("margin_left", 18)
	next_margin.add_theme_constant_override("margin_top", 12)
	next_margin.add_theme_constant_override("margin_right", 18)
	next_margin.add_theme_constant_override("margin_bottom", 12)
	_next_card.add_child(next_margin)

	var next_vbox := VBoxContainer.new()
	next_vbox.add_theme_constant_override("separation", 8)
	next_margin.add_child(next_vbox)

	var next_hdr := HBoxContainer.new()
	next_hdr.add_theme_constant_override("separation", 12)
	next_vbox.add_child(next_hdr)

	_next_pct_lbl = Label.new()
	_next_pct_lbl.name = "NextStagePctLabel"
	_next_pct_lbl.text = "0%"
	UIStyle.style_label(_next_pct_lbl, _fonts.get("inter"), 26, UIStyle.DARK_GREEN, false)
	next_hdr.add_child(_next_pct_lbl)

	var next_title := Label.new()
	next_title.name = "NextStageTitleLabel"
	next_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	next_title.text = "المرحلة الجاية"
	UIStyle.style_label(next_title, _fonts.get("cairo"), 28, UIStyle.INK, true)
	next_hdr.add_child(next_title)

	_next_bar = ProgressBar.new()
	_next_bar.name = "NextStageProgressBar"
	_next_bar.custom_minimum_size = Vector2(0.0, 22.0)
	_next_bar.min_value = 0.0
	_next_bar.max_value = 100.0
	_next_bar.show_percentage = false
	_next_bar.add_theme_stylebox_override("background", _sb_bar_bg)
	_next_bar.add_theme_stylebox_override("fill", _sb_bar_fill)
	next_vbox.add_child(_next_bar)

	_next_missing_lbl = Label.new()
	_next_missing_lbl.name = "NextStageMissingLabel"
	_next_missing_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_next_missing_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UIStyle.style_label(_next_missing_lbl, _fonts.get("cairo"), 21, UIStyle.INK, true)
	next_vbox.add_child(_next_missing_lbl)

	# Tab bar (3x2 grid or wrapped HFlow/2 rows of 3 for 6 tabs)
	var tab_grid := GridContainer.new()
	tab_grid.name = "UpgradesTabsGrid"
	tab_grid.columns = 3
	tab_grid.add_theme_constant_override("h_separation", 10)
	tab_grid.add_theme_constant_override("v_separation", 10)
	content_box.add_child(tab_grid)

	for t in _tabs:
		var t_id: String = str(t["id"])
		var t_label: String = str(t["label"])
		var btn := Button.new()
		btn.name = "TabBtn_%s" % t_id
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0.0, 56.0)
		btn.focus_mode = Control.FOCUS_NONE
		btn.pressed.connect(func() -> void:
			_active_tab = t_id
			_row_limit = ROW_CAP_STEP
			_update_tab_styles()
			_rebuild_rows()
			if _scroll != null:
				_scroll.reset_scroll()
		)
		tab_grid.add_child(btn)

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

	_update_tab_styles()

	# Note about ground-pad core clusters
	var note_lbl := Label.new()
	note_lbl.name = "GroundPadsNote"
	note_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	note_lbl.text = "ملاحظة: ترقيات الفرن والطعمية والعربية متاحة على منصات الأرض"
	UIStyle.style_label(note_lbl, _fonts.get("cairo"), 19, UIStyle.GREY_INK, true)
	content_box.add_child(note_lbl)

	# Scrollable rows list
	_scroll = SmoothScrollScript.new()
	_scroll.name = "UpgradesScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.custom_minimum_size = Vector2(0.0, 400.0)
	content_box.add_child(_scroll)

	_rows_box = VBoxContainer.new()
	_rows_box.name = "RowsBox"
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	_rows_box.mouse_filter = Control.MOUSE_FILTER_PASS
	_rows_box.add_theme_constant_override("separation", 12)
	_scroll.add_child(_rows_box)


func _connect_game_signals() -> void:
	Game.cash_changed.connect(_on_state_changed)
	Game.upgrade_changed.connect(_on_structure_changed)
	Game.stage_changed.connect(_on_stage_changed)
	Game.pad_completed.connect(_on_structure_changed_str)
	if Game.has_signal("helper_unlocked"):
		Game.helper_unlocked.connect(_on_structure_changed)
	if Game.has_signal("decor_unlocked"):
		Game.decor_unlocked.connect(_on_decor_changed)
	if Game.has_signal("decor_tokens_changed"):
		Game.decor_tokens_changed.connect(_on_state_changed)
	if Game.has_signal("game_loaded"):
		Game.game_loaded.connect(_on_game_reloaded)
	if Game.has_signal("game_reset"):
		Game.game_reset.connect(_on_game_reloaded)
	Game.prestige_completed.connect(_on_prestige_completed)


func _on_visibility_changed() -> void:
	if visible:
		_refresh_accum = 0.0
		_state_dirty = false
		_rows_dirty = false
		if _scroll != null:
			_scroll.reset_scroll()
		_refresh_all()


func _on_state_changed(_v: Variant = null) -> void:
	_state_dirty = true


func _on_structure_changed(_a: Variant = null, _b: Variant = null) -> void:
	_rows_dirty = true


func _on_structure_changed_str(_s: String = "") -> void:
	_rows_dirty = true


func _on_decor_changed(_s: int = 0, _d: String = "") -> void:
	_rows_dirty = true


func _on_stage_changed(_s: int, _n: String, _t: bool) -> void:
	_row_limit = ROW_CAP_STEP
	_rows_dirty = true


func _on_game_reloaded() -> void:
	_row_limit = ROW_CAP_STEP
	_rows_dirty = true
	if visible:
		_refresh_all()


func _on_prestige_completed(_g: int, _m: float) -> void:
	_row_limit = ROW_CAP_STEP
	_rows_dirty = true


func _on_dim_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			close_drawer()


func _update_tab_styles() -> void:
	for t in _tabs:
		var t_id: String = str(t["id"])
		if not _tab_buttons.has(t_id):
			continue
		var btn: Button = _tab_buttons[t_id]
		var lbl: Label = _tab_labels[t_id]
		var active: bool = (t_id == _active_tab)
		UIStyle.apply_button_styles(btn, _sb_tab_active if active else _sb_tab_idle, _sb_tab_pressed)
		if lbl != null:
			lbl.add_theme_color_override("font_color", UIStyle.INK)


func _refresh_all() -> void:
	_update_tab_styles()
	_refresh_next_stage_card()
	_rebuild_rows()


func _refresh_next_stage_card() -> void:
	if _next_card == null or not Game.has_method("get_stage_progress_info"):
		return
	var info: Dictionary = Game.call("get_stage_progress_info", -1)
	var pct: int = int(info.get("percent", 0))
	var ready: bool = bool(info.get("ready", false))
	_next_pct_lbl.text = "%s%%" % Game.format_number(pct)
	_next_bar.value = float(pct)
	_next_bar.add_theme_stylebox_override("fill", _sb_bar_fill_ready if ready else _sb_bar_fill)
	if ready:
		_next_missing_lbl.text = "جاهز: افتح المرحلة الجديدة"
		_next_missing_lbl.add_theme_color_override("font_color", UIStyle.TEAL)
	else:
		var items: Array = info.get("missing_items", []) if info.get("missing_items", []) is Array else []
		if items.is_empty():
			_next_missing_lbl.text = str(info.get("missing_text", "ناقص: أكمل متطلبات المرحلة"))
		else:
			var lines: PackedStringArray = PackedStringArray()
			for it in items:
				lines.append("• %s" % str(it))
			_next_missing_lbl.text = "\n".join(lines)
		_next_missing_lbl.add_theme_color_override("font_color", UIStyle.INK)


func _get_clusters_for_tab(tab_id: String) -> Array[String]:
	for t in _tabs:
		if str(t["id"]) == tab_id:
			var out: Array[String] = []
			for c in (t["clusters"] as Array):
				out.append(str(c))
			return out
	return []


func _collect_sorted_entries_for_tab(tab_id: String) -> Array[Dictionary]:
	var clusters: Array[String] = _get_clusters_for_tab(tab_id)
	var player_lvl: int = Game.get_player_level()
	var buckets: Array = [[], [], [], []] # 0=affordable, 1=unaffordable, 2=locked, 3=maxed

	for cid in clusters:
		var raw: Array = Game.get_upgrade_pads_for_cluster(cid)
		for e_var in raw:
			if not (e_var is Dictionary):
				continue
			var e: Dictionary = e_var
			var is_minor: bool = bool(e.get("is_minor", false))
			var req_lvl: int = UpgradeEntryScript.get_unlock_level(e)
			if is_minor and req_lvl > player_lvl:
				continue

			var maxed: bool = UpgradeEntryScript.is_maxed(e)
			if maxed:
				buckets[3].append({"entry": e, "cost": 0.0, "prio": 999, "lvl": req_lvl})
				continue

			var lvl_ok: bool = UpgradeEntryScript.is_level_ok(e)
			var reqs_ok: bool = UpgradeEntryScript.is_reqs_ok(e)
			if lvl_ok and reqs_ok:
				var cost_bn := UpgradeEntryScript.get_cost_bn(e)
				var aff: bool = UpgradeEntryScript.is_affordable(e)
				var prio: int = int(e.get("priority", 20))
				buckets[0 if aff else 1].append({
					"entry": e,
					"cost": cost_bn.to_float(),
					"prio": prio,
					"lvl": req_lvl,
				})
			else:
				buckets[2].append({
					"entry": e,
					"cost": 0.0,
					"prio": int(e.get("priority", 20)),
					"lvl": req_lvl,
				})

	var sort_avail := func(a: Dictionary, b: Dictionary) -> bool:
		var ca: float = float(a["cost"])
		var cb: float = float(b["cost"])
		if not is_equal_approx(ca, cb):
			return ca < cb
		return int(a["prio"]) < int(b["prio"])

	var sort_locked := func(a: Dictionary, b: Dictionary) -> bool:
		var la: int = int(a["lvl"])
		var lb: int = int(b["lvl"])
		if la != lb:
			return la < lb
		return int(a["prio"]) < int(b["prio"])

	(buckets[0] as Array).sort_custom(sort_avail)
	(buckets[1] as Array).sort_custom(sort_avail)
	(buckets[2] as Array).sort_custom(sort_locked)

	var out: Array[Dictionary] = []
	for b_idx in range(4):
		for item in (buckets[b_idx] as Array):
			out.append((item as Dictionary)["entry"] as Dictionary)
	return out


func _rebuild_rows() -> void:
	if _rows_box == null:
		return
	for child in _rows_box.get_children():
		_rows_box.remove_child(child)
		child.queue_free()
	_row_items.clear()

	var entries: Array[Dictionary] = _collect_sorted_entries_for_tab(_active_tab)
	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.text = "لا توجد ترقيات متاحة حالياً"
		UIStyle.style_label(empty_lbl, _fonts.get("cairo"), 24, UIStyle.GREY_INK, true)
		_rows_box.add_child(empty_lbl)
		return

	var shown_count: int = mini(entries.size(), _row_limit)
	for i in range(shown_count):
		var e: Dictionary = entries[i]
		_rows_box.add_child(_create_row(e))

	if entries.size() > shown_count:
		var rem: int = entries.size() - shown_count
		var more_btn := Button.new()
		more_btn.name = "ShowMoreBtn"
		more_btn.custom_minimum_size = Vector2(0.0, 62.0)
		more_btn.focus_mode = Control.FOCUS_NONE
		UIStyle.apply_button_styles(more_btn, _sb_tab_idle, _sb_tab_pressed)
		more_btn.pressed.connect(func() -> void:
			_row_limit += ROW_CAP_STEP
			_rebuild_rows()
		)
		var more_lbl := Label.new()
		more_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		more_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		more_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		more_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		more_lbl.text = "عرض المزيد (%s)" % Game.format_number(rem)
		UIStyle.style_label(more_lbl, _fonts.get("cairo"), 24, UIStyle.INK, true)
		more_btn.add_child(more_lbl)
		_rows_box.add_child(more_btn)

	_refresh_row_states()


func _create_row(e: Dictionary) -> PanelContainer:
	var row := PanelContainer.new()
	row.name = "UpgradeRow_%s" % str(e.get("id", ""))
	row.add_theme_stylebox_override("panel", _sb_row)
	row.mouse_filter = Control.MOUSE_FILTER_PASS

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 12)
	row.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_PASS
	hbox.add_theme_constant_override("separation", 14)
	margin.add_child(hbox)

	# Left: Buy button + cost pill
	var buy_btn := Button.new()
	buy_btn.name = "BuyBtn"
	buy_btn.custom_minimum_size = Vector2(210.0, 74.0)
	buy_btn.focus_mode = Control.FOCUS_NONE
	hbox.add_child(buy_btn)

	var btn_vbox := VBoxContainer.new()
	btn_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_vbox.add_theme_constant_override("separation", 2)
	buy_btn.add_child(btn_vbox)

	var btn_lbl := Label.new()
	btn_lbl.name = "BuyLabel"
	btn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	btn_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn_lbl.text = "اشتري"
	UIStyle.style_label(btn_lbl, _fonts.get("cairo"), 22, UIStyle.INK, true)
	btn_vbox.add_child(btn_lbl)

	var cost_hbox := HBoxContainer.new()
	cost_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cost_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_hbox.add_theme_constant_override("separation", 6)
	btn_vbox.add_child(cost_hbox)

	var lock_icon := LockIcon.new()
	lock_icon.custom_minimum_size = Vector2(22.0, 22.0)
	lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_icon.visible = false
	cost_hbox.add_child(lock_icon)

	var coin_icon := CoinIcon.new()
	coin_icon.custom_minimum_size = Vector2(24.0, 24.0)
	coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_hbox.add_child(coin_icon)

	var cost_lbl := Label.new()
	cost_lbl.name = "CostLabel"
	cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(cost_lbl, _fonts.get("inter"), 22, UIStyle.INK, false)
	cost_hbox.add_child(cost_lbl)

	# Right: Title + level x/max + status/lock reason
	var info_vbox := VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	info_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	info_vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(info_vbox)

	var top_hbox := HBoxContainer.new()
	top_hbox.mouse_filter = Control.MOUSE_FILTER_PASS
	top_hbox.add_theme_constant_override("separation", 10)
	info_vbox.add_child(top_hbox)

	var lvl_lbl := Label.new()
	lvl_lbl.name = "LevelLabel"
	lvl_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(lvl_lbl, _fonts.get("inter"), 22, UIStyle.DARK_GREEN, false)
	top_hbox.add_child(lvl_lbl)

	var title_lbl := Label.new()
	title_lbl.name = "TitleLabel"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var disp: Dictionary = UpgradeEntryScript.get_display_info(e)
	title_lbl.text = str(disp["title"])
	UIStyle.style_label(title_lbl, _fonts.get("cairo"), 25, UIStyle.INK, true)
	top_hbox.add_child(title_lbl)

	var status_lbl := Label.new()
	status_lbl.name = "StatusLabel"
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIStyle.style_label(status_lbl, _fonts.get("cairo"), 19, UIStyle.GREY_INK, true)
	info_vbox.add_child(status_lbl)

	var item := {
		"entry": e,
		"buy_btn": buy_btn,
		"btn_lbl": btn_lbl,
		"lvl_lbl": lvl_lbl,
		"cost_lbl": cost_lbl,
		"status_lbl": status_lbl,
		"coin_icon": coin_icon,
		"lock_icon": lock_icon,
	}
	buy_btn.pressed.connect(func() -> void:
		if UpgradeEntryScript.execute_purchase(e):
			_rows_dirty = false
			_state_dirty = false
			_rebuild_rows()
			_refresh_next_stage_card()
	)
	_row_items.append(item)
	return row


func _refresh_row_states() -> void:
	for item in _row_items:
		var e: Dictionary = item["entry"]
		var buy_btn: Button = item["buy_btn"]
		var btn_lbl: Label = item["btn_lbl"]
		var lvl_lbl: Label = item["lvl_lbl"]
		var cost_lbl: Label = item["cost_lbl"]
		var status_lbl: Label = item["status_lbl"]
		var coin_icon: CoinIcon = item["coin_icon"]
		var lock_icon: LockIcon = item["lock_icon"]

		var disp: Dictionary = UpgradeEntryScript.get_display_info(e)
		lvl_lbl.text = "%s/%s" % [Game.format_number(int(disp["level"])), Game.format_number(int(disp["max_level"]))]

		var maxed: bool = UpgradeEntryScript.is_maxed(e)
		if maxed:
			buy_btn.disabled = true
			UIStyle.apply_button_styles(buy_btn, _sb_btn_maxed, _sb_btn_maxed, _sb_btn_maxed)
			btn_lbl.text = "مكتمل"
			btn_lbl.add_theme_color_override("font_color", UIStyle.CREAM)
			coin_icon.visible = false
			lock_icon.visible = false
			cost_lbl.visible = false
			status_lbl.visible = false
			continue

		var lvl_ok: bool = UpgradeEntryScript.is_level_ok(e)
		var reqs_ok: bool = UpgradeEntryScript.is_reqs_ok(e)
		var cost_bn := UpgradeEntryScript.get_cost_bn(e)
		var price_txt: String = Game.format_number(cost_bn)
		if str(e.get("target_type", "")) == "decor":
			var tok_cost: int = int(Game._decor_cfg.get(str(e.get("target_id", "")), {}).get("token_cost", 1))
			if tok_cost > 0:
				price_txt = "%s +%s" % [price_txt, Game.format_number(tok_cost)]

		if not lvl_ok:
			var req_lvl: int = UpgradeEntryScript.get_unlock_level(e)
			buy_btn.disabled = true
			UIStyle.apply_button_styles(buy_btn, _sb_btn_grey, _sb_btn_grey, _sb_btn_grey)
			btn_lbl.text = "مقفل"
			btn_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)
			coin_icon.visible = false
			lock_icon.visible = true
			cost_lbl.visible = true
			cost_lbl.text = price_txt
			cost_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)
			status_lbl.visible = true
			status_lbl.text = "يفتح في لفل %s" % Game.format_number(req_lvl)
			status_lbl.add_theme_color_override("font_color", UIStyle.RED)
		elif not reqs_ok:
			var req_txt: String = UpgradeEntryScript.get_missing_reqs_text(e)
			if req_txt.is_empty():
				req_txt = "يتطلب: ترقية سابقة"
			buy_btn.disabled = true
			UIStyle.apply_button_styles(buy_btn, _sb_btn_grey, _sb_btn_grey, _sb_btn_grey)
			btn_lbl.text = "مقفل"
			btn_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)
			coin_icon.visible = false
			lock_icon.visible = true
			cost_lbl.visible = true
			cost_lbl.text = price_txt
			cost_lbl.add_theme_color_override("font_color", UIStyle.GREY_INK)
			status_lbl.visible = true
			status_lbl.text = req_txt
			status_lbl.add_theme_color_override("font_color", UIStyle.RED)
		else:
			var affordable: bool = UpgradeEntryScript.is_affordable(e)
			buy_btn.disabled = not affordable
			if affordable:
				UIStyle.apply_button_styles(buy_btn, _sb_btn_gold, _sb_btn_gold_pressed, _sb_btn_grey)
			else:
				UIStyle.apply_button_styles(buy_btn, _sb_btn_grey, _sb_btn_grey, _sb_btn_grey)
			btn_lbl.text = "اشتري"
			btn_lbl.add_theme_color_override("font_color", UIStyle.INK if affordable else UIStyle.GREY_INK)
			lock_icon.visible = false
			coin_icon.visible = true
			coin_icon.affordable = affordable
			cost_lbl.visible = true
			cost_lbl.text = price_txt
			cost_lbl.add_theme_color_override("font_color", UIStyle.INK if affordable else UIStyle.GREY_INK)
			status_lbl.visible = false
