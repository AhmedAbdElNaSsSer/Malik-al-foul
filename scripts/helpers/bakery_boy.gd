extends "res://scripts/helpers/helper_worker.gd"
## Bakery runner for the small shop and indoor kitchens. Transfers run separately.

const WALK_TIME := 1.85
const TURN_TIME := 0.76
const LEG_TIME := WALK_TIME + TURN_TIME

var _oven: Vector3
var _shop: Vector3
var _oven_control: Vector3
var _shop_control: Vector3
var _oven_yaw: float
var _shop_yaw: float
var _elapsed := 0.0
var _board: MeshInstance3D
var _loaves: MeshInstance3D
var _fill: StandardMaterial3D


func _ready() -> void:
	role = "bakery_boy"
	super()
	_build_bread_board()
	_fill = LoopMeshes.get_matte_material().duplicate() as StandardMaterial3D
	for part: MeshInstance3D in [_body_mesh, _arm_l, _arm_r, _leg_l, _leg_r, _board, _loaves]:
		part.material_override = _fill


func start_route(layout: Dictionary) -> void:
	_elapsed = 0.0
	if layout.get("shop_counter", false):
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


func _physics_process(delta: float) -> void:
	_elapsed = fmod(_elapsed + delta, LEG_TIME * 2.0)
	_pose()


func _pose() -> void:
	var returning := _elapsed >= LEG_TIME
	var time := fmod(_elapsed, LEG_TIME)
	var t := clampf(time / WALK_TIME, 0.0, 1.0)
	# Ease into the stops; use distance along the curve to phase the feet.
	var u := lerpf(t, smoothstep(0.0, 1.0, t), 0.55)
	if returning:
		u = 1.0 - u
	position = _oven.bezier_interpolate(_oven_control, _shop_control, _shop, u)
	var tangent := _oven.bezier_derivative(_oven_control, _shop_control, _shop, u)
	var yaw := atan2(tangent.x, tangent.z)
	var turn := clampf((time - WALK_TIME) / TURN_TIME, 0.0, 1.0)
	# Turn to the table, pause for the handoff, then face the next leg.
	var facing := _oven_yaw if returning else _shop_yaw
	rotation.y = lerp_angle(yaw + (PI if returning else 0.0), facing, smoothstep(0.0, 0.4, turn))
	rotation.y = lerp_angle(rotation.y, yaw + (0.0 if returning else PI), smoothstep(0.6, 1.0, turn))
	_loaves.visible = turn >= 0.5 if returning else turn < 0.5

	var stride := sin(u * TAU * 3.0) * (-1.0 if returning else 1.0)
	stride += 0.25 * sin(turn * TAU * 2.0)
	_leg_l.rotation.x = stride * 0.46
	_leg_r.rotation.x = -_leg_l.rotation.x
	_body_pivot.position.y = STAND_HIP_Y + absf(stride) * 0.035 - sin(turn * PI) * 0.055

	# Carry low while walking. Lift clear of the bread stack before turning
	# and keep the board level on the palms throughout the handoff.
	# The near corner of the tray reaches the bakery before the boy does.
	var lift := 1.0 - smoothstep(0.16, 0.35, u) + smoothstep(0.73, 0.96, u)
	var reach := lerpf(0.94 if returning else 1.22, 2.13, lift)
	_arm_l.rotation.x = -reach
	_arm_r.rotation.x = -reach
	_board.position.y = 0.645 - 0.51 * cos(reach)


func _build_bread_board() -> void:
	var wood := LoopMeshes.begin_surface()
	var bread := LoopMeshes.begin_surface()
	for i in 4:
		LoopMeshes.add_box(wood, Vector3(1.40, 0.068, 0.223), Color("#b76d35") if i % 2 else Color("#cd874a"), Vector3(0, 0, (i - 1.5) * 0.226))
	for side in [-1, 1]:
		LoopMeshes.add_box(wood, Vector3(0.052, 0.105, 0.93), Color("#78411e"), Vector3(side * 0.688, 0.015, 0))
		LoopMeshes.add_box(wood, Vector3(1.40, 0.105, 0.042), Color("#8f4e29"), Vector3(0, 0.015, side * 0.45))
		for column in range(-1, 2):
			var p := Vector3(column * 0.435, 0.095, side * 0.216)
			LoopMeshes.add_cyl(bread, 0.20, 0.19, 0.09, 10, Color("#ce7529"), p)
			p.y += 0.044
			LoopMeshes.add_sph(bread, 0.208, 10, Color("#ffca72"), p, Vector3(1, 0.45, 1))
			for mark in 5:
				var a := mark * 2.4 + column
				var spot := p + Vector3(cos(a) * 0.11, 0.076, sin(a) * 0.11)
				LoopMeshes.add_box(bread, Vector3(0.044, 0.012, 0.04), Color("#a0561c"), spot)
	_board = MeshInstance3D.new()
	_board.name = "BreadBoard"
	_board.mesh = LoopMeshes.finish_surface(wood, LoopMeshes.get_matte_material())
	_board.position.z = 0.74
	_body_pivot.add_child(_board)
	_loaves = MeshInstance3D.new()
	_loaves.name = "BaladiBread"
	_loaves.mesh = LoopMeshes.finish_surface(bread, LoopMeshes.get_matte_material())
	_board.add_child(_loaves)
