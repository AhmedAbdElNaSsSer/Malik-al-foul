extends Node3D
## Simulation only. Keep the original conveyor ID, transfer rates and in-flight
## inventory independent of the bakery boy's round trip.

const POOL_SIZE: int = 8

var _active: bool = false
var _level: int = 0

# Zero-allocation slot pools (-1.0 = empty, 0.0..1.0 = progress along belt)
var _lane1_slots: PackedFloat32Array = PackedFloat32Array()
var _lane2_slots: PackedFloat32Array = PackedFloat32Array()
var _lane1_spawn_timer: float = 0.0
var _lane2_spawn_timer: float = 0.0
var _lane1_active_count: int = 0
var _lane2_active_count: int = 0

var _loop: Node = null
var _bakery: Node = null
var _taameya: Node = null
var _cooking: Node = null
var _game: Node = null


func _ready() -> void:
	_lane1_slots.resize(POOL_SIZE)
	_lane2_slots.resize(POOL_SIZE)
	_clear_slots()
	set_physics_process(false)
	visible = false


func set_active(active: bool, helper_level: int = 1) -> void:
	_active = active
	_level = maxi(0, helper_level) if active else 0
	set_physics_process(_active)

	if not _active:
		_clear_slots()
		_lane1_spawn_timer = 0.0
		_lane2_spawn_timer = 0.0


func is_active() -> bool:
	return _active


func is_lane2_active() -> bool:
	return _active and _level >= 2


func get_in_flight_bread_count() -> int:
	return _lane1_active_count


func get_in_flight_taameya_count() -> int:
	return _lane2_active_count


func _physics_process(delta: float) -> void:
	if not _active:
		return
	if not _ensure_loop_refs():
		return
	if _cooking == null:
		return

	var interval := maxf(0.45, 1.8 - float(maxi(1, _level) - 1) * 0.28)
	var travel_time := maxf(0.55, 1.15 - float(maxi(1, _level) - 1) * 0.12)
	var step_t := delta / travel_time

	# Lane 1: Bakery -> Bread Drop-off
	_lane1_spawn_timer -= delta
	if _lane1_spawn_timer <= 0.0:
		_lane1_spawn_timer = interval
		_try_spawn_bread()

	_advance_lane1(step_t)

	# Lane 2 (level 2+): Taameya -> Cart Assembly
	if _level >= 2:
		_lane2_spawn_timer -= delta
		if _lane2_spawn_timer <= 0.0:
			_lane2_spawn_timer = interval
			_try_spawn_taameya()
		_advance_lane2(step_t)
	elif _lane2_active_count > 0:
		for i in POOL_SIZE:
			_lane2_slots[i] = -1.0
		_lane2_active_count = 0


func _try_spawn_bread() -> void:
	if _bakery == null or _cooking == null:
		return
	if _lane1_active_count >= POOL_SIZE:
		return
	if not bool(_bakery.call("has_bread")):
		return
	var cur_b: int = int(_cooking.call("get_bread_buffer"))
	var max_b := _get_max_bread()
	if cur_b + _lane1_active_count >= max_b:
		return

	var free_idx := _find_free_slot(_lane1_slots)
	if free_idx < 0:
		return
	var taken: int = int(_bakery.call("take_bread_for_helper", 1))
	if taken > 0:
		_lane1_slots[free_idx] = 0.0
		_lane1_active_count += 1


func _try_spawn_taameya() -> void:
	if _taameya == null or _cooking == null:
		return
	if _lane2_active_count >= POOL_SIZE:
		return
	var cur_t: int = int(_cooking.call("get_taameya_buffer"))
	var max_t := _get_max_taameya()
	if cur_t + _lane2_active_count >= max_t:
		return

	var free_idx := _find_free_slot(_lane2_slots)
	if free_idx < 0:
		return
	var taken: int = int(_taameya.call("take_taameya_for_helper", 1))
	if taken > 0:
		_lane2_slots[free_idx] = 0.0
		_lane2_active_count += 1


func _advance_lane1(step_t: float) -> void:
	var count := 0
	for i in POOL_SIZE:
		var t := _lane1_slots[i]
		if t < 0.0:
			continue
		t += step_t
		if t >= 1.0:
			if _cooking != null and int(_cooking.call("deposit_bread_from_helper", 1)) > 0:
				_lane1_slots[i] = -1.0
				continue
			t = 0.98
		_lane1_slots[i] = t
		count += 1
	_lane1_active_count = count


func _advance_lane2(step_t: float) -> void:
	var count := 0
	for i in POOL_SIZE:
		var t := _lane2_slots[i]
		if t < 0.0:
			continue
		t += step_t
		if t >= 1.0:
			if _cooking != null and int(_cooking.call("deposit_taameya_from_helper", 1)) > 0:
				_lane2_slots[i] = -1.0
				continue
			t = 0.98
		_lane2_slots[i] = t
		count += 1
	_lane2_active_count = count


func _find_free_slot(slots: PackedFloat32Array) -> int:
	for i in POOL_SIZE:
		if slots[i] < 0.0:
			return i
	return -1


func _clear_slots() -> void:
	for i in POOL_SIZE:
		_lane1_slots[i] = -1.0
		_lane2_slots[i] = -1.0
	_lane1_active_count = 0
	_lane2_active_count = 0


func _ensure_loop_refs() -> bool:
	if _loop != null and is_instance_valid(_loop):
		return true
	_refresh_loop_refs()
	return _loop != null


func _refresh_loop_refs() -> void:
	var tree := get_tree()
	if tree == null:
		return
	_loop = tree.get_first_node_in_group("loop")
	if _loop == null:
		return
	if _loop.has_method("get_bakery"):
		_bakery = _loop.call("get_bakery")
	if _loop.has_method("get_taameya"):
		_taameya = _loop.call("get_taameya")
	if _loop.has_method("get_cooking"):
		_cooking = _loop.call("get_cooking")


func _get_max_bread() -> int:
	var g := _get_game()
	if g != null:
		var v: Variant = g.get("assembly_max_bread")
		if v != null:
			return maxi(1, int(v))
	return 12


func _get_max_taameya() -> int:
	var g := _get_game()
	if g != null:
		var v: Variant = g.get("assembly_max_taameya")
		if v != null:
			return maxi(1, int(v))
	return 12


func _get_game() -> Node:
	if _game != null and is_instance_valid(_game):
		return _game
	_game = get_node_or_null("/root/Game")
	return _game
