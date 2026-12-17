extends CanvasLayer

## Main HUD controller: top stage-progress bar, stage tag, wallet, stack badge,
## rush hour banner, side menu buttons (upgrades, missions, branches, character),
## modular drawers, floating cash, and joystick.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const BigNumberScript := preload("res://scripts/core/big_number.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")
const UpgradesDrawerScript := preload("res://scripts/ui/upgrades_drawer.gd")
const DailyGoalsDrawerScript := preload("res://scripts/ui/daily_goals_drawer.gd")
const BranchMapDrawerScript := preload("res://scripts/ui/branch_map_drawer.gd")
const OfflineModalScript := preload("res://scripts/ui/offline_modal.gd")
const CharacterDrawerScript := preload("res://scripts/ui/character_drawer.gd")
const MenuIconScript := preload("res://scripts/ui/menu_icon.gd")
const MainMenuOverlayScript := preload("res://scripts/ui/main_menu_overlay.gd")
const PauseSheetScript := preload("res://scripts/ui/pause_sheet.gd")
const CreditsOverlayScript := preload("res://scripts/ui/credits_overlay.gd")

const FLOAT_POOL_SIZE := 6
const UI_REFRESH_INTERVAL := 0.12
const PROGRESS_REFRESH_INTERVAL := 0.20

@onready var _root: Control = $Root
@onready var _joystick: Control = $Root/Joystick
@onready var _stage_tag: PanelContainer = $Root/StageTag
@onready var _stage_name_label: Label = $Root/StageTag/Margin/HBox/StageNameLabel
@onready var _stage_num_badge: PanelContainer = $Root/StageTag/Margin/HBox/StageNumBadge
@onready var _stage_num_label: Label = $Root/StageTag/Margin/HBox/StageNumBadge/StageNumLabel

@onready var _wallet: PanelContainer = $Root/Wallet
@onready var _wallet_coin: CoinIcon = $Root/Wallet/Margin/HBox/WalletCoin
@onready var _wallet_label: Label = $Root/Wallet/Margin/HBox/WalletLabel
@onready var _rivet_dot: Panel = $Root/Wallet/Margin/HBox/RivetDot

@onready var _stack_badge: PanelContainer = $Root/StackBadge
@onready var _stack_label: Label = $Root/StackBadge/Margin/HBox/StackLabel

@onready var _floating_layer: Control = $Root/FloatingLayer

var _fonts: Dictionary = {}
var _last_cash_bn: BigNumberScript = BigNumberScript.zero()
var _unhandled_cash_delta_bn: BigNumberScript = BigNumberScript.zero()
var _flush_float_queued: bool = false

var _ui_dirty: bool = false
var _ui_refresh_accum: float = 0.0
var _hud_refresh_count: int = 0

var _progress_dirty: bool = false
var _progress_refresh_accum: float = 0.0
var _progress_refresh_count: int = 0
var _last_progress_percent: int = -1
var _last_progress_missing: String = ""
var _last_progress_ready: bool = false

var _stage_progress_panel: PanelContainer
var _stage_progress_bar: ProgressBar
var _stage_progress_pct_label: Label
var _stage_progress_missing_label: Label
var _sb_prog_panel: StyleBoxFlat
var _sb_prog_panel_ready: StyleBoxFlat
var _sb_prog_bar_bg: StyleBoxFlat
var _sb_prog_bar_fill: StyleBoxFlat
var _sb_prog_bar_fill_ready: StyleBoxFlat

var _float_pool: Array[Label] = []
var _float_tweens: Array[Tween] = []
var _float_cursor: int = 0

var _rush_banner: PanelContainer
var _rush_mult_label: Label
var _rush_timer_label: Label
var _rush_active: bool = false
var _rush_remaining: float = 0.0
var _rush_last_sec: int = -1

var _side_menu: VBoxContainer
var _side_buttons: Dictionary = {}
var _side_badges: Dictionary = {}
var _menu_button: Button

var _zoom_controls: VBoxContainer
var _zoom_in_btn: Button
var _zoom_out_btn: Button

var _modals_layer: Control
var _modal_drawers: Array[Control] = []
var _upgrades_drawer: Control
var _daily_goals_drawer: Control
var _branch_map_drawer: Control
var _offline_modal: Control
var _character_drawer: Control
var _menu_layer: CanvasLayer
var _main_menu: Control
var _pause_sheet: Control
var _credits_overlay: Control
var _player_name_plaque: PanelContainer
var _player_name_label: Label
var _branch_badge_accum: float = 0.0
var _reopen_offline_on_resume: bool = false


