extends CharacterBody3D

signal stack_changed(kind: String, count: int, capacity: int)

const KIND_BREAD: String = "bread"
const KIND_TAAMEYA: String = "taameya"
const KIND_SANDWICH: String = "sandwich"
const KIND_POTATO: String = "potato"
const KIND_EGG: String = "egg"
const KIND_PICKLES: String = "pickles"
const KIND_PLATTER: String = "platter"

const STACK_KINDS: Array[String] = [
	KIND_BREAD,
	KIND_TAAMEYA,
	KIND_SANDWICH,
	KIND_POTATO,
	KIND_EGG,
	KIND_PICKLES,
	KIND_PLATTER,
]

const KIND_INDEX: Dictionary = {
	KIND_BREAD: 0,
	KIND_TAAMEYA: 1,
	KIND_SANDWICH: 2,
	KIND_POTATO: 3,
	KIND_EGG: 4,
	KIND_PICKLES: 5,
	KIND_PLATTER: 6,
}

const DEFAULT_SPEED: float = 4.2
const DEFAULT_CAPACITY: int = 10
const CAMERA_AZIMUTH_DEG: float = 22.0

const ACCEL_RATE: float = 18.0
const DECEL_RATE: float = 22.0
const TURN_RATE: float = 14.0
const GRAVITY: float = 18.0

const BREAD_LAYER_HEIGHT: float = 0.095
const TAAMEYA_LAYER_HEIGHT: float = 0.115
const SANDWICH_LAYER_HEIGHT: float = 0.19
const POTATO_LAYER_HEIGHT: float = 0.16
const EGG_LAYER_HEIGHT: float = 0.13
const PICKLES_LAYER_HEIGHT: float = 0.14
const PLATTER_LAYER_HEIGHT: float = 0.21
const TRAY_TOP_Y: float = 0.05
const INITIAL_MULTIMESH_POOL: int = 32
const NEW_ITEM_MULTIMESH_POOL: int = 24

const DEFAULT_STAGE_BOUNDS := Rect2(-6.3, -7.2, 12.6, 13.4)
const DEFAULT_SPAWN_POS := Vector3(-0.3, 0.0, -1.6)

const SWAY_ACCEL_GAIN: float = 0.018
const SWAY_VEL_GAIN: float = 0.022
const SWAY_STIFFNESS: float = 115.0
const SWAY_DAMPING: float = 11.5
const SWAY_MAX_ANGLE: float = 0.42

const DEFAULT_CHAR_ID: String = "moallem"
const DEFAULT_SKIN_ID: String = "warm"
const DEFAULT_OUTFIT_ID: String = "classic"

const SKIN_PALETTE: Dictionary = {
	"light": {"skin": Color("#DFB08A"), "nose": Color("#C2906A")},
	"warm": {"skin": Color("#B97E52"), "nose": Color("#A86E46")},
	"bronze": {"skin": Color("#98613C"), "nose": Color("#7E4D2D")},
	"deep": {"skin": Color("#6F4429"), "nose": Color("#58331D")},
}

const OUTFIT_PALETTE: Dictionary = {
	"classic": {"main": Color("#EFE8D8"), "apron": Color("#2C4A6E"), "trim": Color("#203754")},
	"emerald": {"main": Color("#D1FAE5"), "apron": Color("#065F46"), "trim": Color("#E0B23A")},
	"royal": {"main": Color("#EEF4F7"), "apron": Color("#1E3A8A"), "trim": Color("#FDE047")},
	"crimson": {"main": Color("#F2EFE6"), "apron": Color("#881337"), "trim": Color("#FDE68A")},
	"teal_cairo": {"main": Color("#EFE2C4"), "apron": Color("#2E7A74"), "trim": Color("#E0B23A")},
	"royal_gold": {"main": Color("#1F4F4C"), "apron": Color("#E0B23A"), "trim": Color("#F4E8CC")},
	"street_red": {"main": Color("#F2EFE6"), "apron": Color("#B8402F"), "trim": Color("#7E261A")},
	"alex_blue": {"main": Color("#EEF4F7"), "apron": Color("#2B629B"), "trim": Color("#E0B23A")},
}

const CHAR_VISUAL_MAP: Dictionary = {
	"moallem": "moallem",
	"ostaz": "shab",
	"shatra": "hagga",
	"chef": "usta",
	"shab": "shab",
	"hagga": "hagga",
	"usta": "usta",
}

@onready var _visual: Node3D = $Visual
@onready var _body: Node3D = $Visual/Body
@onready var _arm_l: Node3D = $Visual/Body/ArmL
@onready var _arm_r: Node3D = $Visual/Body/ArmR
@onready var _leg_l: Node3D = $Visual/LegL
@onready var _leg_r: Node3D = $Visual/LegR
@onready var _stack_anchor: Marker3D = $StackAnchor
@onready var _stack_tray: MeshInstance3D = $StackAnchor/StackTray
@onready var _bread_multimesh_node: MultiMeshInstance3D = $StackAnchor/StackBreadMultiMesh
@onready var _taameya_multimesh_node: MultiMeshInstance3D = $StackAnchor/StackTaameyaMultiMesh
@onready var _sandwich_multimesh_node: MultiMeshInstance3D = $StackAnchor/StackSandwichMultiMesh

var _game: Node = null
var _joystick: Node = null
var _shared_material: StandardMaterial3D = null

var _stack_items: Array[String] = []
var _stack_kind_ids: PackedInt32Array = PackedInt32Array()
var _kind_counts: Dictionary = {
	KIND_BREAD: 0,
	KIND_TAAMEYA: 0,
	KIND_SANDWICH: 0,
	KIND_POTATO: 0,
	KIND_EGG: 0,
	KIND_PICKLES: 0,
	KIND_PLATTER: 0,
}
var _kind_multimeshes: Array[MultiMesh] = []
var _kind_write_cursor: PackedInt32Array = PackedInt32Array()
var _kind_heights: PackedFloat32Array = PackedFloat32Array([
	BREAD_LAYER_HEIGHT,
	TAAMEYA_LAYER_HEIGHT,
	SANDWICH_LAYER_HEIGHT,
	POTATO_LAYER_HEIGHT,
	EGG_LAYER_HEIGHT,
	PICKLES_LAYER_HEIGHT,
	PLATTER_LAYER_HEIGHT,
])

var _tool_prop: MeshInstance3D = null
var _tool_tier: int = -1
var _tool_meshes: Array[ArrayMesh] = []

var _walk_phase: float = 0.0
var _prev_velocity: Vector3 = Vector3.ZERO
var _sway_rot: Vector2 = Vector2.ZERO
var _sway_vel: Vector2 = Vector2.ZERO
var _was_swaying: bool = false
var _stack_transforms_dirty: bool = false

var _current_char_id: String = DEFAULT_CHAR_ID
var _current_skin_id: String = DEFAULT_SKIN_ID
var _current_outfit_id: String = DEFAULT_OUTFIT_ID


func _ready() -> void:
	if not is_in_group("player"):
		add_to_group("player")

	_shared_material = StandardMaterial3D.new()
	_shared_material.roughness = 0.9
	_shared_material.metallic = 0.0
	_shared_material.vertex_color_use_as_albedo = true
	_shared_material.vertex_color_is_srgb = true

	_bake_single_mesh_instance(_stack_tray)
	_setup_tool_prop()
	_setup_stack_multimeshes()

	_game = get_node_or_null("/root/Game")
	var init_char: String = DEFAULT_CHAR_ID
	var init_skin: String = DEFAULT_SKIN_ID
	var init_outfit: String = DEFAULT_OUTFIT_ID
	if _game != null:
		if _game.has_signal("upgrade_changed"):
			_game.connect("upgrade_changed", Callable(self, "_on_upgrade_changed"))
		if _game.has_signal("stage_changed"):
			_game.connect("stage_changed", Callable(self, "_on_stage_changed"))
		if _game.has_signal("character_customized"):
			_game.connect("character_customized", Callable(self, "_on_character_customized"))
		if _game.has_signal("prestige_completed"):
			_game.connect("prestige_completed", Callable(self, "_on_prestige_completed"))
		if _game.has_signal("game_reset"):
			_game.connect("game_reset", Callable(self, "_on_game_reset"))
		if _game.has_signal("game_loaded"):
			_game.connect("game_loaded", Callable(self, "_on_game_loaded"))

		var c_val: Variant = _game.get("player_character")
		if c_val is String and not (c_val as String).is_empty():
			init_char = c_val as String
		var s_val: Variant = _game.get("player_skin")
		if s_val is String and not (s_val as String).is_empty():
			init_skin = s_val as String
		var o_val: Variant = _game.get("player_outfit")
		if o_val is String and not (o_val as String).is_empty():
			init_outfit = o_val as String

	apply_character_appearance(init_char, init_skin, init_outfit)
	_update_tool_visual()
	_refresh_stack_visuals()


