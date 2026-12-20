extends Node3D
## Taameya frying station (طاسة الطعمية) positioned at the world's pan stand.
## Standing in front of (or beside) the fryer fries and picks up "taameya" onto the player's back stack.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

@export var pickup_radius: float = 1.30
@export var side_pickup_radius: float = 1.30
@export var standing_offset: Vector3 = Vector3(0.15, -0.12, 1.35)

const COMPACT_OIL_Y: float = 0.96

var _standing_marker: Marker3D
var _floor_ring: MeshInstance3D
var _sizzle_batch: MeshInstance3D
var _compact_stand: MeshInstance3D
var _compact_mode: bool = false
var _player: Node3D
var _loop: Node
var _game: Node
var _zone_ids: Array[String] = ["taameya_fryer", "taameya_side"]
var _timer: float = 0.0
var _sizzle_phase: float = 0.0
var _active: bool = false


func _ready() -> void:
	_build_visuals()
	update_zones()


func _exit_tree() -> void:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("unregister_zone"):
		loop_node.call("unregister_zone", "taameya_fryer")
		loop_node.call("unregister_zone", "taameya_side")


func set_standing_offset(offset: Vector3) -> void:
	standing_offset = offset
	if _standing_marker != null:
		_standing_marker.position = standing_offset
	if _floor_ring != null:
		_floor_ring.position = Vector3(standing_offset.x, 0.028 - global_position.y, standing_offset.z)
	update_zones()


func update_zones() -> void:
	if not is_inside_tree():
		return
	if _floor_ring != null:
		_floor_ring.position = Vector3(standing_offset.x, 0.028 - global_position.y, standing_offset.z)
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("register_zone"):
		loop_node.call("register_zone", "taameya_fryer", get_standing_spot(), pickup_radius)
		loop_node.call("register_zone", "taameya_side", global_position, side_pickup_radius)


func set_compact_stage1(compact: bool) -> void:
	_compact_mode = compact
	if _compact_stand != null:
		_compact_stand.visible = compact
	if _sizzle_batch != null:
		_sizzle_batch.position = Vector3(-0.08, COMPACT_OIL_Y, 0.0) if compact else Vector3(0.0, 1.00, 0.05)
		_sizzle_batch.scale = Vector3.ONE * (0.75 if compact else 1.0)
	if _floor_ring != null:
		_floor_ring.scale = Vector3(0.48, 1.0, 0.48) if compact else Vector3.ONE


func _build_visuals() -> void:
	# Reachable standing spot in front of PanStandCollider
	_standing_marker = Marker3D.new()
	_standing_marker.name = "StandingSpot"
	_standing_marker.position = standing_offset
	add_child(_standing_marker)

	_floor_ring = MeshInstance3D.new()
	_floor_ring.name = "FloorRing"
	_floor_ring.mesh = LoopMeshes.build_floor_ring_mesh(0.68, LoopMeshes.COL_TAAMEYA, LoopMeshes.COL_CART_CREAM)
	_floor_ring.position = Vector3(standing_offset.x, -0.092, standing_offset.z)
	_floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor_ring)

	_compact_stand = MeshInstance3D.new()
	_compact_stand.name = "CompactFryerStand"
	_compact_stand.mesh = _build_compact_stand_mesh()
	_compact_stand.visible = false
	add_child(_compact_stand)

	# Small animated taameya patties sitting over the hot oil pan for live frying feedback
	_sizzle_batch = MeshInstance3D.new()
	_sizzle_batch.name = "SizzleBatch"
	_sizzle_batch.mesh = LoopMeshes.build_taameya_mesh(0.85)
	_sizzle_batch.position = Vector3(0.0, 1.00, 0.05)
	add_child(_sizzle_batch)