func _ready() -> void:
	_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	_fonts = UIStyle.get_fonts()
	_setup_styles()
	_setup_stage_progress_bar()
	_setup_player_name_plaque()
	_setup_floating_pool()
	_setup_rush_banner()
	_setup_zoom_controls()
	_setup_menu_button()
	_setup_side_menu_and_drawers()
	_setup_menu_overlays()

	_last_cash_bn = Game.cash_bn.clone()
	_refresh_stage()
	_refresh_player_name()
	_refresh_wallet()
	_refresh_stack(0, Game.carry_capacity)
	_refresh_stage_progress_bar(true)
	_refresh_daily_badge()
	_refresh_branches_badge()

	Game.cash_changed.connect(_on_cash_changed)
	Game.stack_changed.connect(_on_stack_changed)
	Game.upgrade_changed.connect(_on_upgrade_changed)
	Game.station_upgraded.connect(_on_progression_dirty)
	Game.helper_unlocked.connect(_on_progression_dirty)
	Game.pad_completed.connect(_on_progression_dirty)
	Game.stage_changed.connect(_on_stage_changed)
	Game.rush_hour_changed.connect(_on_rush_hour_changed)
	Game.daily_goals_updated.connect(_on_daily_goals_updated)
	Game.prestige_completed.connect(_on_prestige_completed)
	Game.character_customized.connect(_on_character_customized)
	if Game.has_signal("mission_progress"):
		Game.mission_progress.connect(_on_progression_dirty)
	if Game.has_signal("mission_completed"):
		Game.mission_completed.connect(_on_mission_completed)
	if Game.has_signal("game_reset"):
		Game.game_reset.connect(_on_game_reset_or_loaded)
	if Game.has_signal("game_loaded"):
		Game.game_loaded.connect(_on_game_reset_or_loaded)
	Game.sub_upgrade_completed.connect(_on_sub_upgrade_completed)

	if Game.is_rush_hour_active():
		_on_rush_hour_changed(true, Game._rush_remaining, Game.get_rush_multiplier())

	call_deferred("_connect_world_signals")

	if Game.has_method("should_skip_main_menu") and bool(Game.call("should_skip_main_menu")):
		Game.set_in_main_menu(false)
		_root.visible = true
		if _main_menu != null:
			_main_menu.call("close_menu")
		if get_tree() != null:
			get_tree().paused = false
	else:
		open_main_menu()


func _process(delta: float) -> void:
	if _rush_active:
		_rush_remaining = maxf(0.0, _rush_remaining - delta)
		var sec_ceil: int = maxi(0, ceili(_rush_remaining))
		if sec_ceil != _rush_last_sec:
			_rush_last_sec = sec_ceil
			_rush_timer_label.text = _format_mm_ss(sec_ceil)

	if _ui_dirty:
		_ui_refresh_accum += delta
		if _ui_refresh_accum >= UI_REFRESH_INTERVAL:
			_flush_hud_refresh()

	if _progress_dirty:
		_progress_refresh_accum += delta
		if _progress_refresh_accum >= PROGRESS_REFRESH_INTERVAL:
			_refresh_stage_progress_bar(false)

	_branch_badge_accum += delta
	if _branch_badge_accum >= 1.0:
		_branch_badge_accum = 0.0
		_refresh_branches_badge()


func get_hud_refresh_count() -> int:
	return _hud_refresh_count


func get_stage_progress_panel() -> Control:
	return _stage_progress_panel


func get_stage_progress_bar() -> ProgressBar:
	return _stage_progress_bar


func get_stage_progress_percent_label() -> Label:
	return _stage_progress_pct_label


func get_stage_progress_missing_label() -> Label:
	return _stage_progress_missing_label


func get_stage_progress_percent() -> int:
	return _last_progress_percent


func get_stage_progress_refresh_count() -> int:
	return _progress_refresh_count


func add_side_menu_button(
	id: String,
	title_ar: String,
	callback: Callable,
	bg_color: Color = UIStyle.DARK_GREEN,
	text_color: Color = UIStyle.CREAM,
	btn_name: String = ""
) -> Button:
	var btn := Button.new()
	btn.name = btn_name if not btn_name.is_empty() else ("SideBtn_%s" % id)
	btn.custom_minimum_size = Vector2(152.0, 64.0)
	btn.focus_mode = Control.FOCUS_NONE

	var normal_sb := UIStyle.make_plaque_style(bg_color, UIStyle.INK, 18, 3, 2, 4)
	var pressed_sb := UIStyle.make_plaque_style(bg_color.darkened(0.18), UIStyle.INK, 18, 3, 0, 2)
	UIStyle.apply_button_styles(btn, normal_sb, pressed_sb)
	btn.pressed.connect(callback)
	_side_menu.add_child(btn)

	var lbl := Label.new()
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = title_ar
	UIStyle.style_label(lbl, _fonts.get("cairo"), 26, text_color, true)
	btn.add_child(lbl)

	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(18.0, 18.0)
	dot.position = Vector2(-6.0, -6.0)
	dot.size = Vector2(18.0, 18.0)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dot.visible = false
	dot.add_theme_stylebox_override("panel", UIStyle.make_plaque_style(UIStyle.RED, UIStyle.CREAM, 9, 2, 0, 0))
	btn.add_child(dot)

	_side_buttons[id] = btn
	_side_badges[id] = dot

	if _joystick != null:
		if _joystick.has_method("register_blocked_control"):
			_joystick.call("register_blocked_control", btn)
		elif "blocked_controls" in _joystick:
			var rel_path: NodePath = _joystick.get_path_to(btn)
			if not _joystick.blocked_controls.has(rel_path):
				_joystick.blocked_controls.append(rel_path)

	return btn


