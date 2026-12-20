extends Node3D
## Bakery station (الفرن / مخبز العيش).
## Automatically produces baladi bread ("bread") at Game.bakery_interval up to Game.bakery_capacity.
## Player stands near the front standing spot to pick up bread onto their back stack.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

const MAX_VISUAL_BREAD: int = 12
const BREAD_LAYER_H: float = 0.085

@export var pickup_radius: float = 1.40
@export var side_pickup_radius: float = 1.35
@export var pickup_interval: float = 0.14
@export var standing_offset: Vector3 = Vector3(0.05, -0.12, 1.65)

var _visual_root: Node3D
var _oven_mesh: MeshInstance3D
var _compact_stand_mesh: MeshInstance3D
var _standing_marker: Marker3D
var _floor_ring: MeshInstance3D
var _bread_meshes: Array[MeshInstance3D] = []
var _player: Node3D
var _loop: Node
var _game: Node
var _zone_ids: Array[String] = ["bakery", "bakery_side"]

var _bread_count: int = 0
var _bake_timer: float = 0.0
var _pickup_timer: float = 0.0
var _bounce: float = 0.0


func _ready() -> void:
	_build_visuals()
	_bread_count = clampi(_get_initial_bread(), 0, get_capacity())
	_refresh_bread_visuals()
	update_zones()


func _exit_tree() -> void:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("unregister_zone"):
		loop_node.call("unregister_zone", "bakery")
		loop_node.call("unregister_zone", "bakery_side")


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
		loop_node.call("register_zone", "bakery", get_standing_spot(), pickup_radius)
		loop_node.call("register_zone", "bakery_side", global_position, side_pickup_radius)


func set_compact_stage1(compact: bool) -> void:
	if _oven_mesh != null:
		_oven_mesh.visible = not compact
	if _compact_stand_mesh != null:
		_compact_stand_mesh.visible = compact
	for i: int in range(_bread_meshes.size()):
		var loaf := _bread_meshes[i]
		var row := i / 6
		var col := i % 6
		if compact:
			# Piled flatbreads on the wooden bread counter in front of the bakery shop
			var lx := -0.55 + 0.22 * float(col)
			var lz := 0.05 if row == 0 else -0.17
			loaf.position = Vector3(lx, 0.63 + float(row) * 0.045, lz)
			loaf.scale = Vector3.ONE * 0.8
		else:
			var lx := 0.38
			var lz := 0.02 if col == 0 else 0.30
			loaf.position = Vector3(lx, 0.94 + float(row) * BREAD_LAYER_H, lz)
			loaf.scale = Vector3.ONE
	if _floor_ring != null:
		_floor_ring.scale = Vector3(0.48, 1.0, 0.48) if compact else Vector3.ONE


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "Visuals"
	add_child(_visual_root)

	_oven_mesh = MeshInstance3D.new()
	_oven_mesh.name = "BakeryOven"
	_oven_mesh.mesh = LoopMeshes.build_bakery_oven_mesh()
	_visual_root.add_child(_oven_mesh)

	_compact_stand_mesh = MeshInstance3D.new()
	_compact_stand_mesh.name = "CompactBreadStand"
	_compact_stand_mesh.mesh = _build_compact_bread_stand_mesh()
	_compact_stand_mesh.visible = false
	_visual_root.add_child(_compact_stand_mesh)

	# Pooled baladi bread loaves stacked on the right-front wooden rack
	var loaf_mesh := LoopMeshes.build_bread_mesh(0.75)
	for i in MAX_VISUAL_BREAD:
		var loaf := MeshInstance3D.new()
		loaf.name = "RackBread%d" % i
		loaf.mesh = loaf_mesh
		var col := i / 6
		var row := i % 6
		var lx := 0.38
		var lz := 0.02 if col == 0 else 0.30
		loaf.position = Vector3(lx, 0.94 + float(row) * BREAD_LAYER_H, lz)
		loaf.rotation.y = float(i) * 0.6
		loaf.visible = false
		_visual_root.add_child(loaf)
		_bread_meshes.append(loaf)

	# Reachable standing spot in front of the bakery (outside BakeryCollider)
	_standing_marker = Marker3D.new()
	_standing_marker.name = "StandingSpot"
	_standing_marker.position = standing_offset
	add_child(_standing_marker)

	_floor_ring = MeshInstance3D.new()
	_floor_ring.name = "FloorRing"
	_floor_ring.mesh = LoopMeshes.build_floor_ring_mesh(0.68, LoopMeshes.COL_BREAD, LoopMeshes.COL_CART_CREAM)
	_floor_ring.position = Vector3(standing_offset.x, -0.092, standing_offset.z)
	_floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor_ring)


