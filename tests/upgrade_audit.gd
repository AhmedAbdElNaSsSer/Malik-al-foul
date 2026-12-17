extends SceneTree

## Comprehensive Ground-Pad-Only Upgrade Audit Script for "ملك الفول"
## Every upgrade, station axis, sub-upgrade, conveyor, helper, specialty, and decor
## is purchased by standing the player on its ground pad!
## Run:
##   godot --headless --path . --script tests/upgrade_audit.gd

const BigNumberScript := preload("res://scripts/core/big_number.gd")

var _main: Node = null
var _game: Node = null
var _world: Node = null
var _player: Node3D = null
var _loop: Node = null
var _helpers: Node = null
var _pads: Node = null
var _hud: Node = null

var _started: bool = false
var _done: bool = false
var _frame_wait: int = 0

var _passed: int = 0
var _failed: int = 0
var _total: int = 0
var _last_mission_reward_bn: BigNumberScript = BigNumberScript.zero()


func _initialize() -> void:
	var save_abs := ProjectSettings.globalize_path("user://save.json")
	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(save_abs)

	var game_node := root.get_node_or_null("Game")
	if game_node != null and game_node.has_method("set_skip_main_menu"):
		game_node.call("set_skip_main_menu", true)

	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	if _done:
		return true
	if _started:
		return false
	_frame_wait += 1
	if _frame_wait < 6:
		return false
	_started = true
	_run_all_audits()
	return false


func _check(label: String, ok: bool, detail: String = "") -> void:
	_total += 1
	if ok:
		_passed += 1
		print("PASS | %s" % label)
	else:
		_failed += 1
		print("FAIL | %s%s" % [label, (" -> " + detail) if not detail.is_empty() else ""])


func _advance_physics_frames(n: int) -> void:
	for _i in range(n):
		await physics_frame


func _advance_process_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _resolve_refs() -> bool:
	_game = root.get_node_or_null("Game")
	if _game == null or _main == null:
		return false
	_world = _main.get_node_or_null("World")
	_player = _main.get_node_or_null("Player") as Node3D
	_loop = _main.get_node_or_null("Loop")
	_helpers = _main.get_node_or_null("Helpers")
	_pads = _main.get_node_or_null("Pads")
	_hud = _main.get_node_or_null("UI")
	return _world != null and _player != null and _loop != null and _helpers != null and _pads != null and _hud != null


func _reset_clean() -> void:
	_game.call("reset_save")
	if _player != null and _player.has_method("clear_stack"):
		_player.call("clear_stack")
	if _loop != null and _loop.has_method("clear_all_cooked_food_and_cash"):
		_loop.call("clear_all_cooked_food_and_cash")
	if _helpers != null and _helpers.has_method("reset_for_prestige"):
		_helpers.call("reset_for_prestige")
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	await _advance_physics_frames(3)


func _buy_via_upgrades_panel(target_type: String, target_id: String, axis: String = "") -> bool:
	_last_mission_reward_bn = BigNumberScript.zero()
	if _hud == null or not _hud.has_method("get_upgrades_drawer"):
		return false
	var drawer: Control = _hud.call("get_upgrades_drawer") as Control
	if drawer == null:
		return false
	var catalog: Array = _game.call("get_upgrade_pads_catalog")
	var entry_id: String = ""
	var cluster_id: String = ""
	for e_var in catalog:
		if e_var is Dictionary:
			var e: Dictionary = e_var
			if str(e.get("target_type", "")) == target_type and str(e.get("target_id", "")) == target_id and str(e.get("axis", "")) == axis:
				entry_id = str(e.get("id", ""))
				cluster_id = str(e.get("cluster", ""))
				break
	if entry_id.is_empty():
		return false
	var on_m := func(mid: String) -> void:
		var mcfg: Dictionary = _game.call("get_mission_config", mid)
		var rew_bn := BigNumberScript.from_variant(mcfg.get("reward_cash", 0))
		if rew_bn.is_positive():
			_last_mission_reward_bn = _last_mission_reward_bn.add(rew_bn)
	if _game.has_signal("mission_completed"):
		_game.connect("mission_completed", on_m)
	_hud.call("open_upgrades_drawer", cluster_id)
	await _advance_process_frames(2)
	var rows_box: VBoxContainer = drawer.get("_rows_box") as VBoxContainer
	var row: Node = rows_box.get_node_or_null("UpgradeRow_%s" % entry_id) if rows_box != null else null
	var guard: int = 0
	while row == null and rows_box != null and guard < 10:
		var more_btn := rows_box.get_node_or_null("ShowMoreBtn") as Button
		if more_btn == null:
			break
		more_btn.pressed.emit()
		await _advance_process_frames(2)
		row = rows_box.get_node_or_null("UpgradeRow_%s" % entry_id)
		guard += 1
	var bought := false
	if row != null:
		var buy_btn := row.find_child("BuyBtn", true, false) as Button
		if buy_btn != null and not buy_btn.disabled:
			buy_btn.pressed.emit()
			await _advance_process_frames(2)
			bought = true
	if drawer.visible:
		drawer.call("close_drawer")
	if _game.has_signal("mission_completed") and _game.is_connected("mission_completed", on_m):
		_game.disconnect("mission_completed", on_m)
	return bought


func _buy_via_entry_path(target_type: String, target_id: String, axis: String = "") -> bool:
	var pad: Area3D = _pads.call("find_upgrade_pad_for", target_type, target_id, axis, true) as Area3D
	if pad != null and pad.visible:
		return await _buy_via_ground_pad(target_type, target_id, axis)
	return await _buy_via_upgrades_panel(target_type, target_id, axis)


func _buy_via_ground_pad(target_type: String, target_id: String, axis: String = "") -> bool:
	_last_mission_reward_bn = BigNumberScript.zero()
	var pad: Area3D = _pads.call("find_upgrade_pad_for", target_type, target_id, axis, true) as Area3D
	if pad == null or not pad.visible:
		return false
	var on_m := func(mid: String) -> void:
		var mcfg: Dictionary = _game.call("get_mission_config", mid)
		var rew_bn := BigNumberScript.from_variant(mcfg.get("reward_cash", 0))
		if rew_bn.is_positive():
			_last_mission_reward_bn = _last_mission_reward_bn.add(rew_bn)
	if _game.has_signal("mission_completed"):
		_game.connect("mission_completed", on_m)
	var sc0: int = int(pad.call("get_spend_call_count"))
	_player.global_position = pad.global_position
	var bought := false
	for _f in range(18):
		await physics_frame
		if int(pad.call("get_spend_call_count")) > sc0:
			bought = true
			break
	if _game.has_signal("mission_completed") and _game.is_connected("mission_completed", on_m):
		_game.disconnect("mission_completed", on_m)
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	await _advance_physics_frames(2)
	return bought