func set_side_button_badge(id: String, show_badge: bool) -> void:
	if _side_badges.has(id):
		var dot: Control = _side_badges[id]
		dot.visible = show_badge


func register_modal_drawer(drawer: Control) -> void:
	if drawer == null:
		return
	if drawer.get_parent() != _modals_layer:
		_modals_layer.add_child(drawer)
	if not drawer.is_in_group("ui_modal"):
		drawer.add_to_group("ui_modal")
	if not _modal_drawers.has(drawer):
		_modal_drawers.append(drawer)
	if _joystick != null and _joystick.has_method("register_modal"):
		_joystick.call("register_modal", drawer)


func close_all_modals(except_modal: Control = null) -> void:
	for m in _modal_drawers:
		if is_instance_valid(m) and m != except_modal and m.visible:
			if m.has_method("close_drawer"):
				m.call("close_drawer")
			else:
				m.visible = false


func is_any_modal_open() -> bool:
	for m in _modal_drawers:
		if is_instance_valid(m) and m.visible:
			return true
	return false


func get_upgrades_drawer() -> Control:
	return _upgrades_drawer


func get_daily_goals_drawer() -> Control:
	return _daily_goals_drawer


func get_branch_map_drawer() -> Control:
	return _branch_map_drawer


func get_offline_modal() -> Control:
	return _offline_modal


func get_character_drawer() -> Control:
	return _character_drawer


func get_menu_button() -> Button:
	return _menu_button


func get_main_menu() -> Control:
	return _main_menu


func get_pause_sheet() -> Control:
	return _pause_sheet


func get_credits_overlay() -> Control:
	return _credits_overlay


func open_main_menu() -> void:
	_reopen_offline_on_resume = false
	close_all_modals()
	if _joystick != null and _joystick.has_method("set_input_blocked"):
		_joystick.call("set_input_blocked", true)
	if Game.has_method("set_in_main_menu"):
		Game.call("set_in_main_menu", true)
	if _root != null:
		_root.visible = false
	if _pause_sheet != null:
		_pause_sheet.call("close_sheet")
	if _credits_overlay != null:
		_credits_overlay.call("close_credits")
	if _main_menu != null:
		_main_menu.call("open_menu")
	if get_tree() != null:
		get_tree().paused = true


func open_pause_sheet() -> void:
	if _main_menu != null and _main_menu.visible:
		return
	if _pause_sheet != null and _pause_sheet.visible:
		if get_tree() != null:
			get_tree().paused = true
		return
	_reopen_offline_on_resume = (_offline_modal != null and _offline_modal.visible)
	close_all_modals()
	if _joystick != null and _joystick.has_method("set_input_blocked"):
		_joystick.call("set_input_blocked", true)
	if get_tree() != null:
		get_tree().paused = true
	if _pause_sheet != null:
		_pause_sheet.call("open_sheet")


func resume_gameplay() -> void:
	if _pause_sheet != null:
		_pause_sheet.call("close_sheet")
	if _credits_overlay != null:
		_credits_overlay.call("close_credits")
	if get_tree() != null:
		get_tree().paused = false
	if _joystick != null and _joystick.has_method("set_input_blocked"):
		_joystick.call("set_input_blocked", false)
	if _reopen_offline_on_resume:
		_reopen_offline_on_resume = false
		if _offline_modal != null and not _offline_modal.visible and Game.get_pending_offline_cash_bn().is_positive():
			_offline_modal.call("open_drawer")


func open_credits() -> void:
	if _credits_overlay != null:
		_credits_overlay.call("open_credits")


func handle_back_request() -> void:
	if _credits_overlay != null and _credits_overlay.visible:
		_credits_overlay.call("close_credits")
		return
	if _main_menu != null and _main_menu.visible:
		return
	if _pause_sheet != null and _pause_sheet.visible:
		resume_gameplay()
		return
	if is_any_modal_open():
		close_all_modals()
		return
	Game.save_game()
	open_pause_sheet()


func _connect_world_signals() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player != null:
		if player.has_signal("stack_changed") and not player.stack_changed.is_connected(_on_stack_changed):
			player.stack_changed.connect(_on_stack_changed)
		if player.has_method("get_stack_count"):
			var cnt: int = int(player.get_stack_count(""))
			_refresh_stack(cnt, Game.carry_capacity)

	var loop_node := get_tree().get_first_node_in_group("loop")
	if loop_node != null and loop_node.has_signal("cash_collected"):
		if not loop_node.cash_collected.is_connected(_on_loop_cash_collected):
			loop_node.cash_collected.connect(_on_loop_cash_collected)


