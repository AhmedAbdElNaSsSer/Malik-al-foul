extends Node3D
## Pooled low-poly flat-shaded helper NPC (zero NavigationServer3D, zero per-frame allocations).
## Supports roles:
## - "shop_boy": carries bread (Bakery -> Bread Drop-off) & taameya (Taameya -> Assembly), balancing lower buffer.
## - "server": carries ordered items from Output Tray / ExtraStations to front customer at Counter.
## - "waiter": collects cash stacks from tables via CashManager and patrols dining tables when idle.
## - "manager_bakery", "manager_cart", "manager_kitchen": stands beside station, inspects/nods, boosts buffers.
## - "delivery_rider": rides flat-shaded low-poly scooter, loads order, drives to street_exit & returns with payout.
## - "branch_manager": smart navy jacket + tie standing near shop entrance when branch_manager_<stage> is active.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

const STAND_HIP_Y: float = 0.62
const MAX_CARRY_VIS: int = 6
const CARRY_LAYER_H: float = 0.11

enum AIState {
	IDLE,
	GO_PICK_BREAD,
	GO_DROP_BREAD,
	GO_PICK_TAAMEYA,
	GO_DROP_TAAMEYA,
	GO_PICK_ITEM,
	GO_SERVE,
	PATROL,
	GO_CASH,
	MANAGER_INSPECT,
	PARKED_LOADING,
	DRIVING_OUT,
	OFF_STREET,
	RETURNING,
	BRANCH_STAND,
}

# Palette accents specific to helper uniforms
const COL_BADGE_GOLD := Color("#E0B23A")
const COL_VEST_DARK := Color("#23201E")
const COL_NAVY := Color("#253650")
const COL_WHITE_CAP := Color("#F4EFE2")
const COL_BURGUNDY := Color("#8E2F2A")
const COL_BURGUNDY_DARK := Color("#631E1A")
const COL_TIRE := Color("#23201E")

static var _role_mesh_cache: Dictionary = {}
static var _scooter_matte_mesh: ArrayMesh = null
static var _scooter_metal_mesh: ArrayMesh = null
static var _parcel_mesh: ArrayMesh = null

@export var role: String = "shop_boy"

var _rig_root: Node3D
var _body_pivot: Node3D
var _body_mesh: MeshInstance3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _carry_anchor: Node3D
var _carry_tray: MeshInstance3D
var _carry_slots: Array[MeshInstance3D] = []
var _scooter_root: Node3D
var _scooter_parcel: MeshInstance3D

var _active: bool = false
var _level: int = 1
var _ai_state: AIState = AIState.IDLE

var _carry_kind: String = ""
var _carry_count: int = 0
var _carry_vis_kind: String = ""
var _target_item_kind: String = "sandwich"
var _target_item_qty: int = 1
var _loaded_delivery_kind: String = "sandwich"

var _action_timer: float = 0.0
var _retry_timer: float = 0.0
var _stale_timer: float = 0.0
var _walk_phase: float = 0.0
var _idle_phase: float = 0.0
var _bounce_timer: float = 0.0

var _home_pos: Vector3 = Vector3.ZERO
var _behind_counter := false
var _home_yaw: float = 0.0
var _counter_yaw: float = -2.35
var _delivery_pos: Vector3 = Vector3(6.6, 0.0, 2.2)
var _delivery_exit_pos: Vector3 = Vector3(9.5, 0.0, 4.2)

var _patrol_points: PackedVector3Array = PackedVector3Array()
var _patrol_yaws: PackedFloat32Array = PackedFloat32Array()
var _patrol_idx: int = 0

var _loop: Node = null
var _bakery: Node = null
var _taameya: Node = null
var _cooking: Node = null
var _customers: Node = null
var _cash: Node = null
var _delivery_station: Node = null
var _extra_stations: Dictionary = {}
var _game: Node = null


func _ready() -> void:
	_build_rig()
	apply_role_visuals()
	set_physics_process(false)
	visible = false


func setup(role_id: String) -> void:
	role = role_id
	if _rig_root != null:
		apply_role_visuals()


func set_active(active: bool, helper_level: int = 1) -> void:
	var was_active := _active
	_active = active
	_level = maxi(1, helper_level)
	visible = _active
	set_physics_process(_active)

	if not _active:
		_clear_carry()
		_action_timer = 0.0
		_retry_timer = 0.0
		_stale_timer = 0.0
		return

	if not was_active:
		_reset_state_at_home()
		_bounce_timer = 0.55


func update_level(helper_level: int) -> void:
	var next_lvl := maxi(1, helper_level)
	if next_lvl > _level and _active:
		_bounce_timer = 0.45
	_level = next_lvl


func configure_for_stage(stage_num: int, layout: Dictionary) -> void:
	_refresh_loop_refs()
	_counter_yaw = float(layout.get("counter_yaw", -2.35))

	var bakery_pos: Vector3 = layout.get("bakery_pos", Vector3(-5.2, 0.12, -5.5))
	var cooking_pos: Vector3 = layout.get("cart_pos", layout.get("cooking_pos", Vector3(-1.6, 0.12, -5.6)))
	var street_entry: Vector3 = layout.get("street_entry", Vector3(5.8, 0.0, 2.2))
	var street_exit: Vector3 = layout.get("street_exit", Vector3(6.2, 0.0, 2.8))
	var extra_cfg: Dictionary = layout.get("extra_stations", {})

	var deliv_pos := Vector3(6.6, 0.0, 2.2)
	if extra_cfg.has("delivery") and extra_cfg["delivery"] is Dictionary:
		var dd: Dictionary = extra_cfg["delivery"]
		if dd.has("pos") and dd["pos"] is Vector3:
			deliv_pos = dd["pos"]
	_delivery_pos = Vector3(deliv_pos.x, 0.0, deliv_pos.z + 1.25)
	_delivery_exit_pos = Vector3(street_exit.x + 2.6, 0.0, street_exit.z + 0.8)

	var helper_homes: Dictionary = layout.get("helper_homes", {})
	match role:
		"shop_boy":
			_home_pos = helper_homes.get("shop_boy", Vector3(cooking_pos.x - 1.5, 0.0, cooking_pos.z + 2.4))
			_home_yaw = 0.0
		"server":
			_home_pos = helper_homes.get("server", Vector3(cooking_pos.x + 1.3, 0.0, cooking_pos.z + 2.5))
			_home_yaw = 0.0 if int(layout.get("tier", 1)) >= 2 else 0.35
			_behind_counter = layout.get("shop_counter", false)
			if _behind_counter:
				_home_yaw = layout.cart_yaw + 0.24
			apply_role_visuals()
		"waiter":
			_build_waiter_patrol(layout)
			_home_pos = _patrol_points[0] if _patrol_points.size() > 0 else Vector3(3.4, 0.0, -2.5)
			_home_yaw = 0.6
		"manager_bakery":
			_home_pos = helper_homes.get("manager_bakery", Vector3(bakery_pos.x + 1.35, 0.0, bakery_pos.z + 0.15))
			_home_yaw = -1.45
		"manager_cart":
			_home_pos = helper_homes.get("manager_cart", Vector3(cooking_pos.x + 1.75, 0.0, cooking_pos.z + 0.15))
			_home_yaw = -1.45
		"manager_kitchen":
			var potato_stand := Vector3(-4.8, 0.0, -2.8)
			if extra_cfg.has("potato") and extra_cfg["potato"] is Dictionary:
				var pd: Dictionary = extra_cfg["potato"]
				if pd.has("standing") and pd["standing"] is Vector3:
					potato_stand = pd["standing"]
			_home_pos = helper_homes.get("manager_kitchen", Vector3(potato_stand.x + 0.65, 0.0, potato_stand.z + 1.95))
			_home_yaw = -1.35
		"delivery_rider":
			_home_pos = _delivery_pos
			_home_yaw = atan2(_delivery_exit_pos.x - _delivery_pos.x, _delivery_exit_pos.z - _delivery_pos.z)
		"branch_manager":
			_home_pos = helper_homes.get("branch_manager", Vector3(3.4, 0.0, 2.0))
			_home_yaw = -0.65

	if _active:
		_reset_state_at_home()


