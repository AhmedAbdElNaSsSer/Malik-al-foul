extends SceneTree

## 18-check touch / joystick / pinch-zoom / smooth-scroll suite for "ملك الفول".
## Uses ONLY InputEventScreenTouch and InputEventScreenDrag via Input.parse_input_event!
## Run:
##   godot --path . --script tests/touchtest.gd --resolution 540x960

const TOTAL_CHECKS: int = 26
const MAIN_SCENE_PATH := "res://scenes/main.tscn"

var _main: Node = null
var _player: CharacterBody3D = null
var _ui: CanvasLayer = null
var _joystick: Control = null
var _camera_rig: Node = null
var _game: Node = null

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	_run_suite()


func _report(idx: int, label: String, ok: bool, detail: String) -> void:
	var tag := "PASS" if ok else "FAIL"
	if ok:
		_passed += 1
	else:
		_failed += 1
	print("%s [%d/%d] %s: %s" % [tag, idx, TOTAL_CHECKS, label, detail])


func _canvas_to_event_pos(canvas_pos: Vector2) -> Vector2:
	return root.get_screen_transform() * canvas_pos


func _control_center_canvas(ctrl: Control) -> Vector2:
	return ctrl.get_global_transform_with_canvas() * (ctrl.size * 0.5)


func _send_touch(index: int, canvas_pos: Vector2, pressed: bool, canceled: bool = false) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = _canvas_to_event_pos(canvas_pos)
	ev.pressed = pressed
	ev.canceled = canceled
	Input.parse_input_event(ev)


func _send_drag(index: int, canvas_pos: Vector2, rel_canvas: Vector2 = Vector2.ZERO) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = index
	ev.position = _canvas_to_event_pos(canvas_pos)
	ev.relative = root.get_screen_transform().basis_xform(rel_canvas)
	Input.parse_input_event(ev)


func _send_mouse_button(canvas_pos: Vector2, pressed: bool, button_idx: int = MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.device = 0
	ev.button_index = button_idx
	ev.position = _canvas_to_event_pos(canvas_pos)
	ev.global_position = ev.position
	ev.pressed = pressed
	Input.parse_input_event(ev)


func _send_mouse_motion(canvas_pos: Vector2, rel_canvas: Vector2 = Vector2.ZERO) -> void:
	var ev := InputEventMouseMotion.new()
	ev.device = 0
	ev.position = _canvas_to_event_pos(canvas_pos)
	ev.global_position = ev.position
	ev.relative = root.get_screen_transform().basis_xform(rel_canvas)
	Input.parse_input_event(ev)


func _tap_control(ctrl: Control, finger: int = 0) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	await process_frame
	var pos := _control_center_canvas(ctrl)
	_send_touch(finger, pos, true)
	await process_frame
	await process_frame
	_send_touch(finger, pos, false)
	await process_frame
	await process_frame
	await process_frame


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await physics_frame


func _wait_seconds(sec: float) -> void:
	var t0 := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t0) * 0.001 < sec:
		await physics_frame


func _drag_step_with_active_check(finger: int, cur_pos: Vector2, target_pos: Vector2, ok_state: Dictionary) -> Vector2:
	_send_drag(finger, target_pos, target_pos - cur_pos)
	await physics_frame
	if not bool(_joystick.get("_active")) or int(_joystick.call("get_tracked_touch_index")) != 0:
		ok_state["dropped"] = true
	return target_pos


func _find_visible_enabled_button(node: Node, clip_rect: Rect2) -> Button:
	for child in node.get_children():
		if child is Button:
			var b := child as Button
			if b.is_visible_in_tree() and not b.disabled:
				var center := _control_center_canvas(b)
				if clip_rect.has_point(center):
					return b
		elif child is Control and (child as Control).visible:
			var found := _find_visible_enabled_button(child, clip_rect)
			if found != null:
				return found
	return null


