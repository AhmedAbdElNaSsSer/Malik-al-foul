extends Node3D
## Pooled customer supporting 7 Egyptian character variants ("effendi", "schoolkid",
## "grandmother", "tuktuk_driver", "elderly_man", "vip", "delivery_guest") and multi-item orders.
## Flow:
## 1. Walks in from street to COUNTER queue spot.
## 2. At front counter slot, displays order bubble (item + x1..x4) and receives items one by one.
## 3. Walks to assigned table stool (or waits near table if all stools are busy).
## 4. Lowers body to sit on stool, eats for ~2.5s (no countdown UI, no fail).
## 5. Pays by dropping cash on table, records service in Game, stands up, frees stool, walks out.

const LoopMeshes := preload("res://scripts/loop/loop_meshes.gd")

signal order_served(customer: Node3D, amount: Variant)
signal payment_dropped(amount: Variant, drop_pos: Vector3)
signal stool_freed(customer: Node3D, stool_idx: int)
signal exited_street(customer: Node3D)
signal order_updated(remaining: int)
signal left_angry(customer: Node3D, comment: String)

enum State {
	WALKING_TO_COUNTER,
	WAITING_AT_COUNTER,
	WALKING_TO_TABLE,
	WAITING_FOR_STOOL,
	SITTING_EATING,
	WALKING_OUT,
	LEAVING_ANGRY,
}

const STAND_HIP_Y: float = 0.62
const SIT_HIP_Y: float = 0.43
const BASE_PATIENCE_SEC: float = 30.0
const ANGRY_COMMENTS: Array[String] = [
	"أنا ماشي!",
	"استنيت كتير!",
	"فين الأكل؟",
	"إيه التأخير ده!",
	"الأكل فين يا عم!",
	"مفيش وقت!",
]
const COL_PATIENCE_GREEN := Color("#38C858")
const COL_PATIENCE_YELLOW := Color("#E8B931")
const COL_PATIENCE_RED := Color("#D63B2F")
const FONT_ARABIC_PATH := "res://assets/fonts/Cairo-VariableFont_slnt,wght.ttf"

@export var walk_speed: float = 2.8
@export var serve_radius: float = 1.35
@export var serve_check_offset: Vector3 = Vector3(0.10, 0.0, 0.70)
@export var serve_interval: float = 0.16
@export var eat_duration: float = 2.5

static var _bubble_textures: Dictionary = {}
static var _vip_ring_mesh: ArrayMesh = null
static var _patience_bg_mesh: QuadMesh = null
static var _patience_fill_mesh: QuadMesh = null
static var _patience_bg_mat: StandardMaterial3D = null
static var _arabic_font: Font = null
static var _angry_comment_cursor: int = 0

var _rig_root: Node3D
var _body_pivot: Node3D
var _body_mesh: MeshInstance3D
var _leg_l: MeshInstance3D
var _leg_r: MeshInstance3D
var _arm_l: MeshInstance3D
var _arm_r: MeshInstance3D
var _held_item: MeshInstance3D
var _vip_ring: MeshInstance3D
var _bubble: Sprite3D
var _patience_root: Node3D
var _patience_bg: MeshInstance3D
var _patience_fill_pivot: Node3D
var _patience_fill: MeshInstance3D
var _patience_fill_mat: StandardMaterial3D
var _angry_label: Label3D

var _char_type: String = "effendi"
var _ordered_item: String = "sandwich"
var _sit_offset_y: float = 0.0
var _base_rig_scale: float = 1.0

var _state: State = State.WALKING_TO_COUNTER
var _queue_index: int = 0
var _stool_index: int = -1
var _ordered_qty: int = 2
var _remaining_qty: int = 2
var _pending_payment: Variant = 0
var _serve_timer: float = 0.0
var _eat_timer: float = 0.0
var _patience_timer: float = BASE_PATIENCE_SEC
var _max_patience: float = BASE_PATIENCE_SEC
var _angry_comment_timer: float = 0.0
var _last_angry_comment: String = ""
var _walk_phase: float = 0.0
var _idle_phase: float = 0.0
var _bubble_base_y: float = 2.25
var _target_yaw: float = -2.35

var _waypoints: Array[Vector3] = []
var _waypoint_idx: int = 0
var _cash_drop_pos: Vector3 = Vector3(4.05, 0.78, -3.95)
var _counter_pos: Vector3 = Vector3(0.35, 0.0, -4.25)

var _player: Node3D
var _loop: Node
var _game: Node
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_ensure_default_bubble_textures()
	_build_rig()
	set_character_type(_char_type)
	_build_order_bubble()
	_build_patience_bar()
	_build_angry_label()


