extends Control

## Floating virtual drag joystick (200 px base, 88 px knob) + two-finger pinch-to-zoom.
## Contract:
## - Tracks ONE touch index from press until THAT finger lifts (non-canceled), anywhere on screen
##   (even across HUD buttons, edges, and outside BASE_RADIUS, with smooth base-follow).
## - Ignores all other fingers while actively walking (taps, resting palm/thumb, UI taps/holds).
## - Never converts an actively-walking joystick finger into a pinch; pinch only starts when both
##   fingers are non-joystick fingers OR when the joystick finger is still inside the deadzone.
## - Never leaves movement dead after a pinch ends: if a finger remains down, walking resumes
##   cleanly from its current position (zero jump).
## - On OS ACTION_CANCEL (canceled=true) for the tracked finger, holds the last vector for a short
##   grace period (1.5 s) and resumes if drags/touches return, stopping cleanly if grace expires,
##   a real release arrives, input is blocked, or the app pauses.
## - Real mouse events never interrupt an active touch drag.
## - Allocation-free fixed-size debug ring buffer (40 entries) for diagnosing touch transitions.

const BASE_RADIUS: float = 100.0
const KNOB_RADIUS: float = 44.0
const DEADZONE: float = 0.08
const PINCH_MIN_SPAN: float = 20.0
const CANCEL_GRACE_MSEC: int = 1500
const DEBUG_RING_SIZE: int = 40

const BASE_FILL := Color(0.957, 0.910, 0.800, 0.16)
const BASE_BORDER := Color(0.957, 0.910, 0.800, 0.72)
const KNOB_FILL := Color(0.937, 0.886, 0.769, 0.86)
const KNOB_BORDER := Color(0.165, 0.129, 0.106, 0.35)

enum DebugEventType {
	TOUCH_DOWN = 0,
	TOUCH_UP = 1,
	TOUCH_CANCEL = 2,
	DRAG = 3,
	MOUSE_BTN = 4,
	GRACE_START = 5,
	GRACE_RESUME = 6,
	GRACE_EXPIRE = 7,
	PINCH_START = 8,
	PINCH_END = 9,
	END_DRAG = 10,
	RESET_ALL = 11,
}

const DEBUG_TYPE_NAMES: PackedStringArray = [
	"T_DOWN",
	"T_UP",
	"T_CANCEL",
	"DRAG",
	"M_BTN",
	"GRACE_START",
	"GRACE_RESUME",
	"GRACE_EXPIRE",
	"PINCH_START",
	"PINCH_END",
	"END_DRAG",
	"RESET_ALL",
]

@export var blocked_controls: Array[NodePath] = []
@export var debug_logging: bool = false

var _input_blocked: bool = false
var _active: bool = false
var _touch_index: int = -1
var _mouse_active: bool = false
var _has_dragged_past_deadzone: bool = false
var _origin: Vector2 = Vector2.ZERO
var _knob_pos: Vector2 = Vector2.ZERO
var _vector: Vector2 = Vector2.ZERO

# Multi-touch tracking (indexed by pointer id)
var _touches: Dictionary = {}                 # int -> Vector2 (canvas local pos)
var _touch_start_pos: Dictionary = {}         # int -> Vector2 (canvas local pos)
var _blocked_touches: Dictionary = {}         # int -> Control (HUD button pressed by this finger)
var _multitouch_down_buttons: Dictionary = {} # int -> BaseButton (for 2nd-finger hold-to-upgrade)

# Pinch-to-zoom state
var _pinch_active: bool = false
var _pinch_idx_a: int = -1
var _pinch_idx_b: int = -1
var _pinch_prev_span: float = 0.0

# Cancel grace guard for Android spurious ACTION_CANCEL on the tracked finger
var _cancel_grace_active: bool = false
var _cancel_grace_index: int = -1
var _cancel_grace_until_msec: int = 0

# Cached references (avoid per-event tree queries / Array allocations)
var _camera_rig: Node = null
var _modal_cache: Array[CanvasItem] = []
var _blocked_cache: Array[Control] = []
var _blocked_paths_count: int = -1