func _physics_process(delta: float) -> void:
	var input_vec: Vector2 = _read_move_input()
	var move_dir: Vector3 = _to_camera_relative_dir(input_vec)
	var speed: float = _get_player_speed()

	var target_vx: float = move_dir.x * speed
	var target_vz: float = move_dir.z * speed
	var rate: float = ACCEL_RATE if input_vec.length_squared() > 0.001 else DECEL_RATE
	var blend: float = 1.0 - exp(-rate * delta)

	velocity.x = lerpf(velocity.x, target_vx, blend)
	velocity.z = lerpf(velocity.z, target_vz, blend)

	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	else:
		velocity.y = 0.0

	var horiz_before_x: float = velocity.x
	var horiz_before_z: float = velocity.z
	move_and_slide()

	if global_position.y < 0.0:
		global_position.y = 0.0
		velocity.y = 0.0

	if move_dir.length_squared() > 0.001:
		var target_yaw: float = atan2(move_dir.x, move_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, 1.0 - exp(-TURN_RATE * delta))

	var actual_horiz_vel := Vector3(velocity.x, 0.0, velocity.z)
	if Vector2(horiz_before_x, horiz_before_z).length_squared() < 0.0001:
		actual_horiz_vel = Vector3.ZERO

	_update_walk_animation(actual_horiz_vel.length(), speed, delta)
	_update_stack_sway(actual_horiz_vel, delta)
	_prev_velocity = actual_horiz_vel


func get_stack_count(kind: String = "") -> int:
	if kind == "":
		return _stack_items.size()
	return int(_kind_counts.get(kind, 0))


func add_to_stack(kind: String, n: int, allow_overflow: bool = false) -> int:
	if n <= 0 or not KIND_INDEX.has(kind):
		return 0

	var cap: int = get_carry_capacity()
	var added: int = n
	if not allow_overflow:
		var space: int = maxi(0, cap - _stack_items.size())
		added = mini(n, space)
	if added <= 0:
		return 0

	var k_idx: int = int(KIND_INDEX[kind])
	for _i in range(added):
		_stack_items.append(kind)
		_stack_kind_ids.append(k_idx)
	_add_kind_count(kind, added)
	_refresh_stack_visuals()
	_emit_stack_changed(cap)
	return added


func remove_from_stack(kind: String, n: int) -> int:
	if n <= 0 or _stack_items.is_empty():
		return 0

	var removed: int = 0
	if kind == "":
		removed = mini(n, _stack_items.size())
		for _i in range(removed):
			var popped: String = _stack_items.pop_back()
			_stack_kind_ids.remove_at(_stack_kind_ids.size() - 1)
			_add_kind_count(popped, -1)
	else:
		if not KIND_INDEX.has(kind) or get_stack_count(kind) <= 0:
			return 0
		var idx: int = _stack_items.size() - 1
		while idx >= 0 and removed < n:
			if _stack_items[idx] == kind:
				_stack_items.remove_at(idx)
				_stack_kind_ids.remove_at(idx)
				_add_kind_count(kind, -1)
				removed += 1
			idx -= 1

	if removed > 0:
		_refresh_stack_visuals()
		_emit_stack_changed(get_carry_capacity())
	return removed


func clear_stack() -> int:
	var n: int = _stack_items.size()
	if n == 0:
		return 0
	_stack_items.clear()
	_stack_kind_ids.clear()
	for k in STACK_KINDS:
		_kind_counts[k] = 0
	_refresh_stack_visuals()
	_emit_stack_changed(get_carry_capacity())
	return n


func get_carry_kind() -> String:
	if _stack_items.is_empty():
		return ""
	var kinds: int = 0
	var last_kind: String = ""
	for k in STACK_KINDS:
		if int(_kind_counts.get(k, 0)) > 0:
			kinds += 1
			last_kind = k
	return last_kind if kinds == 1 else "mixed"


func get_carry_capacity() -> int:
	if _game != null:
		var val: Variant = _game.get("carry_capacity")
		if val != null:
			return maxi(1, int(val))
	return DEFAULT_CAPACITY


func is_over_capacity() -> bool:
	return _stack_items.size() > get_carry_capacity()


func get_stack_top_global_position() -> Vector3:
	var local_y: float = TRAY_TOP_Y
	for i in range(_stack_kind_ids.size()):
		local_y += _kind_heights[_stack_kind_ids[i]]
	return _stack_anchor.to_global(Vector3(0.0, local_y, 0.0))


func reset_for_stage(spawn_pos: Vector3, clear_items: bool = false) -> void:
	global_position = Vector3(spawn_pos.x, 0.0, spawn_pos.z)
	velocity = Vector3.ZERO
	_prev_velocity = Vector3.ZERO
	_sway_rot = Vector2.ZERO
	_sway_vel = Vector2.ZERO
	_was_swaying = false
	if clear_items:
		clear_stack()
	elif not _stack_items.is_empty():
		_apply_stack_transforms()
	_update_tool_visual()


func _add_kind_count(kind: String, delta_n: int) -> void:
	if _kind_counts.has(kind):
		_kind_counts[kind] = maxi(0, int(_kind_counts[kind]) + delta_n)


func _layer_height_for(kind: String) -> float:
	var k_idx: int = int(KIND_INDEX.get(kind, -1))
	if k_idx >= 0 and k_idx < _kind_heights.size():
		return _kind_heights[k_idx]
	return SANDWICH_LAYER_HEIGHT


func _get_player_speed() -> float:
	if _game != null:
		var val: Variant = _game.get("player_speed")
		if val != null:
			return maxf(0.1, float(val))
	return DEFAULT_SPEED


func _emit_stack_changed(cap: int) -> void:
	var kind_str: String = get_carry_kind()
	var total: int = _stack_items.size()
	stack_changed.emit(kind_str, total, cap)
	if _game != null and _game.has_signal("stack_changed"):
		_game.emit_signal("stack_changed", kind_str, total, cap)


func _on_upgrade_changed(id: String, _level: int) -> void:
	if id == "capacity":
		_emit_stack_changed(get_carry_capacity())
	elif id == "tool_power" or id == "":
		_update_tool_visual()


func _on_character_customized(char_id: String, skin_id: String, outfit_id: String, _display_name: String = "") -> void:
	apply_character_appearance(char_id, skin_id, outfit_id)


func _on_prestige_completed(_generation: int = 0, _multiplier: float = 1.0) -> void:
	clear_stack()


func _on_game_reset() -> void:
	clear_stack()
	velocity = Vector3.ZERO
	global_position = Vector3(-0.3, 0.0, -1.6)
	_update_tool_visual()


func _on_game_loaded() -> void:
	clear_stack()
	velocity = Vector3.ZERO
	_update_tool_visual()


func get_current_character_id() -> String:
	return _current_char_id


func get_current_skin_id() -> String:
	return _current_skin_id


func get_current_outfit_id() -> String:
	return _current_outfit_id


func apply_character_appearance(char_id: String, skin_id: String, outfit_id: String) -> void:
	var c_id: String = char_id if CHAR_VISUAL_MAP.has(char_id) else DEFAULT_CHAR_ID
	var vis_arch: String = str(CHAR_VISUAL_MAP.get(c_id, "moallem"))
	var s_id: String = skin_id if SKIN_PALETTE.has(skin_id) else DEFAULT_SKIN_ID
	var o_id: String = outfit_id if OUTFIT_PALETTE.has(outfit_id) else DEFAULT_OUTFIT_ID

	_current_char_id = c_id
	_current_skin_id = s_id
	_current_outfit_id = o_id

	var skin_cfg: Dictionary = SKIN_PALETTE[s_id]
	var outfit_cfg: Dictionary = OUTFIT_PALETTE[o_id]
	var skin_col: Color = skin_cfg["skin"]
	var nose_col: Color = skin_cfg["nose"]
	var main_col: Color = outfit_cfg["main"]
	var apron_col: Color = outfit_cfg["apron"]
	var trim_col: Color = outfit_cfg["trim"]

	var build_scale: float = 1.0
	match vis_arch:
		"shab":
			build_scale = 0.96
		"hagga":
			build_scale = 0.98
		"usta":
			build_scale = 1.05
	if _visual != null:
		_visual.scale = Vector3.ONE * build_scale

	_clear_part_meshes(_body, true)
	_clear_part_meshes(_arm_l, false)
	_clear_part_meshes(_arm_r, false)
	_clear_part_meshes(_leg_l, false)
	_clear_part_meshes(_leg_r, false)

	_build_baked_part(_body, "BodyMesh", _build_character_body_mesh(vis_arch, skin_col, nose_col, main_col, apron_col, trim_col))
	_build_baked_part(_arm_l, "ArmLMesh", _build_character_arm_mesh(vis_arch, skin_col, main_col, apron_col, trim_col))
	_build_baked_part(_arm_r, "ArmRMesh", _build_character_arm_mesh(vis_arch, skin_col, main_col, apron_col, trim_col))
	_build_baked_part(_leg_l, "LegLMesh", _build_character_leg_mesh(vis_arch, skin_col, main_col, trim_col))
	_build_baked_part(_leg_r, "LegRMesh", _build_character_leg_mesh(vis_arch, skin_col, main_col, trim_col))