func _setup_styles() -> void:
	var lalezar: Font = _fonts.get("lalezar")
	var inter: Font = _fonts.get("inter")

	# Stage tag (top-left, below progress bar)
	_stage_tag.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 20, 3, 2, 4)
	)
	_stage_num_badge.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.CREAM, 12, 0, 0, 0)
	)
	UIStyle.style_label(_stage_name_label, lalezar, 38, UIStyle.SIGN_YELLOW, true)
	UIStyle.style_label(_stage_num_label, inter, 32, UIStyle.DARK_GREEN, false)

	# Wallet (top-right, below progress bar)
	_wallet.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 22, 4, 2, 5)
	)
	_rivet_dot.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(Color(UIStyle.INK.r, UIStyle.INK.g, UIStyle.INK.b, 0.55), Color.TRANSPARENT, 5, 0, 0, 0)
	)
	UIStyle.style_label(_wallet_label, inter, 48, UIStyle.INK, false)

	# Stack badge (top-center)
	_stack_badge.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(UIStyle.INK, UIStyle.CREAM, 32, 2, 2, 3)
	)
	UIStyle.style_label(_stack_label, inter, 28, UIStyle.CREAM, false)

	_wallet_coin.affordable = true


func _setup_stage_progress_bar() -> void:
	_sb_prog_panel = UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 18, 3, 2, 3)
	_sb_prog_panel_ready = UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.GOLD, 18, 3, 2, 3)
	_sb_prog_bar_bg = UIStyle.make_plaque_style(Color("#12312F"), UIStyle.CREAM, 9, 2, 0, 0)
	_sb_prog_bar_fill = UIStyle.make_plaque_style(UIStyle.GOLD, Color.TRANSPARENT, 7, 0, 0, 0)
	_sb_prog_bar_fill_ready = UIStyle.make_plaque_style(UIStyle.SIGN_YELLOW, Color.TRANSPARENT, 7, 0, 0, 0)

	_stage_progress_panel = PanelContainer.new()
	_stage_progress_panel.name = "StageProgressPanel"
	_stage_progress_panel.anchor_left = 0.0
	_stage_progress_panel.anchor_right = 1.0
	_stage_progress_panel.offset_left = 44.0
	_stage_progress_panel.offset_top = 10.0
	_stage_progress_panel.offset_right = -44.0
	_stage_progress_panel.offset_bottom = 86.0
	_stage_progress_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_progress_panel.add_theme_stylebox_override("panel", _sb_prog_panel)
	_root.add_child(_stage_progress_panel)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 4)
	_stage_progress_panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 3)
	margin.add_child(vbox)

	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 12)
	vbox.add_child(top_row)

	_stage_progress_pct_label = Label.new()
	_stage_progress_pct_label.name = "StageProgressPctLabel"
	_stage_progress_pct_label.custom_minimum_size = Vector2(72.0, 24.0)
	_stage_progress_pct_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_progress_pct_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_progress_pct_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_progress_pct_label.text = "0%"
	UIStyle.style_label(_stage_progress_pct_label, _fonts.get("inter"), 22, UIStyle.SIGN_YELLOW, false)
	top_row.add_child(_stage_progress_pct_label)

	_stage_progress_bar = ProgressBar.new()
	_stage_progress_bar.name = "StageProgressBar"
	_stage_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_stage_progress_bar.custom_minimum_size = Vector2(0.0, 20.0)
	_stage_progress_bar.min_value = 0.0
	_stage_progress_bar.max_value = 100.0
	_stage_progress_bar.value = 0.0
	_stage_progress_bar.show_percentage = false
	_stage_progress_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_progress_bar.add_theme_stylebox_override("background", _sb_prog_bar_bg)
	_stage_progress_bar.add_theme_stylebox_override("fill", _sb_prog_bar_fill)
	top_row.add_child(_stage_progress_bar)

	_stage_progress_missing_label = Label.new()
	_stage_progress_missing_label.name = "StageProgressMissingLabel"
	_stage_progress_missing_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_progress_missing_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_progress_missing_label.clip_text = true
	_stage_progress_missing_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_progress_missing_label.text = ""
	UIStyle.style_label(_stage_progress_missing_label, _fonts.get("cairo"), 18, UIStyle.CREAM, true)
	vbox.add_child(_stage_progress_missing_label)


func _setup_player_name_plaque() -> void:
	_player_name_plaque = PanelContainer.new()
	_player_name_plaque.name = "PlayerNamePlaque"
	_player_name_plaque.anchor_left = 0.0
	_player_name_plaque.anchor_right = 0.0
	_player_name_plaque.offset_left = 44.0
	_player_name_plaque.offset_top = 204.0
	_player_name_plaque.offset_right = 276.0
	_player_name_plaque.offset_bottom = 254.0
	_player_name_plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player_name_plaque.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.CREAM, 16, 2, 1, 3)
	)
	_root.add_child(_player_name_plaque)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 4)
	_player_name_plaque.add_child(margin)

	_player_name_label = Label.new()
	_player_name_label.name = "PlayerNameLabel"
	_player_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_player_name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UIStyle.style_label(_player_name_label, _fonts.get("cairo"), 22, UIStyle.CREAM, true)
	margin.add_child(_player_name_label)


func _setup_floating_pool() -> void:
	var inter: Font = _fonts.get("inter")
	for i in range(FLOAT_POOL_SIZE):
		var lbl := Label.new()
		lbl.visible = false
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		UIStyle.style_label(lbl, inter, 44, UIStyle.SIGN_YELLOW, false)
		lbl.add_theme_color_override("font_outline_color", UIStyle.INK)
		lbl.add_theme_constant_override("outline_size", 9)
		_floating_layer.add_child(lbl)
		_float_pool.append(lbl)
		_float_tweens.append(null)


