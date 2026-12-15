extends Area3D

## Floor pad (Stage Progression Pad OR Pooled Ground Upgrade Pad).
## Stage pads fill gradually (batched every 0.10 s) and call Game.complete_pad().
## Upgrade pads replace the old UpgradesDrawer: standing on them buys via exact Game.buy_*()
## with batched 0.10 s ticks and hold-to-upgrade repeating every ~0.16 s until cash runs out,
## maxed, locked, or the player leaves.

const UIStyle := preload("res://scripts/ui/ui_style.gd")
const BigNumberScript := preload("res://scripts/core/big_number.gd")
const CoinIcon := preload("res://scripts/ui/coin_icon.gd")
const LockIcon := preload("res://scripts/ui/lock_icon.gd")

const PAY_BATCH_INTERVAL: float = 0.10
const HOLD_REPEAT_INTERVAL: float = 0.16
const UPGRADE_FIRST_BUY_DELAY: float = 0.12
const UI_REFRESH_INTERVAL: float = 0.12

enum Mode {
	STAGE_PAD = 0,
	UPGRADE_PAD = 1,
}

enum State {
	LOCKED = 0,
	FILLING = 1,
	UNLOCKED = 2,
}

const AXIS_LABELS_AR := {
	"speed": "سرعة",
	"capacity": "سعة",
	"quality": "جودة",
}

@export var pad_id: String = "upgrade_capacity"
@export var pad_size: float = 1.6
@export var interact_radius: float = 1.55
@export var pay_duration: float = 1.0

@onready var _mesh: MeshInstance3D = $TileMesh
@onready var _col_shape: CollisionShape3D = $CollisionShape3D
@onready var _chip_layer: CanvasLayer = $ChipLayer
@onready var _chip_root: Control = $ChipLayer/ChipRoot
@onready var _cost_chip: PanelContainer = $ChipLayer/ChipRoot/CostChip
@onready var _coin_icon: CoinIcon = $ChipLayer/ChipRoot/CostChip/Margin/HBox/CoinIcon
@onready var _cost_label: Label = $ChipLayer/ChipRoot/CostChip/Margin/HBox/CostLabel
@onready var _pad_label: Label = $ChipLayer/ChipRoot/PadLabel

var _lock_icon: LockIcon = null
var _mode: int = Mode.STAGE_PAD
var _state: int = State.LOCKED
var _total_cost: int = 40
var _paid: int = 0
var _total_cost_bn: Variant = 40
var _paid_bn: Variant = 0
var _pay_batch_timer: float = 0.0
var _spend_call_count: int = 0
var _visuals_dirty: bool = false
var _ui_refresh_timer: float = 0.0
var _reconfigure_cooldown: float = 0.0
var _player_inside: bool = false
var _player_ref: Node3D = null
var _shader_mat: ShaderMaterial = null
var _fonts: Dictionary = {}

# Upgrade-pad cluster state
var _cluster_id: String = ""
var _cluster_entries: Array = []
var _active_entry: Dictionary = {}
var _focused_entry_id: String = ""
var _hold_pinned_entry_id: String = ""
var _hold_wait_for_exit: bool = false
var _hold_active: bool = false
var _hold_accum: float = 0.0
var _hold_first_bought: bool = false
var _hold_purchase_count: int = 0
var _upgrade_fill_progress: float = 0.0

var _chip_style_affordable: StyleBoxFlat
var _chip_style_poor: StyleBoxFlat
var _chip_style_compact_affordable: StyleBoxFlat
var _chip_style_compact_poor: StyleBoxFlat


func _ready() -> void:
	if not is_in_group("unlock_pad"):
		add_to_group("unlock_pad")

	monitoring = true
	monitorable = false
	collision_layer = 0
	collision_mask = 0xFFFFFFFF

	_fonts = UIStyle.get_fonts()
	_setup_material()
	_setup_chip_ui()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	Game.cash_changed.connect(_on_cash_changed)
	Game.pad_completed.connect(_on_pad_completed)
	Game.upgrade_changed.connect(_on_progression_changed)
	Game.station_upgraded.connect(_on_progression_changed)
	Game.helper_unlocked.connect(_on_progression_changed)
	if Game.has_signal("conveyor_unlocked"):
		Game.conveyor_unlocked.connect(_on_progression_changed)
	if Game.has_signal("sub_upgrade_completed"):
		Game.sub_upgrade_completed.connect(_on_progression_changed)
	Game.decor_unlocked.connect(_on_progression_changed)
	if Game.has_signal("mission_completed"):
		Game.mission_completed.connect(_on_progression_changed)

	if _mode == Mode.UPGRADE_PAD:
		_apply_upgrade_pad_sizing()
		_refresh_upgrade_target()
		_update_visuals()
	else:
		reconfigure(pad_id)


func is_upgrade_pad() -> bool:
	return _mode == Mode.UPGRADE_PAD


func get_cluster_id() -> String:
	return _cluster_id


func get_active_entry() -> Dictionary:
	return _active_entry


func is_lock_icon_visible() -> bool:
	return _lock_icon != null and _lock_icon.visible


func get_displayed_cost_text() -> String:
	return _cost_label.text if _cost_label != null else ""


func get_displayed_label_text() -> String:
	return _pad_label.text if _pad_label != null else ""


func is_hold_repeating() -> bool:
	return _hold_active


func get_hold_purchase_count() -> int:
	return _hold_purchase_count