func _on_stage_changed(stage_number: int, _stage_name: String = "", _is_transformation: bool = false) -> void:
	_update_tool_visual()
	var layout: Dictionary = _get_stage_layout(stage_number)
	if not layout.is_empty() and layout.has("player_spawn") and layout["player_spawn"] is Vector3:
		reset_for_stage(layout["player_spawn"] as Vector3, false)
		return
	var bounds: Rect2 = _extract_stage_bounds(layout)
	var pos_xz := Vector2(global_position.x, global_position.z)
	if not bounds.has_point(pos_xz):
		var clamped_x: float = clampf(global_position.x, bounds.position.x, bounds.end.x)
		var clamped_z: float = clampf(global_position.z, bounds.position.y, bounds.end.y)
		global_position = Vector3(clamped_x, 0.0, clamped_z)
		velocity = Vector3.ZERO
		_prev_velocity = Vector3.ZERO
	else:
		global_position.y = 0.0
		velocity.y = 0.0


func _get_stage_layout(stage_num: int) -> Dictionary:
	var sl_node: Node = get_node_or_null("/root/StageLayouts")
	if sl_node != null and sl_node.has_method("get_layout"):
		var node_res: Variant = sl_node.call("get_layout", stage_num)
		if node_res is Dictionary:
			return node_res as Dictionary

	var sl_path := "res://scripts/world/stage_layouts.gd"
	if not ResourceLoader.exists(sl_path):
		for cls_info in ProjectSettings.get_global_class_list():
			if str(cls_info.get("class", "")) == "StageLayouts":
				sl_path = str(cls_info.get("path", ""))
				break

	if sl_path != "" and ResourceLoader.exists(sl_path):
		var sl_res: Variant = load(sl_path)
		if sl_res != null and sl_res.has_method("get_layout"):
			var res: Variant = sl_res.call("get_layout", stage_num)
			if res is Dictionary:
				return res as Dictionary
	return {}


func _extract_stage_bounds(layout: Dictionary) -> Rect2:
	if layout.is_empty():
		return DEFAULT_STAGE_BOUNDS
	for key in ["bounds", "play_bounds", "floor_bounds"]:
		if layout.has(key):
			var val: Variant = layout[key]
			if val is Rect2:
				return val as Rect2
			if val is Dictionary:
				var d: Dictionary = val as Dictionary
				var min_x: float = float(d.get("min_x", d.get("x_min", DEFAULT_STAGE_BOUNDS.position.x)))
				var max_x: float = float(d.get("max_x", d.get("x_max", DEFAULT_STAGE_BOUNDS.end.x)))
				var min_z: float = float(d.get("min_z", d.get("z_min", DEFAULT_STAGE_BOUNDS.position.y)))
				var max_z: float = float(d.get("max_z", d.get("z_max", DEFAULT_STAGE_BOUNDS.end.y)))
				return Rect2(min_x, min_z, maxf(1.0, max_x - min_x), maxf(1.0, max_z - min_z))
	if layout.has("min_x") and layout.has("max_x") and layout.has("min_z") and layout.has("max_z"):
		var min_x: float = float(layout["min_x"])
		var max_x: float = float(layout["max_x"])
		var min_z: float = float(layout["min_z"])
		var max_z: float = float(layout["max_z"])
		return Rect2(min_x, min_z, maxf(1.0, max_x - min_x), maxf(1.0, max_z - min_z))
	return DEFAULT_STAGE_BOUNDS


func _read_move_input() -> Vector2:
	if _joystick == null or not is_instance_valid(_joystick):
		_joystick = get_tree().get_first_node_in_group("joystick")

	if _joystick != null and _joystick.has_method("get_vector"):
		var raw_vec: Variant = _joystick.call("get_vector")
		if raw_vec is Vector2:
			var jv: Vector2 = raw_vec as Vector2
			if jv.length_squared() > 0.001:
				return jv.limit_length(1.0)

	var kb := Vector2.ZERO
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		kb.x += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		kb.x -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		kb.y += 1.0
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		kb.y -= 1.0
	if kb.length_squared() > 1.0:
		kb = kb.normalized()
	return kb


func _to_camera_relative_dir(input_vec: Vector2) -> Vector3:
	if input_vec.length_squared() <= 0.0001:
		return Vector3.ZERO

	var cam_right: Vector3
	var cam_forward: Vector3
	var cam: Camera3D = get_viewport().get_camera_3d()
	if cam != null:
		var basis: Basis = cam.global_basis
		cam_right = Vector3(basis.x.x, 0.0, basis.x.z)
		cam_forward = Vector3(-basis.z.x, 0.0, -basis.z.z)
		if cam_right.length_squared() > 0.0001 and cam_forward.length_squared() > 0.0001:
			cam_right = cam_right.normalized()
			cam_forward = cam_forward.normalized()
		else:
			var az: float = deg_to_rad(CAMERA_AZIMUTH_DEG)
			cam_right = Vector3(cos(az), 0.0, -sin(az))
			cam_forward = Vector3(-sin(az), 0.0, -cos(az))
	else:
		var az: float = deg_to_rad(CAMERA_AZIMUTH_DEG)
		cam_right = Vector3(cos(az), 0.0, -sin(az))
		cam_forward = Vector3(-sin(az), 0.0, -cos(az))

	var dir: Vector3 = cam_right * input_vec.x + cam_forward * (-input_vec.y)
	var len_sq: float = dir.length_squared()
	if len_sq > 1.0:
		dir /= sqrt(len_sq)
	return dir


func _update_walk_animation(horiz_speed: float, max_speed: float, delta: float) -> void:
	var speed_ratio: float = clampf(horiz_speed / maxf(0.1, max_speed), 0.0, 1.0)
	if horiz_speed > 0.12:
		_walk_phase += delta * horiz_speed * 3.4
		var swing: float = sin(_walk_phase) * 0.55 * speed_ratio
		_leg_l.rotation.x = swing
		_leg_r.rotation.x = -swing
		_arm_l.rotation.x = -swing * 0.75
		_arm_r.rotation.x = swing * 0.75
		_body.position.y = 0.62 + absf(sin(_walk_phase)) * 0.045 * speed_ratio
		_body.rotation.z = cos(_walk_phase) * 0.03 * speed_ratio
	else:
		var settle: float = 1.0 - exp(-12.0 * delta)
		_leg_l.rotation.x = lerpf(_leg_l.rotation.x, 0.0, settle)
		_leg_r.rotation.x = lerpf(_leg_r.rotation.x, 0.0, settle)
		_arm_l.rotation.x = lerpf(_arm_l.rotation.x, 0.0, settle)
		_arm_r.rotation.x = lerpf(_arm_r.rotation.x, 0.0, settle)
		_body.position.y = lerpf(_body.position.y, 0.62, settle)
		_body.rotation.z = lerpf(_body.rotation.z, 0.0, settle)


func _update_stack_sway(horiz_vel: Vector3, delta: float) -> void:
	if _stack_items.is_empty():
		_sway_rot = Vector2.ZERO
		_sway_vel = Vector2.ZERO
		return

	var inv_delta: float = 1.0 / maxf(delta, 0.0001)
	var world_accel: Vector3 = (horiz_vel - _prev_velocity) * inv_delta
	var inv_basis: Basis = global_basis.inverse()
	var local_accel: Vector3 = inv_basis * world_accel
	var local_vel: Vector3 = inv_basis * horiz_vel

	var target_rx: float = clampf(-local_accel.z * SWAY_ACCEL_GAIN - local_vel.z * SWAY_VEL_GAIN, -0.35, 0.35)
	var target_rz: float = clampf(local_accel.x * SWAY_ACCEL_GAIN + local_vel.x * SWAY_VEL_GAIN, -0.35, 0.35)

	var force_x: float = (target_rx - _sway_rot.x) * SWAY_STIFFNESS - _sway_vel.x * SWAY_DAMPING
	var force_z: float = (target_rz - _sway_rot.y) * SWAY_STIFFNESS - _sway_vel.y * SWAY_DAMPING

	_sway_vel.x += force_x * delta
	_sway_vel.y += force_z * delta
	_sway_rot.x = clampf(_sway_rot.x + _sway_vel.x * delta, -SWAY_MAX_ANGLE, SWAY_MAX_ANGLE)
	_sway_rot.y = clampf(_sway_rot.y + _sway_vel.y * delta, -SWAY_MAX_ANGLE, SWAY_MAX_ANGLE)

	var active: bool = _stack_transforms_dirty or _sway_rot.length_squared() > 0.000004 or _sway_vel.length_squared() > 0.00004
	if active:
		_apply_stack_transforms()
		_stack_transforms_dirty = false
		_was_swaying = true
	elif _was_swaying:
		_sway_rot = Vector2.ZERO
		_sway_vel = Vector2.ZERO
		_apply_stack_transforms()
		_was_swaying = false


