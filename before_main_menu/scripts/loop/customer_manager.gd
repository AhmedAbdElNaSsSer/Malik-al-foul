extends Node3D
## Manages pooled customers across stages 1..10:
## - Always registers "counter_serve" zone with Loop (Task 0 Radius Fix)
## - Supports 7 Egyptian character variants & multi-item orders (Stage 4+ unlocked stations)
## - Supports 1 table (3 stools) in stages 1-3, 2 tables (6 stools) in 4-5, 3 tables (9 stools) in 6-10.

const CustomerScene := preload("res://scenes/loop/customer.tscn")
const CustomerScript := preload("res://scripts/loop/customer.gd")

signal payment_dropped(amount: Variant, drop_pos: Vector3)
signal customer_left_angry(customer: Node3D, comment: String)

const MAX_CUSTOMER_POOL: int = 14
const MAX_VISIBLE_DESKTOP: int = 10
const MAX_VISIBLE_WEAK: int = 8
const BASE_SPAWN_INTERVAL: float = 2.2
const COUNTER_SERVE_RADIUS: float = 1.35

const DEFAULT_COUNTER_SLOTS: Array[Vector3] = [
	Vector3(0.35, 0.0, -4.25),
	Vector3(0.55, 0.0, -2.95),
	Vector3(0.75, 0.0, -1.75),
]
const DEFAULT_COUNTER_SERVE_SPOT: Vector3 = Vector3(0.45, 0.0, -3.55)
const DEFAULT_COUNTER_YAW: float = -2.35

const DEFAULT_STREET_ENTRY: Vector3 = Vector3(5.8, 0.0, 2.2)
const DEFAULT_STREET_EXIT: Vector3 = Vector3(6.2, 0.0, 2.8)
const DEFAULT_TABLE_APPROACH: Vector3 = Vector3(2.55, 0.0, -3.05)
const DEFAULT_TABLE_WAIT_SPOT: Vector3 = Vector3(2.95, 0.0, -2.55)

var _pool: Array[CustomerScript] = []
var _active_customers: Array[CustomerScript] = []
var _counter_queue: Array[CustomerScript] = []
var _waiting_for_stool: Array[CustomerScript] = []

var _stool_positions: Array[Vector3] = []
var _stool_cash_positions: Array[Vector3] = []
var _stool_table_centers: Array[Vector3] = []
var _stool_table_indices: Array[int] = []
var _stool_occupants: Array[CustomerScript] = []

var _counter_slots: Array[Vector3] = DEFAULT_COUNTER_SLOTS.duplicate()
var _counter_serve_spot: Vector3 = DEFAULT_COUNTER_SERVE_SPOT
var _counter_yaw: float = DEFAULT_COUNTER_YAW
var _street_entry: Vector3 = DEFAULT_STREET_ENTRY
var _street_exit: Vector3 = DEFAULT_STREET_EXIT
var _table_wait_spot: Vector3 = DEFAULT_TABLE_WAIT_SPOT
var _table_approach: Vector3 = DEFAULT_TABLE_APPROACH

var _stage_num: int = 1
var _active_pool_count: int = 3
var _spawn_timer: float = 0.0
var _total_spawned_count: int = 0
var weak_device_mode: bool = false
var _loop: Node
var _game: Node
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	weak_device_mode = (OS.get_processor_count() <= 4) or (OS.get_name() == "Android" and OS.get_processor_count() <= 6)
	for i in MAX_CUSTOMER_POOL:
		var c := CustomerScene.instantiate() as CustomerScript
		c.name = "Customer_%d" % i
		c.visible = false
		c.set_physics_process(false)
		add_child(c)
		c.order_served.connect(_on_customer_order_served)
		c.payment_dropped.connect(_on_customer_payment_dropped)
		c.stool_freed.connect(_on_customer_stool_freed)
		c.exited_street.connect(_on_customer_exited_street)
		c.left_angry.connect(_on_customer_left_angry)
		_pool.append(c)

	var game := _get_game()
	if game != null:
		if game.has_signal("station_upgraded") and not game.is_connected("station_upgraded", _on_station_upgraded):
			game.connect("station_upgraded", _on_station_upgraded)
		if game.has_signal("upgrade_changed") and not game.is_connected("upgrade_changed", _on_upgrade_changed):
			game.connect("upgrade_changed", _on_upgrade_changed)

	configure_for_stage(1, {})


