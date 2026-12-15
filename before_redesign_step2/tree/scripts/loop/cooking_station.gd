extends Node3D
## Ful cart sandwich assembly station:
## 1. Bread Drop-off Spot (left front of cart): receives "bread" from player stack.
## 2. Cart Assembly Spot (center of cart): receives "taameya" from player stack and combines
##    1 bread + 1 taameya -> 1 finished "sandwich" (using Game.assembly_time).
## 3. Sandwich Output Tray (right front of cart): holds finished sandwiches for player pickup.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

const MAX_BREAD_BUFFER: int = 12
const MAX_TAAMEYA_BUFFER: int = 12
const MAX_TRAY_SANDWICHES: int = 12
const SANDWICH_LAYER_H: float = 0.145
const BREAD_LAYER_H: float = 0.08
const TAAMEYA_LAYER_H: float = 0.09

@export var bread_dropoff_radius: float = 1.30
@export var assembly_radius: float = 1.30
@export var pickup_radius: float = 1.25
@export var cook_radius: float = 1.25
@export var transfer_interval: float = 0.12

var _qidra_root: Node3D
var _qidra_lid: MeshInstance3D
var _bread_board_root: Node3D
var _taameya_board_root: Node3D
var _tray_root: Node3D

var _bread_dropoff_point: Marker3D
var _assembly_point: Marker3D
var _pickup_point: Marker3D
var _cook_point: Marker3D
var _bread_ring: MeshInstance3D
var _asm_ring: MeshInstance3D
var _tray_ring: MeshInstance3D
var _cook_ring: MeshInstance3D
var _cook_accent: MeshInstance3D

var _steam_puffs: Array[MeshInstance3D] = []
var _steam_phases: PackedFloat32Array = PackedFloat32Array([0.0, 0.33, 0.66])
var _bread_meshes: Array[MeshInstance3D] = []
var _taameya_meshes: Array[MeshInstance3D] = []
var _tray_meshes: Array[MeshInstance3D] = []

var _player: Node3D
var _loop: Node
var _game: Node
var _bread_buffer: int = 0
var _taameya_buffer: int = 0
var _output_count: int = 0
var _cook_timer: float = 0.0
var _bread_timer: float = 0.0
var _taameya_timer: float = 0.0
var _pickup_timer: float = 0.0
var _simmer_time: float = 0.0
var _cook_accent_phase: float = 0.0
var _cook_helper_present: bool = false


func _ready() -> void:
	_build_visuals()
	_refresh_all_meshes()
	update_zones()


func _exit_tree() -> void:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("unregister_zone"):
		loop_node.call("unregister_zone", "bread_dropoff")
		loop_node.call("unregister_zone", "cart_assembly")
		loop_node.call("unregister_zone", "output_tray")
		loop_node.call("unregister_zone", "cart_cook")


func update_zones() -> void:
	if not is_inside_tree():
		return
	var ring_y := 0.028 - global_position.y
	if _bread_ring != null:
		_bread_ring.position.y = ring_y
	if _asm_ring != null:
		_asm_ring.position.y = ring_y
	if _tray_ring != null:
		_tray_ring.position.y = ring_y
	if _cook_ring != null:
		_cook_ring.position.y = ring_y
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("register_zone"):
		loop_node.call("register_zone", "bread_dropoff", get_bread_dropoff_spot(), bread_dropoff_radius)
		loop_node.call("register_zone", "cart_assembly", get_assembly_spot(), assembly_radius)
		loop_node.call("register_zone", "output_tray", get_output_tray_spot(), pickup_radius)
		loop_node.call("register_zone", "cart_cook", get_cook_spot(), cook_radius)


