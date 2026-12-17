extends Node3D
## Flat-shaded low-poly Conveyor Belt (Stage 3+ when Game.is_helper_unlocked("conveyor")).
## - Lane 1 (level 1+): Bakery -> Bread Drop-off along the back counter edge (never blocks player walking).
## - Lane 2 (level 2+): Taameya -> Cart Assembly along the rear counter line.
## Uses MultiMeshInstance3D pools (8 items per lane) with zero per-frame heap allocations.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

const POOL_SIZE: int = 8
const BELT_HALF_W: float = 0.22

var _active: bool = false
var _level: int = 0
var _tier: int = 1

var _lane1_root: Node3D
var _lane1_matte: MeshInstance3D
var _lane1_metal: MeshInstance3D
var _lane2_root: Node3D
var _lane2_matte: MeshInstance3D
var _lane2_metal: MeshInstance3D

var _bread_mmi: MultiMeshInstance3D
var _bread_mm: MultiMesh
var _taameya_mmi: MultiMeshInstance3D
var _taameya_mm: MultiMesh

var _lane1_start: Vector3 = Vector3(-4.65, 1.04, -5.85)
var _lane1_end: Vector3 = Vector3(-2.72, 1.24, -5.90)
var _lane2_start: Vector3 = Vector3(1.40, 1.08, -5.65)
var _lane2_end: Vector3 = Vector3(-1.74, 1.28, -6.08)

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
	_build_nodes()
	set_physics_process(false)
	visible = false


func _build_nodes() -> void:
	_lane1_root = Node3D.new()
	_lane1_root.name = "Lane1"
	add_child(_lane1_root)

	_lane1_matte = MeshInstance3D.new()
	_lane1_matte.name = "Lane1Matte"
	_lane1_root.add_child(_lane1_matte)

	_lane1_metal = MeshInstance3D.new()
	_lane1_metal.name = "Lane1Metal"
	_lane1_root.add_child(_lane1_metal)

	_lane2_root = Node3D.new()
	_lane2_root.name = "Lane2"
	_lane2_root.visible = false
	add_child(_lane2_root)

	_lane2_matte = MeshInstance3D.new()
	_lane2_matte.name = "Lane2Matte"
	_lane2_root.add_child(_lane2_matte)

	_lane2_metal = MeshInstance3D.new()
	_lane2_metal.name = "Lane2Metal"
	_lane2_root.add_child(_lane2_metal)

	_bread_mm = MultiMesh.new()
	_bread_mm.transform_format = MultiMesh.TRANSFORM_3D
	_bread_mm.mesh = LoopMeshes.get_item_mesh("bread", 0.68)
	_bread_mm.instance_count = POOL_SIZE
	_bread_mm.visible_instance_count = 0

	_bread_mmi = MultiMeshInstance3D.new()
	_bread_mmi.name = "ConveyorBreadMultiMesh"
	_bread_mmi.multimesh = _bread_mm
	add_child(_bread_mmi)

	_taameya_mm = MultiMesh.new()
	_taameya_mm.transform_format = MultiMesh.TRANSFORM_3D
	_taameya_mm.mesh = LoopMeshes.get_item_mesh("taameya", 0.68)
	_taameya_mm.instance_count = POOL_SIZE
	_taameya_mm.visible_instance_count = 0

	_taameya_mmi = MultiMeshInstance3D.new()
	_taameya_mmi.name = "ConveyorTaameyaMultiMesh"
	_taameya_mmi.multimesh = _taameya_mm
	_taameya_mmi.visible = false
	add_child(_taameya_mmi)


func configure_for_stage(_stage_num: int, layout: Dictionary) -> void:
	_refresh_loop_refs()
	_tier = int(layout.get("tier", 1))
	var bakery_pos: Vector3 = layout.get("bakery_pos", Vector3(-5.2, 0.12, -5.5))
	var cooking_pos: Vector3 = layout.get("cart_pos", layout.get("cooking_pos", Vector3(-1.6, 0.12, -5.6)))
	var taameya_pos: Vector3 = layout.get("taameya_pos", Vector3(1.85, 0.12, -5.2))

	if _tier >= 2:
		# Keep transfer endpoints valid while hiding the diagonal corridor belt meshes in Tiers 2-5.
		_lane1_start = bakery_pos + Vector3(-0.55, 0.92, -0.15)
		_lane1_end = cooking_pos + Vector3(0.75, 1.12, 0.15)
		_lane2_start = taameya_pos + Vector3(-0.45, 0.96, -0.15)
		_lane2_end = cooking_pos + Vector3(0.25, 1.16, 0.25)
	else:
		_lane1_start = bakery_pos + Vector3(0.55, 0.92, -0.35)
		_lane1_end = cooking_pos + Vector3(-1.12, 1.12, -0.30)
		_lane2_start = taameya_pos + Vector3(-0.45, 0.96, -0.45)
		_lane2_end = cooking_pos + Vector3(-0.14, 1.16, -0.48)

	_rebuild_lane_meshes(_lane1_start, _lane1_end, _lane1_matte, _lane1_metal, LoopMeshes.COL_CART_TEAL)
	_rebuild_lane_meshes(_lane2_start, _lane2_end, _lane2_matte, _lane2_metal, LoopMeshes.COL_COPPER)
	_sync_visual_visibility()