func reconfigure(new_pad_id: String) -> void:
	_mode = Mode.STAGE_PAD
	_cluster_id = ""
	_cluster_entries = []
	_active_entry = {}
	_focused_entry_id = ""
	_reset_hold_state()
	pad_id = new_pad_id
	pad_size = 1.6
	interact_radius = 1.55
	_pay_batch_timer = 0.0
	if not is_node_ready():
		return

	_apply_stage_pad_sizing()
	_pay_batch_timer = 0.0
	_reconfigure_cooldown = 0.9

	if Game.has_method("pad_cost_bn"):
		_total_cost_bn = Game.call("pad_cost_bn", pad_id)
	else:
		_total_cost_bn = maxi(1, Game.pad_cost(pad_id))
	if _total_cost_bn is int:
		_total_cost_bn = maxi(1, int(_total_cost_bn))
	_total_cost = _bn_to_clamped_int(_total_cost_bn, 1)

	if Game.is_pad_completed(pad_id):
		_paid_bn = _bn_clone(_total_cost_bn)
		_paid = _total_cost
		_state = State.UNLOCKED
	else:
		if Game.has_method("get_pad_paid_bn"):
			_paid_bn = Game.call("get_pad_paid_bn", pad_id)
		else:
			_paid_bn = maxi(0, Game.get_pad_paid(pad_id))
		_paid_bn = _bn_min(_total_cost_bn, _paid_bn)
		if _bn_is_zero_or_neg(_paid_bn):
			_paid_bn = 0 if _total_cost_bn is int else _bn_zero_like(_total_cost_bn)
			_state = State.LOCKED
		else:
			_state = State.FILLING
		_paid = _bn_to_clamped_int(_paid_bn, 0)

	_refresh_label_text()
	_update_visuals()


func configure_upgrade_cluster(cluster_id: String, entries: Array) -> void:
	_mode = Mode.UPGRADE_PAD
	_cluster_id = cluster_id
	_cluster_entries = entries.duplicate(true)
	_focused_entry_id = ""
	_reset_hold_state()
	pad_id = "cluster_" + cluster_id
	pad_size = 1.25
	interact_radius = 0.92
	_reconfigure_cooldown = 0.25
	if not is_node_ready():
		return
	_apply_upgrade_pad_sizing()
	_refresh_upgrade_target()
	_update_visuals()


func focus_entry(target_type: String, target_id: String, axis: String = "") -> bool:
	if _mode != Mode.UPGRADE_PAD:
		return false
	for e_var in _cluster_entries:
		if not (e_var is Dictionary):
			continue
		var e: Dictionary = e_var
		if str(e.get("target_type", "")) == target_type and str(e.get("target_id", "")) == target_id and str(e.get("axis", "")) == axis:
			_focused_entry_id = str(e.get("id", ""))
			_active_entry = e
			_reconfigure_cooldown = 0.0
			_reset_hold_state()
			_update_visuals()
			return true
	return false


func clear_focus() -> void:
	_focused_entry_id = ""
	if _mode == Mode.UPGRADE_PAD and is_node_ready():
		_refresh_upgrade_target()
		_update_visuals()


func is_unlocked() -> bool:
	if _mode == Mode.UPGRADE_PAD:
		return _active_entry.is_empty() or _is_entry_maxed(_active_entry)
	return _state == State.UNLOCKED


func is_soft_gate_met() -> bool:
	if _mode == Mode.UPGRADE_PAD:
		if _active_entry.is_empty():
			return false
		return _is_entry_level_ok(_active_entry) and _is_entry_reqs_ok(_active_entry)
	return Game.is_pad_soft_gate_met(pad_id)


func is_locked_display() -> bool:
	if _mode == Mode.UPGRADE_PAD:
		if _active_entry.is_empty() or _is_entry_maxed(_active_entry):
			return false
		return not is_soft_gate_met()
	return _state != State.UNLOCKED and not is_soft_gate_met()


func get_spend_call_count() -> int:
	return _spend_call_count


func get_remaining_cost() -> int:
	return _bn_to_clamped_int(get_remaining_cost_bn(), 0)


func get_remaining_cost_bn() -> Variant:
	if _mode == Mode.UPGRADE_PAD:
		if _active_entry.is_empty() or _is_entry_maxed(_active_entry):
			return BigNumberScript.zero()
		return _get_entry_cost_bn(_active_entry)
	var rem: Variant = _bn_sub(_total_cost_bn, _paid_bn)
	if _bn_is_zero_or_neg(rem):
		return 0 if _total_cost_bn is int else _bn_zero_like(_total_cost_bn)
	return rem


func is_affordable() -> bool:
	if not is_visible_in_tree():
		return false
	if _mode == Mode.UPGRADE_PAD:
		if _active_entry.is_empty() or _is_entry_maxed(_active_entry):
			return false
		if not is_soft_gate_met():
			return false
		return _is_entry_affordable(_active_entry)
	if _state == State.UNLOCKED:
		return false
	if not is_soft_gate_met():
		return false
	var remaining: Variant = get_remaining_cost_bn()
	var cash_val: Variant = _get_cash_val()
	return _bn_cmp(cash_val, remaining) >= 0 or (_state == State.FILLING and not _bn_is_zero_or_neg(cash_val))


func _physics_process(delta: float) -> void:
	if _mode == Mode.UPGRADE_PAD:
		_physics_process_upgrade_pad(delta)
		return

	if _reconfigure_cooldown > 0.0:
		_reconfigure_cooldown = maxf(0.0, _reconfigure_cooldown - delta)
		_pay_batch_timer = 0.0
		return
	if _state == State.UNLOCKED or not is_visible_in_tree():
		_pay_batch_timer = 0.0
		return
	if not is_soft_gate_met():
		_pay_batch_timer = 0.0
		return

	if not _is_player_near_pad():
		_pay_batch_timer = 0.0
		return

	var remaining: Variant = get_remaining_cost_bn()
	if _bn_is_zero_or_neg(remaining):
		_complete()
		return

	var cash_val: Variant = _get_cash_val()
	if _bn_is_zero_or_neg(cash_val):
		_pay_batch_timer = 0.0
		return

	if _state != State.FILLING:
		_state = State.FILLING
		_update_visuals()

	_pay_batch_timer += delta
	if _pay_batch_timer < PAY_BATCH_INTERVAL:
		return

	var batch_dt: float = _pay_batch_timer
	_pay_batch_timer = 0.0
	var frac: float = clampf(batch_dt / maxf(0.2, pay_duration), 0.0, 1.0)
	var step: Variant = _bn_mul_float_ceil(_total_cost_bn, frac)
	var max_payable: Variant = _bn_min(remaining, cash_val)
	step = _bn_min(step, max_payable)
	if _bn_is_zero_or_neg(step):
		return

	if _try_spend_val(step):
		_paid_bn = _bn_min(_total_cost_bn, _bn_add(_paid_bn, step))
		_paid = _bn_to_clamped_int(_paid_bn, 0)
		_set_pad_paid_val(pad_id, _paid_bn)
		_update_visuals()
		if _bn_cmp(_paid_bn, _total_cost_bn) >= 0:
			_complete()