# Allocation-free fixed-size debug ring buffer
var _dbg_ticks: PackedInt64Array = PackedInt64Array()
var _dbg_types: PackedInt32Array = PackedInt32Array()
var _dbg_indices: PackedInt32Array = PackedInt32Array()
var _dbg_flags: PackedInt32Array = PackedInt32Array()
var _dbg_reasons: PackedStringArray = PackedStringArray()
var _dbg_head: int = 0
var _dbg_count: int = 0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not is_in_group("joystick"):
		add_to_group("joystick")
	_init_debug_ring()
	call_deferred("_refresh_caches")


func _init_debug_ring() -> void:
	_dbg_ticks.resize(DEBUG_RING_SIZE)
	_dbg_types.resize(DEBUG_RING_SIZE)
	_dbg_indices.resize(DEBUG_RING_SIZE)
	_dbg_flags.resize(DEBUG_RING_SIZE)
	_dbg_reasons.resize(DEBUG_RING_SIZE)
	for i in range(DEBUG_RING_SIZE):
		_dbg_ticks[i] = 0
		_dbg_types[i] = 0
		_dbg_indices[i] = -1
		_dbg_flags[i] = 0
		_dbg_reasons[i] = ""
	_dbg_head = 0
	_dbg_count = 0


func _record_debug(evt_type: int, idx: int, flags: int, reason: String) -> void:
	var slot: int = _dbg_head
	_dbg_ticks[slot] = Time.get_ticks_msec()
	_dbg_types[slot] = evt_type
	_dbg_indices[slot] = idx
	_dbg_flags[slot] = flags
	_dbg_reasons[slot] = reason
	_dbg_head = (slot + 1) % DEBUG_RING_SIZE
	if _dbg_count < DEBUG_RING_SIZE:
		_dbg_count += 1
	if debug_logging:
		var tname: String = DEBUG_TYPE_NAMES[evt_type] if (evt_type >= 0 and evt_type < DEBUG_TYPE_NAMES.size()) else str(evt_type)
		print("[DragJoystick %d] %s idx=%d flags=%d reason=%s active=%s tracked=%d" % [
			_dbg_ticks[slot], tname, idx, flags, reason, str(_active), _touch_index
		])


func get_debug_ring_count() -> int:
	return _dbg_count


func dump_debug_ring() -> String:
	var lines: PackedStringArray = PackedStringArray()
	var start: int = (_dbg_head - _dbg_count + DEBUG_RING_SIZE) % DEBUG_RING_SIZE
	for i in range(_dbg_count):
		var slot: int = (start + i) % DEBUG_RING_SIZE
		var et: int = _dbg_types[slot]
		var tname: String = DEBUG_TYPE_NAMES[et] if (et >= 0 and et < DEBUG_TYPE_NAMES.size()) else str(et)
		var f: int = _dbg_flags[slot]
		var pressed_f: int = f & 1
		var canceled_f: int = (f >> 1) & 1
		lines.append("%d | %s | idx=%d | p=%d c=%d | %s" % [
			_dbg_ticks[slot], tname, _dbg_indices[slot], pressed_f, canceled_f, _dbg_reasons[slot]
		])
	return "\n".join(lines)


func print_debug_ring() -> void:
	print("=== DragJoystick Debug Ring (%d events) ===\n%s" % [_dbg_count, dump_debug_ring()])


func _process(_delta: float) -> void:
	if _active or _pinch_active or _cancel_grace_active or not _touches.is_empty() or not _blocked_touches.is_empty():
		if is_input_blocked():
			_reset_all_touch_state("modal_visible")
			return

	if _cancel_grace_active:
		if Time.get_ticks_msec() >= _cancel_grace_until_msec:
			var grace_idx: int = _cancel_grace_index
			_cancel_grace_active = false
			_cancel_grace_index = -1
			_record_debug(DebugEventType.GRACE_EXPIRE, grace_idx, 2, "cancel_grace_expired")
			_end_drag("cancel_grace_expired")


func _notification(what: int) -> void:
	# True application pause or app focus loss ends an active drag (NOT transient WM_WINDOW_FOCUS_OUT on Android).
	if what == NOTIFICATION_APPLICATION_PAUSED:
		_reset_all_touch_state("app_paused")
	elif what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_reset_all_touch_state("app_focus_out")