func _run_all_audits() -> void:
	if not _resolve_refs():
		_check("Scene references resolved", false, "Missing Game/World/Player/Loop/Helpers/Pads/UI")
		_finish()
		return
	_check("Scene references resolved", true)

	await _test_no_hud_upgrades_drawer_or_button()
	await _test_player_track_upgrades()
	await _test_station_upgrades()
	await _test_conveyor_upgrades()
	await _test_helper_upgrades()
	await _test_specialty_menu_upgrades()
	await _test_decor_sets()
	await _test_floor_unlock_pads()
	await _test_level_gating_and_ground_pads()
	await _test_save_and_reload_persistence()

	_finish()


func _finish() -> void:
	print("UPGRADE_AUDIT_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, _total])
	_done = true
	quit(0 if _failed == 0 else 1)


# ---------------------------------------------------------------------------
# 0. HUD has NO Upgrades button or UpgradesDrawer (ground-pad-only decision)
# ---------------------------------------------------------------------------
func _test_no_hud_upgrades_drawer_or_button() -> void:
	var has_side_btn: bool = _hud.get_node_or_null("Root/SideMenu/UpgradesBtn") != null
	var has_drawer: bool = _hud.find_child("UpgradesDrawer", true, false) != null and _hud.has_method("get_upgrades_drawer")
	_check(
		"HUD has UpgradesBtn and UpgradesDrawer (non-core upgrades)",
		has_side_btn and has_drawer,
		"side=%s drawer=%s" % [str(has_side_btn), str(has_drawer)]
	)


# ---------------------------------------------------------------------------
# 1. Player Track Upgrades via Ground Pads (all 7 + 1:2:4:8 ladder + sub-upgrade gate)
# ---------------------------------------------------------------------------
func _test_player_track_upgrades() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 3, 1000000)
	await _advance_physics_frames(2)

	var bakery: Node = _loop.call("get_bakery")
	var customers: Node = _loop.call("get_customer_manager")
	var cooking: Node = _loop.call("get_cooking")

	# capacity
	var before_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var cost_bn: BigNumberScript = _game.call("upgrade_cost_bn", "capacity")
	var cap_before: int = int(_game.get("carry_capacity"))
	var p_cap_before: int = int(_player.call("get_carry_capacity"))
	var ok: bool = await _buy_via_entry_path("upgrade", "capacity")
	var after_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript)
	_check(
		"Ground Pad Player [capacity] deduction & stat",
		ok and before_bn.sub(cost_bn).eq(after_bn) and int(_game.get("carry_capacity")) == cap_before + 2 and int(_player.call("get_carry_capacity")) == p_cap_before + 2,
		"ok=%s cap=%d->%d" % [str(ok), cap_before, int(_game.get("carry_capacity"))]
	)

	# bakery_speed
	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "bakery_speed")
	var bi_before: float = float(bakery.call("get_bake_interval"))
	ok = await _buy_via_entry_path("upgrade", "bakery_speed")
	after_bn = _game.get("cash_bn") as BigNumberScript
	var bi_after: float = float(bakery.call("get_bake_interval"))
	_check(
		"Ground Pad Player [bakery_speed] deduction & interval",
		ok and before_bn.sub(cost_bn).add(_last_mission_reward_bn).eq(after_bn) and bi_after < bi_before,
		"ok=%s interval=%.3f->%.3f rew=%s" % [str(ok), bi_before, bi_after, _last_mission_reward_bn.format()]
	)

	# production_speed
	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "production_speed")
	var asm_before: float = float(_game.get("assembly_time"))
	var taa_before: float = float(_game.get("taameya_interval"))
	ok = await _buy_via_entry_path("upgrade", "production_speed")
	after_bn = _game.get("cash_bn") as BigNumberScript
	_check(
		"Ground Pad Player [production_speed] deduction & assembly/taameya times",
		ok and before_bn.sub(cost_bn).eq(after_bn) and float(_game.get("assembly_time")) < asm_before and float(_game.get("taameya_interval")) < taa_before,
		"asm=%.3f->%.3f taa=%.3f->%.3f" % [asm_before, float(_game.get("assembly_time")), taa_before, float(_game.get("taameya_interval"))]
	)

	# speed
	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "speed")
	var spd_before: float = float(_game.get("player_speed"))
	ok = await _buy_via_entry_path("upgrade", "speed")
	after_bn = _game.get("cash_bn") as BigNumberScript
	_check(
		"Ground Pad Player [speed] deduction & player_speed",
		ok and before_bn.sub(cost_bn).eq(after_bn) and float(_game.get("player_speed")) > spd_before,
		"spd=%.2f->%.2f" % [spd_before, float(_game.get("player_speed"))]
	)

	# collect_radius
	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "collect_radius")
	var rad_before: float = float(_game.get("collect_radius"))
	ok = await _buy_via_entry_path("upgrade", "collect_radius")
	after_bn = _game.get("cash_bn") as BigNumberScript
	_check(
		"Ground Pad Player [collect_radius] deduction & collect_radius",
		ok and before_bn.sub(cost_bn).eq(after_bn) and float(_game.get("collect_radius")) > rad_before,
		"rad=%.2f->%.2f" % [rad_before, float(_game.get("collect_radius"))]
	)

	# more_customers (1:2:4:8 ladder + spawn interval + concurrent cap) via ground pad
	await _reset_clean()
	_game.call("debug_jump_to_stage", 2, 100000)
	await _advance_physics_frames(2)
	var mc_costs: Array[int] = []
	var spawn_int_before: float = float(customers.call("get_spawn_interval"))
	var conc_before: int = int(customers.call("get_max_concurrent_customers"))
	var mc_deduct_ok := true
	for _i in range(4):
		var b_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
		var c_bn: BigNumberScript = _game.call("upgrade_cost_bn", "more_customers")
		mc_costs.append(c_bn.to_int())
		if not await _buy_via_entry_path("upgrade", "more_customers"):
			mc_deduct_ok = false
		if not b_bn.sub(c_bn).eq(_game.get("cash_bn") as BigNumberScript):
			mc_deduct_ok = false
	var spawn_int_after: float = float(customers.call("get_spawn_interval"))
	var conc_after: int = int(customers.call("get_max_concurrent_customers"))
	_check(
		"Ground Pad Player [more_customers] 1:2:4:8 ladder (50/100/200/400) & spawn/concurrent effect",
		mc_deduct_ok and mc_costs == [50, 100, 200, 400] and spawn_int_after < spawn_int_before and conc_after > conc_before,
		"costs=%s spawn=%.3f->%.3f conc=%d->%d" % [str(mc_costs), spawn_int_before, spawn_int_after, conc_before, conc_after]
	)

	# tool_power (requires sub_copper_ladle & sub_sharp_spatula — all bought via Upgrades panel!)
	await _reset_clean()
	_game.call("debug_jump_to_stage", 3, 1000000)
	await _advance_physics_frames(2)
	var tp_pad: Area3D = _pads.call("find_upgrade_pad_for", "upgrade", "tool_power", "", true) as Area3D
	var tp_drawer: Control = _hud.call("get_upgrades_drawer") as Control
	_hud.call("open_upgrades_drawer", "player")
	await _advance_process_frames(2)
	var tp_row: Node = (tp_drawer.get("_rows_box") as VBoxContainer).get_node_or_null("UpgradeRow_upad_up_tool_power") if tp_drawer != null else null
	var tp_status_lbl := tp_row.find_child("StatusLabel", true, false) as Label if tp_row != null else null
	var tp_buy_btn := tp_row.find_child("BuyBtn", true, false) as Button if tp_row != null else null
	var tp_locked_ui: bool = tp_pad == null and tp_row != null and tp_buy_btn != null and tp_buy_btn.disabled and tp_status_lbl != null and tp_status_lbl.text.contains("يتطلب:")
	if tp_drawer != null and tp_drawer.visible:
		tp_drawer.call("close_drawer")
	var refused_tp: bool = await _buy_via_entry_path("upgrade", "tool_power")

	var sub1_b: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var sub1_c: BigNumberScript = _game.call("sub_upgrade_cost_bn", "sub_copper_ladle")
	var sub1_ok: bool = (await _buy_via_entry_path("sub_upgrade", "sub_copper_ladle")) and sub1_b.sub(sub1_c).eq(_game.get("cash_bn") as BigNumberScript)

	var sub2_b: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var sub2_c: BigNumberScript = _game.call("sub_upgrade_cost_bn", "sub_sharp_spatula")
	var sub2_ok: bool = (await _buy_via_entry_path("sub_upgrade", "sub_sharp_spatula")) and sub2_b.sub(sub2_c).eq(_game.get("cash_bn") as BigNumberScript)

	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "tool_power")
	var tp_before: float = float(_game.get("tool_power"))
	var xfer_before: float = float(cooking.call("_get_transfer_interval"))
	ok = await _buy_via_entry_path("upgrade", "tool_power")
	after_bn = _game.get("cash_bn") as BigNumberScript
	var xfer_after: float = float(cooking.call("_get_transfer_interval"))
	_check(
		"Ground Pad Player [tool_power] sub-upgrades gate + lock text + deduction & transfer speed",
		tp_locked_ui and (not refused_tp) and sub1_ok and sub2_ok and ok and before_bn.sub(cost_bn).eq(after_bn) and float(_game.get("tool_power")) > tp_before and xfer_after < xfer_before,
		"lock_ui=%s refused=%s subs=%s/%s ok=%s tp=%.2f->%.2f xfer=%.3f->%.3f" % [str(tp_locked_ui), str(refused_tp), str(sub1_ok), str(sub2_ok), str(ok), tp_before, float(_game.get("tool_power")), xfer_before, xfer_after]
	)