func get_role() -> String:
	return role


func is_active() -> bool:
	return _active


func get_carry_count() -> int:
	return _carry_count


func get_carry_kind() -> String:
	return _carry_kind


func _reset_state_at_home() -> void:
	_clear_carry()
	global_position = _home_pos
	rotation.y = _home_yaw
	_walk_phase = 0.0
	_idle_phase = 0.0
	_bounce_timer = 0.0
	_retry_timer = 0.0
	_stale_timer = 0.0

	match role:
		"waiter":
			_ai_state = AIState.PATROL
			_patrol_idx = 0
			_action_timer = 0.4
		"manager_bakery", "manager_cart", "manager_kitchen":
			_ai_state = AIState.MANAGER_INSPECT
			_action_timer = _get_manager_interval() * 0.5
		"delivery_rider":
			_ai_state = AIState.PARKED_LOADING
			_action_timer = _get_delivery_load_time() * 0.6
		"branch_manager":
			_ai_state = AIState.BRANCH_STAND
		_:
			_ai_state = AIState.IDLE
			_action_timer = 0.15


func _build_waiter_patrol(layout: Dictionary) -> void:
	_patrol_points.clear()
	_patrol_yaws.clear()
	var tables: Array = layout.get("tables", [])
	for t_var in tables:
		if not (t_var is Dictionary):
			continue
		var td: Dictionary = t_var
		var c: Vector3 = td.get("center", Vector3(4.4, 0.0, -4.2))
		var pt_l := Vector3(c.x - 1.25, 0.0, c.z + 1.05)
		var pt_r := Vector3(c.x + 1.25, 0.0, c.z + 1.05)
		_patrol_points.append(pt_l)
		_patrol_yaws.append(atan2(c.x - pt_l.x, c.z - pt_l.z))
		_patrol_points.append(pt_r)
		_patrol_yaws.append(atan2(c.x - pt_r.x, c.z - pt_r.z))
	if _patrol_points.is_empty():
		_patrol_points.append(Vector3(3.3, 0.0, -3.1))
		_patrol_yaws.append(0.6)
		_patrol_points.append(Vector3(5.3, 0.0, -3.1))
		_patrol_yaws.append(-0.6)


func _build_rig() -> void:
	_rig_root = Node3D.new()
	_rig_root.name = "RigRoot"
	add_child(_rig_root)

	_leg_l = MeshInstance3D.new()
	_leg_l.name = "LegL"
	_leg_l.position = Vector3(-0.12, STAND_HIP_Y, 0.0)
	_rig_root.add_child(_leg_l)

	_leg_r = MeshInstance3D.new()
	_leg_r.name = "LegR"
	_leg_r.position = Vector3(0.12, STAND_HIP_Y, 0.0)
	_rig_root.add_child(_leg_r)

	_body_pivot = Node3D.new()
	_body_pivot.name = "Body"
	_body_pivot.position = Vector3(0.0, STAND_HIP_Y, 0.0)
	_rig_root.add_child(_body_pivot)

	_body_mesh = MeshInstance3D.new()
	_body_mesh.name = "BodyMesh"
	_body_pivot.add_child(_body_mesh)

	_arm_l = MeshInstance3D.new()
	_arm_l.name = "ArmL"
	_arm_l.position = Vector3(-0.246, 0.54, 0.0)
	_arm_l.rotation.z = -0.12
	_body_pivot.add_child(_arm_l)

	_arm_r = MeshInstance3D.new()
	_arm_r.name = "ArmR"
	_arm_r.position = Vector3(0.246, 0.54, 0.0)
	_arm_r.rotation.z = 0.12
	_body_pivot.add_child(_arm_r)

	_carry_anchor = Node3D.new()
	_carry_anchor.name = "CarryAnchor"
	_carry_anchor.position = Vector3(0.0, 0.36, -0.34)
	_body_pivot.add_child(_carry_anchor)

	var tray_st := LoopMeshes.begin_surface()
	LoopMeshes.add_box(tray_st, Vector3(0.46, 0.04, 0.38), LoopMeshes.COL_WOOD, Vector3.ZERO)
	LoopMeshes.add_box(tray_st, Vector3(0.48, 0.05, 0.03), LoopMeshes.COL_WOOD_DARK, Vector3(0, 0.02, 0.18))
	LoopMeshes.add_box(tray_st, Vector3(0.48, 0.05, 0.03), LoopMeshes.COL_WOOD_DARK, Vector3(0, 0.02, -0.18))
	_carry_tray = MeshInstance3D.new()
	_carry_tray.name = "CarryTray"
	_carry_tray.mesh = LoopMeshes.finish_surface(tray_st, LoopMeshes.get_matte_material())
	_carry_tray.visible = false
	_carry_anchor.add_child(_carry_tray)

	var default_item_mesh := LoopMeshes.get_item_mesh("bread", 0.56)
	for i in MAX_CARRY_VIS:
		var slot := MeshInstance3D.new()
		slot.name = "CarrySlot%d" % i
		slot.mesh = default_item_mesh
		slot.position = Vector3(0.0, 0.03 + float(i) * CARRY_LAYER_H, 0.0)
		slot.rotation.y = float(i) * 0.45
		slot.visible = false
		_carry_anchor.add_child(slot)
		_carry_slots.append(slot)

	_ensure_scooter_meshes()
	_scooter_root = Node3D.new()
	_scooter_root.name = "Scooter"
	_scooter_root.visible = false
	_rig_root.add_child(_scooter_root)

	var sc_matte := MeshInstance3D.new()
	sc_matte.name = "ScooterMatte"
	sc_matte.mesh = _scooter_matte_mesh
	_scooter_root.add_child(sc_matte)

	var sc_metal := MeshInstance3D.new()
	sc_metal.name = "ScooterMetal"
	sc_metal.mesh = _scooter_metal_mesh
	_scooter_root.add_child(sc_metal)

	_scooter_parcel = MeshInstance3D.new()
	_scooter_parcel.name = "OrderParcel"
	_scooter_parcel.mesh = _parcel_mesh
	_scooter_parcel.position = Vector3(0.0, 1.06, -0.44)
	_scooter_parcel.visible = false
	_scooter_root.add_child(_scooter_parcel)


func apply_role_visuals() -> void:
	if _rig_root == null:
		return
	var data: Dictionary = _get_role_meshes("shop_server" if _behind_counter else role)
	_leg_l.mesh = data["leg_l"]
	_leg_r.mesh = data["leg_r"]
	_body_mesh.mesh = data["body"]
	_arm_l.mesh = data["arm_l"]
	_arm_r.mesh = data["arm_r"]
	var scale_val: float = float(data.get("scale", 1.0))
	_rig_root.scale = Vector3.ONE * scale_val

	var is_rider := (role == "delivery_rider")
	_scooter_root.visible = is_rider
	if is_rider:
		_carry_anchor.position = Vector3(0.0, 0.36, -0.34)
		_set_rider_pose()
	elif role == "server":
		_carry_anchor.position = Vector3(0.0, 0.34, 0.36)
		_reset_human_pose()
	else:
		_carry_anchor.position = Vector3(0.0, 0.36, -0.34)
		_reset_human_pose()