func release_all_input(reason: String = "release") -> void:
	if _active or _pinch_active or _cancel_grace_active or not _touches.is_empty() or not _blocked_touches.is_empty() or not _multitouch_down_buttons.is_empty() or _vector != Vector2.ZERO:
		_reset_all_touch_state(reason)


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
		_reset_all_touch_state("set_input_blocked")


func is_input_blocked() -> bool:
	if _input_blocked:
		return true
	for i in range(_modal_cache.size()):
		var node: CanvasItem = _modal_cache[i]
		if is_instance_valid(node) and node.visible and node.is_visible_in_tree():
			return true
	return false


func is_pinching() -> bool:
	return _pinch_active


func is_in_cancel_grace() -> bool:
	return _cancel_grace_active


func get_tracked_touch_index() -> int:
	return _touch_index


func get_vector() -> Vector2:
	if _pinch_active and not _active:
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
		if _active or _pinch_active or _cancel_grace_active or not _touches.is_empty() or not _blocked_touches.is_empty():
			_reset_all_touch_state("input_blocked")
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
	var flags: int = (1 if touch.pressed else 0) | (2 if touch.canceled else 0)

	if touch.pressed:
		# A canceled flag on a press event is anomalous; never kill an active drag because of it.
		if touch.canceled:
			_record_debug(DebugEventType.TOUCH_CANCEL, touch.index, flags, "anomalous_pressed_cancel")
			return

		var blocked_ctrl: Control = _get_blocked_control_at(touch.position)
		if blocked_ctrl != null:
			_blocked_touches[touch.index] = blocked_ctrl
			_record_debug(DebugEventType.TOUCH_DOWN, touch.index, flags, "blocked_hud")
			# Multi-touch HUD button press/hold support while walking (emulated mouse is owned by finger 0).
			if _active and not _mouse_active and touch.index != _touch_index:
				if blocked_ctrl is BaseButton and is_instance_valid(blocked_ctrl):
					var btn := blocked_ctrl as BaseButton
					if not btn.disabled and not btn.button_pressed:
						_multitouch_down_buttons[touch.index] = btn
						btn.emit_signal("button_down")
			return

		_blocked_touches.erase(touch.index)
		_touches[touch.index] = local_pos
		_touch_start_pos[touch.index] = local_pos
		_record_debug(DebugEventType.TOUCH_DOWN, touch.index, flags, "floor")

		# If we were holding movement during OS cancel grace, resume cleanly on this touch!
		if _cancel_grace_active:
			_cancel_grace_active = false
			_cancel_grace_index = -1
			if _active and not _mouse_active and touch.index == _touch_index:
				_record_debug(DebugEventType.GRACE_RESUME, touch.index, flags, "press_same_index")
				_update_drag(local_pos)
			else:
				_record_debug(DebugEventType.GRACE_RESUME, touch.index, flags, "press_new_index")
				_begin_drag(local_pos, touch.index, false)
			return

		if _active and _mouse_active:
			# Touch takes priority over any desktop mouse drag.
			_end_drag("touch_override")

		if not _active:
			if _pinch_active:
				return
			if _touches.size() == 1:
				_begin_drag(local_pos, touch.index, false)
			elif _touches.size() >= 2:
				_begin_pinch_from_non_joystick_touches()
		else:
			# Already tracking _touch_index (touch drag active).
			if touch.index == _touch_index:
				_update_drag(local_pos)
				return
			if not _has_dragged_past_deadzone:
				# Joystick finger is still stationary inside deadzone -> allow intentional two-finger pinch.
				var prev_idx: int = _touch_index
				_suspend_joystick_for_pinch("pinch_from_deadzone")
				_begin_pinch_pair(prev_idx, touch.index)
			else:
				# Actively walking: NEVER convert the walking finger into a pinch!
				# Only allow pinch if TWO separate non-joystick fingers are down at once.
				if not _pinch_active:
					_try_begin_pinch_with_non_joystick_pair()
		return

	# Release or canceled event (touch.pressed == false)
	if _blocked_touches.has(touch.index):
		var pressed_ctrl: Control = _blocked_touches[touch.index] as Control
		_blocked_touches.erase(touch.index)
		_record_debug(DebugEventType.TOUCH_CANCEL if touch.canceled else DebugEventType.TOUCH_UP, touch.index, flags, "blocked_hud")

		var mt_btn: BaseButton = _multitouch_down_buttons.get(touch.index, null) as BaseButton
		_multitouch_down_buttons.erase(touch.index)
		if mt_btn != null and is_instance_valid(mt_btn):
			mt_btn.emit_signal("button_up")
			if not touch.canceled and not mt_btn.disabled and _is_point_in_control(mt_btn, touch.position):
				if not mt_btn.button_pressed:
					mt_btn.emit_signal("pressed")
		elif not touch.canceled and _active and not _mouse_active and touch.index != _touch_index:
			if pressed_ctrl is BaseButton and is_instance_valid(pressed_ctrl):
				var btn := pressed_ctrl as BaseButton
				if not btn.disabled and _is_point_in_control(btn, touch.position):
					if not btn.button_pressed:
						btn.emit_signal("pressed")
		return

	_touches.erase(touch.index)
	_touch_start_pos.erase(touch.index)

	if _pinch_active:
		if touch.index == _pinch_idx_a or touch.index == _pinch_idx_b:
			_pinch_active = false
			_pinch_idx_a = -1
			_pinch_idx_b = -1
			_pinch_prev_span = 0.0
			_record_debug(DebugEventType.PINCH_END, touch.index, flags, "finger_lifted")
			# Never leave movement dead after a pinch finishes while a finger is still down:
			# re-begin the drag at its current position (zero jump until it moves past deadzone).
			if not _active and not _touches.is_empty():
				var rem_idx: int = _pick_first_touch_index()
				if rem_idx != -1:
					_begin_drag(_touches[rem_idx], rem_idx, false)
			elif not _active:
				_vector = Vector2.ZERO
			queue_redraw()
			# If the released finger wasn't the active joystick finger, we're done.
			if touch.index != _touch_index:
				return

	# Canceled or release for any index other than the tracked joystick finger must NEVER stop walking.
	if touch.index != _touch_index:
		_record_debug(DebugEventType.TOUCH_CANCEL if touch.canceled else DebugEventType.TOUCH_UP, touch.index, flags, "other_finger")
		return

	if _active and not _mouse_active:
		if touch.canceled:
			# Android OS edge-gesture / palm-rejection ACTION_CANCEL on the tracked finger:
			# hold the last movement vector for CANCEL_GRACE_MSEC and resume if drags/touches return.
			_cancel_grace_active = true
			_cancel_grace_index = touch.index
			_cancel_grace_until_msec = Time.get_ticks_msec() + CANCEL_GRACE_MSEC
			_record_debug(DebugEventType.GRACE_START, touch.index, flags, "os_action_cancel")
			push_warning("DragJoystick: tracked touch %d received canceled=true; entering %d ms grace window" % [touch.index, CANCEL_GRACE_MSEC])
		else:
			_cancel_grace_active = false
			_cancel_grace_index = -1
			_record_debug(DebugEventType.TOUCH_UP, touch.index, flags, "normal_release")
			_end_drag("normal_release")


