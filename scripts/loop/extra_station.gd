extends Node3D
## Unlockable Stage 4+ extra production stations:
## "potato" (قلاية بطاطس), "egg" (محطة بيض), "pickles" (ركن المخلل), "platter" (أطباق عائلية).
## Visible & active only when Game.is_station_unlocked(station_kind) is true.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

const MAX_VISUAL_ITEMS: int = 12
const ITEM_LAYER_H: float = 0.095

@export var station_kind: String = "potato"
@export var pickup_radius: float = 1.30
@export var pickup_interval: float = 0.14
@export var standing_offset: Vector3 = Vector3(0.0, -0.12, 1.40)

var _visual_root: Node3D
var _standing_marker: Marker3D
var _floor_ring: MeshInstance3D
var _item_meshes: Array[MeshInstance3D] = []
var _player: Node3D
var _loop: Node
var _game: Node

var _zone_id: String = ""
var _unlocked: bool = false
var _item_count: int = 0
var _prod_timer: float = 0.0
var _pickup_timer: float = 0.0
var _bounce: float = 0.0


func _ready() -> void:
	_zone_id = "station_" + station_kind
	_build_visuals()
	_connect_game_signals()
	refresh_unlock_state()


func _exit_tree() -> void:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("unregister_zone") and not _zone_id.is_empty():
		loop_node.call("unregister_zone", _zone_id)


func _connect_game_signals() -> void:
	var game := get_node_or_null("/root/Game")
	if game == null:
		return
	if game.has_signal("pad_completed") and not game.is_connected("pad_completed", _on_game_state_changed):
		game.connect("pad_completed", _on_game_state_changed)
	if game.has_signal("stage_changed") and not game.is_connected("stage_changed", _on_stage_changed):
		game.connect("stage_changed", _on_stage_changed)
	if game.has_signal("station_upgraded") and not game.is_connected("station_upgraded", _on_station_upgraded):
		game.connect("station_upgraded", _on_station_upgraded)


func _on_game_state_changed(_id: String = "") -> void:
	refresh_unlock_state()


func _on_stage_changed(_stage_num: int, _stage_name: String, _is_transform: bool) -> void:
	refresh_unlock_state()


func _on_station_upgraded(st_id: String, _axis: String, _lvl: int) -> void:
	if st_id == station_kind:
		_item_count = mini(_item_count, get_capacity())
		_refresh_item_visuals()


func refresh_unlock_state() -> void:
	var unlocked_now := _query_is_unlocked()
	var changed := unlocked_now != _unlocked
	_unlocked = unlocked_now
	visible = _unlocked
	# The neighborhood shops batch their cookware and food. Restore the
	# freestanding models when leaving, even if ownership hasn't changed.
	var game := _get_game()
	_visual_root.visible = game == null or game.get_stage_number() not in [4, 5]
	if _unlocked:
		if changed and _item_count == 0:
			_item_count = mini(2, get_capacity())
		_refresh_item_visuals()
		update_zones()
	else:
		_prod_timer = 0.0
		_pickup_timer = 0.0
		var loop_node := _get_loop()
		if loop_node != null and loop_node.has_method("unregister_zone") and not _zone_id.is_empty():
			loop_node.call("unregister_zone", _zone_id)


func set_standing_offset(offset: Vector3) -> void:
	standing_offset = offset
	if _standing_marker != null:
		_standing_marker.position = standing_offset
	if _floor_ring != null:
		var ring_y := (0.028 - global_position.y) if is_inside_tree() else -0.092
		_floor_ring.position = Vector3(standing_offset.x, ring_y, standing_offset.z)
	update_zones()


func update_zones() -> void:
	if not is_inside_tree():
		return
	if _floor_ring != null:
		_floor_ring.position = Vector3(standing_offset.x, 0.028 - global_position.y, standing_offset.z)
	var loop_node := _get_loop()
	if loop_node == null:
		return
	if _unlocked:
		if loop_node.has_method("register_zone"):
			var radius := pickup_radius
			if _get_game().get_stage_number() == 5:
				# Leave the through aisle between the two counter ends neutral.
				if station_kind == "pickles":
					radius = 0.45
				elif station_kind == "egg":
					radius = 0.36
			loop_node.call("register_zone", _zone_id, get_standing_spot(), radius)
	else:
		if loop_node.has_method("unregister_zone"):
			loop_node.call("unregister_zone", _zone_id)