func _build_rig() -> void:
	_rig_root = Node3D.new()
	_rig_root.name = "RigRoot"
	add_child(_rig_root)

	_leg_l = MeshInstance3D.new()
	_leg_l.name = "LegL"
	_leg_l.position = Vector3(-0.12, STAND_HIP_Y, 0.0)
	_rig_root.add_child(_leg_l)

	_leg_r = MeshInstance3D.new()
	_leg_r.name = "LegR"
	_leg_r.position = Vector3(0.12, STAND_HIP_Y, 0.0)
	_rig_root.add_child(_leg_r)

	_body_pivot = Node3D.new()
	_body_pivot.name = "Body"
	_body_pivot.position = Vector3(0.0, STAND_HIP_Y, 0.0)
	_rig_root.add_child(_body_pivot)

	_body_mesh = MeshInstance3D.new()
	_body_mesh.name = "BodyMesh"
	_body_pivot.add_child(_body_mesh)

	_arm_l = MeshInstance3D.new()
	_arm_l.name = "ArmL"
	_arm_l.position = Vector3(-0.246, 0.54, 0.0)
	_arm_l.rotation.z = -0.12
	_body_pivot.add_child(_arm_l)

	_arm_r = MeshInstance3D.new()
	_arm_r.name = "ArmR"
	_arm_r.position = Vector3(0.246, 0.54, 0.0)
	_arm_r.rotation.z = 0.12
	_body_pivot.add_child(_arm_r)

	_held_item = MeshInstance3D.new()
	_held_item.name = "HeldItem"
	_held_item.mesh = LoopMeshes.get_item_mesh("sandwich", 0.55)
	_held_item.position = Vector3(0.0, 0.34, 0.34)
	_held_item.visible = false
	_body_pivot.add_child(_held_item)

	if _vip_ring_mesh == null:
		_vip_ring_mesh = LoopMeshes.build_floor_ring_mesh(0.56, LoopMeshes.COL_VIP_GOLD, Color("#F6DF92"))
	_vip_ring = MeshInstance3D.new()
	_vip_ring.name = "VipFloorRing"
	_vip_ring.mesh = _vip_ring_mesh
	_vip_ring.position = Vector3(0.0, 0.028, 0.0)
	_vip_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_vip_ring.visible = false
	add_child(_vip_ring)


func set_character_type(char_type: String) -> void:
	_char_type = char_type
	if _rig_root == null:
		return
	var data: Dictionary = LoopMeshes.get_character_meshes(char_type)
	_leg_l.mesh = data["leg_l"]
	_leg_r.mesh = data["leg_r"]
	_body_mesh.mesh = data["body"]
	_arm_l.mesh = data["arm_l"]
	_arm_r.mesh = data["arm_r"]
	var scale_val := float(data.get("scale", 1.0))
	_base_rig_scale = scale_val
	_rig_root.scale = Vector3.ONE * scale_val
	_sit_offset_y = float(data.get("sit_offset_y", 0.0))
	_bubble_base_y = float(data.get("bubble_y", 2.25))
	if _bubble != null:
		_bubble.position.y = _bubble_base_y
	if _patience_root != null:
		_patience_root.position.y = _bubble_base_y + 0.72
	if _angry_label != null:
		_angry_label.position.y = _bubble_base_y + 0.15
	_update_vip_ring()


func start_at_counter(
	slot_idx: int,
	slot_pos: Vector3,
	face_yaw: float,
	immediate: bool,
	start_pos: Vector3,
	item_kind: String = "sandwich",
	forced_qty: int = -1
) -> void:
	_queue_index = slot_idx
	_stool_index = -1
	_ordered_item = item_kind if not item_kind.is_empty() else "sandwich"
	if forced_qty >= 1:
		_ordered_qty = clampi(forced_qty, 1, 4)
	else:
		var base_max := 4 if (_char_type == "vip" or _ordered_item == "pickles") else 3
		var tables_cap := _get_station_level("tables", "capacity")
		var max_q := mini(4, base_max + int((tables_cap - 1) / 2))
		_ordered_qty = _rng.randi_range(1, max_q)
	_remaining_qty = _ordered_qty
	_pending_payment = _compute_payment()
	_serve_timer = 0.0
	_eat_timer = 0.0
	_max_patience = _compute_max_patience()
	_patience_timer = _max_patience
	_angry_comment_timer = 0.0
	_last_angry_comment = ""
	if _angry_label != null:
		_angry_label.visible = false
	if _rig_root != null:
		_rig_root.scale = Vector3.ONE * _base_rig_scale
	_walk_phase = 0.0
	_idle_phase = 0.0
	_counter_pos = slot_pos
	_target_yaw = face_yaw
	if _held_item != null:
		_held_item.mesh = LoopMeshes.get_item_mesh(_ordered_item, 0.55)
	_set_standing_pose()
	_set_held_item_visible(false)

	if immediate:
		global_position = slot_pos
		rotation.y = face_yaw
		_waypoints.clear()
		_waypoint_idx = 0
		_state = State.WAITING_AT_COUNTER
	else:
		global_position = start_pos
		_waypoints = [slot_pos]
		_waypoint_idx = 0
		_state = State.WALKING_TO_COUNTER

	_update_bubble()
	_update_patience_bar()
	if _queue_index == 0:
		_notify_order_changed(_remaining_qty)


func set_counter_slot(slot_idx: int, slot_pos: Vector3, face_yaw: float) -> void:
	_queue_index = slot_idx
	_counter_pos = slot_pos
	_target_yaw = face_yaw
	if _state == State.WAITING_AT_COUNTER or _state == State.WALKING_TO_COUNTER:
		var dist := Vector2(slot_pos.x - global_position.x, slot_pos.z - global_position.z).length()
		if dist > 0.12:
			_waypoints = [slot_pos]
			_waypoint_idx = 0
			_state = State.WALKING_TO_COUNTER
		else:
			global_position = slot_pos
			_state = State.WAITING_AT_COUNTER
		_update_bubble()
		_update_patience_bar_visibility()
		if _queue_index == 0:
			_notify_order_changed(_remaining_qty)


