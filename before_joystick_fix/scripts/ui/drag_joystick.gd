extends Control

## Floating virtual drag joystick (200 px base, 88 px knob) + two-finger pinch-to-zoom.
## - Tracks the exact same finger index from press until THAT finger lifts, anywhere on screen
##   (even across UI buttons and outside BASE_RADIUS, with smooth base-follow).
## - Other fingers pressing/lifting, UI button taps by another finger, or canceled events for
##   unrelated indices never interrupt walking.
## - Two non-UI fingers pinching zoom the CameraRig smoothly (0.65x..1.60x) while suspending
##   player movement until all fingers lift (preventing any sudden jump on release).
## - Zero per-frame / per-event allocations in hot paths.

const BASE_RADIUS: float = 100.0
const KNOB_RADIUS: float = 44.0
const DEADZONE: float = 0.08
const PINCH_MIN_SPAN: float = 20.0
const PINCH_FINGER_MOVE_MIN: float = 18.0
const PINCH_SPAN_DELTA_MIN: float = 24.0
const CANCELED_RECOVER_WINDOW_MSEC: int = 600

const BASE_FILL := Color(0.957, 0.910, 0.800, 0.16)
const BASE_BORDER := Color(0.957, 0.910, 0.800, 0.72)
const KNOB_FILL := Color(0.937, 0.886, 0.769, 0.86)
const KNOB_BORDER := Color(0.165, 0.129, 0.106, 0.35)

@export var blocked_controls: Array[NodePath] = []

var _input_blocked: bool = false
var _active: bool = false
var _touch_index: int = -1
var _mouse_active: bool = false
var _has_dragged_past_deadzone: bool = false
var _origin: Vector2 = Vector2.ZERO
var _knob_pos: Vector2 = Vector2.ZERO
var _vector: Vector2 = Vector2.ZERO

# Multi-touch tracking (indexed by pointer id)
var _touches: Dictionary = {}          # int -> Vector2 (canvas local pos)
var _touch_start_pos: Dictionary = {}  # int -> Vector2 (canvas local pos)
var _blocked_touches: Dictionary = {}  # int -> Control (HUD button pressed by this finger)

# Pinch-to-zoom state
var _pinch_active: bool = false
var _pinch_idx_a: int = -1
var _pinch_idx_b: int = -1
var _pinch_prev_span: float = 0.0
var _pinch_suspended_until_all_up: bool = false

# Pending pinch detection while already walking (distinguishes 2nd-finger tap vs intentional pinch)
var _pinch_candidate_active: bool = false
var _pinch_candidate_idx: int = -1
var _pinch_candidate_start_span: float = 0.0

# Recovery guard if Android sends a spurious ACTION_CANCEL while the tracked finger stays down
var _last_canceled_touch_index: int = -1
var _last_canceled_msec: int = -10000

# Cached references (avoid per-event tree queries / Array allocations)
var _camera_rig: Node = null
var _modal_cache: Array[CanvasItem] = []
var _blocked_cache: Array[Control] = []
var _blocked_paths_count: int = -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not is_in_group("joystick"):
		add_to_group("joystick")
	call_deferred("_refresh_caches")


func _notification(what: int) -> void:
	# Only true application pause ends an active drag (NOT transient WM_WINDOW_FOCUS_OUT on Android).
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_reset_all_touch_state()


func register_modal(modal: CanvasItem) -> void:
	if modal != null and not _modal_cache.has(modal):
		_modal_cache.append(modal)


func register_blocked_control(ctrl: Control) -> void:
	if ctrl == null:
		return
	var rel_path: NodePath = get_path_to(ctrl)
	if not blocked_controls.has(rel_path):
		blocked_controls.append(rel_path)
	if not _blocked_cache.has(ctrl):
		_blocked_cache.append(ctrl)
	_blocked_paths_count = blocked_controls.size()


func set_input_blocked(blocked: bool) -> void:
	_input_blocked = blocked
	if blocked:
		_reset_all_touch_state()


func is_input_blocked() -> bool:
	if _input_blocked:
		return true
	for i in range(_modal_cache.size()):
		var node: CanvasItem = _modal_cache[i]
		if is_instance_valid(node) and node.visible:
			return true
	return false


func is_pinching() -> bool:
	return _pinch_active


func get_tracked_touch_index() -> int:
	return _touch_index


func get_vector() -> Vector2:
	if _pinch_active or _pinch_suspended_until_all_up:
		return Vector2.ZERO
	return _vector