func _query_is_unlocked() -> bool:
	var game := _get_game()
	if game == null:
		return false
	if game.has_method("get_stage_number"):
		var stage := int(game.call("get_stage_number"))
		if stage < 4 or (stage == 4 and station_kind not in ["potato", "egg"]):
			return false
		if stage == 5 and station_kind == "platter":
			return false
	if game.has_method("is_station_unlocked"):
		return bool(game.call("is_station_unlocked", station_kind))
	return false


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "Visuals"
	add_child(_visual_root)

	var body := MeshInstance3D.new()
	body.name = "StationProp"
	body.mesh = LoopMeshes.build_extra_station_mesh(station_kind)
	_visual_root.add_child(body)

	var item_mesh := LoopMeshes.get_item_mesh(station_kind, 0.68)
	var tray_x := 0.34 if station_kind != "platter" else 0.22
	for i in MAX_VISUAL_ITEMS:
		var item := MeshInstance3D.new()
		item.name = "Item_%d" % i
		item.mesh = item_mesh
		var col := i / 6
		var row := i % 6
		var lx := tray_x + (-0.08 if col == 0 else 0.10)
		var lz := -0.06 if col == 0 else 0.22
		item.position = Vector3(lx, 0.92 + float(row) * ITEM_LAYER_H, lz)
		item.rotation.y = float(i) * 0.55
		item.visible = false
		_visual_root.add_child(item)
		_item_meshes.append(item)

	_standing_marker = Marker3D.new()
	_standing_marker.name = "StandingSpot"
	_standing_marker.position = standing_offset
	add_child(_standing_marker)

	var ring_col := LoopMeshes.COL_POTATO
	match station_kind:
		"egg":
			ring_col = LoopMeshes.COL_EGG_YOLK
		"pickles":
			ring_col = LoopMeshes.COL_PICKLE_TURNIP
		"platter":
			ring_col = LoopMeshes.COL_COPPER_LIGHT

	_floor_ring = MeshInstance3D.new()
	_floor_ring.name = "FloorRing"
	_floor_ring.mesh = LoopMeshes.build_floor_ring_mesh(0.64, ring_col, LoopMeshes.COL_CART_CREAM)
	_floor_ring.position = Vector3(standing_offset.x, -0.092, standing_offset.z)
	_floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor_ring)


func _physics_process(delta: float) -> void:
	if not _unlocked:
		return

	if _bounce > 0.0:
		_bounce = maxf(0.0, _bounce - delta * 6.0)
		var s := 1.0 + sin(_bounce * PI) * 0.05
		_visual_root.scale = Vector3(s, 2.0 - s, s)
	elif _visual_root.scale != Vector3.ONE:
		_visual_root.scale = Vector3.ONE

	var cap := get_capacity()
	if _item_count < cap:
		_prod_timer += delta
		var interval := get_production_interval()
		if _prod_timer >= interval:
			_prod_timer -= interval
			_item_count += 1
			_bounce = 0.65
			_refresh_item_visuals()
	else:
		_prod_timer = 0.0

	var p := _get_player()
	if p == null or _item_count <= 0:
		_pickup_timer = 0.0
		return

	if not _is_player_active(p):
		_pickup_timer = 0.0
		return

	_pickup_timer -= delta
	if _pickup_timer <= 0.0:
		_pickup_timer = _get_pickup_interval()
		_try_give_item(p)


func _get_pickup_interval() -> float:
	var game := _get_game()
	if game != null:
		var tp: Variant = game.get("tool_power")
		if tp != null and float(tp) > 1.0:
			return maxf(0.05, pickup_interval / sqrt(float(tp)))
	return pickup_interval


func get_item_count() -> int:
	return _item_count


func get_standing_spot() -> Vector3:
	if _standing_marker != null:
		return _standing_marker.global_position
	return global_position + standing_offset


func take_item_for_helper(max_n: int) -> int:
	if not _unlocked or _item_count <= 0 or max_n <= 0:
		return 0
	var taken := mini(max_n, _item_count)
	_item_count -= taken
	_bounce = 0.6
	_refresh_item_visuals()
	return taken


func boost_from_manager() -> bool:
	if not _unlocked:
		return false
	if _item_count >= get_capacity():
		return false
	_item_count += 1
	_bounce = 0.75
	_refresh_item_visuals()
	return true


func get_capacity() -> int:
	var base_cap := 6
	var step := 1
	match station_kind:
		"pickles":
			base_cap = 8
			step = 2
		"platter":
			base_cap = 4
			step = 1
	var cap_lvl := _get_station_level("capacity")
	return maxi(1, base_cap + (cap_lvl - 1) * step)


func get_production_interval() -> float:
	var base_int := 2.4
	match station_kind:
		"egg":
			base_int = 2.6
		"pickles":
			base_int = 2.2
		"platter":
			base_int = 3.2
	var speed_lvl := _get_station_level("speed")
	var mgr_lvl := 0
	var game := _get_game()
	if game != null and game.has_method("helper_level"):
		mgr_lvl = int(game.call("helper_level", "manager_kitchen"))
	return maxf(0.25, base_int * pow(0.94, float(speed_lvl - 1)) * pow(0.92, float(mgr_lvl)))


func _get_station_level(axis: String) -> int:
	var game := _get_game()
	if game != null and game.has_method("station_level"):
		return maxi(1, int(game.call("station_level", station_kind, axis)))
	return 1


func _is_player_active(p: Node3D) -> bool:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("is_zone_active"):
		return bool(loop_node.call("is_zone_active", _zone_id))
	var spot := get_standing_spot()
	var dx := p.global_position.x - spot.x
	var dz := p.global_position.z - spot.z
	return dx * dx + dz * dz <= pickup_radius * pickup_radius


func _try_give_item(p: Node3D) -> void:
	if _item_count <= 0 or not p.has_method("add_to_stack"):
		return
	var added: int = int(p.call("add_to_stack", station_kind, 1))
	if added > 0:
		_item_count -= added
		_bounce = 1.0
		_refresh_item_visuals()


func _refresh_item_visuals() -> void:
	for i in _item_meshes.size():
		_item_meshes[i].visible = i < _item_count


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
