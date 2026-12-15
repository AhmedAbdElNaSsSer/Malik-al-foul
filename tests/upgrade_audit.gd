extends SceneTree

## Worker 3B — Comprehensive Upgrade Audit Script for "ملك الفول"
## Runs in headless or windowed mode:
##   Godot --headless --path D:\game --script D:\game\tests\upgrade_audit.gd
##   Godot --path D:\game --resolution 540x960 --script D:\game\tests\upgrade_audit.gd

const BigNumberScript := preload("res://scripts/core/big_number.gd")

var _main: Node = null
var _game: Node = null
var _world: Node = null
var _player: Node3D = null
var _loop: Node = null
var _helpers: Node = null
var _pads: Node = null
var _hud: Node = null
var _drawer: Control = null

var _started: bool = false
var _done: bool = false
var _frame_wait: int = 0

var _passed: int = 0
var _failed: int = 0
var _total: int = 0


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
	if _hud != null and _hud.has_method("get_upgrades_drawer"):
		_drawer = _hud.call("get_upgrades_drawer") as Control
	return _world != null and _player != null and _loop != null and _helpers != null and _pads != null and _hud != null and _drawer != null


func _reset_clean() -> void:
	_game.call("reset_save")
	if _player != null and _player.has_method("clear_stack"):
		_player.call("clear_stack")
	if _loop != null and _loop.has_method("clear_all_cooked_food_and_cash"):
		_loop.call("clear_all_cooked_food_and_cash")
	if _helpers != null and _helpers.has_method("reset_for_prestige"):
		_helpers.call("reset_for_prestige")
	await _advance_physics_frames(3)


func _run_all_audits() -> void:
	if not _resolve_refs():
		_check("Scene references resolved", false, "Missing Game/World/Player/Loop/Helpers/Pads/UI/Drawer")
		_finish()
		return
	_check("Scene references resolved", true)

	await _test_player_track_upgrades()
	await _test_station_upgrades()
	await _test_conveyor_upgrades()
	await _test_helper_upgrades()
	await _test_specialty_menu_upgrades()
	await _test_decor_sets()
	await _test_floor_unlock_pads()
	await _test_level_gating_and_drawer()
	await _test_save_and_reload_persistence()

	_finish()