func _build_compact_stand_mesh() -> ArrayMesh:
	var st := LoopMeshes.begin_surface()
	# Stage 1 street frying station: dark steel range, big black pan of hot oil, side draining tray.
	var steel := Color("#46494C")
	var steel_dark := Color("#2C2E30")
	var steel_edge := Color("#6A6E71")
	var pan_black := Color("#1E1E20")
	var oil := Color("#B59A2E")
	var range_h: float = 0.76
	LoopMeshes.add_box(st, Vector3(1.40, range_h - 0.10, 0.86), steel, Vector3(0.0, 0.10 + (range_h - 0.10) * 0.5, 0.0))
	LoopMeshes.add_box(st, Vector3(1.44, 0.05, 0.90), steel_edge, Vector3(0.0, range_h, 0.0))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			LoopMeshes.add_box(st, Vector3(0.07, 0.12, 0.07), steel_dark, Vector3(sx * 0.64, 0.06, sz * 0.38))
	# Front panel: two oven doors with handles and burner knobs
	for dx: float in [-0.34, 0.34]:
		LoopMeshes.add_box(st, Vector3(0.60, 0.40, 0.02), steel_dark, Vector3(dx, 0.38, 0.435))
		LoopMeshes.add_box(st, Vector3(0.36, 0.03, 0.03), steel_edge, Vector3(dx, 0.54, 0.45))
	for kx: float in [-0.5, -0.3, 0.3, 0.5]:
		LoopMeshes.add_cyl(st, 0.025, 0.025, 0.03, 6, steel_edge, Vector3(kx, 0.66, 0.45), Vector3(PI * 0.5, 0.0, 0.0))
	# Big frying pan centred on the range with golden oil and frying patties
	LoopMeshes.add_cyl(st, 0.12, 0.14, 0.06, 8, steel_dark, Vector3(-0.08, range_h + 0.05, 0.0))
	LoopMeshes.add_cyl(st, 0.50, 0.40, 0.14, 16, pan_black, Vector3(-0.08, range_h + 0.15, 0.0))
	LoopMeshes.add_cyl(st, 0.46, 0.46, 0.02, 16, oil, Vector3(-0.08, range_h + 0.215, 0.0))
	LoopMeshes.add_box(st, Vector3(0.30, 0.04, 0.05), pan_black, Vector3(0.52, range_h + 0.2, 0.0))
	var patties: Array[Vector2] = [
		Vector2(-0.30, -0.12), Vector2(-0.12, -0.24), Vector2(0.08, -0.16), Vector2(0.18, 0.04),
		Vector2(0.02, 0.20), Vector2(-0.20, 0.18), Vector2(-0.34, 0.06), Vector2(-0.08, 0.0),
	]
	for pp: Vector2 in patties:
		LoopMeshes.add_cyl(st, 0.065, 0.07, 0.04, 7, LoopMeshes.COL_TAAMEYA_CRUST, Vector3(-0.08 + pp.x, range_h + 0.235, pp.y))
	# Draining tray on the back-left corner
	LoopMeshes.add_box(st, Vector3(0.40, 0.14, 0.34), pan_black, Vector3(-0.46, range_h + 0.07, -0.24))
	LoopMeshes.add_box(st, Vector3(0.34, 0.02, 0.28), steel_edge, Vector3(-0.46, range_h + 0.13, -0.24))
	return LoopMeshes.finish_surface(st, LoopMeshes.get_matte_material())


func _physics_process(delta: float) -> void:
	var p := _get_player()
	if p == null:
		_timer = 0.0
		_active = false
		_update_sizzle_fx(delta)
		return

	if not _is_player_in_range(p):
		_timer = 0.0
		_active = false
		_update_sizzle_fx(delta)
		return

	_active = true
	_update_sizzle_fx(delta)

	_timer -= delta
	if _timer <= 0.0:
		_timer = _get_pickup_interval()
		_try_give_taameya(p)


func _update_sizzle_fx(delta: float) -> void:
	if _sizzle_batch == null:
		return
	var base_y: float = COMPACT_OIL_Y if _compact_mode else 1.00
	if _active:
		_sizzle_phase += delta * 14.0
		_sizzle_batch.position.y = base_y + 0.02 + absf(sin(_sizzle_phase)) * 0.06
		_sizzle_batch.rotation.y += delta * 2.2
	else:
		_sizzle_batch.position.y = lerpf(_sizzle_batch.position.y, base_y, minf(1.0, delta * 10.0))


func get_standing_spot() -> Vector3:
	if _standing_marker != null:
		return _standing_marker.global_position
	return global_position + standing_offset


func take_taameya_for_helper(max_n: int) -> int:
	if max_n <= 0:
		return 0
	_active = true
	return max_n


func get_pickup_batch() -> int:
	var game := _get_game()
	if game != null and game.has_method("station_level"):
		return maxi(1, int(game.call("station_level", "taameya", "capacity")))
	return 1


func _is_player_in_range(p: Node3D) -> bool:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("is_any_zone_active"):
		return bool(loop_node.call("is_any_zone_active", _zone_ids))
	var spot := get_standing_spot()
	var dx := p.global_position.x - spot.x
	var dz := p.global_position.z - spot.z
	if dx * dx + dz * dz <= pickup_radius * pickup_radius:
		return true
	var cdx := p.global_position.x - global_position.x
	var cdz := p.global_position.z - global_position.z
	return cdx * cdx + cdz * cdz <= side_pickup_radius * side_pickup_radius


func _get_loop() -> Node:
	if _loop != null and is_instance_valid(_loop):
		return _loop
	var tree := get_tree()
	if tree != null:
		_loop = tree.get_first_node_in_group("loop")
	return _loop


func _try_give_taameya(p: Node3D) -> void:
	if p.has_method("add_to_stack"):
		p.call("add_to_stack", "taameya", get_pickup_batch())


func _get_game() -> Node:
	if _game != null and is_instance_valid(_game):
		return _game
	_game = get_node_or_null("/root/Game")
	return _game


func _get_pickup_interval() -> float:
	var game := _get_game()
	if game != null:
		var val: Variant = game.get("taameya_interval")
		if val != null:
			return maxf(0.08, float(val))
	return 0.24


func _get_player() -> Node3D:
	if _player != null and is_instance_valid(_player):
		return _player
	var tree := get_tree()
	if tree == null:
		return null
	var node := tree.get_first_node_in_group("player")
	if node is Node3D:
		_player = node as Node3D
	return _player