func _set_rider_pose() -> void:
	_body_pivot.position = Vector3(0.0, 0.68, -0.04)
	_body_pivot.rotation = Vector3.ZERO
	_leg_l.position = Vector3(-0.15, 0.64, 0.04)
	_leg_r.position = Vector3(0.15, 0.64, 0.04)
	_leg_l.rotation = Vector3(-0.92, 0.0, -0.14)
	_leg_r.rotation = Vector3(-0.92, 0.0, 0.14)
	_arm_l.rotation = Vector3(-0.98, 0.0, -0.12)
	_arm_r.rotation = Vector3(-0.98, 0.0, 0.12)


func _reset_human_pose() -> void:
	_body_pivot.position = Vector3(0.0, STAND_HIP_Y, 0.0)
	_body_pivot.rotation = Vector3.ZERO
	_leg_l.position = Vector3(-0.12, STAND_HIP_Y, 0.0)
	_leg_r.position = Vector3(0.12, STAND_HIP_Y, 0.0)
	_leg_l.rotation = Vector3.ZERO
	_leg_r.rotation = Vector3.ZERO
	_arm_l.rotation = Vector3(0.0, 0.0, -0.12)
	_arm_r.rotation = Vector3(0.0, 0.0, 0.12)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	if not _ensure_loop_refs():
		return

	if role != "manager_bakery" and role != "manager_cart" and role != "manager_kitchen" and role != "delivery_rider":
		var base_scale := 0.90 if role == "shop_boy" else (1.04 if role == "branch_manager" else 0.98)
		if _bounce_timer > 0.0:
			_bounce_timer = maxf(0.0, _bounce_timer - delta * 3.5)
			var bs := 1.0 + sin(_bounce_timer * PI) * 0.22
			_rig_root.scale = Vector3(bs, 2.0 - bs * 0.85, bs) * base_scale
		elif not _rig_root.scale.is_equal_approx(Vector3.ONE * base_scale):
			_rig_root.scale = Vector3.ONE * base_scale

	match role:
		"shop_boy":
			_process_shop_boy(delta)
		"server":
			_process_server(delta)
		"waiter":
			_process_waiter(delta)
		"manager_bakery", "manager_cart", "manager_kitchen":
			_process_manager(delta)
		"delivery_rider":
			_process_delivery_rider(delta)
		"branch_manager":
			_process_branch_manager(delta)


# ---------------------------------------------------------------------------
# Role: Shop Boy (صبي المحل)
# ---------------------------------------------------------------------------

func _process_shop_boy(delta: float) -> void:
	var spd := 3.2 + float(_level - 1) * 0.45
	var cap := 2 + (_level - 1)

	match _ai_state:
		AIState.IDLE:
			_action_timer -= delta
			if _action_timer > 0.0:
				_animate_idle(delta, _home_yaw)
				return
			if _bakery == null or _taameya == null or _cooking == null:
				_animate_idle(delta, _home_yaw)
				return

			var bread_buf: int = int(_cooking.call("get_bread_buffer"))
			var taameya_buf: int = int(_cooking.call("get_taameya_buffer"))
			var bread_full: bool = bool(_cooking.call("is_bread_buffer_full"))
			var taameya_full: bool = bool(_cooking.call("is_taameya_buffer_full"))
			# The bakery runner owns new bread trips; finish any existing load.
			var bakery_has: bool = _cooking.bakery_runner == null and _bakery.has_bread()

			if not bread_full and bakery_has and (bread_buf <= taameya_buf or taameya_full):
				_ai_state = AIState.GO_PICK_BREAD
			elif not taameya_full:
				_ai_state = AIState.GO_PICK_TAAMEYA
			elif not bread_full and bakery_has:
				_ai_state = AIState.GO_PICK_BREAD
			else:
				if _move_towards(_home_pos, spd, delta, 0.14):
					_animate_idle(delta, _home_yaw)

		AIState.GO_PICK_BREAD:
			if _bakery == null or _cooking == null or _cooking.bakery_runner != null:
				_ai_state = AIState.IDLE
				return
			var spot: Vector3 = _bakery.call("get_standing_spot")
			if _move_towards(spot, spd, delta, 0.22):
				var max_b := _get_cooking_max_bread()
				var cur_b: int = int(_cooking.call("get_bread_buffer"))
				var want := mini(cap, maxi(1, max_b - cur_b))
				var taken: int = int(_bakery.call("take_bread_for_helper", want))
				if taken > 0:
					_set_carry("bread", taken)
					_ai_state = AIState.GO_DROP_BREAD
					_retry_timer = 0.0
				else:
					_ai_state = AIState.IDLE
					_action_timer = 0.25

		AIState.GO_DROP_BREAD:
			if _cooking == null:
				_clear_carry()
				_ai_state = AIState.IDLE
				return
			var spot: Vector3 = _cooking.call("get_bread_dropoff_spot")
			if _move_towards(spot, spd, delta, 0.22):
				_animate_idle(delta, PI)
				_retry_timer -= delta
				if _retry_timer <= 0.0:
					_retry_timer = 0.22
					var deposited: int = int(_cooking.call("deposit_bread_from_helper", _carry_count))
					if deposited > 0:
						_set_carry("bread", _carry_count - deposited)
					if _carry_count <= 0:
						_clear_carry()
						_ai_state = AIState.IDLE
						_action_timer = 0.12

		AIState.GO_PICK_TAAMEYA:
			if _taameya == null or _cooking == null:
				_ai_state = AIState.IDLE
				return
			var spot: Vector3 = _taameya.call("get_standing_spot")
			if _move_towards(spot, spd, delta, 0.22):
				var max_t := _get_cooking_max_taameya()
				var cur_t: int = int(_cooking.call("get_taameya_buffer"))
				var want := mini(cap, maxi(1, max_t - cur_t))
				var taken: int = int(_taameya.call("take_taameya_for_helper", want))
				if taken > 0:
					_set_carry("taameya", taken)
					_ai_state = AIState.GO_DROP_TAAMEYA
					_retry_timer = 0.0
				else:
					_ai_state = AIState.IDLE
					_action_timer = 0.25

		AIState.GO_DROP_TAAMEYA:
			if _cooking == null:
				_clear_carry()
				_ai_state = AIState.IDLE
				return
			var spot: Vector3 = _cooking.call("get_assembly_spot")
			if _move_towards(spot, spd, delta, 0.22):
				_animate_idle(delta, PI)
				_retry_timer -= delta
				if _retry_timer <= 0.0:
					_retry_timer = 0.22
					var deposited: int = int(_cooking.call("deposit_taameya_from_helper", _carry_count))
					if deposited > 0:
						_set_carry("taameya", _carry_count - deposited)
					if _carry_count <= 0:
						_clear_carry()
						_ai_state = AIState.IDLE
						_action_timer = 0.12


# ---------------------------------------------------------------------------
# Role: Server (عامل التقديم)
# ---------------------------------------------------------------------------