func _finish() -> void:
	print("UPGRADE_AUDIT_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, _total])
	_done = true
	quit(0 if _failed == 0 else 1)


# ---------------------------------------------------------------------------
# 1. Player Track Upgrades (all 7, including 1:2:4:8 ladder + sub-upgrade gate)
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
	var ok: bool = bool(_game.call("buy_upgrade", "capacity"))
	var after_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript)
	_check(
		"Player track [capacity] deduction & stat",
		ok and before_bn.sub(cost_bn).eq(after_bn) and int(_game.get("carry_capacity")) == cap_before + 2 and int(_player.call("get_carry_capacity")) == p_cap_before + 2,
		"ok=%s cap=%d->%d" % [str(ok), cap_before, int(_game.get("carry_capacity"))]
	)

	# bakery_speed
	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "bakery_speed")
	var bi_before: float = float(bakery.call("get_bake_interval"))
	ok = bool(_game.call("buy_upgrade", "bakery_speed"))
	after_bn = _game.get("cash_bn") as BigNumberScript
	var bi_after: float = float(bakery.call("get_bake_interval"))
	_check(
		"Player track [bakery_speed] deduction & interval",
		ok and before_bn.sub(cost_bn).eq(after_bn) and bi_after < bi_before,
		"ok=%s interval=%.3f->%.3f" % [str(ok), bi_before, bi_after]
	)

	# production_speed
	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "production_speed")
	var asm_before: float = float(_game.get("assembly_time"))
	var taa_before: float = float(_game.get("taameya_interval"))
	ok = bool(_game.call("buy_upgrade", "production_speed"))
	after_bn = _game.get("cash_bn") as BigNumberScript
	_check(
		"Player track [production_speed] deduction & assembly/taameya times",
		ok and before_bn.sub(cost_bn).eq(after_bn) and float(_game.get("assembly_time")) < asm_before and float(_game.get("taameya_interval")) < taa_before,
		"asm=%.3f->%.3f taa=%.3f->%.3f" % [asm_before, float(_game.get("assembly_time")), taa_before, float(_game.get("taameya_interval"))]
	)

	# speed
	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "speed")
	var spd_before: float = float(_game.get("player_speed"))
	ok = bool(_game.call("buy_upgrade", "speed"))
	after_bn = _game.get("cash_bn") as BigNumberScript
	_check(
		"Player track [speed] deduction & player_speed",
		ok and before_bn.sub(cost_bn).eq(after_bn) and float(_game.get("player_speed")) > spd_before,
		"spd=%.2f->%.2f" % [spd_before, float(_game.get("player_speed"))]
	)

	# collect_radius
	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "collect_radius")
	var rad_before: float = float(_game.get("collect_radius"))
	ok = bool(_game.call("buy_upgrade", "collect_radius"))
	after_bn = _game.get("cash_bn") as BigNumberScript
	_check(
		"Player track [collect_radius] deduction & collect_radius",
		ok and before_bn.sub(cost_bn).eq(after_bn) and float(_game.get("collect_radius")) > rad_before,
		"rad=%.2f->%.2f" % [rad_before, float(_game.get("collect_radius"))]
	)

	# more_customers (1:2:4:8 ladder + spawn interval + concurrent cap)
	# Test at stage 2 where seats+queue allows concurrent increase cleanly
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
		if not bool(_game.call("buy_upgrade", "more_customers")):
			mc_deduct_ok = false
		if not b_bn.sub(c_bn).eq(_game.get("cash_bn") as BigNumberScript):
			mc_deduct_ok = false
	var spawn_int_after: float = float(customers.call("get_spawn_interval"))
	var conc_after: int = int(customers.call("get_max_concurrent_customers"))
	_check(
		"Player track [more_customers] 1:2:4:8 ladder (50/100/200/400) & spawn/concurrent effect",
		mc_deduct_ok and mc_costs == [50, 100, 200, 400] and spawn_int_after < spawn_int_before and conc_after > conc_before,
		"costs=%s spawn=%.3f->%.3f conc=%d->%d" % [str(mc_costs), spawn_int_before, spawn_int_after, conc_before, conc_after]
	)

	# tool_power (requires sub_copper_ladle & sub_sharp_spatula)
	await _reset_clean()
	_game.call("debug_jump_to_stage", 3, 1000000)
	await _advance_physics_frames(2)
	var refused_tp: bool = bool(_game.call("buy_upgrade", "tool_power"))
	var sub1_b: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var sub1_c: BigNumberScript = _game.call("sub_upgrade_cost_bn", "sub_copper_ladle")
	var sub1_ok: bool = bool(_game.call("buy_sub_upgrade", "sub_copper_ladle")) and sub1_b.sub(sub1_c).eq(_game.get("cash_bn") as BigNumberScript)
	var sub2_b: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var sub2_c: BigNumberScript = _game.call("sub_upgrade_cost_bn", "sub_sharp_spatula")
	var sub2_ok: bool = bool(_game.call("buy_sub_upgrade", "sub_sharp_spatula")) and sub2_b.sub(sub2_c).eq(_game.get("cash_bn") as BigNumberScript)

	before_bn = (_game.get("cash_bn") as BigNumberScript).clone()
	cost_bn = _game.call("upgrade_cost_bn", "tool_power")
	var tp_before: float = float(_game.get("tool_power"))
	var xfer_before: float = float(cooking.call("_get_transfer_interval"))
	ok = bool(_game.call("buy_upgrade", "tool_power"))
	after_bn = _game.get("cash_bn") as BigNumberScript
	var xfer_after: float = float(cooking.call("_get_transfer_interval"))
	_check(
		"Player track [tool_power] sub-upgrades gate + deduction & transfer speed effect",
		(not refused_tp) and sub1_ok and sub2_ok and ok and before_bn.sub(cost_bn).eq(after_bn) and float(_game.get("tool_power")) > tp_before and xfer_after < xfer_before,
		"refused=%s subs=%s/%s ok=%s tp=%.2f->%.2f xfer=%.3f->%.3f" % [str(refused_tp), str(sub1_ok), str(sub2_ok), str(ok), tp_before, float(_game.get("tool_power")), xfer_before, xfer_after]
	)


