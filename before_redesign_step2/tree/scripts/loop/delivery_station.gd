extends Node3D
## Stage 6+ Delivery Point (نقطة الدليفري).
## Visible and active when stage >= 6 and either "delivery_rider" helper or "delivery" station is unlocked.
## Accepts "platter" or "sandwich" from the player's back stack when "delivery_point" is the active zone,
## packs a delivery box, spawns cash at 1.35x item price, and records the completed delivery in Game.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

signal delivery_completed(item_kind: String, payout: Variant)

const ZONE_ID: String = "delivery_point"
const MAX_VISUAL_BOXES: int = 3
const BOX_LAYER_H: float = 0.23
const DELIVERY_PAYOUT_MULT: float = 1.35

@export var interact_radius: float = 1.35
@export var pack_interval: float = 0.22
@export var standing_offset: Vector3 = Vector3(-1.0, 0.0, 0.0)
@export var bay_offset: Vector3 = Vector3(0.0, 0.0, 1.25)

var _visual_root: Node3D
var _standing_marker: Marker3D
var _bay_marker: Marker3D
var _floor_ring: MeshInstance3D
var _box_meshes: Array[MeshInstance3D] = []

var _player: Node3D
var _loop: Node
var _game: Node

var _active: bool = false
var _pack_timer: float = 0.0
var _bounce: float = 0.0
var _packed_boxes: int = 0
var _box_clear_timer: float = 0.0


func _ready() -> void:
	_build_visuals()
	_connect_game_signals()
	refresh_unlock_state()


func _exit_tree() -> void:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("unregister_zone"):
		loop_node.call("unregister_zone", ZONE_ID)


func _connect_game_signals() -> void:
	var game := _get_game()
	if game == null:
		return
	if game.has_signal("pad_completed") and not game.is_connected("pad_completed", _on_pad_completed):
		game.connect("pad_completed", _on_pad_completed)
	if game.has_signal("helper_unlocked") and not game.is_connected("helper_unlocked", _on_helper_unlocked):
		game.connect("helper_unlocked", _on_helper_unlocked)
	if game.has_signal("stage_changed") and not game.is_connected("stage_changed", _on_stage_changed):
		game.connect("stage_changed", _on_stage_changed)


func _on_pad_completed(_id: String = "") -> void:
	refresh_unlock_state()


func _on_helper_unlocked(_helper_id: String = "", _level: int = 0) -> void:
	refresh_unlock_state()


func _on_stage_changed(_stage_num: int, _stage_name: String, _is_transform: bool) -> void:
	refresh_unlock_state()


func refresh_unlock_state() -> void:
	var active_now := _query_is_active()
	_active = active_now
	visible = _active
	if _active:
		_refresh_box_visuals()
		update_zones()
	else:
		_pack_timer = 0.0
		_packed_boxes = 0
		_box_clear_timer = 0.0
		_refresh_box_visuals()
		var loop_node := _get_loop()
		if loop_node != null and loop_node.has_method("unregister_zone"):
			loop_node.call("unregister_zone", ZONE_ID)


func set_standing_offset(offset: Vector3) -> void:
	standing_offset = offset
	if _standing_marker != null:
		_standing_marker.position = standing_offset
	if _floor_ring != null:
		var ring_y := (0.028 - global_position.y) if is_inside_tree() else 0.028
		_floor_ring.position = Vector3(standing_offset.x, ring_y, standing_offset.z)
	update_zones()


func set_standing_world_pos(world_pos: Vector3) -> void:
	set_standing_offset(world_pos - global_position)


func update_zones() -> void:
	if not is_inside_tree():
		return
	if _floor_ring != null:
		_floor_ring.position = Vector3(standing_offset.x, 0.028 - global_position.y, standing_offset.z)
	var loop_node := _get_loop()
	if loop_node == null:
		return
	if _active:
		if loop_node.has_method("register_zone"):
			loop_node.call("register_zone", ZONE_ID, get_standing_spot(), interact_radius)
	else:
		if loop_node.has_method("unregister_zone"):
			loop_node.call("unregister_zone", ZONE_ID)