func _physics_process(delta: float) -> void:
	_active_pool_count = _compute_target_pool_count()
	if _active_customers.size() >= _active_pool_count:
		_spawn_timer = 0.0
		return
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = get_spawn_interval()
		_spawn_one_from_pool()


func _on_station_upgraded(station_id: String, axis: String, _level: int) -> void:
	if station_id == "counter" and axis == "capacity":
		_sync_active_pool_count()


func _on_upgrade_changed(id: String, _level: int) -> void:
	if id == "more_customers":
		_sync_active_pool_count()


func set_weak_device_mode(enabled: bool) -> void:
	weak_device_mode = enabled
	_sync_active_pool_count()


func get_visible_customer_cap() -> int:
	return MAX_VISIBLE_WEAK if weak_device_mode else MAX_VISIBLE_DESKTOP


func get_max_customer_capacity() -> int:
	var seats: int = maxi(1, _stool_positions.size())
	var counter_bonus := 0
	var game := _get_game()
	if game != null and game.has_method("station_level"):
		counter_bonus = maxi(0, int(game.call("station_level", "counter", "capacity")) - 1)
	var queue_cap: int = _counter_slots.size() + counter_bonus
	return mini(mini(MAX_CUSTOMER_POOL, get_visible_customer_cap()), seats + queue_cap)


func get_spawn_interval() -> float:
	var mc_lvl := 1
	var rush := false
	var game := _get_game()
	if game != null:
		if game.has_method("upgrade_level"):
			mc_lvl = maxi(1, int(game.call("upgrade_level", "more_customers")))
		if game.has_method("is_rush_hour_active"):
			rush = bool(game.call("is_rush_hour_active"))
	var interval := maxf(0.32, BASE_SPAWN_INTERVAL * pow(0.76, float(mc_lvl - 1)))
	return interval * (0.75 if rush else 1.0)


func get_spawn_rate() -> float:
	return 1.0 / maxf(0.1, get_spawn_interval())


func get_max_concurrent_customers() -> int:
	return _compute_target_pool_count()


func get_active_customer_count() -> int:
	return _active_customers.size()


func get_total_spawned_count() -> int:
	return _total_spawned_count


func _compute_target_pool_count() -> int:
	var base_cnt := 3
	if _stage_num >= 6:
		base_cnt = 6
	elif _stage_num >= 4:
		base_cnt = 5
	elif _stage_num >= 2:
		base_cnt = 4
	var counter_bonus := 0
	var mc_bonus := 0
	var game := _get_game()
	if game != null:
		if game.has_method("station_level"):
			counter_bonus = maxi(0, int(game.call("station_level", "counter", "capacity")) - 1)
		if game.has_method("upgrade_level"):
			mc_bonus = maxi(0, int(game.call("upgrade_level", "more_customers")) - 1)
	return clampi(base_cnt + counter_bonus + mc_bonus, 1, mini(get_max_customer_capacity(), get_visible_customer_cap()))


func _sync_active_pool_count() -> void:
	_active_pool_count = _compute_target_pool_count()
	if _active_customers.size() < _active_pool_count:
		_spawn_timer = minf(_spawn_timer, get_spawn_interval() * 0.25)


func _spawn_one_from_pool() -> void:
	if _active_customers.size() >= _active_pool_count:
		return
	for c in _pool:
		if not _active_customers.has(c):
			c.visible = true
			c.set_physics_process(true)
			_active_customers.append(c)
			var offset := Vector3(_rng.randf_range(-0.4, 0.4), 0.0, _rng.randf_range(-0.3, 0.3))
			_enqueue_customer(c, false, _street_entry + offset, false)
			return