func assign_stool(stool_idx: int, path_points: Array[Vector3], sit_yaw: float, cash_pos: Vector3) -> void:
	_stool_index = stool_idx
	_target_yaw = sit_yaw
	_cash_drop_pos = cash_pos
	_waypoints = path_points.duplicate()
	_waypoint_idx = 0
	_state = State.WALKING_TO_TABLE
	_set_standing_pose()
	_set_held_item_visible(true)
	_update_bubble()
	_update_patience_bar_visibility()


func wait_for_free_stool(wait_pos: Vector3, approach_pos: Vector3 = Vector3(2.55, 0.0, -3.05)) -> void:
	_stool_index = -1
	_target_yaw = 0.65
	_waypoints = [approach_pos, wait_pos]
	_waypoint_idx = 0
	_state = State.WAITING_FOR_STOOL
	_set_standing_pose()
	_set_held_item_visible(true)
	_update_bubble()
	_update_patience_bar()


func send_to_exit(exit_path: Array[Vector3]) -> void:
	_set_standing_pose()
	_set_held_item_visible(false)
	_waypoints = exit_path.duplicate()
	_waypoint_idx = 0
	_state = State.WALKING_OUT
	_update_bubble()
	_update_patience_bar_visibility()


func send_to_angry_exit(exit_path: Array[Vector3]) -> void:
	_set_standing_pose()
	_set_held_item_visible(false)
	_waypoints = exit_path.duplicate()
	_waypoint_idx = 0
	_state = State.LEAVING_ANGRY
	_update_bubble()
	_update_patience_bar_visibility()


func reset_for_pool() -> void:
	_stool_index = -1
	_waypoints.clear()
	_waypoint_idx = 0
	_serve_timer = 0.0
	_eat_timer = 0.0
	_angry_comment_timer = 0.0
	_last_angry_comment = ""
	if _rig_root != null:
		_rig_root.scale = Vector3.ONE * _base_rig_scale
	_set_standing_pose()
	_set_held_item_visible(false)
	if _bubble != null:
		_bubble.visible = false
	if _vip_ring != null:
		_vip_ring.visible = false
	if _patience_root != null:
		_patience_root.visible = false
	if _angry_label != null:
		_angry_label.visible = false


func get_state() -> State:
	return _state


func get_state_name() -> String:
	match _state:
		State.WALKING_TO_COUNTER: return "WALKING_TO_COUNTER"
		State.WAITING_AT_COUNTER: return "WAITING_AT_COUNTER"
		State.WALKING_TO_TABLE: return "WALKING_TO_TABLE"
		State.WAITING_FOR_STOOL: return "WAITING_FOR_STOOL"
		State.SITTING_EATING: return "SITTING_EATING"
		State.WALKING_OUT: return "WALKING_OUT"
		State.LEAVING_ANGRY: return "LEAVING_ANGRY"
	return "UNKNOWN"


func get_queue_index() -> int:
	return _queue_index


func get_stool_index() -> int:
	return _stool_index


func get_remaining_qty() -> int:
	return _remaining_qty


func get_ordered_item() -> String:
	return _ordered_item


func get_character_type() -> String:
	return _char_type


func get_effective_walk_speed() -> float:
	return walk_speed * (1.3 if _is_rush_hour_active() else 1.0)


func get_effective_serve_interval() -> float:
	var counter_spd := _get_station_level("counter", "speed")
	var tp := 1.0
	var cashier_mult := 1.0
	var game := _get_game()
	if game != null:
		var v: Variant = game.get("tool_power")
		if v != null:
			tp = maxf(1.0, float(v))
		if game.has_method("get_cashier_serve_mult"):
			cashier_mult = maxf(0.5, float(game.call("get_cashier_serve_mult")))
	return maxf(0.05, (serve_interval * pow(0.94, float(counter_spd - 1))) / (sqrt(tp) * cashier_mult))


func get_effective_eat_duration() -> float:
	var tables_spd := _get_station_level("tables", "speed")
	var dur := maxf(0.85, eat_duration * pow(0.94, float(tables_spd - 1)))
	var cleaner_spd := 1.0
	var game := _get_game()
	if game != null and game.has_method("get_cleaner_speed_mult"):
		cleaner_spd = maxf(0.5, float(game.call("get_cleaner_speed_mult")))
	dur /= cleaner_spd
	return dur * (0.75 if _is_rush_hour_active() else 1.0)


func get_patience_ratio() -> float:
	return clampf(_patience_timer / maxf(0.1, _max_patience), 0.0, 1.0)


func get_patience_remaining() -> float:
	return maxf(0.0, _patience_timer)


func set_patience_remaining(sec: float) -> void:
	_patience_timer = clampf(sec, 0.0, _max_patience)
	_update_patience_bar()


func restore_patience(sec: float) -> void:
	if sec > 0.0 and _state == State.WAITING_AT_COUNTER:
		_patience_timer = minf(_max_patience, _patience_timer + sec)
		_update_patience_bar()


func get_last_angry_comment() -> String:
	return _last_angry_comment


func is_angry_comment_visible() -> bool:
	return _angry_label != null and _angry_label.visible


func _compute_max_patience() -> float:
	var mult := 1.0
	var game := _get_game()
	if game != null and game.has_method("get_patience_mult"):
		mult = maxf(0.5, float(game.call("get_patience_mult")))
	return BASE_PATIENCE_SEC * mult


func _get_station_level(st_id: String, axis: String) -> int:
	var game := _get_game()
	if game != null and game.has_method("station_level"):
		return maxi(1, int(game.call("station_level", st_id, axis)))
	return 1


func is_waiting_at_front_counter() -> bool:
	return _state == State.WAITING_AT_COUNTER and _queue_index == 0 and _remaining_qty > 0