func _process_server(delta: float) -> void:
	var spd := 3.3 + float(_level - 1) * 0.45
	var max_carry := 1 + int((_level - 1) / 2)

	match _ai_state:
		AIState.IDLE:
			_action_timer -= delta
			if _action_timer > 0.0:
				_animate_idle(delta, _home_yaw)
				return
			if _customers == null or _cooking == null:
				_animate_idle(delta, _home_yaw)
				return

			var front: Node = _customers.call("get_front_customer")
			var wanted := "sandwich"
			var need_qty := 1
			if front != null:
				if front.has_method("get_ordered_item"):
					wanted = str(front.call("get_ordered_item"))
				if front.has_method("get_remaining_qty"):
					need_qty = maxi(1, int(front.call("get_remaining_qty")))

			var has_stock := false
			if wanted == "sandwich":
				has_stock = int(_cooking.call("get_output_count")) > 0
			else:
				var st: Node = _get_extra_station(wanted)
				if st != null and st.has_method("get_item_count"):
					has_stock = int(st.call("get_item_count")) > 0

			if has_stock and (not _behind_counter or front != null):
				_target_item_kind = wanted
				_target_item_qty = mini(max_carry, need_qty)
				_ai_state = AIState.GO_PICK_ITEM
			else:
				if _move_towards(_home_pos, spd, delta, 0.15):
					_animate_idle(delta, _home_yaw)

		AIState.GO_PICK_ITEM:
			var pick_pos: Vector3 = _home_pos
			var extra_st: Node = null
			if _target_item_kind == "sandwich":
				if _cooking == null:
					_ai_state = AIState.IDLE
					return
				if not _behind_counter:
					pick_pos = _cooking.call("get_output_tray_spot")
			else:
				extra_st = _get_extra_station(_target_item_kind)
				if extra_st == null:
					_ai_state = AIState.IDLE
					return
				pick_pos = extra_st.call("get_standing_spot")

			if _move_towards(pick_pos, spd, delta, 0.22):
				var taken := 0
				if _target_item_kind == "sandwich":
					taken = int(_cooking.call("take_sandwich_for_helper", _target_item_qty))
				elif extra_st != null and extra_st.has_method("take_item_for_helper"):
					taken = int(extra_st.call("take_item_for_helper", _target_item_qty))

				if taken > 0:
					_set_carry(_target_item_kind, taken)
					_ai_state = AIState.GO_SERVE
					_retry_timer = 0.0
					_stale_timer = 0.0
				else:
					_ai_state = AIState.IDLE
					_action_timer = 0.22

		AIState.GO_SERVE:
			if _customers == null:
				_clear_carry()
				_ai_state = AIState.IDLE
				return
			var serve_pos: Vector3 = _home_pos if _behind_counter else _customers.call("get_counter_serve_spot")
			if _move_towards(serve_pos, spd, delta, 0.25):
				_animate_idle(delta, _home_yaw if _behind_counter else _counter_yaw + PI)
				_retry_timer -= delta
				if _retry_timer <= 0.0:
					_retry_timer = 0.18
					var front: Node = _customers.call("get_front_customer")
					if front != null:
						var served: bool = bool(_customers.call("serve_front_from_helper", _carry_kind))
						if served:
							_stale_timer = 0.0
							_set_carry(_carry_kind, _carry_count - 1)
							if _carry_count <= 0:
								_clear_carry()
								_ai_state = AIState.IDLE
								# Inside the shop, speed improves turnaround instead of walking.
								_action_timer = 2.4 / spd if _behind_counter else 0.12
						else:
							# Front customer wants something else; wait briefly then clear to avoid deadlock
							_stale_timer += 0.18
							if _stale_timer >= 1.2:
								_clear_carry()
								_ai_state = AIState.IDLE
								_action_timer = 0.10


# ---------------------------------------------------------------------------
# Role: Waiter (جرسون)
# ---------------------------------------------------------------------------

func _process_waiter(delta: float) -> void:
	var spd := 3.4 + float(_level - 1) * 0.45
	var collect_cd := maxf(0.16, 0.42 - float(_level - 1) * 0.06)

	if _cash != null and bool(_cash.call("has_cash")):
		if _ai_state != AIState.GO_CASH:
			_ai_state = AIState.GO_CASH
			_action_timer = minf(_action_timer, 0.12)
		var cash_pos: Vector3 = _cash.call("get_nearest_cash_pos", global_position)
		var target_xz := Vector3(cash_pos.x, 0.0, cash_pos.z)
		if _move_towards(target_xz, spd, delta, 0.95):
			var look_yaw := atan2(cash_pos.x - global_position.x, cash_pos.z - global_position.z)
			_animate_idle(delta, look_yaw)
			_action_timer -= delta
			if _action_timer <= 0.0:
				_action_timer = collect_cd
				if _cash.has_method("collect_nearest_for_helper"):
					_cash.call("collect_nearest_for_helper", global_position)
				else:
					_cash.call("collect_one_for_helper")
		return

	_ai_state = AIState.PATROL
	if _patrol_points.is_empty():
		_animate_idle(delta, _home_yaw)
		return

	var patrol_target: Vector3 = _patrol_points[_patrol_idx]
	if _move_towards(patrol_target, spd * 0.78, delta, 0.18):
		var face_yaw := _patrol_yaws[_patrol_idx] if _patrol_idx < _patrol_yaws.size() else _home_yaw
		_animate_idle(delta, face_yaw)
		_action_timer -= delta
		if _action_timer <= 0.0:
			_action_timer = 0.85
			_patrol_idx = (_patrol_idx + 1) % _patrol_points.size()


# ---------------------------------------------------------------------------
# Role: Station Managers (معلم)
# ---------------------------------------------------------------------------

func _process_manager(delta: float) -> void:
	_ai_state = AIState.MANAGER_INSPECT
	_idle_phase += delta
	rotation.y = lerp_angle(rotation.y, _home_yaw + sin(_idle_phase * 0.9) * 0.16, minf(1.0, delta * 6.0))

	if _bounce_timer > 0.0:
		_bounce_timer = maxf(0.0, _bounce_timer - delta * 4.0)
		var bs := 1.0 + sin(_bounce_timer * PI) * 0.10
		_body_pivot.position.y = STAND_HIP_Y + sin(_bounce_timer * PI) * 0.06
		_rig_root.scale = Vector3(bs, 2.0 - bs, bs) * 1.02
	else:
		_rig_root.scale = Vector3.ONE * 1.02
		# Gentle inspecting / nodding pose
		_body_pivot.position.y = STAND_HIP_Y + sin(_idle_phase * 2.4) * 0.012

	_arm_l.rotation.x = -0.35 + sin(_idle_phase * 1.8) * 0.08
	_arm_r.rotation.x = -0.55 + sin(_idle_phase * 3.1) * 0.14

	_action_timer -= delta
	if _action_timer <= 0.0:
		_action_timer = _get_manager_interval()
		_apply_manager_boost()


func _get_manager_interval() -> float:
	return maxf(2.0, 5.0 - float(_level) * 0.5)


func _apply_manager_boost() -> void:
	var boosted := false
	match role:
		"manager_bakery":
			if _bakery != null and _bakery.has_method("boost_from_manager"):
				_bakery.call("boost_from_manager")
				boosted = true
			elif _cooking != null and _cooking.has_method("deposit_bread_from_helper"):
				if int(_cooking.call("deposit_bread_from_helper", 1)) > 0:
					boosted = true
		"manager_cart":
			if _cooking != null and _cooking.has_method("boost_from_manager"):
				_cooking.call("boost_from_manager")
				boosted = true
			elif _cooking != null and _cooking.has_method("deposit_taameya_from_helper"):
				if int(_cooking.call("deposit_taameya_from_helper", 1)) > 0:
					boosted = true
		"manager_kitchen":
			for kind in ["potato", "egg", "pickles", "platter"]:
				var st := _get_extra_station(kind)
				if st != null and st.visible and st.has_method("boost_from_manager"):
					if bool(st.call("boost_from_manager")):
						boosted = true
			if _cooking != null:
				var bb: int = int(_cooking.call("get_bread_buffer"))
				var tb: int = int(_cooking.call("get_taameya_buffer"))
				if bb <= tb:
					if _cooking.boost_bread_from_manager():
						boosted = true
				elif _cooking.has_method("deposit_taameya_from_helper"):
					if int(_cooking.call("deposit_taameya_from_helper", 1)) > 0:
						boosted = true
	if boosted:
		_bounce_timer = 0.45


