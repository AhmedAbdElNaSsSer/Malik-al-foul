extends Node3D
## Bakery station (الفرن / مخبز العيش).
## Automatically produces baladi bread ("bread") at Game.bakery_interval up to Game.bakery_capacity.
## Player stands near the front standing spot to pick up bread onto their back stack.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

@export var pickup_radius: float = 1.40
@export var side_pickup_radius: float = 1.35
@export var pickup_interval: float = 0.14
@export var standing_offset: Vector3 = Vector3(0.05, -0.12, 1.65)

var _visual_root: Node3D
var _oven_mesh: MeshInstance3D
var _standing_marker: Marker3D
var _floor_ring: MeshInstance3D
var _bread_meshes: Array[MeshInstance3D] = []
var _loaf_mesh: ArrayMesh
var _compact := false
var _double_deck := false
var _table_width := 3.24
var _rack_capacity := 0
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


func set_compact_stage1(compact: bool, table_width := 3.24, double_deck := false) -> void:
	_compact = compact
	_double_deck = double_deck
	_table_width = table_width
	if _oven_mesh != null:
		_oven_mesh.visible = not compact
	_layout_rack(maxi(get_capacity(), _bread_count))
	if _floor_ring != null:
		_floor_ring.scale = Vector3(0.48, 1.0, 0.48) if compact else Vector3.ONE


func _layout_rack(capacity: int) -> void:
	# Keep every loaf in its own cell, including after capacity upgrades.
	_rack_capacity = capacity
	while _bread_meshes.size() < capacity:
		var loaf := MeshInstance3D.new()
		loaf.name = "RackBread%d" % _bread_meshes.size()
		loaf.mesh = _loaf_mesh
		loaf.visible = false
		_visual_root.add_child(loaf)
		_bread_meshes.append(loaf)
	if _double_deck:
		# Every third loaf goes on the front of the lower shelf. Both tiers
		# empty with the real stock, including a partial bakery boy pickup.
		var lower := (capacity + 1) / 3
		for i in capacity:
			var below := i % 3 == 1
			var cell := i / 3 if below else i - (i + 1) / 3
			var count := lower if below else capacity - lower
			var columns := ceili(sqrt(count * (4.0 if below else 2.0)))
			columns = mini(columns, count)
			var rows := ceili(float(count) / columns)
			var dx := (1.68 if below else _table_width) / columns
			var dz := (0.48 if below else 1.02) / rows
			var loaf := _bread_meshes[i]
			loaf.position = Vector3((cell % columns - (columns - 1) * 0.5) * dx, 0.33 if below else 1.03,
					(cell / columns - (rows - 1) * 0.5) * dz + (0.29 if below else 0.0))
			loaf.scale = Vector3.ONE * minf(dx, dz) / 0.45
			loaf.rotation.y = i * 0.6
		return
	var width := _table_width if _compact else 1.14
	var depth := 1.06 if _compact else 0.80
	var columns := maxi(6 if width >= 3.0 else 3, ceili(sqrt(capacity * width / depth)))
	var rows := ceili(float(capacity) / columns)
	var spacing := minf(width / columns, depth / rows)
	for i in capacity:
		var loaf := _bread_meshes[i]
		var x := (i % columns - (columns - 1) * 0.5) * width / columns
		var z := (i / columns - (rows - 1) * 0.5) * depth / rows
		loaf.position = Vector3(x, 1.03, z) if _compact else Vector3(0.75 + z, 0.94, 0.41 - x)
		loaf.scale = Vector3.ONE * (spacing / 0.45)
		loaf.rotation.y = float(i) * 0.6


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "Visuals"
	add_child(_visual_root)

	_oven_mesh = MeshInstance3D.new()
	_oven_mesh.name = "BakeryOven"
	_oven_mesh.mesh = LoopMeshes.build_bakery_oven_mesh()
	_visual_root.add_child(_oven_mesh)

	_loaf_mesh = LoopMeshes.build_baladi_loaf()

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


func _physics_process(delta: float) -> void:
	if _bounce > 0.0 and not _compact:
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


func return_bread(count: int) -> void:
	# Cancelling a trip on a branch visit must not discard freshly baked stock.
	_bread_count += count
	_refresh_bread_visuals()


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
	var capacity := maxi(get_capacity(), _bread_count)
	if capacity != _rack_capacity:
		_layout_rack(capacity)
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