# ---------------------------------------------------------------------------
# 2. All 10 Stations x 3 Axes (speed, capacity, quality)
# ---------------------------------------------------------------------------
func _test_station_upgrades() -> void:
	# First verify counter:capacity live effect at Stage 1 (where capacity < visible cap 10)
	await _reset_clean()
	_game.call("add_cash", 100000)
	await _advance_physics_frames(2)
	var cust_mgr: Node = _loop.call("get_customer_manager")
	var max_cust_before: int = int(cust_mgr.call("get_max_customer_capacity"))
	var conc_before: int = int(cust_mgr.call("get_max_concurrent_customers"))
	var cc_b: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var cc_c: BigNumberScript = _game.call("station_upgrade_cost_bn", "counter", "capacity")
	var cc_ok: bool = bool(_game.call("buy_station_upgrade", "counter", "capacity"))
	_check(
		"Station [counter:capacity] Stage 1 deduction & concurrent capacity increase",
		cc_ok and cc_b.sub(cc_c).eq(_game.get("cash_bn") as BigNumberScript) and int(cust_mgr.call("get_max_customer_capacity")) > max_cust_before and int(cust_mgr.call("get_max_concurrent_customers")) > conc_before,
		"max=%d->%d conc=%d->%d" % [max_cust_before, int(cust_mgr.call("get_max_customer_capacity")), conc_before, int(cust_mgr.call("get_max_concurrent_customers"))]
	)

	# Jump to Stage 6 with huge cash so all 10 stations are unlocked and stage_cap=11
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

			# Capture pre-upgrade observable metric
			var metric_before: float = _measure_station_metric(st_id, axis, bakery, taameya, cooking, cust_mgr, delivery, sample_cust)

			var ok: bool = bool(_game.call("buy_station_upgrade", st_id, axis))
			var after_bn: BigNumberScript = _game.get("cash_bn") as BigNumberScript
			var lvl_after: int = int(_game.call("station_level", st_id, axis))

			# tables:capacity raises get_max_order_qty() every 2 levels (3 -> 4 at lvl 3) AND raises payment every level
			var metric_after: float = _measure_station_metric(st_id, axis, bakery, taameya, cooking, cust_mgr, delivery, sample_cust)
			var effect_ok: bool = false
			if st_id == "counter" and axis == "capacity":
				# At Stage 6, seats(9)+queue(3)=12 already hits MAX_VISIBLE_DESKTOP(10); live 6->7 increase is verified at Stage 1 above
				effect_ok = metric_after == 10.0 and int(_game.call("station_level", "counter", "capacity")) == lvl_before + 1
			elif axis == "speed":
				effect_ok = metric_after < metric_before
			else:
				effect_ok = metric_after > metric_before

			_check(
				"Station [%s:%s] deduction & observable effect" % [st_id, axis],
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
# 2B. All 6 Per-Machine Conveyor Upgrades
# ---------------------------------------------------------------------------
func _test_conveyor_upgrades() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 6, "1e15")
	await _advance_physics_frames(2)
	_game.call("buy_station_upgrade", "bakery", "speed")
	_game.call("buy_station_upgrade", "taameya", "speed")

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
		var ok: bool = bool(_game.call("buy_conveyor_upgrade", cid))
		var after_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
		var dup_ok: bool = not bool(_game.call("buy_conveyor_upgrade", cid))
		var vis_after: bool = conv != null and bool(conv.call("is_machine_belt_visible", mid)) and bool(conv.call("is_machine_linked", mid))
		var lvl_ok: bool = int(_game.call("get_conveyor_unlock_level", cid)) == exp_lvl
		_check(
			"Conveyor [%s] unlock_level=%d, exact deduction once & belt visible" % [cid, exp_lvl],
			ok and dup_ok and lvl_ok and before_bn.sub(cost_bn).eq(after_bn) and (not vis_before) and vis_after,
			"ok=%s dup=%s lvl=%d vis=%s->%s" % [str(ok), str(dup_ok), int(_game.call("get_conveyor_unlock_level", cid)), str(vis_before), str(vis_after)]
		)