func _build_visuals() -> void:
	# Reachable standing spots in front of CartCollider (cart center (-1.6, 0.12, -5.6), front edge z=-4.92)
	# World spots: Bread=(-2.70, 0, -3.85), Assembly=(-1.65, 0, -3.85), OutputTray=(-0.68, 0, -3.85)
	_bread_dropoff_point = Marker3D.new()
	_bread_dropoff_point.name = "BreadDropoffPoint"
	_bread_dropoff_point.position = Vector3(-1.10, -0.12, 1.75)
	add_child(_bread_dropoff_point)

	_assembly_point = Marker3D.new()
	_assembly_point.name = "AssemblyPoint"
	_assembly_point.position = Vector3(-0.05, -0.12, 1.75)
	add_child(_assembly_point)

	_pickup_point = Marker3D.new()
	_pickup_point.name = "PickupPoint"
	_pickup_point.position = Vector3(0.92, -0.12, 1.75)
	add_child(_pickup_point)

	# Clear floor markers at each standing spot (neatly separated, non-overlapping zones)
	_bread_ring = MeshInstance3D.new()
	_bread_ring.name = "BreadDropoffRing"
	_bread_ring.mesh = LoopMeshes.build_floor_ring_mesh(0.40, LoopMeshes.COL_BREAD_EDGE, LoopMeshes.COL_BREAD_TOP)
	_bread_ring.position = Vector3(-1.10, -0.092, 1.75)
	_bread_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bread_ring)

	_asm_ring = MeshInstance3D.new()
	_asm_ring.name = "AssemblyRing"
	_asm_ring.mesh = LoopMeshes.build_floor_ring_mesh(0.38, LoopMeshes.COL_COPPER, LoopMeshes.COL_CART_CREAM)
	_asm_ring.position = Vector3(-0.05, -0.092, 1.75)
	_asm_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_asm_ring)

	_tray_ring = MeshInstance3D.new()
	_tray_ring.name = "OutputTrayRing"
	_tray_ring.mesh = LoopMeshes.build_floor_ring_mesh(0.40, LoopMeshes.COL_CART_TEAL, LoopMeshes.COL_GOLD)
	_tray_ring.position = Vector3(0.92, -0.092, 1.75)
	_tray_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tray_ring)

	# Dedicated Cook Spot BEHIND the cart (world (-1.6, 0.0, -6.80) at stage 1)
	_cook_point = Marker3D.new()
	_cook_point.name = "CookPoint"
	_cook_point.position = Vector3(0.0, -0.12, -1.20)
	add_child(_cook_point)

	_cook_ring = MeshInstance3D.new()
	_cook_ring.name = "CookRing"
	_cook_ring.mesh = LoopMeshes.build_floor_ring_mesh(0.48, LoopMeshes.COL_COPPER, LoopMeshes.COL_GOLD)
	_cook_ring.position = Vector3(0.0, -0.092, -1.20)
	_cook_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cook_ring)

	var cook_st := LoopMeshes.begin_surface()
	LoopMeshes.add_cyl(cook_st, 0.19, 0.15, 0.045, 10, LoopMeshes.COL_COPPER_DARK, Vector3(0.0, 0.022, 0.0))
	LoopMeshes.add_cyl(cook_st, 0.16, 0.16, 0.015, 10, LoopMeshes.COL_GOLD, Vector3(0.0, 0.048, 0.0))
	LoopMeshes.add_box(cook_st, Vector3(0.045, 0.032, 0.22), LoopMeshes.COL_WOOD_DARK, Vector3(0.0, 0.042, 0.24), Vector3(-0.18, 0.0, 0.0))
	_cook_accent = MeshInstance3D.new()
	_cook_accent.name = "CookSpotAccent"
	_cook_accent.mesh = LoopMeshes.finish_surface(cook_st, LoopMeshes.get_matte_material())
	_cook_accent.position = Vector3(0.0, 0.26, -1.20)
	_cook_accent.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cook_accent)

	# Interactive Copper Qidra on rear-left of cart top
	_qidra_root = Node3D.new()
	_qidra_root.name = "Qidra"
	_qidra_root.position = Vector3(-0.70, 1.30, -0.22)
	add_child(_qidra_root)

	var body := MeshInstance3D.new()
	body.name = "QidraBody"
	body.mesh = LoopMeshes.build_qidra_body_mesh(0.95)
	_qidra_root.add_child(body)

	_qidra_lid = MeshInstance3D.new()
	_qidra_lid.name = "QidraLid"
	_qidra_lid.mesh = LoopMeshes.build_qidra_lid_mesh(0.95)
	_qidra_root.add_child(_qidra_lid)

	# Pooled steam puffs (3 spheres, zero per-frame allocations)
	var steam_st := LoopMeshes.begin_surface()
	LoopMeshes.add_sph(steam_st, 0.10, 6, LoopMeshes.COL_STEAM, Vector3.ZERO)
	var steam_mesh := LoopMeshes.finish_surface(steam_st, LoopMeshes.get_matte_material())
	for i in 3:
		var puff := MeshInstance3D.new()
		puff.name = "SteamPuff%d" % i
		puff.mesh = steam_mesh
		puff.visible = false
		_qidra_root.add_child(puff)
		_steam_puffs.append(puff)

	# 1. Bread Drop-off wooden board on left-front of cart top
	_bread_board_root = Node3D.new()
	_bread_board_root.name = "BreadDropoffBoard"
	_bread_board_root.position = Vector3(-1.02, 1.31, 0.30)
	add_child(_bread_board_root)

	var bb_st := LoopMeshes.begin_surface()
	LoopMeshes.add_box(bb_st, Vector3(0.68, 0.04, 0.52), LoopMeshes.COL_WOOD, Vector3(0, 0.02, 0))
	LoopMeshes.add_box(bb_st, Vector3(0.72, 0.06, 0.04), LoopMeshes.COL_BREAD_EDGE, Vector3(0, 0.03, 0.26))
	LoopMeshes.add_box(bb_st, Vector3(0.72, 0.06, 0.04), LoopMeshes.COL_BREAD_EDGE, Vector3(0, 0.03, -0.26))
	var bb_mi := MeshInstance3D.new()
	bb_mi.name = "BreadBoardBase"
	bb_mi.mesh = LoopMeshes.finish_surface(bb_st, LoopMeshes.get_matte_material())
	_bread_board_root.add_child(bb_mi)

	var bread_mesh := LoopMeshes.build_bread_mesh(0.68)
	for i in MAX_BREAD_BUFFER:
		var bm := MeshInstance3D.new()
		bm.name = "DropBread%d" % i
		bm.mesh = bread_mesh
		var col := i / 6
		var row := i % 6
		var bx := -0.15 if col == 0 else 0.15
		bm.position = Vector3(bx, 0.04 + float(row) * BREAD_LAYER_H, 0.0)
		bm.rotation.y = float(i) * 0.5
		bm.visible = false
		_bread_board_root.add_child(bm)
		_bread_meshes.append(bm)

	# 2. Taameya assembly prep tray in center-front of cart top
	_taameya_board_root = Node3D.new()
	_taameya_board_root.name = "TaameyaPrepBoard"
	_taameya_board_root.position = Vector3(-0.14, 1.31, 0.30)
	add_child(_taameya_board_root)

	var tb_st := LoopMeshes.begin_surface()
	LoopMeshes.add_box(tb_st, Vector3(0.62, 0.04, 0.50), LoopMeshes.COL_STEEL, Vector3(0, 0.02, 0))
	LoopMeshes.add_box(tb_st, Vector3(0.66, 0.06, 0.04), LoopMeshes.COL_CART_TEAL, Vector3(0, 0.03, 0.25))
	LoopMeshes.add_box(tb_st, Vector3(0.66, 0.06, 0.04), LoopMeshes.COL_CART_TEAL, Vector3(0, 0.03, -0.25))
	var tb_mi := MeshInstance3D.new()
	tb_mi.name = "TaameyaBoardBase"
	tb_mi.mesh = LoopMeshes.finish_surface(tb_st, LoopMeshes.get_matte_material())
	_taameya_board_root.add_child(tb_mi)

	var taameya_mesh := LoopMeshes.build_taameya_mesh(0.68)
	for i in MAX_TAAMEYA_BUFFER:
		var tm := MeshInstance3D.new()
		tm.name = "PrepTaameya%d" % i
		tm.mesh = taameya_mesh
		var col := i / 6
		var row := i % 6
		var tx := -0.14 if col == 0 else 0.14
		tm.position = Vector3(tx, 0.04 + float(row) * TAAMEYA_LAYER_H, 0.0)
		tm.rotation.y = float(i) * 0.7
		tm.visible = false
		_taameya_board_root.add_child(tm)
		_taameya_meshes.append(tm)

	# 3. Sandwich Output Tray on right-front of cart top
	_tray_root = Node3D.new()
	_tray_root.name = "OutputTray"
	_tray_root.position = Vector3(0.74, 1.31, 0.28)
	add_child(_tray_root)

	var tray_st := LoopMeshes.begin_surface()
	LoopMeshes.add_box(tray_st, Vector3(0.84, 0.035, 0.56), LoopMeshes.COL_WOOD, Vector3(0, 0.0175, 0))
	LoopMeshes.add_box(tray_st, Vector3(0.88, 0.055, 0.04), LoopMeshes.COL_WOOD_DARK, Vector3(0, 0.03, 0.28))
	LoopMeshes.add_box(tray_st, Vector3(0.88, 0.055, 0.04), LoopMeshes.COL_WOOD_DARK, Vector3(0, 0.03, -0.28))
	LoopMeshes.add_box(tray_st, Vector3(0.04, 0.055, 0.56), LoopMeshes.COL_WOOD_DARK, Vector3(-0.42, 0.03, 0))
	LoopMeshes.add_box(tray_st, Vector3(0.04, 0.055, 0.56), LoopMeshes.COL_WOOD_DARK, Vector3(0.42, 0.03, 0))
	var tray_mesh := MeshInstance3D.new()
	tray_mesh.name = "TrayBase"
	tray_mesh.mesh = LoopMeshes.finish_surface(tray_st, LoopMeshes.get_matte_material())
	_tray_root.add_child(tray_mesh)

	var sw_mesh := LoopMeshes.build_ful_sandwich_mesh(0.75)
	for i in MAX_TRAY_SANDWICHES:
		var sw := MeshInstance3D.new()
		sw.name = "TraySandwich%d" % i
		sw.mesh = sw_mesh
		var col := i / 6
		var row := i % 6
		var sx := -0.19 if col == 0 else 0.19
		var sz := sin(float(row) * 1.4) * 0.015
		sw.position = Vector3(sx, 0.035 + float(row) * SANDWICH_LAYER_H, sz)
		sw.rotation.y = float(i) * 0.55
		sw.visible = false
		_tray_root.add_child(sw)
		_tray_meshes.append(sw)