func _refresh_stack_visuals() -> void:
	var has_items: bool = not _stack_items.is_empty()
	_stack_tray.visible = has_items

	if not has_items:
		for mm in _kind_multimeshes:
			if mm != null:
				mm.visible_instance_count = 0
		return

	for k in range(STACK_KINDS.size()):
		var mm: MultiMesh = _kind_multimeshes[k]
		if mm == null:
			continue
		var cnt: int = int(_kind_counts.get(STACK_KINDS[k], 0))
		if cnt > mm.instance_count:
			mm.instance_count = cnt + 8
		mm.visible_instance_count = cnt

	_apply_stack_transforms()
	_stack_transforms_dirty = false


func _apply_stack_transforms() -> void:
	var total: int = _stack_kind_ids.size()
	if total <= 0:
		return

	for k in range(_kind_write_cursor.size()):
		_kind_write_cursor[k] = 0

	var count_f: float = maxf(1.0, float(total))
	var y: float = TRAY_TOP_Y

	for i in range(total):
		var k_idx: int = _stack_kind_ids[i]
		var fi: float = float(i)
		var t: float = (fi + 1.0) / count_f
		var bend_factor: float = 0.35 + 0.65 * t

		var rx: float = _sway_rot.x * bend_factor
		var rz: float = _sway_rot.y * bend_factor
		var yaw: float = fi * 0.55

		var offset_x: float = sin(fi * 1.7) * 0.015 - sin(_sway_rot.y) * y * 0.6
		var offset_z: float = cos(fi * 1.3) * 0.015 + sin(_sway_rot.x) * y * 0.6

		var tilt_basis := Basis.from_euler(Vector3(rx, 0.0, rz), EULER_ORDER_YXZ)
		var yaw_basis := Basis(Vector3.UP, yaw)
		var xf := Transform3D(tilt_basis * yaw_basis, Vector3(offset_x, y, offset_z))

		var mm: MultiMesh = _kind_multimeshes[k_idx]
		var inst_idx: int = _kind_write_cursor[k_idx]
		if mm != null and inst_idx < mm.visible_instance_count:
			mm.set_instance_transform(inst_idx, xf)
		_kind_write_cursor[k_idx] = inst_idx + 1
		y += _kind_heights[k_idx]


func _setup_stack_multimeshes() -> void:
	var nodes: Array[MultiMeshInstance3D] = [
		_bread_multimesh_node,
		_taameya_multimesh_node,
		_sandwich_multimesh_node,
		_get_or_create_stack_multimesh("StackPotatoMultiMesh"),
		_get_or_create_stack_multimesh("StackEggMultiMesh"),
		_get_or_create_stack_multimesh("StackPicklesMultiMesh"),
		_get_or_create_stack_multimesh("StackPlatterMultiMesh"),
	]
	var meshes: Array[ArrayMesh] = [
		_build_bread_mesh(),
		_build_taameya_mesh(),
		_build_sandwich_mesh(),
		_build_potato_mesh(),
		_build_egg_mesh(),
		_build_pickles_mesh(),
		_build_platter_mesh(),
	]
	var pool_sizes: Array[int] = [
		INITIAL_MULTIMESH_POOL,
		INITIAL_MULTIMESH_POOL,
		INITIAL_MULTIMESH_POOL,
		NEW_ITEM_MULTIMESH_POOL,
		NEW_ITEM_MULTIMESH_POOL,
		NEW_ITEM_MULTIMESH_POOL,
		NEW_ITEM_MULTIMESH_POOL,
	]

	_kind_multimeshes.resize(STACK_KINDS.size())
	_kind_write_cursor.resize(STACK_KINDS.size())
	for k in range(STACK_KINDS.size()):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.instance_count = pool_sizes[k]
		mm.visible_instance_count = 0
		mm.mesh = meshes[k]
		nodes[k].multimesh = mm
		_kind_multimeshes[k] = mm
		_kind_write_cursor[k] = 0


func _get_or_create_stack_multimesh(node_name: String) -> MultiMeshInstance3D:
	var existing: Node = _stack_anchor.get_node_or_null(node_name)
	if existing is MultiMeshInstance3D:
		return existing as MultiMeshInstance3D
	var mm_node := MultiMeshInstance3D.new()
	mm_node.name = node_name
	_stack_anchor.add_child(mm_node)
	return mm_node


func _setup_tool_prop() -> void:
	_tool_meshes = [
		_build_tool_mesh_tier(0),
		_build_tool_mesh_tier(1),
		_build_tool_mesh_tier(2),
		_build_tool_mesh_tier(3),
	]
	_tool_prop = MeshInstance3D.new()
	_tool_prop.name = "ToolProp"
	_tool_prop.transform = Transform3D(Basis.IDENTITY, Vector3(0.02, -0.50, 0.05))
	_arm_r.add_child(_tool_prop)


func _get_tool_power_level() -> int:
	if _game != null:
		if _game.has_method("upgrade_level"):
			var lvl: int = int(_game.call("upgrade_level", "tool_power"))
			if lvl > 1:
				return lvl
		var stat_val: Variant = _game.get("tool_power")
		if stat_val != null and float(stat_val) > 1.0:
			return maxi(1, int(round(float(stat_val))))
	return 1


func _update_tool_visual() -> void:
	if _tool_prop == null or _tool_meshes.is_empty():
		return
	var lvl: int = _get_tool_power_level()
	var tier: int = 0
	if lvl >= 10:
		tier = 3
	elif lvl >= 7:
		tier = 2
	elif lvl >= 4:
		tier = 1
	if tier == _tool_tier:
		return
	_tool_tier = tier
	_tool_prop.mesh = _tool_meshes[tier]


func _clear_part_meshes(parent: Node3D, skip_sub_pivots: bool) -> void:
	if parent == null:
		return
	var to_free: Array[Node] = []
	for child in parent.get_children():
		if child == _tool_prop or child == _stack_anchor:
			continue
		if child is MeshInstance3D:
			to_free.append(child)
		elif not skip_sub_pivots and child is Node3D:
			for sub in child.get_children():
				if sub != _tool_prop and sub is MeshInstance3D:
					to_free.append(sub)
	for node in to_free:
		var p_node: Node = node.get_parent()
		if p_node != null:
			p_node.remove_child(node)
		node.queue_free()


func _build_baked_part(parent: Node3D, baked_name: String, mesh: ArrayMesh) -> void:
	if parent == null or mesh == null:
		return
	var baked := MeshInstance3D.new()
	baked.name = baked_name
	baked.mesh = mesh
	parent.add_child(baked)


func _append_box(
	verts: PackedVector3Array,
	normals: PackedVector3Array,
	colors: PackedColorArray,
	size: Vector3,
	pos: Vector3,
	col: Color,
	rot: Vector3 = Vector3.ZERO
) -> void:
	var bm := BoxMesh.new()
	bm.size = size
	_append_mesh_flat(verts, normals, colors, bm, Transform3D(Basis.from_euler(rot), pos), col)


func _append_cyl(
	verts: PackedVector3Array,
	normals: PackedVector3Array,
	colors: PackedColorArray,
	top_r: float,
	bot_r: float,
	h: float,
	seg: int,
	pos: Vector3,
	col: Color,
	rot: Vector3 = Vector3.ZERO
) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = seg
	cm.rings = 1
	_append_mesh_flat(verts, normals, colors, cm, Transform3D(Basis.from_euler(rot), pos), col)


func _append_sph(
	verts: PackedVector3Array,
	normals: PackedVector3Array,
	colors: PackedColorArray,
	radius: float,
	seg: int,
	rings: int,
	pos: Vector3,
	col: Color,
	scl: Vector3 = Vector3.ONE
) -> void:
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = seg
	sm.rings = rings
	_append_mesh_flat(verts, normals, colors, sm, Transform3D(Basis.IDENTITY.scaled(scl), pos), col)