# ---------------------------------------------------------------------------
# Role: Delivery Rider (دليفري)
# ---------------------------------------------------------------------------

func _process_delivery_rider(delta: float) -> void:
	var deliv_spd_lvl := _get_station_axis_level("delivery", "speed")
	var scooter_spd := (6.0 + float(_level - 1) * 0.85) * (1.0 + float(deliv_spd_lvl - 1) * 0.08)

	if _bounce_timer > 0.0:
		_bounce_timer = maxf(0.0, _bounce_timer - delta * 4.5)
		var b := sin(_bounce_timer * PI)
		_rig_root.position.y = b * 0.14
	else:
		_rig_root.position.y = 0.0

	match _ai_state:
		AIState.PARKED_LOADING:
			_idle_phase += delta
			if _bounce_timer <= 0.0:
				_rig_root.position.y = absf(sin(_idle_phase * 8.0)) * 0.012
			rotation.y = lerp_angle(rotation.y, _home_yaw, minf(1.0, delta * 8.0))
			_action_timer -= delta
			if _action_timer <= 0.0:
				_load_delivery_order()
				_ai_state = AIState.DRIVING_OUT

		AIState.DRIVING_OUT:
			_idle_phase += delta
			_rig_root.position.y = absf(sin(_idle_phase * 18.0)) * 0.025
			if _move_scooter_towards(_delivery_exit_pos, scooter_spd, delta, 0.25):
				_ai_state = AIState.OFF_STREET
				_action_timer = maxf(1.0, 2.5 - float(_level - 1) * 0.3)

		AIState.OFF_STREET:
			_action_timer -= delta
			rotation.y = lerp_angle(rotation.y, _home_yaw + PI, minf(1.0, delta * 6.0))
			if _action_timer <= 0.0:
				_set_delivery_parcel_visible(false)
				_ai_state = AIState.RETURNING

		AIState.RETURNING:
			_idle_phase += delta
			_rig_root.position.y = absf(sin(_idle_phase * 18.0)) * 0.025
			if _move_scooter_towards(_delivery_pos, scooter_spd, delta, 0.22):
				_complete_delivery_payout()
				_bounce_timer = 0.45
				_ai_state = AIState.PARKED_LOADING
				_action_timer = _get_delivery_load_time()


func _get_delivery_load_time() -> float:
	var deliv_spd_lvl := _get_station_axis_level("delivery", "speed")
	var base_t := maxf(0.8, 2.2 - float(_level - 1) * 0.25)
	return maxf(0.4, base_t * pow(0.94, float(deliv_spd_lvl - 1)))


func _get_station_axis_level(st_id: String, axis: String) -> int:
	var g := _get_game()
	if g != null and g.has_method("station_level"):
		return maxi(1, int(g.call("station_level", st_id, axis)))
	return 1


func _load_delivery_order() -> void:
	_loaded_delivery_kind = "sandwich"
	var platter_st := _get_extra_station("platter")
	if platter_st != null and platter_st.has_method("take_item_for_helper"):
		if int(platter_st.call("take_item_for_helper", 1)) > 0:
			_loaded_delivery_kind = "platter"
			_set_delivery_parcel_visible(true)
			return

	if _cooking != null and _cooking.has_method("take_sandwich_for_helper"):
		if int(_cooking.call("take_sandwich_for_helper", 1)) > 0:
			_loaded_delivery_kind = "sandwich"
			_set_delivery_parcel_visible(true)
			return

	# Pack a fresh delivery order if stations are busy
	var g := _get_game()
	if g != null and g.has_method("is_station_unlocked") and bool(g.call("is_station_unlocked", "platter")):
		_loaded_delivery_kind = "platter"
	else:
		_loaded_delivery_kind = "sandwich"
	_set_delivery_parcel_visible(true)


func _complete_delivery_payout() -> void:
	var g := _get_game()
	var base_price := 110 if _loaded_delivery_kind == "platter" else 15
	if g != null and g.has_method("get_item_price"):
		base_price = maxi(1, int(g.call("get_item_price", _loaded_delivery_kind)))
	var deliv_qual_lvl := _get_station_axis_level("delivery", "quality")
	var deliv_cap_lvl := _get_station_axis_level("delivery", "capacity")
	var mult := (1.25 + 0.15 * float(_level - 1)) * (1.0 + 0.08 * float(deliv_qual_lvl - 1)) * (1.0 + 0.12 * float(deliv_cap_lvl - 1))
	var payout := maxi(10, roundi(float(base_price) * mult))

	if g != null:
		if g.has_method("add_cash"):
			g.call("add_cash", payout)
		if g.has_method("record_delivery_completed"):
			g.call("record_delivery_completed")


func _set_delivery_parcel_visible(vis: bool) -> void:
	if _scooter_parcel != null:
		_scooter_parcel.visible = vis


func _move_scooter_towards(target: Vector3, speed: float, delta: float, stop_dist: float) -> bool:
	var dx := target.x - global_position.x
	var dz := target.z - global_position.z
	var dist_sq := dx * dx + dz * dz
	if dist_sq <= stop_dist * stop_dist:
		global_position.x = target.x
		global_position.z = target.z
		return true

	var dist := sqrt(dist_sq)
	var inv_d := 1.0 / dist
	var nx := dx * inv_d
	var nz := dz * inv_d
	var step := minf(speed * delta, dist)
	global_position.x += nx * step
	global_position.z += nz * step

	var yaw := atan2(nx, nz)
	rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, delta * 10.0))
	return false


# ---------------------------------------------------------------------------
# Role: Branch Manager (مدير فرع)
# ---------------------------------------------------------------------------

func _process_branch_manager(delta: float) -> void:
	_ai_state = AIState.BRANCH_STAND
	_idle_phase += delta
	rotation.y = lerp_angle(rotation.y, _home_yaw + sin(_idle_phase * 0.7) * 0.16, minf(1.0, delta * 5.0))
	_body_pivot.position.y = STAND_HIP_Y + sin(_idle_phase * 2.2) * 0.012
	_body_pivot.rotation.x = 0.04 + sin(_idle_phase * 2.2) * 0.05
	_arm_l.rotation = Vector3(-0.22, 0.0, -0.12)
	var wave_blend := clampf(sin(_idle_phase * 0.9) * 1.2 + 0.3, 0.0, 1.0)
	var wave_swing := sin(_idle_phase * 4.0) * 0.24 * wave_blend
	_arm_r.rotation = Vector3(
		lerpf(-0.22, -1.25, wave_blend) + sin(_idle_phase * 2.0) * 0.08,
		0.0,
		lerpf(0.12, 0.42, wave_blend) + wave_swing
	)


# ---------------------------------------------------------------------------
# Shared Movement, Animation & Carry Visuals (zero per-frame allocations)
# ---------------------------------------------------------------------------

func _move_towards(target: Vector3, speed: float, delta: float, stop_dist: float) -> bool:
	var dx := target.x - global_position.x
	var dz := target.z - global_position.z
	var dist_sq := dx * dx + dz * dz
	if dist_sq <= stop_dist * stop_dist:
		_reset_walking_limbs()
		return true

	var dist := sqrt(dist_sq)
	var inv_d := 1.0 / dist
	var nx := dx * inv_d
	var nz := dz * inv_d
	var step := minf(speed * delta, dist)
	global_position.x += nx * step
	global_position.z += nz * step

	var yaw := atan2(nx, nz)
	rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, delta * 12.0))

	_walk_phase += delta * 11.5
	var swing := sin(_walk_phase) * 0.55
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	if _carry_count > 0 and role == "server":
		_arm_l.rotation.x = -0.62
		_arm_r.rotation.x = -0.62
	else:
		_arm_l.rotation.x = -swing * 0.75
		_arm_r.rotation.x = swing * 0.75
	_body_pivot.position.y = STAND_HIP_Y + absf(sin(_walk_phase)) * 0.024
	return false


