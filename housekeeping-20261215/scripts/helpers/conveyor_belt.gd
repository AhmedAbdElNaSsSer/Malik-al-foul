extends Node3D
## Flat-shaded low-poly Rear Conveyor Belt Network behind machines whose conveyor upgrade is owned.
## At game start (before buying any conveyor upgrade), NO belt meshes are visible or active.
## Each machine ("bakery", "taameya", "potato", "egg", "pickles", "platter") reveals its own
## rear spur + trunk link immediately upon purchasing its conveyor upgrade (zero world rebuild).
## The "conveyor" helper (Levels 1..5) boosts transport speed across all installed belts.
## Uses pooled MultiMeshInstance3D per item kind with zero per-frame heap allocations.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

const POOL_SIZE: int = 8
const BELT_HALF_W: float = 0.20
const MACHINE_IDS: Array[String] = ["bakery", "taameya", "potato", "egg", "pickles", "platter"]
const ITEM_KINDS: Array[String] = ["bread", "taameya", "potato", "egg", "pickles", "platter"]

var _active: bool = false
var _level: int = 0
var _configured: bool = false

# Independent per-machine & shared-trunk mesh container nodes (all hidden until bought)
var _bakery_spur_root: Node3D
var _bakery_spur_matte: MeshInstance3D
var _bakery_spur_metal: MeshInstance3D

var _left_cart_trunk_root: Node3D
var _left_cart_trunk_matte: MeshInstance3D
var _left_cart_trunk_metal: MeshInstance3D

var _taameya_spur_root: Node3D
var _taameya_spur_matte: MeshInstance3D
var _taameya_spur_metal: MeshInstance3D

var _right_cart_trunk_root: Node3D
var _right_cart_trunk_matte: MeshInstance3D
var _right_cart_trunk_metal: MeshInstance3D

var _left_north_root: Node3D
var _left_north_matte: MeshInstance3D
var _left_north_metal: MeshInstance3D

var _left_mid_root: Node3D
var _left_mid_matte: MeshInstance3D
var _left_mid_metal: MeshInstance3D

var _left_south_root: Node3D
var _left_south_matte: MeshInstance3D
var _left_south_metal: MeshInstance3D

var _potato_spur_root: Node3D
var _potato_spur_matte: MeshInstance3D
var _potato_spur_metal: MeshInstance3D

var _egg_spur_root: Node3D
var _egg_spur_matte: MeshInstance3D
var _egg_spur_metal: MeshInstance3D

var _platter_spur_root: Node3D
var _platter_spur_matte: MeshInstance3D
var _platter_spur_metal: MeshInstance3D

var _pickles_spur_root: Node3D
var _pickles_spur_matte: MeshInstance3D
var _pickles_spur_metal: MeshInstance3D

# Per-machine pooled MultiMesh + slot state (zero per-frame allocations)
var _multimeshes: Array[MultiMesh] = []
var _mmi_nodes: Array[MultiMeshInstance3D] = []
var _slot_pools: Array[PackedFloat32Array] = []
var _active_counts: PackedInt32Array = PackedInt32Array()
var _spawn_timers: PackedFloat32Array = PackedFloat32Array()
var _machine_active: Array[bool] = [false, false, false, false, false, false]
var _waypoints: Array[PackedVector3Array] = []
var _seg_cum_dists: Array[PackedFloat32Array] = []
var _total_lengths: PackedFloat32Array = PackedFloat32Array()

var _loop: Node = null
var _bakery: Node = null
var _taameya: Node = null
var _cooking: Node = null
var _customers: Node = null
var _extra_stations: Dictionary = {}
var _game: Node = null


func _ready() -> void:
	_init_pools()
	_build_nodes()
	if not _configured:
		_configure_default_layout()
	refresh_machine_visibility()