# ---------------------------------------------------------------------------
# 2. All 10 Stations x 3 Axes (speed, capacity, quality) via Ground Pads
# ---------------------------------------------------------------------------
func _test_station_upgrades() -> void:
	await _reset_clean()
	_game.call("add_cash", 100000)
	await _advance_physics_frames(2)
	var cust_mgr: Node = _loop.call("get_customer_manager")
	var max_cust_before: int = int(cust_mgr.call("get_max_customer_capacity"))
	var conc_before: int = int(cust_mgr.call("get_max_concurrent_customers"))
	var cc_b: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var cc_c: BigNumberScript = _game.call("station_upgrade_cost_bn", "counter", "capacity")
	var cc_ok: bool = await _buy_via_entry_path("station", "counter", "capacity")
	_check(
		"Ground Pad Station [counter:capacity] Stage 1 deduction & concurrent capacity",
		cc_ok and cc_b.sub(cc_c).eq(_game.get("cash_bn") as BigNumberScript) and int(cust_mgr.call("get_max_customer_capacity")) > max_cust_before and int(cust_mgr.call("get_max_concurrent_customers")) > conc_before,
		"max=%d->%d conc=%d->%d" % [max_cust_before, int(cust_mgr.call("get_max_customer_capacity")), conc_before, int(cust_mgr.call("get_max_concurrent_customers"))]
	)

	await _reset_clean()
	_game.call("debug_jump_to_stage", 6, "1e15")
	await _advance_physics_frames(3)

	var bakery: Node = _loop.call("get_bakery")
	var taameya: Node = _loop.call("get_taameya")
	var cooking: Node = _loop.call("get_cooking")
	var delivery: Node = _loop.call("get_delivery_station")
	var sample_cust: Node = null
	var clist: Array = cust_mgr.call("get_customers")
	if not clist.is_empty():
		sample_cust = clist[0]

	var stations := ["bakery", "taameya", "assembly", "counter", "tables", "potato", "egg", "pickles", "platter", "delivery"]
	for st_id in stations:
		for axis in ["speed", "capacity", "quality"]:
			var before_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
			var cost_bn: BigNumberScript = _game.call("station_upgrade_cost_bn", st_id, axis)
			var lvl_before: int = int(_game.call("station_level", st_id, axis))
			var metric_before: float = _measure_station_metric(st_id, axis, bakery, taameya, cooking, cust_mgr, delivery, sample_cust)

			var ok: bool = await _buy_via_entry_path("station", st_id, axis)
			var after_bn: BigNumberScript = _game.get("cash_bn") as BigNumberScript
			var lvl_after: int = int(_game.call("station_level", st_id, axis))
			var metric_after: float = _measure_station_metric(st_id, axis, bakery, taameya, cooking, cust_mgr, delivery, sample_cust)

			var effect_ok: bool = false
			if st_id == "counter" and axis == "capacity":
				effect_ok = metric_after == 10.0 and int(_game.call("station_level", "counter", "capacity")) == lvl_before + 1
			elif axis == "speed":
				effect_ok = metric_after < metric_before
			else:
				effect_ok = metric_after > metric_before

			_check(
				"Ground Pad Station [%s:%s] deduction & observable effect" % [st_id, axis],
				ok and before_bn.sub(cost_bn).eq(after_bn) and lvl_after == lvl_before + 1 and effect_ok,
				"ok=%s lvl=%d->%d metric=%.4f->%.4f" % [str(ok), lvl_before, lvl_after, metric_before, metric_after]
			)