func _handle_screen_drag(drag: InputEventScreenDrag) -> void:
	if _blocked_touches.has(drag.index):
		return

	var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * drag.position
	if _touches.has(drag.index):
		_touches[drag.index] = local_pos

	if _pinch_active:
		if drag.index == _pinch_idx_a or drag.index == _pinch_idx_b:
			_update_pinch()
			if not _active:
				_vector = Vector2.ZERO
			return

	if _active and not _mouse_active and drag.index == _touch_index:
		if _cancel_grace_active:
			_cancel_grace_active = false
			_cancel_grace_index = -1
			_touches[drag.index] = local_pos
			_record_debug(DebugEventType.GRACE_RESUME, drag.index, 1, "drag_same_index")
		_update_drag(local_pos)
		return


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
	# Never let a real mouse event interrupt or mix with an active touch drag or pinch.
	if (_active and not _mouse_active) or _cancel_grace_active or _pinch_active or not _touches.is_empty():
		return
	if mb.button_index == MOUSE_BUTTON_LEFT:
		var flags: int = 1 if mb.pressed else 0
		_record_debug(DebugEventType.MOUSE_BTN, -1, flags, "mouse_left")
		if mb.pressed:
			if not _active and _get_blocked_control_at(mb.position) == null:
				var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * mb.position
				_begin_drag(local_pos, -1, true)
		else:
			if _active and _mouse_active:
				_end_drag("normal_release")