func _init_pools() -> void:
	_multimeshes.clear()
	_mmi_nodes.clear()
	_slot_pools.clear()
	_waypoints.clear()
	_seg_cum_dists.clear()

	_active_counts.resize(6)
	_spawn_timers.resize(6)
	_total_lengths.resize(6)

	for i in 6:
		var slots := PackedFloat32Array()
		slots.resize(POOL_SIZE)
		for s in POOL_SIZE:
			slots[s] = -1.0
		_slot_pools.append(slots)
		_active_counts[i] = 0
		_spawn_timers[i] = 0.25 + float(i) * 0.15
		_machine_active[i] = false
		_waypoints.append(PackedVector3Array())
		_seg_cum_dists.append(PackedFloat32Array())
		_total_lengths[i] = 1.0


func _build_nodes() -> void:
	_bakery_spur_root = _add_group_node("BakerySpur", false)
	_bakery_spur_matte = _add_mesh_child(_bakery_spur_root, "BakerySpurMatte")
	_bakery_spur_metal = _add_mesh_child(_bakery_spur_root, "BakerySpurMetal")

	_left_cart_trunk_root = _add_group_node("LeftCartTrunk", false)
	_left_cart_trunk_matte = _add_mesh_child(_left_cart_trunk_root, "LeftCartTrunkMatte")
	_left_cart_trunk_metal = _add_mesh_child(_left_cart_trunk_root, "LeftCartTrunkMetal")

	_taameya_spur_root = _add_group_node("TaameyaSpur", false)
	_taameya_spur_matte = _add_mesh_child(_taameya_spur_root, "TaameyaSpurMatte")
	_taameya_spur_metal = _add_mesh_child(_taameya_spur_root, "TaameyaSpurMetal")

	_right_cart_trunk_root = _add_group_node("RightCartTrunk", false)
	_right_cart_trunk_matte = _add_mesh_child(_right_cart_trunk_root, "RightCartTrunkMatte")
	_right_cart_trunk_metal = _add_mesh_child(_right_cart_trunk_root, "RightCartTrunkMetal")

	_left_north_root = _add_group_node("LeftNorthTrunk", false)
	_left_north_matte = _add_mesh_child(_left_north_root, "LeftNorthMatte")
	_left_north_metal = _add_mesh_child(_left_north_root, "LeftNorthMetal")

	_left_mid_root = _add_group_node("LeftMidTrunk", false)
	_left_mid_matte = _add_mesh_child(_left_mid_root, "LeftMidMatte")
	_left_mid_metal = _add_mesh_child(_left_mid_root, "LeftMidMetal")

	_left_south_root = _add_group_node("LeftSouthTrunk", false)
	_left_south_matte = _add_mesh_child(_left_south_root, "LeftSouthMatte")
	_left_south_metal = _add_mesh_child(_left_south_root, "LeftSouthMetal")

	_potato_spur_root = _add_group_node("PotatoSpur", false)
	_potato_spur_matte = _add_mesh_child(_potato_spur_root, "PotatoSpurMatte")
	_potato_spur_metal = _add_mesh_child(_potato_spur_root, "PotatoSpurMetal")

	_egg_spur_root = _add_group_node("EggSpur", false)
	_egg_spur_matte = _add_mesh_child(_egg_spur_root, "EggSpurMatte")
	_egg_spur_metal = _add_mesh_child(_egg_spur_root, "EggSpurMetal")

	_platter_spur_root = _add_group_node("PlatterSpur", false)
	_platter_spur_matte = _add_mesh_child(_platter_spur_root, "PlatterSpurMatte")
	_platter_spur_metal = _add_mesh_child(_platter_spur_root, "PlatterSpurMetal")

	_pickles_spur_root = _add_group_node("PicklesSpur", false)
	_pickles_spur_matte = _add_mesh_child(_pickles_spur_root, "PicklesSpurMatte")
	_pickles_spur_metal = _add_mesh_child(_pickles_spur_root, "PicklesSpurMetal")

	for i in 6:
		var item_kind: String = ITEM_KINDS[i]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = LoopMeshes.get_item_mesh(item_kind, 0.64)
		mm.instance_count = POOL_SIZE
		mm.visible_instance_count = 0

		var mmi := MultiMeshInstance3D.new()
		mmi.name = "Conveyor_%s_MultiMesh" % item_kind.capitalize()
		mmi.multimesh = mm
		mmi.visible = false
		add_child(mmi)

		_multimeshes.append(mm)
		_mmi_nodes.append(mmi)