func accept_item_from_helper(item_kind: String) -> bool:
	if not is_waiting_at_front_counter():
		return false
	if item_kind != _ordered_item:
		return false
	_apply_served_count(1)
	return true


func _build_order_bubble() -> void:
	_bubble = Sprite3D.new()
	_bubble.name = "OrderBubble"
	_bubble.position = Vector3(0.0, _bubble_base_y, 0.0)
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.pixel_size = 0.0092
	_bubble.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	_bubble.no_depth_test = false
	_bubble.visible = false
	add_child(_bubble)


func _build_patience_bar() -> void:
	if _patience_bg_mesh == null:
		_patience_bg_mesh = QuadMesh.new()
		_patience_bg_mesh.size = Vector2(0.86, 0.15)
	if _patience_fill_mesh == null:
		_patience_fill_mesh = QuadMesh.new()
		_patience_fill_mesh.size = Vector2(0.78, 0.095)
	if _patience_bg_mat == null:
		_patience_bg_mat = StandardMaterial3D.new()
		_patience_bg_mat.albedo_color = Color("#1E1814")
		_patience_bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_patience_bg_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_patience_bg_mat.no_depth_test = true
		_patience_bg_mat.render_priority = 4

	_patience_fill_mat = StandardMaterial3D.new()
	_patience_fill_mat.albedo_color = COL_PATIENCE_GREEN
	_patience_fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_patience_fill_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_patience_fill_mat.no_depth_test = true
	_patience_fill_mat.render_priority = 5

	_patience_root = Node3D.new()
	_patience_root.name = "PatienceBar"
	_patience_root.position = Vector3(0.0, _bubble_base_y + 0.72, 0.0)
	_patience_root.visible = false
	add_child(_patience_root)

	_patience_bg = MeshInstance3D.new()
	_patience_bg.name = "PatienceBg"
	_patience_bg.mesh = _patience_bg_mesh
	_patience_bg.material_override = _patience_bg_mat
	_patience_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_patience_root.add_child(_patience_bg)

	_patience_fill_pivot = Node3D.new()
	_patience_fill_pivot.name = "PatienceFillPivot"
	_patience_fill_pivot.position = Vector3(-0.39, 0.0, 0.005)
	_patience_root.add_child(_patience_fill_pivot)

	_patience_fill = MeshInstance3D.new()
	_patience_fill.name = "PatienceFill"
	_patience_fill.mesh = _patience_fill_mesh
	_patience_fill.material_override = _patience_fill_mat
	_patience_fill.position = Vector3(0.39, 0.0, 0.0)
	_patience_fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_patience_fill_pivot.add_child(_patience_fill)


func _build_angry_label() -> void:
	if _arabic_font == null and ResourceLoader.exists(FONT_ARABIC_PATH):
		var f: Variant = load(FONT_ARABIC_PATH)
		if f is Font:
			_arabic_font = f as Font
	_angry_label = Label3D.new()
	_angry_label.name = "AngryCommentLabel"
	_angry_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	if _arabic_font != null:
		_angry_label.font = _arabic_font
	_angry_label.text_direction = TextServer.DIRECTION_RTL
	_angry_label.font_size = 44
	_angry_label.pixel_size = 0.0055
	_angry_label.modulate = Color("#FFD6C4")
	_angry_label.outline_modulate = Color("#2A211B")
	_angry_label.outline_size = 10
	_angry_label.no_depth_test = false
	_angry_label.position = Vector3(0.0, _bubble_base_y + 0.15, 0.0)
	_angry_label.visible = false
	add_child(_angry_label)


func _update_patience_bar_visibility() -> void:
	if _patience_root == null:
		return
	var show := (_state == State.WAITING_AT_COUNTER or _state == State.WAITING_FOR_STOOL)
	_patience_root.visible = show


func _update_patience_bar() -> void:
	if _patience_root == null:
		return
	_update_patience_bar_visibility()
	if not _patience_root.visible:
		return
	var ratio := get_patience_ratio()
	if _patience_fill_pivot != null:
		_patience_fill_pivot.scale.x = maxf(0.001, ratio)
	if _patience_fill_mat != null:
		if ratio > 0.5:
			_patience_fill_mat.albedo_color = COL_PATIENCE_YELLOW.lerp(COL_PATIENCE_GREEN, (ratio - 0.5) * 2.0)
		else:
			_patience_fill_mat.albedo_color = COL_PATIENCE_RED.lerp(COL_PATIENCE_YELLOW, ratio * 2.0)
	var vp := get_viewport()
	var cam: Camera3D = vp.get_camera_3d() if vp != null else null
	if cam != null:
		_patience_root.global_basis = cam.global_basis


func _update_bubble() -> void:
	_update_vip_ring()
	if _bubble == null:
		return
	if _state == State.WAITING_AT_COUNTER and _remaining_qty > 0:
		_bubble.visible = true
		var qty := clampi(_remaining_qty, 1, 4)
		_bubble.texture = _get_bubble_texture(_ordered_item, qty, _char_type == "vip")
	else:
		_bubble.visible = false


func _update_vip_ring() -> void:
	if _vip_ring != null:
		_vip_ring.visible = (_char_type == "vip" and _state == State.WAITING_AT_COUNTER)


