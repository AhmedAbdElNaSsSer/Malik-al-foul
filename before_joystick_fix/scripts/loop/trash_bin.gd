extends Node3D
## Visible trash bin. When the player walks onto it, overflow items or unneeded/unwanted
## carried items are discarded from the player's back stack.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

signal items_discarded(count: int)

@export var discard_radius: float = 1.30
@export var discard_interval: float = 0.08

var total_discarded: int = 0

var _bin_root: Node3D
var _lid: MeshInstance3D
var _floor_ring: MeshInstance3D
var _player: Node3D
var _loop: Node
var _timer: float = 0.0
var _wobble: float = 0.0


func _ready() -> void:
	_build_visuals()
	update_zones()


func _exit_tree() -> void:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("unregister_zone"):
		loop_node.call("unregister_zone", "trash_bin")


func update_zones() -> void:
	if not is_inside_tree():
		return
	if _floor_ring != null:
		_floor_ring.position = Vector3(0.0, 0.028 - global_position.y, 0.0)
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("register_zone"):
		loop_node.call("register_zone", "trash_bin", global_position, discard_radius)


func _build_visuals() -> void:
	_bin_root = Node3D.new()
	_bin_root.name = "BinVisual"
	add_child(_bin_root)

	var body := MeshInstance3D.new()
	body.name = "BinBody"
	body.mesh = LoopMeshes.build_trash_bin_mesh()
	_bin_root.add_child(body)

	_lid = MeshInstance3D.new()
	_lid.name = "BinLid"
	_lid.mesh = LoopMeshes.build_trash_lid_mesh()
	_lid.position = Vector3(0.0, 0.78, 0.0)
	_bin_root.add_child(_lid)

	_floor_ring = MeshInstance3D.new()
	_floor_ring.name = "FloorRing"
	_floor_ring.mesh = LoopMeshes.build_floor_ring_mesh(0.74, LoopMeshes.COL_CART_RED, LoopMeshes.COL_TRASH_DARK)
	_floor_ring.position = Vector3(0.0, 0.028, 0.0)
	_floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor_ring)


func _physics_process(delta: float) -> void:
	if _wobble > 0.0:
		_wobble = maxf(0.0, _wobble - delta * 6.5)
		var s := 1.0 + sin(_wobble * PI) * 0.10
		_bin_root.scale = Vector3(s, 2.0 - s, s)
		_lid.rotation.z = sin(_wobble * PI * 2.0) * 0.45
		_lid.position.y = 0.78 + sin(_wobble * PI) * 0.14
	elif _lid.rotation.z != 0.0 or _bin_root.scale != Vector3.ONE:
		_bin_root.scale = Vector3.ONE
		_lid.rotation.z = 0.0
		_lid.position.y = 0.78

	var p := _get_player()
	if p == null:
		_timer = 0.0
		return

	if not _is_player_active(p):
		_timer = 0.0
		return

	if not p.has_method("get_stack_count") or int(p.call("get_stack_count", "")) <= 0:
		_timer = 0.0
		return

	_timer -= delta
	if _timer <= 0.0:
		_timer = discard_interval
		_discard_one(p)


func get_standing_spot() -> Vector3:
	return Vector3(global_position.x, 0.0, global_position.z)


func _discard_one(p: Node3D) -> void:
	if not p.has_method("remove_from_stack"):
		return
	var removed: int = int(p.call("remove_from_stack", "", 1))
	if removed > 0:
		total_discarded += removed
		_wobble = 1.0
		items_discarded.emit(removed)


func _is_player_active(p: Node3D) -> bool:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("is_zone_active"):
		return bool(loop_node.call("is_zone_active", "trash_bin"))
	var dx := p.global_position.x - global_position.x
	var dz := p.global_position.z - global_position.z
	return dx * dx + dz * dz <= discard_radius * discard_radius


func _get_loop() -> Node:
	if _loop != null and is_instance_valid(_loop):
		return _loop
	var tree := get_tree()
	if tree != null:
		_loop = tree.get_first_node_in_group("loop")
	return _loop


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