func _build_character_body_mesh(
	char_id: String,
	skin_col: Color,
	nose_col: Color,
	main_col: Color,
	apron_col: Color,
	trim_col: Color
) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	var ink_col := Color("#1E1814")
	var hair_col := Color("#241C18")
	var white_col := Color("#F4EFE2")

	# 1. Torso & Outfit
	match char_id:
		"shab":
			_append_box(verts, normals, colors, Vector3(0.40, 0.18, 0.26), Vector3(0.0, -0.02, 0.0), trim_col)
			_append_cyl(verts, normals, colors, 0.245, 0.255, 0.055, 8, Vector3(0.0, 0.05, 0.0), ink_col)
			_append_cyl(verts, normals, colors, 0.215, 0.235, 0.60, 8, Vector3(0.0, 0.31, 0.0), main_col)
			_append_sph(verts, normals, colors, 0.215, 8, 4, Vector3(0.0, 0.59, 0.0), main_col, Vector3(1.02, 0.52, 0.82))
			_append_box(verts, normals, colors, Vector3(0.32, 0.48, 0.038), Vector3(0.0, 0.33, 0.22), apron_col)
			_append_box(verts, normals, colors, Vector3(0.38, 0.26, 0.05), Vector3(0.0, -0.06, 0.14), apron_col)
			_append_box(verts, normals, colors, Vector3(0.14, 0.10, 0.025), Vector3(0.0, 0.02, 0.23), trim_col)
			_append_box(verts, normals, colors, Vector3(0.085, 0.13, 0.035), Vector3(0.0, 0.52, 0.215), skin_col)
		"hagga":
			_append_cyl(verts, normals, colors, 0.27, 0.41, 0.62, 8, Vector3(0.0, -0.30, 0.0), main_col)
			_append_cyl(verts, normals, colors, 0.405, 0.415, 0.06, 8, Vector3(0.0, -0.58, 0.0), trim_col)
			_append_cyl(verts, normals, colors, 0.23, 0.27, 0.60, 8, Vector3(0.0, 0.30, 0.0), main_col)
			_append_sph(verts, normals, colors, 0.23, 8, 4, Vector3(0.0, 0.58, 0.0), main_col, Vector3(1.02, 0.54, 0.84))
			_append_box(verts, normals, colors, Vector3(0.35, 0.50, 0.04), Vector3(0.0, 0.33, 0.23), apron_col)
			_append_cyl(verts, normals, colors, 0.275, 0.38, 0.48, 8, Vector3(0.0, -0.25, 0.03), apron_col)
			_append_box(verts, normals, colors, Vector3(0.18, 0.12, 0.025), Vector3(0.0, -0.09, 0.32), trim_col)
		"usta":
			_append_cyl(verts, normals, colors, 0.285, 0.37, 0.56, 8, Vector3(0.0, -0.28, 0.0), main_col)
			_append_cyl(verts, normals, colors, 0.265, 0.29, 0.62, 8, Vector3(0.0, 0.31, 0.0), main_col)
			_append_sph(verts, normals, colors, 0.265, 8, 4, Vector3(0.0, 0.60, 0.0), main_col, Vector3(1.12, 0.58, 0.90))
			_append_box(verts, normals, colors, Vector3(0.40, 0.52, 0.04), Vector3(0.0, 0.32, 0.255), apron_col)
			_append_cyl(verts, normals, colors, 0.295, 0.375, 0.48, 8, Vector3(0.0, -0.25, 0.03), apron_col)
			_append_box(verts, normals, colors, Vector3(0.18, 0.12, 0.025), Vector3(0.0, -0.10, 0.33), trim_col)
			# Master chef neckerchief around collar
			_append_cyl(verts, normals, colors, 0.18, 0.22, 0.09, 8, Vector3(0.0, 0.63, 0.02), trim_col)
			_append_box(verts, normals, colors, Vector3(0.10, 0.12, 0.06), Vector3(0.0, 0.56, 0.24), trim_col)
		_:
			# "moallem": classic Egyptian ful seller with galabeya & apron
			_append_cyl(verts, normals, colors, 0.258, 0.36, 0.58, 8, Vector3(0.0, -0.29, 0.0), main_col)
			_append_cyl(verts, normals, colors, 0.23, 0.258, 0.62, 8, Vector3(0.0, 0.31, 0.0), main_col)
			_append_sph(verts, normals, colors, 0.23, 8, 4, Vector3(0.0, 0.60, 0.0), main_col, Vector3(1.05, 0.55, 0.85))
			_append_box(verts, normals, colors, Vector3(0.36, 0.52, 0.04), Vector3(0.0, 0.34, 0.23), apron_col)
			_append_cyl(verts, normals, colors, 0.265, 0.355, 0.48, 8, Vector3(0.0, -0.26, 0.03), apron_col)
			_append_box(verts, normals, colors, Vector3(0.16, 0.12, 0.025), Vector3(0.0, -0.10, 0.31), trim_col)
			_append_box(verts, normals, colors, Vector3(0.08, 0.14, 0.035), Vector3(0.0, 0.51, 0.23), skin_col)

	# 2. Head & Face
	_append_sph(verts, normals, colors, 0.23, 8, 4, Vector3(0.0, 0.82, 0.0), skin_col, Vector3(1.0, 1.08, 0.98))
	_append_box(verts, normals, colors, Vector3(0.05, 0.07, 0.06), Vector3(0.0, 0.79, 0.218), nose_col)

	if char_id == "hagga":
		for sd in [-1.0, 1.0]:
			_append_box(verts, normals, colors, Vector3(0.052, 0.058, 0.025), Vector3(sd * 0.08, 0.85, 0.214), ink_col)
			_append_box(verts, normals, colors, Vector3(0.068, 0.018, 0.025), Vector3(sd * 0.08, 0.895, 0.212), hair_col)
	else:
		for sd in [-1.0, 1.0]:
			_append_box(verts, normals, colors, Vector3(0.045, 0.05, 0.025), Vector3(sd * 0.08, 0.85, 0.214), ink_col)

	# 3. Facial Hair & Headgear
	match char_id:
		"shab":
			_append_sph(verts, normals, colors, 0.242, 8, 4, Vector3(0.0, 0.94, -0.01), hair_col, Vector3(1.02, 0.68, 1.04))
			_append_box(verts, normals, colors, Vector3(0.16, 0.09, 0.18), Vector3(0.0, 1.04, 0.07), hair_col, Vector3(0.22, 0.0, 0.0))
		"hagga":
			# Patterned headscarf (طرحة) draping over head & shoulders
			_append_sph(verts, normals, colors, 0.255, 8, 4, Vector3(0.0, 0.87, -0.03), apron_col, Vector3(1.08, 1.02, 1.12))
			_append_cyl(verts, normals, colors, 0.248, 0.256, 0.065, 8, Vector3(0.0, 0.94, 0.01), trim_col)
			_append_box(verts, normals, colors, Vector3(0.48, 0.44, 0.24), Vector3(0.0, 0.66, -0.13), apron_col)
			for sd in [-1.0, 1.0]:
				_append_box(verts, normals, colors, Vector3(0.12, 0.36, 0.16), Vector3(sd * 0.21, 0.66, 0.01), apron_col)
				_append_box(verts, normals, colors, Vector3(0.125, 0.05, 0.165), Vector3(sd * 0.21, 0.50, 0.01), trim_col)
		"usta":
			# Proud full mustache + tall pleated chef toque hat (طاقية شيف)
			_append_box(verts, normals, colors, Vector3(0.19, 0.045, 0.042), Vector3(0.0, 0.728, 0.218), hair_col)
			_append_box(verts, normals, colors, Vector3(0.055, 0.038, 0.035), Vector3(-0.095, 0.738, 0.212), hair_col, Vector3(0.0, 0.0, -0.35))
			_append_box(verts, normals, colors, Vector3(0.055, 0.038, 0.035), Vector3(0.095, 0.738, 0.212), hair_col, Vector3(0.0, 0.0, 0.35))
			_append_sph(verts, normals, colors, 0.238, 8, 4, Vector3(0.0, 0.92, -0.02), hair_col, Vector3(1.02, 0.58, 1.02))
			_append_cyl(verts, normals, colors, 0.235, 0.235, 0.035, 8, Vector3(0.0, 0.98, 0.0), trim_col)
			_append_cyl(verts, normals, colors, 0.23, 0.238, 0.14, 8, Vector3(0.0, 1.03, 0.0), white_col)
			_append_cyl(verts, normals, colors, 0.26, 0.225, 0.24, 10, Vector3(0.0, 1.21, 0.0), Color("#FAF7EF"))
			_append_sph(verts, normals, colors, 0.26, 10, 3, Vector3(0.0, 1.33, 0.0), Color("#FAF7EF"), Vector3(1.0, 0.45, 1.0))
		_:
			# "moallem": thick dark mustache + white/striped taqiyah cap
			_append_box(verts, normals, colors, Vector3(0.16, 0.038, 0.038), Vector3(0.0, 0.73, 0.214), hair_col)
			_append_sph(verts, normals, colors, 0.239, 8, 4, Vector3(0.0, 0.945, -0.005), hair_col, Vector3(1.0, 0.62, 1.0))
			_append_cyl(verts, normals, colors, 0.215, 0.232, 0.09, 8, Vector3(0.0, 0.99, 0.0), white_col)
			_append_cyl(verts, normals, colors, 0.212, 0.22, 0.045, 8, Vector3(0.0, 1.045, 0.0), trim_col)
			_append_cyl(verts, normals, colors, 0.16, 0.212, 0.04, 8, Vector3(0.0, 1.085, 0.0), white_col)

	return _create_array_mesh(verts, normals, colors)


