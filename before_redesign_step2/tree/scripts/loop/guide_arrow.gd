extends Node3D
## Floating bouncing guide arrow (single low-poly mesh, zero per-frame allocations).
## Points to the next logical step based on the player's carried items and world state:
## bakery bread / taameya fryer -> bread drop-off -> cart assembly -> sandwich output tray
## -> customer at counter -> cash on table -> affordable upgrade pad (or trash bin if over limit / stuck).

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

const TARGET_UPDATE_INTERVAL: float = 0.2

@export var bob_amplitude: float = 0.26
@export var bob_speed: float = 5.2
@export var spin_speed: float = 2.0

var _arrow_mesh: MeshInstance3D
var _phase: float = 0.0
var _target_accum: float = 0.0
var _target_eval_count: int = 0
var _current_step: String = ""
var _guiding_to_transform_pad: bool = false
var _target_pos: Vector3 = Vector3.ZERO
var _has_target: bool = false
var _initialized: bool = false

var _player: Node3D
var _loop: Node
var _bakery: Node
var _taameya: Node
var _cooking: Node
var _customers: Node
var _cash: Node
var _trash: Node
var _pads: Array[Node3D] = []


func _ready() -> void:
	_arrow_mesh = MeshInstance3D.new()
	_arrow_mesh.name = "ArrowMesh"
	_arrow_mesh.mesh = LoopMeshes.build_guide_arrow_mesh()
	_arrow_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_arrow_mesh)


func configure(bakery: Node, taameya: Node, cooking: Node, customers: Node, cash: Node, trash: Node) -> void:
	_bakery = bakery
	_taameya = taameya
	_cooking = cooking
	_customers = customers
	_cash = cash
	_trash = trash
	_update_target()
	if _has_target:
		global_position = _target_pos
		_initialized = true
		if _arrow_mesh != null:
			_arrow_mesh.visible = true
			_arrow_mesh.scale = Vector3(0.75, 0.75, 0.75) if _current_step == "upgrade_pad" else Vector3.ONE


func get_current_step() -> String:
	return _current_step


func is_guiding_to_transform_pad() -> bool:
	return _guiding_to_transform_pad


func get_target_eval_count() -> int:
	return _target_eval_count


func _process(delta: float) -> void:
	_phase += delta
	_target_accum += delta
	if _target_accum >= TARGET_UPDATE_INTERVAL:
		_target_accum -= TARGET_UPDATE_INTERVAL
		_update_target()

	if not _has_target:
		_arrow_mesh.visible = false
		return

	_arrow_mesh.visible = true
	var bob_y := sin(_phase * bob_speed) * bob_amplitude
	var desired := Vector3(_target_pos.x, _target_pos.y + bob_y, _target_pos.z)
	if not _initialized:
		global_position = desired
		_initialized = true
	else:
		var t := 1.0 - exp(-10.0 * delta)
		global_position = global_position.lerp(desired, t)
	_arrow_mesh.rotation.y += spin_speed * delta
	var target_scale := Vector3(0.75, 0.75, 0.75) if _current_step == "upgrade_pad" else Vector3.ONE
	_arrow_mesh.scale = _arrow_mesh.scale.lerp(target_scale, 1.0 - exp(-10.0 * delta))


