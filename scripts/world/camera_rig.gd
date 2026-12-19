@tool
extends Node3D

## Fixed-angle 3/4 perspective camera rig matching design/specs.md section 3:
## elevation 50 deg, azimuth 22 deg, vertical FOV 30 deg, distance 24+.
## Follows the Player node smoothly with exponential damping, zero rotation,
## zero camera shake, and smooth damped pinch/button zoom clamped around each
## stage's default distance while keeping the player framed.

const StageLayoutsScript := preload("res://scripts/world/stage_layouts.gd")

const MIN_ZOOM_FACTOR: float = 0.65
const MAX_ZOOM_FACTOR: float = 1.60
const ZOOM_DAMPING: float = 12.0
const ZOOM_STEP: float = 0.15

@export var elevation_deg: float = 50.0:
	set(value):
		elevation_deg = value
		_apply_camera_offset()

@export var azimuth_deg: float = 22.0:
	set(value):
		azimuth_deg = value
		_apply_camera_offset()

@export var fov_deg: float = 30.0:
	set(value):
		fov_deg = value
		_apply_camera_offset()

@export var distance: float = 24.0:
	set(value):
		distance = value
		_apply_camera_offset()

@export var target_y: float = 0.6
@export var follow_damping: float = 6.5
@export var target_path: NodePath = NodePath("../Player")
@export var default_target: Vector3 = Vector3(-0.4, 0.6, -1.4)
@export var clamp_to_alley: bool = true
@export var clamp_min_xz: Vector2 = Vector2(-5.0, -5.5)
@export var clamp_max_xz: Vector2 = Vector2(5.5, 5.5)

var _target: Node3D = null
var _camera: Camera3D = null
var _stage_tween: Tween = null
var _pan_tween: Tween = null
var _pan_target: Vector3 = Vector3.ZERO
var _pan_blend: float = 0.0

var _base_distance: float = 24.0
var _base_ortho_size: float = 22.0
var _use_ortho: bool = false
var _target_zoom: float = 1.0
var _current_zoom: float = 1.0
var _layout_bounds_min: Vector2 = Vector2(-6.5, -7.2)
var _layout_bounds_max: Vector2 = Vector2(6.5, 6.2)

## Look-ahead bias on the ground plane (x = right, z = towards the camera).
## Shifts the player slightly up-screen so the foreground (front wall, facades) stays in frame.
@export var target_bias_xz: Vector2 = Vector2(1.0, 2.75)


func _ready() -> void:
	if not is_in_group("camera_rig"):
		add_to_group("camera_rig")
	_camera = get_node_or_null("Camera3D") as Camera3D
	_base_distance = distance
	_apply_camera_offset()
	if Engine.is_editor_hint():
		return
	if _camera != null:
		_camera.current = true

	var game: Node = get_node_or_null("/root/Game") if is_inside_tree() else null
	if game != null:
		if game.has_method("get_stage_number"):
			var s: int = clampi(int(game.call("get_stage_number")), 1, 16)
			var layout: Dictionary = StageLayoutsScript.get_layout(s)
			# Orthographic framing is controlled by layout["camera_use_ortho"] (enabled for Stage 1 and Tiers 2-5).
			_use_ortho = bool(layout.get("camera_use_ortho", true))
			_base_ortho_size = _framed_height(layout)
			elevation_deg = float(layout.get("camera_elevation_deg", 50.0))
			azimuth_deg = float(layout.get("camera_azimuth_deg", 22.0))
			target_y = float(layout.get("camera_target_y", 0.6))
			_base_distance = float(layout["camera_distance"])
			target_bias_xz = layout.get("camera_bias_xz", target_bias_xz)
			_layout_bounds_min = layout["bounds_min_xz"]
			_layout_bounds_max = layout["bounds_max_xz"]
			clamp_min_xz = _rig_min_from_layout(layout)
			clamp_max_xz = _rig_max_from_layout(layout)
			_target_zoom = 1.0
			_current_zoom = 1.0
			distance = _base_distance
			_apply_camera_offset()
		if game.has_signal("stage_changed"):
			game.connect("stage_changed", Callable(self, "_on_stage_changed"))

	_resolve_target()
	if _target != null:
		global_position = _desired_rig_position(_target.global_position)
	else:
		global_position = default_target