func _physics_process(delta: float) -> void:
	# Combine 1 bread + 1 taameya -> 1 finished sandwich on the output tray
	var assembling := is_assembling()
	if assembling:
		_cook_timer += delta
		var cook_time := _get_assembly_time()
		if _cook_timer >= cook_time:
			_cook_timer -= cook_time
			_bread_buffer -= 1
			_taameya_buffer -= 1
			_output_count += 1
			_refresh_all_meshes()
	else:
		_cook_timer = 0.0

	_update_cooking_fx(delta, assembling)

	var p := _get_player()
	if p == null:
		_bread_timer = 0.0
		_taameya_timer = 0.0
		_pickup_timer = 0.0
		return

	var active_zone := -1
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("is_zone_active"):
		if bool(loop_node.call("is_zone_active", "bread_dropoff")):
			active_zone = 0
		elif bool(loop_node.call("is_zone_active", "cart_assembly")):
			active_zone = 1
		elif bool(loop_node.call("is_zone_active", "output_tray")):
			active_zone = 2
	else:
		# Fallback closest-zone matching when CookingStation is tested standalone without Loop
		var b_pos := _bread_dropoff_point.global_position
		var a_pos := _assembly_point.global_position
		var pick_pos := _pickup_point.global_position

		var d_bread_sq := _dist_xz_sq(p.global_position, b_pos)
		var d_asm_sq := _dist_xz_sq(p.global_position, a_pos)
		var d_pick_sq := _dist_xz_sq(p.global_position, pick_pos)

		var best_sq := INF
		if d_bread_sq <= bread_dropoff_radius * bread_dropoff_radius and d_bread_sq < best_sq:
			best_sq = d_bread_sq
			active_zone = 0
		if d_asm_sq <= assembly_radius * assembly_radius and d_asm_sq < best_sq:
			best_sq = d_asm_sq
			active_zone = 1
		if d_pick_sq <= pickup_radius * pickup_radius and d_pick_sq < best_sq:
			best_sq = d_pick_sq
			active_zone = 2

	# 1. Bread Drop-off Spot
	var eff_xfer := _get_transfer_interval()
	if active_zone == 0 and _bread_buffer < _get_max_bread():
		_bread_timer -= delta
		if _bread_timer <= 0.0:
			_bread_timer = eff_xfer
			_try_deposit_bread(p)
	else:
		_bread_timer = 0.0

	# 2. Cart Assembly Spot (deposit taameya)
	if active_zone == 1 and _taameya_buffer < _get_max_taameya():
		_taameya_timer -= delta
		if _taameya_timer <= 0.0:
			_taameya_timer = eff_xfer
			_try_deposit_taameya(p)
	else:
		_taameya_timer = 0.0

	# 3. Sandwich Output Tray (pickup sandwiches)
	if active_zone == 2 and _output_count > 0:
		_pickup_timer -= delta
		if _pickup_timer <= 0.0:
			_pickup_timer = eff_xfer
			_try_pickup_sandwich(p)
	else:
		_pickup_timer = 0.0