func is_active() -> bool:
	return _active


func get_standing_spot() -> Vector3:
	if _standing_marker != null and is_inside_tree():
		return _standing_marker.global_position
	return global_position + standing_offset


func get_delivery_bay_pos() -> Vector3:
	if _bay_marker != null and is_inside_tree():
		return _bay_marker.global_position
	return global_position + bay_offset


func get_pack_interval() -> float:
	var spd_lvl := _get_station_level("speed")
	var tp := 1.0
	var game := _get_game()
	if game != null:
		var v: Variant = game.get("tool_power")
		if v != null:
			tp = maxf(1.0, float(v))
	return maxf(0.06, (pack_interval * pow(0.94, float(spd_lvl - 1))) / sqrt(tp))


func get_batch_capacity() -> int:
	return maxi(1, _get_station_level("capacity"))


func get_payout_multiplier() -> float:
	var qual_lvl := _get_station_level("quality")
	return DELIVERY_PAYOUT_MULT * (1.0 + 0.08 * float(qual_lvl - 1))


func _get_station_level(axis: String) -> int:
	var game := _get_game()
	if game != null and game.has_method("station_level"):
		return maxi(1, int(game.call("station_level", "delivery", axis)))
	return 1


func clear_all_food() -> void:
	_packed_boxes = 0
	_pack_timer = 0.0
	_box_clear_timer = 0.0
	_bounce = 0.0
	_refresh_box_visuals()


func accept_delivery_item(item_kind: String, count: int = 1) -> bool:
	if not _active:
		return false
	if item_kind != "platter" and item_kind != "sandwich":
		return false

	var qty := maxi(1, count)
	var payout: Variant = _compute_delivery_payout(item_kind, qty)

	_packed_boxes = (_packed_boxes % MAX_VISUAL_BOXES) + 1
	_box_clear_timer = 2.6
	_bounce = 1.0
	_refresh_box_visuals()

	var paid_via_cash_mgr := false
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("get_cash_manager"):
		var cash_mgr: Node = loop_node.call("get_cash_manager")
		if cash_mgr != null and cash_mgr.has_method("spawn_cash"):
			cash_mgr.call("spawn_cash", payout, global_position + Vector3(0.0, 0.92, 0.0))
			paid_via_cash_mgr = true

	var game := _get_game()
	if not paid_via_cash_mgr and game != null and game.has_method("add_cash"):
		game.call("add_cash", payout)

	if game != null and game.has_method("record_delivery_completed"):
		game.call("record_delivery_completed")

	delivery_completed.emit(item_kind, payout)
	return true


func _compute_delivery_payout(item_kind: String, qty: int) -> Variant:
	var mult: float = float(qty) * get_payout_multiplier()
	var game := _get_game()
	if game != null and game.has_method("get_item_price_bn"):
		var bn: Variant = game.call("get_item_price_bn", item_kind)
		if bn is Object:
			if bn.has_method("mul_float"):
				var r: Variant = bn.call("mul_float", mult)
				if r != null:
					return r
			elif bn.has_method("multiply_float"):
				var r: Variant = bn.call("multiply_float", mult)
				if r != null:
					return r
			elif bn.has_method("scaled"):
				var r: Variant = bn.call("scaled", mult)
				if r != null:
					return r
			if bn.has_method("to_float"):
				var f: float = float(bn.call("to_float")) * mult
				if f <= 9.0e18:
					return maxi(1, int(round(f)))
			if bn.has_method("clone") and bn.has_method("normalize") and bn.get("mantissa") != null:
				var c: Object = bn.call("clone")
				c.set("mantissa", float(c.get("mantissa")) * mult)
				c.call("normalize")
				return c
	var unit_price := _get_item_price(item_kind)
	return maxi(1, int(round(float(unit_price) * mult)))


func _query_is_active() -> bool:
	var game := _get_game()
	if game == null:
		return false
	var stage_num := 1
	if game.has_method("get_stage_number"):
		stage_num = int(game.call("get_stage_number"))
	if stage_num < 6:
		return false
	var rider_ok := game.has_method("is_helper_unlocked") and bool(game.call("is_helper_unlocked", "delivery_rider"))
	var station_ok := game.has_method("is_station_unlocked") and bool(game.call("is_station_unlocked", "delivery"))
	return rider_ok or station_ok