func _physics_process_upgrade_pad(delta: float) -> void:
	if _reconfigure_cooldown > 0.0:
		_reconfigure_cooldown = maxf(0.0, _reconfigure_cooldown - delta)
		return
	if not is_visible_in_tree():
		_reset_hold_state()
		return

	if not _is_player_near_pad():
		if _hold_active or _upgrade_fill_progress > 0.0 or not _hold_pinned_entry_id.is_empty() or _hold_wait_for_exit:
			_reset_hold_state()
			_refresh_upgrade_target()
			_update_visuals()
		return

	if _hold_wait_for_exit:
		_hold_active = false
		_hold_accum = 0.0
		_upgrade_fill_progress = 0.0
		return

	if _active_entry.is_empty():
		_refresh_upgrade_target()
		if _active_entry.is_empty():
			_reset_hold_state()
			return

	# Cannot buy while locked, maxed, or unaffordable
	if _is_entry_maxed(_active_entry) or not is_soft_gate_met() or not _is_entry_affordable(_active_entry):
		if _hold_active or _upgrade_fill_progress > 0.0:
			_hold_active = false
			_hold_accum = 0.0
			_upgrade_fill_progress = 0.0
			_update_visuals()
		return

	if not _hold_active:
		_hold_active = true
		_hold_accum = 0.0
		_hold_first_bought = false
		_hold_purchase_count = 0
		_hold_pinned_entry_id = str(_active_entry.get("id", ""))

	_hold_accum += delta
	var threshold: float = HOLD_REPEAT_INTERVAL if _hold_first_bought else UPGRADE_FIRST_BUY_DELAY
	_upgrade_fill_progress = clampf(_hold_accum / maxf(0.05, threshold), 0.0, 1.0)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("pad_state", State.FILLING)
		_shader_mat.set_shader_parameter("progress", _upgrade_fill_progress)

	if _hold_accum < threshold:
		return

	_hold_accum -= threshold
	var bought: bool = _execute_entry_purchase(_active_entry)
	if bought:
		_spend_call_count += 1
		_hold_first_bought = true
		_hold_purchase_count += 1
		_upgrade_fill_progress = 0.0
		if _is_entry_maxed(_active_entry):
			# Stop hold cleanly until player exits pad (or focus_entry is called)
			_hold_wait_for_exit = true
			if _focused_entry_id == str(_active_entry.get("id", "")):
				_focused_entry_id = ""
			_hold_pinned_entry_id = ""
			_hold_active = false
			_hold_accum = 0.0
			_refresh_upgrade_target()
		elif not _is_entry_affordable(_active_entry) or not is_soft_gate_met():
			_hold_active = false
			_hold_accum = 0.0
		_update_visuals()
	else:
		_hold_active = false
		_hold_accum = 0.0
		_upgrade_fill_progress = 0.0
		_update_visuals()


func _reset_hold_state() -> void:
	_hold_active = false
	_hold_accum = 0.0
	_hold_first_bought = false
	_hold_pinned_entry_id = ""
	_hold_wait_for_exit = false
	_upgrade_fill_progress = 0.0


func _is_player_near_pad() -> bool:
	var p := _get_player()
	if p != null:
		var dx := p.global_position.x - global_position.x
		var dz := p.global_position.z - global_position.z
		if dx * dx + dz * dz <= interact_radius * interact_radius:
			return true
		if _mode == Mode.UPGRADE_PAD:
			return false
	return _player_inside


func _process(delta: float) -> void:
	_ui_refresh_timer += delta
	if _visuals_dirty and _ui_refresh_timer >= UI_REFRESH_INTERVAL:
		_visuals_dirty = false
		_ui_refresh_timer = 0.0
		if _mode == Mode.UPGRADE_PAD and not _hold_active:
			_refresh_upgrade_target()
		_update_visuals()

	var hide_chip: bool = (not is_visible_in_tree()) or (_state == State.UNLOCKED) or (_mode == Mode.UPGRADE_PAD and (_active_entry.is_empty() or _is_entry_maxed(_active_entry)))
	if hide_chip:
		_chip_root.visible = false
		return

	var cam := get_viewport().get_camera_3d()
	if cam == null:
		_chip_root.visible = false
		return

	var world_pos := global_position + Vector3(0.0, 0.22 if _mode == Mode.UPGRADE_PAD else 0.25, 0.0)
	if cam.is_position_behind(world_pos):
		_chip_root.visible = false
		return

	_chip_root.visible = true
	_chip_root.position = cam.unproject_position(world_pos)


func _setup_material() -> void:
	if _mesh.mesh is PlaneMesh:
		var plane := (_mesh.mesh as PlaneMesh).duplicate() as PlaneMesh
		plane.size = Vector2(pad_size, pad_size)
		_mesh.mesh = plane
	if _mesh.material_override is ShaderMaterial:
		_shader_mat = (_mesh.material_override as ShaderMaterial).duplicate()
		_mesh.material_override = _shader_mat


func _apply_stage_pad_sizing() -> void:
	if _mesh != null and _mesh.mesh is PlaneMesh:
		(_mesh.mesh as PlaneMesh).size = Vector2(1.6, 1.6)
	if _col_shape != null and _col_shape.shape is BoxShape3D:
		var bs := (_col_shape.shape as BoxShape3D).duplicate() as BoxShape3D
		bs.size = Vector3(2.0, 1.4, 2.0)
		_col_shape.shape = bs
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("border_color", Color(0.180, 0.478, 0.455, 1.0))
	if _cost_chip != null:
		_cost_chip.custom_minimum_size = Vector2(190.0, 72.0)
		_cost_chip.offset_left = -95.0
		_cost_chip.offset_top = -36.0
		_cost_chip.offset_right = 95.0
		_cost_chip.offset_bottom = 36.0
	if _coin_icon != null:
		_coin_icon.custom_minimum_size = Vector2(44.0, 44.0)
	if _lock_icon != null:
		_lock_icon.custom_minimum_size = Vector2(36.0, 36.0)
	if _cost_label != null:
		UIStyle.style_label(_cost_label, _fonts.get("inter"), 32, UIStyle.INK, false)
	if _pad_label != null:
		_pad_label.offset_left = -150.0
		_pad_label.offset_top = 40.0
		_pad_label.offset_right = 150.0
		_pad_label.offset_bottom = 110.0
		UIStyle.style_label(_pad_label, _fonts.get("cairo"), 24, UIStyle.CREAM, true)
		_pad_label.add_theme_color_override("font_outline_color", UIStyle.INK)
		_pad_label.add_theme_constant_override("outline_size", 7)