func _run_suite() -> void:
	await process_frame
	_game = root.get_node_or_null("Game")
	if _game != null and _game.has_method("set_skip_main_menu"):
		_game.call("set_skip_main_menu", true)
	if _game != null and _game.has_method("reset_save"):
		_game.call("reset_save")

	var packed := load(MAIN_SCENE_PATH) as PackedScene
	if packed != null:
		_main = packed.instantiate()
		root.add_child(_main)
	await _wait_frames(8)

	_player = _main.get_node_or_null("Player") as CharacterBody3D
	_ui = _main.get_node_or_null("UI") as CanvasLayer
	_camera_rig = _main.get_node_or_null("CameraRig")
	if _ui != null:
		_joystick = _ui.get_node_or_null("Root/Joystick") as Control

	if _player == null or _ui == null or _joystick == null or _camera_rig == null or _game == null:
		_report(1, "Scene ready for touchtest", false, "Missing core nodes")
		print("TOUCHTEST_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, TOTAL_CHECKS])
		quit(1)
		return

	# Ensure plenty of cash for UpgradeButton tap in check 3
	_game.call("add_cash", 10000)
	await _wait_seconds(0.18)

	# 1. Continuous ~2.5s drag walks player continuously without dropping _active or changing tracked finger index
	var f0_pos := Vector2(540.0, 1220.0)
	_send_touch(0, f0_pos, true)
	await physics_frame
	var dirs := [
		Vector2(130.0, 0.0),
		Vector2(0.0, -130.0),
		Vector2(-130.0, 0.0),
		Vector2(0.0, 130.0),
		Vector2(110.0, -60.0),
	]
	var state := {"dropped": false}
	var seg_min_dist := INF
	var total_walked := 0.0
	for d in dirs:
		var seg_start := _player.global_position
		var t0 := Time.get_ticks_msec()
		while float(Time.get_ticks_msec() - t0) * 0.001 < 0.52:
			var j_origin: Vector2 = _joystick.get("_origin") if _joystick.get("_origin") is Vector2 else f0_pos
			var desired: Vector2 = j_origin + d
			f0_pos = await _drag_step_with_active_check(0, f0_pos, desired, state)
		var seg_d := Vector2(_player.global_position.x - seg_start.x, _player.global_position.z - seg_start.z).length()
		seg_min_dist = minf(seg_min_dist, seg_d)
		total_walked += seg_d
	var c1_ok: bool = (not bool(state["dropped"])) and seg_min_dist > 0.35 and total_walked > 3.0 and int(_joystick.call("get_tracked_touch_index")) == 0
	_report(1, "Continuous ~2.5s drag without drop", c1_ok,
		"total=%.2fm min_seg=%.2fm active=%s idx=%d" % [total_walked, seg_min_dist, str(_joystick.get("_active")), int(_joystick.call("get_tracked_touch_index"))])

	# 2. Second finger tap elsewhere during drag does not stop walking
	var p_pre2 := _player.global_position
	var tap_elsewhere := Vector2(260.0, 1420.0)
	_send_touch(1, tap_elsewhere, true)
	f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(130.0, 0.0), state)
	_send_touch(1, tap_elsewhere, false)
	for _i in range(12):
		f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(130.0, 0.0), state)
	var dist2 := Vector2(_player.global_position.x - p_pre2.x, _player.global_position.z - p_pre2.z).length()
	var c2_ok := bool(_joystick.get("_active")) and int(_joystick.call("get_tracked_touch_index")) == 0 and (_joystick.call("get_vector") as Vector2).length() > 0.5 and dist2 > 0.25
	_report(2, "2nd finger tap elsewhere keeps walking", c2_ok,
		"active=%s idx=%d dist=%.2fm" % [str(_joystick.get("_active")), int(_joystick.call("get_tracked_touch_index")), dist2])

	# 3. Second finger tap on HUD ZoomOutBtn during drag zooms camera out without stopping walking
	var zoom_out_btn := _ui.get_node_or_null("Root/ZoomControls/ZoomOutBtn") as Button
	var zout3_before := float(_camera_rig.call("get_target_zoom_factor"))
	var p_pre3 := _player.global_position
	var zout_center := _control_center_canvas(zoom_out_btn)
	_send_touch(1, zout_center, true)
	for _i in range(3):
		f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(-130.0, 0.0), state)
	_send_touch(1, zout_center, false)
	for _i in range(8):
		f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(-130.0, 0.0), state)
	var zout3_after := float(_camera_rig.call("get_target_zoom_factor"))
	var dist3 := Vector2(_player.global_position.x - p_pre3.x, _player.global_position.z - p_pre3.z).length()
	var c3_ok := zout3_after > zout3_before + 0.05 and bool(_joystick.get("_active")) and int(_joystick.call("get_tracked_touch_index")) == 0 and dist3 > 0.15
	_report(3, "2nd finger tap ZoomOutBtn during drag", c3_ok,
		"zoom=%.2f->%.2f active=%s dist=%.2fm" % [zout3_before, zout3_after, str(_joystick.get("_active")), dist3])

	# 4. Second finger tap on HUD ZoomInBtn during drag zooms camera without stopping walking
	var zoom_in_btn := _ui.get_node_or_null("Root/ZoomControls/ZoomInBtn") as Button
	var zoom_before := float(_camera_rig.call("get_target_zoom_factor"))
	var p_pre4 := _player.global_position
	var zin_center := _control_center_canvas(zoom_in_btn)
	_send_touch(1, zin_center, true)
	for _i in range(3):
		f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(0.0, 130.0), state)
	_send_touch(1, zin_center, false)
	for _i in range(8):
		f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(0.0, 130.0), state)
	var zoom_after := float(_camera_rig.call("get_target_zoom_factor"))
	var dist4 := Vector2(_player.global_position.x - p_pre4.x, _player.global_position.z - p_pre4.z).length()
	var c4_ok := zoom_after < zoom_before - 0.05 and bool(_joystick.get("_active")) and int(_joystick.call("get_tracked_touch_index")) == 0 and dist4 > 0.15
	_report(4, "2nd finger tap ZoomInBtn during drag", c4_ok,
		"zoom=%.2f->%.2f active=%s dist=%.2fm" % [zoom_before, zoom_after, str(_joystick.get("_active")), dist4])

	# 5. touch.canceled on unrelated finger index (1, 2) does not stop walking
	var p_pre5 := _player.global_position
	_send_touch(1, Vector2(250.0, 1300.0), false, true)
	_send_touch(2, Vector2(780.0, 1300.0), true, true)
	_send_touch(2, Vector2(780.0, 1300.0), false, true)
	for _i in range(10):
		f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(130.0, 0.0), state)
	var dist5 := Vector2(_player.global_position.x - p_pre5.x, _player.global_position.z - p_pre5.z).length()
	var c5_ok := bool(_joystick.get("_active")) and int(_joystick.call("get_tracked_touch_index")) == 0 and dist5 > 0.15
	_report(5, "touch.canceled on index 1,2 keeps walking", c5_ok,
		"active=%s idx=%d dist=%.2fm" % [str(_joystick.get("_active")), int(_joystick.call("get_tracked_touch_index")), dist5])

	# 6. NOTIFICATION_WM_WINDOW_FOCUS_OUT during drag does not stop walking
	var p_pre6 := _player.global_position
	root.propagate_notification(Window.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	for _i in range(10):
		f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(-130.0, 0.0), state)
	var dist6 := Vector2(_player.global_position.x - p_pre6.x, _player.global_position.z - p_pre6.z).length()
	var c6_ok := bool(_joystick.get("_active")) and int(_joystick.call("get_tracked_touch_index")) == 0 and dist6 > 0.15
	_report(6, "WM_WINDOW_FOCUS_OUT keeps walking", c6_ok,
		"active=%s idx=%d dist=%.2fm" % [str(_joystick.get("_active")), int(_joystick.call("get_tracked_touch_index")), dist6])

	# Lift finger 0 & wait for player to stop
	_send_touch(0, f0_pos, false)
	await _wait_seconds(0.30)

	# 7. Two-finger pinch IN zooms camera closer and clamps at 0.65x
	_camera_rig.call("reset_zoom", true)
	await _wait_frames(3)
	var p_pinch_in_0 := _player.global_position
	var pa := Vector2(440.0, 1100.0)
	var pb := Vector2(640.0, 1100.0)
	_send_touch(0, pa, true)
	_send_touch(1, pb, true)
	await physics_frame
	for step in range(16):
		var t := float(step + 1) / 16.0
		var next_a := Vector2(lerpf(440.0, 120.0, t), 1100.0)
		var next_b := Vector2(lerpf(640.0, 960.0, t), 1100.0)
		_send_drag(0, next_a, next_a - pa)
		_send_drag(1, next_b, next_b - pb)
		pa = next_a
		pb = next_b
		await physics_frame
	await _wait_seconds(0.45)
	var tgt_zin := float(_camera_rig.call("get_target_zoom_factor"))
	var cur_zin := float(_camera_rig.call("get_zoom_factor"))
	var drift_in := _player.global_position.distance_to(p_pinch_in_0)
	_report(7, "Pinch IN zooms closer & clamps at 0.65x", is_equal_approx(tgt_zin, 0.65) and absf(cur_zin - 0.65) < 0.02,
		"target=%.3f current=%.3f" % [tgt_zin, cur_zin])

	# 8. Zero player drift during pinch IN
	_report(8, "Zero player drift during pinch IN", drift_in < 0.005,
		"drift=%.5fm" % drift_in)
	_send_touch(0, pa, false)
	_send_touch(1, pb, false)
	await _wait_frames(3)

	# 9. Two-finger pinch OUT zooms camera farther and clamps at 1.60x
	var p_pinch_out_0 := _player.global_position
	pa = Vector2(120.0, 1100.0)
	pb = Vector2(960.0, 1100.0)
	_send_touch(0, pa, true)
	_send_touch(1, pb, true)
	await physics_frame
	for step in range(16):
		var t := float(step + 1) / 16.0
		var next_a := Vector2(lerpf(120.0, 480.0, t), 1100.0)
		var next_b := Vector2(lerpf(960.0, 600.0, t), 1100.0)
		_send_drag(0, next_a, next_a - pa)
		_send_drag(1, next_b, next_b - pb)
		pa = next_a
		pb = next_b
		await physics_frame
	await _wait_seconds(0.50)
	var tgt_zout := float(_camera_rig.call("get_target_zoom_factor"))
	var cur_zout := float(_camera_rig.call("get_zoom_factor"))
	var drift_out := _player.global_position.distance_to(p_pinch_out_0)
	_report(9, "Pinch OUT zooms farther & clamps at 1.60x", is_equal_approx(tgt_zout, 1.60) and absf(cur_zout - 1.60) < 0.02,
		"target=%.3f current=%.3f" % [tgt_zout, cur_zout])

	# 10. Zero player drift during pinch OUT
	_report(10, "Zero player drift during pinch OUT", drift_out < 0.005,
		"drift=%.5fm" % drift_out)

	# 11. Lifting one finger after pinch resumes walking with remaining finger (zero jump on lift, then moves cleanly)
	_send_touch(1, pb, false)
	await physics_frame
	var vec_on_lift: Vector2 = _joystick.call("get_vector")
	var p_pre11 := _player.global_position
	for step in range(18):
		var next_a := pa + Vector2(-12.0, 0.0)
		_send_drag(0, next_a, next_a - pa)
		pa = next_a
		await physics_frame
	var dist11 := Vector2(_player.global_position.x - p_pre11.x, _player.global_position.z - p_pre11.z).length()
	var vec11: Vector2 = _joystick.call("get_vector")
	_report(11, "1-finger lift after pinch resumes walking cleanly", vec_on_lift == Vector2.ZERO and bool(_joystick.get("_active")) and int(_joystick.call("get_tracked_touch_index")) == 0 and vec11.length() > 0.5 and dist11 > 0.25,
		"lift_vec=%s vec=%s active=%s idx=%d dist=%.2fm" % [str(vec_on_lift), str(vec11), str(_joystick.get("_active")), int(_joystick.call("get_tracked_touch_index")), dist11])

	# 12. Fresh single-finger touch after full lift resumes walking cleanly
	_send_touch(0, pa, false)
	await _wait_frames(3)
	var p_pre12 := _player.global_position
	var fp := Vector2(540.0, 1180.0)
	_send_touch(0, fp, true)
	await physics_frame
	for _i in range(24):
		var j_orig12: Vector2 = _joystick.get("_origin")
		var next_fp: Vector2 = j_orig12 + Vector2(130.0, 0.0)
		_send_drag(0, next_fp, next_fp - fp)
		fp = next_fp
		await physics_frame
	var active12 := bool(_joystick.get("_active"))
	var vec12: Vector2 = _joystick.call("get_vector")
	_send_touch(0, fp, false)
	await _wait_frames(3)
	var dist12 := Vector2(_player.global_position.x - p_pre12.x, _player.global_position.z - p_pre12.z).length()
	_report(12, "Fresh single-finger touch resumes walking", active12 and vec12.length() > 0.5 and dist12 > 0.5,
		"active=%s vec=%.2f dist=%.2fm" % [str(active12), vec12.length(), dist12])

	# 13. Branch Map drawer opens via BranchesBtn
	_game.call("debug_jump_to_stage", 10, 500000)
	_camera_rig.call("reset_zoom", true)
	await _wait_frames(4)
	var branches_btn := _ui.get_node_or_null("Root/SideMenu/BranchesBtn") as Button
	await _tap_control(branches_btn, 0)
	var br_drawer := _ui.call("get_branch_map_drawer") as Control
	_report(13, "Branch Map opens via BranchesBtn", br_drawer != null and br_drawer.visible,
		"visible=%s" % str(br_drawer.visible if br_drawer else false))

	# 14. Vertical touch drag starting directly on SwitchBtn_2 scrolls monotonically without switching stage
	var br_scroll := br_drawer.call("get_scroll_container") as ScrollContainer
	var switch_btn_2 := br_drawer.find_child("SwitchBtn_2", true, false) as Button
	var stage_before_scroll := int(_game.get("current_stage"))
	var btn2_pos := _control_center_canvas(switch_btn_2)
	var drag_y_pos := btn2_pos
	var prev_sv := br_scroll.scroll_vertical
	var monotonic_ok := true
	_send_touch(0, drag_y_pos, true)
	await physics_frame
	for _s in range(12):
		var next_pos := drag_y_pos + Vector2(0.0, -34.0)
		_send_drag(0, next_pos, next_pos - drag_y_pos)
		drag_y_pos = next_pos
		await physics_frame
		var cur_sv := br_scroll.scroll_vertical
		if cur_sv < prev_sv:
			monotonic_ok = false
		prev_sv = cur_sv
	var scroll_after_drag := br_scroll.scroll_vertical
	var c14_ok := monotonic_ok and scroll_after_drag > 100 and int(_game.get("current_stage")) == stage_before_scroll
	_report(14, "Drag on SwitchBtn_2 scrolls without switching", c14_ok,
		"scroll=%d monotonic=%s stage=%d" % [scroll_after_drag, str(monotonic_ok), int(_game.get("current_stage"))])

	# 15. Kinetic inertia coasts smoothly after drag release
	_send_touch(0, drag_y_pos, false)
	var scroll_at_release := br_scroll.scroll_vertical
	await _wait_seconds(0.45)
	var scroll_after_coast := br_scroll.scroll_vertical
	_report(15, "Kinetic inertia coasts after release", scroll_after_coast > scroll_at_release,
		"release=%d -> coast=%d" % [scroll_at_release, scroll_after_coast])

	# 16. Branch Map scroll stays stable across passive poll + cash tick (zero reset/jitter)
	var t_settle := Time.get_ticks_msec()
	while bool(br_scroll.call("is_scrolling")) and float(Time.get_ticks_msec() - t_settle) * 0.001 < 1.5:
		await physics_frame
	await _wait_frames(3)
	var scroll_settled := br_scroll.scroll_vertical
	var min_sv := scroll_settled
	var max_sv := scroll_settled
	_game.call("add_cash", 250)
	var t_poll := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t_poll) * 0.001 < 1.2:
		await physics_frame
		min_sv = mini(min_sv, br_scroll.scroll_vertical)
		max_sv = maxi(max_sv, br_scroll.scroll_vertical)
	_report(16, "Branch Map scroll stable across poll + cash tick", min_sv == scroll_settled and max_sv == scroll_settled,
		"settled=%d range=[%d..%d]" % [scroll_settled, min_sv, max_sv])

	# 17. Clean tap on SwitchBtn_2 switches stage cleanly
	# Scroll back up until SwitchBtn_2 is comfortably inside the scroll viewport clip rect
	var br_scroll_rect := Rect2(br_scroll.get_global_transform_with_canvas().origin, br_scroll.size)
	for _attempt in range(3):
		if br_scroll.scroll_vertical <= 20 and br_scroll_rect.has_point(_control_center_canvas(switch_btn_2)):
			break
		var s_mid := br_scroll_rect.get_center() - Vector2(0.0, 180.0)
		_send_touch(0, s_mid, true)
		await physics_frame
		for _s in range(14):
			var next_p := s_mid + Vector2(0.0, 40.0)
			_send_drag(0, next_p, next_p - s_mid)
			s_mid = next_p
			await physics_frame
		_send_touch(0, s_mid, false)
		var t_up := Time.get_ticks_msec()
		while bool(br_scroll.call("is_scrolling")) and float(Time.get_ticks_msec() - t_up) * 0.001 < 1.5:
			await physics_frame
		await process_frame
	await _wait_seconds(0.30)
	var sw2_pos := _control_center_canvas(switch_btn_2)
	await _tap_control(switch_btn_2, 0)
	await process_frame
	await process_frame
	_report(17, "Clean tap on SwitchBtn_2 switches stage", int(_game.get("current_stage")) == 2,
		"current_stage=%d scroll_v=%d sw2_pos=%s in_rect=%s sup=%s" % [
			int(_game.get("current_stage")), br_scroll.scroll_vertical,
			str(sw2_pos), str(br_scroll_rect.has_point(sw2_pos)),
			str(br_scroll.get("_suppress_emulated_mouse_up"))
		])

	# 18. Missions/DailyGoals drawer opens & scrolls cleanly on touch drag (and NO Upgrades button/drawer in HUD)
	br_drawer.call("close_drawer")
	await process_frame
	await process_frame
	var no_upgrades_hud: bool = (
		_ui.get_node_or_null("Root/SideMenu/SideBtn_upgrades") == null
		and _ui.get_node_or_null("Root/UpgradeButton") == null
		and _ui.find_child("UpgradesDrawer", true, false) == null
	)
	var daily_side_btn := _ui.get_node_or_null("Root/SideMenu/SideBtn_daily_goals") as Button
	await _tap_control(daily_side_btn, 0)
	var dg_drawer := _ui.call("get_daily_goals_drawer") as Control
	await process_frame
	await process_frame
	await process_frame
	var dg_scroll := dg_drawer.find_child("GoalsScroll", true, false) as ScrollContainer
	var goals_box := dg_drawer.get("_goals_box") as VBoxContainer
	var dg_rect := Rect2(dg_scroll.get_global_transform_with_canvas().origin, dg_scroll.size)
	var drag_start_18 := dg_rect.get_center()
	var dg_scroll_before := dg_scroll.scroll_vertical
	_send_touch(0, drag_start_18, true)
	await physics_frame
	var bp := drag_start_18
	for _s in range(10):
		var next_bp := bp + Vector2(0.0, -30.0)
		_send_drag(0, next_bp, next_bp - bp)
		bp = next_bp
		await physics_frame
	_send_touch(0, bp, false)
	await _wait_frames(4)
	var dg_scroll_after := dg_scroll.scroll_vertical
	var c18_ok := no_upgrades_hud and dg_drawer != null and dg_drawer.visible and goals_box != null and goals_box.get_child_count() >= 3 and dg_scroll_after >= dg_scroll_before
	_report(18, "No HUD upgrades UI; Missions drawer drag scrolls cleanly", c18_ok,
		"no_up_hud=%s vis=%s cards=%d scroll=%d->%d" % [
			str(no_upgrades_hud),
			str(dg_drawer.visible if dg_drawer else false),
			goals_box.get_child_count() if goals_box else -1,
			dg_scroll_before, dg_scroll_after
		])

	# Close Missions drawer and return to Stage 1 for joystick stress tests (19..26)
	dg_drawer.call("close_drawer")
	_game.call("reset_save")
	_game.call("add_cash", 1000000)
	_camera_rig.call("reset_zoom", true)
	await _wait_frames(6)

	# 19 (a). Long drag (>= 4.0s) starting in joystick area, crossing HUD buttons, Wallet, SideMenu, screen edges and back
	var menu_btn := _ui.call("get_menu_button") as Button
	var wallet_ctrl := _ui.get_node_or_null("Root/Wallet") as Control
	var side_daily_btn := _ui.get_node_or_null("Root/SideMenu/SideBtn_daily_goals") as Button
	var side_char_btn := _ui.get_node_or_null("Root/SideMenu/CharacterBtn") as Button
	var waypoints_19: Array[Vector2] = [
		Vector2(360.0, 1480.0),
		_control_center_canvas(side_char_btn),
		_control_center_canvas(side_daily_btn),
		_control_center_canvas(menu_btn),
		_control_center_canvas(wallet_ctrl),
		Vector2(1062.0, 960.0),
		Vector2(18.0, 1400.0),
		Vector2(18.0, 1890.0),
		Vector2(540.0, 1300.0),
	]
	var pos19 := Vector2(240.0, 1480.0)
	var dropped19 := false
	var moved_frames19 := 0
	var prev_p19 := _player.global_position
	_send_touch(0, pos19, true)
	await process_frame
	await physics_frame
	var t19_start := Time.get_ticks_msec()
	var wp_idx19 := 0
	while float(Time.get_ticks_msec() - t19_start) * 0.001 < 4.15:
		var target19: Vector2 = waypoints_19[wp_idx19 % waypoints_19.size()]
		var step_vec := target19 - pos19
		if step_vec.length() <= 28.0:
			wp_idx19 += 1
			target19 = waypoints_19[wp_idx19 % waypoints_19.size()]
			step_vec = target19 - pos19
		var next19 := pos19 + step_vec.normalized() * minf(28.0, step_vec.length())
		_send_drag(0, next19, next19 - pos19)
		pos19 = next19
		await physics_frame
		if not bool(_joystick.get("_active")) or int(_joystick.call("get_tracked_touch_index")) != 0:
			if not dropped19:
				print("DEBUG_19_DROP pos=%s wp=%d active=%s idx=%d blocked=%s" % [
					str(pos19), wp_idx19, str(_joystick.get("_active")),
					int(_joystick.call("get_tracked_touch_index")), str(_joystick.call("is_input_blocked"))
				])
				_joystick.call("print_debug_ring")
			dropped19 = true
		if Vector2(_player.global_position.x - prev_p19.x, _player.global_position.z - prev_p19.z).length() > 0.005:
			moved_frames19 += 1
		prev_p19 = _player.global_position
	var elapsed19 := float(Time.get_ticks_msec() - t19_start) * 0.001
	var c19_ok := (not dropped19) and elapsed19 >= 4.0 and moved_frames19 > 100 and int(_joystick.call("get_tracked_touch_index")) == 0
	_report(19, "Long >=4s drag across HUD buttons & screen edges", c19_ok,
		"elapsed=%.2fs dropped=%s moved_frames=%d idx=%d" % [elapsed19, str(dropped19), moved_frames19, int(_joystick.call("get_tracked_touch_index"))])

	# 20 (b). Hidden ui_modal never interrupts; PauseSheet DOES stop walking & resume works cleanly
	var hidden_modal_ok := bool(_joystick.get("_active")) and not bool(_joystick.call("is_input_blocked"))
	_ui.call("open_pause_sheet")
	await process_frame
	await process_frame
	var stopped_on_pause := (not bool(_joystick.get("_active"))) and (_joystick.call("get_vector") as Vector2) == Vector2.ZERO and bool(_joystick.call("is_input_blocked"))
	_send_touch(0, pos19, false)
	_ui.call("resume_gameplay")
	await _wait_frames(3)
	var p_pre20 := _player.global_position
	var fp20 := Vector2(540.0, 1280.0)
	_send_touch(0, fp20, true)
	await physics_frame
	for _i in range(20):
		var next20: Vector2 = (_joystick.get("_origin") as Vector2) + Vector2(130.0, 0.0)
		_send_drag(0, next20, next20 - fp20)
		fp20 = next20
		await physics_frame
	var dist20 := Vector2(_player.global_position.x - p_pre20.x, _player.global_position.z - p_pre20.z).length()
	var resumed_after_pause := bool(_joystick.get("_active")) and dist20 > 0.35
	_report(20, "Hidden ui_modal safe; PauseSheet stops & resume walks", hidden_modal_ok and stopped_on_pause and resumed_after_pause,
		"hidden_ok=%s paused_stop=%s resumed=%s dist=%.2fm" % [str(hidden_modal_ok), str(stopped_on_pause), str(resumed_after_pause), dist20])

	# 21 (c). 2nd finger tap, resting still, and tap-and-move (>50px) while walking: no pinch, walking continues
	var p_pre21 := _player.global_position
	var dropped21 := false
	var pinched21 := false
	# 2nd finger tap
	_send_touch(1, Vector2(220.0, 1300.0), true)
	await physics_frame
	_send_touch(1, Vector2(220.0, 1300.0), false)
	await physics_frame
	# 2nd finger resting still for 12 frames, then moving 80px (used to trigger pinch candidate!)
	var palm_pos := Vector2(960.0, 1100.0)
	_send_touch(1, palm_pos, true)
	for s21 in range(24):
		var next21: Vector2 = (_joystick.get("_origin") as Vector2) + Vector2(-130.0, 20.0)
		_send_drag(0, next21, next21 - fp20)
		fp20 = next21
		if s21 >= 12:
			var next_palm := palm_pos + Vector2(-7.0, 4.0)
			_send_drag(1, next_palm, next_palm - palm_pos)
			palm_pos = next_palm
		await physics_frame
		if not bool(_joystick.get("_active")) or int(_joystick.call("get_tracked_touch_index")) != 0:
			dropped21 = true
		if bool(_joystick.call("is_pinching")):
			pinched21 = true
	_send_touch(1, palm_pos, false)
	for _i in range(6):
		var next21b: Vector2 = (_joystick.get("_origin") as Vector2) + Vector2(-130.0, 0.0)
		_send_drag(0, next21b, next21b - fp20)
		fp20 = next21b
		await physics_frame
		if not bool(_joystick.get("_active")) or int(_joystick.call("get_tracked_touch_index")) != 0:
			dropped21 = true
	var dist21 := Vector2(_player.global_position.x - p_pre21.x, _player.global_position.z - p_pre21.z).length()
	_report(21, "2nd finger tap/rest/move never triggers pinch or drops walk", (not dropped21) and (not pinched21) and dist21 > 0.45,
		"dropped=%s pinched=%s dist=%.2fm idx=%d" % [str(dropped21), str(pinched21), dist21, int(_joystick.call("get_tracked_touch_index"))])

	# 22 (d). Real two-finger pinch with BOTH non-joystick fingers zooms camera, and walking works after
	_send_touch(0, fp20, false)
	await _wait_frames(4)
	_camera_rig.call("reset_zoom", true)
	await _wait_frames(2)
	var z22_before := float(_camera_rig.call("get_target_zoom_factor"))
	var p22a := Vector2(300.0, 1050.0)
	var p22b := Vector2(780.0, 1050.0)
	_send_touch(2, p22a, true)
	_send_touch(3, p22b, true)
	await physics_frame
	for step22 in range(12):
		var t22 := float(step22 + 1) / 12.0
		var na := Vector2(lerpf(300.0, 120.0, t22), 1050.0)
		var nb := Vector2(lerpf(780.0, 960.0, t22), 1050.0)
		_send_drag(2, na, na - p22a)
		_send_drag(3, nb, nb - p22b)
		p22a = na
		p22b = nb
		await physics_frame
	var z22_after := float(_camera_rig.call("get_target_zoom_factor"))
	_send_touch(2, p22a, false)
	_send_touch(3, p22b, false)
	await _wait_frames(3)
	var p_pre22 := _player.global_position
	var fp22 := Vector2(540.0, 1220.0)
	_send_touch(0, fp22, true)
	await physics_frame
	for _i in range(18):
		var next22: Vector2 = (_joystick.get("_origin") as Vector2) + Vector2(130.0, 0.0)
		_send_drag(0, next22, next22 - fp22)
		fp22 = next22
		await physics_frame
	var dist22 := Vector2(_player.global_position.x - p_pre22.x, _player.global_position.z - p_pre22.z).length()
	_report(22, "2 non-joystick finger pinch zooms & walking works after", z22_after < z22_before - 0.15 and bool(_joystick.get("_active")) and dist22 > 0.35,
		"zoom=%.2f->%.2f dist=%.2fm" % [z22_before, z22_after, dist22])

	# 23 (e). Canceled event on tracked index: resumes within grace on follow-up drag; stops if no follow-up
	_send_touch(0, fp22, false, true)
	await _wait_frames(6)
	var grace_active_23 := bool(_joystick.call("is_in_cancel_grace")) and bool(_joystick.get("_active")) and (_joystick.call("get_vector") as Vector2).length() > 0.5
	var next23: Vector2 = (_joystick.get("_origin") as Vector2) + Vector2(0.0, 130.0)
	_send_drag(0, next23, next23 - fp22)
	fp22 = next23
	await _wait_frames(6)
	var resumed_23 := (not bool(_joystick.call("is_in_cancel_grace"))) and bool(_joystick.get("_active")) and int(_joystick.call("get_tracked_touch_index")) == 0
	# Now send canceled with NO follow-up and verify it stops within grace window (~1.5s)
	_send_touch(0, fp22, false, true)
	await _wait_frames(4)
	var still_holding_23 := bool(_joystick.call("is_in_cancel_grace")) and bool(_joystick.get("_active"))
	await _wait_seconds(1.68)
	var stopped_after_grace_23 := (not bool(_joystick.get("_active"))) and (not bool(_joystick.call("is_in_cancel_grace"))) and (_joystick.call("get_vector") as Vector2) == Vector2.ZERO
	_report(23, "ACTION_CANCEL grace resumes on drag & stops on timeout", grace_active_23 and resumed_23 and still_holding_23 and stopped_after_grace_23,
		"grace=%s resumed=%s hold=%s expired_stop=%s" % [str(grace_active_23), str(resumed_23), str(still_holding_23), str(stopped_after_grace_23)])

	# 24 (f). Real mouse events (device != emulation) during active touch drag do not interrupt it
	var fp24 := Vector2(540.0, 1260.0)
	_send_touch(0, fp24, true)
	await physics_frame
	for _i in range(6):
		var n24: Vector2 = (_joystick.get("_origin") as Vector2) + Vector2(130.0, 0.0)
		_send_drag(0, n24, n24 - fp24)
		fp24 = n24
		await physics_frame
	var p_pre24 := _player.global_position
	_send_mouse_button(Vector2(300.0, 900.0), true)
	_send_mouse_motion(Vector2(360.0, 940.0), Vector2(60.0, 40.0))
	_send_mouse_button(Vector2(360.0, 940.0), false)
	var dropped24 := false
	for _i in range(14):
		var n24b: Vector2 = (_joystick.get("_origin") as Vector2) + Vector2(130.0, 0.0)
		_send_drag(0, n24b, n24b - fp24)
		fp24 = n24b
		await physics_frame
		if not bool(_joystick.get("_active")) or bool(_joystick.get("_mouse_active")) or int(_joystick.call("get_tracked_touch_index")) != 0:
			dropped24 = true
	var dist24 := Vector2(_player.global_position.x - p_pre24.x, _player.global_position.z - p_pre24.z).length()
	_report(24, "Real mouse events during touch drag never interrupt", (not dropped24) and dist24 > 0.30,
		"dropped=%s mouse_active=%s idx=%d dist=%.2fm" % [str(dropped24), str(_joystick.get("_mouse_active")), int(_joystick.call("get_tracked_touch_index")), dist24])

	# 25 (g). Rapid direction changes through full circle and back for >= 3.0s
	var dropped25 := false
	var t25_start := Time.get_ticks_msec()
	var step25 := 0
	var total_dist25 := 0.0
	var prev_p25 := _player.global_position
	while float(Time.get_ticks_msec() - t25_start) * 0.001 < 3.08:
		var phase := float(step25) * 0.22
		var angle := phase if float(Time.get_ticks_msec() - t25_start) < 1540.0 else (TAU * 4.0 - phase)
		var dir25 := Vector2(cos(angle), sin(angle)) * 125.0
		var next25: Vector2 = (_joystick.get("_origin") as Vector2) + dir25
		_send_drag(0, next25, next25 - fp24)
		fp24 = next25
		step25 += 1
		await physics_frame
		if not bool(_joystick.get("_active")) or int(_joystick.call("get_tracked_touch_index")) != 0:
			dropped25 = true
		total_dist25 += Vector2(_player.global_position.x - prev_p25.x, _player.global_position.z - prev_p25.z).length()
		prev_p25 = _player.global_position
	var elapsed25 := float(Time.get_ticks_msec() - t25_start) * 0.001
	_report(25, "Rapid full-circle & reverse direction changes >=3s", (not dropped25) and elapsed25 >= 3.0 and total_dist25 > 3.0,
		"elapsed=%.2fs dropped=%s dist=%.2fm" % [elapsed25, str(dropped25), total_dist25])

	# 26 (h). Ground-pad hold-to-upgrade while joystick active + 2nd finger taps ZoomInBtn + debug ring
	_game.call("add_cash", 10000000)
	var pads_node := _main.get_node_or_null("Pads")
	var cap_pad := pads_node.call("find_upgrade_pad_for", "upgrade", "capacity", "", true) as Area3D if pads_node != null else null
	var lvl_before26 := int(_game.call("upgrade_level", "capacity"))
	var zin_pos26 := _control_center_canvas(zoom_in_btn)
	var dropped26 := false
	_send_touch(0, fp24, false)
	await _wait_frames(2)
	if cap_pad != null:
		_player.global_position = cap_pad.global_position
	var vis26 := []
	for m in _joystick.get('_modal_cache'):
		if is_instance_valid(m) and (m as CanvasItem).is_visible_in_tree(): vis26.append(str(m.get_path()))
	print('PRE26 blocked=%s flag=%s modals=%s ' % [str(_joystick.call('is_input_blocked')), str(_joystick.get('_input_blocked')), str(vis26)])
	print('PRE26 active=%s trk=%s touches=%s blockedT=%s grace=%s pinch=%s mouse=%s' % [str(_joystick.get('_active')), str(_joystick.call('get_tracked_touch_index')), str(_joystick.get('_touches')), str(_joystick.get('_blocked_touches')), str(_joystick.get('_cancel_grace_active')), str(_joystick.get('_pinch_active')), str(_joystick.get('_mouse_active'))])
	var fp26 := Vector2(540.0, 1280.0)
	_joystick.set('debug_logging', true)
	print('SEND26 evpos=%s win=%s focus=%s st=%s' % [str(_canvas_to_event_pos(fp26)), str(DisplayServer.window_get_size()), str(DisplayServer.window_is_focused()), str(root.get_screen_transform())])
	_send_touch(0, fp26, true)
	print('SENT26 held=%s' % str(Input.is_anything_pressed()))
	await physics_frame
	print('POST26 pin=%s proc_in=%s in_tree=%s paused=%s canproc=%s blocked=%s joy=%s ' % [str(_joystick.get('process_mode')), str(_joystick.is_processing_input()), str(_joystick.is_inside_tree()), str(paused), str(_joystick.can_process()), str(_joystick.call('is_input_blocked')), str(_joystick.get_path())])
	print('POST26 active=%s trk=%s touches=%s blockedT=%s cnt=%s pos=%s' % [str(_joystick.get('_active')), str(_joystick.call('get_tracked_touch_index')), str(_joystick.get('_touches')), str(_joystick.get('_blocked_touches')), str(_joystick.call('get_debug_ring_count')), str(_joystick.get_viewport().get_visible_rect())])
	_joystick.call('print_debug_ring')
	await physics_frame
	_send_touch(1, zin_pos26, true)
	var t26_start := Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t26_start) * 0.001 < 0.72:
		# Keep finger 0 active (small deadzone wiggle so player stays standing on pad!)
		var next26: Vector2 = (_joystick.get("_origin") as Vector2) + Vector2(6.0, 0.0)
		_send_drag(0, next26, next26 - fp26)
		fp26 = next26
		await physics_frame
		if not bool(_joystick.get("_active")) or int(_joystick.call("get_tracked_touch_index")) != 0:
			dropped26 = true
	_send_touch(1, zin_pos26, false)
	await _wait_frames(3)
	_send_touch(0, fp26, false)
	await _wait_frames(2)
	var lvl_after26 := int(_game.call("upgrade_level", "capacity"))
	var dbg_cnt26 := int(_joystick.call("get_debug_ring_count"))
	_report(26, "Ground pad hold-to-upgrade + 2nd finger HUD tap + debug ring", (not dropped26) and (lvl_after26 - lvl_before26) >= 2 and dbg_cnt26 > 0,
		"dropped=%s cap_lvl=%d->%d dbg_ring=%d" % [str(dropped26), lvl_before26, lvl_after26, dbg_cnt26])

	print("TOUCHTEST_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, TOTAL_CHECKS])
	quit(0 if _failed == 0 else 1)