func get_bread_buffer() -> int:
	return _bread_buffer


func get_taameya_buffer() -> int:
	return _taameya_buffer


func get_output_count() -> int:
	return _output_count


func has_ingredients_to_cook() -> bool:
	return _bread_buffer > 0 and _taameya_buffer > 0 and _output_count < _get_max_tray()


func is_assembling() -> bool:
	return has_ingredients_to_cook() and can_cook_now()


func get_cook_spot() -> Vector3:
	return _cook_point.global_position if _cook_point != null else global_position + Vector3(0.0, -0.12, -1.20)


func set_cook_helper_present(present: bool) -> void:
	_cook_helper_present = present


func is_cook_helper_present() -> bool:
	return _cook_helper_present


func is_player_behind_cart() -> bool:
	var p := _get_player()
	if p == null:
		return false
	if p.global_position.z >= global_position.z - 0.45:
		return false
	var c_pos := get_cook_spot()
	return _dist_xz_sq(p.global_position, c_pos) <= cook_radius * cook_radius


func can_cook_now() -> bool:
	return _cook_helper_present or is_player_behind_cart()


func clear_all_food() -> void:
	_bread_buffer = 0
	_taameya_buffer = 0
	_output_count = 0
	_cook_timer = 0.0
	_cook_helper_present = false
	_refresh_all_meshes()