func get_effective_queue_capacity() -> int:
	return _compute_target_pool_count()


func get_max_order_qty() -> int:
	var game := _get_game()
	var cap_lvl := 1
	if game != null and game.has_method("station_level"):
		cap_lvl = maxi(1, int(game.call("station_level", "tables", "capacity")))
	return mini(4, 3 + int((cap_lvl - 1) / 2))


func _exit_tree() -> void:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("unregister_zone"):
		loop_node.call("unregister_zone", "counter_serve")


func update_zones() -> void:
	if not is_inside_tree():
		return
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("register_zone"):
		loop_node.call("register_zone", "counter_serve", _counter_serve_spot, COUNTER_SERVE_RADIUS)


func configure_for_stage(stage_num: int, layout: Dictionary = {}) -> void:
	_stage_num = maxi(1, stage_num)

	# Counter spots
	if layout.has("counter_slots") and layout["counter_slots"] is Array and not (layout["counter_slots"] as Array).is_empty():
		_counter_slots.clear()
		for pt in (layout["counter_slots"] as Array):
			if pt is Vector3:
				_counter_slots.append(pt)
		if _counter_slots.is_empty():
			_counter_slots = DEFAULT_COUNTER_SLOTS.duplicate()
	else:
		var base_serve: Vector3 = layout.get("counter_serve_pos", DEFAULT_COUNTER_SERVE_SPOT)
		var dx: float = base_serve.x - DEFAULT_COUNTER_SERVE_SPOT.x
		var dz: float = base_serve.z - DEFAULT_COUNTER_SERVE_SPOT.z
		_counter_slots = [
			DEFAULT_COUNTER_SLOTS[0] + Vector3(dx, 0.0, dz),
			DEFAULT_COUNTER_SLOTS[1] + Vector3(dx, 0.0, dz),
			DEFAULT_COUNTER_SLOTS[2] + Vector3(dx, 0.0, dz),
		]

	_counter_serve_spot = layout.get("counter_serve_spot", layout.get("counter_serve_pos", DEFAULT_COUNTER_SERVE_SPOT))
	_counter_yaw = float(layout.get("counter_yaw", DEFAULT_COUNTER_YAW))
	_street_entry = layout.get("street_entry", DEFAULT_STREET_ENTRY)
	_street_exit = layout.get("street_exit", DEFAULT_STREET_EXIT)
	_table_approach = layout.get("table_approach", DEFAULT_TABLE_APPROACH)
	_table_wait_spot = layout.get("table_wait_spot", DEFAULT_TABLE_WAIT_SPOT)

	# Tables & stools
	_rebuild_tables(layout)

	# Pool count scales cleanly with stage + counter:capacity
	_active_pool_count = _compute_target_pool_count()

	update_zones()
	_reset_active_customers()


func _rebuild_tables(layout: Dictionary) -> void:
	_stool_positions.clear()
	_stool_cash_positions.clear()
	_stool_table_centers.clear()
	_stool_table_indices.clear()
	_stool_occupants.clear()

	var tables_data: Array = []
	if layout.has("tables") and layout["tables"] is Array and not (layout["tables"] as Array).is_empty():
		tables_data = layout["tables"]
	else:
		var table_count: int = int(layout.get("table_count", 1 if _stage_num <= 3 else (2 if _stage_num <= 5 else 3)))
		tables_data = _default_tables_for_count(table_count)

	for t_idx in tables_data.size():
		var td: Variant = tables_data[t_idx]
		if not (td is Dictionary):
			continue
		var d := td as Dictionary
		var center: Vector3 = d.get("center", Vector3(4.2, 0.0, -4.2))
		var stools: Array = d.get("stools", d.get("stool_positions", []))
		var cash_pts: Array = d.get("cash_spots", d.get("cash_positions", []))
		for s_idx in stools.size():
			var spos: Vector3 = stools[s_idx]
			var cpos: Vector3
			if s_idx < cash_pts.size() and cash_pts[s_idx] is Vector3:
				cpos = cash_pts[s_idx]
			else:
				cpos = spos.lerp(center, 0.55)
				cpos.y = 0.78
			_stool_positions.append(spos)
			_stool_cash_positions.append(cpos)
			_stool_table_centers.append(center)
			_stool_table_indices.append(t_idx)
			_stool_occupants.append(null)