func _update_target() -> void:
	_target_eval_count += 1
	var p := _get_player()
	if p == null or _bakery == null or _taameya == null or _cooking == null or _customers == null or _cash == null or _trash == null:
		_has_target = false
		_current_step = ""
		return

	var bread: int = int(p.call("get_stack_count", "bread"))
	var taameya: int = int(p.call("get_stack_count", "taameya"))
	var sandwiches: int = int(p.call("get_stack_count", "sandwich"))
	var platters: int = int(p.call("get_stack_count", "platter"))
	var total: int = int(p.call("get_stack_count", ""))
	var cap: int = int(p.call("get_carry_capacity"))

	var loop_node := _get_loop()
	var delivery_station: Node = null
	var delivery_active: bool = false
	if loop_node != null and loop_node.has_method("get_delivery_station"):
		delivery_station = loop_node.call("get_delivery_station")
		if delivery_station != null and delivery_station.has_method("is_active"):
			delivery_active = bool(delivery_station.call("is_active"))

	var bread_buf: int = int(_cooking.call("get_bread_buffer"))
	var taameya_buf: int = int(_cooking.call("get_taameya_buffer"))
	var output_count: int = int(_cooking.call("get_output_count"))
	var assembling: bool = bool(_cooking.call("is_assembling"))
	var bread_buf_full: bool = bool(_cooking.call("is_bread_buffer_full"))
	var taameya_buf_full: bool = bool(_cooking.call("is_taameya_buffer_full"))

	var front_customer: Node3D = _customers.call("get_front_customer")
	var wanted_item := "sandwich"
	if front_customer != null and front_customer.has_method("get_ordered_item"):
		wanted_item = str(front_customer.call("get_ordered_item"))
	var wanted_count: int = int(p.call("get_stack_count", wanted_item))

	# 1. Trash bin if over carry capacity or stuck full with unusable items
	var can_deliver := delivery_active and (platters > 0 or sandwiches > 0)
	var stuck_full := false
	if total > cap:
		stuck_full = true
	elif total >= cap and wanted_count == 0 and not can_deliver:
		var can_drop_bread := bread > 0 and not bread_buf_full
		var can_drop_taameya := taameya > 0 and not taameya_buf_full
		if not can_drop_bread and not can_drop_taameya:
			stuck_full = true
	if stuck_full:
		var tspot: Vector3 = _trash.call("get_standing_spot")
		_set_target("trash_bin", Vector3(tspot.x, 1.65, tspot.z))
		return

	# 2. Customer at counter if carrying what the front customer wants
	if front_customer != null and wanted_count > 0:
		var cpos := front_customer.global_position
		_set_target("customer", Vector3(cpos.x, 3.35, cpos.z + 0.30))
		return

	# 3. Cash on table ready to collect
	if bool(_cash.call("has_cash")):
		var cash_pos: Vector3 = _cash.call("get_nearest_cash_pos", p.global_position)
		_set_target("cash", Vector3(cash_pos.x, cash_pos.y + 1.25, cash_pos.z))
		return

	# 3b. When stage progress is 100% ready for next stage, guide directly to the transform pad
	if Game.has_method("is_stage_ready_for_transform") and bool(Game.call("is_stage_ready_for_transform")):
		var transform_pos := _find_transform_pad_pos()
		if transform_pos != Vector3.INF:
			_guiding_to_transform_pad = true
			_set_target("upgrade_pad", Vector3(transform_pos.x, 2.45, transform_pos.z))
			return

	# 4. Affordable upgrade / transformation pad
	var pad_pos := _find_affordable_pad_pos(p.global_position)
	if pad_pos != Vector3.INF:
		_set_target("upgrade_pad", Vector3(pad_pos.x, 2.45, pad_pos.z))
		return

	# 4b. Stage 6+ Delivery Point if active and carrying deliverable ("platter" or "sandwich")
	if delivery_active and (platters > 0 or sandwiches > 0):
		var del_spot: Vector3 = delivery_station.call("get_standing_spot")
		_set_target("delivery_point", Vector3(del_spot.x, 1.65, del_spot.z))
		return

	# 4c. If front customer wants an unlocked extra station item (potato, egg, pickles, platter)
	if front_customer != null and wanted_item != "sandwich" and wanted_count == 0 and total < cap:
		if loop_node != null and loop_node.has_method("get_extra_station"):
			var extra: Node3D = loop_node.call("get_extra_station", wanted_item)
			if extra != null and extra.visible:
				var espot: Vector3 = extra.call("get_standing_spot")
				_set_target("extra_" + wanted_item, Vector3(espot.x, 1.65, espot.z))
				return

	# 5. Sandwich output tray if finished sandwiches are ready
	if output_count > 0 and total < cap:
		var ospot: Vector3 = _cooking.call("get_output_tray_spot")
		_set_target("output_tray", Vector3(ospot.x, 1.65, ospot.z))
		return

	# 6. Bread drop-off spot at the cart
	if bread > 0 and not bread_buf_full and (taameya > 0 or taameya_buf > 0 or total >= cap):
		var dspot: Vector3 = _cooking.call("get_bread_dropoff_spot")
		_set_target("bread_dropoff", Vector3(dspot.x, 1.65, dspot.z))
		return

	# 7. Cart assembly spot (deposit taameya)
	if taameya > 0 and not taameya_buf_full and (bread_buf > 0 or total >= cap):
		var aspot: Vector3 = _cooking.call("get_assembly_spot")
		_set_target("cart_assembly", Vector3(aspot.x, 1.65, aspot.z))
		return

	# 7b. Behind-cart cook spot if ingredients are ready and no cook helper is present
	if output_count == 0 and _cooking.has_method("has_ingredients_to_cook") and bool(_cooking.call("has_ingredients_to_cook")):
		var cook_helper_present := _cooking.has_method("is_cook_helper_present") and bool(_cooking.call("is_cook_helper_present"))
		if not cook_helper_present:
			var cspot: Vector3 = _cooking.call("get_cook_spot")
			_set_target("cart_cook", cspot + Vector3(0.0, 1.65, 0.0))
			return

	# 8. If cart is currently assembling, guide to output tray
	if assembling and bread == 0 and taameya == 0:
		var ospot2: Vector3 = _cooking.call("get_output_tray_spot")
		_set_target("output_tray", Vector3(ospot2.x, 1.65, ospot2.z))
		return

	# 9. Gather ingredients: Bakery bread & Taameya fryer
	if bread == 0 and bread_buf == 0:
		var bspot: Vector3 = _bakery.call("get_standing_spot")
		_set_target("bakery", Vector3(bspot.x + 0.30, 1.40, bspot.z + 0.25))
		return

	if taameya == 0 and taameya_buf == 0:
		var fspot: Vector3 = _taameya.call("get_standing_spot")
		_set_target("taameya_fryer", Vector3(fspot.x, 1.70, fspot.z))
		return

	if bread > 0 and not bread_buf_full:
		var dspot2: Vector3 = _cooking.call("get_bread_dropoff_spot")
		_set_target("bread_dropoff", Vector3(dspot2.x, 1.65, dspot2.z))
		return

	if taameya > 0 and not taameya_buf_full:
		var aspot2: Vector3 = _cooking.call("get_assembly_spot")
		_set_target("cart_assembly", Vector3(aspot2.x, 1.65, aspot2.z))
		return

	var fallback: Vector3 = _bakery.call("get_standing_spot")
	_set_target("bakery", Vector3(fallback.x + 0.30, 1.40, fallback.z + 0.25))