func deposit_extra_item_from_conveyor(kind: String, n: int) -> int:
	if n <= 0:
		return 0
	match kind:
		"bread":
			return deposit_bread_from_helper(n)
		"taameya":
			return deposit_taameya_from_helper(n)
		"sandwich":
			var space := maxi(0, _get_max_tray() - _output_count)
			var added := mini(n, space)
			if added > 0:
				_output_count += added
				_refresh_all_meshes()
			return added
	return 0


func get_bread_dropoff_spot() -> Vector3:
	return _bread_dropoff_point.global_position if _bread_dropoff_point != null else global_position


func get_assembly_spot() -> Vector3:
	return _assembly_point.global_position if _assembly_point != null else global_position


func get_output_tray_spot() -> Vector3:
	return _pickup_point.global_position if _pickup_point != null else global_position


func is_bread_buffer_full() -> bool:
	return _bread_buffer >= _get_max_bread()


func is_taameya_buffer_full() -> bool:
	return _taameya_buffer >= _get_max_taameya()


func deposit_bread_from_helper(n: int) -> int:
	if n <= 0:
		return 0
	var space := maxi(0, _get_max_bread() - _bread_buffer)
	var added := mini(n, space)
	if added > 0:
		_bread_buffer += added
		_refresh_all_meshes()
	return added


func deposit_taameya_from_helper(n: int) -> int:
	if n <= 0:
		return 0
	var space := maxi(0, _get_max_taameya() - _taameya_buffer)
	var added := mini(n, space)
	if added > 0:
		_taameya_buffer += added
		_refresh_all_meshes()
	return added


func take_sandwich_for_helper(max_n: int) -> int:
	if max_n <= 0 or _output_count <= 0:
		return 0
	var taken := mini(max_n, _output_count)
	_output_count -= taken
	_refresh_all_meshes()
	return taken


func boost_from_manager() -> bool:
	if _bread_buffer > 0 and _taameya_buffer > 0 and _output_count < _get_max_tray():
		_bread_buffer -= 1
		_taameya_buffer -= 1
		_output_count += 1
		_refresh_all_meshes()
		return true
	if _taameya_buffer < _get_max_taameya():
		_taameya_buffer += 1
		_refresh_all_meshes()
		return true
	if _bread_buffer < _get_max_bread():
		_bread_buffer += 1
		_refresh_all_meshes()
		return true
	return false


func _get_loop() -> Node:
	if _loop != null and is_instance_valid(_loop):
		return _loop
	var tree := get_tree()
	if tree != null:
		_loop = tree.get_first_node_in_group("loop")
	return _loop