func _apply_upgrade_pad_sizing() -> void:
	if _mesh != null and _mesh.mesh is PlaneMesh:
		(_mesh.mesh as PlaneMesh).size = Vector2(1.25, 1.25)
	if _col_shape != null and _col_shape.shape is BoxShape3D:
		var bs := (_col_shape.shape as BoxShape3D).duplicate() as BoxShape3D
		bs.size = Vector3(1.5, 1.4, 1.5)
		_col_shape.shape = bs
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("border_color", Color(0.24, 0.40, 0.28, 1.0))
	if _cost_chip != null:
		_cost_chip.custom_minimum_size = Vector2(130.0, 48.0)
		_cost_chip.offset_left = -65.0
		_cost_chip.offset_top = -24.0
		_cost_chip.offset_right = 65.0
		_cost_chip.offset_bottom = 24.0
	if _coin_icon != null:
		_coin_icon.custom_minimum_size = Vector2(26.0, 26.0)
	if _lock_icon != null:
		_lock_icon.custom_minimum_size = Vector2(24.0, 24.0)
	if _cost_label != null:
		UIStyle.style_label(_cost_label, _fonts.get("inter"), 22, UIStyle.INK, false)
	if _pad_label != null:
		_pad_label.offset_left = -128.0
		_pad_label.offset_top = 26.0
		_pad_label.offset_right = 128.0
		_pad_label.offset_bottom = 92.0
		UIStyle.style_label(_pad_label, _fonts.get("cairo"), 18, UIStyle.CREAM, true)
		_pad_label.add_theme_color_override("font_outline_color", UIStyle.INK)
		_pad_label.add_theme_constant_override("outline_size", 5)


func _setup_chip_ui() -> void:
	_chip_layer.layer = 0
	_chip_root.layout_direction = Control.LAYOUT_DIRECTION_LTR
	var cairo: Font = _fonts.get("cairo")
	var inter: Font = _fonts.get("inter")

	_chip_style_affordable = UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 36, 4, 2, 4)
	_chip_style_poor = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 36, 4, 2, 4)
	_chip_style_compact_affordable = UIStyle.make_plaque_style(UIStyle.CREAM, UIStyle.INK, 22, 3, 1, 3)
	_chip_style_compact_poor = UIStyle.make_plaque_style(UIStyle.GREY_FILL, UIStyle.GREY_INK, 22, 3, 1, 3)

	var hbox := _cost_chip.get_node_or_null("Margin/HBox") as HBoxContainer
	if hbox != null:
		_lock_icon = LockIcon.new()
		_lock_icon.name = "LockIcon"
		_lock_icon.custom_minimum_size = Vector2(28.0, 28.0)
		_lock_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_lock_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_lock_icon.visible = false
		hbox.add_child(_lock_icon)
		hbox.move_child(_lock_icon, 0)

	UIStyle.style_label(_cost_label, inter, 32, UIStyle.INK, false)
	UIStyle.style_label(_pad_label, cairo, 24, UIStyle.CREAM, true)
	_pad_label.add_theme_color_override("font_outline_color", UIStyle.INK)
	_pad_label.add_theme_constant_override("outline_size", 7)
	_refresh_label_text()


# ---------------------------------------------------------------------------
# Upgrade-Pad Cluster Target Selection & Purchase Execution
# ---------------------------------------------------------------------------

func _refresh_upgrade_target() -> void:
	if _mode != Mode.UPGRADE_PAD:
		return

	# 1. Explicit focus or active hold pin takes priority while still valid/unmaxed
	var pin_id: String = _focused_entry_id if not _focused_entry_id.is_empty() else _hold_pinned_entry_id
	if not pin_id.is_empty():
		for e_var in _cluster_entries:
			if e_var is Dictionary and str((e_var as Dictionary).get("id", "")) == pin_id:
				var e: Dictionary = e_var
				if not _is_entry_maxed(e):
					_active_entry = e
					_state = State.FILLING if _hold_active else State.LOCKED
					return
				else:
					if _focused_entry_id == pin_id:
						_focused_entry_id = ""
					if _hold_pinned_entry_id == pin_id:
						_hold_pinned_entry_id = ""

	var player_lvl: int = Game.get_player_level()
	var best_avail: Dictionary = {}
	var best_avail_cost: BigNumberScript = null
	var best_avail_prio: int = 999

	var best_locked: Dictionary = {}
	var best_locked_lvl: int = 999
	var best_locked_reqs_only: Dictionary = {}

	for e_var in _cluster_entries:
		if not (e_var is Dictionary):
			continue
		var e: Dictionary = e_var
		if _is_entry_maxed(e):
			continue

		var is_minor: bool = bool(e.get("is_minor", false))
		var req_lvl: int = _get_entry_unlock_level(e)
		if is_minor and req_lvl > player_lvl:
			continue

		var lvl_ok: bool = _is_entry_level_ok(e)
		var reqs_ok: bool = _is_entry_reqs_ok(e)
		if lvl_ok and reqs_ok:
			var cost_bn := _get_entry_cost_bn(e)
			var prio: int = int(e.get("priority", 20))
			# Prioritize current stage's branch manager on Stages 7..16
			if str(e.get("target_type", "")) == "helper" and str(e.get("target_id", "")) == ("branch_manager_%d" % Game.current_stage):
				if Game.helper_level(str(e.get("target_id", ""))) == 0:
					prio = 3
			# Pick cheapest overall; use priority tie-breaker for prerequisite subs & conveyors
			var better := false
			if best_avail.is_empty():
				better = true
			elif prio < 10 and best_avail_prio >= 10:
				better = true
			elif prio >= 10 and best_avail_prio < 10:
				better = false
			elif cost_bn.lt(best_avail_cost):
				better = true
			if better:
				best_avail = e
				best_avail_cost = cost_bn
				best_avail_prio = prio
		else:
			if lvl_ok and not reqs_ok:
				if best_locked_reqs_only.is_empty():
					best_locked_reqs_only = e
			elif req_lvl < best_locked_lvl:
				best_locked_lvl = req_lvl
				best_locked = e

	if not best_avail.is_empty():
		_active_entry = best_avail
		_state = State.FILLING if _hold_active else State.LOCKED
	elif not best_locked_reqs_only.is_empty():
		_active_entry = best_locked_reqs_only
		_state = State.LOCKED
	elif not best_locked.is_empty():
		_active_entry = best_locked
		_state = State.LOCKED
	else:
		_active_entry = {}
		_state = State.UNLOCKED