func _animate_idle(delta: float, face_yaw: float) -> void:
	_idle_phase += delta
	rotation.y = lerp_angle(rotation.y, face_yaw, minf(1.0, delta * 8.0))
	_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, minf(1.0, delta * 12.0))
	_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, minf(1.0, delta * 12.0))
	if _behind_counter:
		_arm_l.rotation.x = -0.92 + sin(_idle_phase * 2.4) * 0.08
		_arm_r.rotation.x = -0.84
	elif _carry_count > 0 and role == "server":
		_arm_l.rotation.x = -0.62
		_arm_r.rotation.x = -0.62
	else:
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.0, minf(1.0, delta * 12.0))
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.0, minf(1.0, delta * 12.0))
	_body_pivot.position.y = STAND_HIP_Y + sin(_idle_phase * 2.4) * 0.008


func _reset_walking_limbs() -> void:
	_leg_l.rotation.x = 0.0
	_leg_r.rotation.x = 0.0
	if _carry_count > 0 and role == "server":
		_arm_l.rotation.x = -0.62
		_arm_r.rotation.x = -0.62
	else:
		_arm_l.rotation.x = 0.0
		_arm_r.rotation.x = 0.0
	_body_pivot.position.y = STAND_HIP_Y


func _set_carry(kind: String, count: int) -> void:
	_carry_count = maxi(0, count)
	_carry_kind = kind if _carry_count > 0 else ""

	if _carry_tray != null:
		_carry_tray.visible = (_carry_count > 0)

	if _carry_count > 0 and _carry_vis_kind != _carry_kind:
		_carry_vis_kind = _carry_kind
		var item_mesh := LoopMeshes.get_item_mesh(_carry_kind, 0.56)
		for slot in _carry_slots:
			slot.mesh = item_mesh

	var vis_n := mini(_carry_count, MAX_CARRY_VIS)
	for i in _carry_slots.size():
		_carry_slots[i].visible = (i < vis_n)


func _clear_carry() -> void:
	_set_carry("", 0)


# ---------------------------------------------------------------------------
# Reference Caching Helpers
# ---------------------------------------------------------------------------

func _ensure_loop_refs() -> bool:
	if _loop != null and is_instance_valid(_loop):
		return true
	_refresh_loop_refs()
	return _loop != null


func _refresh_loop_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	_loop = tree.get_first_node_in_group("loop")
	if _loop == null:
		return
	if _loop.has_method("get_bakery"):
		_bakery = _loop.call("get_bakery")
	if _loop.has_method("get_taameya"):
		_taameya = _loop.call("get_taameya")
	if _loop.has_method("get_cooking"):
		_cooking = _loop.call("get_cooking")
	if _loop.has_method("get_customer_manager"):
		_customers = _loop.call("get_customer_manager")
	if _loop.has_method("get_cash_manager"):
		_cash = _loop.call("get_cash_manager")
	if _loop.has_method("get_delivery_station"):
		_delivery_station = _loop.call("get_delivery_station")
	if _loop.has_method("get_extra_station"):
		for k in ["potato", "egg", "pickles", "platter"]:
			_extra_stations[k] = _loop.call("get_extra_station", k)


func _get_extra_station(kind: String) -> Node:
	var cached: Variant = _extra_stations.get(kind, null)
	if cached != null and is_instance_valid(cached):
		return cached as Node
	if _loop != null and is_instance_valid(_loop) and _loop.has_method("get_extra_station"):
		var st: Node = _loop.call("get_extra_station", kind)
		_extra_stations[kind] = st
		return st
	return null


func _get_cooking_max_bread() -> int:
	var g := _get_game()
	if g != null:
		var v: Variant = g.get("assembly_max_bread")
		if v != null:
			return maxi(1, int(v))
	return 12


func _get_cooking_max_taameya() -> int:
	var g := _get_game()
	if g != null:
		var v: Variant = g.get("assembly_max_taameya")
		if v != null:
			return maxi(1, int(v))
	return 12


func _get_game() -> Node:
	if _game != null and is_instance_valid(_game):
		return _game
	_game = get_node_or_null("/root/Game")
	return _game


# ---------------------------------------------------------------------------
# Flat-Shaded Low-Poly Helper Character & Scooter Mesh Builders (Cached)
# ---------------------------------------------------------------------------

static func _get_role_meshes(role_id: String) -> Dictionary:
	if _role_mesh_cache.has(role_id):
		return _role_mesh_cache[role_id] as Dictionary
	var data := _build_role_meshes(role_id)
	_role_mesh_cache[role_id] = data
	return data


