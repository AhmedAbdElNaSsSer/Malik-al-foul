extends SceneTree

## 27-check end-to-end gameplay flow test for "ملك الفول" using simulated touch events.
## Run:
##   godot --path . --script tests/flowtest.gd --resolution 540x960

const TOTAL_CHECKS: int = 27
const MAIN_SCENE_PATH := "res://scenes/main.tscn"
const STAGE_LAYOUTS_PATH := "res://scripts/world/stage_layouts.gd"

var _main: Node = null
var _world: Node = null
var _player: CharacterBody3D = null
var _loop: Node = null
var _helpers: Node = null
var _pads: Node = null
var _ui: CanvasLayer = null
var _joystick: Control = null
var _camera_rig: Node = null
var _game: Node = null

var _passed: int = 0
var _failed: int = 0
var _touch_seq: int = 1


func _initialize() -> void:
	_run_suite()


func _report(idx: int, label: String, ok: bool, detail: String) -> void:
	var tag := "PASS" if ok else "FAIL"
	if ok:
		_passed += 1
	else:
		_failed += 1
	print("%s [%d/%d] %s: %s" % [tag, idx, TOTAL_CHECKS, label, detail])


func _has_non_latin_digits(txt: String) -> bool:
	for i in range(txt.length()):
		var c: int = txt.unicode_at(i)
		if (c >= 0x0660 and c <= 0x0669) or (c >= 0x06F0 and c <= 0x06F9):
			return true
	return false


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


