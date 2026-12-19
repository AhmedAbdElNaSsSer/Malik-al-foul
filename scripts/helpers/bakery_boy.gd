extends "res://scripts/helpers/helper_worker.gd"
## The board is the bread in transit between the two stations.

const WALK_TIME := 1.85
const TURN_TIME := 0.76
const LEG_TIME := WALK_TIME + TURN_TIME
const CAPACITY := 6

var _oven: Vector3
var _shop: Vector3
var _oven_control: Vector3
var _shop_control: Vector3
var _oven_yaw: float
var _shop_yaw: float
var _elapsed := 0.0
var _returning := true
var _board: MeshInstance3D
var _loaves: MultiMeshInstance3D
var _fill: StandardMaterial3D


func _ready() -> void:
	role = "bakery_boy"
	super()
	_build_bread_board()
	_fill = LoopMeshes.get_matte_material().duplicate() as StandardMaterial3D
	for part: GeometryInstance3D in [_body_mesh, _arm_l, _arm_r, _leg_l, _leg_r, _board, _loaves]:
		part.material_override = _fill


func start_route(layout: Dictionary) -> void:
	_refresh_loop_refs()
	_cooking.bakery_runner = self
	# A layout change can happen halfway through a delivery. Keep that load.
	if not is_active():
		_returning = true
		_elapsed = WALK_TIME + TURN_TIME * 0.5
	if layout.stage in [4, 5]:
		_fill.albedo_color = Color.WHITE
		# Round the end of the prep bench and deliver beside the server.
		_oven = layout.bakery_standing
		_shop = layout.cook_spot + Vector3(0.36, 0, 0)
		_oven_control = _oven + Vector3(1.22, 0, 0.24)
		_shop_control = _shop + Vector3(0.72, 0, -1.17)
		_oven_yaw = PI
		_shop_yaw = 0.0
	elif layout.get("shop_counter", false):
		_fill.albedo_color = Color(1.45, 1.42, 1.36) # Deep shade under the awning.
		# Approach the short end of the bread table, clear of the queue.
		_oven = layout.bakery_pos + Vector3(2.60, 0, -0.05)
		_shop = layout.cart_pos + Vector3(-0.36, 0, -3.66)
		_oven_control = _oven + Vector3(0.91, 0, -0.73)
		_shop_control = _shop + Vector3(-0.66, 0, -0.55)
		_oven_yaw = -PI * 0.5
		_shop_yaw = 0.0
	else:
		_fill.albedo_color = Color.WHITE
		# Indoors the oven is on the right. Cross the back aisle, stopping
		# just inside the two managers' positions, away from the dining room.
		_oven = layout.bakery_standing + Vector3(-0.56, 0, -0.52)
		_shop = layout.cook_spot + Vector3(1.45, 0, 0)
		_oven_control = _oven + Vector3(-1.1, 0, -0.85)
		_shop_control = _shop + Vector3(1.2, 0, 0)
		_oven_yaw = PI * 0.5
		_shop_yaw = PI
	_home_pos = _oven
	set_active(true)
	_pose()


func stop_route() -> void:
	_cooking.bakery_runner = null
	if _carry_count > 0:
		_bakery.return_bread(_carry_count)
	_clear_carry()


func _physics_process(delta: float) -> void:
	# Faster trips at higher helper levels, with the same path and board.
	_elapsed += delta * (1.0 + 0.16 * (_level - 1))
	if _elapsed >= LEG_TIME:
		_elapsed -= LEG_TIME
		_returning = not _returning
	_pose()
	if _elapsed < WALK_TIME:
		return
	if _returning and _carry_count == 0:
		var space: int = _cooking.get_bread_space()
		var taken: int = _bakery.take_bread_for_helper(mini(CAPACITY, space))
		if taken == 0:
			# Stay facing the table until both stock and counter space exist.
			_elapsed = minf(_elapsed, WALK_TIME + TURN_TIME * 0.5)
			return
		_set_carry("bread", taken)
	elif not _returning and _carry_count > 0:
		# If capacity was reduced mid-trip, wait rather than drop part of a load.
		if _cooking.get_bread_buffer() + _carry_count > _get_cooking_max_bread():
			_elapsed = minf(_elapsed, WALK_TIME + TURN_TIME * 0.5)
			return
		# Release the counter reservation and deposit in the same physics tick.
		var delivered := _carry_count
		_clear_carry()
		_cooking.deposit_bread_from_helper(delivered)