static func _build_role_meshes(role_id: String) -> Dictionary:
	var mat := LoopMeshes.get_matte_material()
	const W := 0.44
	const TORSO_H := 0.62
	const ARM_LEN := 0.50

	var scale_val := 1.0
	var shirt_col := LoopMeshes.COL_SHIRT
	var trouser_col := LoopMeshes.COL_TROUSER
	var sleeve_col := LoopMeshes.COL_SHIRT
	var shoe_col := LoopMeshes.COL_SHOE

	match role_id:
		"bakery_boy":
			scale_val = 0.91
			shirt_col = Color("#fff1ce")
			sleeve_col = shirt_col
			trouser_col = Color("#30405a")
		"shop_boy":
			scale_val = 0.90
			shirt_col = LoopMeshes.COL_CART_CREAM
			sleeve_col = LoopMeshes.COL_CART_CREAM
		"server", "shop_server":
			scale_val = 0.98
			shirt_col = LoopMeshes.COL_SHIRT
			sleeve_col = LoopMeshes.COL_SHIRT
		"waiter":
			scale_val = 0.98
			shirt_col = LoopMeshes.COL_VIP_SHIRT
			sleeve_col = LoopMeshes.COL_VIP_SHIRT
		"manager_bakery", "manager_cart", "manager_kitchen":
			scale_val = 1.02
			shirt_col = LoopMeshes.COL_GALABEYA
			sleeve_col = LoopMeshes.COL_GALABEYA
		"delivery_rider":
			scale_val = 0.98
			shirt_col = LoopMeshes.COL_CART_TEAL
			sleeve_col = LoopMeshes.COL_CART_TEAL
		"branch_manager":
			scale_val = 1.04
			shirt_col = COL_NAVY
			sleeve_col = COL_NAVY
			shoe_col = COL_VEST_DARK

	var leg_l_mesh: ArrayMesh
	var leg_r_mesh: ArrayMesh
	var leg_h := STAND_HIP_Y - 0.06
	for side in [-1.0, 1.0]:
		var leg_st := LoopMeshes.begin_surface()
		LoopMeshes.add_cyl(leg_st, 0.10, 0.085, leg_h, 6, trouser_col, Vector3(0, -leg_h * 0.5, 0))
		LoopMeshes.add_box(leg_st, Vector3(0.14, 0.07, 0.24), shoe_col, Vector3(0, -STAND_HIP_Y + 0.035, 0.04))
		var built_leg := LoopMeshes.finish_surface(leg_st, mat)
		if side < 0.0:
			leg_l_mesh = built_leg
		else:
			leg_r_mesh = built_leg

	var body_st := LoopMeshes.begin_surface()
	LoopMeshes.add_box(body_st, Vector3(W * 0.95, 0.18, W * 0.60), trouser_col, Vector3(0, -0.03, 0))
	LoopMeshes.add_cyl(body_st, W * 0.565, W * 0.57, 0.06, 8, LoopMeshes.COL_BELT, Vector3(0, 0.03, 0))
	LoopMeshes.add_cyl(body_st, W * 0.50, W * 0.56, TORSO_H, 8, shirt_col, Vector3(0, TORSO_H * 0.5, 0))
	LoopMeshes.add_sph(body_st, W * 0.50, 8, shirt_col, Vector3(0, TORSO_H - 0.02, 0), Vector3(1.05, 0.55, 0.85))

	# Role-specific torso details (apron / vest / jacket / badge / tie)
	match role_id:
		"bakery_boy":
			_add_apron(body_st, W, TORSO_H, Color("#bb3925"), Color("#84251c"))
			LoopMeshes.add_cyl(body_st, 0.252, 0.255, 0.08, 8, Color("#bb3925"), Vector3(0, 0.12, 0))
			LoopMeshes.add_box(body_st, Vector3(0.19, 0.22, 0.06), shirt_col, Vector3(0, 0.04, -0.24))
		"shop_boy":
			_add_apron(body_st, W, TORSO_H, LoopMeshes.COL_CART_TEAL, LoopMeshes.COL_CART_TEAL_DARK)
		"server":
			_add_apron(body_st, W, TORSO_H, LoopMeshes.COL_GOLD, LoopMeshes.COL_COPPER)
		"shop_server":
			_add_apron(body_st, W, TORSO_H, COL_WHITE_CAP, LoopMeshes.COL_CART_CREAM)
		"waiter":
			_add_apron(body_st, W, TORSO_H, COL_BURGUNDY, COL_BURGUNDY_DARK)
		"manager_bakery", "manager_cart", "manager_kitchen":
			# Dark vest + gold badge
			LoopMeshes.add_cyl(body_st, W * 0.52, W * 0.58, TORSO_H * 0.82, 8, COL_VEST_DARK, Vector3(0, TORSO_H * 0.48, 0))
			LoopMeshes.add_box(body_st, Vector3(0.08, 0.40, 0.04), shirt_col, Vector3(0, TORSO_H * 0.54, W * 0.53))
			LoopMeshes.add_cyl(body_st, 0.065, 0.065, 0.025, 6, COL_BADGE_GOLD, Vector3(0.13, TORSO_H * 0.66, W * 0.56), Vector3(PI * 0.5, 0, 0))
		"delivery_rider":
			# Teal delivery jacket trim
			LoopMeshes.add_box(body_st, Vector3(0.09, TORSO_H * 0.85, 0.03), LoopMeshes.COL_CART_TEAL_DARK, Vector3(0, TORSO_H * 0.48, W * 0.53))
			LoopMeshes.add_cyl(body_st, W * 0.53, W * 0.56, 0.10, 8, LoopMeshes.COL_CART_TEAL_DARK, Vector3(0, 0.14, 0))
		"branch_manager":
			# Smart navy jacket + crisp white V + burgundy tie + gold lapel pin
			LoopMeshes.add_box(body_st, Vector3(0.14, 0.34, 0.03), LoopMeshes.COL_VIP_SHIRT, Vector3(0, TORSO_H - 0.18, W * 0.51))
			LoopMeshes.add_box(body_st, Vector3(0.07, 0.34, 0.038), COL_BURGUNDY, Vector3(0, TORSO_H - 0.21, W * 0.53))
			LoopMeshes.add_cyl(body_st, 0.045, 0.045, 0.025, 6, COL_BADGE_GOLD, Vector3(-0.12, TORSO_H * 0.66, W * 0.54), Vector3(PI * 0.5, 0, 0))

	# Head & facial features
	var head_y := TORSO_H + 0.20
	var hr := 0.23
	LoopMeshes.add_sph(body_st, hr, 8, LoopMeshes.COL_SKIN_LIGHT, Vector3(0, head_y, 0), Vector3(1.0, 1.08, 0.98))
	LoopMeshes.add_box(body_st, Vector3(0.05, 0.07, 0.06), LoopMeshes.COL_NOSE, Vector3(0, head_y - 0.03, hr * 0.95))
	for sd in [-1.0, 1.0]:
		LoopMeshes.add_box(body_st, Vector3(0.045, 0.05, 0.02), LoopMeshes.COL_EYE, Vector3(sd * 0.08, head_y + 0.03, hr * 0.93))

	# Role-specific headwear
	match role_id:
		"bakery_boy":
			# Dark curls peeking out from a red-banded cotton skullcap.
			for i in 9:
				var a := 0.84 + i * 0.575
				LoopMeshes.add_sph(body_st, 0.093, 6, LoopMeshes.COL_HAIR_EFFENDI, Vector3(sin(a) * 0.19, head_y + 0.05, cos(a) * 0.19))
			LoopMeshes.add_cyl(body_st, 0.26, 0.263, 0.065, 10, Color("#bb3925"), Vector3(0, head_y + 0.135, 0))
			LoopMeshes.add_cyl(body_st, 0.215, 0.26, 0.115, 10, shirt_col, Vector3(0, head_y + 0.225, 0))
		"shop_boy":
			_add_cap(body_st, head_y, hr, LoopMeshes.COL_CART_TEAL, LoopMeshes.COL_CART_TEAL_DARK)
		"server":
			_add_cap(body_st, head_y, hr, LoopMeshes.COL_GOLD, LoopMeshes.COL_COPPER)
		"shop_server":
			# A short brimless cook's cap leaves his face visible from the high camera.
			LoopMeshes.add_cyl(body_st, 0.23, 0.25, 0.16, 10, COL_WHITE_CAP, Vector3(0, head_y + 0.19, 0))
			LoopMeshes.add_cyl(body_st, 0.246, 0.24, 0.045, 10, LoopMeshes.COL_HAIR_EFFENDI, Vector3(0, head_y + 0.09, -0.02))
			LoopMeshes.add_box(body_st, Vector3(0.19, 0.052, 0.05), LoopMeshes.COL_HAIR_EFFENDI, Vector3(0, head_y - 0.08, hr))
		"waiter":
			_add_cap(body_st, head_y, hr, COL_BURGUNDY, COL_BURGUNDY_DARK)
		"manager_bakery", "manager_cart", "manager_kitchen":
			_add_cap(body_st, head_y, hr, COL_WHITE_CAP, LoopMeshes.COL_STEEL)
			# Small distinguished mustache
			LoopMeshes.add_box(body_st, Vector3(0.14, 0.035, 0.04), LoopMeshes.COL_HAIR_EFFENDI, Vector3(0, head_y - 0.08, hr * 0.96))
		"delivery_rider":
			# Red safety helmet + dark visor
			LoopMeshes.add_sph(body_st, hr * 1.16, 10, LoopMeshes.COL_CART_RED, Vector3(0, head_y + 0.04, -0.02), Vector3(1.04, 0.96, 1.08))
			LoopMeshes.add_box(body_st, Vector3(0.32, 0.10, 0.08), LoopMeshes.COL_SUNGLASSES, Vector3(0, head_y + 0.04, hr * 0.98))
			LoopMeshes.add_box(body_st, Vector3(0.36, 0.04, 0.14), LoopMeshes.COL_CART_CREAM, Vector3(0, head_y + 0.14, hr * 0.72), Vector3(0.14, 0, 0))
		"branch_manager":
			LoopMeshes.add_sph(body_st, hr * 1.03, 8, LoopMeshes.COL_HAIR_EFFENDI, Vector3(0, head_y + hr * 0.50, -0.02), Vector3(1.0, 0.70, 1.02))
			for sd in [-1.0, 1.0]:
				LoopMeshes.add_torus(body_st, 0.055, 0.012, 8, 4, LoopMeshes.COL_GLASSES_GOLD, Vector3(sd * 0.085, head_y + 0.035, hr * 0.95), Vector3(PI * 0.5, 0, 0))
			LoopMeshes.add_box(body_st, Vector3(0.06, 0.012, 0.012), LoopMeshes.COL_GLASSES_GOLD, Vector3(0, head_y + 0.04, hr * 0.97))

	var body_mesh := LoopMeshes.finish_surface(body_st, mat)

	var arm_l_mesh: ArrayMesh
	var arm_r_mesh: ArrayMesh
	for side in [-1.0, 1.0]:
		var arm_st := LoopMeshes.begin_surface()
		LoopMeshes.add_cyl(arm_st, 0.095, 0.086, ARM_LEN * 0.55, 6, sleeve_col, Vector3(0, -ARM_LEN * 0.275, 0))
		LoopMeshes.add_cyl(arm_st, 0.07, 0.063, ARM_LEN * 0.50, 6, sleeve_col, Vector3(0, -ARM_LEN * 0.77, 0))
		LoopMeshes.add_sph(arm_st, 0.08, 6, LoopMeshes.COL_SKIN_LIGHT, Vector3(0, -ARM_LEN * 1.02, 0))
		var built_arm := LoopMeshes.finish_surface(arm_st, mat)
		if side < 0.0:
			arm_l_mesh = built_arm
		else:
			arm_r_mesh = built_arm

	return {
		"leg_l": leg_l_mesh,
		"leg_r": leg_r_mesh,
		"body": body_mesh,
		"arm_l": arm_l_mesh,
		"arm_r": arm_r_mesh,
		"scale": scale_val,
	}