func _default_tables_for_count(count: int) -> Array:
	var out: Array = [
		{
			"center": Vector3(4.2, 0.0, -4.2),
			"stools": [
				Vector3(3.6, 0.0, -3.7),
				Vector3(4.9, 0.0, -3.8),
				Vector3(4.3, 0.0, -5.0),
			],
			"cash_positions": [
				Vector3(3.98, 0.78, -3.96),
				Vector3(4.38, 0.78, -4.02),
				Vector3(4.15, 0.78, -4.42),
			],
		}
	]
	if count >= 2:
		out.append({
			"center": Vector3(4.2, 0.0, -0.5),
			"stools": [
				Vector3(3.6, 0.0, 0.0),
				Vector3(4.9, 0.0, -0.1),
				Vector3(4.3, 0.0, -1.3),
			],
		})
	if count >= 3:
		out.append({
			"center": Vector3(7.2, 0.0, -3.6),
			"stools": [
				Vector3(6.6, 0.0, -3.1),
				Vector3(7.9, 0.0, -3.2),
				Vector3(7.3, 0.0, -4.4),
			],
		})
	return out


func _reset_active_customers() -> void:
	_active_customers.clear()
	_counter_queue.clear()
	_waiting_for_stool.clear()
	_spawn_timer = get_spawn_interval() * 0.5
	_total_spawned_count = 0
	for i in _stool_occupants.size():
		_stool_occupants[i] = null

	var initial_active: int = mini(2, _active_pool_count)
	for i in _pool.size():
		var c := _pool[i]
		if i < initial_active:
			c.visible = true
			c.set_physics_process(true)
			_active_customers.append(c)
		else:
			c.visible = false
			c.set_physics_process(false)

	for i in _active_customers.size():
		var c := _active_customers[i]
		if i == 0:
			_enqueue_customer(c, true, _counter_slots[0], true)
		else:
			_enqueue_customer(c, false, Vector3(3.2, 0.0, -0.4), false)


func get_front_customer() -> CustomerScript:
	if _counter_queue.is_empty():
		return null
	var c := _counter_queue[0]
	if c != null and c.is_waiting_at_front_counter():
		return c
	return null


func get_counter_spot() -> Vector3:
	return _counter_slots[0]


func get_counter_serve_spot() -> Vector3:
	return _counter_serve_spot


func get_customers() -> Array[CustomerScript]:
	return _active_customers


func get_waiting_customers() -> Array:
	var out: Array = []
	for c in _counter_queue:
		if c != null and c.get_state() == CustomerScript.State.WAITING_AT_COUNTER:
			out.append(c)
	return out


func boost_waiting_patience(amount_sec: float) -> bool:
	if amount_sec <= 0.0:
		return false
	var boosted := false
	for c in _counter_queue:
		if c != null and c.get_state() == CustomerScript.State.WAITING_AT_COUNTER:
			c.restore_patience(amount_sec)
			boosted = true
	return boosted


func reset_for_prestige() -> void:
	_active_customers.clear()
	_counter_queue.clear()
	_waiting_for_stool.clear()
	_spawn_timer = get_spawn_interval() * 0.5
	for i in _stool_occupants.size():
		_stool_occupants[i] = null
	for c in _pool:
		c.reset_for_pool()
		c.visible = false
		c.set_physics_process(false)


func get_seated_count() -> int:
	var n: int = 0
	for c in _active_customers:
		if c.get_state() == CustomerScript.State.SITTING_EATING:
			n += 1
	return n


func get_occupied_stool_count() -> int:
	var n: int = 0
	for occ in _stool_occupants:
		if occ != null:
			n += 1
	return n


func get_total_stool_count() -> int:
	return _stool_positions.size()