func _refresh_caches() -> void:
	_modal_cache.clear()
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group("ui_modal"):
			if n is CanvasItem:
				_modal_cache.append(n as CanvasItem)
		_camera_rig = get_tree().get_first_node_in_group("camera_rig")
	_rebuild_blocked_cache()


func _rebuild_blocked_cache() -> void:
	_blocked_cache.clear()
	for i in range(blocked_controls.size()):
		var ctrl := get_node_or_null(blocked_controls[i]) as Control
		if ctrl != null and not _blocked_cache.has(ctrl):
			_blocked_cache.append(ctrl)
	_blocked_paths_count = blocked_controls.size()


func _get_camera_rig() -> Node:
	if _camera_rig == null or not is_instance_valid(_camera_rig):
		if is_inside_tree():
			_camera_rig = get_tree().get_first_node_in_group("camera_rig")
	return _camera_rig


func _input(event: InputEvent) -> void:
	if is_input_blocked():
		if _active or _pinch_active or not _touches.is_empty() or not _blocked_touches.is_empty():
			_reset_all_touch_state()
		return

	if event is InputEventScreenTouch:
		_handle_screen_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event as InputEventScreenDrag)
	elif event is InputEventMouseButton:
		_handle_mouse_button(event as InputEventMouseButton)
	elif event is InputEventMouseMotion:
		_handle_mouse_motion(event as InputEventMouseMotion)


func _handle_screen_touch(touch: InputEventScreenTouch) -> void:
	var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position

	if touch.pressed:
		# A canceled flag on a press event is anomalous; never kill an active drag because of it.
		if touch.canceled:
			return

		var blocked_ctrl: Control = _get_blocked_control_at(touch.position)
		if blocked_ctrl != null:
			_blocked_touches[touch.index] = blocked_ctrl
			return

		_blocked_touches.erase(touch.index)
		_touches[touch.index] = local_pos
		_touch_start_pos[touch.index] = local_pos

		if _pinch_suspended_until_all_up:
			if _touches.size() >= 2 and not _pinch_active:
				_begin_pinch_from_active_touches()
			return

		if _touches.size() == 1:
			if not _active:
				_last_canceled_touch_index = -1
				_begin_drag(local_pos, touch.index, false)
		elif _touches.size() >= 2:
			if _pinch_active:
				return
			if not _active or not _has_dragged_past_deadzone:
				# Fresh two-finger touch before walking started -> immediately enter pinch mode.
				_suspend_joystick_for_pinch()
				_begin_pinch_from_active_touches()
			else:
				# Already actively walking: do NOT stop the walk on a quick 2nd-finger tap.
				# Monitor for intentional pinch movement instead.
				if _touches.has(_touch_index):
					_pinch_candidate_active = true
					_pinch_candidate_idx = touch.index
					var primary_pos: Vector2 = _touches[_touch_index]
					_pinch_candidate_start_span = primary_pos.distance_to(local_pos)
		return

	# Release or canceled event (touch.pressed == false)
	if _blocked_touches.has(touch.index):
		var pressed_ctrl: Control = _blocked_touches[touch.index] as Control
		_blocked_touches.erase(touch.index)
		# Multi-touch HUD button tap support: if the joystick finger is active (occupying Godot's
		# single emulated mouse pointer), ensure a clean tap on a non-disabled HUD button by a
		# second finger still triggers even if the emulated mouse moved back to the joystick finger.
		if not touch.canceled and _active and not _mouse_active and touch.index != _touch_index:
			if pressed_ctrl is BaseButton and is_instance_valid(pressed_ctrl):
				var btn := pressed_ctrl as BaseButton
				if not btn.disabled and _is_point_in_control(btn, touch.position):
					if btn.button_pressed:
						# Godot's own emulation is already pressing/releasing this button; let it fire once.
						pass
					else:
						btn.emit_signal("pressed")
		return

	_touches.erase(touch.index)
	_touch_start_pos.erase(touch.index)

	if _pinch_candidate_active and touch.index == _pinch_candidate_idx:
		_pinch_candidate_active = false
		_pinch_candidate_idx = -1

	if _pinch_active:
		if touch.index == _pinch_idx_a or touch.index == _pinch_idx_b:
			_pinch_active = false
			_pinch_idx_a = -1
			_pinch_idx_b = -1
			_pinch_prev_span = 0.0
			_pinch_suspended_until_all_up = not _touches.is_empty()
			_vector = Vector2.ZERO
			queue_redraw()
		return

	if _pinch_suspended_until_all_up:
		if _touches.is_empty():
			_pinch_suspended_until_all_up = false
		return

	# Canceled or release for any index other than the tracked joystick finger must NEVER stop walking.
	if touch.index != _touch_index:
		return

	if _active and not _mouse_active:
		if touch.canceled:
			# Android OS gesture cancel on the tracked finger: stop safely so movement doesn't stick,
			# but remember the index briefly in case drags keep arriving (spurious cancel).
			_last_canceled_touch_index = touch.index
			_last_canceled_msec = Time.get_ticks_msec()
		else:
			_last_canceled_touch_index = -1
		_end_drag()