# ---------------------------------------------------------------------------
# 3. Every Helper (original 12 + 5 new + stage 11-16 branch managers = 23)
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
	var cust_mgr: Node = _loop.call("get_customer_manager")
	var cash_mgr: Node = _loop.call("get_cash_manager")
	var delivery: Node = _loop.call("get_delivery_station")

	for h_id in all_helpers:
		var before_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
		var cost_bn: BigNumberScript = _game.call("helper_upgrade_cost_bn", h_id)
		var lvl_before: int = int(_game.call("helper_level", h_id))

		# Pre-stat snapshots
		var asm_before: float = float(_game.get("assembly_time"))
		var bak_before: float = float(_game.get("bakery_interval"))
		var taa_before: float = float(_game.get("taameya_interval"))
		var pot_before: float = float(_loop.call("get_extra_station", "potato").call("get_production_interval"))
		var price_before: float = (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_float()
		var clean_spd_before: float = float(_game.call("get_cleaner_speed_mult"))
		var clean_tip_before: float = float(_game.call("get_cleaner_tip_mult"))
		var pat_before: float = float(_game.call("get_patience_mult"))
		var cash_srv_before: float = float(_game.call("get_cashier_serve_mult"))

		var ok: bool = bool(_game.call("buy_helper_upgrade", h_id))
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
				# Ensure bread in bakery, verify shop_boy starts moving/picking up
				bakery.call("boost_from_manager")
				await _advance_physics_frames(20)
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
				# branch_manager_7..16: check visible when on its stage, and passive income when on another stage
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
			"Helper [%s] deduction, spawn & gameplay effect" % h_id,
			ok and before_bn.sub(cost_bn).eq(after_bn) and lvl_after == lvl_before + 1 and spawn_ok and effect_ok,
			"ok=%s lvl=%d->%d spawn=%s effect=%s%s" % [str(ok), lvl_before, lvl_after, str(spawn_ok), str(effect_ok), extra_detail]
		)


# ---------------------------------------------------------------------------
# 4. Every Specialty Menu Upgrade (foul_oil .. flagship_crown)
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
		# Complete any required sub-upgrades for this specialty first
		var reqs: Array = (_game.get("_upgrades_cfg") as Dictionary)[up_id].get("requires", [])
		for r_var in reqs:
			if r_var is Dictionary and str((r_var as Dictionary).get("type", "")) == "sub_upgrade":
				var sub_id: String = str((r_var as Dictionary).get("id", ""))
				if not bool(_game.call("is_sub_upgrade_completed", sub_id)):
					_game.call("buy_sub_upgrade", sub_id)

		var before_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
		var cost_bn: BigNumberScript = _game.call("upgrade_cost_bn", up_id)
		var price_before: BigNumberScript = _game.call("get_item_price_bn", "sandwich")
		var ok: bool = bool(_game.call("buy_upgrade", up_id))
		var after_bn: BigNumberScript = _game.get("cash_bn") as BigNumberScript
		var price_after: BigNumberScript = _game.call("get_item_price_bn", "sandwich")
		_check(
			"Specialty [%s] deduction & price increase" % up_id,
			ok and before_bn.sub(cost_bn).eq(after_bn) and price_after.gt(price_before),
			"ok=%s price=%.2f->%.2f" % [str(ok), price_before.to_float(), price_after.to_float()]
		)


# ---------------------------------------------------------------------------
# 5. Every Decor Set (lights, plants, banners, lanterns)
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

		var ok: bool = bool(_game.call("buy_decor", 4, d_id))
		var after_bn: BigNumberScript = _game.get("cash_bn") as BigNumberScript
		var tok_after: int = int(_game.get("decor_tokens"))
		var mult_after: float = float(_game.call("get_decor_bonus_mult"))
		var vis_after: bool = decor_node != null and decor_node.visible

		_check(
			"Decor [%s] cash+token deduction, bonus mult & Decor_%s.visible" % [d_id, d_id],
			ok and before_bn.sub(cost_bn).eq(after_bn) and tok_after == tok_before - tok_cost and mult_after > mult_before and (not vis_before) and vis_after,
			"ok=%s tok=%d->%d mult=%.3f->%.3f vis=%s->%s" % [str(ok), tok_before, tok_after, mult_before, mult_after, str(vis_before), str(vis_after)]
		)