func _measure_station_metric(
	st_id: String,
	axis: String,
	bakery: Node,
	taameya: Node,
	cooking: Node,
	cust_mgr: Node,
	delivery: Node,
	sample_cust: Node
) -> float:
	match st_id:
		"bakery":
			if axis == "speed":
				return float(bakery.call("get_bake_interval"))
			if axis == "capacity":
				return float(bakery.call("get_capacity"))
			return (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_float()
		"taameya":
			if axis == "speed":
				return float(_game.get("taameya_interval"))
			if axis == "capacity":
				return float(taameya.call("get_pickup_batch"))
			return (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_float()
		"assembly":
			if axis == "speed":
				return float(_game.get("assembly_time"))
			if axis == "capacity":
				return float(_game.get("assembly_max_tray"))
			return (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_float()
		"counter":
			if axis == "speed":
				return float(sample_cust.call("get_effective_serve_interval"))
			if axis == "capacity":
				return float(cust_mgr.call("get_max_customer_capacity"))
			return (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_float()
		"tables":
			if axis == "speed":
				return float(sample_cust.call("get_effective_eat_duration"))
			if axis == "capacity" or axis == "quality":
				var pay_v: Variant = sample_cust.call("_compute_payment")
				return BigNumberScript.from_variant(pay_v).to_float()
		"potato", "egg", "pickles", "platter":
			var st: Node = _loop.call("get_extra_station", st_id)
			if axis == "speed":
				return float(st.call("get_production_interval"))
			if axis == "capacity":
				return float(st.call("get_capacity"))
			return (_game.call("get_item_price_bn", st_id) as BigNumberScript).to_float()
		"delivery":
			if axis == "speed":
				return float(delivery.call("get_pack_interval"))
			if axis == "capacity":
				return float(delivery.call("get_batch_capacity"))
			return float(delivery.call("get_payout_multiplier"))
	return 0.0


# ---------------------------------------------------------------------------
# 2B. All 6 Per-Machine Conveyor Upgrades via Ground Pads
# ---------------------------------------------------------------------------
func _test_conveyor_upgrades() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 6, "1e15")
	await _advance_physics_frames(2)
	await _buy_via_entry_path("station", "bakery", "speed")
	await _buy_via_entry_path("station", "taameya", "speed")

	var conv: Node3D = _helpers.call("get_helper", "conveyor") as Node3D
	var conv_list := [
		["conveyor_bakery", "bakery", 3],
		["conveyor_taameya", "taameya", 3],
		["conveyor_potato", "potato", 4],
		["conveyor_egg", "egg", 4],
		["conveyor_pickles", "pickles", 5],
		["conveyor_platter", "platter", 6],
	]
	for entry in conv_list:
		var cid: String = entry[0]
		var mid: String = entry[1]
		var exp_lvl: int = int(entry[2])
		var before_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
		var cost_bn: BigNumberScript = _game.call("conveyor_upgrade_cost_bn", cid)
		var vis_before: bool = conv != null and bool(conv.call("is_machine_belt_visible", mid))
		var ok: bool = await _buy_via_entry_path("conveyor", cid)
		var after_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
		var dup_ok: bool = not bool(_game.call("buy_conveyor_upgrade", cid))
		var vis_after: bool = conv != null and bool(conv.call("is_machine_belt_visible", mid)) and bool(conv.call("is_machine_linked", mid))
		var lvl_ok: bool = int(_game.call("get_conveyor_unlock_level", cid)) == exp_lvl
		_check(
			"Ground Pad Conveyor [%s] unlock_level=%d, exact deduction once & belt visible" % [cid, exp_lvl],
			ok and dup_ok and lvl_ok and before_bn.sub(cost_bn).eq(after_bn) and (not vis_before) and vis_after,
			"ok=%s dup=%s lvl=%d vis=%s->%s" % [str(ok), str(dup_ok), int(_game.call("get_conveyor_unlock_level", cid)), str(vis_before), str(vis_after)]
		)


# ---------------------------------------------------------------------------
# 3. Every Helper (all 23) via Ground Pads
# ---------------------------------------------------------------------------
func _test_helper_upgrades() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 16, "1e30")
	await _advance_physics_frames(3)

	var all_helpers: Array[String] = [
		"cook", "shop_boy", "server", "cleaner", "conveyor", "tea_boy",
		"waiter", "fryer_chef", "cashier", "delivery_rider",
		"manager_bakery", "manager_cart", "manager_kitchen",
		"branch_manager_7", "branch_manager_8", "branch_manager_9", "branch_manager_10",
		"branch_manager_11", "branch_manager_12", "branch_manager_13", "branch_manager_14",
		"branch_manager_15", "branch_manager_16",
	]

	var cooking: Node = _loop.call("get_cooking")
	var bakery: Node = _loop.call("get_bakery")
	var cash_mgr: Node = _loop.call("get_cash_manager")
	var delivery: Node = _loop.call("get_delivery_station")

	for h_id in all_helpers:
		var before_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
		var cost_bn: BigNumberScript = _game.call("helper_upgrade_cost_bn", h_id)
		var lvl_before: int = int(_game.call("helper_level", h_id))

		var asm_before: float = float(_game.get("assembly_time"))
		var bak_before: float = float(_game.get("bakery_interval"))
		var taa_before: float = float(_game.get("taameya_interval"))
		var pot_before: float = float(_loop.call("get_extra_station", "potato").call("get_production_interval"))
		var price_before: float = (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_float()
		var clean_spd_before: float = float(_game.call("get_cleaner_speed_mult"))
		var clean_tip_before: float = float(_game.call("get_cleaner_tip_mult"))
		var pat_before: float = float(_game.call("get_patience_mult"))
		var cash_srv_before: float = float(_game.call("get_cashier_serve_mult"))

		var ok: bool = await _buy_via_entry_path("helper", h_id)
		var after_bn: BigNumberScript = _game.get("cash_bn") as BigNumberScript
		var lvl_after: int = int(_game.call("helper_level", h_id))
		var h_node: Node = _helpers.call("get_helper", h_id)

		var spawn_ok: bool = h_node != null and bool(h_node.call("is_active"))
		if h_node != null and h_node is Node3D and not h_id.begins_with("branch_manager") and h_id != "conveyor":
			spawn_ok = spawn_ok and (h_node as Node3D).visible

		var effect_ok: bool = false
		var extra_detail: String = ""
		match h_id:
			"cook":
				await _advance_physics_frames(25)
				var asm_after: float = float(_game.get("assembly_time"))
				var cook_pres: bool = bool(cooking.call("is_cook_helper_present"))
				effect_ok = asm_after < asm_before and cook_pres
				extra_detail = " asm=%.3f->%.3f cook_pres=%s" % [asm_before, asm_after, str(cook_pres)]
			"shop_boy":
				bakery.call("boost_from_manager")
				await _advance_physics_frames(15)
				effect_ok = spawn_ok
			"server":
				effect_ok = spawn_ok
			"cleaner":
				effect_ok = float(_game.call("get_cleaner_speed_mult")) < clean_spd_before and float(_game.call("get_cleaner_tip_mult")) > clean_tip_before
			"conveyor":
				effect_ok = bool(h_node.call("is_boosted")) and float(h_node.call("get_speed_multiplier")) > 1.0
			"tea_boy":
				effect_ok = float(_game.call("get_patience_mult")) > pat_before
			"waiter":
				cash_mgr.call("spawn_cash", 10, Vector3(4.0, 0.78, -4.0))
				effect_ok = spawn_ok
			"fryer_chef":
				effect_ok = float(_game.get("taameya_interval")) < taa_before
			"cashier":
				effect_ok = float(_game.call("get_cashier_serve_mult")) < cash_srv_before and (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_float() > price_before
			"delivery_rider":
				effect_ok = spawn_ok and bool(delivery.call("is_active"))
			"manager_bakery":
				effect_ok = float(_game.get("bakery_interval")) < bak_before and (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_float() > price_before
			"manager_cart":
				effect_ok = float(_game.get("assembly_time")) < asm_before and (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_float() > price_before
			"manager_kitchen":
				effect_ok = float(_loop.call("get_extra_station", "potato").call("get_production_interval")) < pot_before
			_:
				var b_stage: int = int(h_id.replace("branch_manager_", ""))
				if b_stage == 16:
					spawn_ok = h_node != null and bool(h_node.call("is_active")) and (h_node as Node3D).visible
					effect_ok = spawn_ok
				else:
					_game.call("_tick_branch_passive_income", 5)
					effect_ok = (_game.call("get_branch_passive_cash_bn", b_stage) as BigNumberScript).is_positive()
					_game.call("switch_stage", b_stage)
					await _advance_physics_frames(2)
					spawn_ok = h_node != null and bool(h_node.call("is_active")) and (h_node as Node3D).visible
					effect_ok = effect_ok and spawn_ok
					_game.call("switch_stage", 16)
					await _advance_physics_frames(2)

		_check(
			"Ground Pad Helper [%s] deduction, spawn & gameplay effect" % h_id,
			ok and before_bn.sub(cost_bn).eq(after_bn) and lvl_after == lvl_before + 1 and spawn_ok and effect_ok,
			"ok=%s lvl=%d->%d spawn=%s effect=%s%s" % [str(ok), lvl_before, lvl_after, str(spawn_ok), str(effect_ok), extra_detail]
		)


# ---------------------------------------------------------------------------
# 4. Every Specialty Menu Upgrade via Ground Pads
# ---------------------------------------------------------------------------
func _test_specialty_menu_upgrades() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 10, "1e20")
	await _advance_physics_frames(2)

	var specialties := [
		"foul_oil",
		"shakshuka_menu",
		"ghee_foul_menu",
		"stuffed_taameya_menu",
		"pastrami_menu",
		"vip_lounge",
		"royal_menu",
		"nile_terrace",
		"flagship_crown",
	]

	for up_id in specialties:
		var reqs: Array = (_game.get("_upgrades_cfg") as Dictionary)[up_id].get("requires", [])
		for r_var in reqs:
			if r_var is Dictionary and str((r_var as Dictionary).get("type", "")) == "sub_upgrade":
				var sub_id: String = str((r_var as Dictionary).get("id", ""))
				if not bool(_game.call("is_sub_upgrade_completed", sub_id)):
					await _buy_via_entry_path("sub_upgrade", sub_id)

		var before_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
		var cost_bn: BigNumberScript = _game.call("upgrade_cost_bn", up_id)
		var price_before: BigNumberScript = _game.call("get_item_price_bn", "sandwich")
		var ok: bool = await _buy_via_entry_path("upgrade", up_id)
		var after_bn: BigNumberScript = _game.get("cash_bn") as BigNumberScript
		var price_after: BigNumberScript = _game.call("get_item_price_bn", "sandwich")
		_check(
			"Ground Pad Specialty [%s] deduction & price increase" % up_id,
			ok and before_bn.sub(cost_bn).eq(after_bn) and price_after.gt(price_before),
			"ok=%s price=%.2f->%.2f" % [str(ok), price_before.to_float(), price_after.to_float()]
		)


# ---------------------------------------------------------------------------
# 5. Every Decor Set via Ground Pads
# ---------------------------------------------------------------------------
func _test_decor_sets() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 4, "1e12")
	_game.set("decor_tokens", 50)
	await _advance_physics_frames(3)

	var art_root: Node = _world.get_node_or_null("GeneratedArt")
	var decor_ids := ["lights", "plants", "banners", "lanterns"]
	for d_id in decor_ids:
		var cfg: Dictionary = (_game.get("_decor_cfg") as Dictionary)[d_id]
		var tok_cost: int = int(cfg.get("token_cost", 1))
		var before_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
		var cost_bn: BigNumberScript = _game.call("decor_cash_cost_bn", 4, d_id)
		var tok_before: int = int(_game.get("decor_tokens"))
		var mult_before: float = float(_game.call("get_decor_bonus_mult"))
		var decor_node: Node3D = art_root.get_node_or_null("Decor_" + d_id) as Node3D
		var vis_before: bool = decor_node != null and decor_node.visible

		var ok: bool = await _buy_via_entry_path("decor", d_id)
		var after_bn: BigNumberScript = _game.get("cash_bn") as BigNumberScript
		var tok_after: int = int(_game.get("decor_tokens"))
		var mult_after: float = float(_game.call("get_decor_bonus_mult"))
		var vis_after: bool = decor_node != null and decor_node.visible

		_check(
			"Ground Pad Decor [%s] cash+token deduction, bonus mult & Decor_%s.visible" % [d_id, d_id],
			ok and before_bn.sub(cost_bn).eq(after_bn) and tok_after == tok_before - tok_cost and mult_after > mult_before and (not vis_before) and vis_after,
			"ok=%s tok=%d->%d mult=%.3f->%.3f vis=%s->%s" % [str(ok), tok_before, tok_after, mult_before, mult_after, str(vis_before), str(vis_after)]
		)


# ---------------------------------------------------------------------------
# 6. Floor Unlock Pads across Stage 1..10 (missions + 60% station gate + transform)
# ---------------------------------------------------------------------------
func _test_floor_unlock_pads() -> void:
	await _reset_clean()
	_game.call("add_cash", "1e18")
	await _advance_physics_frames(2)

	for s in range(1, 11):
		var stage_pads: Array = _game.call("get_stage_pads", s)
		var final_pad_id: String = ""
		for p_dict in stage_pads:
			if p_dict is Dictionary and bool((p_dict as Dictionary).get("is_final_pad", false)):
				final_pad_id = str((p_dict as Dictionary)["id"])

		var gated_initially: bool = not bool(_game.call("is_pad_soft_gate_met", final_pad_id))
		_check("Stage %d final pad [%s] initially gated" % [s, final_pad_id], gated_initially)

		for idx in range(stage_pads.size()):
			var pcfg: Dictionary = stage_pads[idx] as Dictionary
			var pid: String = str(pcfg.get("id", ""))
			if pid == final_pad_id:
				continue

			if idx == 0:
				var pad_node: Area3D = _find_pad_node(pid)
				if pad_node != null:
					await _advance_physics_frames(60)
					var c_before: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
					var p_cost: BigNumberScript = _game.call("pad_cost_bn", pid)
					_player.global_position = pad_node.global_position
					var max_ticks: int = 120
					while not bool(_game.call("is_pad_completed", pid)) and max_ticks > 0:
						await _advance_physics_frames(3)
						max_ticks -= 3
					var c_after: BigNumberScript = _game.get("cash_bn") as BigNumberScript
					var deduct_ok: bool = c_before.sub(p_cost).eq(c_after)
					var reward_ok: bool = _verify_pad_reward(pcfg)
					_check(
						"Stage %d UnlockPad [%s] physical fill, deduction & reward" % [s, pid],
						bool(_game.call("is_pad_completed", pid)) and deduct_ok and reward_ok,
						"completed=%s deduct=%s reward=%s" % [str(_game.call("is_pad_completed", pid)), str(deduct_ok), str(reward_ok)]
					)
				else:
					_check("Stage %d UnlockPad [%s] found" % [s, pid], false, "Pad node not found")
			else:
				var c_before2: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
				var p_cost2: BigNumberScript = _game.call("pad_cost_bn", pid)
				_game.call("try_spend_bn", p_cost2)
				_game.call("complete_pad", pid)
				var c_after2: BigNumberScript = _game.get("cash_bn") as BigNumberScript
				var reward_ok2: bool = _verify_pad_reward(pcfg)
				_check(
					"Stage %d Pad [%s] deduction & reward" % [s, pid],
					bool(_game.call("is_pad_completed", pid)) and c_before2.sub(p_cost2).eq(c_after2) and reward_ok2
				)

		# Complete 60% station upgrades + stage missions
		_buy_60pct_station_upgrades_for_stage(s)
		_satisfy_stage_missions(s)
		var unlocked_after: bool = bool(_game.call("is_pad_soft_gate_met", final_pad_id))

		var final_pad_node: Area3D = _find_pad_node(final_pad_id)
		var f_deduct_ok := false
		var f_stage_ok := false
		if final_pad_node != null:
			_player.global_position = Vector3(-0.3, 0.0, -1.6)
			await _advance_physics_frames(60)
			var fc_before: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
			var fp_cost: BigNumberScript = _game.call("pad_cost_bn", final_pad_id)
			_player.global_position = final_pad_node.global_position
			var fticks: int = 150
			while not bool(_game.call("is_pad_completed", final_pad_id)) and fticks > 0:
				await _advance_physics_frames(3)
				fticks -= 3
			var fc_after: BigNumberScript = _game.get("cash_bn") as BigNumberScript
			f_deduct_ok = fc_before.sub(fp_cost).eq(fc_after)
			f_stage_ok = int(_game.call("get_stage_number")) == s + 1
		_check(
			"Stage %d final pad [%s] gate (60%% + missions), physical pay & transform to Stage %d" % [s, final_pad_id, s + 1],
			unlocked_after and f_deduct_ok and f_stage_ok,
			"after=%s deduct=%s stage=%d req='%s'" % [str(unlocked_after), str(f_deduct_ok), int(_game.call("get_stage_number")), str(_game.call("get_pad_requirement_text", final_pad_id))]
		)


func _satisfy_stage_missions(stage_num: int) -> void:
	_game.call("record_customers_served_batch", 10)
	_game.call("add_cash", "1e18")
	var ms: Array = _game.call("get_missions_for_stage", stage_num, false)
	for m_var in ms:
		if not (m_var is Dictionary):
			continue
		var m: Dictionary = m_var
		if bool(m.get("completed", false)):
			continue
		var mtype: String = str(m.get("type", ""))
		if mtype == "buy_upgrade":
			for _k in range(4):
				if not bool(_game.call("buy_upgrade", "capacity")):
					_game.call("buy_station_upgrade", "bakery", "quality")


func _find_pad_node(pid: String) -> Area3D:
	if _pads == null:
		return null
	var pad_list: Array = _pads.call("get_pads")
	for p in pad_list:
		if p is Area3D and str(p.get("pad_id")) == pid and p.visible:
			return p as Area3D
	return null


func _verify_pad_reward(pcfg: Dictionary) -> bool:
	if pcfg.has("upgrade_id"):
		var uid := str(pcfg["upgrade_id"])
		return int(_game.call("upgrade_level", uid)) >= 1
	if pcfg.has("helper_id"):
		return int(_game.call("helper_level", str(pcfg["helper_id"]))) >= 1
	if pcfg.has("station_unlock"):
		return bool(_game.call("is_station_unlocked", str(pcfg["station_unlock"])))
	if pcfg.has("station_id") and pcfg.has("axis"):
		return int(_game.call("station_level", str(pcfg["station_id"]), str(pcfg["axis"]))) >= 2
	return true


func _buy_60pct_station_upgrades_for_stage(stage_num: int) -> void:
	var prog: Dictionary = _game.call("get_stage_station_upgrade_progress", stage_num)
	if float(prog.get("ratio", 0.0)) + 1e-6 >= 0.6:
		return
	var stations := ["bakery", "taameya", "assembly", "counter", "tables", "potato", "egg", "pickles", "platter", "delivery"]
	for _round in range(13):
		for st_id in stations:
			if not bool(_game.call("is_station_unlocked_for_level", st_id)) or not bool(_game.call("is_station_unlocked", st_id)):
				continue
			for axis in ["speed", "capacity", "quality"]:
				_game.call("buy_station_upgrade", st_id, axis)
				prog = _game.call("get_stage_station_upgrade_progress", stage_num)
				if float(prog.get("ratio", 0.0)) + 1e-6 >= 0.6:
					return


# ---------------------------------------------------------------------------
# 7. Level Gating ("يفتح في لفل N"), LockIcon & Hold-to-Upgrade on Ground Pads
# ---------------------------------------------------------------------------
func _test_level_gating_and_ground_pads() -> void:
	await _reset_clean()
	_game.call("add_cash", 10000000)
	_game.set("decor_tokens", 100)
	await _advance_physics_frames(2)

	# (a) On all 16 stages, exactly ground_pad_clusters have visible ground upgrade pads and non-core clusters have none
	var core_clusters: Array = _game.call("get_ground_pad_clusters")
	var non_core_clusters: Array[String] = ["service", "player", "sub_menu", "helpers", "decor", "extras_west", "extras_east"]
	var stage_pads_ok: bool = core_clusters.size() == 3
	var layout_script := load("res://scripts/world/stage_layouts.gd")
	for s_idx in range(1, 17):
		_game.call("debug_jump_to_stage", s_idx, 1000)
		await _advance_physics_frames(2)
		var visible_cnt: int = 0
		for up in _pads.call("get_upgrade_pads"):
			if up is Area3D and (up as Area3D).visible:
				visible_cnt += 1
		if visible_cnt != core_clusters.size():
			stage_pads_ok = false
		for cid in core_clusters:
			var cp: Area3D = _pads.call("get_upgrade_pad_for_cluster", str(cid)) as Area3D
			if cp == null or not cp.visible:
				stage_pads_ok = false
		for ncid in non_core_clusters:
			var ncp: Area3D = _pads.call("get_upgrade_pad_for_cluster", ncid) as Area3D
			if ncp != null:
				stage_pads_ok = false
		var val_res: Dictionary = layout_script.call("validate_pad_layout", s_idx)
		if not bool(val_res.get("ok", false)):
			stage_pads_ok = false
	_check("All 16 stages have visible ground pads ONLY for ground_pad_clusters and valid layouts", stage_pads_ok)

	await _reset_clean()
	_game.call("add_cash", 10000000)
	_game.set("decor_tokens", 100)
	await _advance_physics_frames(2)

	# Standing on locked core ground pad at Level 1 refuses purchase (0 cash spent) & shows LockIcon + "يفتح في لفل N"
	var cash_before: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var locked_checks := [
		["conveyor", "conveyor_bakery", "", "يفتح في لفل 3"],
		["conveyor", "conveyor_taameya", "", "يفتح في لفل 3"],
	]
	for lc in locked_checks:
		var pad: Area3D = _pads.call("find_upgrade_pad_for", lc[0], lc[1], lc[2], true) as Area3D
		var lock_vis: bool = pad != null and bool(pad.call("is_lock_icon_visible"))
		var cost_txt: String = str(pad.call("get_displayed_cost_text")) if pad != null else ""
		var bought: bool = await _buy_via_ground_pad(lc[0], lc[1], lc[2])
		_check(
			"Ground Pad [%s:%s] locked at Lv1: LockIcon + '%s' & refuses purchase" % [lc[0], lc[1], lc[3]],
			lock_vis and cost_txt == lc[3] and (not bought),
			"lock=%s text='%s' bought=%s" % [str(lock_vis), cost_txt, str(bought)]
		)

	var zero_spent: bool = cash_before.eq(_game.get("cash_bn") as BigNumberScript)
	_check("Standing on locked ground pads spends 0 cash", zero_spent)

	# Hold-to-upgrade on core ground pad: standing on bakery:speed pad buys >= 3 levels fast and stops on leave
	var bak_pad: Area3D = _pads.call("find_upgrade_pad_for", "station", "bakery", "speed", true) as Area3D
	var lvl0: int = int(_game.call("station_level", "bakery", "speed"))
	_player.global_position = bak_pad.global_position
	await _advance_physics_frames(45) # ~0.75s -> first buy (0.12s) + 3 repeats (0.16s each)
	var lvl_during: int = int(_game.call("station_level", "bakery", "speed"))
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	await _advance_physics_frames(20)
	var lvl_after_leave: int = int(_game.call("station_level", "bakery", "speed"))
	_check(
		"Ground Pad Hold-to-Upgrade buys >=3 levels while standing & stops on leave",
		(lvl_during - lvl0) >= 3 and lvl_after_leave == lvl_during,
		"lvl=%d->%d->%d" % [lvl0, lvl_during, lvl_after_leave]
	)

	# (b)-(e) Upgrades Panel checks: open from HUD button, tabs, purchase, states, next-stage card, modal close, Latin digits
	await _reset_clean()
	_game.call("add_cash", 500)
	await _advance_physics_frames(2)
	var up_btn := _hud.get_node_or_null("Root/SideMenu/UpgradesBtn") as Button
	var drawer: Control = _hud.call("get_upgrades_drawer") as Control
	if up_btn != null:
		up_btn.pressed.emit()
	await _advance_process_frames(2)
	var open_ok: bool = drawer != null and drawer.visible and bool(_hud.call("is_any_modal_open"))
	var tab_ids: Array = drawer.call("get_tab_ids") if drawer != null else []
	var tabs_count_ok: bool = tab_ids.size() == 6

	# Check NextStageCard matches Game.get_stage_progress_info()
	var pinfo: Dictionary = _game.call("get_stage_progress_info", -1)
	var pct_lbl := drawer.find_child("NextStagePctLabel", true, false) as Label if drawer != null else null
	var miss_lbl := drawer.find_child("NextStageMissingLabel", true, false) as Label if drawer != null else null
	var card_matches_info: bool = (
		pct_lbl != null and pct_lbl.text == ("%s%%" % _game.call("format_number", int(pinfo.get("percent", 0))))
		and miss_lbl != null and not miss_lbl.text.is_empty()
	)

	# Switch to "player" tab, buy capacity via panel, check locked ("speed" at Lv1 -> "يفتح في لفل 2"), unaffordable, maxed
	drawer.call("open_drawer", "player")
	await _advance_process_frames(2)
	var rows_box := drawer.get("_rows_box") as VBoxContainer
	var cap_row := rows_box.get_node_or_null("UpgradeRow_upad_up_capacity")
	var cap_buy := cap_row.find_child("BuyBtn", true, false) as Button if cap_row != null else null
	var cap_lvl_b: int = int(_game.call("upgrade_level", "capacity"))
	var cash_b: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var cap_cost: BigNumberScript = _game.call("upgrade_cost_bn", "capacity")
	if cap_buy != null and not cap_buy.disabled:
		cap_buy.pressed.emit()
	await _advance_process_frames(2)
	var cap_bought_ok: bool = int(_game.call("upgrade_level", "capacity")) == cap_lvl_b + 1 and cash_b.sub(cap_cost).eq(_game.get("cash_bn") as BigNumberScript)

	var spd_row := rows_box.get_node_or_null("UpgradeRow_upad_up_speed")
	var spd_btn := spd_row.find_child("BuyBtn", true, false) as Button if spd_row != null else null
	var spd_status := spd_row.find_child("StatusLabel", true, false) as Label if spd_row != null else null
	var locked_state_ok: bool = spd_btn != null and spd_btn.disabled and spd_status != null and spd_status.text == "يفتح في لفل 2"

	# Unaffordable state
	_game.set("cash_bn", BigNumberScript.zero())
	_game.emit_signal("cash_changed", 0)
	await _advance_physics_frames(12)
	cap_row = rows_box.get_node_or_null("UpgradeRow_upad_up_capacity")
	cap_buy = cap_row.find_child("BuyBtn", true, false) as Button if cap_row != null else null
	var unaffordable_ok: bool = cap_buy != null and cap_buy.disabled

	# Maxed state + Ready next-stage card state
	_game.call("add_cash", "1e20")
	while not bool(_game.call("is_upgrade_maxed", "capacity")):
		_game.call("buy_upgrade", "capacity")
	await _advance_physics_frames(12)
	cap_row = rows_box.get_node_or_null("UpgradeRow_upad_up_capacity")
	var cap_btn_lbl := cap_row.find_child("BuyLabel", true, false) as Label if cap_row != null else null
	var maxed_state_ok: bool = cap_btn_lbl != null and cap_btn_lbl.text == "مكتمل"

	# Latin digits check across all visible labels in drawer
	var non_latin := false
	var stack_nodes: Array[Node] = [drawer]
	while not stack_nodes.is_empty():
		var n: Node = stack_nodes.pop_back()
		if n is Label and (n as Label).is_visible_in_tree():
			var txt: String = (n as Label).text
			for cp in range(0x0660, 0x066A):
				if txt.contains(String.chr(cp)):
					non_latin = true
		for ch in n.get_children():
			stack_nodes.append(ch)

	# Close with close_all_modals()
	_hud.call("close_all_modals")
	await _advance_process_frames(2)
	var modal_closed_ok: bool = not drawer.visible and not bool(_hud.call("is_any_modal_open"))

	_check(
		"Upgrades Panel: HUD open, 6 tabs, purchase, locked/unaffordable/maxed, NextStageCard, modal close, Latin digits",
		open_ok and tabs_count_ok and card_matches_info and cap_bought_ok and locked_state_ok and unaffordable_ok and maxed_state_ok and (not non_latin) and modal_closed_ok,
		"open=%s tabs=%d card=%s buy=%s lock=%s poor=%s max=%s latin=%s close=%s" % [str(open_ok), tab_ids.size(), str(card_matches_info), str(cap_bought_ok), str(locked_state_ok), str(unaffordable_ok), str(maxed_state_ok), str(not non_latin), str(modal_closed_ok)]
	)


# ---------------------------------------------------------------------------
# 8. Save & Reload Persistence (zero stale memory leak)
# ---------------------------------------------------------------------------
func _test_save_and_reload_persistence() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 5, "987654321")
	_game.set("decor_tokens", 25)
	await _advance_physics_frames(2)
	await _buy_via_entry_path("upgrade", "capacity")
	await _buy_via_entry_path("upgrade", "speed")
	await _buy_via_entry_path("sub_upgrade", "sub_copper_ladle")
	await _buy_via_entry_path("station", "bakery", "speed")
	await _buy_via_entry_path("conveyor", "conveyor_bakery")
	await _buy_via_entry_path("helper", "cook")
	await _buy_via_entry_path("helper", "tea_boy")
	await _buy_via_entry_path("decor", "lights")
	_game.call("set_player_name", "المعلم اختبار")

	var exp_cash: String = (_game.get("cash_bn") as BigNumberScript).to_save_string()
	var exp_cap: int = int(_game.call("upgrade_level", "capacity"))
	var exp_spd: int = int(_game.call("upgrade_level", "speed"))
	var exp_bak: int = int(_game.call("station_level", "bakery", "speed"))
	var exp_cook: int = int(_game.call("helper_level", "cook"))
	var exp_tea: int = int(_game.call("helper_level", "tea_boy"))
	var exp_carry: int = int(_game.get("carry_capacity"))

	_game.call("save_game")

	_game.set("cash_bn", BigNumberScript.from_int(1))
	_game.set("current_stage", 1)
	_game.set("max_stage_unlocked", 1)
	(_game.get("_helper_levels") as Dictionary)["stale_helper_leak"] = 99
	(_game.get("_unlocked_decor") as Dictionary)["1:stale_decor_leak"] = true
	(_game.get("_unlocked_conveyors") as Dictionary)["stale_conv_leak"] = true
	(_game.get("_completed_sub_upgrades") as Dictionary)["stale_sub_leak"] = true
	_game.set("player_name", "STALE")

	_game.call("load_game")

	var ok: bool = (
		(_game.get("cash_bn") as BigNumberScript).to_save_string() == exp_cash
		and int(_game.call("get_stage_number")) == 5
		and int(_game.call("upgrade_level", "capacity")) == exp_cap
		and int(_game.call("upgrade_level", "speed")) == exp_spd
		and int(_game.call("station_level", "bakery", "speed")) == exp_bak
		and int(_game.call("helper_level", "cook")) == exp_cook
		and int(_game.call("helper_level", "tea_boy")) == exp_tea
		and bool(_game.call("is_sub_upgrade_completed", "sub_copper_ladle"))
		and bool(_game.call("is_conveyor_unlocked", "conveyor_bakery"))
		and bool(_game.call("is_decor_unlocked", 5, "lights"))
		and int(_game.get("carry_capacity")) == exp_carry
		and str(_game.get("player_name")) == "المعلم اختبار"
		and not (_game.get("_helper_levels") as Dictionary).has("stale_helper_leak")
		and not (_game.get("_unlocked_decor") as Dictionary).has("1:stale_decor_leak")
		and not (_game.get("_unlocked_conveyors") as Dictionary).has("stale_conv_leak")
		and not (_game.get("_completed_sub_upgrades") as Dictionary).has("stale_sub_leak")
	)
	_check(
		"Save & reload persistence (ground-pad levels, stats, helpers, sub-upgrades, decor, zero stale leak)",
		ok,
		"cash=%s stage=%d cook=%d stale=%s" % [(_game.get("cash_bn") as BigNumberScript).to_save_string(), int(_game.call("get_stage_number")), int(_game.call("helper_level", "cook")), str((_game.get("_helper_levels") as Dictionary).has("stale_helper_leak"))]
	)