func _build_character_arm_mesh(
	char_id: String,
	skin_col: Color,
	main_col: Color,
	apron_col: Color,
	trim_col: Color
) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	if char_id == "shab":
		_append_cyl(verts, normals, colors, 0.09, 0.085, 0.22, 6, Vector3(0.0, -0.11, 0.0), main_col)
		_append_cyl(verts, normals, colors, 0.088, 0.088, 0.04, 6, Vector3(0.0, -0.22, 0.0), apron_col)
		_append_cyl(verts, normals, colors, 0.072, 0.066, 0.24, 6, Vector3(0.0, -0.35, 0.0), skin_col)
	elif char_id == "hagga":
		_append_cyl(verts, normals, colors, 0.095, 0.088, 0.45, 6, Vector3(0.0, -0.225, 0.0), main_col)
		_append_cyl(verts, normals, colors, 0.09, 0.09, 0.045, 6, Vector3(0.0, -0.44, 0.0), trim_col)
	elif char_id == "usta":
		_append_cyl(verts, normals, colors, 0.105, 0.092, 0.48, 6, Vector3(0.0, -0.24, 0.0), main_col)
	else:
		_append_cyl(verts, normals, colors, 0.095, 0.085, 0.48, 6, Vector3(0.0, -0.24, 0.0), main_col)

	_append_sph(verts, normals, colors, 0.075, 6, 3, Vector3(0.0, -0.50, 0.0), skin_col)
	return _create_array_mesh(verts, normals, colors)


func _build_character_leg_mesh(
	char_id: String,
	skin_col: Color,
	main_col: Color,
	trim_col: Color
) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	var sandal_col := Color("#6B4A2E")
	if char_id == "shab":
		_append_cyl(verts, normals, colors, 0.095, 0.08, 0.54, 6, Vector3(0.0, -0.27, 0.0), trim_col)
		_append_box(verts, normals, colors, Vector3(0.14, 0.075, 0.25), Vector3(0.0, -0.58, 0.04), Color("#2A221C"))
		_append_box(verts, normals, colors, Vector3(0.145, 0.022, 0.255), Vector3(0.0, -0.608, 0.04), Color("#EFE8D8"))
	elif char_id == "hagga":
		_append_cyl(verts, normals, colors, 0.085, 0.075, 0.24, 6, Vector3(0.0, -0.45, 0.0), main_col)
		_append_box(verts, normals, colors, Vector3(0.14, 0.07, 0.24), Vector3(0.0, -0.585, 0.04), sandal_col)
	else:
		_append_cyl(verts, normals, colors, 0.06, 0.055, 0.22, 6, Vector3(0.0, -0.48, 0.0), skin_col)
		_append_box(verts, normals, colors, Vector3(0.14, 0.07, 0.24), Vector3(0.0, -0.585, 0.04), sandal_col)

	return _create_array_mesh(verts, normals, colors)


func _bake_character_meshes() -> void:
	apply_character_appearance(_current_char_id, _current_skin_id, _current_outfit_id)
	_bake_single_mesh_instance(_stack_tray)


func _merge_part_meshes(parent: Node3D, baked_name: String, skip_sub_pivots: bool) -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var to_free: Array[Node] = []

	for child in parent.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var col: Color = _get_mesh_color(mi)
			_append_mesh_flat(verts, normals, colors, mi.mesh, mi.transform, col)
			to_free.append(mi)
		elif not skip_sub_pivots and child is Node3D:
			for sub in child.get_children():
				if sub is MeshInstance3D:
					var sub_mi := sub as MeshInstance3D
					var sub_col: Color = _get_mesh_color(sub_mi)
					_append_mesh_flat(verts, normals, colors, sub_mi.mesh, child.transform * sub_mi.transform, sub_col)
					to_free.append(sub_mi)

	for node in to_free:
		node.queue_free()

	if verts.is_empty():
		return

	var baked := MeshInstance3D.new()
	baked.name = baked_name
	baked.mesh = _create_array_mesh(verts, normals, colors)
	parent.add_child(baked)


func _bake_single_mesh_instance(mi: MeshInstance3D) -> void:
	if mi == null or mi.mesh == null:
		return
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	_append_mesh_flat(verts, normals, colors, mi.mesh, Transform3D.IDENTITY, _get_mesh_color(mi))
	mi.set_surface_override_material(0, null)
	mi.mesh = _create_array_mesh(verts, normals, colors)


func _build_bread_mesh() -> ArrayMesh:
	# Flat warm baladi bread loaf (عيش بلدي)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	var base := CylinderMesh.new()
	base.top_radius = 0.28
	base.bottom_radius = 0.29
	base.height = 0.045
	base.radial_segments = 10
	base.rings = 1
	_append_mesh_flat(verts, normals, colors, base, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0225, 0.0)), Color("D9A75E"))

	var dome := CylinderMesh.new()
	dome.top_radius = 0.21
	dome.bottom_radius = 0.275
	dome.height = 0.042
	dome.radial_segments = 10
	dome.rings = 1
	_append_mesh_flat(verts, normals, colors, dome, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.064, 0.0)), Color("E8BF78"))

	var toast := CylinderMesh.new()
	toast.top_radius = 0.12
	toast.bottom_radius = 0.16
	toast.height = 0.012
	toast.radial_segments = 8
	toast.rings = 1
	_append_mesh_flat(verts, normals, colors, toast, Transform3D(Basis.IDENTITY, Vector3(0.03, 0.088, -0.02)), Color("B7833F"))

	return _create_array_mesh(verts, normals, colors)


func _build_taameya_mesh() -> ArrayMesh:
	# Crispy golden-green Egyptian taameya patties (طعمية) clearly distinct from bread
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	var patty := CylinderMesh.new()
	patty.top_radius = 0.13
	patty.bottom_radius = 0.14
	patty.height = 0.085
	patty.radial_segments = 8
	patty.rings = 1

	var core := CylinderMesh.new()
	core.top_radius = 0.095
	core.bottom_radius = 0.105
	core.height = 0.095
	core.radial_segments = 8
	core.rings = 1

	var offsets: Array[Vector3] = [
		Vector3(-0.11, 0.045, 0.06),
		Vector3(0.11, 0.045, 0.05),
		Vector3(0.0, 0.045, -0.10),
	]
	for off in offsets:
		_append_mesh_flat(verts, normals, colors, patty, Transform3D(Basis.IDENTITY, off), Color("8B622C"))
		_append_mesh_flat(verts, normals, colors, core, Transform3D(Basis.IDENTITY, off + Vector3(0.0, 0.008, 0.0)), Color("6B7A2E"))

	return _create_array_mesh(verts, normals, colors)


func _build_sandwich_mesh() -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	var bottom := CylinderMesh.new()
	bottom.top_radius = 0.29
	bottom.bottom_radius = 0.30
	bottom.height = 0.07
	bottom.radial_segments = 10
	bottom.rings = 1
	_append_mesh_flat(verts, normals, colors, bottom, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.035, 0.0)), Color("B7833F"))

	var filling := CylinderMesh.new()
	filling.top_radius = 0.305
	filling.bottom_radius = 0.305
	filling.height = 0.038
	filling.radial_segments = 10
	filling.rings = 1
	_append_mesh_flat(verts, normals, colors, filling, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.078, 0.0)), Color("6B7A2E"))

	var tomato := SphereMesh.new()
	tomato.radius = 0.028
	tomato.height = 0.056
	tomato.radial_segments = 5
	tomato.rings = 2
	for i in range(3):
		var a: float = float(i) * 2.1 + 0.5
		_append_mesh_flat(verts, normals, colors, tomato, Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.295, 0.08, sin(a) * 0.295)), Color("C8402F"))

	var top := CylinderMesh.new()
	top.top_radius = 0.25
	top.bottom_radius = 0.295
	top.height = 0.06
	top.radial_segments = 10
	top.rings = 1
	_append_mesh_flat(verts, normals, colors, top, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.125, 0.0)), Color("D9A75E"))

	var dome := CylinderMesh.new()
	dome.top_radius = 0.17
	dome.bottom_radius = 0.25
	dome.height = 0.035
	dome.radial_segments = 10
	dome.rings = 1
	_append_mesh_flat(verts, normals, colors, dome, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1725, 0.0)), Color("E8BF78"))

	return _create_array_mesh(verts, normals, colors)