func _set_target(step_name: String, pos: Vector3) -> void:
	if step_name != "upgrade_pad":
		_guiding_to_transform_pad = false
	_current_step = step_name
	_target_pos = pos
	_has_target = true


func _refresh_pads_cache() -> void:
	_pads.clear()
	var tree := get_tree()
	if tree == null:
		return
	var pad_nodes := tree.get_nodes_in_group("unlock_pad")
	for node in pad_nodes:
		if node is Node3D:
			_pads.append(node as Node3D)


func _find_transform_pad_pos() -> Vector3:
	var final_id: String = str(Game.call("get_stage_final_pad_id")) if Game.has_method("get_stage_final_pad_id") else ""
	if final_id.is_empty():
		return Vector3.INF
	if _pads.is_empty():
		_refresh_pads_cache()
	for pad in _pads:
		if not is_instance_valid(pad):
			_refresh_pads_cache()
			break
	for pad in _pads:
		if is_instance_valid(pad) and pad.visible and str(pad.get("pad_id")) == final_id:
			if pad.has_method("is_unlocked") and not bool(pad.call("is_unlocked")):
				return pad.global_position
	return Vector3.INF


func _find_affordable_pad_pos(from_pos: Vector3) -> Vector3:
	_guiding_to_transform_pad = false
	if _pads.is_empty():
		_refresh_pads_cache()
	if _pads.is_empty():
		return Vector3.INF

	var best_pos := Vector3.INF
	var best_sq := INF
	for pad in _pads:
		if not is_instance_valid(pad):
			_pads.clear()
			return Vector3.INF
		if pad.visible and pad.has_method("is_unlocked") and pad.has_method("is_affordable"):
			if pad.has_method("is_soft_gate_met") and not bool(pad.call("is_soft_gate_met")):
				continue
			if not bool(pad.call("is_unlocked")) and bool(pad.call("is_affordable")):
				var ppos := pad.global_position
				var dx := from_pos.x - ppos.x
				var dz := from_pos.z - ppos.z
				var dsq := dx * dx + dz * dz
				if dsq < best_sq:
					best_sq = dsq
					best_pos = ppos
	return best_pos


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