static func _add_apron(st: SurfaceTool, w: float, torso_h: float, apron_col: Color, pocket_col: Color) -> void:
	# Front apron bib + lower wrap + pocket
	LoopMeshes.add_box(st, Vector3(w * 0.72, torso_h * 0.80, 0.05), apron_col, Vector3(0, torso_h * 0.36, w * 0.54))
	LoopMeshes.add_box(st, Vector3(w * 0.86, 0.32, 0.06), apron_col, Vector3(0, -0.02, w * 0.44))
	LoopMeshes.add_box(st, Vector3(w * 0.46, 0.16, 0.03), pocket_col, Vector3(0, 0.14, w * 0.57))
	LoopMeshes.add_box(st, Vector3(w * 0.98, 0.05, w * 0.64), pocket_col, Vector3(0, 0.22, 0))


static func _add_cap(st: SurfaceTool, head_y: float, hr: float, cap_col: Color, brim_col: Color) -> void:
	LoopMeshes.add_sph(st, hr * 1.06, 8, cap_col, Vector3(0, head_y + hr * 0.46, -0.01), Vector3(1.03, 0.74, 1.05))
	LoopMeshes.add_box(st, Vector3(0.30, 0.032, 0.18), brim_col, Vector3(0, head_y + hr * 0.30, hr * 0.94), Vector3(0.14, 0, 0))


static func _ensure_scooter_meshes() -> void:
	if _scooter_matte_mesh != null:
		return

	var st := LoopMeshes.begin_surface()
	# Front & rear chunky tires
	LoopMeshes.add_cyl(st, 0.22, 0.22, 0.14, 10, COL_TIRE, Vector3(0, 0.22, 0.56), Vector3(0, 0, PI * 0.5))
	LoopMeshes.add_cyl(st, 0.22, 0.22, 0.16, 10, COL_TIRE, Vector3(0, 0.22, -0.48), Vector3(0, 0, PI * 0.5))
	# Floorboard & lower chassis
	LoopMeshes.add_box(st, Vector3(0.36, 0.10, 0.68), LoopMeshes.COL_CART_TEAL_DARK, Vector3(0, 0.24, 0.04))
	# Front shield & mudguard
	LoopMeshes.add_box(st, Vector3(0.36, 0.54, 0.14), LoopMeshes.COL_CART_TEAL, Vector3(0, 0.56, 0.42), Vector3(-0.22, 0, 0))
	LoopMeshes.add_box(st, Vector3(0.22, 0.10, 0.34), LoopMeshes.COL_CART_TEAL, Vector3(0, 0.38, 0.56), Vector3(0.2, 0, 0))
	# Rear body fairing & padded seat
	LoopMeshes.add_box(st, Vector3(0.38, 0.28, 0.56), LoopMeshes.COL_CART_TEAL, Vector3(0, 0.44, -0.26))
	LoopMeshes.add_box(st, Vector3(0.34, 0.12, 0.46), COL_TIRE, Vector3(0, 0.62, -0.10))
	# Headlight housing
	LoopMeshes.add_cyl(st, 0.09, 0.09, 0.10, 8, LoopMeshes.COL_SIGN_YELLOW, Vector3(0, 0.80, 0.46), Vector3(PI * 0.5, 0, 0))
	# Rear insulated delivery box (red + cream lid + gold latch)
	LoopMeshes.add_box(st, Vector3(0.48, 0.38, 0.44), LoopMeshes.COL_CART_RED, Vector3(0, 0.78, -0.44))
	LoopMeshes.add_box(st, Vector3(0.51, 0.06, 0.47), LoopMeshes.COL_CART_CREAM, Vector3(0, 0.99, -0.44))
	LoopMeshes.add_box(st, Vector3(0.10, 0.08, 0.04), COL_BADGE_GOLD, Vector3(0, 0.92, -0.67))
	_scooter_matte_mesh = LoopMeshes.finish_surface(st, LoopMeshes.get_matte_material())

	var mst := LoopMeshes.begin_surface()
	# Wheel hubs, front fork, handlebars, rear rack
	LoopMeshes.add_cyl(mst, 0.10, 0.10, 0.16, 8, LoopMeshes.COL_STEEL, Vector3(0, 0.22, 0.56), Vector3(0, 0, PI * 0.5))
	LoopMeshes.add_cyl(mst, 0.10, 0.10, 0.18, 8, LoopMeshes.COL_STEEL, Vector3(0, 0.22, -0.48), Vector3(0, 0, PI * 0.5))
	LoopMeshes.add_cyl(mst, 0.04, 0.04, 0.62, 6, LoopMeshes.COL_STEEL, Vector3(0, 0.58, 0.44), Vector3(-0.22, 0, 0))
	LoopMeshes.add_cyl(mst, 0.025, 0.025, 0.58, 6, LoopMeshes.COL_STEEL, Vector3(0, 0.88, 0.34), Vector3(0, 0, PI * 0.5))
	LoopMeshes.add_box(mst, Vector3(0.36, 0.04, 0.36), LoopMeshes.COL_STEEL_DARK, Vector3(0, 0.58, -0.44))
	_scooter_metal_mesh = LoopMeshes.finish_surface(mst, LoopMeshes.get_metal_material())

	var pst := LoopMeshes.begin_surface()
	LoopMeshes.add_box(pst, Vector3(0.28, 0.14, 0.24), LoopMeshes.COL_BREAD_TOP, Vector3(0, 0.07, 0))
	LoopMeshes.add_box(pst, Vector3(0.30, 0.04, 0.08), LoopMeshes.COL_CART_RED, Vector3(0, 0.14, 0))
	_parcel_mesh = LoopMeshes.finish_surface(pst, LoopMeshes.get_matte_material())