func _physics_process(delta: float) -> void:
	if _angry_comment_timer > 0.0:
		_angry_comment_timer -= delta
		if _angry_label != null:
			_angry_label.position.y += delta * 0.45
			if _angry_comment_timer <= 0.5:
				var fade := clampf(_angry_comment_timer / 0.5, 0.0, 1.0)
				_angry_label.modulate.a = fade
				_angry_label.outline_modulate.a = fade
			if _angry_comment_timer <= 0.0:
				_angry_label.visible = false

	match _state:
		State.WALKING_TO_COUNTER:
			if _follow_waypoints(delta):
				_state = State.WAITING_AT_COUNTER
				_idle_phase = 0.0
				_set_standing_pose()
				_update_bubble()
				_update_patience_bar()
				if _queue_index == 0:
					_notify_order_changed(_remaining_qty)
		State.WAITING_AT_COUNTER:
			_process_waiting_at_counter(delta)
		State.WALKING_TO_TABLE:
			if _follow_waypoints(delta):
				_state = State.SITTING_EATING
				_eat_timer = get_effective_eat_duration()
				_idle_phase = 0.0
				_set_sitting_pose()
		State.WAITING_FOR_STOOL:
			if _waypoint_idx < _waypoints.size():
				_follow_waypoints(delta)
			else:
				_set_standing_pose()
				rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 8.0))
				_idle_phase += delta
				_body_pivot.position.y = STAND_HIP_Y + sin(_idle_phase * 2.4) * 0.008
			_update_patience_bar()
		State.SITTING_EATING:
			_process_sitting_eating(delta)
		State.WALKING_OUT:
			if _follow_waypoints(delta, 1.0, true):
				exited_street.emit(self)
		State.LEAVING_ANGRY:
			if _follow_waypoints(delta, 1.25, true):
				exited_street.emit(self)


func _follow_waypoints(delta: float, extra_speed_mult: float = 1.0, shrink_near_exit: bool = false) -> bool:
	if _waypoint_idx >= _waypoints.size():
		return true
	var target := _waypoints[_waypoint_idx]
	var to_target := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	var dist := to_target.length()
	if shrink_near_exit and _waypoint_idx == _waypoints.size() - 1 and _rig_root != null:
		if dist <= 1.2:
			var s_t := clampf(dist / 1.2, 0.05, 1.0)
			_rig_root.scale = Vector3.ONE * (_base_rig_scale * s_t)
	if dist <= 0.09:
		global_position = Vector3(target.x, 0.0, target.z)
		_waypoint_idx += 1
		if _waypoint_idx >= _waypoints.size():
			_reset_limbs()
			return true
		return false

	var dir := to_target / dist
	var rush_walk_mult := (1.3 if _is_rush_hour_active() else 1.0) * extra_speed_mult
	var step := minf(walk_speed * rush_walk_mult * delta, dist)
	global_position += dir * step
	var yaw := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, yaw, minf(1.0, delta * 12.0))

	_walk_phase += delta * 11.0 * rush_walk_mult
	var swing := sin(_walk_phase) * 0.55
	_leg_l.rotation.x = swing
	_leg_r.rotation.x = -swing
	if _held_item.visible:
		_arm_l.rotation.x = -0.55
		_arm_r.rotation.x = -0.55
	else:
		_arm_l.rotation.x = -swing * 0.8
		_arm_r.rotation.x = swing * 0.8
	_body_pivot.position.y = STAND_HIP_Y + absf(sin(_walk_phase)) * 0.025
	return false


func _process_waiting_at_counter(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 10.0))
	_idle_phase += delta
	_body_pivot.position.y = STAND_HIP_Y + sin(_idle_phase * 2.4) * 0.008
	if _bubble.visible:
		_bubble.position.y = _bubble_base_y + sin(_idle_phase * 2.8) * 0.035

	_patience_timer -= delta
	_update_patience_bar()
	if _patience_timer <= 0.0:
		_trigger_angry_leave()
		return

	# Only the front customer (Slot 0) accepts items
	if _queue_index != 0 or _remaining_qty <= 0:
		_serve_timer = 0.0
		return

	var p := _get_player()
	if p == null:
		_serve_timer = 0.0
		return

	if not _is_player_in_serve_zone(p):
		_serve_timer = 0.0
		return

	if not p.has_method("get_stack_count") or int(p.call("get_stack_count", _ordered_item)) <= 0:
		_serve_timer = 0.0
		return

	_serve_timer -= delta
	if _serve_timer <= 0.0:
		_serve_timer = get_effective_serve_interval()
		_try_serve_one(p)


func _is_player_in_serve_zone(p: Node3D) -> bool:
	var loop_node := _get_loop()
	if loop_node != null and loop_node.has_method("is_zone_active"):
		return bool(loop_node.call("is_zone_active", "counter_serve"))
	var serve_center := global_position + serve_check_offset
	var dx := p.global_position.x - serve_center.x
	var dz := p.global_position.z - serve_center.z
	return dx * dx + dz * dz <= serve_radius * serve_radius


func _try_serve_one(p: Node3D) -> void:
	if not p.has_method("remove_from_stack"):
		return
	var removed: int = int(p.call("remove_from_stack", _ordered_item, 1))
	if removed <= 0:
		return
	_apply_served_count(removed)