func _setup_rush_banner() -> void:
	_rush_banner = PanelContainer.new()
	_rush_banner.name = "RushHourBanner"
	_rush_banner.visible = false
	_rush_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush_banner.anchor_left = 0.5
	_rush_banner.anchor_right = 0.5
	_rush_banner.offset_left = -190.0
	_rush_banner.offset_top = 296.0
	_rush_banner.offset_right = 190.0
	_rush_banner.offset_bottom = 356.0
	_rush_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_rush_banner.add_theme_stylebox_override(
		"panel",
		UIStyle.make_plaque_style(UIStyle.RED, UIStyle.GOLD, 26, 3, 2, 4)
	)
	_root.add_child(_rush_banner)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 8)
	_rush_banner.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	hbox.add_theme_constant_override("separation", 14)
	margin.add_child(hbox)

	_rush_timer_label = Label.new()
	_rush_timer_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush_timer_label.text = "0:25"
	UIStyle.style_label(_rush_timer_label, _fonts.get("inter"), 26, UIStyle.CREAM, false)
	hbox.add_child(_rush_timer_label)

	_rush_mult_label = Label.new()
	_rush_mult_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rush_mult_label.text = "x2"
	UIStyle.style_label(_rush_mult_label, _fonts.get("inter"), 28, UIStyle.GOLD, false)
	hbox.add_child(_rush_mult_label)

	var title_lbl := Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.text = "زحمة الفطار"
	UIStyle.style_label(title_lbl, _fonts.get("cairo"), 26, UIStyle.SIGN_YELLOW, true)
	hbox.add_child(title_lbl)


func _setup_zoom_controls() -> void:
	_zoom_controls = VBoxContainer.new()
	_zoom_controls.name = "ZoomControls"
	_zoom_controls.anchor_left = 0.0
	_zoom_controls.anchor_right = 0.0
	_zoom_controls.offset_left = 44.0
	_zoom_controls.offset_top = 268.0
	_zoom_controls.offset_right = 108.0
	_zoom_controls.offset_bottom = 398.0
	_zoom_controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_zoom_controls.add_theme_constant_override("separation", 10)
	_root.add_child(_zoom_controls)

	_zoom_in_btn = _make_zoom_button("ZoomInBtn", "+", _on_zoom_in_pressed)
	_zoom_controls.add_child(_zoom_in_btn)
	_zoom_out_btn = _make_zoom_button("ZoomOutBtn", "-", _on_zoom_out_pressed)
	_zoom_controls.add_child(_zoom_out_btn)

	if _joystick != null and _joystick.has_method("register_blocked_control"):
		_joystick.call("register_blocked_control", _zoom_in_btn)
		_joystick.call("register_blocked_control", _zoom_out_btn)


func _make_zoom_button(btn_name: String, symbol: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.custom_minimum_size = Vector2(60.0, 56.0)
	btn.focus_mode = Control.FOCUS_NONE
	var normal_sb := UIStyle.make_plaque_style(UIStyle.DARK_GREEN, UIStyle.CREAM, 16, 3, 2, 3)
	var pressed_sb := UIStyle.make_plaque_style(UIStyle.TEAL, UIStyle.CREAM, 16, 3, 0, 1)
	UIStyle.apply_button_styles(btn, normal_sb, pressed_sb)
	btn.pressed.connect(callback)

	var lbl := Label.new()
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = symbol
	UIStyle.style_label(lbl, _fonts.get("inter"), 32, UIStyle.SIGN_YELLOW, false)
	btn.add_child(lbl)
	return btn


func _on_zoom_in_pressed() -> void:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if rig != null and rig.has_method("step_zoom_in"):
		rig.call("step_zoom_in")


func _on_zoom_out_pressed() -> void:
	var rig := get_tree().get_first_node_in_group("camera_rig")
	if rig != null and rig.has_method("step_zoom_out"):
		rig.call("step_zoom_out")


func _setup_menu_button() -> void:
	_menu_button = Button.new()
	_menu_button.name = "MenuButton"
	_menu_button.anchor_left = 1.0
	_menu_button.anchor_right = 1.0
	_menu_button.offset_left = -148.0
	_menu_button.offset_top = 220.0
	_menu_button.offset_right = -44.0
	_menu_button.offset_bottom = 316.0
	_menu_button.focus_mode = Control.FOCUS_NONE
	UIStyle.apply_button_styles(
		_menu_button,
		UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 20, 4, 2, 4),
		UIStyle.make_plaque_style(UIStyle.CART_CREAM, UIStyle.INK, 20, 4, 0, 2)
	)
	_menu_button.pressed.connect(open_pause_sheet)
	_root.add_child(_menu_button)

	var icon := MenuIconScript.new()
	icon.name = "MenuIcon"
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.bar_color = UIStyle.INK
	_menu_button.add_child(icon)

	if _joystick != null and _joystick.has_method("register_blocked_control"):
		_joystick.call("register_blocked_control", _menu_button)