func _handle_screen_drag(drag: InputEventScreenDrag) -> void:
	if _blocked_touches.has(drag.index):
		return

	var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * drag.position
	if _touches.has(drag.index):
		_touches[drag.index] = local_pos

	if _pinch_active:
		if drag.index == _pinch_idx_a or drag.index == _pinch_idx_b:
			_update_pinch()
		_vector = Vector2.ZERO
		return

	if _pinch_suspended_until_all_up:
		_vector = Vector2.ZERO
		return

	# Check whether a 2nd finger while walking turned into an intentional pinch gesture.
	if _pinch_candidate_active and _active and not _mouse_active:
		if _touches.has(_touch_index) and _touches.has(_pinch_candidate_idx):
			var p_primary: Vector2 = _touches[_touch_index]
			var p_second: Vector2 = _touches[_pinch_candidate_idx]
			var start_second: Vector2 = _touch_start_pos.get(_pinch_candidate_idx, p_second)
			var second_moved: float = p_second.distance_to(start_second)
			var span_delta: float = absf(p_primary.distance_to(p_second) - _pinch_candidate_start_span)
			if second_moved >= PINCH_FINGER_MOVE_MIN and span_delta >= PINCH_SPAN_DELTA_MIN:
				var idx_a: int = _touch_index
				var idx_b: int = _pinch_candidate_idx
				_pinch_candidate_active = false
				_pinch_candidate_idx = -1
				_suspend_joystick_for_pinch()
				_begin_pinch_pair(idx_a, idx_b)
				_update_pinch()
				return

	if _active and not _mouse_active and drag.index == _touch_index:
		_update_drag(local_pos)
		return

	# Seamless recovery if Android sent a spurious cancel on the tracked finger while still dragging.
	if not _active and not _mouse_active and drag.index == _last_canceled_touch_index:
		if (Time.get_ticks_msec() - _last_canceled_msec) <= CANCELED_RECOVER_WINDOW_MSEC:
			_last_canceled_touch_index = -1
			_touches[drag.index] = local_pos
			_touch_start_pos[drag.index] = local_pos
			_begin_drag(local_pos, drag.index, false)


func _handle_mouse_button(mb: InputEventMouseButton) -> void:
	if mb.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
		var rig: Node = _get_camera_rig()
		if rig != null and rig.has_method("step_zoom_in"):
			rig.call("step_zoom_in")
		return
	if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
		var rig: Node = _get_camera_rig()
		if rig != null and rig.has_method("step_zoom_out"):
			rig.call("step_zoom_out")
		return
	if _pinch_active or _pinch_suspended_until_all_up or not _touches.is_empty():
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			if not _active and _get_blocked_control_at(mb.position) == null:
				var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * mb.position
				_begin_drag(local_pos, -1, true)
		else:
			if _active and _mouse_active:
				_end_drag()


func _handle_mouse_motion(mm: InputEventMouseMotion) -> void:
	if mm.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if _active and _mouse_active and not _pinch_active:
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * mm.position
		_update_drag(local_pos)


func _begin_pinch_from_active_touches() -> void:
	var idx_a: int = -1
	var idx_b: int = -1
	for k in _touches.keys():
		var ki: int = int(k)
		if idx_a == -1:
			idx_a = ki
		elif idx_b == -1:
			idx_b = ki
			break
	if idx_a != -1 and idx_b != -1:
		_begin_pinch_pair(idx_a, idx_b)


func _begin_pinch_pair(idx_a: int, idx_b: int) -> void:
	if not _touches.has(idx_a) or not _touches.has(idx_b):
		return
	var pos_a: Vector2 = _touches[idx_a]
	var pos_b: Vector2 = _touches[idx_b]
	_pinch_active = true
	_pinch_idx_a = idx_a
	_pinch_idx_b = idx_b
	_pinch_prev_span = pos_a.distance_to(pos_b)
	_vector = Vector2.ZERO
	queue_redraw()