func _handle_mouse_motion(mm: InputEventMouseMotion) -> void:
	if mm.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if (_active and not _mouse_active) or _cancel_grace_active or _pinch_active or not _touches.is_empty():
		return
	if _active and _mouse_active:
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * mm.position
		_update_drag(local_pos)


func _pick_first_touch_index() -> int:
	for k in _touches.keys():
		return int(k)
	return -1


func _begin_pinch_from_non_joystick_touches() -> void:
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


func _try_begin_pinch_with_non_joystick_pair() -> void:
	var idx_a: int = -1
	var idx_b: int = -1
	for k in _touches.keys():
		var ki: int = int(k)
		if ki == _touch_index:
			continue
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
	if not _active:
		_vector = Vector2.ZERO
	_record_debug(DebugEventType.PINCH_START, idx_a, 0, "pair_%d_%d" % [idx_a, idx_b])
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


func _suspend_joystick_for_pinch(reason: String = "pinch_start") -> void:
	var prev_idx: int = _touch_index
	_active = false
	_touch_index = -1
	_mouse_active = false
	_has_dragged_past_deadzone = false
	_cancel_grace_active = false
	_cancel_grace_index = -1
	_vector = Vector2.ZERO
	_record_debug(DebugEventType.END_DRAG, prev_idx, 0, reason)
	queue_redraw()


func _begin_drag(pos: Vector2, touch_idx: int, is_mouse: bool) -> void:
	_active = true
	_touch_index = -1 if is_mouse else touch_idx
	_mouse_active = is_mouse
	_has_dragged_past_deadzone = false
	_cancel_grace_active = false
	_cancel_grace_index = -1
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


func _end_drag(reason: String = "normal_release") -> void:
	if not _active and _touch_index == -1 and not _mouse_active and _vector == Vector2.ZERO and not _cancel_grace_active:
		return
	var was_active_touch: bool = _active and not _mouse_active
	var prev_idx: int = _touch_index
	_active = false
	_touch_index = -1
	_mouse_active = false
	_has_dragged_past_deadzone = false
	_cancel_grace_active = false
	_cancel_grace_index = -1
	_vector = Vector2.ZERO
	_record_debug(DebugEventType.END_DRAG, prev_idx, 0, reason)
	if was_active_touch and reason != "normal_release":
		push_warning("DragJoystick: tracked drag (idx=%d) ended abnormally: %s" % [prev_idx, reason])
	queue_redraw()


func _reset_all_touch_state(reason: String = "reset") -> void:
	var was_active_touch: bool = _active and not _mouse_active
	var prev_idx: int = _touch_index
	for k in _multitouch_down_buttons.keys():
		var btn: BaseButton = _multitouch_down_buttons[k] as BaseButton
		if btn != null and is_instance_valid(btn):
			btn.emit_signal("button_up")
	_multitouch_down_buttons.clear()
	_touches.clear()
	_touch_start_pos.clear()
	_blocked_touches.clear()
	_pinch_active = false
	_pinch_idx_a = -1
	_pinch_idx_b = -1
	_pinch_prev_span = 0.0
	_cancel_grace_active = false
	_cancel_grace_index = -1
	_record_debug(DebugEventType.RESET_ALL, prev_idx, 0, reason)
	if was_active_touch:
		push_warning("DragJoystick: tracked drag (idx=%d) reset: %s" % [prev_idx, reason])
	_active = false
	_touch_index = -1
	_mouse_active = false
	_has_dragged_past_deadzone = false
	_vector = Vector2.ZERO
	queue_redraw()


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
	if not _active or (_pinch_active and not _active):
		return
	draw_circle(_origin, BASE_RADIUS, BASE_FILL)
	draw_arc(_origin, BASE_RADIUS, 0.0, TAU, 48, BASE_BORDER, 4.0, true)
	draw_circle(_knob_pos, KNOB_RADIUS, KNOB_FILL)
	draw_arc(_knob_pos, KNOB_RADIUS, 0.0, TAU, 36, KNOB_BORDER, 3.0, true)