func _trigger_angry_leave() -> void:
	_patience_timer = 0.0
	_angry_comment_cursor = (_angry_comment_cursor + 1 + _rng.randi_range(0, ANGRY_COMMENTS.size() - 2)) % ANGRY_COMMENTS.size()
	_last_angry_comment = ANGRY_COMMENTS[_angry_comment_cursor]
	if _angry_label != null:
		_angry_label.text = _last_angry_comment
		_angry_label.position = Vector3(0.0, _bubble_base_y + 0.15, 0.0)
		_angry_label.modulate.a = 1.0
		_angry_label.outline_modulate.a = 1.0
		_angry_label.visible = true
	_angry_comment_timer = 1.4
	_state = State.LEAVING_ANGRY
	_update_bubble()
	_update_patience_bar_visibility()
	left_angry.emit(self, _last_angry_comment)


func _apply_served_count(removed: int) -> void:
	_remaining_qty = maxi(0, _remaining_qty - removed)
	_patience_timer = minf(_max_patience, _patience_timer + 5.0)
	_set_held_item_visible(true)
	_update_bubble()
	_update_patience_bar()
	order_updated.emit(_remaining_qty)
	_notify_order_changed(_remaining_qty)

	if _remaining_qty <= 0:
		_pending_payment = _compute_payment()
		_update_bubble()
		_update_patience_bar_visibility()
		order_served.emit(self, _pending_payment)


func _process_sitting_eating(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _target_yaw, minf(1.0, delta * 12.0))
	var rush_eat_rate := (1.0 / 0.75) if _is_rush_hour_active() else 1.0
	_idle_phase += delta * rush_eat_rate
	_body_pivot.position.y = SIT_HIP_Y + sin(_idle_phase * 5.0) * 0.012
	_arm_r.rotation.x = -0.85 + sin(_idle_phase * 7.5) * 0.25
	_arm_l.rotation.x = -0.60
	if _held_item != null:
		_held_item.position = Vector3(0.06, 0.42 + sin(_idle_phase * 7.5) * 0.05, 0.34)

	_eat_timer -= delta
	if _eat_timer <= 0.0:
		_record_service_in_game()
		payment_dropped.emit(_pending_payment, _cash_drop_pos)
		var freed_idx := _stool_index
		_stool_index = -1
		_set_standing_pose()
		_set_held_item_visible(false)
		stool_freed.emit(self, freed_idx)


func _set_standing_pose() -> void:
	if _body_pivot == null:
		return
	if _rig_root != null:
		_rig_root.position.y = 0.0
	_body_pivot.position = Vector3(0.0, STAND_HIP_Y, 0.0)
	_leg_l.position = Vector3(-0.12, STAND_HIP_Y, 0.0)
	_leg_r.position = Vector3(0.12, STAND_HIP_Y, 0.0)
	_leg_l.rotation.x = 0.0
	_leg_r.rotation.x = 0.0
	_arm_l.rotation.x = 0.0
	_arm_r.rotation.x = 0.0


func _set_sitting_pose() -> void:
	if _body_pivot == null:
		return
	if _rig_root != null:
		_rig_root.position.y = _sit_offset_y
	_body_pivot.position = Vector3(0.0, SIT_HIP_Y, 0.0)
	_leg_l.position = Vector3(-0.12, SIT_HIP_Y + 0.02, 0.06)
	_leg_r.position = Vector3(0.12, SIT_HIP_Y + 0.02, 0.06)
	_leg_l.rotation.x = -1.25
	_leg_r.rotation.x = -1.25
	_arm_l.rotation.x = -0.60
	_arm_r.rotation.x = -0.80


func _set_held_item_visible(vis: bool) -> void:
	if _held_item != null:
		_held_item.visible = vis
		_held_item.position = Vector3(0.0, 0.34, 0.34)


func _reset_limbs() -> void:
	_leg_l.rotation.x = 0.0
	_leg_r.rotation.x = 0.0
	_arm_l.rotation.x = 0.0
	_arm_r.rotation.x = 0.0
	_body_pivot.position.y = STAND_HIP_Y


func _compute_payment() -> Variant:
	var tables_qual := _get_station_level("tables", "quality")
	var tables_cap := _get_station_level("tables", "capacity")
	var table_mult := 1.0 + 0.06 * float(tables_qual - 1) + 0.05 * float(tables_cap - 1)
	var vip_mult := 2.5 if _char_type == "vip" else 1.0
	var tip_mult := 1.0
	var game := _get_game()
	if game != null and game.has_method("get_cleaner_tip_mult"):
		tip_mult = maxf(1.0, float(game.call("get_cleaner_tip_mult")))
	var total_mult: float = float(_ordered_qty) * table_mult * vip_mult * tip_mult

	if game != null and game.has_method("get_item_price_bn"):
		var bn: Variant = game.call("get_item_price_bn", _ordered_item)
		if bn is Object:
			if bn.has_method("mul_float"):
				var r: Variant = bn.call("mul_float", total_mult)
				if r != null:
					return r
			elif bn.has_method("multiply_float"):
				var r: Variant = bn.call("multiply_float", total_mult)
				if r != null:
					return r
			elif bn.has_method("scaled"):
				var r: Variant = bn.call("scaled", total_mult)
				if r != null:
					return r
			if bn.has_method("to_float"):
				var f: float = float(bn.call("to_float")) * total_mult
				if f <= 9.0e18:
					return maxi(1, int(round(f)))
			if bn.has_method("clone") and bn.has_method("normalize") and bn.get("mantissa") != null:
				var c: Object = bn.call("clone")
				c.set("mantissa", float(c.get("mantissa")) * total_mult)
				c.call("normalize")
				return c

	var unit_price := _get_item_price(_ordered_item)
	return maxi(1, int(round(float(unit_price) * total_mult)))