func _sync_visual_visibility() -> void:
	var show_meshes: bool = _active and _tier < 2
	var has_lane2: bool = show_meshes and _level >= 2
	if _lane1_root != null:
		_lane1_root.visible = show_meshes
	if _bread_mmi != null:
		_bread_mmi.visible = show_meshes
	if _lane2_root != null:
		_lane2_root.visible = has_lane2
	if _taameya_mmi != null:
		_taameya_mmi.visible = has_lane2


func set_active(active: bool, helper_level: int = 1) -> void:
	_active = active
	_level = maxi(0, helper_level) if active else 0
	visible = _active
	set_physics_process(_active)

	if not _active:
		_clear_slots()
		_lane1_spawn_timer = 0.0
		_lane2_spawn_timer = 0.0
		_refresh_multimeshes()
		_sync_visual_visibility()
		return

	_sync_visual_visibility()


func update_level(helper_level: int) -> void:
	_level = maxi(1, helper_level)
	_sync_visual_visibility()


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

	_refresh_multimeshes()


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


func _refresh_multimeshes() -> void:
	if _bread_mm != null:
		var vis_idx := 0
		for i in POOL_SIZE:
			var t := _lane1_slots[i]
			if t < 0.0:
				continue
			var pos := _lane1_start.lerp(_lane1_end, t) + Vector3(0.0, 0.055, 0.0)
			_bread_mm.set_instance_transform(vis_idx, Transform3D(Basis.IDENTITY, pos))
			vis_idx += 1
		_bread_mm.visible_instance_count = vis_idx

	if _taameya_mm != null:
		var vis_idx := 0
		for i in POOL_SIZE:
			var t := _lane2_slots[i]
			if t < 0.0:
				continue
			var pos := _lane2_start.lerp(_lane2_end, t) + Vector3(0.0, 0.055, 0.0)
			_taameya_mm.set_instance_transform(vis_idx, Transform3D(Basis.IDENTITY, pos))
			vis_idx += 1
		_taameya_mm.visible_instance_count = vis_idx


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


func _rebuild_lane_meshes(
	start_pt: Vector3,
	end_pt: Vector3,
	matte_mi: MeshInstance3D,
	metal_mi: MeshInstance3D,
	rail_col: Color
) -> void:
	if matte_mi == null or metal_mi == null:
		return

	var dir := end_pt - start_pt
	var length := dir.length()
	if length < 0.05:
		return

	var mid := (start_pt + end_pt) * 0.5
	var horiz_len := Vector2(dir.x, dir.z).length()
	var yaw := atan2(dir.x, dir.z)
	var pitch := -atan2(dir.y, maxf(0.01, horiz_len))
	var belt_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))

	# Matte track rails + dark belt surface + end legs
	var st := LoopMeshes.begin_surface()
	_add_oriented_box(st, Vector3(BELT_HALF_W * 2.0 - 0.04, 0.05, length), LoopMeshes.COL_STEEL_DARK, mid, belt_basis)
	_add_oriented_box(st, Vector3(0.05, 0.11, length + 0.06), rail_col, mid + belt_basis * Vector3(-BELT_HALF_W, 0.025, 0.0), belt_basis)
	_add_oriented_box(st, Vector3(0.05, 0.11, length + 0.06), rail_col, mid + belt_basis * Vector3(BELT_HALF_W, 0.025, 0.0), belt_basis)

	# Subtle chevron slats along belt bed
	var slat_count := clampi(int(length / 0.28), 3, 12)
	for s in slat_count:
		var frac := (float(s) + 0.5) / float(slat_count) - 0.5
		var slat_pos := mid + belt_basis * Vector3(0.0, 0.032, frac * length)
		_add_oriented_box(st, Vector3(BELT_HALF_W * 1.65, 0.014, 0.045), LoopMeshes.COL_CART_CREAM, slat_pos, belt_basis)

	# Slim end-support posts placed at the station endpoints (never in player aisle)
	for end_pos in [start_pt, end_pt]:
		var leg_h := maxf(0.2, end_pos.y)
		LoopMeshes.add_cyl(st, 0.035, 0.045, leg_h, 6, LoopMeshes.COL_STEEL_DARK, Vector3(end_pos.x, leg_h * 0.5, end_pos.z))

	matte_mi.mesh = LoopMeshes.finish_surface(st, LoopMeshes.get_matte_material())

	# Metal rollers at start, middle, and end
	var mst := LoopMeshes.begin_surface()
	var roller_rot := belt_basis * Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5))
	for frac in [-0.48, 0.0, 0.48]:
		var r_pos := mid + belt_basis * Vector3(0.0, 0.01, float(frac) * length)
		_add_oriented_cyl(mst, 0.042, 0.042, BELT_HALF_W * 2.15, 8, LoopMeshes.COL_STEEL, r_pos, roller_rot)
	metal_mi.mesh = LoopMeshes.finish_surface(mst, LoopMeshes.get_metal_material())


static func _add_oriented_box(st: SurfaceTool, size: Vector3, color: Color, pos: Vector3, basis: Basis) -> void:
	var m := BoxMesh.new()
	m.size = size
	LoopMeshes._append_flat_primitive(st, m, color, Transform3D(basis, pos))


static func _add_oriented_cyl(st: SurfaceTool, rt: float, rb: float, h: float, seg: int, color: Color, pos: Vector3, basis: Basis) -> void:
	var m := CylinderMesh.new()
	m.top_radius = rt
	m.bottom_radius = rb
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	LoopMeshes._append_flat_primitive(st, m, color, Transform3D(basis, pos))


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