func _setup_side_menu_and_drawers() -> void:
	_side_menu = VBoxContainer.new()
	_side_menu.name = "SideMenu"
	_side_menu.anchor_left = 1.0
	_side_menu.anchor_right = 1.0
	_side_menu.offset_left = -196.0
	_side_menu.offset_top = 328.0
	_side_menu.offset_right = -44.0
	_side_menu.offset_bottom = 654.0
	_side_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side_menu.add_theme_constant_override("separation", 12)
	_root.add_child(_side_menu)

	_modals_layer = Control.new()
	_modals_layer.name = "ModalsLayer"
	_modals_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modals_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_modals_layer)

	_upgrades_drawer = UpgradesDrawerScript.new()
	_upgrades_drawer.name = "UpgradesDrawer"
	register_modal_drawer(_upgrades_drawer)

	_daily_goals_drawer = DailyGoalsDrawerScript.new()
	_daily_goals_drawer.name = "DailyGoalsDrawer"
	register_modal_drawer(_daily_goals_drawer)

	_branch_map_drawer = BranchMapDrawerScript.new()
	_branch_map_drawer.name = "BranchMapDrawer"
	register_modal_drawer(_branch_map_drawer)

	_offline_modal = OfflineModalScript.new()
	_offline_modal.name = "OfflineModal"
	register_modal_drawer(_offline_modal)

	_character_drawer = CharacterDrawerScript.new()
	_character_drawer.name = "CharacterDrawer"
	register_modal_drawer(_character_drawer)

	add_side_menu_button("upgrades", "ترقيات", _toggle_upgrades_drawer, UIStyle.DARK_GREEN, UIStyle.SIGN_YELLOW, "UpgradesBtn")
	add_side_menu_button("daily_goals", "مهام", _toggle_daily_goals_drawer, UIStyle.TEAL, UIStyle.CREAM)
	add_side_menu_button("branches", "فروع", _toggle_branch_map_drawer, UIStyle.GOLD, UIStyle.INK, "BranchesBtn")
	add_side_menu_button("character", "شخصيتي", _toggle_character_drawer, UIStyle.RED, UIStyle.CREAM, "CharacterBtn")


func _setup_menu_overlays() -> void:
	_menu_layer = CanvasLayer.new()
	_menu_layer.name = "MenuOverlayLayer"
	_menu_layer.layer = 20
	_menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_menu_layer)

	_main_menu = MainMenuOverlayScript.new()
	_main_menu.name = "MainMenuOverlay"
	_menu_layer.add_child(_main_menu)
	_main_menu.connect("continue_requested", _on_main_menu_continue)
	_main_menu.connect("new_game_requested", _on_main_menu_new_game)
	_main_menu.connect("credits_requested", open_credits)

	_pause_sheet = PauseSheetScript.new()
	_pause_sheet.name = "PauseSheet"
	_menu_layer.add_child(_pause_sheet)
	_pause_sheet.connect("resume_requested", resume_gameplay)
	_pause_sheet.connect("main_menu_requested", open_main_menu)
	_pause_sheet.connect("credits_requested", open_credits)

	_credits_overlay = CreditsOverlayScript.new()
	_credits_overlay.name = "CreditsOverlay"
	_menu_layer.add_child(_credits_overlay)

	if _joystick != null and _joystick.has_method("register_modal"):
		_joystick.call("register_modal", _main_menu)
		_joystick.call("register_modal", _pause_sheet)
		_joystick.call("register_modal", _credits_overlay)


func _on_main_menu_continue() -> void:
	Game.load_game(true)
	if _main_menu != null:
		_main_menu.call("close_menu")
	if _pause_sheet != null:
		_pause_sheet.call("close_sheet")
	if _credits_overlay != null:
		_credits_overlay.call("close_credits")
	if _root != null:
		_root.visible = true
	if get_tree() != null:
		get_tree().paused = false
	if _joystick != null and _joystick.has_method("set_input_blocked"):
		_joystick.call("set_input_blocked", false)
	_sync_all_hud_views()
	Game.notify_gameplay_entered(true)


func _on_main_menu_new_game() -> void:
	Game.start_new_game(true)
	if _main_menu != null:
		_main_menu.call("close_menu")
	if _pause_sheet != null:
		_pause_sheet.call("close_sheet")
	if _credits_overlay != null:
		_credits_overlay.call("close_credits")
	if _root != null:
		_root.visible = true
	if get_tree() != null:
		get_tree().paused = false
	if _joystick != null and _joystick.has_method("set_input_blocked"):
		_joystick.call("set_input_blocked", false)
	_sync_all_hud_views()
	Game.notify_gameplay_entered(false)


func _sync_all_hud_views() -> void:
	_last_cash_bn = Game.cash_bn.clone()
	_unhandled_cash_delta_bn = BigNumberScript.zero()
	for lbl in _float_pool:
		if is_instance_valid(lbl):
			lbl.visible = false
	_refresh_stage()
	_refresh_player_name()
	_refresh_wallet()
	_refresh_stage_progress_bar(true)
	_refresh_daily_badge()
	_refresh_branches_badge()
	var player := get_tree().get_first_node_in_group("player") if get_tree() != null else null
	if player != null and player.has_method("get_stack_count"):
		_refresh_stack(int(player.get_stack_count("")), Game.carry_capacity)
	else:
		_refresh_stack(0, Game.carry_capacity)