func _get_item_price(item_kind: String) -> int:
	var game := _get_game()
	if game != null:
		if game.has_method("get_item_price"):
			return maxi(1, int(game.call("get_item_price", item_kind)))
		if item_kind == "sandwich":
			var val: Variant = game.get("sandwich_price")
			if val != null:
				return maxi(1, int(val))
	match item_kind:
		"potato": return 20
		"egg": return 22
		"pickles": return 18
		"platter": return 40
		_: return 15


func _record_service_in_game() -> void:
	var game := _get_game()
	if game != null and game.has_method("record_customer_served"):
		game.call("record_customer_served", _ordered_item, _pending_payment)


func _notify_order_changed(remaining: int) -> void:
	var game := _get_game()
	if game != null and game.has_signal("order_changed"):
		game.emit_signal("order_changed", remaining)


func _is_rush_hour_active() -> bool:
	var game := _get_game()
	if game != null and game.has_method("is_rush_hour_active"):
		return bool(game.call("is_rush_hour_active"))
	return false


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


static func _ensure_default_bubble_textures() -> void:
	for qty in [1, 2, 3]:
		_get_bubble_texture("sandwich", qty)


static func _get_bubble_texture(item_kind: String, qty: int, is_vip: bool = false) -> ImageTexture:
	var key := "%s_%d%s" % [item_kind, qty, "_vip" if is_vip else ""]
	if _bubble_textures.has(key):
		return _bubble_textures[key] as ImageTexture
	var tex := _bake_bubble_texture(item_kind, qty, is_vip)
	_bubble_textures[key] = tex
	return tex


static func _bake_bubble_texture(item_kind: String, qty: int, is_vip: bool = false) -> ImageTexture:
	const W := 128
	const H := 148
	const SX := 192.0 / float(W)
	const SY := 224.0 / float(H)
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var col_ink := Color("#5C3D12") if is_vip else Color("#2A211B")
	var col_gold := Color("#E8B931")
	var col_cream := Color("#FFECAE") if is_vip else Color("#F4E8CC")
	var col_badge := Color("#B8402F")

	var bc := Vector2(96.0, 98.0)
	var br := 74.0
	var tail_top_y := 162.0
	var tail_tip_y := 214.0
	var tail_half_w := 22.0

	var badge_c := Vector2(152.0, 42.0)
	var badge_r := 30.0

	for py in H:
		for px in W:
			var p := Vector2((float(px) + 0.5) * SX, (float(py) + 0.5) * SY)

			var d_circ := p.distance_to(bc) - br
			var d_tail := _sd_triangle(p, Vector2(bc.x - tail_half_w, tail_top_y), Vector2(bc.x + tail_half_w, tail_top_y), Vector2(bc.x, tail_tip_y))
			var d_bubble := minf(d_circ, d_tail)

			var out_col := Color(0, 0, 0, 0)
			if d_bubble <= 4.5:
				var alpha := clampf(4.5 - d_bubble, 0.0, 1.0)
				if is_vip:
					if d_bubble > 1.2:
						out_col = col_ink
					elif d_bubble > -8.5:
						out_col = col_gold
					else:
						out_col = col_cream
				else:
					out_col = col_cream if d_bubble <= 0.0 else col_ink
				out_col.a = alpha

				var icon_col := _sample_food_icon_pixel(p - bc, item_kind)
				if icon_col.a > 0.0:
					out_col = icon_col

			var d_badge := p.distance_to(badge_c) - badge_r
			if d_badge <= 3.5:
				var b_alpha := clampf(3.5 - d_badge, 0.0, 1.0)
				var b_col := col_badge if d_badge <= 0.0 else (col_gold if is_vip else col_ink)
				b_col.a = b_alpha
				out_col = out_col.blend(b_col)

				if _is_badge_text_pixel(p - badge_c, qty):
					out_col = Color(1.0, 1.0, 1.0, 1.0)

			if out_col.a > 0.0:
				img.set_pixel(px, py, out_col)

	return ImageTexture.create_from_image(img)