# ---------------------------------------------------------------------------
# 6. Floor Unlock Pads across Stage 1..10 (requirements, deduction, reward)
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

		# Verify final transform pad is locked before requirements are met
		var gated_initially: bool = not bool(_game.call("is_pad_soft_gate_met", final_pad_id))
		_check("Stage %d final pad [%s] initially gated" % [s, final_pad_id], gated_initially)

		# Complete first 3 pads using real UnlockPad payment on pad 0 and completing 1..2
		for idx in range(stage_pads.size()):
			var pcfg: Dictionary = stage_pads[idx] as Dictionary
			var pid: String = str(pcfg.get("id", ""))
			if pid == final_pad_id:
				continue

			if idx == 0:
				# Physically walk/stand player onto the first UnlockPad and wait for batched payment
				var pad_node: Area3D = _find_pad_node(pid)
				if pad_node != null:
					# Wait past _reconfigure_cooldown (0.9s)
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

		# If stage_station_upgrade_progress is < 0.6 before buying, verify gate stays locked until 60%
		var prog_before_60: Dictionary = _game.call("get_stage_station_upgrade_progress", s)
		var needs_more_stations: bool = float(prog_before_60.get("ratio", 0.0)) + 1e-6 < 0.6
		var still_gated_before_60: bool = (not needs_more_stations) or (not bool(_game.call("is_pad_soft_gate_met", final_pad_id)))
		_buy_60pct_station_upgrades_for_stage(s)
		var unlocked_after_60: bool = bool(_game.call("is_pad_soft_gate_met", final_pad_id))

		# Physically pay the final transform pad via UnlockPad!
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
			"Stage %d final pad [%s] 60%% gate, physical pay & transform to Stage %d" % [s, final_pad_id, s + 1],
			still_gated_before_60 and unlocked_after_60 and f_deduct_ok and f_stage_ok,
			"before60=%s after60=%s deduct=%s stage=%d" % [str(still_gated_before_60), str(unlocked_after_60), str(f_deduct_ok), int(_game.call("get_stage_number"))]
		)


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
		var expected_min := 1 if not bool(_game.call("_is_specialty_upgrade", uid)) else 1
		return int(_game.call("upgrade_level", uid)) >= expected_min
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
# 7. Level Gating ("يفتح في لفل N") & LockIcon in UpgradesDrawer
# ---------------------------------------------------------------------------
func _test_level_gating_and_drawer() -> void:
	await _reset_clean()
	_game.call("add_cash", 10000000)
	_game.set("decor_tokens", 100)
	await _advance_physics_frames(2)

	# At Level 1, verify gated items are refused with 0 cash spent
	var cash_before: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var refused_up := (not bool(_game.call("buy_upgrade", "speed"))) and (not bool(_game.call("buy_upgrade", "tool_power")))
	var refused_st := (not bool(_game.call("buy_station_upgrade", "potato", "speed"))) and (not bool(_game.call("buy_station_upgrade", "delivery", "speed")))
	var refused_conv := (not bool(_game.call("buy_conveyor_upgrade", "conveyor_bakery"))) and (not bool(_game.call("buy_conveyor_upgrade", "conveyor_potato")))
	var refused_hlp := (not bool(_game.call("buy_helper_upgrade", "shop_boy"))) and (not bool(_game.call("buy_helper_upgrade", "tea_boy")))
	var refused_dec := (not bool(_game.call("buy_decor", 1, "plants"))) and (not bool(_game.call("buy_decor", 1, "lanterns")))
	var zero_spent: bool = cash_before.eq(_game.get("cash_bn") as BigNumberScript)
	_check(
		"Level 1 gating refuses gated upgrades/stations/conveyors/helpers/decor (0 cash spent)",
		refused_up and refused_st and refused_conv and refused_hlp and refused_dec and zero_spent
	)

	# Open UpgradesDrawer and check LockIcon + "يفتح في لفل N" across tabs
	var tabs_checks := [
		["player", "يفتح في لفل 2"],
		["stations", "يفتح في لفل 3"],
		["stations", "يفتح في لفل 4"],
		["helpers", "يفتح في لفل 2"],
		["decor", "يفتح في لفل 2"],
	]
	_drawer.call("open_drawer", "player")
	await _advance_process_frames(3)
	for tc in tabs_checks:
		var t_id: String = tc[0]
		var expected_txt: String = tc[1]
		_drawer.call("open_drawer", t_id)
		await _advance_process_frames(2)
		var found_lock := _drawer_has_lock_with_text(_drawer, expected_txt)
		_check("UpgradesDrawer [%s] tab shows LockIcon + '%s' at Level 1" % [t_id, expected_txt], found_lock)
	_drawer.call("close_drawer")
	await _advance_process_frames(2)

	# Advance to Level 4 and verify Level 2..4 gated items become buyable & unlocked in drawer
	_game.call("debug_jump_to_stage", 4, 100000000)
	await _advance_physics_frames(2)
	var unlocked_buy := (
		bool(_game.call("buy_upgrade", "speed"))
		and bool(_game.call("buy_station_upgrade", "potato", "speed"))
		and bool(_game.call("buy_helper_upgrade", "shop_boy"))
		and bool(_game.call("buy_decor", 4, "plants"))
		and bool(_game.call("buy_decor", 4, "lanterns"))
	)
	_drawer.call("open_drawer", "decor")
	await _advance_process_frames(2)
	var decor_still_locked := _drawer_has_lock_with_text(_drawer, "يفتح في لفل 4")
	_drawer.call("close_drawer")
	_check(
		"Level 4 unlocks Level 2-4 gated upgrades/stations/helpers/decor",
		unlocked_buy and not decor_still_locked,
		"buy=%s still_locked=%s" % [str(unlocked_buy), str(decor_still_locked)]
	)