func _on_game_reset_or_loaded() -> void:
	close_all_modals()
	_sync_all_hud_views()


func open_upgrades_drawer(tab_id: String = "") -> void:
	if _upgrades_drawer == null:
		return
	close_all_modals(_upgrades_drawer)
	_upgrades_drawer.call("open_drawer", tab_id)


func open_upgrades_for_entry(target_type: String, target_id: String, axis: String = "") -> bool:
	var catalog: Array = Game.get_upgrade_pads_catalog() if Game.has_method("get_upgrade_pads_catalog") else []
	for e_var in catalog:
		if not (e_var is Dictionary):
			continue
		var e: Dictionary = e_var
		if str(e.get("target_type", "")) == target_type and str(e.get("target_id", "")) == target_id and str(e.get("axis", "")) == axis:
			var cid: String = str(e.get("cluster", ""))
			open_upgrades_drawer(cid)
			return true
	open_upgrades_drawer("")
	return false


func _toggle_upgrades_drawer() -> void:
	if _upgrades_drawer.visible:
		_upgrades_drawer.call("close_drawer")
	else:
		close_all_modals(_upgrades_drawer)
		_upgrades_drawer.call("open_drawer")


func _toggle_daily_goals_drawer() -> void:
	if _daily_goals_drawer.visible:
		_daily_goals_drawer.call("close_drawer")
	else:
		close_all_modals(_daily_goals_drawer)
		_daily_goals_drawer.call("open_drawer")


func _toggle_branch_map_drawer() -> void:
	if _branch_map_drawer.visible:
		_branch_map_drawer.call("close_drawer")
	else:
		close_all_modals(_branch_map_drawer)
		_branch_map_drawer.call("open_drawer")


func _toggle_character_drawer() -> void:
	if _character_drawer.visible:
		_character_drawer.call("close_drawer")
	else:
		close_all_modals(_character_drawer)
		_character_drawer.call("open_drawer")


func _refresh_stage() -> void:
	_stage_num_label.text = Game.format_number(Game.get_stage_number())
	_stage_name_label.text = Game.get_stage_name()
	_stage_tag.reset_size()


func _refresh_player_name() -> void:
	if _player_name_label != null:
		_player_name_label.text = Game.player_name
	if _player_name_plaque != null:
		_player_name_plaque.reset_size()


func _refresh_wallet() -> void:
	_wallet_label.text = Game.format_number(Game.cash_bn)


func _refresh_stack(count: int, capacity: int) -> void:
	_stack_label.text = "%s / %s" % [Game.format_number(count), Game.format_number(capacity)]


func _refresh_stage_progress_bar(force: bool = false) -> void:
	_progress_dirty = false
	_progress_refresh_accum = 0.0
	if _stage_progress_panel == null or not Game.has_method("get_stage_progress_info"):
		return
	var info: Dictionary = Game.call("get_stage_progress_info", -1)
	var pct: int = int(info.get("percent", 0))
	var ready: bool = bool(info.get("ready", false))
	var missing_txt: String = str(info.get("missing_text", ""))
	if not force and pct == _last_progress_percent and missing_txt == _last_progress_missing and ready == _last_progress_ready:
		return
	_last_progress_percent = pct
	_last_progress_missing = missing_txt
	_last_progress_ready = ready
	_progress_refresh_count += 1

	_stage_progress_bar.value = float(pct)
	_stage_progress_pct_label.text = "%d%%" % pct
	_stage_progress_missing_label.text = missing_txt
	_stage_progress_panel.add_theme_stylebox_override("panel", _sb_prog_panel_ready if ready else _sb_prog_panel)
	_stage_progress_bar.add_theme_stylebox_override("fill", _sb_prog_bar_fill_ready if ready else _sb_prog_bar_fill)
	_stage_progress_missing_label.add_theme_color_override("font_color", UIStyle.SIGN_YELLOW if ready else UIStyle.CREAM)


func _refresh_daily_badge() -> void:
	set_side_button_badge("daily_goals", DailyGoalsDrawerScript.has_claimable_goal())


func _refresh_branches_badge() -> void:
	set_side_button_badge("branches", BranchMapDrawerScript.has_branch_notification())


func _flush_hud_refresh() -> void:
	_ui_refresh_accum = 0.0
	_ui_dirty = false
	_refresh_wallet()
	_refresh_branches_badge()
	_hud_refresh_count += 1


func _on_cash_changed(_total: int) -> void:
	var cur_bn := Game.cash_bn.clone()
	var delta_bn := cur_bn.sub(_last_cash_bn)
	_last_cash_bn = cur_bn
	_ui_dirty = true
	_progress_dirty = true

	if delta_bn.is_positive():
		_unhandled_cash_delta_bn = _unhandled_cash_delta_bn.add(delta_bn)
		if not _flush_float_queued:
			_flush_float_queued = true
			call_deferred("_flush_unhandled_cash_float")