func _build_potato_mesh() -> ArrayMesh:
	# Golden crispy fries in a warm striped Egyptian street-food paper cone/cup (height ~0.16)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	var cone := CylinderMesh.new()
	cone.top_radius = 0.21
	cone.bottom_radius = 0.125
	cone.height = 0.105
	cone.radial_segments = 8
	cone.rings = 1
	_append_mesh_flat(verts, normals, colors, cone, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0525, 0.0)), Color("EFE2C4"))

	var band := CylinderMesh.new()
	band.top_radius = 0.195
	band.bottom_radius = 0.165
	band.height = 0.032
	band.radial_segments = 8
	band.rings = 1
	_append_mesh_flat(verts, normals, colors, band, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.068, 0.0)), Color("B8402F"))

	var fry := BoxMesh.new()
	fry.size = Vector3(0.042, 0.095, 0.042)
	var fry_offsets: Array[Vector3] = [
		Vector3(0.0, 0.112, 0.0),
		Vector3(-0.075, 0.106, 0.04),
		Vector3(0.075, 0.108, 0.035),
		Vector3(-0.045, 0.110, -0.07),
		Vector3(0.055, 0.104, -0.065),
		Vector3(0.0, 0.105, 0.085),
		Vector3(-0.09, 0.098, -0.025),
		Vector3(0.09, 0.100, -0.02),
	]
	for i in range(fry_offsets.size()):
		var off: Vector3 = fry_offsets[i]
		var tilt := Basis.from_euler(Vector3(off.z * 2.2, float(i) * 0.65, -off.x * 2.2))
		var col: Color = Color("F2CA52") if (i % 2 == 0) else Color("E0A933")
		_append_mesh_flat(verts, normals, colors, fry, Transform3D(tilt, off), col)

	return _create_array_mesh(verts, normals, colors)


func _build_egg_mesh() -> ArrayMesh:
	# Small tin plate with sunny-side egg / folded omelette (height ~0.13)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	var plate := CylinderMesh.new()
	plate.top_radius = 0.27
	plate.bottom_radius = 0.21
	plate.height = 0.032
	plate.radial_segments = 10
	plate.rings = 1
	_append_mesh_flat(verts, normals, colors, plate, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.016, 0.0)), Color("9AA1A3"))

	var plate_inner := CylinderMesh.new()
	plate_inner.top_radius = 0.225
	plate_inner.bottom_radius = 0.225
	plate_inner.height = 0.012
	plate_inner.radial_segments = 10
	plate_inner.rings = 1
	_append_mesh_flat(verts, normals, colors, plate_inner, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.028, 0.0)), Color("6E767A"))

	var white_main := CylinderMesh.new()
	white_main.top_radius = 0.175
	white_main.bottom_radius = 0.19
	white_main.height = 0.026
	white_main.radial_segments = 8
	white_main.rings = 1
	_append_mesh_flat(verts, normals, colors, white_main, Transform3D(Basis.IDENTITY, Vector3(-0.02, 0.044, 0.01)), Color("F7F0DC"))

	var white_side := CylinderMesh.new()
	white_side.top_radius = 0.125
	white_side.bottom_radius = 0.135
	white_side.height = 0.024
	white_side.radial_segments = 8
	white_side.rings = 1
	_append_mesh_flat(verts, normals, colors, white_side, Transform3D(Basis.IDENTITY, Vector3(0.08, 0.043, -0.035)), Color("EFE5CB"))

	var yolk := SphereMesh.new()
	yolk.radius = 0.076
	yolk.height = 0.095
	yolk.radial_segments = 8
	yolk.rings = 3
	_append_mesh_flat(verts, normals, colors, yolk, Transform3D(Basis.IDENTITY, Vector3(-0.015, 0.072, 0.01)), Color("F0A51E"))

	var herb := BoxMesh.new()
	herb.size = Vector3(0.032, 0.014, 0.032)
	_append_mesh_flat(verts, normals, colors, herb, Transform3D(Basis(Vector3.UP, 0.6), Vector3(0.08, 0.062, 0.05)), Color("5E7D32"))

	return _create_array_mesh(verts, normals, colors)


func _build_pickles_mesh() -> ArrayMesh:
	# Green/red Egyptian torshi pickle cup (height ~0.14)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	var cup := CylinderMesh.new()
	cup.top_radius = 0.21
	cup.bottom_radius = 0.155
	cup.height = 0.095
	cup.radial_segments = 8
	cup.rings = 1
	_append_mesh_flat(verts, normals, colors, cup, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0475, 0.0)), Color("EFE2C4"))

	var rim := CylinderMesh.new()
	rim.top_radius = 0.216
	rim.bottom_radius = 0.212
	rim.height = 0.018
	rim.radial_segments = 8
	rim.rings = 1
	_append_mesh_flat(verts, normals, colors, rim, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.088, 0.0)), Color("2E7A74"))

	var brine := CylinderMesh.new()
	brine.top_radius = 0.19
	brine.bottom_radius = 0.19
	brine.height = 0.01
	brine.radial_segments = 8
	brine.rings = 1
	_append_mesh_flat(verts, normals, colors, brine, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.094, 0.0)), Color("9BA64E"))

	var chunk := BoxMesh.new()
	chunk.size = Vector3(0.065, 0.058, 0.05)
	_append_mesh_flat(verts, normals, colors, chunk, Transform3D(Basis.from_euler(Vector3(0.25, 0.4, 0.15)), Vector3(-0.065, 0.11, 0.04)), Color("B83B48"))
	_append_mesh_flat(verts, normals, colors, chunk, Transform3D(Basis.from_euler(Vector3(-0.2, 1.3, -0.18)), Vector3(0.06, 0.112, -0.045)), Color("D15663"))
	_append_mesh_flat(verts, normals, colors, chunk, Transform3D(Basis.from_euler(Vector3(0.15, -0.7, 0.25)), Vector3(0.01, 0.114, 0.065)), Color("D97629"))

	var chili := CylinderMesh.new()
	chili.top_radius = 0.022
	chili.bottom_radius = 0.032
	chili.height = 0.068
	chili.radial_segments = 6
	chili.rings = 1
	_append_mesh_flat(verts, normals, colors, chili, Transform3D(Basis.from_euler(Vector3(-0.25, 0.3, 0.35)), Vector3(-0.04, 0.115, -0.055)), Color("4E7A2E"))
	_append_mesh_flat(verts, normals, colors, chili, Transform3D(Basis.from_euler(Vector3(0.3, -0.4, -0.2)), Vector3(0.075, 0.112, 0.04)), Color("6B8E3A"))

	return _create_array_mesh(verts, normals, colors)


func _build_platter_mesh() -> ArrayMesh:
	# Wide copper/wood family platter with ful bowl + taameya + bread (height ~0.21)
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	var wood_base := CylinderMesh.new()
	wood_base.top_radius = 0.355
	wood_base.bottom_radius = 0.335
	wood_base.height = 0.034
	wood_base.radial_segments = 10
	wood_base.rings = 1
	_append_mesh_flat(verts, normals, colors, wood_base, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.017, 0.0)), Color("8A5A34"))

	var copper_tray := CylinderMesh.new()
	copper_tray.top_radius = 0.32
	copper_tray.bottom_radius = 0.32
	copper_tray.height = 0.018
	copper_tray.radial_segments = 10
	copper_tray.rings = 1
	_append_mesh_flat(verts, normals, colors, copper_tray, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.039, 0.0)), Color("B5703A"))

	# Ful bowl on platter
	var bowl := CylinderMesh.new()
	bowl.top_radius = 0.145
	bowl.bottom_radius = 0.105
	bowl.height = 0.085
	bowl.radial_segments = 8
	bowl.rings = 1
	_append_mesh_flat(verts, normals, colors, bowl, Transform3D(Basis.IDENTITY, Vector3(-0.07, 0.088, -0.05)), Color("C98A5B"))

	var ful := CylinderMesh.new()
	ful.top_radius = 0.132
	ful.bottom_radius = 0.13
	ful.height = 0.02
	ful.radial_segments = 8
	ful.rings = 1
	_append_mesh_flat(verts, normals, colors, ful, Transform3D(Basis.IDENTITY, Vector3(-0.07, 0.13, -0.05)), Color("7A5230"))

	var tahina := CylinderMesh.new()
	tahina.top_radius = 0.065
	tahina.bottom_radius = 0.065
	tahina.height = 0.014
	tahina.radial_segments = 6
	tahina.rings = 1
	_append_mesh_flat(verts, normals, colors, tahina, Transform3D(Basis.IDENTITY, Vector3(-0.07, 0.142, -0.05)), Color("E8BF78"))

	var tomato := BoxMesh.new()
	tomato.size = Vector3(0.04, 0.032, 0.04)
	_append_mesh_flat(verts, normals, colors, tomato, Transform3D(Basis.IDENTITY, Vector3(-0.03, 0.148, -0.03)), Color("C8402F"))

	# Mini taameya patties on right side
	var patty := CylinderMesh.new()
	patty.top_radius = 0.085
	patty.bottom_radius = 0.09
	patty.height = 0.055
	patty.radial_segments = 8
	patty.rings = 1
	_append_mesh_flat(verts, normals, colors, patty, Transform3D(Basis.IDENTITY, Vector3(0.14, 0.072, -0.04)), Color("8B622C"))
	_append_mesh_flat(verts, normals, colors, patty, Transform3D(Basis.IDENTITY, Vector3(0.13, 0.072, 0.11)), Color("6B7A2E"))

	# Folded baladi bread stack on front-left reaching ~0.205
	var loaf := CylinderMesh.new()
	loaf.top_radius = 0.145
	loaf.bottom_radius = 0.155
	loaf.height = 0.048
	loaf.radial_segments = 8
	loaf.rings = 1
	_append_mesh_flat(verts, normals, colors, loaf, Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.07, 0.13)), Color("D9A75E"))
	_append_mesh_flat(verts, normals, colors, loaf, Transform3D(Basis.from_euler(Vector3(0.08, 0.5, -0.06)), Vector3(-0.07, 0.118, 0.125)), Color("E8BF78"))
	_append_mesh_flat(verts, normals, colors, loaf, Transform3D(Basis.from_euler(Vector3(-0.06, 1.0, 0.05)), Vector3(-0.06, 0.165, 0.12)), Color("D9A75E"))

	return _create_array_mesh(verts, normals, colors)