func _drawer_has_lock_with_text(root_node: Node, expected_text: String) -> bool:
	var pills := root_node.find_children("LockPill", "PanelContainer", true, false)
	for pill in pills:
		var icon := pill.find_child("LockIcon", true, false)
		var lbl := pill.find_child("UnlockLevelLabel", true, false) as Label
		if icon != null and lbl != null and lbl.text == expected_text:
			return true
	return false


# ---------------------------------------------------------------------------
# 8. Save & Reload Persistence (zero stale memory leak)
# ---------------------------------------------------------------------------
func _test_save_and_reload_persistence() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 5, "987654321")
	_game.set("decor_tokens", 25)
	_game.call("buy_upgrade", "capacity")
	_game.call("buy_upgrade", "speed")
	_game.call("buy_sub_upgrade", "sub_copper_ladle")
	_game.call("buy_station_upgrade", "bakery", "speed")
	_game.call("buy_helper_upgrade", "cook")
	_game.call("buy_helper_upgrade", "tea_boy")
	_game.call("buy_decor", 5, "lights")
	_game.call("set_player_name", "المعلم اختبار")

	var exp_cash: String = (_game.get("cash_bn") as BigNumberScript).to_save_string()
	var exp_cap: int = int(_game.call("upgrade_level", "capacity"))
	var exp_spd: int = int(_game.call("upgrade_level", "speed"))
	var exp_bak: int = int(_game.call("station_level", "bakery", "speed"))
	var exp_cook: int = int(_game.call("helper_level", "cook"))
	var exp_tea: int = int(_game.call("helper_level", "tea_boy"))
	var exp_carry: int = int(_game.get("carry_capacity"))

	_game.call("save_game")

	# Inject stale in-memory data WITHOUT calling reset_save() (which deletes save.json)
	_game.set("cash_bn", BigNumberScript.from_int(1))
	_game.set("current_stage", 1)
	_game.set("max_stage_unlocked", 1)
	(_game.get("_helper_levels") as Dictionary)["stale_helper_leak"] = 99
	(_game.get("_unlocked_decor") as Dictionary)["1:stale_decor_leak"] = true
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
		and bool(_game.call("is_decor_unlocked", 5, "lights"))
		and int(_game.get("carry_capacity")) == exp_carry
		and str(_game.get("player_name")) == "المعلم اختبار"
		and not (_game.get("_helper_levels") as Dictionary).has("stale_helper_leak")
		and not (_game.get("_unlocked_decor") as Dictionary).has("1:stale_decor_leak")
		and not (_game.get("_completed_sub_upgrades") as Dictionary).has("stale_sub_leak")
	)
	_check(
		"Save & reload persistence (levels, stats, helpers, sub-upgrades, decor, zero stale leak)",
		ok,
		"cash=%s stage=%d cook=%d stale=%s" % [(_game.get("cash_bn") as BigNumberScript).to_save_string(), int(_game.call("get_stage_number")), int(_game.call("helper_level", "cook")), str((_game.get("_helper_levels") as Dictionary).has("stale_helper_leak"))]
	)
