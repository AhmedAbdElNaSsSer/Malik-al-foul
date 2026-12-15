extends Node3D
## Pooled MultiMeshInstance3D manager for cash note stacks on the table/ground.
## Uses zero physics bodies and zero per-frame heap allocations.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

signal cash_collected(amount: Variant, world_pos: Vector3)

const MAX_DROPS: int = 32
const POP_DURATION: float = 0.22

var _mmi: MultiMeshInstance3D
var _mm: MultiMesh
var _positions := PackedVector3Array()
var _yaws := PackedFloat32Array()
var _pop_timers := PackedFloat32Array()
var _amounts: Array = []
var _active_count: int = 0

var _player: Node3D
var _game: Node
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_positions.resize(MAX_DROPS)
	_yaws.resize(MAX_DROPS)
	_pop_timers.resize(MAX_DROPS)
	_amounts.resize(MAX_DROPS)
	for i in MAX_DROPS:
		_amounts[i] = 0

	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.mesh = LoopMeshes.build_note_stack_mesh(3, 0.85)
	_mm.instance_count = MAX_DROPS
	_mm.visible_instance_count = 0

	_mmi = MultiMeshInstance3D.new()
	_mmi.name = "CashStacksMultiMesh"
	_mmi.multimesh = _mm
	add_child(_mmi)


func spawn_cash(amount: Variant, world_pos: Vector3) -> void:
	if not _is_positive_amount(amount):
		return
	if _active_count >= MAX_DROPS:
		_amounts[0] = _merge_amounts(_amounts[0], amount)
		_pop_timers[0] = 0.0
		return

	var idx := _active_count
	_active_count += 1
	_positions[idx] = world_pos
	_yaws[idx] = _rng.randf_range(-0.45, 0.45)
	_pop_timers[idx] = 0.0
	_amounts[idx] = amount
	_mm.visible_instance_count = _active_count
	_update_instance_transform(idx, 0.15)


func clear_all_cash() -> void:
	_active_count = 0
	if _mm != null:
		_mm.visible_instance_count = 0
	for i in _amounts.size():
		_amounts[i] = 0


func get_active_count() -> int:
	return _active_count


func has_cash() -> bool:
	return _active_count > 0


func collect_one_for_helper(max_pos_out: Array = []) -> Variant:
	if _active_count <= 0:
		return 0
	var idx := _active_count - 1
	var pos := _positions[idx]
	var amt: Variant = _amounts[idx]
	if max_pos_out != null:
		max_pos_out.clear()
		max_pos_out.append(pos)
	_remove_slot(idx)
	_award_cash(amt)
	cash_collected.emit(amt, pos + Vector3(0.0, 0.4, 0.0))
	return amt


func collect_nearest_for_helper(from_pos: Vector3) -> Variant:
	if _active_count <= 0:
		return 0
	var best_idx: int = 0
	var best_sq: float = INF
	for i in _active_count:
		var pos := _positions[i]
		var dx := from_pos.x - pos.x
		var dz := from_pos.z - pos.z
		var dsq := dx * dx + dz * dz
		if dsq < best_sq:
			best_sq = dsq
			best_idx = i
	var chosen_pos := _positions[best_idx]
	var amt: Variant = _amounts[best_idx]
	_remove_slot(best_idx)
	_award_cash(amt)
	cash_collected.emit(amt, chosen_pos + Vector3(0.0, 0.4, 0.0))
	return amt


func get_nearest_cash_pos(from_pos: Vector3) -> Vector3:
	if _active_count <= 0:
		return Vector3.ZERO
	var best_idx: int = 0
	var best_sq: float = INF
	for i in _active_count:
		var pos := _positions[i]
		var dx := from_pos.x - pos.x
		var dz := from_pos.z - pos.z
		var dsq := dx * dx + dz * dz
		if dsq < best_sq:
			best_sq = dsq
			best_idx = i
	return _positions[best_idx]


func _physics_process(delta: float) -> void:
	if _active_count == 0:
		return

	for i in _active_count:
		if _pop_timers[i] < POP_DURATION:
			_pop_timers[i] = minf(POP_DURATION, _pop_timers[i] + delta)
			var t := _pop_timers[i] / POP_DURATION
			var s := sin(t * PI * 0.5) + sin(t * PI) * 0.18
			_update_instance_transform(i, s)

	var p := _get_player()
	if p == null:
		return

	var radius := _get_collect_radius()
	var r_sq := radius * radius
	var px := p.global_position.x
	var pz := p.global_position.z

	var i := _active_count - 1
	while i >= 0:
		var pos := _positions[i]
		var dx := px - pos.x
		var dz := pz - pos.z
		if dx * dx + dz * dz <= r_sq:
			var amt: Variant = _amounts[i]
			_remove_slot(i)
			_award_cash(amt)
			cash_collected.emit(amt, pos + Vector3(0.0, 0.4, 0.0))
		i -= 1


func _remove_slot(idx: int) -> void:
	var last := _active_count - 1
	if idx != last:
		_positions[idx] = _positions[last]
		_yaws[idx] = _yaws[last]
		_pop_timers[idx] = _pop_timers[last]
		_amounts[idx] = _amounts[last]
		var t := _pop_timers[idx] / POP_DURATION
		var s := 1.0 if t >= 1.0 else (sin(t * PI * 0.5) + sin(t * PI) * 0.18)
		_update_instance_transform(idx, s)
	_active_count = last
	_amounts[last] = 0
	_mm.visible_instance_count = _active_count


func _update_instance_transform(idx: int, scale_val: float) -> void:
	var b := Basis.from_euler(Vector3(0.0, _yaws[idx], 0.0)).scaled(Vector3.ONE * scale_val)
	_mm.set_instance_transform(idx, Transform3D(b, _positions[idx]))


func _award_cash(amount: Variant) -> void:
	var game := _get_game()
	if game != null and game.has_method("add_cash"):
		game.call("add_cash", amount)


func _is_positive_amount(val: Variant) -> bool:
	if val is int:
		return val > 0
	if val is float:
		return val > 0.0
	if val is Object:
		if val.has_method("is_zero"):
			return not bool(val.call("is_zero"))
		if val.has_method("to_float"):
			return float(val.call("to_float")) > 0.0
		if val.get("mantissa") != null:
			return float(val.get("mantissa")) > 0.0
		return true
	return false


func _merge_amounts(cur: Variant, incoming: Variant) -> Variant:
	if (cur is int or cur is float) and (incoming is int or incoming is float):
		var sum_f: float = float(cur) + float(incoming)
		if sum_f <= 9.0e18:
			return int(cur) + int(incoming)
	if cur is Object and incoming is Object and cur.has_method("add"):
		var base_obj: Object = cur.call("clone") if cur.has_method("clone") else cur
		var res: Variant = base_obj.call("add", incoming)
		return res if res != null else base_obj
	# Fallback if mixing int and BigNumber without compatible add method: award cur directly so nothing is lost
	if _is_positive_amount(cur):
		_award_cash(cur)
	return incoming


func _get_collect_radius() -> float:
	var game := _get_game()
	if game != null:
		var val: Variant = game.get("collect_radius")
		if val != null:
			return maxf(1.8, float(val))
	return 2.0


func _get_game() -> Node:
	if _game != null and is_instance_valid(_game):
		return _game
	_game = get_node_or_null("/root/Game")
	return _game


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