func _is_entry_maxed(e: Dictionary) -> bool:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	var axis: String = str(e.get("axis", ""))
	match tt:
		"upgrade":
			return Game.is_upgrade_maxed(tid)
		"sub_upgrade":
			return Game.is_sub_upgrade_completed(tid)
		"station":
			return Game.is_station_upgrade_maxed(tid, axis)
		"conveyor":
			return Game.is_conveyor_unlocked(tid)
		"helper":
			return Game.is_helper_maxed(tid)
		"decor":
			return Game.is_decor_unlocked(Game.current_stage, tid)
	return true


func _get_entry_unlock_level(e: Dictionary) -> int:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	match tt:
		"upgrade":
			return Game.get_upgrade_unlock_level(tid)
		"sub_upgrade":
			var scfg: Dictionary = Game._sub_upgrades_cfg.get(tid, {})
			return maxi(1, int(scfg.get("unlock_level", e.get("unlock_level", 1))))
		"station":
			return Game.get_station_unlock_level(tid)
		"conveyor":
			return Game.get_conveyor_unlock_level(tid)
		"helper":
			return Game.get_helper_unlock_level(tid)
		"decor":
			return Game.get_decor_unlock_level(tid)
	return maxi(1, int(e.get("unlock_level", 1)))


func _is_entry_level_ok(e: Dictionary) -> bool:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	match tt:
		"upgrade":
			return Game.is_upgrade_unlocked_for_level(tid)
		"sub_upgrade":
			return Game.get_player_level() >= _get_entry_unlock_level(e)
		"station":
			return Game.is_station_unlocked_for_level(tid)
		"conveyor":
			return Game.is_conveyor_unlocked_for_level(tid)
		"helper":
			return Game.is_helper_unlocked_for_level(tid)
		"decor":
			return Game.is_decor_unlocked_for_level(tid)
	return true


func _is_entry_reqs_ok(e: Dictionary) -> bool:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	match tt:
		"upgrade":
			return Game.is_upgrade_requirements_met(tid)
		"sub_upgrade":
			return Game.is_sub_upgrade_unlocked(tid)
		"station":
			return Game.is_station_unlocked(tid)
		"conveyor":
			return Game.is_conveyor_requirements_met(tid)
		"helper":
			return true
		"decor":
			return true
	return true


func _get_entry_missing_reqs_text(e: Dictionary) -> String:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	match tt:
		"upgrade":
			return Game.get_upgrade_missing_text(tid)
		"sub_upgrade":
			var scfg: Dictionary = Game._sub_upgrades_cfg.get(tid, {})
			var reqs: Variant = scfg.get("requires", [])
			if reqs is Array:
				return Game.get_missing_requirements_text(reqs as Array)
			return ""
		"station":
			if not Game.is_station_unlocked(tid):
				var st_lbl: String = str(Game._stations_cfg.get(tid, {}).get("label", tid))
				return "يتطلب: فتح %s" % st_lbl
			return ""
		"conveyor":
			return Game.get_conveyor_missing_text(tid)
	return ""


func _get_entry_cost_bn(e: Dictionary) -> BigNumberScript:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	var axis: String = str(e.get("axis", ""))
	match tt:
		"upgrade":
			return Game.upgrade_cost_bn(tid)
		"sub_upgrade":
			return Game.sub_upgrade_cost_bn(tid)
		"station":
			return Game.station_upgrade_cost_bn(tid, axis)
		"conveyor":
			return Game.conveyor_upgrade_cost_bn(tid)
		"helper":
			return Game.helper_upgrade_cost_bn(tid)
		"decor":
			return Game.decor_cash_cost_bn(Game.current_stage, tid)
	return BigNumberScript.zero()


func _is_entry_affordable(e: Dictionary) -> bool:
	var cost_bn := _get_entry_cost_bn(e)
	if not Game.cash_bn.gte(cost_bn):
		return false
	if str(e.get("target_type", "")) == "decor":
		var tid: String = str(e.get("target_id", ""))
		var tok_cost: int = int(Game._decor_cfg.get(tid, {}).get("token_cost", 1))
		if Game.decor_tokens < tok_cost:
			return false
	return true


func _execute_entry_purchase(e: Dictionary) -> bool:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	var axis: String = str(e.get("axis", ""))
	match tt:
		"upgrade":
			return Game.buy_upgrade(tid)
		"sub_upgrade":
			return Game.buy_sub_upgrade(tid)
		"station":
			return Game.buy_station_upgrade(tid, axis)
		"conveyor":
			return Game.buy_conveyor_upgrade(tid)
		"helper":
			return Game.buy_helper_upgrade(tid)
		"decor":
			return Game.buy_decor(Game.current_stage, tid)
	return false