func get_front_ordered_item() -> String:
	var fc := get_front_customer()
	if fc == null:
		return ""
	return fc.get_ordered_item()


func serve_front_from_helper(item_kind: String) -> bool:
	var fc := get_front_customer()
	if fc == null:
		return false
	return fc.accept_item_from_helper(item_kind)


func _enqueue_customer(c: CustomerScript, immediate: bool, start_pos: Vector3, is_initial_front: bool = false) -> void:
	_total_spawned_count += 1
	if not _counter_queue.has(c):
		_counter_queue.append(c)
	var idx := mini(_counter_queue.find(c), _counter_slots.size() - 1)
	var char_type := _pick_character_type(is_initial_front)
	var item_kind := _pick_ordered_item(is_initial_front, char_type)
	c.set_character_type(char_type)
	c.start_at_counter(idx, _counter_slots[idx], _counter_yaw, immediate, start_pos, item_kind)


func _pick_character_type(is_initial_front: bool) -> String:
	if _stage_num == 1:
		if is_initial_front:
			return "effendi"
		return "effendi" if _rng.randf() < 0.70 else "schoolkid"

	if _stage_num >= 9:
		var vip_chance: float = 0.45 if _stage_num >= 10 else 0.35
		if _rng.randf() < vip_chance:
			return "vip"

	var choices: Array[String] = ["effendi", "schoolkid", "grandmother"]
	if _stage_num >= 3:
		choices.append("tuktuk_driver")
	if _stage_num >= 4:
		choices.append("elderly_man")
	if _stage_num >= 6:
		choices.append("delivery_guest")
	return choices[_rng.randi_range(0, choices.size() - 1)]


func _pick_ordered_item(is_initial_front: bool, char_type: String = "") -> String:
	if _stage_num < 4 or is_initial_front:
		return "sandwich"
	var game := _get_game()
	if char_type == "vip":
		if game != null and game.has_method("is_station_unlocked") and bool(game.call("is_station_unlocked", "platter")):
			return "platter" if _rng.randf() < 0.60 else "sandwich"
		return "sandwich"
	if game == null or not game.has_method("is_station_unlocked"):
		return "sandwich"
	var pool: Array[String] = ["sandwich", "sandwich"]
	for kind in ["potato", "egg", "pickles", "platter"]:
		if bool(game.call("is_station_unlocked", kind)):
			pool.append(kind)
	return pool[_rng.randi_range(0, pool.size() - 1)]


func _refresh_counter_queue() -> void:
	for i in _counter_queue.size():
		var slot := mini(i, _counter_slots.size() - 1)
		_counter_queue[i].set_counter_slot(slot, _counter_slots[slot], _counter_yaw)


func _find_free_stool() -> int:
	for i in _stool_occupants.size():
		if _stool_occupants[i] == null:
			return i
	return -1


func _build_path_to_stool(stool_idx: int) -> Array[Vector3]:
	var stool_pos := _stool_positions[stool_idx]
	var t_idx := _stool_table_indices[stool_idx]
	if t_idx == 0:
		var pts: Array[Vector3] = [_table_approach]
		var local_s := stool_idx % 3
		if local_s == 1:
			pts.append(Vector3(4.35, 0.0, -2.95))
		elif local_s == 2:
			pts.append(Vector3(2.95, 0.0, -4.85))
		pts.append(stool_pos)
		return pts
	var center := _stool_table_centers[stool_idx]
	var out_dir := Vector3(stool_pos.x - center.x, 0.0, stool_pos.z - center.z)
	if out_dir.length_squared() < 0.01:
		out_dir = Vector3(0.0, 0.0, 1.0)
	out_dir = out_dir.normalized()
	return [_table_approach, stool_pos + out_dir * 0.75, stool_pos]


