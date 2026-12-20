extends Node3D
## Taameya frying station (طاسة الطعمية) positioned at the world's pan stand.
## Standing in front of (or beside) the fryer fries and picks up "taameya" onto the player's back stack.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

@export var pickup_radius: float = 1.30
@export var side_pickup_radius: float = 1.30
@export var standing_offset: Vector3 = Vector3(0.15, -0.12, 1.35)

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
		# Stage 1 world builds the full industrial steel taameya frying station & pan in EnvTiers
		_compact_stand.visible = false
	if _sizzle_batch != null:
		_sizzle_batch.position = Vector3(0.0, 0.89 if compact else 1.00, 0.0 if compact else 0.05)
		_sizzle_batch.scale = Vector3.ONE * (0.85 if compact else 1.0)
	if _floor_ring != null:
		_floor_ring.scale = Vector3(0.55, 1.0, 0.55) if compact else Vector3.ONE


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
	# Small round brass frying pan stand tucked right beside the Stage 1 cart
	var walnut := Color("#5A3624")
	var brass := Color("#B89452")
	var brass_dark := Color("#8C6E3A")
	for i: int in range(3):
		var a: float = float(i) * TAU / 3.0 + 0.3
		LoopMeshes.add_box(st, Vector3(0.032, 0.68, 0.032), walnut, Vector3(cos(a) * 0.14, 0.34, sin(a) * 0.14))
	LoopMeshes.add_cyl(st, 0.16, 0.16, 0.025, 10, brass_dark, Vector3(0.0, 0.32, 0.0))
	LoopMeshes.add_cyl(st, 0.24, 0.20, 0.07, 12, brass, Vector3(0.0, 0.71, 0.0))
	LoopMeshes.add_cyl(st, 0.20, 0.18, 0.04, 12, LoopMeshes.COL_STEEL_DARK, Vector3(0.0, 0.76, 0.0))
	LoopMeshes.add_cyl(st, 0.16, 0.16, 0.018, 10, Color("#5A3A18"), Vector3(0.0, 0.775, 0.0))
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
	var base_y: float = 0.89 if _compact_mode else 1.00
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