func _update_cooking_fx(delta: float, active: bool) -> void:
	if _cook_accent != null:
		var ready_no_helper := has_ingredients_to_cook() and not _cook_helper_present
		_cook_accent.visible = not _cook_helper_present
		if _cook_accent.visible:
			_cook_accent_phase += delta * (6.5 if ready_no_helper else 2.4)
			_cook_accent.position.y = 0.24 + sin(_cook_accent_phase) * (0.08 if ready_no_helper else 0.025)
			_cook_accent.rotation.y += delta * (2.6 if ready_no_helper else 0.8)

	if active:
		_simmer_time += delta * 12.0
		_qidra_lid.position.y = absf(sin(_simmer_time)) * 0.025
		_qidra_lid.rotation.z = sin(_simmer_time * 0.7) * 0.04
		for i in _steam_puffs.size():
			var t := fmod(_steam_phases[i] + delta * 0.85, 1.0)
			_steam_phases[i] = t
			var puff := _steam_puffs[i]
			puff.visible = true
			var angle := float(i) * 2.1 + _simmer_time * 0.15
			puff.position = Vector3(cos(angle) * 0.10 * t, 1.02 + t * 0.55, sin(angle) * 0.10 * t)
			var s := (0.45 + t * 0.75) * (1.0 - t * 0.65)
			puff.scale = Vector3.ONE * s
	else:
		if _qidra_lid.position.y != 0.0:
			_qidra_lid.position.y = 0.0
			_qidra_lid.rotation.z = 0.0
		for puff in _steam_puffs:
			if puff.visible:
				puff.visible = false


func _try_deposit_bread(p: Node3D) -> void:
	if p.has_method("remove_from_stack"):
		var removed: int = int(p.call("remove_from_stack", "bread", 1))
		if removed > 0:
			_bread_buffer += removed
			_refresh_all_meshes()


func _try_deposit_taameya(p: Node3D) -> void:
	if p.has_method("remove_from_stack"):
		var removed: int = int(p.call("remove_from_stack", "taameya", 1))
		if removed > 0:
			_taameya_buffer += removed
			_refresh_all_meshes()


func _try_pickup_sandwich(p: Node3D) -> void:
	if _output_count <= 0:
		return
	if p.has_method("add_to_stack"):
		var added: int = int(p.call("add_to_stack", "sandwich", 1))
		if added > 0:
			_output_count -= added
			_refresh_all_meshes()


func _refresh_all_meshes() -> void:
	for i in _bread_meshes.size():
		_bread_meshes[i].visible = i < _bread_buffer
	for i in _taameya_meshes.size():
		_taameya_meshes[i].visible = i < _taameya_buffer
	for i in _tray_meshes.size():
		_tray_meshes[i].visible = i < _output_count


func _get_game() -> Node:
	if _game != null and is_instance_valid(_game):
		return _game
	_game = get_node_or_null("/root/Game")
	return _game


func _get_assembly_time() -> float:
	var game := _get_game()
	if game != null:
		var val: Variant = game.get("assembly_time")
		if val != null:
			return maxf(0.15, float(val))
	return 0.85


func _get_transfer_interval() -> float:
	var game := _get_game()
	if game != null:
		var tp: Variant = game.get("tool_power")
		if tp != null and float(tp) > 1.0:
			return maxf(0.05, transfer_interval / sqrt(float(tp)))
	return transfer_interval


func _get_max_bread() -> int:
	var game := _get_game()
	if game != null:
		var val: Variant = game.get("assembly_max_bread")
		if val != null:
			return maxi(1, int(val))
	return MAX_BREAD_BUFFER


func _get_max_taameya() -> int:
	var game := _get_game()
	if game != null:
		var val: Variant = game.get("assembly_max_taameya")
		if val != null:
			return maxi(1, int(val))
	return MAX_TAAMEYA_BUFFER


func _get_max_tray() -> int:
	var game := _get_game()
	if game != null:
		var val: Variant = game.get("assembly_max_tray")
		if val != null:
			return maxi(1, int(val))
	return MAX_TRAY_SANDWICHES


static func _dist_xz_sq(a: Vector3, b: Vector3) -> float:
	var dx := a.x - b.x
	var dz := a.z - b.z
	return dx * dx + dz * dz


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