func _get_entry_display_info(e: Dictionary) -> Dictionary:
	var tt: String = str(e.get("target_type", ""))
	var tid: String = str(e.get("target_id", ""))
	var axis: String = str(e.get("axis", ""))
	var title_ar: String = tid
	var lv_line: String = ""
	match tt:
		"upgrade":
			title_ar = str(Game._upgrades_cfg.get(tid, {}).get("label", tid))
			var cl: int = Game.upgrade_level(tid)
			lv_line = "Lv %s -> %s" % [Game.format_number(cl), Game.format_number(cl + 1)]
		"sub_upgrade":
			title_ar = str(Game._sub_upgrades_cfg.get(tid, {}).get("label", tid))
			lv_line = "0 -> 1"
		"station":
			var st_lbl: String = str(Game._stations_cfg.get(tid, {}).get("label", tid))
			var ax_lbl: String = str(AXIS_LABELS_AR.get(axis, axis))
			title_ar = "%s (%s)" % [st_lbl, ax_lbl]
			var sl: int = Game.station_level(tid, axis)
			lv_line = "Lv %s -> %s" % [Game.format_number(sl), Game.format_number(sl + 1)]
		"conveyor":
			title_ar = str(Game._conveyor_upgrades_cfg.get(tid, {}).get("label", tid))
			lv_line = "0 -> 1"
		"helper":
			title_ar = str(Game._helpers_cfg.get(tid, {}).get("label", tid))
			var hl: int = Game.helper_level(tid)
			lv_line = "Lv %s -> %s" % [Game.format_number(hl), Game.format_number(hl + 1)]
		"decor":
			title_ar = str(Game._decor_cfg.get(tid, {}).get("label", tid))
			lv_line = "0 -> 1"
	return {"title": title_ar, "level_line": lv_line}


# ---------------------------------------------------------------------------
# Visuals & Labels
# ---------------------------------------------------------------------------

func _refresh_label_text() -> void:
	if _mode == Mode.UPGRADE_PAD:
		return
	var label_text: String = Game.get_pad_label(pad_id)
	var gate_met: bool = is_soft_gate_met()
	var req_text: String = Game.get_pad_requirement_text(pad_id)
	if not gate_met and req_text.is_empty():
		req_text = "مقفل"
	if not gate_met and req_text.length() > 38:
		var parts: PackedStringArray = req_text.replace("يتطلب:", "").strip_edges().split("،")
		if parts.size() > 1:
			var first_part: String = parts[0].strip_edges()
			req_text = "يتطلب: %s (+%s)" % [first_part, Game.format_number(parts.size() - 1)]
	if not gate_met and not req_text.is_empty():
		label_text = "%s\n%s" % [label_text, req_text] if not label_text.is_empty() else req_text
	elif not req_text.is_empty():
		label_text = "%s (%s)" % [label_text, req_text] if not label_text.is_empty() else req_text
	_pad_label.text = label_text
	_pad_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pad_label.visible = not label_text.is_empty()
	_pad_label.add_theme_color_override("font_color", UIStyle.CREAM if gate_met else UIStyle.GREY_FILL)


func _update_visuals() -> void:
	_visuals_dirty = false
	_ui_refresh_timer = 0.0

	if _mode == Mode.UPGRADE_PAD:
		_update_upgrade_pad_visuals()
		return

	var progress: float = clampf(_bn_ratio(_paid_bn, _total_cost_bn), 0.0, 1.0)
	if _shader_mat != null:
		_shader_mat.set_shader_parameter("pad_state", _state)
		_shader_mat.set_shader_parameter("progress", progress)

	if _state == State.UNLOCKED or not is_visible_in_tree():
		_chip_root.visible = false
		return

	_refresh_label_text()
	var remaining: Variant = get_remaining_cost_bn()
	var gate_met: bool = is_soft_gate_met()
	var cash_val: Variant = _get_cash_val()
	var affordable: bool = gate_met and ((_bn_cmp(cash_val, remaining) >= 0) or (_state == State.FILLING and not _bn_is_zero_or_neg(cash_val)))

	_cost_label.text = Game.format_number(remaining)
	if _lock_icon != null:
		_lock_icon.visible = not gate_met
	_coin_icon.visible = gate_met
	_coin_icon.affordable = affordable
	_cost_chip.add_theme_stylebox_override(
		"panel",
		_chip_style_affordable if affordable else _chip_style_poor
	)
	_cost_label.add_theme_color_override(
		"font_color",
		UIStyle.INK if affordable else UIStyle.GREY_INK
	)