func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		return

	if absf(_current_zoom - _target_zoom) > 0.0002:
		var zt: float = 1.0 - exp(-ZOOM_DAMPING * delta)
		_current_zoom = lerpf(_current_zoom, _target_zoom, zt)
	else:
		_current_zoom = _target_zoom

	var desired_dist: float = _base_distance * _current_zoom
	if absf(distance - desired_dist) > 0.0005:
		distance = desired_dist
	if _use_ortho and _camera != null:
		var desired_size: float = _base_ortho_size * _current_zoom
		if absf(_camera.size - desired_size) > 0.0005:
			_camera.size = desired_size

	if _target == null or not is_instance_valid(_target):
		_resolve_target()
	var base_goal: Vector3 = _desired_rig_position(_target.global_position) if _target != null else default_target
	var goal: Vector3 = base_goal
	if _pan_blend > 0.001:
		var pan_goal: Vector3 = _desired_rig_position(_pan_target)
		goal = base_goal.lerp(pan_goal, _pan_blend)
	var t: float = 1.0 - exp(-follow_damping * delta)
	global_position = global_position.lerp(goal, t)


func set_zoom_factor(factor: float, immediate: bool = false) -> void:
	_target_zoom = clampf(factor, MIN_ZOOM_FACTOR, MAX_ZOOM_FACTOR)
	if immediate:
		_current_zoom = _target_zoom
		distance = _base_distance * _current_zoom
		if _use_ortho and _camera != null:
			_camera.size = _base_ortho_size * _current_zoom


func scale_zoom_factor(mult: float) -> void:
	if mult <= 0.0 or not is_finite(mult):
		return
	_target_zoom = clampf(_target_zoom * mult, MIN_ZOOM_FACTOR, MAX_ZOOM_FACTOR)


func step_zoom_in() -> void:
	_target_zoom = clampf(_target_zoom - ZOOM_STEP, MIN_ZOOM_FACTOR, MAX_ZOOM_FACTOR)


func step_zoom_out() -> void:
	_target_zoom = clampf(_target_zoom + ZOOM_STEP, MIN_ZOOM_FACTOR, MAX_ZOOM_FACTOR)


func reset_zoom(immediate: bool = false) -> void:
	set_zoom_factor(1.0, immediate)


func get_zoom_factor() -> float:
	return _current_zoom


func get_target_zoom_factor() -> float:
	return _target_zoom


func get_base_distance() -> float:
	return _base_distance


func get_min_distance() -> float:
	return _base_distance * MIN_ZOOM_FACTOR


func get_max_distance() -> float:
	return _base_distance * MAX_ZOOM_FACTOR


func pan_briefly_to(world_pos: Vector3, hold_sec: float = 0.7) -> void:
	if Engine.is_editor_hint() or not is_inside_tree():
		return
	if _pan_tween != null and _pan_tween.is_valid():
		_pan_tween.kill()
	_pan_target = world_pos
	_pan_tween = create_tween()
	_pan_tween.tween_property(self, "_pan_blend", 1.0, 0.35) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_pan_tween.tween_interval(maxf(0.05, hold_sec))
	_pan_tween.tween_property(self, "_pan_blend", 0.0, 0.45) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _framed_height(layout: Dictionary) -> float:
	# KEEP_HEIGHT otherwise crops the cutaway's opposite corners on tall phones.
	var height := float(layout.get("camera_ortho_size", 22.0))
	if not layout.has("camera_min_width"):
		return height
	var size := get_viewport().get_visible_rect().size
	return maxf(height, layout.camera_min_width * size.y / maxf(size.x, 1.0))


