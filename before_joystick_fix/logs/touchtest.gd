extends SceneTree

## 18-check touch / joystick / pinch-zoom / smooth-scroll suite for "ملك الفول".
## Uses ONLY InputEventScreenTouch and InputEventScreenDrag via Input.parse_input_event!
## Run:
##   D:\tools\godot\Godot_v4.8-stable_win64_console.exe --path D:\game --script D:\game\logs\touchtest.gd --resolution 540x960

const TOTAL_CHECKS: int = 18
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

	# 3. Second finger tap on HUD UpgradeButton during drag triggers upgrade without stopping walking
	var up_btn := _ui.get_node_or_null("Root/UpgradeButton") as Button
	var tracked_up_id := str(_ui.get("_tracked_upgrade_id"))
	var up_lvl_before := int(_game.call("upgrade_level", tracked_up_id))
	var p_pre3 := _player.global_position
	var up_center := _control_center_canvas(up_btn)
	_send_touch(1, up_center, true)
	for _i in range(3):
		f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(-130.0, 0.0), state)
	_send_touch(1, up_center, false)
	for _i in range(8):
		f0_pos = await _drag_step_with_active_check(0, f0_pos, _joystick.get("_origin") + Vector2(-130.0, 0.0), state)
	var up_lvl_after := int(_game.call("upgrade_level", tracked_up_id))
	var dist3 := Vector2(_player.global_position.x - p_pre3.x, _player.global_position.z - p_pre3.z).length()
	var c3_ok := up_lvl_after > up_lvl_before and bool(_joystick.get("_active")) and int(_joystick.call("get_tracked_touch_index")) == 0 and dist3 > 0.15
	_report(3, "2nd finger tap UpgradeButton during drag", c3_ok,
		"%s: %d->%d active=%s dist=%.2fm" % [tracked_up_id, up_lvl_before, up_lvl_after, str(_joystick.get("_active")), dist3])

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

	# 11. Lifting one finger after pinch keeps movement suspended (zero drift)
	_send_touch(1, pb, false)
	await physics_frame
	var p_pre11 := _player.global_position
	for step in range(14):
		var next_a := pa + Vector2(-12.0, 0.0)
		_send_drag(0, next_a, next_a - pa)
		pa = next_a
		await physics_frame
	var drift11 := _player.global_position.distance_to(p_pre11)
	var vec11: Vector2 = _joystick.call("get_vector")
	_report(11, "1-finger lift after pinch keeps suspended", vec11 == Vector2.ZERO and not bool(_joystick.get("_active")) and drift11 < 0.005,
		"vec=%s active=%s drift=%.5fm" % [str(vec11), str(_joystick.get("_active")), drift11])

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

	# 18. Upgrades Drawer vertical touch drag starting on a buy button scrolls cleanly without buying/deducting cash
	br_drawer.call("close_drawer")
	await process_frame
	await process_frame
	_game.call("add_cash", 1000000000)
	var up_side_btn := _ui.get_node_or_null("Root/SideMenu/SideBtn_upgrades") as Button
	await _tap_control(up_side_btn, 0)
	var up_drawer := _ui.call("get_upgrades_drawer") as Control
	await process_frame
	await process_frame
	await process_frame
	var up_scroll := up_drawer.find_child("UpgradesScroll", true, false) as ScrollContainer
	var list_box := up_drawer.get("_list_box") as VBoxContainer
	var up_rect := Rect2(up_scroll.get_global_transform_with_canvas().origin, up_scroll.size)
	var buy_btn := _find_visible_enabled_button(list_box, up_rect)
	var cash_bn_before: String = str(_game.get("cash_bn").call("to_save_string"))
	var up_scroll_before := up_scroll.scroll_vertical
	var c18_ok := false
	var up_scroll_after := up_scroll_before
	if buy_btn != null:
		var bp := _control_center_canvas(buy_btn)
		_send_touch(0, bp, true)
		await physics_frame
		for _s in range(12):
			var next_bp := bp + Vector2(0.0, -34.0)
			_send_drag(0, next_bp, next_bp - bp)
			bp = next_bp
			await physics_frame
		_send_touch(0, bp, false)
		await _wait_frames(6)
		up_scroll_after = up_scroll.scroll_vertical
		var cash_bn_after: String = str(_game.get("cash_bn").call("to_save_string"))
		c18_ok = up_scroll_after > up_scroll_before + 100 and cash_bn_after == cash_bn_before
	_report(18, "Upgrades drag on buy button scrolls without buying", c18_ok,
		"up_vis=%s cards=%d up_rect=%s scroll=%d->%d cash_unchanged=%s btn=%s" % [
			str(up_drawer.visible if up_drawer else false),
			list_box.get_child_count() if list_box else -1,
			str(up_rect),
			up_scroll_before, up_scroll_after,
			str(str(_game.get("cash_bn").call("to_save_string")) == cash_bn_before),
			str(buy_btn != null)
		])

	print("TOUCHTEST_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, TOTAL_CHECKS])
	quit(0 if _failed == 0 else 1)