func _update_upgrade_pad_visuals() -> void:
	var maxed_all: bool = _active_entry.is_empty() or _is_entry_maxed(_active_entry)
	if maxed_all:
		_state = State.UNLOCKED
		if _shader_mat != null:
			_shader_mat.set_shader_parameter("pad_state", State.UNLOCKED)
			_shader_mat.set_shader_parameter("progress", 1.0)
		_chip_root.visible = false
		return

	var lvl_ok: bool = _is_entry_level_ok(_active_entry)
	var reqs_ok: bool = _is_entry_reqs_ok(_active_entry)
	var gate_met: bool = lvl_ok and reqs_ok
	var cost_bn := _get_entry_cost_bn(_active_entry)
	var affordable: bool = gate_met and _is_entry_affordable(_active_entry)
	var disp: Dictionary = _get_entry_display_info(_active_entry)
	var title_ar: String = str(disp["title"])
	var lv_line: String = str(disp["level_line"])

	if _shader_mat != null:
		_shader_mat.set_shader_parameter("pad_state", State.FILLING if _hold_active else State.LOCKED)
		_shader_mat.set_shader_parameter("progress", _upgrade_fill_progress if _hold_active else 0.0)

	if not is_visible_in_tree():
		_chip_root.visible = false
		return

	if not lvl_ok:
		var req_lvl: int = _get_entry_unlock_level(_active_entry)
		if _lock_icon != null:
			_lock_icon.visible = true
		_coin_icon.visible = false
		_cost_label.text = "يفتح في لفل %s" % Game.format_number(req_lvl)
		UIStyle.style_label(_cost_label, _fonts.get("cairo"), 18, UIStyle.GREY_INK, true)
		_cost_chip.add_theme_stylebox_override("panel", _chip_style_compact_poor)
		_pad_label.text = "%s\n%s" % [title_ar, lv_line]
		_pad_label.add_theme_color_override("font_color", UIStyle.GREY_FILL)
	elif not reqs_ok:
		var req_txt: String = _get_entry_missing_reqs_text(_active_entry)
		if req_txt.is_empty():
			req_txt = "يتطلب: ترقية سابقة"
		if _lock_icon != null:
			_lock_icon.visible = true
		_coin_icon.visible = false
		_cost_label.text = Game.format_number(cost_bn)
		UIStyle.style_label(_cost_label, _fonts.get("inter"), 22, UIStyle.GREY_INK, false)
		_cost_chip.add_theme_stylebox_override("panel", _chip_style_compact_poor)
		_pad_label.text = "%s (%s)\n%s" % [title_ar, lv_line, req_txt]
		_pad_label.add_theme_color_override("font_color", UIStyle.GREY_FILL)
	else:
		if _lock_icon != null:
			_lock_icon.visible = false
		_coin_icon.visible = true
		_coin_icon.affordable = affordable
		var price_txt: String = Game.format_number(cost_bn)
		if str(_active_entry.get("target_type", "")) == "decor":
			var tok_cost: int = int(Game._decor_cfg.get(str(_active_entry.get("target_id", "")), {}).get("token_cost", 1))
			if tok_cost > 0:
				price_txt = "%s +%s" % [price_txt, Game.format_number(tok_cost)]
		_cost_label.text = price_txt
		UIStyle.style_label(_cost_label, _fonts.get("inter"), 22, UIStyle.INK if affordable else UIStyle.GREY_INK, false)
		_cost_chip.add_theme_stylebox_override(
			"panel",
			_chip_style_compact_affordable if affordable else _chip_style_compact_poor
		)
		_pad_label.text = "%s\n%s" % [title_ar, lv_line]
		_pad_label.add_theme_color_override("font_color", UIStyle.CREAM if affordable else UIStyle.GREY_FILL)

	_pad_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pad_label.visible = true


func _complete() -> void:
	if _state == State.UNLOCKED:
		return
	_paid_bn = _bn_clone(_total_cost_bn)
	_paid = _total_cost
	_state = State.UNLOCKED
	_pay_batch_timer = 0.0
	_update_visuals()
	Game.complete_pad(pad_id)


func _on_body_entered(body: Node3D) -> void:
	if body != null and body.is_in_group("player"):
		_player_inside = true
		_player_ref = body


func _on_body_exited(body: Node3D) -> void:
	if body == _player_ref or (body != null and body.is_in_group("player")):
		_player_inside = false
		_pay_batch_timer = 0.0
		if _mode == Mode.UPGRADE_PAD:
			_reset_hold_state()
			_refresh_upgrade_target()
			_update_visuals()


func _on_cash_changed(_total: Variant = null) -> void:
	_visuals_dirty = true


func _on_pad_completed(id: String) -> void:
	if _mode == Mode.UPGRADE_PAD:
		if not _hold_active:
			_refresh_upgrade_target()
		_update_visuals()
		return
	if id == pad_id and _state != State.UNLOCKED:
		_paid_bn = _bn_clone(_total_cost_bn)
		_paid = _total_cost
		_state = State.UNLOCKED
		_pay_batch_timer = 0.0
		_update_visuals()
	else:
		_update_visuals()


func _on_progression_changed(_a: Variant = null, _b: Variant = null, _c: Variant = null) -> void:
	if _mode == Mode.UPGRADE_PAD and not _hold_active:
		_refresh_upgrade_target()
	_update_visuals()


func _get_player() -> Node3D:
	if _player_ref != null and is_instance_valid(_player_ref):
		return _player_ref
	var tree := get_tree()
	if tree == null:
		return null
	var node := tree.get_first_node_in_group("player")
	if node is Node3D:
		_player_ref = node as Node3D
	return _player_ref


# ---------------------------------------------------------------------------
# BigNumber / int duck-typed arithmetic helpers (zero compile-time dependency)
# ---------------------------------------------------------------------------

func _get_cash_val() -> Variant:
	if Game.has_method("get_cash_bn"):
		return Game.call("get_cash_bn")
	var cash_bn: Variant = Game.get("cash_bn")
	if cash_bn != null:
		return cash_bn
	return Game.cash


func _try_spend_val(amount: Variant) -> bool:
	_spend_call_count += 1
	if amount is Object and Game.has_method("try_spend_bn"):
		return bool(Game.call("try_spend_bn", amount))
	return bool(Game.call("try_spend", amount))


func _set_pad_paid_val(id: String, paid_val: Variant) -> void:
	if paid_val is Object and Game.has_method("set_pad_paid_bn"):
		Game.call("set_pad_paid_bn", id, paid_val)
	else:
		Game.set_pad_paid(id, paid_val)


func _bn_is_zero_or_neg(v: Variant) -> bool:
	if v == null:
		return true
	if v is int:
		return int(v) <= 0
	if v is float:
		return float(v) <= 0.0
	if v is Object:
		var obj := v as Object
		if obj.has_method("is_positive"):
			return not bool(obj.call("is_positive"))
		if obj.has_method("is_zero"):
			return bool(obj.call("is_zero"))
		return _bn_to_float(obj) <= 0.0
	return true


func _bn_to_float(v: Variant) -> float:
	if v == null:
		return 0.0
	if v is int or v is float:
		return float(v)
	if v is Object:
		var obj := v as Object
		if obj.has_method("to_float"):
			return float(obj.call("to_float"))
		if obj.has_method("to_double"):
			return float(obj.call("to_double"))
		if "mantissa" in obj and "exponent" in obj:
			return float(obj.get("mantissa")) * pow(10.0, float(obj.get("exponent")))
		if "m" in obj and "e" in obj:
			return float(obj.get("m")) * pow(10.0, float(obj.get("e")))
	return 0.0


func _bn_to_clamped_int(v: Variant, min_val: int) -> int:
	if v is int:
		return maxi(min_val, int(v))
	var f: float = _bn_to_float(v)
	if f >= 9000000000000000000.0:
		return 9223372036854775807
	return maxi(min_val, int(round(f)))