func _add_group_node(node_name: String, start_visible: bool) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.visible = start_visible
	add_child(n)
	return n


func _add_mesh_child(parent: Node3D, node_name: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	parent.add_child(mi)
	return mi


func _configure_default_layout() -> void:
	configure_for_stage(1, {
		"bakery_pos": Vector3(-5.2, 0.12, -5.5),
		"cart_pos": Vector3(-1.6, 0.12, -5.6),
		"taameya_pos": Vector3(1.85, 0.12, -5.2),
		"extra_stations": {
			"potato": {"pos": Vector3(-6.2, 0.12, -2.8)},
			"egg": {"pos": Vector3(-6.2, 0.12, 1.4)},
			"pickles": {"pos": Vector3(3.6, 0.12, -5.6)},
			"platter": {"pos": Vector3(-6.2, 0.12, 3.8)},
		},
	})


func configure_for_stage(_stage_num: int, layout: Dictionary) -> void:
	_configured = true
	_refresh_loop_refs()

	var bakery_pos: Vector3 = layout.get("bakery_pos", Vector3(-5.2, 0.12, -5.5))
	var cart_pos: Vector3 = layout.get("cart_pos", layout.get("cooking_pos", Vector3(-1.6, 0.12, -5.6)))
	var taameya_pos: Vector3 = layout.get("taameya_pos", Vector3(1.85, 0.12, -5.2))
	var extra_cfg: Dictionary = layout.get("extra_stations", {})

	var potato_pos := _extract_extra_pos(extra_cfg, "potato", Vector3(-6.2, 0.12, -2.8))
	var egg_pos := _extract_extra_pos(extra_cfg, "egg", Vector3(-6.2, 0.12, 1.4))
	var pickles_pos := _extract_extra_pos(extra_cfg, "pickles", Vector3(3.6, 0.12, -5.6))
	var platter_pos := _extract_extra_pos(extra_cfg, "platter", Vector3(-6.2, 0.12, 3.8))

	# Rear trunk sits flush against BackWallCollider (front face z = -7.60),
	# cleanly behind the behind-cart cook lane (cook_spot z = -6.80).
	var trunk_z: float = minf(-7.35, cart_pos.z - 1.75)
	var trunk_y: float = 1.05
	var left_trunk_x: float = minf(-6.92, potato_pos.x - 0.72)

	var cart_left_corner := Vector3(cart_pos.x - 1.15, trunk_y, trunk_z)
	var cart_left_intake := Vector3(cart_pos.x - 1.15, 1.18, cart_pos.z - 0.58)
	var cart_right_corner := Vector3(cart_pos.x + 1.10, trunk_y, trunk_z)
	var cart_right_intake := Vector3(cart_pos.x + 1.10, 1.18, cart_pos.z - 0.58)

	var bakery_back := bakery_pos + Vector3(0.0, 0.92, -0.78)
	var bakery_trunk := Vector3(bakery_pos.x, trunk_y, trunk_z)

	var taameya_back := taameya_pos + Vector3(0.0, 0.96, -0.75)
	var taameya_trunk := Vector3(taameya_pos.x, trunk_y, trunk_z)

	var rear_nw_corner := Vector3(left_trunk_x, trunk_y, trunk_z)
	var potato_back := Vector3(potato_pos.x - 0.45, 1.00, potato_pos.z)
	var potato_trunk := Vector3(left_trunk_x, trunk_y, potato_pos.z)
	var egg_back := Vector3(egg_pos.x - 0.45, 1.00, egg_pos.z)
	var egg_trunk := Vector3(left_trunk_x, trunk_y, egg_pos.z)
	var platter_back := Vector3(platter_pos.x - 0.45, 1.00, platter_pos.z)
	var platter_trunk := Vector3(left_trunk_x, trunk_y, platter_pos.z)

	var pickles_back := Vector3(pickles_pos.x, 1.02, pickles_pos.z - 0.72)
	var pickles_trunk := Vector3(pickles_pos.x, trunk_y, trunk_z)

	# Cache 6 machine waypoint paths (all linked to cart rear intakes)
	_set_machine_waypoints(0, PackedVector3Array([bakery_back, bakery_trunk, cart_left_corner, cart_left_intake]))
	_set_machine_waypoints(1, PackedVector3Array([taameya_back, taameya_trunk, cart_right_corner, cart_right_intake]))
	_set_machine_waypoints(2, PackedVector3Array([potato_back, potato_trunk, rear_nw_corner, cart_left_corner, cart_left_intake]))
	_set_machine_waypoints(3, PackedVector3Array([egg_back, egg_trunk, rear_nw_corner, cart_left_corner, cart_left_intake]))
	_set_machine_waypoints(4, PackedVector3Array([pickles_back, pickles_trunk, cart_right_corner, cart_right_intake]))
	_set_machine_waypoints(5, PackedVector3Array([platter_back, platter_trunk, rear_nw_corner, cart_left_corner, cart_left_intake]))

	# Build non-overlapping, per-machine toggleable belt meshes (zero legs in cook_spot)
	_build_segment_group(
		[[bakery_back, bakery_trunk]],
		[bakery_back],
		_bakery_spur_matte,
		_bakery_spur_metal,
		LoopMeshes.COL_CART_TEAL
	)
	_build_segment_group(
		[[bakery_trunk, cart_left_corner], [cart_left_corner, cart_left_intake]],
		[bakery_trunk, cart_left_intake],
		_left_cart_trunk_matte,
		_left_cart_trunk_metal,
		LoopMeshes.COL_CART_TEAL
	)
	_build_segment_group(
		[[taameya_back, taameya_trunk]],
		[taameya_back],
		_taameya_spur_matte,
		_taameya_spur_metal,
		LoopMeshes.COL_CART_TEAL
	)
	_build_segment_group(
		[[taameya_trunk, cart_right_corner], [cart_right_corner, cart_right_intake]],
		[taameya_trunk, cart_right_intake],
		_right_cart_trunk_matte,
		_right_cart_trunk_metal,
		LoopMeshes.COL_CART_TEAL
	)

	_build_segment_group(
		[[potato_trunk, rear_nw_corner], [rear_nw_corner, bakery_trunk]],
		[potato_trunk, rear_nw_corner],
		_left_north_matte,
		_left_north_metal,
		LoopMeshes.COL_COPPER
	)
	_build_segment_group(
		[[egg_trunk, potato_trunk]],
		[egg_trunk],
		_left_mid_matte,
		_left_mid_metal,
		LoopMeshes.COL_COPPER
	)
	_build_segment_group(
		[[platter_trunk, egg_trunk]],
		[platter_trunk],
		_left_south_matte,
		_left_south_metal,
		LoopMeshes.COL_COPPER
	)

	_build_segment_group(
		[[potato_back, potato_trunk]],
		[potato_back],
		_potato_spur_matte,
		_potato_spur_metal,
		LoopMeshes.COL_POTATO
	)
	_build_segment_group(
		[[egg_back, egg_trunk]],
		[egg_back],
		_egg_spur_matte,
		_egg_spur_metal,
		LoopMeshes.COL_EGG_YOLK
	)
	_build_segment_group(
		[[platter_back, platter_trunk]],
		[platter_back],
		_platter_spur_matte,
		_platter_spur_metal,
		LoopMeshes.COL_CART_RED
	)
	_build_segment_group(
		[[pickles_back, pickles_trunk], [pickles_trunk, taameya_trunk]],
		[pickles_back, pickles_trunk],
		_pickles_spur_matte,
		_pickles_spur_metal,
		LoopMeshes.COL_PICKLE_TURNIP
	)

	refresh_machine_visibility()


func _extract_extra_pos(extra_cfg: Dictionary, kind: String, fallback: Vector3) -> Vector3:
	if extra_cfg.has(kind):
		var v: Variant = extra_cfg[kind]
		if v is Vector3:
			return v as Vector3
		if v is Dictionary and (v as Dictionary).has("pos") and (v as Dictionary)["pos"] is Vector3:
			return (v as Dictionary)["pos"] as Vector3
	return fallback


func _set_machine_waypoints(idx: int, pts: PackedVector3Array) -> void:
	_waypoints[idx] = pts
	var cum := PackedFloat32Array()
	cum.resize(pts.size())
	var total := 0.0
	if pts.size() > 0:
		cum[0] = 0.0
		for p in range(1, pts.size()):
			total += pts[p - 1].distance_to(pts[p])
			cum[p] = total
	_seg_cum_dists[idx] = cum
	_total_lengths[idx] = maxf(0.05, total)


func set_active(active: bool, helper_level: int = 1) -> void:
	_active = active
	_level = maxi(1, helper_level) if active else 0
	refresh_machine_visibility()


func update_level(helper_level: int) -> void:
	_level = maxi(1, helper_level) if _active else maxi(0, helper_level)
	refresh_machine_visibility()


func is_active() -> bool:
	return _active


func is_lane2_active() -> bool:
	return _active and _level >= 2


func is_network_visible() -> bool:
	return visible and get_active_lane_count() > 0


func is_boosted() -> bool:
	return _level > 0


func get_speed_multiplier() -> float:
	if _level <= 0:
		return 1.0
	var boosted_int: float = maxf(0.45, 1.60 - float(_level - 1) * 0.2875)
	return 2.2 / boosted_int


func get_in_flight_bread_count() -> int:
	return _active_counts[0]


func get_in_flight_taameya_count() -> int:
	return _active_counts[1]


func get_in_flight_count(machine_id: String) -> int:
	var idx := MACHINE_IDS.find(machine_id)
	if idx < 0:
		return 0
	return _active_counts[idx]


func get_active_lane_count() -> int:
	var count := 0
	for i in 6:
		if _machine_active[i]:
			count += 1
	return count


func is_machine_linked(machine_id: String) -> bool:
	var idx := MACHINE_IDS.find(machine_id)
	if idx < 0:
		return false
	return _machine_active[idx]


func is_machine_belt_visible(machine_id: String) -> bool:
	if not visible:
		return false
	match machine_id:
		"bakery":
			return _bakery_spur_root != null and _bakery_spur_root.visible and _left_cart_trunk_root != null and _left_cart_trunk_root.visible
		"taameya":
			return _taameya_spur_root != null and _taameya_spur_root.visible and _right_cart_trunk_root != null and _right_cart_trunk_root.visible
		"potato":
			return _potato_spur_root != null and _potato_spur_root.visible
		"egg":
			return _egg_spur_root != null and _egg_spur_root.visible
		"pickles":
			return _pickles_spur_root != null and _pickles_spur_root.visible
		"platter":
			return _platter_spur_root != null and _platter_spur_root.visible
	return false


func get_machine_conveyors() -> Dictionary:
	var out: Dictionary = {}
	for i in 6:
		var m_id: String = MACHINE_IDS[i]
		var act: bool = _machine_active[i]
		out[m_id] = {
			"active": act,
			"visible": is_machine_belt_visible(m_id),
			"linked_to_cart": act,
			"waypoints": _waypoints[i],
		}
	return out


func clear_all_items() -> void:
	for i in 6:
		var slots: PackedFloat32Array = _slot_pools[i]
		for s in POOL_SIZE:
			slots[s] = -1.0
		_active_counts[i] = 0
		_spawn_timers[i] = 0.25 + float(i) * 0.15
		if i < _multimeshes.size() and _multimeshes[i] != null:
			_multimeshes[i].visible_instance_count = 0
	refresh_machine_visibility()


func refresh_machine_visibility() -> void:
	var g := _get_game()
	var bakery_on := _query_conveyor_unlocked(g, "bakery")
	var taameya_on := _query_conveyor_unlocked(g, "taameya")
	var potato_on := _query_station_unlocked(g, "potato") and _query_conveyor_unlocked(g, "potato")
	var egg_on := _query_station_unlocked(g, "egg") and _query_conveyor_unlocked(g, "egg")
	var pickles_on := _query_station_unlocked(g, "pickles") and _query_conveyor_unlocked(g, "pickles")
	var platter_on := _query_station_unlocked(g, "platter") and _query_conveyor_unlocked(g, "platter")

	_machine_active[0] = bakery_on
	_machine_active[1] = taameya_on
	_machine_active[2] = potato_on
	_machine_active[3] = egg_on
	_machine_active[4] = pickles_on
	_machine_active[5] = platter_on

	var any_left := bakery_on or potato_on or egg_on or platter_on
	var any_right := taameya_on or pickles_on
	var any_on := any_left or any_right

	if _bakery_spur_root != null:
		_bakery_spur_root.visible = bakery_on
	if _left_cart_trunk_root != null:
		_left_cart_trunk_root.visible = any_left
	if _taameya_spur_root != null:
		_taameya_spur_root.visible = taameya_on
	if _right_cart_trunk_root != null:
		_right_cart_trunk_root.visible = any_right
	if _left_north_root != null:
		_left_north_root.visible = (potato_on or egg_on or platter_on)
	if _left_mid_root != null:
		_left_mid_root.visible = (egg_on or platter_on)
	if _left_south_root != null:
		_left_south_root.visible = platter_on
	if _potato_spur_root != null:
		_potato_spur_root.visible = potato_on
	if _egg_spur_root != null:
		_egg_spur_root.visible = egg_on
	if _pickles_spur_root != null:
		_pickles_spur_root.visible = pickles_on
	if _platter_spur_root != null:
		_platter_spur_root.visible = platter_on

	visible = any_on
	set_physics_process(any_on)

	for i in 6:
		var active_m: bool = _machine_active[i]
		if i < _mmi_nodes.size() and _mmi_nodes[i] != null:
			_mmi_nodes[i].visible = active_m
		if not active_m and _active_counts[i] > 0:
			_clear_machine_slots(i)


func _query_station_unlocked(g: Node, station_id: String) -> bool:
	if g != null and g.has_method("is_station_unlocked"):
		return bool(g.call("is_station_unlocked", station_id))
	return false


func _query_conveyor_unlocked(g: Node, machine_id: String) -> bool:
	if g != null and g.has_method("is_conveyor_unlocked"):
		return bool(g.call("is_conveyor_unlocked", machine_id))
	return false


func _physics_process(delta: float) -> void:
	if not visible:
		return
	if not _ensure_loop_refs():
		return
	if _cooking == null:
		return

	var interval: float = 2.2
	var travel_time: float = 1.5
	if _level > 0:
		interval = maxf(0.45, 1.60 - float(_level - 1) * 0.2875)
		travel_time = maxf(0.55, 1.10 - float(_level - 1) * 0.1375)
	var step_t: float = delta / travel_time

	for m_idx in 6:
		if not _machine_active[m_idx]:
			if _active_counts[m_idx] > 0:
				_clear_machine_slots(m_idx)
			continue

		_spawn_timers[m_idx] -= delta
		if _spawn_timers[m_idx] <= 0.0:
			_spawn_timers[m_idx] = interval
			_try_spawn_machine(m_idx)

		_advance_machine(m_idx, step_t)
		_refresh_machine_multimesh(m_idx)


func _try_spawn_machine(m_idx: int) -> void:
	if _active_counts[m_idx] >= POOL_SIZE:
		return
	var slots: PackedFloat32Array = _slot_pools[m_idx]
	var free_idx := _find_free_slot(slots)
	if free_idx < 0:
		return

	match m_idx:
		0: # Bakery -> Bread
			if _bakery == null:
				return
			if int(_bakery.call("get_bread_count")) < 1:
				return
			var cur_b := int(_cooking.call("get_bread_buffer"))
			if cur_b + _active_counts[0] >= _get_max_bread():
				return
			if int(_bakery.call("take_bread_for_helper", 1)) > 0:
				slots[free_idx] = 0.0
				_active_counts[0] += 1
		1: # Taameya Fryer -> Taameya
			if _taameya == null:
				return
			var cur_t := int(_cooking.call("get_taameya_buffer"))
			if cur_t + _active_counts[1] >= _get_max_taameya():
				return
			if int(_taameya.call("take_taameya_for_helper", 1)) > 0:
				slots[free_idx] = 0.0
				_active_counts[1] += 1
		_: # Extra machines (potato, egg, pickles, platter)
			var kind: String = MACHINE_IDS[m_idx]
			var st: Node = _get_extra_station(kind)
			if st == null or not st.visible or not st.has_method("get_item_count"):
				return
			if int(st.call("get_item_count")) < 1:
				return
			if st.has_method("take_item_for_helper") and int(st.call("take_item_for_helper", 1)) > 0:
				slots[free_idx] = 0.0
				_active_counts[m_idx] += 1


func _advance_machine(m_idx: int, step_t: float) -> void:
	var slots: PackedFloat32Array = _slot_pools[m_idx]
	var count := 0
	for i in POOL_SIZE:
		var t := slots[i]
		if t < 0.0:
			continue
		t += step_t
		if t >= 1.0:
			if _try_deposit_machine(m_idx):
				slots[i] = -1.0
				continue
			t = 0.98
		slots[i] = t
		count += 1
	_active_counts[m_idx] = count


func _try_deposit_machine(m_idx: int) -> bool:
	if _cooking == null:
		return false
	match m_idx:
		0:
			return int(_cooking.call("deposit_bread_from_helper", 1)) > 0
		1:
			return int(_cooking.call("deposit_taameya_from_helper", 1)) > 0
		_:
			var kind: String = ITEM_KINDS[m_idx]
			if _cooking.has_method("deposit_extra_item_from_conveyor"):
				if int(_cooking.call("deposit_extra_item_from_conveyor", kind, 1)) > 0:
					return true
			if _customers != null and is_instance_valid(_customers) and _customers.has_method("serve_front_from_helper"):
				if bool(_customers.call("serve_front_from_helper", kind)):
					return true
			# Prevent belt stalling if cart has no extra-item buffer yet
			return true


func _refresh_machine_multimesh(m_idx: int) -> void:
	var mm := _multimeshes[m_idx]
	if mm == null:
		return
	var slots: PackedFloat32Array = _slot_pools[m_idx]
	var vis_idx := 0
	for i in POOL_SIZE:
		var t := slots[i]
		if t < 0.0:
			continue
		var pos := _sample_polyline(m_idx, t) + Vector3(0.0, 0.055, 0.0)
		mm.set_instance_transform(vis_idx, Transform3D(Basis.IDENTITY, pos))
		vis_idx += 1
	mm.visible_instance_count = vis_idx


func _sample_polyline(m_idx: int, t: float) -> Vector3:
	var pts: PackedVector3Array = _waypoints[m_idx]
	var n := pts.size()
	if n <= 0:
		return Vector3.ZERO
	if n == 1:
		return pts[0]
	var cum: PackedFloat32Array = _seg_cum_dists[m_idx]
	var target_d := clampf(t, 0.0, 1.0) * _total_lengths[m_idx]
	for p in range(1, n):
		var end_d := cum[p]
		if target_d <= end_d or p == n - 1:
			var start_d := cum[p - 1]
			var seg_len := maxf(0.001, end_d - start_d)
			var local_t := clampf((target_d - start_d) / seg_len, 0.0, 1.0)
			return pts[p - 1].lerp(pts[p], local_t)
	return pts[n - 1]


func _clear_machine_slots(m_idx: int) -> void:
	var slots: PackedFloat32Array = _slot_pools[m_idx]
	for s in POOL_SIZE:
		slots[s] = -1.0
	_active_counts[m_idx] = 0
	if _multimeshes[m_idx] != null:
		_multimeshes[m_idx].visible_instance_count = 0


func _find_free_slot(slots: PackedFloat32Array) -> int:
	for i in POOL_SIZE:
		if slots[i] < 0.0:
			return i
	return -1


func _build_segment_group(
	segments: Array,
	leg_points: Array,
	matte_mi: MeshInstance3D,
	metal_mi: MeshInstance3D,
	rail_col: Color
) -> void:
	if matte_mi == null or metal_mi == null:
		return

	var st := LoopMeshes.begin_surface()
	var mst := LoopMeshes.begin_surface()

	for seg in segments:
		var start_pt: Vector3 = seg[0]
		var end_pt: Vector3 = seg[1]
		var dir := end_pt - start_pt
		var length := dir.length()
		if length < 0.05:
			continue

		var mid := (start_pt + end_pt) * 0.5
		var horiz_len := Vector2(dir.x, dir.z).length()
		var yaw := atan2(dir.x, dir.z)
		var pitch := -atan2(dir.y, maxf(0.01, horiz_len))
		var belt_basis := Basis.from_euler(Vector3(pitch, yaw, 0.0))

		_add_oriented_box(st, Vector3(BELT_HALF_W * 2.0 - 0.04, 0.05, length + 0.06), LoopMeshes.COL_STEEL_DARK, mid, belt_basis)
		_add_oriented_box(st, Vector3(0.045, 0.105, length + 0.08), rail_col, mid + belt_basis * Vector3(-BELT_HALF_W, 0.024, 0.0), belt_basis)
		_add_oriented_box(st, Vector3(0.045, 0.105, length + 0.08), rail_col, mid + belt_basis * Vector3(BELT_HALF_W, 0.024, 0.0), belt_basis)

		var slat_count := clampi(int(length / 0.30), 2, 14)
		for s in slat_count:
			var frac := (float(s) + 0.5) / float(slat_count) - 0.5
			var slat_pos := mid + belt_basis * Vector3(0.0, 0.032, frac * length)
			_add_oriented_box(st, Vector3(BELT_HALF_W * 1.60, 0.014, 0.045), LoopMeshes.COL_CART_CREAM, slat_pos, belt_basis)

		var roller_rot := belt_basis * Basis.from_euler(Vector3(0.0, 0.0, PI * 0.5))
		for frac in [-0.46, 0.0, 0.46]:
			var r_pos := mid + belt_basis * Vector3(0.0, 0.01, float(frac) * length)
			_add_oriented_cyl(mst, 0.04, 0.04, BELT_HALF_W * 2.1, 8, LoopMeshes.COL_STEEL, r_pos, roller_rot)

	for lp_var in leg_points:
		var lp: Vector3 = lp_var
		var leg_h := maxf(0.2, lp.y)
		LoopMeshes.add_cyl(st, 0.032, 0.042, leg_h, 6, LoopMeshes.COL_STEEL_DARK, Vector3(lp.x, leg_h * 0.5, lp.z))

	matte_mi.mesh = LoopMeshes.finish_surface(st, LoopMeshes.get_matte_material())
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
	if _loop.has_method("get_customer_manager"):
		_customers = _loop.call("get_customer_manager")
	if _loop.has_method("get_extra_station"):
		for k in ["potato", "egg", "pickles", "platter"]:
			_extra_stations[k] = _loop.call("get_extra_station", k)


func _get_extra_station(kind: String) -> Node:
	var cached: Variant = _extra_stations.get(kind, null)
	if cached != null and is_instance_valid(cached):
		return cached as Node
	if _loop != null and is_instance_valid(_loop) and _loop.has_method("get_extra_station"):
		var st: Node = _loop.call("get_extra_station", kind)
		_extra_stations[kind] = st
		return st
	return null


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