func _build_compact_bread_stand_mesh() -> ArrayMesh:
	var st := LoopMeshes.begin_surface()
	# Stage 1 hara corner: wooden bread counter in front of the bakery shop doorway,
	# piled with baladi flatbreads (the pooled loaves) where the player picks up bread
	var walnut := Color("#5A3624")
	var wood := Color("#7A563A")
	# Counter base slab + side panels + front/back panels
	LoopMeshes.add_box(st, Vector3(1.70, 0.10, 0.62), walnut, Vector3(0.0, 0.05, 0.0))
	for lx: float in [-0.78, 0.78]:
		LoopMeshes.add_box(st, Vector3(0.12, 0.44, 0.56), walnut, Vector3(lx, 0.27, 0.0))
	LoopMeshes.add_box(st, Vector3(1.70, 0.40, 0.05), wood, Vector3(0.0, 0.27, 0.28))
	LoopMeshes.add_box(st, Vector3(1.70, 0.40, 0.05), wood, Vector3(0.0, 0.27, -0.28))
	# Thick countertop with a lighter worn top surface
	LoopMeshes.add_box(st, Vector3(1.82, 0.06, 0.72), walnut, Vector3(0.0, 0.55, 0.0))
	LoopMeshes.add_box(st, Vector3(1.74, 0.03, 0.64), Color("#8A6A48"), Vector3(0.0, 0.585, 0.0))
	return LoopMeshes.finish_surface(st, LoopMeshes.get_matte_material())


func _physics_process(delta: float) -> void:
	if _bounce > 0.0:
		_bounce = maxf(0.0, _bounce - delta * 6.0)
		var s := 1.0 + sin(_bounce * PI) * 0.05
		_visual_root.scale = Vector3(s, 2.0 - s, s)
	elif _visual_root.scale != Vector3.ONE:
		_visual_root.scale = Vector3.ONE

	# Automatic bread production up to capacity
	var cap: int = get_capacity()
	if _bread_count < cap:
		_bake_timer += delta
		var interval: float = get_bake_interval()
		if _bake_timer >= interval:
			_bake_timer -= interval
			_bread_count += 1
			_bounce = 0.7
			_refresh_bread_visuals()
	else:
		_bake_timer = 0.0

	var p := _get_player()
	if p == null or _bread_count <= 0:
		_pickup_timer = 0.0
		return

	if not _is_player_in_range(p):
		_pickup_timer = 0.0
		return

	_pickup_timer -= delta
	if _pickup_timer <= 0.0:
		_pickup_timer = _get_pickup_interval()
		_try_give_bread(p)


func _get_pickup_interval() -> float:
	var game := _get_game()
	if game != null:
		var tp: Variant = game.get("tool_power")
		if tp != null and float(tp) > 1.0:
			return maxf(0.05, pickup_interval / sqrt(float(tp)))
	return pickup_interval


func get_bread_count() -> int:
	return _bread_count


func has_bread() -> bool:
	return _bread_count > 0


func get_capacity() -> int:
	var game := _get_game()
	if game != null:
		var val: Variant = game.get("bakery_capacity")
		if val != null:
			return maxi(1, int(val))
	return 6


func boost_from_manager() -> bool:
	var cap: int = get_capacity()
	if _bread_count >= cap:
		return false
	_bread_count += 1
	_bounce = 0.85
	_refresh_bread_visuals()
	return true


func get_bake_interval() -> float:
	var game := _get_game()
	if game != null:
		var val: Variant = game.get("bakery_interval")
		if val != null:
			return maxf(0.2, float(val))
	return 2.2


func get_standing_spot() -> Vector3:
	if _standing_marker != null:
		return _standing_marker.global_position
	return global_position + standing_offset


func _get_initial_bread() -> int:
	var game := _get_game()
	if game != null:
		var val: Variant = game.get("bakery_initial_bread")
		if val != null:
			return int(val)
	return 1


func take_bread_for_helper(max_n: int) -> int:
	if _bread_count <= 0 or max_n <= 0:
		return 0
	var taken := mini(max_n, _bread_count)
	_bread_count -= taken
	_bounce = 0.7
	_refresh_bread_visuals()
	return taken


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


func _get_game() -> Node:
	if _game != null and is_instance_valid(_game):
		return _game
	_game = get_node_or_null("/root/Game")
	return _game


func _get_loop() -> Node:
	if _loop != null and is_instance_valid(_loop):
		return _loop
	var tree := get_tree()
	if tree != null:
		_loop = tree.get_first_node_in_group("loop")
	return _loop


func _try_give_bread(p: Node3D) -> void:
	if _bread_count <= 0:
		return
	if p.has_method("add_to_stack"):
		var added: int = int(p.call("add_to_stack", "bread", 1))
		if added > 0:
			_bread_count -= added
			_bounce = 1.0
			_refresh_bread_visuals()


func _refresh_bread_visuals() -> void:
	for i in _bread_meshes.size():
		_bread_meshes[i].visible = i < _bread_count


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