func _update_pinch() -> void:
	if not _touches.has(_pinch_idx_a) or not _touches.has(_pinch_idx_b):
		return
	var pos_a: Vector2 = _touches[_pinch_idx_a]
	var pos_b: Vector2 = _touches[_pinch_idx_b]
	var new_span: float = pos_a.distance_to(pos_b)
	if _pinch_prev_span >= PINCH_MIN_SPAN and new_span >= PINCH_MIN_SPAN:
		var scale_mult: float = clampf(_pinch_prev_span / new_span, 0.75, 1.35)
		var rig: Node = _get_camera_rig()
		if rig != null and rig.has_method("scale_zoom_factor"):
			rig.call("scale_zoom_factor", scale_mult)
	if new_span >= PINCH_MIN_SPAN:
		_pinch_prev_span = new_span


func _suspend_joystick_for_pinch() -> void:
	_active = false
	_touch_index = -1
	_mouse_active = false
	_has_dragged_past_deadzone = false
	_vector = Vector2.ZERO
	_pinch_candidate_active = false
	_pinch_candidate_idx = -1
	queue_redraw()


func _begin_drag(pos: Vector2, touch_idx: int, is_mouse: bool) -> void:
	_active = true
	_touch_index = touch_idx
	_mouse_active = is_mouse
	_has_dragged_past_deadzone = false
	_origin = pos
	_knob_pos = pos
	_vector = Vector2.ZERO
	queue_redraw()


func _update_drag(pos: Vector2) -> void:
	var delta: Vector2 = pos - _origin
	var dist: float = delta.length()
	if dist > BASE_RADIUS:
		# Smoothly follow finger outside BASE_RADIUS so direction reversal is instant and never drops.
		var dir: Vector2 = delta / dist
		_origin = pos - dir * BASE_RADIUS
		delta = dir * BASE_RADIUS
		dist = BASE_RADIUS

	_knob_pos = _origin + delta
	var norm: float = dist / BASE_RADIUS
	if norm <= DEADZONE:
		_vector = Vector2.ZERO
	else:
		_has_dragged_past_deadzone = true
		var scaled: float = (norm - DEADZONE) / (1.0 - DEADZONE)
		_vector = (delta / dist) * minf(scaled, 1.0)
	queue_redraw()


func _end_drag() -> void:
	if not _active and _touch_index == -1 and not _mouse_active and _vector == Vector2.ZERO:
		return
	_active = false
	_touch_index = -1
	_mouse_active = false
	_has_dragged_past_deadzone = false
	_pinch_candidate_active = false
	_pinch_candidate_idx = -1
	_vector = Vector2.ZERO
	queue_redraw()


func _reset_all_touch_state() -> void:
	_touches.clear()
	_touch_start_pos.clear()
	_blocked_touches.clear()
	_pinch_active = false
	_pinch_idx_a = -1
	_pinch_idx_b = -1
	_pinch_prev_span = 0.0
	_pinch_suspended_until_all_up = false
	_pinch_candidate_active = false
	_pinch_candidate_idx = -1
	_last_canceled_touch_index = -1
	_end_drag()


func _is_over_blocked(viewport_pos: Vector2) -> bool:
	return _get_blocked_control_at(viewport_pos) != null


func _get_blocked_control_at(viewport_pos: Vector2) -> Control:
	if _blocked_paths_count != blocked_controls.size():
		_rebuild_blocked_cache()
	for i in range(_blocked_cache.size()):
		var ctrl: Control = _blocked_cache[i]
		if is_instance_valid(ctrl) and ctrl.is_visible_in_tree():
			if _is_point_in_control(ctrl, viewport_pos):
				return ctrl
	return null


func _is_point_in_control(ctrl: Control, viewport_pos: Vector2) -> bool:
	var local_p: Vector2 = ctrl.get_global_transform_with_canvas().affine_inverse() * viewport_pos
	return local_p.x >= 0.0 and local_p.y >= 0.0 and local_p.x <= ctrl.size.x and local_p.y <= ctrl.size.y


func _draw() -> void:
	if not _active or _pinch_active:
		return
	draw_circle(_origin, BASE_RADIUS, BASE_FILL)
	draw_arc(_origin, BASE_RADIUS, 0.0, TAU, 48, BASE_BORDER, 4.0, true)
	draw_circle(_knob_pos, KNOB_RADIUS, KNOB_FILL)
	draw_arc(_knob_pos, KNOB_RADIUS, 0.0, TAU, 36, KNOB_BORDER, 3.0, true)