func _build_tool_mesh_tier(tier: int) -> ArrayMesh:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()

	if tier == 0:
		# Level 1-3: subtle wooden scoop/ladle
		var handle := BoxMesh.new()
		handle.size = Vector3(0.024, 0.024, 0.20)
		_append_mesh_flat(verts, normals, colors, handle, Transform3D(Basis.from_euler(Vector3(-0.22, 0.0, 0.0)), Vector3(0.0, 0.01, 0.06)), Color("8A5A34"))

		var scoop := CylinderMesh.new()
		scoop.top_radius = 0.055
		scoop.bottom_radius = 0.034
		scoop.height = 0.032
		scoop.radial_segments = 7
		scoop.rings = 1
		_append_mesh_flat(verts, normals, colors, scoop, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.035, 0.17)), Color("A87246"))
	elif tier == 1:
		# Level 4-6: brass ladle/serving spoon
		var grip := BoxMesh.new()
		grip.size = Vector3(0.026, 0.026, 0.12)
		_append_mesh_flat(verts, normals, colors, grip, Transform3D(Basis.from_euler(Vector3(-0.20, 0.0, 0.0)), Vector3(0.0, 0.0, 0.03)), Color("5E3C22"))

		var shaft := BoxMesh.new()
		shaft.size = Vector3(0.018, 0.018, 0.14)
		_append_mesh_flat(verts, normals, colors, shaft, Transform3D(Basis.from_euler(Vector3(-0.20, 0.0, 0.0)), Vector3(0.0, 0.022, 0.13)), Color("D4A43A"))

		var bowl := CylinderMesh.new()
		bowl.top_radius = 0.068
		bowl.bottom_radius = 0.042
		bowl.height = 0.042
		bowl.radial_segments = 8
		bowl.rings = 1
		_append_mesh_flat(verts, normals, colors, bowl, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.038, 0.21)), Color("E0B23A"))
	elif tier == 2:
		# Level 7-9: wide copper tray
		var tray := CylinderMesh.new()
		tray.top_radius = 0.145
		tray.bottom_radius = 0.125
		tray.height = 0.022
		tray.radial_segments = 10
		tray.rings = 1
		_append_mesh_flat(verts, normals, colors, tray, Transform3D(Basis.IDENTITY, Vector3(0.06, -0.01, 0.09)), Color("B5703A"))

		var rim := CylinderMesh.new()
		rim.top_radius = 0.152
		rim.bottom_radius = 0.152
		rim.height = 0.012
		rim.radial_segments = 10
		rim.rings = 1
		_append_mesh_flat(verts, normals, colors, rim, Transform3D(Basis.IDENTITY, Vector3(0.06, 0.004, 0.09)), Color("D08F55"))

		var tab := BoxMesh.new()
		tab.size = Vector3(0.045, 0.018, 0.055)
		_append_mesh_flat(verts, normals, colors, tab, Transform3D(Basis.IDENTITY, Vector3(0.01, -0.004, 0.01)), Color("8A4F26"))
	else:
		# Level 10+: gilded master tray
		var tray := CylinderMesh.new()
		tray.top_radius = 0.175
		tray.bottom_radius = 0.15
		tray.height = 0.024
		tray.radial_segments = 10
		tray.rings = 1
		_append_mesh_flat(verts, normals, colors, tray, Transform3D(Basis.IDENTITY, Vector3(0.07, -0.01, 0.10)), Color("E0B23A"))

		var inlay := CylinderMesh.new()
		inlay.top_radius = 0.125
		inlay.bottom_radius = 0.125
		inlay.height = 0.008
		inlay.radial_segments = 10
		inlay.rings = 1
		_append_mesh_flat(verts, normals, colors, inlay, Transform3D(Basis.IDENTITY, Vector3(0.07, 0.004, 0.10)), Color("C87B3A"))

		var rim := CylinderMesh.new()
		rim.top_radius = 0.182
		rim.bottom_radius = 0.182
		rim.height = 0.012
		rim.radial_segments = 10
		rim.rings = 1
		_append_mesh_flat(verts, normals, colors, rim, Transform3D(Basis.IDENTITY, Vector3(0.07, 0.006, 0.10)), Color("F2D27A"))

		var handle := BoxMesh.new()
		handle.size = Vector3(0.045, 0.02, 0.06)
		_append_mesh_flat(verts, normals, colors, handle, Transform3D(Basis.IDENTITY, Vector3(0.01, -0.004, 0.01)), Color("F2D27A"))

	return _create_array_mesh(verts, normals, colors)


func _create_array_mesh(verts: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(0, _shared_material)
	return mesh


func _get_mesh_color(mi: MeshInstance3D) -> Color:
	var mat: Material = mi.get_surface_override_material(0)
	if mat is StandardMaterial3D:
		return (mat as StandardMaterial3D).albedo_color
	return Color.WHITE


func _append_mesh_flat(
	out_verts: PackedVector3Array,
	out_normals: PackedVector3Array,
	out_colors: PackedColorArray,
	mesh: Mesh,
	xform: Transform3D,
	color: Color
) -> void:
	if mesh == null or mesh.get_surface_count() == 0:
		return

	var arrays: Array = mesh.surface_get_arrays(0)
	var src_verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norm_var: Variant = arrays[Mesh.ARRAY_NORMAL]
	var has_normals: bool = norm_var is PackedVector3Array and (norm_var as PackedVector3Array).size() == src_verts.size()
	var src_normals: PackedVector3Array = norm_var if has_normals else PackedVector3Array()

	var idx_var: Variant = arrays[Mesh.ARRAY_INDEX]
	var has_indices: bool = idx_var is PackedInt32Array and (idx_var as PackedInt32Array).size() > 0
	var src_indices: PackedInt32Array = idx_var if has_indices else PackedInt32Array()

	var normal_basis: Basis = xform.basis.inverse().transposed()
	var tri_count: int = (src_indices.size() / 3) if has_indices else (src_verts.size() / 3)

	for t in range(tri_count):
		var i0: int = src_indices[t * 3] if has_indices else (t * 3)
		var i1: int = src_indices[t * 3 + 1] if has_indices else (t * 3 + 1)
		var i2: int = src_indices[t * 3 + 2] if has_indices else (t * 3 + 2)

		var v0: Vector3 = xform * src_verts[i0]
		var v1: Vector3 = xform * src_verts[i1]
		var v2: Vector3 = xform * src_verts[i2]

		var face_n: Vector3 = (v2 - v0).cross(v1 - v0)
		var len_sq: float = face_n.length_squared()
		if len_sq < 1e-12:
			continue
		face_n /= sqrt(len_sq)

		if has_normals:
			var avg_n: Vector3 = normal_basis * (src_normals[i0] + src_normals[i1] + src_normals[i2])
			if avg_n.length_squared() > 1e-12 and face_n.dot(avg_n) < 0.0:
				face_n = -face_n

		out_verts.append(v0)
		out_verts.append(v1)
		out_verts.append(v2)
		out_normals.append(face_n)
		out_normals.append(face_n)
		out_normals.append(face_n)
		out_colors.append(color)
		out_colors.append(color)
		out_colors.append(color)