func _set_carry(kind: String, count: int) -> void:
	# Replace the base worker's back stack with the wooden board.
	_carry_count = count
	_carry_kind = kind if count > 0 else ""
	_loaves.multimesh.visible_instance_count = count


func _pose() -> void:
	var t := clampf(_elapsed / WALK_TIME, 0.0, 1.0)
	# Ease into the stops; use distance along the curve to phase the feet.
	var u := lerpf(t, smoothstep(0.0, 1.0, t), 0.55)
	if _returning:
		u = 1.0 - u
	position = _oven.bezier_interpolate(_oven_control, _shop_control, _shop, u)
	var tangent := _oven.bezier_derivative(_oven_control, _shop_control, _shop, u)
	var yaw := atan2(tangent.x, tangent.z)
	var turn := clampf((_elapsed - WALK_TIME) / TURN_TIME, 0.0, 1.0)
	# Turn to the table, pause for the handoff, then face the next leg.
	var facing := _oven_yaw if _returning else _shop_yaw
	rotation.y = lerp_angle(yaw + (PI if _returning else 0.0), facing, smoothstep(0.0, 0.4, turn))
	rotation.y = lerp_angle(rotation.y, yaw + (0.0 if _returning else PI), smoothstep(0.6, 1.0, turn))

	var stride := sin(u * TAU * 3.0) * (-1.0 if _returning else 1.0)
	stride += 0.25 * sin(turn * TAU * 2.0)
	_leg_l.rotation.x = stride * 0.46
	_leg_r.rotation.x = -_leg_l.rotation.x
	_body_pivot.position.y = STAND_HIP_Y + absf(stride) * 0.035 - sin(turn * PI) * 0.055

	# Carry low while walking. Lift clear of the bread stack before turning
	# and keep the board level on the palms throughout the handoff.
	# The near corner of the tray reaches the bakery before the boy does.
	var lift := 1.0 - smoothstep(0.16, 0.35, u) + smoothstep(0.73, 0.96, u)
	var reach := lerpf(0.94 if _returning else 1.22, 2.13, lift)
	_arm_l.rotation.x = -reach
	_arm_r.rotation.x = -reach
	_board.position.y = 0.645 - 0.51 * cos(reach)


func _build_bread_board() -> void:
	var wood := LoopMeshes.begin_surface()
	for i in 4:
		LoopMeshes.add_box(wood, Vector3(1.40, 0.068, 0.223), Color("#b76d35") if i % 2 else Color("#cd874a"), Vector3(0, 0, (i - 1.5) * 0.226))
	for side in [-1, 1]:
		LoopMeshes.add_box(wood, Vector3(0.052, 0.105, 0.93), Color("#78411e"), Vector3(side * 0.688, 0.015, 0))
		LoopMeshes.add_box(wood, Vector3(1.40, 0.105, 0.042), Color("#8f4e29"), Vector3(0, 0.015, side * 0.45))
	_board = MeshInstance3D.new()
	_board.name = "BreadBoard"
	_board.mesh = LoopMeshes.finish_surface(wood, LoopMeshes.get_matte_material())
	_board.position.z = 0.74
	_body_pivot.add_child(_board)
	var bread := MultiMesh.new()
	bread.transform_format = MultiMesh.TRANSFORM_3D
	bread.mesh = LoopMeshes.build_baladi_loaf()
	bread.instance_count = CAPACITY
	bread.visible_instance_count = 0
	for i in CAPACITY:
		var column := i % 3 - 1
		var p := Vector3(column * 0.435, 0.05, -0.216 if i < 3 else 0.216)
		bread.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -column), p))
	_loaves = MultiMeshInstance3D.new()
	_loaves.name = "BaladiBread"
	_loaves.multimesh = bread
	_board.add_child(_loaves)
