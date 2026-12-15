class_name SmoothScrollContainer
extends ScrollContainer

## Touch-friendly vertical ScrollContainer with smooth kinetic inertia,
## deadzone drag detection, and drag-safe child Button handling.
## Zero per-frame allocations at 120 fps.

const DRAG_DEADZONE: float = 16.0
const DECEL_RATE: float = 5.5
const MIN_VELOCITY: float = 10.0
const MAX_VELOCITY: float = 4800.0
const WHEEL_STEP: float = 96.0
const VELOCITY_STALE_USEC: int = 90000
const BLOCK_CLICK_WINDOW_MSEC: int = 180

var _touch_index: int = -1
var _mouse_active: bool = false
var _start_pos: Vector2 = Vector2.ZERO
var _last_pos: Vector2 = Vector2.ZERO
var _last_event_usec: int = 0
var _is_dragging: bool = false
var _drag_exceeded: bool = false
var _scroll_y: float = 0.0
var _velocity: float = 0.0
var _last_drag_end_msec: int = -10000
var _pressed_button: BaseButton = null
var _suppress_emulated_mouse_up: bool = false


func _ready() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll_deadzone = int(DRAG_DEADZONE)
	follow_focus = false
	mouse_filter = Control.MOUSE_FILTER_PASS
	_scroll_y = float(scroll_vertical)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not is_visible_in_tree():
		_cancel_active_gesture()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		_cancel_active_gesture()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	if _is_dragging or _mouse_active:
		return
	if absf(_velocity) > MIN_VELOCITY:
		var max_y: float = _get_max_scroll_y()
		_scroll_y += _velocity * delta
		if _scroll_y <= 0.0:
			_scroll_y = 0.0
			_velocity = 0.0
		elif _scroll_y >= max_y:
			_scroll_y = max_y
			_velocity = 0.0
		else:
			_velocity *= exp(-DECEL_RATE * delta)
		scroll_vertical = int(round(_scroll_y))
	elif _velocity != 0.0:
		_velocity = 0.0


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return

	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * touch.position
		if touch.pressed:
			if touch.canceled:
				return
			if _touch_index == -1 and _is_local_point_inside(local_pos):
				_touch_index = touch.index
				_mouse_active = false
				_start_pos = local_pos
				_last_pos = local_pos
				_last_event_usec = Time.get_ticks_usec()
				_scroll_y = float(scroll_vertical)
				_is_dragging = false
				_drag_exceeded = false
				_suppress_emulated_mouse_up = false
				var was_fast_coasting: bool = absf(_velocity) > 360.0
				_velocity = 0.0
				_pressed_button = _find_button_at(self, touch.position)
				if was_fast_coasting:
					# Stopping a fast fling shouldn't accidentally click an item button.
					_drag_exceeded = true
					_cancel_pressed_button()
					_suppress_emulated_mouse_up = true
					get_viewport().set_input_as_handled()
		else:
			if touch.index == _touch_index:
				var had_drag: bool = _drag_exceeded
				var now_usec: int = Time.get_ticks_usec()
				if now_usec - _last_event_usec > VELOCITY_STALE_USEC:
					_velocity = 0.0
				_touch_index = -1
				_is_dragging = false
				_drag_exceeded = false
				_pressed_button = null
				if had_drag:
					_last_drag_end_msec = Time.get_ticks_msec()
					_cancel_pressed_button()
					# Do NOT consume InputEventScreenTouch(pressed=false) so Godot's internal
					# ScrollContainer / BaseButton touch release state stays synchronized.
					# Trailing clicks are already blocked by _cancel_pressed_button() and
					# should_ignore_button_press().
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _touch_index:
			var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * drag.position
			_process_drag_move(local_pos)
			if _is_dragging:
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.device == InputEvent.DEVICE_ID_EMULATION:
			if mb.pressed:
				_suppress_emulated_mouse_up = false
			elif _suppress_emulated_mouse_up:
				_suppress_emulated_mouse_up = false
				get_viewport().set_input_as_handled()
			elif _is_dragging:
				get_viewport().set_input_as_handled()
			return
		var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * mb.position
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed and _is_local_point_inside(local_pos):
			_velocity = 0.0
			set_scroll_y(float(scroll_vertical) - WHEEL_STEP)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed and _is_local_point_inside(local_pos):
			_velocity = 0.0
			set_scroll_y(float(scroll_vertical) + WHEEL_STEP)
			get_viewport().set_input_as_handled()
		elif mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if _touch_index == -1 and _is_local_point_inside(local_pos):
					_mouse_active = true
					_start_pos = local_pos
					_last_pos = local_pos
					_last_event_usec = Time.get_ticks_usec()
					_scroll_y = float(scroll_vertical)
					_velocity = 0.0
					_is_dragging = false
					_drag_exceeded = false
					_pressed_button = _find_button_at(self, mb.position)
			elif _mouse_active:
				var had_drag: bool = _drag_exceeded
				var now_usec: int = Time.get_ticks_usec()
				if now_usec - _last_event_usec > VELOCITY_STALE_USEC:
					_velocity = 0.0
				_mouse_active = false
				_is_dragging = false
				_drag_exceeded = false
				_pressed_button = null
				if had_drag:
					_last_drag_end_msec = Time.get_ticks_msec()
					get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if mm.device == InputEvent.DEVICE_ID_EMULATION:
			if _is_dragging:
				get_viewport().set_input_as_handled()
			return
		if _mouse_active and _touch_index == -1:
			var local_pos: Vector2 = get_global_transform_with_canvas().affine_inverse() * mm.position
			_process_drag_move(local_pos)
			if _is_dragging:
				get_viewport().set_input_as_handled()