func _build_exit_path(stool_idx: int) -> Array[Vector3]:
	if stool_idx < 0 or stool_idx >= _stool_positions.size():
		return [_street_exit]
	var t_idx := _stool_table_indices[stool_idx]
	if t_idx == 0:
		var pts: Array[Vector3] = []
		var local_s := stool_idx % 3
		if local_s == 2:
			pts.append(Vector3(5.35, 0.0, -4.80))
			pts.append(Vector3(5.45, 0.0, -2.80))
		elif local_s == 1:
			pts.append(Vector3(5.30, 0.0, -2.75))
		else:
			pts.append(Vector3(3.25, 0.0, -2.35))
		pts.append(_street_exit)
		return pts
	var stool_pos := _stool_positions[stool_idx]
	var center := _stool_table_centers[stool_idx]
	var out_dir := Vector3(stool_pos.x - center.x, 0.0, stool_pos.z - center.z)
	if out_dir.length_squared() < 0.01:
		out_dir = Vector3(0.0, 0.0, 1.0)
	out_dir = out_dir.normalized()
	return [stool_pos + out_dir * 0.85, _street_exit]


func _yaw_towards_table(stool_idx: int) -> float:
	var p := _stool_positions[stool_idx]
	var c := _stool_table_centers[stool_idx]
	return atan2(c.x - p.x, c.z - p.z)


func _on_customer_order_served(customer: Node3D, _amount: Variant) -> void:
	var c := customer as CustomerScript
	if c == null:
		return
	var q_idx := _counter_queue.find(c)
	if q_idx >= 0:
		_counter_queue.remove_at(q_idx)
		_refresh_counter_queue()

	var free_stool := _find_free_stool()
	if free_stool >= 0:
		_stool_occupants[free_stool] = c
		c.assign_stool(
			free_stool,
			_build_path_to_stool(free_stool),
			_yaw_towards_table(free_stool),
			_stool_cash_positions[free_stool]
		)
	else:
		if not _waiting_for_stool.has(c):
			_waiting_for_stool.append(c)
		c.wait_for_free_stool(_table_wait_spot, _table_approach)


func _on_customer_payment_dropped(amount: Variant, drop_pos: Vector3) -> void:
	payment_dropped.emit(amount, drop_pos)


func _on_customer_left_angry(customer: Node3D, comment: String) -> void:
	var c := customer as CustomerScript
	if c == null:
		return
	var q_idx := _counter_queue.find(c)
	if q_idx >= 0:
		_counter_queue.remove_at(q_idx)
		_refresh_counter_queue()
	c.send_to_angry_exit([_street_exit])
	customer_left_angry.emit(c, comment)


func _on_customer_stool_freed(customer: Node3D, stool_idx: int) -> void:
	var c := customer as CustomerScript
	if stool_idx >= 0 and stool_idx < _stool_occupants.size():
		if _stool_occupants[stool_idx] == c:
			_stool_occupants[stool_idx] = null

	if c != null:
		c.send_to_exit(_build_exit_path(stool_idx))

	if not _waiting_for_stool.is_empty():
		var free_stool := _find_free_stool()
		if free_stool >= 0:
			var next_c: CustomerScript = _waiting_for_stool.pop_front()
			_stool_occupants[free_stool] = next_c
			next_c.assign_stool(
				free_stool,
				_build_path_to_stool(free_stool),
				_yaw_towards_table(free_stool),
				_stool_cash_positions[free_stool]
			)


func _on_customer_exited_street(customer: Node3D) -> void:
	var c := customer as CustomerScript
	if c == null:
		return
	var q_idx := _counter_queue.find(c)
	if q_idx >= 0:
		_counter_queue.remove_at(q_idx)
		_refresh_counter_queue()
	var w_idx := _waiting_for_stool.find(c)
	if w_idx >= 0:
		_waiting_for_stool.remove_at(w_idx)
	for i in _stool_occupants.size():
		if _stool_occupants[i] == c:
			_stool_occupants[i] = null
	var idx := _active_customers.find(c)
	if idx >= 0:
		_active_customers.remove_at(idx)
	c.reset_for_pool()
	c.visible = false
	c.set_physics_process(false)
	if _active_customers.size() < _active_pool_count:
		_spawn_timer = minf(_spawn_timer, get_spawn_interval())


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