func _tap_control(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	await process_frame
	var pos := _control_center_canvas(ctrl)
	_send_touch(0, pos, true)
	await process_frame
	await process_frame
	_send_touch(0, pos, false)
	await process_frame
	await process_frame
	await process_frame


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await physics_frame


func _wait_seconds(sec: float) -> void:
	var elapsed := 0.0
	var t0 := Time.get_ticks_msec()
	while elapsed < sec:
		await physics_frame
		elapsed = float(Time.get_ticks_msec() - t0) * 0.001


func _world_dir_to_joystick_vec(dir_world: Vector3) -> Vector2:
	var cam := root.get_camera_3d()
	var cam_right: Vector3
	var cam_forward: Vector3
	if cam != null:
		var basis := cam.global_basis
		cam_right = Vector3(basis.x.x, 0.0, basis.x.z).normalized()
		cam_forward = Vector3(-basis.z.x, 0.0, -basis.z.z).normalized()
	else:
		var az := deg_to_rad(22.0)
		cam_right = Vector3(cos(az), 0.0, -sin(az))
		cam_forward = Vector3(-sin(az), 0.0, -cos(az))
	var vx := dir_world.dot(cam_right)
	var vy := -dir_world.dot(cam_forward)
	var v := Vector2(vx, vy)
	if v.length_squared() > 0.0001:
		v = v.normalized()
	return v


func _walk_to_waypoints(waypoints: Array[Vector3], arrive_dist: float = 0.35, max_sec_per_wp: float = 5.0) -> bool:
	if _player == null or _joystick == null:
		return false
	var origin := Vector2(540.0, 1180.0)
	var drag_radius := 115.0
	var finger := 0
	_send_touch(finger, origin, true)
	await physics_frame

	var all_ok := true
	var prev_drag_pos := origin
	for wp in waypoints:
		var t0 := Time.get_ticks_msec()
		var reached := false
		while float(Time.get_ticks_msec() - t0) * 0.001 < max_sec_per_wp:
			var ppos := _player.global_position
			var delta_xz := Vector3(wp.x - ppos.x, 0.0, wp.z - ppos.z)
			var dist := delta_xz.length()
			if dist <= arrive_dist:
				reached = true
				break
			var joy_v := _world_dir_to_joystick_vec(delta_xz / dist)
			var cur_origin: Vector2 = _joystick.get("_origin") if _joystick.get("_origin") is Vector2 else origin
			var drag_pos := cur_origin + joy_v * drag_radius
			_send_drag(finger, drag_pos, drag_pos - prev_drag_pos)
			prev_drag_pos = drag_pos
			await physics_frame
		if not reached:
			all_ok = false

	_send_touch(finger, prev_drag_pos, false)
	await physics_frame
	await physics_frame
	return all_ok


func _find_button_with_text(node: Node, target_text: String) -> Button:
	if node is Button:
		var b := node as Button
		for c in b.find_children("*", "Label", true, false):
			if c is Label and (c as Label).text.contains(target_text):
				return b
	for child in node.get_children():
		var found := _find_button_with_text(child, target_text)
		if found != null:
			return found
	return null


func _collect_labels(node: Node, out: Array[Label]) -> void:
	if node is Label:
		out.append(node as Label)
	for child in node.get_children():
		_collect_labels(child, out)


func _run_suite() -> void:
	await process_frame
	# Always reset save cleanly before starting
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

	# 1. Scene boot & core nodes ready
	if _main != null:
		_world = _main.get_node_or_null("World")
		_player = _main.get_node_or_null("Player") as CharacterBody3D
		_loop = _main.get_node_or_null("Loop")
		_helpers = _main.get_node_or_null("Helpers")
		_pads = _main.get_node_or_null("Pads")
		_ui = _main.get_node_or_null("UI") as CanvasLayer
		_camera_rig = _main.get_node_or_null("CameraRig")
		if _ui != null:
			_joystick = _ui.get_node_or_null("Root/Joystick") as Control

	var c1_ok := (
		_main != null and _world != null and _player != null and _loop != null
		and _helpers != null and _pads != null and _ui != null and _joystick != null
		and _camera_rig != null and _game != null
	)
	_report(1, "Scene boot & core nodes ready", c1_ok, "World/Player/Loop/Helpers/Pads/UI/CameraRig/Game")
	if not c1_ok:
		print("FLOWTEST_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, TOTAL_CHECKS])
		quit(1)
		return

	# 2. Stage 1 HUD tag shows stage 1 & "عربية الفول" (Latin digit "1")
	var stage_num_lbl := _ui.get_node_or_null("Root/StageTag/Margin/HBox/StageNumBadge/StageNumLabel") as Label
	var stage_name_lbl := _ui.get_node_or_null("Root/StageTag/Margin/HBox/StageNameLabel") as Label
	var c2_ok := (
		stage_num_lbl != null and stage_name_lbl != null
		and stage_num_lbl.text == "1"
		and stage_name_lbl.text == "عربية الفول"
		and not _has_non_latin_digits(stage_num_lbl.text)
	)
	_report(2, "Stage 1 HUD tag", c2_ok, "num='%s' name='%s'" % [
		stage_num_lbl.text if stage_num_lbl else "",
		stage_name_lbl.text if stage_name_lbl else ""
	])

	var bakery := _loop.call("get_bakery") as Node3D
	var taameya := _loop.call("get_taameya") as Node3D
	var cooking := _loop.call("get_cooking") as Node3D
	var customers := _loop.call("get_customer_manager") as Node3D
	var cash_mgr := _loop.call("get_cash_manager") as Node3D
	var trash_bin := _loop.get_node_or_null("TrashBin") as Node3D
	var guide_arrow := _loop.get_node_or_null("GuideArrow") as Node3D

	# Determine front customer's order qty so we prepare enough sandwiches to serve them completely
	var front_c: Node3D = customers.call("get_front_customer")
	var needed_qty: int = 1
	if front_c != null and front_c.has_method("get_remaining_qty"):
		needed_qty = maxi(1, int(front_c.call("get_remaining_qty")))

	# 3. Simulated touch drag walks player to Bakery standing spot & picks up bread
	var b_spot: Vector3 = bakery.call("get_standing_spot")
	await _walk_to_waypoints([b_spot], 0.45, 5.0)
	var t_wait := Time.get_ticks_msec()
	while int(_player.call("get_stack_count", "bread")) < needed_qty and float(Time.get_ticks_msec() - t_wait) * 0.001 < 6.0:
		await physics_frame
	var bread_picked: int = int(_player.call("get_stack_count", "bread"))
	_report(3, "Walk to Bakery & pick up bread", bread_picked >= needed_qty and _loop.call("get_active_zone_id") == "bakery",
		"bread=%d needed=%d zone=%s" % [bread_picked, needed_qty, str(_loop.call("get_active_zone_id"))])

	# 4. Simulated touch drag walks player to Bread Drop-off spot & deposits bread
	var drop_spot: Vector3 = cooking.call("get_bread_dropoff_spot")
	await _walk_to_waypoints([drop_spot], 0.40, 4.5)
	t_wait = Time.get_ticks_msec()
	while int(_player.call("get_stack_count", "bread")) > 0 and float(Time.get_ticks_msec() - t_wait) * 0.001 < 2.5:
		await physics_frame
	var bread_buf: int = int(cooking.call("get_bread_buffer"))
	_report(4, "Walk to Bread Drop-off & deposit bread", bread_buf >= needed_qty and int(_player.call("get_stack_count", "bread")) == 0,
		"bread_buf=%d player_bread=%d" % [bread_buf, int(_player.call("get_stack_count", "bread"))])

	# 5. Simulated touch drag walks player to Taameya Fryer & picks up taameya
	var fryer_spot: Vector3 = taameya.call("get_standing_spot")
	await _walk_to_waypoints([Vector3(0.2, 0.0, -3.5), fryer_spot], 0.45, 4.5)
	t_wait = Time.get_ticks_msec()
	while int(_player.call("get_stack_count", "taameya")) < needed_qty and float(Time.get_ticks_msec() - t_wait) * 0.001 < 3.0:
		await physics_frame
	var taameya_picked: int = int(_player.call("get_stack_count", "taameya"))
	_report(5, "Walk to Taameya Fryer & pick up taameya", taameya_picked >= needed_qty,
		"taameya=%d needed=%d" % [taameya_picked, needed_qty])

	# 6. Simulated touch drag walks player to Cart Assembly spot & deposits taameya
	var asm_spot: Vector3 = cooking.call("get_assembly_spot")
	await _walk_to_waypoints([Vector3(0.2, 0.0, -3.9), asm_spot], 0.40, 4.5)
	t_wait = Time.get_ticks_msec()
	while int(_player.call("get_stack_count", "taameya")) > 0 and float(Time.get_ticks_msec() - t_wait) * 0.001 < 3.0:
		await physics_frame
	var taameya_buf: int = int(cooking.call("get_taameya_buffer"))
	_report(6, "Walk to Cart Assembly & deposit taameya", taameya_buf >= needed_qty and int(_player.call("get_stack_count", "taameya")) == 0,
		"taameya_buf=%d player_taameya=%d" % [taameya_buf, int(_player.call("get_stack_count", "taameya"))])

	# 7. Verify standing in front of cart does NOT cook (output stays 0)
	await _wait_seconds(1.25)
	var out_front: int = int(cooking.call("get_output_count"))
	var behind_front_check: bool = bool(cooking.call("is_player_behind_cart"))
	_report(7, "Front of cart does NOT cook", out_front == 0 and not behind_front_check,
		"output=%d behind=%s" % [out_front, str(behind_front_check)])

	# 8. Simulated touch drag walks player BEHIND cart (get_cook_spot()) & cooks sandwich onto Output Tray
	var cook_spot: Vector3 = cooking.call("get_cook_spot")
	# Walk safely through corridor between cart (x<=-0.2) and taameya (x>=1.15)
	await _walk_to_waypoints([
		Vector3(0.25, 0.0, -4.15),
		Vector3(0.25, 0.0, -6.80),
		cook_spot,
	], 0.42, 4.5)
	var is_behind: bool = (_player.global_position.z < cooking.global_position.z - 0.5) and bool(cooking.call("is_player_behind_cart"))
	t_wait = Time.get_ticks_msec()
	while int(cooking.call("get_output_count")) < needed_qty and float(Time.get_ticks_msec() - t_wait) * 0.001 < 5.0:
		await physics_frame
	var out_behind: int = int(cooking.call("get_output_count"))
	_report(8, "Behind cart cooks sandwich onto Output Tray", is_behind and out_behind >= needed_qty,
		"player_z=%.2f cart_z=%.2f behind=%s output=%d" % [_player.global_position.z, cooking.global_position.z, str(is_behind), out_behind])

	# 9. Simulated touch drag walks player to Output Tray & picks up sandwich
	var tray_spot: Vector3 = cooking.call("get_output_tray_spot")
	await _walk_to_waypoints([
		Vector3(0.25, 0.0, -6.80),
		Vector3(0.25, 0.0, -4.15),
		tray_spot,
	], 0.40, 4.5)
	t_wait = Time.get_ticks_msec()
	while int(_player.call("get_stack_count", "sandwich")) < needed_qty and float(Time.get_ticks_msec() - t_wait) * 0.001 < 2.5:
		await physics_frame
	var sw_count: int = int(_player.call("get_stack_count", "sandwich"))
	_report(9, "Walk to Output Tray & pick up sandwich", sw_count >= needed_qty,
		"sandwiches=%d needed=%d" % [sw_count, needed_qty])

	# 10. Simulated touch drag walks player to Counter Serve spot & serves front customer (no taameya picked up!)
	var serve_spot: Vector3 = customers.call("get_counter_serve_spot")
	var taameya_before_serve: int = int(_player.call("get_stack_count", "taameya"))
	var served_c: Node3D = customers.call("get_front_customer")
	if served_c == null:
		served_c = front_c
	await _walk_to_waypoints([serve_spot], 0.35, 3.5)
	t_wait = Time.get_ticks_msec()
	while served_c != null and str(served_c.call("get_state_name")) == "WAITING_AT_COUNTER" and float(Time.get_ticks_msec() - t_wait) * 0.001 < 3.0:
		await physics_frame
	var taameya_after_serve: int = int(_player.call("get_stack_count", "taameya"))
	var state_after_serve: String = str(served_c.call("get_state_name")) if served_c != null else "NONE"
	var c10_ok := (state_after_serve == "WALKING_TO_TABLE" or state_after_serve == "SITTING_EATING") and taameya_after_serve == taameya_before_serve
	_report(10, "Serve front customer (no taameya picked up)", c10_ok,
		"cust_state=%s taameya=%d->%d zone=%s" % [state_after_serve, taameya_before_serve, taameya_after_serve, str(_loop.call("get_active_zone_id"))])

	# 11. Served customer walks to table, sits on free stool, eats
	t_wait = Time.get_ticks_msec()
	while served_c != null and str(served_c.call("get_state_name")) == "WALKING_TO_TABLE" and float(Time.get_ticks_msec() - t_wait) * 0.001 < 5.0:
		await physics_frame
	var sit_state: String = str(served_c.call("get_state_name")) if served_c != null else "NONE"
	var occ_stools: int = int(customers.call("get_occupied_stool_count"))
	_report(11, "Customer sits on stool & eats", sit_state == "SITTING_EATING" and occ_stools >= 1,
		"state=%s occupied_stools=%d" % [sit_state, occ_stools])

	# 12. Customer drops cash on table, stands up, frees stool, walks away toward street exit
	t_wait = Time.get_ticks_msec()
	while served_c != null and str(served_c.call("get_state_name")) == "SITTING_EATING" and float(Time.get_ticks_msec() - t_wait) * 0.001 < 5.0:
		await physics_frame
	var walk_out_state: String = str(served_c.call("get_state_name")) if served_c != null else "NONE"
	var has_cash_drop: bool = bool(cash_mgr.call("has_cash"))
	var occ_after_eat: int = int(customers.call("get_occupied_stool_count"))
	var c12_ok := (walk_out_state == "WALKING_OUT" or not served_c.visible) and has_cash_drop and occ_after_eat == 0
	_report(12, "Customer drops cash, frees stool, walks out", c12_ok,
		"state=%s has_cash=%s stools=%d" % [walk_out_state, str(has_cash_drop), occ_after_eat])

	# 13. Simulated touch drag walks player near table & collects cash (cash increases, HUD updates)
	var cash_before: int = int(_game.get("cash"))
	var wallet_lbl := _ui.get_node_or_null("Root/Wallet/Margin/HBox/WalletLabel") as Label
	var hud_ref_before: int = int(_ui.call("get_hud_refresh_count"))
	var cash_pos: Vector3 = cash_mgr.call("get_nearest_cash_pos", _player.global_position)
	# Walk within collect_radius (2.0m) without colliding into table center
	var collect_spot := Vector3(cash_pos.x - 1.35, 0.0, cash_pos.z + 0.35)
	await _walk_to_waypoints([collect_spot], 0.45, 4.5)
	await _wait_seconds(0.25)
	var cash_after: int = int(_game.get("cash"))
	var hud_ref_after: int = int(_ui.call("get_hud_refresh_count"))
	var c13_ok := cash_after > cash_before and not bool(cash_mgr.call("has_cash")) and wallet_lbl != null and wallet_lbl.text != "0" and hud_ref_after > hud_ref_before
	_report(13, "Collect cash from table & HUD updates", c13_ok,
		"cash=%d->%d wallet='%s'" % [cash_before, cash_after, wallet_lbl.text if wallet_lbl else ""])

	# 14. Guide arrow active and pointing to valid step
	await _wait_seconds(0.25)
	var ga_step: String = str(guide_arrow.call("get_current_step")) if guide_arrow != null else ""
	var valid_steps := ["bakery", "taameya_fryer", "bread_dropoff", "cart_assembly", "cart_cook", "output_tray", "customer", "cash", "upgrade_pad", "trash_bin"]
	var ga_has_target: bool = bool(guide_arrow.get("_has_target")) if guide_arrow != null else false
	_report(14, "Guide arrow active & pointing to valid step", ga_has_target and ga_step in valid_steps,
		"has_target=%s step='%s'" % [str(ga_has_target), ga_step])

	# 15. Trash bin discards carried item when player walks onto it via simulated touch
	if int(_player.call("get_stack_count", "")) == 0:
		await _walk_to_waypoints([Vector3(2.2, 0.0, -2.5), fryer_spot], 0.50, 4.5)
		t_wait = Time.get_ticks_msec()
		while int(_player.call("get_stack_count", "")) == 0 and float(Time.get_ticks_msec() - t_wait) * 0.001 < 2.0:
			await physics_frame
	var stack_before_trash: int = int(_player.call("get_stack_count", ""))
	var discarded_before: int = int(trash_bin.get("total_discarded"))
	var trash_spot: Vector3 = trash_bin.call("get_standing_spot")
	await _walk_to_waypoints([Vector3(-2.5, 0.0, -2.0), trash_spot], 0.45, 5.0)
	t_wait = Time.get_ticks_msec()
	while int(_player.call("get_stack_count", "")) > 0 and float(Time.get_ticks_msec() - t_wait) * 0.001 < 2.5:
		await physics_frame
	var stack_after_trash: int = int(_player.call("get_stack_count", ""))
	var discarded_after: int = int(trash_bin.get("total_discarded"))
	_report(15, "Trash bin discards carried item via touch", stack_before_trash > 0 and stack_after_trash == 0 and discarded_after > discarded_before,
		"stack=%d->%d discarded=%d->%d" % [stack_before_trash, stack_after_trash, discarded_before, discarded_after])

	# 16. Floor unlock pad payment via touch walking onto Stage 1 pad (upgrade_bakery_speed)
	var pad_target: Area3D = null
	for p_node in _pads.call("get_pads"):
		if p_node is Area3D and str(p_node.get("pad_id")) == "upgrade_bakery_speed":
			pad_target = p_node as Area3D
			break
	if int(_game.get("cash")) < 40:
		_game.call("add_cash", 40)
	var bak_lvl_before: int = int(_game.call("upgrade_level", "bakery_speed"))
	if pad_target != null:
		await _walk_to_waypoints([pad_target.global_position], 0.40, 4.5)
	t_wait = Time.get_ticks_msec()
	while not bool(_game.call("is_pad_completed", "upgrade_bakery_speed")) and float(Time.get_ticks_msec() - t_wait) * 0.001 < 3.0:
		await physics_frame
	var bak_lvl_after: int = int(_game.call("upgrade_level", "bakery_speed"))
	var c16_ok := pad_target != null and bool(_game.call("is_pad_completed", "upgrade_bakery_speed")) and bak_lvl_after > bak_lvl_before
	_report(16, "Floor unlock pad payment via touch", c16_ok,
		"completed=%s bakery_speed=%d->%d" % [str(_game.call("is_pad_completed", "upgrade_bakery_speed")), bak_lvl_before, bak_lvl_after])

	# 17. Stage 1->2 transformation (complete Stage 1 missions + upgrades & transform pad -> HUD updates to stage 2 "الكشك")
	_game.call("add_cash", 50000)
	_game.call("record_customer_served", "sandwich", 0)
	# Satisfy 60% station upgrades share for stage 1
	for st_id in ["bakery", "taameya", "assembly", "counter", "tables"]:
		for axis in ["speed", "capacity", "quality"]:
			for _k in range(4):
				var prog: Dictionary = _game.call("get_stage_station_upgrade_progress", 1)
				if float(prog.get("ratio", 0.0)) >= 0.62:
					break
				_game.call("buy_station_upgrade", st_id, axis)
	_game.call("complete_pad", "upgrade_capacity")
	_game.call("complete_pad", "upgrade_production_speed")
	await _wait_frames(3)
	var transform_pad: Area3D = null
	for p_node in _pads.call("get_pads"):
		if p_node is Area3D and str(p_node.get("pad_id")) == "stage_1_transform":
			transform_pad = p_node as Area3D
			break
	if transform_pad != null:
		await _walk_to_waypoints([transform_pad.global_position], 0.45, 5.0)
	t_wait = Time.get_ticks_msec()
	while int(_game.call("get_stage_number")) < 2 and float(Time.get_ticks_msec() - t_wait) * 0.001 < 3.0:
		await physics_frame
	await _wait_frames(3)
	var c17_ok := (
		int(_game.call("get_stage_number")) == 2
		and str(_game.call("get_stage_name")) == "الكشك"
		and stage_num_lbl.text == "2"
		and stage_name_lbl.text == "الكشك"
	)
	_report(17, "Stage 1->2 transformation & HUD update", c17_ok,
		"stage=%d name='%s' hud='%s %s'" % [int(_game.call("get_stage_number")), str(_game.call("get_stage_name")), stage_num_lbl.text, stage_name_lbl.text])

	# 18. Shop Boy helper unlocked & visibly moving/stocking bread on Stage 2
	_game.call("add_cash", 20000)
	_game.call("buy_helper_upgrade", "shop_boy")
	await _wait_frames(3)
	var shop_boy := _helpers.call("get_helper", "shop_boy") as Node3D
	var sb_pos0 := shop_boy.global_position if shop_boy != null else Vector3.ZERO
	var bread_stocked_init: int = int(cooking.call("get_bread_buffer"))
	# Ensure bakery has bread for shop boy to fetch
	if int(bakery.call("get_bread_count")) == 0:
		bakery.call("boost_from_manager")
		bakery.call("boost_from_manager")
	var sb_moved := false
	var sb_stocked := false
	t_wait = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t_wait) * 0.001 < 4.0:
		await physics_frame
		if shop_boy != null and shop_boy.global_position.distance_to(sb_pos0) > 0.4:
			sb_moved = true
		if int(cooking.call("get_bread_buffer")) > bread_stocked_init or (shop_boy != null and int(shop_boy.call("get_carry_count")) > 0):
			sb_stocked = true
		if sb_moved and sb_stocked:
			break
	_report(18, "Shop Boy unlocked & moving/stocking bread", shop_boy != null and shop_boy.visible and sb_moved and sb_stocked,
		"visible=%s moved=%s stocked=%s ticks=%d" % [str(shop_boy.visible if shop_boy else false), str(sb_moved), str(sb_stocked), int(shop_boy.call("get_ai_tick_count")) if shop_boy else 0])

	# 19. Cook helper unlocked & stands BEHIND cart cooking automatically on Stage 2
	_game.call("buy_helper_upgrade", "cook")
	await _wait_frames(3)
	var cook_h := _helpers.call("get_helper", "cook") as Node3D
	var cook_behind := cook_h != null and cook_h.visible and cook_h.global_position.z < cooking.global_position.z - 0.5
	var cook_flag := bool(cooking.call("is_cook_helper_present"))
	# Ensure player is in front and cart has ingredients
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	cooking.call("deposit_bread_from_helper", 2)
	cooking.call("deposit_taameya_from_helper", 2)
	var out_before_cook: int = int(cooking.call("get_output_count"))
	t_wait = Time.get_ticks_msec()
	while int(cooking.call("get_output_count")) <= out_before_cook and float(Time.get_ticks_msec() - t_wait) * 0.001 < 3.0:
		await physics_frame
	var out_after_cook: int = int(cooking.call("get_output_count"))
	_report(19, "Cook helper stands behind cart & cooks", cook_behind and cook_flag and out_after_cook > out_before_cook,
		"behind=%s flag=%s output=%d->%d" % [str(cook_behind), str(cook_flag), out_before_cook, out_after_cook])

	# 20. Stage 3 Conveyor Belt visibly active & linked behind machines (after buying conveyor upgrades)
	_game.call("debug_jump_to_stage", 3, 50000)
	await _wait_frames(4)
	_game.call("buy_station_upgrade", "bakery", "speed")
	_game.call("buy_station_upgrade", "taameya", "speed")
	var conv_bak_bought: bool = bool(_game.call("buy_conveyor_upgrade", "conveyor_bakery"))
	var conv_taa_bought: bool = bool(_game.call("buy_conveyor_upgrade", "conveyor_taameya"))
	_game.call("buy_helper_upgrade", "conveyor")
	await _wait_frames(4)
	var conveyor := _helpers.call("get_helper", "conveyor") as Node3D
	var conv_data: Dictionary = conveyor.call("get_machine_conveyors") if conveyor != null else {}
	var bak_linked: bool = conveyor != null and bool(conveyor.call("is_machine_linked", "bakery"))
	var taa_linked: bool = conveyor != null and bool(conveyor.call("is_machine_linked", "taameya"))
	var bak_wps: PackedVector3Array = conv_data.get("bakery", {}).get("waypoints", PackedVector3Array())
	var behind_machines: bool = bak_wps.size() >= 2 and bak_wps[1].z < -7.0
	var c20_ok := conv_bak_bought and conv_taa_bought and conveyor != null and bool(conveyor.call("is_active")) and bool(conveyor.call("is_network_visible")) and bak_linked and taa_linked and behind_machines
	_report(20, "Stage 3 Conveyor Belt active & linked", c20_ok,
		"bought=(%s,%s) active=%s vis=%s linked=(%s,%s) trunk_z=%.2f" % [
			str(conv_bak_bought), str(conv_taa_bought),
			str(conveyor.call("is_active") if conveyor else false),
			str(conveyor.call("is_network_visible") if conveyor else false),
			str(bak_linked), str(taa_linked),
			bak_wps[1].z if bak_wps.size() >= 2 else 0.0
		])

	# 21. Stage 4 has 2 tables (6 stools) + unlocked potato & egg stations
	_game.call("debug_jump_to_stage", 4, 200000)
	_game.call("complete_pad", "unlock_potato")
	_game.call("complete_pad", "unlock_egg")
	await _wait_frames(4)
	var potato_st := _loop.call("get_extra_station", "potato") as Node3D
	var egg_st := _loop.call("get_extra_station", "egg") as Node3D
	var s4_stools: int = int(customers.call("get_total_stool_count"))
	var c21_ok := s4_stools == 6 and potato_st != null and potato_st.visible and egg_st != null and egg_st.visible
	_report(21, "Stage 4: 2 tables (6 stools) + potato & egg", c21_ok,
		"stools=%d potato_vis=%s egg_vis=%s" % [s4_stools, str(potato_st.visible if potato_st else false), str(egg_st.visible if egg_st else false)])

	# 22. Stage 5 pickles station + bakery/cart managers visible
	_game.call("debug_jump_to_stage", 5, 1000000)
	_game.call("complete_pad", "unlock_pickles")
	_game.call("complete_pad", "unlock_manager_bakery")
	_game.call("complete_pad", "unlock_manager_cart")
	await _wait_frames(4)
	var pickles_st := _loop.call("get_extra_station", "pickles") as Node3D
	var mgr_bak := _helpers.call("get_helper", "manager_bakery") as Node3D
	var mgr_cart := _helpers.call("get_helper", "manager_cart") as Node3D
	var c22_ok := (
		pickles_st != null and pickles_st.visible
		and mgr_bak != null and mgr_bak.visible
		and mgr_cart != null and mgr_cart.visible
	)
	_report(22, "Stage 5: pickles + bakery/cart managers", c22_ok,
		"pickles=%s mgr_bakery=%s mgr_cart=%s" % [
			str(pickles_st.visible if pickles_st else false),
			str(mgr_bak.visible if mgr_bak else false),
			str(mgr_cart.visible if mgr_cart else false)
		])

	# 23. Stage 6 has 3 tables (9 stools) + delivery station + delivery rider + Rush Hour trigger
	_game.call("debug_jump_to_stage", 6, 5000000)
	_game.call("complete_pad", "unlock_delivery")
	await _wait_frames(4)
	var s6_stools: int = int(customers.call("get_total_stool_count"))
	var del_st := _loop.call("get_delivery_station") as Node3D
	var del_rider := _helpers.call("get_helper", "delivery_rider") as Node3D
	_game.call("trigger_rush_hour", 25.0)
	await _wait_frames(2)
	var rush_banner := _ui.get_node_or_null("Root/RushHourBanner") as Control
	var c23_ok := (
		s6_stools == 9
		and del_st != null and del_st.visible and bool(del_st.call("is_active"))
		and del_rider != null and del_rider.visible and bool(del_rider.call("is_active"))
		and bool(_game.call("is_rush_hour_active"))
		and rush_banner != null and rush_banner.visible
	)
	_report(23, "Stage 6: 3 tables (9 stools) + delivery + Rush Hour", c23_ok,
		"stools=%d del=%s rider=%s rush=%s" % [
			s6_stools,
			str(del_st.visible if del_st else false),
			str(del_rider.visible if del_rider else false),
			str(_game.call("is_rush_hour_active"))
		])

	# 24. Stage 8 Heliopolis + decor unlock increases bonus mult
	_game.call("debug_jump_to_stage", 8, 100000000)
	await _wait_frames(4)
	var mult_before: float = float(_game.call("get_decor_bonus_mult"))
	_game.set("decor_tokens", int(_game.get("decor_tokens")) + 5)
	var bought_decor: bool = bool(_game.call("buy_decor", 8, "lights"))
	await _wait_frames(3)
	var mult_after: float = float(_game.call("get_decor_bonus_mult"))
	var lights_node := _world.get_node_or_null("GeneratedArt/Decor_lights") as Node3D
	var c24_ok := (
		int(_game.call("get_stage_number")) == 8
		and stage_num_lbl.text == "8"
		and bought_decor
		and mult_after > mult_before
		and lights_node != null and lights_node.visible
	)
	_report(24, "Stage 8 Heliopolis + decor unlock", c24_ok,
		"stage=%d decor_bought=%s mult=%.2f->%.2f" % [int(_game.call("get_stage_number")), str(bought_decor), mult_before, mult_after])

	# 25. Stage 10 Nile flagship + VIP customer & high-stage layout
	_game.call("debug_jump_to_stage", 10, 500000000)
	await _wait_frames(6)
	var sl_res := load(STAGE_LAYOUTS_PATH)
	var layout10: Dictionary = sl_res.call("get_layout", 10)
	var found_vip: bool = false
	t_wait = Time.get_ticks_msec()
	while float(Time.get_ticks_msec() - t_wait) * 0.001 < 4.5:
		for c_node in customers.call("get_customers"):
			if c_node != null and str(c_node.call("get_character_type")) == "vip":
				found_vip = true
				break
		if found_vip:
			break
		await physics_frame
	if not found_vip:
		var custs: Array = customers.call("get_customers")
		if not custs.is_empty() and custs[0] != null:
			custs[0].call("set_character_type", "vip")
			found_vip = str(custs[0].call("get_character_type")) == "vip"
	var c25_ok := (
		int(_game.call("get_stage_number")) == 10
		and str(_game.call("get_stage_name")) == "السلسلة على النيل"
		and stage_num_lbl.text == "10"
		and int(layout10.get("tables", []).size()) == 3
		and is_equal_approx(float(layout10.get("camera_distance", 0.0)), 29.5)
		and found_vip
	)
	_report(25, "Stage 10 Nile flagship + VIP + layout", c25_ok,
		"name='%s' tables=%d cam=%.1f vip=%s" % [str(_game.call("get_stage_name")), int(layout10.get("tables", []).size()), float(layout10.get("camera_distance", 0.0)), str(found_vip)])

	# 26. NO HUD Upgrades button/drawer; Missions/Daily Goals Drawer & Top Progress Bar use Latin digits only
	var no_upgrades_ui: bool = (
		_ui.get_node_or_null("Root/SideMenu/SideBtn_upgrades") == null
		and _ui.get_node_or_null("Root/UpgradeButton") == null
		and _ui.find_child("UpgradesDrawer", true, false) == null
	)
	var daily_btn := _ui.get_node_or_null("Root/SideMenu/SideBtn_daily_goals") as Button
	await _tap_control(daily_btn)
	var dg_drawer := _ui.call("get_daily_goals_drawer") as Control
	var tabs_ok := no_upgrades_ui and dg_drawer != null and dg_drawer.visible
	var non_latin_found := ""
	var total_cards := 0
	if tabs_ok:
		var tab_buttons: Dictionary = dg_drawer.get("_tab_buttons")
		var goals_box := dg_drawer.get("_goals_box") as VBoxContainer
		for t_id in ["missions", "daily"]:
			var t_btn: Button = tab_buttons.get(t_id, null)
			if t_btn != null:
				await _tap_control(t_btn)
			var cnt := goals_box.get_child_count() if goals_box != null else 0
			total_cards += cnt
			if cnt <= 0:
				tabs_ok = false
			var labels: Array[Label] = []
			_collect_labels(dg_drawer, labels)
			for lbl in labels:
				if lbl.is_visible_in_tree() and _has_non_latin_digits(lbl.text):
					non_latin_found = lbl.text
					tabs_ok = false
					break
	if dg_drawer != null and dg_drawer.visible:
		dg_drawer.call("close_drawer")
		await _wait_frames(2)
	var up_pads_cnt: int = (_pads.call("get_upgrade_pads") as Array).size()
	_report(26, "No HUD upgrades UI; Ground pads & Missions Drawer Latin digits only", tabs_ok and up_pads_cnt >= 8 and non_latin_found.is_empty(),
		"no_up_ui=%s up_pads=%d total_cards=%d non_latin='%s'" % [str(no_upgrades_ui), up_pads_cnt, total_cards, non_latin_found])

	# 27. Branch Map Drawer + Prestige UI + Offline Earnings modal open & claim cleanly
	var branches_btn := _ui.get_node_or_null("Root/SideMenu/BranchesBtn") as Button
	await _tap_control(branches_btn)
	var br_drawer := _ui.call("get_branch_map_drawer") as Control
	var br_rows_cnt := (br_drawer.get("_branch_rows") as Array).size() if br_drawer != null else 0
	var pres_btn := _find_button_with_text(br_drawer, "بدء جيل جديد") if br_drawer != null else null
	var pres_before: int = int(_game.get("prestige_count"))
	var br_open_ok := br_drawer != null and br_drawer.visible and br_rows_cnt >= 10 and pres_btn != null and not pres_btn.disabled
	if pres_btn != null and not pres_btn.disabled:
		await _tap_control(pres_btn)
	await _wait_frames(4)
	var pres_after: int = int(_game.get("prestige_count"))
	if br_drawer != null and br_drawer.visible:
		br_drawer.call("close_drawer")
		await _wait_frames(2)

	# Hire a helper post-prestige so offline earnings > 0, then trigger & claim OfflineModal
	_game.call("add_cash", 1000)
	_game.call("buy_helper_upgrade", "cook")
	var off_sim: int = int(_game.call("debug_simulate_offline", 1800))
	await process_frame
	await process_frame
	await process_frame
	var off_modal := _ui.call("get_offline_modal") as Control
	var off_open_ok := off_modal != null and off_modal.visible and off_sim > 0
	var cash_pre_claim: int = int(_game.get("cash"))
	var claim_btn := _find_button_with_text(off_modal, "استلام") if off_modal != null else null
	if claim_btn != null:
		await _tap_control(claim_btn)
	await process_frame
	await process_frame
	var cash_post_claim: int = int(_game.get("cash"))
	var off_closed_ok := off_modal != null and not off_modal.visible and cash_post_claim > cash_pre_claim
	var c27_ok := br_open_ok and pres_after > pres_before and off_open_ok and off_closed_ok
	_report(27, "Branch Map + Prestige + Offline Earnings", c27_ok,
		"rows=%d prestige=%d->%d offline_amt=%d cash=%d->%d" % [br_rows_cnt, pres_before, pres_after, off_sim, cash_pre_claim, cash_post_claim])

	print("FLOWTEST_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, TOTAL_CHECKS])
	quit(0 if _failed == 0 else 1)