static func _sample_food_icon_pixel(sp: Vector2, item_kind: String) -> Color:
	match item_kind:
		"potato":
			# Red fry cup + golden fry sticks
			if sp.y >= -4.0 and sp.y <= 30.0 and absf(sp.x) <= 26.0 - (sp.y + 4.0) * 0.25:
				return Color("#B8402F")
			if sp.y >= -28.0 and sp.y < -2.0:
				if (sp.x >= -21.0 and sp.x <= -13.0) or (sp.x >= -9.0 and sp.x <= -1.0) or (sp.x >= 2.0 and sp.x <= 10.0) or (sp.x >= 13.0 and sp.x <= 21.0):
					return Color("#E6B840")
			return Color(0, 0, 0, 0)
		"egg":
			# Dark pan + tomato base + sunny egg white & yolk
			var d_pan := sp.length()
			if d_pan <= 34.0 and d_pan > 28.0:
				return Color("#42494D")
			if d_pan <= 28.0:
				var d_w1 := (sp - Vector2(-6.0, 2.0)).length()
				var d_w2 := (sp - Vector2(8.0, -4.0)).length()
				if (sp - Vector2(-6.0, 2.0)).length() <= 7.0 or (sp - Vector2(8.0, -4.0)).length() <= 7.0:
					return Color("#E89224")
				if d_w1 <= 15.0 or d_w2 <= 14.0:
					return Color("#F5F0E3")
				return Color("#C8402F")
			if sp.x >= 24.0 and sp.x <= 46.0 and absf(sp.y) <= 5.0:
				return Color("#42494D")
			return Color(0, 0, 0, 0)
		"pickles":
			# Cream bowl + colorful turnip/chili/lemon pickles
			if sp.y >= 4.0 and sp.y <= 26.0 and absf(sp.x) <= 32.0 - (sp.y - 4.0) * 0.45:
				return Color("#5E676B")
			if (sp - Vector2(-12.0, -4.0)).length() <= 13.0:
				return Color("#B83254")
			if (sp - Vector2(12.0, -4.0)).length() <= 12.0:
				return Color("#DFB938")
			if (sp - Vector2(0.0, -10.0)).length() <= 11.0:
				return Color("#4D8834")
			return Color(0, 0, 0, 0)
		"platter":
			# Wide copper platter + ful bowl + bread + green salad
			if absf(sp.x) <= 42.0 and absf(sp.y - 6.0) <= 22.0:
				if (sp - Vector2(-16.0, 2.0)).length() <= 12.0:
					return Color("#7A5230")
				if (sp - Vector2(16.0, -2.0)).length() <= 12.0:
					return Color("#D9A75E")
				if (sp - Vector2(4.0, 14.0)).length() <= 10.0:
					return Color("#5A913B")
				return Color("#B5703A")
			return Color(0, 0, 0, 0)
		_:
			# Classic ful/taameya sandwich icon
			if absf(sp.x) <= 36.0 and sp.y >= 4.0 and sp.y <= 15.0:
				return Color("#B7833F")
			if absf(sp.x) <= 38.0 and sp.y >= -3.0 and sp.y < 5.0:
				return Color("#6B7A2E")
			if absf(sp.x) <= 35.0 and sp.y >= -13.0 and sp.y < -3.0:
				return Color("#D9A75E")
			if absf(sp.x) <= 24.0 and sp.y >= -20.0 and sp.y < -12.0:
				return Color("#E8BF78")
			if (sp - Vector2(-18.0, 1.0)).length() <= 4.0 or (sp - Vector2(14.0, 1.5)).length() <= 4.0:
				return Color("#C8402F")
			return Color(0, 0, 0, 0)


static func _is_badge_text_pixel(d: Vector2, qty: int) -> bool:
	var r := 2.4
	var x0 := Vector2(-10.0, 2.0)
	if _dist_seg(d, x0 + Vector2(-5, -5), x0 + Vector2(5, 6)) <= r:
		return true
	if _dist_seg(d, x0 + Vector2(5, -5), x0 + Vector2(-5, 6)) <= r:
		return true

	var n0 := Vector2(8.0, 0.0)
	match qty:
		1:
			if _dist_seg(d, n0 + Vector2(1, -10), n0 + Vector2(1, 9)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(-4, -5), n0 + Vector2(1, -10)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(-4, 9), n0 + Vector2(6, 9)) <= r:
				return true
		2:
			if _dist_seg(d, n0 + Vector2(-5, -6), n0 + Vector2(0, -10)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(0, -10), n0 + Vector2(5, -6)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(5, -6), n0 + Vector2(5, -1)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(5, -1), n0 + Vector2(-5, 9)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(-5, 9), n0 + Vector2(6, 9)) <= r:
				return true
		3:
			if _dist_seg(d, n0 + Vector2(-5, -7), n0 + Vector2(0, -10)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(0, -10), n0 + Vector2(5, -6)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(5, -6), n0 + Vector2(4, -1)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(4, -1), n0 + Vector2(-1, 0)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(-1, 0), n0 + Vector2(5, 2)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(5, 2), n0 + Vector2(5, 6)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(5, 6), n0 + Vector2(0, 9)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(0, 9), n0 + Vector2(-5, 6)) <= r:
				return true
		4:
			if _dist_seg(d, n0 + Vector2(3, -10), n0 + Vector2(3, 9)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(3, -10), n0 + Vector2(-5, 2)) <= r:
				return true
			if _dist_seg(d, n0 + Vector2(-5, 2), n0 + Vector2(6, 2)) <= r:
				return true
	return false


static func _dist_seg(p: Vector2, a: Vector2, b: Vector2) -> float:
	var pa := p - a
	var ba := b - a
	var denom := ba.dot(ba)
	var h := clampf(pa.dot(ba) / maxf(0.0001, denom), 0.0, 1.0)
	return (pa - ba * h).length()


static func _sd_triangle(p: Vector2, p0: Vector2, p1: Vector2, p2: Vector2) -> float:
	var e0 := p1 - p0
	var e1 := p2 - p1
	var e2 := p0 - p2
	var v0 := p - p0
	var v1 := p - p1
	var v2 := p - p2
	var pq0 := v0 - e0 * clampf(v0.dot(e0) / e0.dot(e0), 0.0, 1.0)
	var pq1 := v1 - e1 * clampf(v1.dot(e1) / e1.dot(e1), 0.0, 1.0)
	var pq2 := v2 - e2 * clampf(v2.dot(e2) / e2.dot(e2), 0.0, 1.0)
	var s := signf(e0.x * e2.y - e0.y * e2.x)
	var d := Vector2(
		minf(minf(pq0.dot(pq0), pq1.dot(pq1)), pq2.dot(pq2)),
		minf(minf(s * (v0.x * e0.y - v0.y * e0.x), s * (v1.x * e1.y - v1.y * e1.x)), s * (v2.x * e2.y - v2.y * e2.x))
	)
	return -sqrt(d.x) * signf(d.y)