func _on_loop_cash_collected(amount: Variant, world_pos: Vector3) -> void:
	var amt_bn: BigNumberScript = BigNumberScript.from_variant(amount)
	if not amt_bn.is_positive():
		return
	_unhandled_cash_delta_bn = _unhandled_cash_delta_bn.sub_clamped(amt_bn)
	var screen_pos := _world_to_screen(world_pos + Vector3(0.0, 0.8, 0.0))
	_spawn_floating_cash(amt_bn, screen_pos)


func _flush_unhandled_cash_float() -> void:
	_flush_float_queued = false
	if _unhandled_cash_delta_bn.is_positive():
		var amount_bn := _unhandled_cash_delta_bn.clone()
		_unhandled_cash_delta_bn = BigNumberScript.zero()
		_spawn_floating_cash(amount_bn, _fallback_float_screen_pos())


func _on_stack_changed(_kind: String, count: int, capacity: int) -> void:
	_refresh_stack(count, capacity)


func _on_upgrade_changed(_id: String, _level: int) -> void:
	_flush_hud_refresh()
	_progress_dirty = true
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("get_stack_count"):
		var cnt: int = int(player.get_stack_count(""))
		_refresh_stack(cnt, Game.carry_capacity)


func _on_sub_upgrade_completed(_sub_id: String = "") -> void:
	_flush_hud_refresh()
	_progress_dirty = true


func _on_progression_dirty(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	_progress_dirty = true


func _on_mission_completed(_mid: String) -> void:
	_progress_dirty = true
	_refresh_daily_badge()


func _on_stage_changed(_stage_number: int, _stage_name: String, _is_transformation: bool) -> void:
	_refresh_stage()
	_refresh_player_name()
	_flush_hud_refresh()
	_refresh_stage_progress_bar(true)
	var player := get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("get_stack_count"):
		var cnt: int = int(player.get_stack_count(""))
		_refresh_stack(cnt, Game.carry_capacity)


func _on_character_customized(_char_id: String, _skin_id: String, _outfit_id: String, _display_name: String) -> void:
	_refresh_player_name()


func _on_rush_hour_changed(active: bool, remaining_sec: float, multiplier: float) -> void:
	_rush_active = active
	_rush_remaining = maxf(0.0, remaining_sec)
	_rush_banner.visible = active
	if active:
		var mult_int: int = int(round(multiplier))
		_rush_mult_label.text = "x%s" % Game.format_number(maxi(2, mult_int))
		var sec_ceil: int = maxi(0, ceili(_rush_remaining))
		_rush_last_sec = sec_ceil
		_rush_timer_label.text = _format_mm_ss(sec_ceil)
	else:
		_rush_last_sec = -1


func _on_daily_goals_updated() -> void:
	_refresh_daily_badge()


func _on_prestige_completed(_gen: int, _mult: float) -> void:
	_flush_hud_refresh()
	_refresh_stage_progress_bar(true)


func _format_mm_ss(total_sec: int) -> String:
	var mins: int = total_sec / 60
	var secs: int = total_sec % 60
	return "%d:%02d" % [mins, secs]


func _world_to_screen(world_pos: Vector3) -> Vector2:
	var cam := get_viewport().get_camera_3d()
	if cam != null and not cam.is_position_behind(world_pos):
		return cam.unproject_position(world_pos)
	return _fallback_float_screen_pos()


func _fallback_float_screen_pos() -> Vector2:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var cam := get_viewport().get_camera_3d()
	if player != null and cam != null:
		var pos := player.global_position + Vector3(0.0, 1.8, 0.0)
		if not cam.is_position_behind(pos):
			return cam.unproject_position(pos)
	return Vector2(_wallet.global_position.x + _wallet.size.x * 0.5, _wallet.global_position.y + _wallet.size.y + 36.0)


func _spawn_floating_cash(amount_val: Variant, screen_pos: Vector2) -> void:
	var idx: int = _float_cursor
	_float_cursor = (_float_cursor + 1) % FLOAT_POOL_SIZE

	var lbl: Label = _float_pool[idx]
	var prev_tween: Tween = _float_tweens[idx]
	if prev_tween != null and prev_tween.is_valid():
		prev_tween.kill()

	lbl.text = "+%s" % Game.format_number(amount_val)
	lbl.reset_size()
	var half_w: float = maxf(60.0, lbl.size.x * 0.5)
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var clamped_x: float = clampf(screen_pos.x - half_w, 24.0, vp_size.x - half_w * 2.0 - 24.0)
	var clamped_y: float = clampf(screen_pos.y - 24.0, 120.0, vp_size.y - 120.0)

	lbl.position = Vector2(clamped_x, clamped_y)
	lbl.modulate = Color(1.0, 1.0, 1.0, 1.0)
	lbl.scale = Vector2(0.85, 0.85)
	lbl.visible = true

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", clamped_y - 88.0, 0.85).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "scale", Vector2(1.05, 1.05), 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.45).set_delay(0.4)
	tw.chain().tween_callback(func() -> void: lbl.visible = false)
	_float_tweens[idx] = tw