func _on_stage_changed(stage_number: int, _stage_name: String, _is_transformation: bool) -> void:
	if not is_inside_tree():
		return
	var layout: Dictionary = StageLayoutsScript.get_layout(stage_number)
	var was_ortho: bool = _use_ortho
	_use_ortho = bool(layout.get("camera_use_ortho", true))
	var target_ortho := _framed_height(layout)
	var target_elev: float = float(layout.get("camera_elevation_deg", 50.0))
	var target_az: float = float(layout.get("camera_azimuth_deg", 22.0))
	var target_ty: float = float(layout.get("camera_target_y", 0.6))
	var target_dist: float = float(layout["camera_distance"])
	var target_bias: Vector2 = layout.get("camera_bias_xz", Vector2(1.0, 2.75))
	var target_min: Vector2 = _rig_min_from_layout(layout)
	var target_max: Vector2 = _rig_max_from_layout(layout)
	_layout_bounds_min = layout["bounds_min_xz"]
	_layout_bounds_max = layout["bounds_max_xz"]

	if _stage_tween != null and _stage_tween.is_valid():
		_stage_tween.kill()
	if was_ortho != _use_ortho:
		# Switching between Tier 1 perspective and Tier 2+ orthographic: snap projection/angle cleanly.
		_base_ortho_size = target_ortho
		elevation_deg = target_elev
		azimuth_deg = target_az
		target_y = target_ty
		_base_distance = target_dist
		target_bias_xz = target_bias
		clamp_min_xz = target_min
		clamp_max_xz = target_max
		distance = _base_distance * _current_zoom
		_apply_camera_offset()
		return
	_stage_tween = create_tween()
	_stage_tween.set_parallel(true)
	_stage_tween.tween_property(self, "_base_ortho_size", target_ortho, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stage_tween.tween_property(self, "elevation_deg", target_elev, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stage_tween.tween_property(self, "azimuth_deg", target_az, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stage_tween.tween_property(self, "target_y", target_ty, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stage_tween.tween_property(self, "_base_distance", target_dist, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stage_tween.tween_property(self, "target_bias_xz", target_bias, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stage_tween.tween_property(self, "clamp_min_xz", target_min, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_stage_tween.tween_property(self, "clamp_max_xz", target_max, 0.8) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _rig_min_from_layout(layout: Dictionary) -> Vector2:
	var bmin: Vector2 = layout["bounds_min_xz"]
	if bool(layout.get("camera_use_ortho", int(layout.get("tier", 1)) >= 2)):
		var bmax: Vector2 = layout["bounds_max_xz"]
		return Vector2(0.0, (bmin.y + bmax.y) * 0.5)
	return bmin + Vector2(1.5, 1.7)


func _rig_max_from_layout(layout: Dictionary) -> Vector2:
	var bmax: Vector2 = layout["bounds_max_xz"]
	if bool(layout.get("camera_use_ortho", int(layout.get("tier", 1)) >= 2)):
		var bmin: Vector2 = layout["bounds_min_xz"]
		return Vector2(0.0, (bmin.y + bmax.y) * 0.5)
	return bmax - Vector2(1.1, 0.7)


func _resolve_target() -> void:
	if not target_path.is_empty():
		var n: Node = get_node_or_null(target_path)
		if n is Node3D:
			_target = n as Node3D
			return
	var parent_node: Node = get_parent()
	if parent_node != null:
		var p: Node = parent_node.get_node_or_null("Player")
		if p is Node3D:
			_target = p as Node3D
			return
	var grouped: Node = get_tree().get_first_node_in_group("player")
	if grouped is Node3D:
		_target = grouped as Node3D


func _desired_rig_position(world_pos: Vector3) -> Vector3:
	var x: float = world_pos.x
	var z: float = world_pos.z
	var bias: Vector2 = target_bias_xz
	if clamp_to_alley:
		var min_x: float = clamp_min_xz.x
		var min_z: float = clamp_min_xz.y
		var max_x: float = clamp_max_xz.x
		var max_z: float = clamp_max_xz.y
		if _current_zoom < 1.0:
			# Relax edge inset when zoomed in so the player stays well-framed near stations/walls.
			var zoom_frac: float = clampf((1.0 - _current_zoom) / (1.0 - MIN_ZOOM_FACTOR), 0.0, 1.0)
			var relax: float = zoom_frac * 0.75
			min_x = lerpf(min_x, _layout_bounds_min.x, relax)
			min_z = lerpf(min_z, _layout_bounds_min.y, relax)
			max_x = lerpf(max_x, _layout_bounds_max.x, relax)
			max_z = lerpf(max_z, _layout_bounds_max.y, relax)
			if _use_ortho:
				bias = bias.lerp(Vector2.ZERO, zoom_frac)
		x = clampf(x, min_x, max_x)
		z = clampf(z, min_z, max_z)
	x += bias.x
	z += bias.y
	return Vector3(x, target_y, z)


func _apply_camera_offset() -> void:
	if _camera == null:
		_camera = get_node_or_null("Camera3D") as Camera3D
	if _camera == null:
		return
	var elev: float = deg_to_rad(elevation_deg)
	var az: float = deg_to_rad(azimuth_deg)
	var cos_e: float = cos(elev)
	var offset := Vector3(
		distance * cos_e * sin(az),
		distance * sin(elev),
		distance * cos_e * cos(az)
	)
	if _use_ortho:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.size = _base_ortho_size * _current_zoom
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = fov_deg
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.near = 0.5
	_camera.far = 140.0
	_camera.transform = Transform3D(Basis.looking_at(-offset, Vector3.UP), offset)