func should_ignore_button_press() -> bool:
	if _is_dragging or _drag_exceeded:
		return true
	return (Time.get_ticks_msec() - _last_drag_end_msec) < BLOCK_CLICK_WINDOW_MSEC


func reset_scroll() -> void:
	_cancel_active_gesture()
	_scroll_y = 0.0
	scroll_vertical = 0


func set_scroll_y(y: float) -> void:
	var max_y: float = _get_max_scroll_y()
	_scroll_y = clampf(y, 0.0, max_y)
	scroll_vertical = int(round(_scroll_y))


func get_scroll_y() -> float:
	return _scroll_y


func is_dragging() -> bool:
	return _is_dragging


func is_scrolling() -> bool:
	return _is_dragging or absf(_velocity) > MIN_VELOCITY


func _process_drag_move(local_pos: Vector2) -> void:
	var now_usec: int = Time.get_ticks_usec()
	if not _is_dragging:
		var total_dy: float = absf(local_pos.y - _start_pos.y)
		if total_dy < DRAG_DEADZONE:
			return
		_is_dragging = true
		_drag_exceeded = true
		_suppress_emulated_mouse_up = true
		_cancel_pressed_button()
		# Start moving cleanly from the threshold crossing so there is no snap jump.
		_last_pos = local_pos
		_last_event_usec = now_usec
		_scroll_y = float(scroll_vertical)
		return

	var dy: float = local_pos.y - _last_pos.y
	var dt: float = clampf(float(now_usec - _last_event_usec) * 0.000001, 0.004, 0.1)
	_last_pos = local_pos
	_last_event_usec = now_usec

	var max_y: float = _get_max_scroll_y()
	_scroll_y = clampf(_scroll_y - dy, 0.0, max_y)
	scroll_vertical = int(round(_scroll_y))

	var inst_vel: float = clampf(-dy / dt, -MAX_VELOCITY, MAX_VELOCITY)
	_velocity = lerpf(_velocity, inst_vel, 0.45)


func _cancel_pressed_button() -> void:
	if _pressed_button != null and is_instance_valid(_pressed_button):
		if not _pressed_button.disabled:
			# Toggling disabled cancels BaseButton's internal press state without emitting pressed.
			_pressed_button.disabled = true
			_pressed_button.disabled = false
	_pressed_button = null


func _cancel_active_gesture() -> void:
	_touch_index = -1
	_mouse_active = false
	_is_dragging = false
	_drag_exceeded = false
	_velocity = 0.0
	_pressed_button = null
	_suppress_emulated_mouse_up = false


func _is_local_point_inside(local_pos: Vector2) -> bool:
	return local_pos.x >= 0.0 and local_pos.y >= 0.0 and local_pos.x <= size.x and local_pos.y <= size.y


func _get_max_scroll_y() -> float:
	var vbar: VScrollBar = get_v_scroll_bar()
	if vbar != null and vbar.max_value > 0.0:
		return maxf(0.0, vbar.max_value - vbar.page)
	if get_child_count() > 0:
		var content := get_child(0) as Control
		if content != null:
			return maxf(0.0, content.size.y - size.y)
	return 0.0


func _find_button_at(node: Node, viewport_pos: Vector2) -> BaseButton:
	for i in range(node.get_child_count() - 1, -1, -1):
		var child: Node = node.get_child(i)
		if child is Control:
			var ctrl := child as Control
			if not ctrl.visible:
				continue
			var found: BaseButton = _find_button_at(ctrl, viewport_pos)
			if found != null:
				return found
			if ctrl is BaseButton:
				var local_p: Vector2 = ctrl.get_global_transform_with_canvas().affine_inverse() * viewport_pos
				if local_p.x >= 0.0 and local_p.y >= 0.0 and local_p.x <= ctrl.size.x and local_p.y <= ctrl.size.y:
					return ctrl as BaseButton
	return null