func _bn_clone(v: Variant) -> Variant:
	if v is int or v is float:
		return v
	if v is Object:
		var obj := v as Object
		if obj.has_method("clone"):
			return obj.call("clone")
		if obj.has_method("duplicate_bn"):
			return obj.call("duplicate_bn")
		var script_res: Variant = obj.get_script()
		if script_res is GDScript:
			if "mantissa" in obj and "exponent" in obj:
				return (script_res as GDScript).new(obj.get("mantissa"), obj.get("exponent"))
			if "m" in obj and "e" in obj:
				return (script_res as GDScript).new(obj.get("m"), obj.get("e"))
	return v


func _bn_zero_like(v: Variant) -> Variant:
	if v is Object:
		var obj := v as Object
		var script_res: Variant = obj.get_script()
		if script_res is GDScript:
			if script_res.has_method("zero"):
				return script_res.call("zero")
			return (script_res as GDScript).new(0.0, 0)
	return 0


func _bn_cmp(a: Variant, b: Variant) -> int:
	if (a is int or a is float) and (b is int or b is float):
		var fa: float = float(a)
		var fb: float = float(b)
		if a is int and b is int:
			if int(a) > int(b):
				return 1
			if int(a) < int(b):
				return -1
			return 0
		if fa > fb:
			return 1
		if fa < fb:
			return -1
		return 0
	if a is Object:
		var oa := a as Object
		var ob: Variant = b
		if oa.has_method("cmp"):
			return int(oa.call("cmp", ob))
		if oa.has_method("compare"):
			return int(oa.call("compare", ob))
		if oa.has_method("gte") and oa.has_method("lte"):
			var ge: bool = bool(oa.call("gte", ob))
			var le: bool = bool(oa.call("lte", ob))
			if ge and le:
				return 0
			return 1 if ge else -1
	var diff: float = _bn_to_float(a) - _bn_to_float(b)
	if diff > 0.0:
		return 1
	if diff < 0.0:
		return -1
	return 0


func _bn_min(a: Variant, b: Variant) -> Variant:
	return a if _bn_cmp(a, b) <= 0 else b


func _bn_add(a: Variant, b: Variant) -> Variant:
	if a is int and b is int:
		return int(a) + int(b)
	if a is Object:
		var oa := a as Object
		if oa.has_method("add"):
			return oa.call("add", b)
		if oa.has_method("plus"):
			return oa.call("plus", b)
	if b is Object:
		var ob := b as Object
		if ob.has_method("add"):
			return ob.call("add", a)
		if ob.has_method("plus"):
			return ob.call("plus", a)
	return _bn_to_float(a) + _bn_to_float(b)


func _bn_sub(a: Variant, b: Variant) -> Variant:
	if a is int and b is int:
		return maxi(0, int(a) - int(b))
	if a is Object:
		var oa := a as Object
		if oa.has_method("sub"):
			return oa.call("sub", b)
		if oa.has_method("minus"):
			return oa.call("minus", b)
		if oa.has_method("subtract"):
			return oa.call("subtract", b)
	return maxf(0.0, _bn_to_float(a) - _bn_to_float(b))


func _bn_mul_float_ceil(v: Variant, frac: float) -> Variant:
	if v is int:
		return maxi(1, int(ceil(float(v) * frac)))
	if v is Object:
		var obj := v as Object
		var res: Variant = null
		if obj.has_method("mul_float"):
			res = obj.call("mul_float", frac)
		elif obj.has_method("multiply_float"):
			res = obj.call("multiply_float", frac)
		else:
			var cloned: Variant = _bn_clone(obj)
			if cloned is Object:
				var cobj := cloned as Object
				if "mantissa" in cobj and "exponent" in cobj:
					cobj.set("mantissa", float(cobj.get("mantissa")) * frac)
					if cobj.has_method("normalize"):
						cobj.call("normalize")
					res = cobj
				elif "m" in cobj and "e" in cobj:
					cobj.set("m", float(cobj.get("m")) * frac)
					if cobj.has_method("normalize"):
						cobj.call("normalize")
					res = cobj
		if res != null:
			if res is Object:
				var robj := res as Object
				if robj.has_method("ceil"):
					return robj.call("ceil")
				if "exponent" in robj and "mantissa" in robj:
					var rexp: int = int(robj.get("exponent"))
					if rexp < 0:
						var sres: Variant = robj.get_script()
						if sres is GDScript:
							return (sres as GDScript).new(1.0, 0)
					elif rexp < 15:
						var ceiled: float = ceil(_bn_to_float(robj))
						var sres2: Variant = robj.get_script()
						if sres2 is GDScript:
							return (sres2 as GDScript).new(ceiled, 0)
			return res
	return maxi(1, int(ceil(_bn_to_float(v) * frac)))


func _bn_ratio(paid_v: Variant, total_v: Variant) -> float:
	if paid_v is int and total_v is int:
		return float(paid_v) / float(maxi(1, int(total_v)))
	if paid_v is Object and total_v is Object:
		var op := paid_v as Object
		var ot := total_v as Object
		if "mantissa" in op and "exponent" in op and "mantissa" in ot and "exponent" in ot:
			var mt: float = float(ot.get("mantissa"))
			if absf(mt) < 1e-12:
				return 1.0
			var exp_diff: int = int(op.get("exponent")) - int(ot.get("exponent"))
			if exp_diff > 12:
				return 1.0
			if exp_diff < -12:
				return 0.0
			return (float(op.get("mantissa")) / mt) * pow(10.0, float(exp_diff))
		if "m" in op and "e" in op and "m" in ot and "e" in ot:
			var mt2: float = float(ot.get("m"))
			if absf(mt2) < 1e-12:
				return 1.0
			var exp_diff2: int = int(op.get("e")) - int(ot.get("e"))
			if exp_diff2 > 12:
				return 1.0
			if exp_diff2 < -12:
				return 0.0
			return (float(op.get("m")) / mt2) * pow(10.0, float(exp_diff2))
	var tot: float = _bn_to_float(total_v)
	if tot <= 0.0:
		return 1.0
	return _bn_to_float(paid_v) / tot