func _build_visuals() -> void:
	_visual_root = Node3D.new()
	_visual_root.name = "Visuals"
	add_child(_visual_root)

	var counter := MeshInstance3D.new()
	counter.name = "DeliveryCounter"
	counter.mesh = LoopMeshes.build_delivery_station_mesh()
	_visual_root.add_child(counter)

	var box_mesh := LoopMeshes.build_delivery_box_mesh(0.85)
	for i in MAX_VISUAL_BOXES:
		var box := MeshInstance3D.new()
		box.name = "PackedBox_%d" % i
		box.mesh = box_mesh
		box.position = Vector3(0.22, 0.91 + float(i) * BOX_LAYER_H, 0.08)
		box.rotation.y = float(i) * 0.14 - 0.08
		box.visible = false
		_visual_root.add_child(box)
		_box_meshes.append(box)

	_standing_marker = Marker3D.new()
	_standing_marker.name = "StandingSpot"
	_standing_marker.position = standing_offset
	add_child(_standing_marker)

	_bay_marker = Marker3D.new()
	_bay_marker.name = "DeliveryBaySpot"
	_bay_marker.position = bay_offset
	add_child(_bay_marker)

	_floor_ring = MeshInstance3D.new()
	_floor_ring.name = "FloorRing"
	_floor_ring.mesh = LoopMeshes.build_floor_ring_mesh(0.68, LoopMeshes.COL_CART_TEAL, LoopMeshes.COL_CART_CREAM)
	_floor_ring.position = Vector3(standing_offset.x, 0.028, standing_offset.z)
	_floor_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_floor_ring)


func _physics_process(delta: float) -> void:
	if not _active:
		return

	if _bounce > 0.0:
		_bounce = maxf(0.0, _bounce - delta * 6.5)
		var s := 1.0 + sin(_bounce * PI) * 0.06
		_visual_root.scale = Vector3(s, 2.0 - s, s)
	elif _visual_root.scale != Vector3.ONE:
		_visual_root.scale = Vector3.ONE

	if _packed_boxes > 0:
		_box_clear_timer -= delta
		if _box_clear_timer <= 0.0:
			_packed_boxes = 0
			_refresh_box_visuals()

	var p := _get_player()
	if p == null or not _is_player_active(p):
		_pack_timer = 0.0
		return

	var carry_item := _pick_deliverable_from_player(p)
	if carry_item.is_empty():
		_pack_timer = 0.0
		return

	_pack_timer -= delta
	if _pack_timer <= 0.0:
		_pack_timer = get_pack_interval()
		_try_pack_from_player(p, carry_item)


func _pick_deliverable_from_player(p: Node3D) -> String:
	if not p.has_method("get_stack_count"):
		return ""
	if int(p.call("get_stack_count", "platter")) > 0:
		return "platter"
	if int(p.call("get_stack_count", "sandwich")) > 0:
		return "sandwich"
	return ""


func _try_pack_from_player(p: Node3D, item_kind: String) -> void:
	if not p.has_method("remove_from_stack"):
		return
	var removed := int(p.call("remove_from_stack", item_kind, get_batch_capacity()))
	if removed <= 0:
		return
	accept_delivery_item(item_kind, removed)


func _is_player_active(p: Node3D) -> bool:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("is_zone_active"):
		return bool(loop_node.call("is_zone_active", ZONE_ID))
	var spot := get_standing_spot()
	var dx := p.global_position.x - spot.x
	var dz := p.global_position.z - spot.z
	return dx * dx + dz * dz <= interact_radius * interact_radius


func _get_item_price(item_kind: String) -> int:
	var game := _get_game()
	if game != null and game.has_method("get_item_price"):
		return maxi(1, int(game.call("get_item_price", item_kind)))
	return 110 if item_kind == "platter" else 15


func _refresh_box_visuals() -> void:
	for i in _box_meshes.size():
		_box_meshes[i].visible = i < _packed_boxes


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
