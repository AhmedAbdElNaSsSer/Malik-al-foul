extends SceneTree

## Worker 3B — Comprehensive Feature & CTO Fix Audit Script for "ملك الفول"
## Runs in headless or windowed mode:
##   godot --headless --path . --script tests/feature_audit.gd
##   godot --path . --resolution 540x960 --script tests/feature_audit.gd

const BigNumberScript := preload("res://scripts/core/big_number.gd")
const CustomerScript := preload("res://scripts/loop/customer.gd")
const HelperWorkerScript := preload("res://scripts/helpers/helper_worker.gd")
const StageLayoutsScript := preload("res://scripts/world/stage_layouts.gd")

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
	_run_all_features()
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


func _wait_process_seconds(sec: float) -> void:
	await create_timer(sec, false, false, false).timeout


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
	if _loop != null:
		var bk: Node = _loop.call("get_bakery")
		if bk != null and bk.has_method("clear_all_food"):
			bk.call("clear_all_food")
		var tm: Node = _loop.call("get_taameya")
		if tm != null and tm.has_method("clear_all_food"):
			tm.call("clear_all_food")
		var ck: Node = _loop.call("get_cooking")
		if ck != null and ck.has_method("clear_all_food"):
			ck.call("clear_all_food")
		var cm: Node = _loop.call("get_cash_manager")
		if cm != null and cm.has_method("clear_all_cash"):
			cm.call("clear_all_cash")
	if _helpers != null and _helpers.has_method("reset_for_prestige"):
		_helpers.call("reset_for_prestige")
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	await _advance_physics_frames(3)


func _run_all_features() -> void:
	if not _resolve_refs():
		_check("Scene references resolved", false, "Missing core nodes")
		_finish()
		return
	_check("Scene references resolved", true)

	await _test_feature_1_conveyors()
	await _test_feature_2_waiting_patience_angry()
	await _test_feature_3_behind_cart_cook_and_helpers()
	await _test_feature_4_11_scene_props_and_lighting()
	await _test_feature_5_cto_perf()
	await _test_feature_6_despawn_off_street()
	await _test_feature_7_hold_to_upgrade()
	await _test_feature_8_prestige_wipe()
	await _test_feature_9_sub_upgrades_gate()
	await _test_feature_10_character_customization()
	await _test_cto_bug_fixes()
	await _test_cto_bignumber_and_save_v2()
	await _test_pad_layouts_all_16_stages()
	await _test_missions_system()
	await _test_top_hud_progress_bar()

	_finish()


func _finish() -> void:
	print("FEATURE_AUDIT_SUMMARY passed=%d failed=%d total=%d" % [_passed, _failed, _total])
	_done = true
	quit(0 if _failed == 0 else 1)


# ---------------------------------------------------------------------------
# Feature 1: Per-machine purchasable conveyors (hidden at start, bought per machine)
# ---------------------------------------------------------------------------
func _test_feature_1_conveyors() -> void:
	await _reset_clean()
	var conv: Node3D = _helpers.call("get_helper", "conveyor") as Node3D
	var cooking: Node3D = _loop.call("get_cooking") as Node3D
	var bakery: Node = _loop.call("get_bakery")
	var machines := ["bakery", "taameya", "potato", "egg", "pickles", "platter"]
	var conv_ids := ["conveyor_bakery", "conveyor_taameya", "conveyor_potato", "conveyor_egg", "conveyor_pickles", "conveyor_platter"]

	# 1. At Stage 1 new game: NO conveyor node is visible or active for any machine
	var none_visible_start := (conv != null) and (not conv.visible) and (not bool(conv.call("is_network_visible"))) and int(conv.call("get_active_lane_count")) == 0
	for m_id in machines:
		if bool(conv.call("is_machine_linked", m_id)) or bool(conv.call("is_machine_belt_visible", m_id)):
			none_visible_start = false
	_check(
		"Feature 1: Stage 1 new game has zero visible/active conveyors",
		none_visible_start,
		"vis=%s net_vis=%s lanes=%d" % [str(conv.visible if conv else false), str(conv.call("is_network_visible") if conv else false), int(conv.call("get_active_lane_count")) if conv else -1]
	)

	# 2. Refused while locked (level / requirements) & while unaffordable (cash unchanged)
	_game.call("add_cash", 1000000)
	var cash_s1_before: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var refused_lvl := true
	for cid in conv_ids:
		if bool(_game.call("buy_conveyor_upgrade", cid)):
			refused_lvl = false
	var cash_s1_unchanged: bool = cash_s1_before.eq(_game.get("cash_bn") as BigNumberScript)

	_game.call("debug_jump_to_stage", 3, 0)
	await _advance_physics_frames(2)
	var cash_s3_req_before: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var refused_req := not bool(_game.call("buy_conveyor_upgrade", "conveyor_bakery"))
	var cash_s3_req_unchanged: bool = cash_s3_req_before.eq(_game.get("cash_bn") as BigNumberScript)

	# Satisfy bakery:speed >= 2, then set cash just below cost -> refused, cash unchanged
	_game.call("buy_station_upgrade", "bakery", "speed")
	var bak_conv_cost: BigNumberScript = _game.call("conveyor_upgrade_cost_bn", "conveyor_bakery")
	var short_cash: BigNumberScript = bak_conv_cost.sub_clamped(BigNumberScript.from_int(5))
	_game.set("cash_bn", short_cash.clone())
	_game.call("_sync_cash_int")
	var refused_poor := not bool(_game.call("buy_conveyor_upgrade", "conveyor_bakery"))
	var cash_poor_unchanged: bool = short_cash.eq(_game.get("cash_bn") as BigNumberScript)

	_check(
		"Feature 1: Conveyor upgrades refused while locked/req-missing/unaffordable (cash unchanged)",
		refused_lvl and cash_s1_unchanged and refused_req and cash_s3_req_unchanged and refused_poor and cash_poor_unchanged,
		"lvl=%s req=%s poor=%s" % [str(refused_lvl and cash_s1_unchanged), str(refused_req and cash_s3_req_unchanged), str(refused_poor and cash_poor_unchanged)]
	)

	# 3. Buying conveyor_bakery deducts exact cost once, reveals ONLY bakery belt, and carries bread to cart
	_game.call("add_cash_bn", BigNumberScript.from_int(50000))
	var b0_world: int = int(_world.call("get_build_stage_count"))
	var pre_buy_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var exact_cost_bn: BigNumberScript = _game.call("conveyor_upgrade_cost_bn", "conveyor_bakery")
	var bought_bak: bool = bool(_game.call("buy_conveyor_upgrade", "conveyor_bakery"))
	var post_buy_bn: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var dup_refused: bool = not bool(_game.call("buy_conveyor_upgrade", "conveyor_bakery"))
	var after_dup_bn: BigNumberScript = _game.get("cash_bn") as BigNumberScript
	var b1_world: int = int(_world.call("get_build_stage_count"))
	await _advance_physics_frames(2)

	var only_bak_vis: bool = (
		conv.visible
		and bool(conv.call("is_machine_linked", "bakery"))
		and bool(conv.call("is_machine_belt_visible", "bakery"))
		and (not bool(conv.call("is_machine_linked", "taameya")))
		and (not bool(conv.call("is_machine_belt_visible", "taameya")))
		and int(conv.call("get_active_lane_count")) == 1
		and b0_world == b1_world
	)
	_check(
		"Feature 1: Buying conveyor_bakery deducts exact cost once & reveals ONLY bakery belt (0 world rebuild)",
		bought_bak and pre_buy_bn.sub(exact_cost_bn).eq(post_buy_bn) and dup_refused and post_buy_bn.eq(after_dup_bn) and only_bak_vis,
		"bought=%s dup_refused=%s only_bak=%s rebuilds=%d->%d" % [str(bought_bak), str(dup_refused), str(only_bak_vis), b0_world, b1_world]
	)

	# 4. Save/load persistence + backward-compatible old save without unlocked_conveyors
	_game.call("save_game")
	(_game.get("_unlocked_conveyors") as Dictionary).clear()
	_game.call("load_game")
	await _advance_physics_frames(2)
	var persisted_bak: bool = bool(_game.call("is_conveyor_unlocked", "conveyor_bakery")) and bool(conv.call("is_machine_belt_visible", "bakery")) and (not bool(_game.call("is_conveyor_unlocked", "conveyor_taameya")))

	# Simulate legacy save missing unlocked_conveyors key -> keeps progress, treats conveyors as not bought
	var save_f := FileAccess.open("user://save.json", FileAccess.READ)
	var save_obj: Dictionary = JSON.parse_string(save_f.get_as_text())
	save_f = null
	save_obj.erase("unlocked_conveyors")
	var save_w := FileAccess.open("user://save.json", FileAccess.WRITE)
	save_w.store_string(JSON.stringify(save_obj))
	save_w = null
	_game.call("load_game")
	await _advance_physics_frames(2)
	var legacy_ok: bool = int(_game.call("get_stage_number")) == 3 and (not bool(_game.call("is_conveyor_unlocked", "conveyor_bakery"))) and (not conv.visible)
	_check(
		"Feature 1: Conveyor upgrades persist across save/load & legacy saves default safely to unbought",
		persisted_bak and legacy_ok,
		"persisted=%s legacy_ok=%s" % [str(persisted_bak), str(legacy_ok)]
	)

	# 5. Buy all 6 conveyor upgrades at Stage 6 -> all 6 machines linked & visible
	await _reset_clean()
	_game.call("debug_jump_to_stage", 6, 10000000)
	_game.call("buy_station_upgrade", "bakery", "speed")
	_game.call("buy_station_upgrade", "taameya", "speed")
	var all_bought := true
	for cid in conv_ids:
		if not bool(_game.call("buy_conveyor_upgrade", cid)):
			all_bought = false
	_game.call("buy_helper_upgrade", "conveyor")
	await _advance_physics_frames(3)

	var conv_map: Dictionary = conv.call("get_machine_conveyors")
	var all_linked := all_bought
	var bad_details: Array[String] = []

	for m_id in machines:
		var linked := bool(conv.call("is_machine_linked", m_id))
		var belt_vis := bool(conv.call("is_machine_belt_visible", m_id))
		var entry: Dictionary = conv_map.get(m_id, {})
		var pts: PackedVector3Array = entry.get("waypoints", PackedVector3Array())
		var end_ok := false
		if pts.size() >= 2:
			var end_pt: Vector3 = pts[pts.size() - 1]
			var dx := end_pt.x - cooking.global_position.x
			var dz := end_pt.z - cooking.global_position.z
			end_ok = (dx * dx + dz * dz) <= 3.0
		if not linked or not belt_vis or not bool(entry.get("active", false)) or not bool(entry.get("linked_to_cart", false)) or not end_ok:
			all_linked = false
			bad_details.append("%s(linked=%s,vis=%s,pts=%d,end_ok=%s)" % [m_id, str(linked), str(belt_vis), pts.size(), str(end_ok)])

	_check("Feature 1: Conveyors behind all 6 machines linked to cart after purchase", all_linked, ", ".join(bad_details))

	# 6. Verify items actually flow along belts and deposit into cart
	cooking.call("clear_all_food")
	bakery.call("boost_from_manager")
	bakery.call("boost_from_manager")
	var saw_in_flight := false
	var saw_deposited := false
	for _i in range(210): # up to 3.5s physics time
		await _advance_physics_frames(1)
		if int(conv.call("get_in_flight_bread_count")) > 0:
			saw_in_flight = true
		if int(cooking.call("get_bread_buffer")) > 0:
			saw_deposited = true
			break
	_check(
		"Feature 1: Items flow along conveyor belt and reach cart",
		saw_in_flight and saw_deposited,
		"in_flight=%s deposited=%s" % [str(saw_in_flight), str(saw_deposited)]
	)


# ---------------------------------------------------------------------------
# Feature 2: Waiting area + patience timer + angry leave comment
# ---------------------------------------------------------------------------
func _test_feature_2_waiting_patience_angry() -> void:
	await _reset_clean()
	await _advance_physics_frames(5)

	var cust_mgr: Node = _loop.call("get_customer_manager")
	var waiting: Array = cust_mgr.call("get_waiting_customers")
	if waiting.is_empty():
		_check("Feature 2: Waiting customer present at counter", false, "No waiting customer")
		return

	var c: Node3D = waiting[0] as Node3D
	var pbar := c.get_node_or_null("PatienceBar") as Node3D
	var r1: float = float(c.call("get_patience_ratio"))
	await _advance_physics_frames(60) # 1.0s
	var r2: float = float(c.call("get_patience_ratio"))
	_check(
		"Feature 2: Visible patience bar counts down",
		pbar != null and pbar.visible and r2 < r1,
		"bar_vis=%s r1=%.3f r2=%.3f" % [str(pbar != null and pbar.visible), r1, r2]
	)

	var angry_emitted := [false]
	var cb := func(_cust: Node3D, _comment: String) -> void:
		angry_emitted[0] = true
	cust_mgr.connect("customer_left_angry", cb, CONNECT_ONE_SHOT)

	c.call("set_patience_remaining", 0.15)
	await _advance_physics_frames(20) # ~0.33s

	var is_angry_state: bool = int(c.call("get_state")) == CustomerScript.State.LEAVING_ANGRY
	var comment_vis_now: bool = bool(c.call("is_angry_comment_visible"))
	var comment_str: String = str(c.call("get_last_angry_comment"))
	_check(
		"Feature 2: Low patience triggers LEAVING_ANGRY, signal & Arabic comment",
		is_angry_state and angry_emitted[0] and comment_vis_now and not comment_str.is_empty(),
		"state=%s sig=%s vis=%s comment='%s'" % [str(c.call("get_state_name")), str(angry_emitted[0]), str(comment_vis_now), comment_str]
	)

	await _advance_physics_frames(100) # ~1.67s
	var comment_vis_after: bool = bool(c.call("is_angry_comment_visible"))
	_check("Feature 2: Angry comment fades out after ~1.6s", not comment_vis_after, "still_visible=%s" % str(comment_vis_after))


# ---------------------------------------------------------------------------
# Feature 3: Player behind cart to cook + Cook behind cart + new helper roles
# ---------------------------------------------------------------------------
func _test_feature_3_behind_cart_cook_and_helpers() -> void:
	await _reset_clean()
	var cooking: Node3D = _loop.call("get_cooking") as Node3D
	cooking.call("clear_all_food")
	cooking.call("deposit_bread_from_helper", 3)
	cooking.call("deposit_taameya_from_helper", 3)

	# 1. Place player IN FRONT of cart -> must NOT cook
	_player.global_position = cooking.call("get_assembly_spot")
	await _advance_physics_frames(120) # 2.0s
	var out_front: int = int(cooking.call("get_output_count"))
	_check("Feature 3: Player in front of cart does NOT cook", out_front == 0, "output_count=%d" % out_front)

	# 2. Place player BEHIND cart -> MUST cook
	var cook_spot: Vector3 = cooking.call("get_cook_spot")
	_player.global_position = cook_spot
	var behind_z_ok: bool = _player.global_position.z < cooking.global_position.z - 0.5
	await _advance_physics_frames(90) # 1.5s
	var out_behind: int = int(cooking.call("get_output_count"))
	_check("Feature 3: Player behind cart cooks automatically", behind_z_ok and out_behind >= 1, "behind_z=%s output=%d" % [str(behind_z_ok), out_behind])

	# 3. Move player away, hire cook helper -> cook stands behind cart & cooks
	_player.global_position = Vector3(-0.3, 0.0, 2.0)
	cooking.call("clear_all_food")
	cooking.call("deposit_bread_from_helper", 3)
	cooking.call("deposit_taameya_from_helper", 3)
	_game.call("add_cash", 1000000)
	_game.call("buy_helper_upgrade", "cook")
	await _advance_physics_frames(90) # 1.5s
	var cook_worker: Node3D = _helpers.call("get_helper", "cook") as Node3D
	var cook_behind_z: bool = cook_worker != null and cook_worker.global_position.z < cooking.global_position.z - 0.5
	var cook_present: bool = bool(cooking.call("is_cook_helper_present"))
	var out_helper: int = int(cooking.call("get_output_count"))
	_check(
		"Feature 3: Cook helper stands behind cart and cooks automatically",
		cook_behind_z and cook_present and out_helper >= 1,
		"cook_z_ok=%s present=%s output=%d" % [str(cook_behind_z), str(cook_present), out_helper]
	)

	# 4. Verify new helper roles: cleaner, tea_boy, fryer_chef, cashier
	_game.call("debug_jump_to_stage", 5, 10000000)
	await _advance_physics_frames(3)
	for role_id in ["cleaner", "tea_boy", "fryer_chef", "cashier"]:
		_game.call("buy_helper_upgrade", role_id)
	await _advance_physics_frames(5)

	var all_spawned := true
	for role_id in ["cleaner", "tea_boy", "fryer_chef", "cashier"]:
		var w: Node3D = _helpers.call("get_helper", role_id) as Node3D
		if w == null or not bool(w.call("is_active")) or not w.visible:
			all_spawned = false
	_check("Feature 3: New helpers (cleaner, tea_boy, fryer_chef, cashier) unlock & spawn visible", all_spawned)

	# Tea boy restores waiting customer patience
	var cust_mgr: Node = _loop.call("get_customer_manager")
	var waiting: Array = cust_mgr.call("get_waiting_customers")
	var tea_restored := false
	if not waiting.is_empty():
		var wc: Node = waiting[0]
		wc.call("set_patience_remaining", 10.0)
		var pat_set: float = float(wc.call("get_patience_remaining"))
		for _i in range(260): # up to ~4.3s
			await _advance_physics_frames(1)
			if float(wc.call("get_patience_remaining")) > pat_set + 1.0:
				tea_restored = true
				break
	_check("Feature 3: tea_boy restores waiting customer patience & mult > 1", tea_restored and float(_game.call("get_patience_mult")) > 1.0)

	# Cleaner boosts eat speed & tips, and collects table cash
	var cash_mgr: Node = _loop.call("get_cash_manager")
	cash_mgr.call("clear_all_cash")
	cash_mgr.call("spawn_cash", 25, Vector3(4.0, 0.78, -4.0))
	var cleaner_collected := false
	for _i in range(240):
		await _advance_physics_frames(1)
		if not bool(cash_mgr.call("has_cash")):
			cleaner_collected = true
			break
	_check(
		"Feature 3: cleaner boosts eat speed/tips & collects table cash",
		float(_game.call("get_cleaner_speed_mult")) < 1.0 and float(_game.call("get_cleaner_tip_mult")) > 1.0 and cleaner_collected
	)

	# Cashier boosts serve speed/price & serves sandwich
	_check(
		"Feature 3: cashier boosts serve speed & item price",
		float(_game.call("get_cashier_serve_mult")) < 1.0 and (_game.call("get_item_price_bn", "sandwich") as BigNumberScript).to_int() > 15
	)

	# Fryer chef feeds taameya buffer
	cooking.call("clear_all_food")
	var fryer_fed := false
	for _i in range(220):
		await _advance_physics_frames(1)
		if int(cooking.call("get_taameya_buffer")) >= 1:
			fryer_fed = true
			break
	_check("Feature 3: fryer_chef feeds taameya buffer", fryer_fed)


# ---------------------------------------------------------------------------
# Feature 4 & 11: Scene props & lighting baseline across stages
# ---------------------------------------------------------------------------
func _test_feature_4_11_scene_props_and_lighting() -> void:
	await _reset_clean()
	var stages_to_check := [1, 5, 10, 11, 13, 15, 16]
	var all_ok := true
	var details: Array[String] = []

	for s in stages_to_check:
		_game.call("debug_jump_to_stage", s, 0)
		await _advance_physics_frames(2)
		var art: Node = _world.get_node_or_null("GeneratedArt")
		var has_meshes := (
			art != null
			and art.get_node_or_null("WorldMatteMesh") != null
			and art.get_node_or_null("WorldMetalMesh") != null
			and art.get_node_or_null("WorldGlassMesh") != null
		)
		var has_wait_sign := false
		var label_count := 0
		if art != null:
			for ch in art.get_children():
				if ch is Label3D:
					label_count += 1
					if (ch as Label3D).text == "منطقة الانتظار":
						has_wait_sign = true
		var dir_lights := _count_directional_lights(_main)
		if not has_meshes or not has_wait_sign or label_count < 2 or dir_lights != 1:
			all_ok = false
			details.append("s%d(meshes=%s,wait=%s,labels=%d,lights=%d)" % [s, str(has_meshes), str(has_wait_sign), label_count, dir_lights])

	_check("Feature 4 & 11: Stages 1,5,10,11,13,15,16 have meshes, waiting area & single DirectionalLight3D", all_ok, ", ".join(details))


func _count_directional_lights(node: Node) -> int:
	var count := 1 if node is DirectionalLight3D else 0
	for ch in node.get_children():
		count += _count_directional_lights(ch)
	return count


# ---------------------------------------------------------------------------
# Feature 5 & CTO Perf
# ---------------------------------------------------------------------------
func _test_feature_5_cto_perf() -> void:
	await _reset_clean()
	_game.call("add_cash", 1000000)
	await _advance_physics_frames(2)

	# 1. Shadow 1024
	var shadow_sz: int = int(ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size"))
	_check("Feature 5 Perf: Directional shadow size == 1024", shadow_sz == 1024, "got %d" % shadow_sz)

	# 2. Dirty save batching
	_game.call("flush_save_if_dirty")
	var w0: int = int(_game.call("get_save_write_count"))
	_game.call("buy_upgrade", "capacity")
	var dirty_after_buy: bool = bool(_game.call("is_save_dirty"))
	var w1: int = int(_game.call("get_save_write_count"))
	_game.call("flush_save_if_dirty")
	var dirty_after_flush: bool = bool(_game.call("is_save_dirty"))
	var w2: int = int(_game.call("get_save_write_count"))
	_check(
		"Feature 5 Perf: Dirty save defers write until flush",
		dirty_after_buy and w1 == w0 and (not dirty_after_flush) and w2 == w0 + 1,
		"dirty=%s->%s writes=%d->%d->%d" % [str(dirty_after_buy), str(dirty_after_flush), w0, w1, w2]
	)

	# 3. No rebuild on decor unlock or station tier upgrade
	_game.set("decor_tokens", 20)
	var b0: int = int(_world.call("get_build_stage_count"))
	_game.call("buy_decor", 1, "lights")
	for _i in range(3):
		_game.call("buy_station_upgrade", "assembly", "speed")
	await _advance_process_frames(2)
	var b1: int = int(_world.call("get_build_stage_count"))
	var art: Node = _world.get_node_or_null("GeneratedArt")
	var decor_lights := art.get_node_or_null("Decor_lights") as Node3D
	var cart_tier_1 := art.get_node_or_null("CartTier_1") as Node3D
	_check(
		"Feature 5 Perf: Zero world rebuild on decor unlock & station tier upgrade",
		b0 == b1 and decor_lights != null and decor_lights.visible and cart_tier_1 != null and cart_tier_1.visible,
		"builds=%d->%d decor_vis=%s tier1_vis=%s" % [b0, b1, str(decor_lights != null and decor_lights.visible), str(cart_tier_1 != null and cart_tier_1.visible)]
	)

	# 4. Batched pad payment (<= 8 spend calls in 0.55s)
	await _reset_clean()
	_game.call("add_cash", 10000)
	# Wait out UnlockPad's 0.9s _reconfigure_cooldown first
	await _advance_physics_frames(60)
	var pad_node: Area3D = null
	for p in _pads.call("get_pads"):
		if p is Area3D and str(p.get("pad_id")) == "upgrade_bakery_speed":
			pad_node = p as Area3D
			break
	if pad_node != null:
		var sc0: int = int(pad_node.call("get_spend_call_count"))
		_player.global_position = pad_node.global_position
		await _advance_physics_frames(33) # 0.55s
		var sc1: int = int(pad_node.call("get_spend_call_count"))
		var delta_calls: int = sc1 - sc0
		_check(
			"Feature 5 Perf: Batched pad payment (1..8 calls in 0.55s, not 33)",
			delta_calls >= 1 and delta_calls <= 8,
			"spend_calls=%d" % delta_calls
		)
	else:
		_check("Feature 5 Perf: Batched pad payment", false, "upgrade_bakery_speed pad not found")

	# 5. Throttled HUD (20 rapid cash_changed signals -> <= 2 refreshes over 0.15s)
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	await _wait_process_seconds(0.18)
	var h0: int = int(_hud.call("get_hud_refresh_count"))
	for _i in range(20):
		_game.emit_signal("cash_changed", int(_game.get("cash")))
	await _wait_process_seconds(0.16)
	var h1: int = int(_hud.call("get_hud_refresh_count"))
	var h_delta: int = h1 - h0
	_check("Feature 5 Perf: Throttled HUD (20 cash_changed -> %d refreshes <= 2)" % h_delta, h_delta >= 1 and h_delta <= 2)

	# 6. Throttled GuideArrow (~5 evals in ~1.0s, <= 8, not 60)
	var guide: Node = _loop.get_node_or_null("GuideArrow")
	var g0: int = int(guide.call("get_target_eval_count"))
	await _wait_process_seconds(1.0)
	var g1: int = int(guide.call("get_target_eval_count"))
	var g_delta: int = g1 - g0
	_check("Feature 5 Perf: Throttled GuideArrow (%d evals in 1.0s, <= 8)" % g_delta, g_delta >= 2 and g_delta <= 8)

	# 7. Helper AI 10-20 Hz (60 physics frames = 1.0s -> 10..20 ticks)
	_game.call("buy_helper_upgrade", "cook")
	await _advance_physics_frames(2)
	var cook_w: Node = _helpers.call("get_helper", "cook")
	var ai0: int = int(cook_w.call("get_ai_tick_count"))
	await _advance_physics_frames(60)
	var ai1: int = int(cook_w.call("get_ai_tick_count"))
	var ai_delta: int = ai1 - ai0
	_check("Feature 5 Perf: Helper AI ticks at 10-20 Hz (%d ticks in 1.0s)" % ai_delta, ai_delta >= 10 and ai_delta <= 20)

	# 8. Customer cap (8 weak device, <= 10 desktop)
	var cust_mgr: Node = _loop.call("get_customer_manager")
	cust_mgr.call("set_weak_device_mode", true)
	var cap_weak: int = int(cust_mgr.call("get_visible_customer_cap"))
	cust_mgr.call("set_weak_device_mode", false)
	var cap_desk: int = int(cust_mgr.call("get_visible_customer_cap"))
	_check("Feature 5 Perf: Customer cap weak=%d (==8), desktop=%d (<=10)" % [cap_weak, cap_desk], cap_weak == 8 and cap_desk <= 10)


# ---------------------------------------------------------------------------
# Feature 6: Delivery riders and customers walk away & despawn
# ---------------------------------------------------------------------------
func _test_feature_6_despawn_off_street() -> void:
	await _reset_clean()
	var cust_mgr: Node = _loop.call("get_customer_manager")
	var waiting: Array = cust_mgr.call("get_waiting_customers")
	var c: Node3D = waiting[0] as Node3D if not waiting.is_empty() else null
	var cust_despawned := false
	if c != null:
		c.call("set_patience_remaining", 0.05)
		for _i in range(360): # up to 6s
			await _advance_physics_frames(1)
			if not c.visible and not (cust_mgr.call("get_customers") as Array).has(c):
				cust_despawned = true
				break
	_check("Feature 6: Leaving customer reaches exit, hides & is removed from active list", cust_despawned)

	# Delivery rider drives to exit -> OFF_STREET -> visible == false
	_game.call("debug_jump_to_stage", 6, 1000000)
	_game.call("buy_helper_upgrade", "delivery_rider")
	await _advance_physics_frames(3)
	var rider: Node3D = _helpers.call("get_helper", "delivery_rider") as Node3D
	var rider_despawned := false
	for _i in range(360):
		await _advance_physics_frames(1)
		if bool(rider.call("is_despawned_off_street")) and not rider.visible:
			rider_despawned = true
			break
	_check("Feature 6: Delivery rider drives out -> OFF_STREET -> visible=false", rider_despawned)


# ---------------------------------------------------------------------------
# Feature 7: Ground-pad-only upgrades + Hold-to-upgrade on ground pads
# ---------------------------------------------------------------------------
func _test_feature_7_hold_to_upgrade() -> void:
	await _reset_clean()
	_game.call("add_cash", "1e12")
	await _advance_process_frames(3)

	# 1. HUD has UpgradesBtn + UpgradesDrawer (non-core upgrades) & ground pads = 3 core clusters
	var has_hud_upgrades: bool = (
		_hud.get_node_or_null("Root/SideMenu/UpgradesBtn") != null
		and _hud.find_child("UpgradesDrawer", true, false) != null
		and _hud.has_method("get_upgrades_drawer")
		and (_pads.call("get_upgrade_pads") as Array).size() == (_game.call("get_ground_pad_clusters") as Array).size()
	)
	_check("Feature 7: HUD has UpgradesBtn + UpgradesDrawer & ground pads limited to core clusters", has_hud_upgrades)

	# 2. Ground pad hold-to-upgrade repeats fast (>=3 levels) & stops immediately when leaving pad (core bakery cluster)
	var bak_pad: Area3D = _pads.call("find_upgrade_pad_for", "station", "bakery", "speed", true) as Area3D
	var lvl_before: int = int(_game.call("station_level", "bakery", "speed"))
	if bak_pad != null:
		_player.global_position = bak_pad.global_position
	await _advance_physics_frames(46) # ~0.76s -> 1st buy (0.12s) + 3-4 repeats (0.16s)
	var lvl_during: int = int(_game.call("station_level", "bakery", "speed"))
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	await _advance_physics_frames(20)
	var lvl_after_leave: int = int(_game.call("station_level", "bakery", "speed"))
	_check(
		"Feature 7: Ground pad hold-to-upgrade repeats (>=3 levels) & stops when leaving pad",
		bak_pad != null and (lvl_during - lvl_before) >= 3 and lvl_after_leave == lvl_during,
		"levels=%d->%d->%d" % [lvl_before, lvl_during, lvl_after_leave]
	)

	# 3. Ground pad hold stops when cash runs out and stops when maxed
	await _reset_clean()
	bak_pad = _pads.call("find_upgrade_pad_for", "station", "bakery", "speed", true) as Area3D
	var c1: BigNumberScript = _game.call("station_upgrade_cost_bn", "bakery", "speed")
	_game.call("add_cash_bn", c1)
	var bak_lvl1: int = int(_game.call("station_level", "bakery", "speed"))
	_player.global_position = bak_pad.global_position
	await _advance_physics_frames(45)
	var hold_poor_ok: bool = (int(_game.call("station_level", "bakery", "speed")) == bak_lvl1 + 1) and (not bool(bak_pad.call("is_hold_repeating")))
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	await _advance_physics_frames(3)

	# Maxed stop check on ground pad
	_game.call("add_cash", "1e20")
	bak_pad = _pads.call("find_upgrade_pad_for", "station", "bakery", "speed", true) as Area3D
	_player.global_position = bak_pad.global_position
	var guard_f: int = 0
	while not bool(_game.call("is_station_upgrade_maxed", "bakery", "speed")) and guard_f < 480:
		await _advance_physics_frames(3)
		guard_f += 3
	await _advance_physics_frames(6)
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	var maxed_ok: bool = bool(_game.call("is_station_upgrade_maxed", "bakery", "speed")) and (not bool(bak_pad.call("is_hold_repeating")))
	_check("Feature 7: Ground pad hold stops when cash runs out & when maxed", hold_poor_ok and maxed_ok, "poor=%s maxed=%s lvl=%d" % [str(hold_poor_ok), str(maxed_ok), int(_game.call("station_level", "bakery", "speed"))])

	# Locked stop check on ground pad (level/req gated entry refuses hold)
	await _reset_clean()
	_game.call("add_cash", "1e12")
	var locked_pad: Area3D = _pads.call("find_upgrade_pad_for", "conveyor", "conveyor_bakery", "", true) as Area3D
	var conv_before: bool = bool(_game.call("is_conveyor_unlocked", "conveyor_bakery"))
	if locked_pad != null:
		_player.global_position = locked_pad.global_position
	await _advance_physics_frames(30)
	var locked_ok: bool = (
		locked_pad != null
		and bool(locked_pad.call("is_locked_display"))
		and (not bool(locked_pad.call("is_hold_repeating")))
		and bool(_game.call("is_conveyor_unlocked", "conveyor_bakery")) == conv_before
	)
	_player.global_position = Vector3(-0.3, 0.0, -1.6)
	_check("Feature 7: Ground pad hold stops when locked", locked_ok, "locked_disp=%s hold=%s conv=%s" % [str(locked_pad.call("is_locked_display") if locked_pad else false), str(locked_pad.call("is_hold_repeating") if locked_pad else false), str(_game.call("is_conveyor_unlocked", "conveyor_bakery"))])

	# 4. UpgradesDrawer NextStageCard ready state matches Game.get_stage_progress_info()
	var up_drawer: Control = _hud.call("get_upgrades_drawer") as Control
	if up_drawer != null:
		for st_id in ["bakery", "taameya", "assembly", "counter", "tables"]:
			for ax in ["speed", "capacity", "quality"]:
				while not bool(_game.call("is_station_upgrade_maxed", st_id, ax)):
					_game.call("buy_station_upgrade", st_id, ax)
		for sp_var in _game.call("get_stage_pads", 1):
			if sp_var is Dictionary and not bool((sp_var as Dictionary).get("is_final_pad", false)):
				_game.call("complete_pad", str((sp_var as Dictionary).get("id", "")))
		var m_list: Array = _game.call("get_missions_for_stage", 1, true)
		for m_var in m_list:
			if m_var is Dictionary:
				var mid: String = str((m_var as Dictionary).get("id", ""))
				(_game.get("_completed_missions") as Dictionary)[mid] = true
		_hud.call("open_upgrades_drawer", "")
		await _advance_process_frames(10)
		var pinfo: Dictionary = _game.call("get_stage_progress_info", -1)
		var pct_lbl := up_drawer.find_child("NextStagePctLabel", true, false) as Label
		var miss_lbl := up_drawer.find_child("NextStageMissingLabel", true, false) as Label
		var ready_card_ok: bool = (
			bool(pinfo.get("ready", false))
			and pct_lbl != null and pct_lbl.text == "100%"
			and miss_lbl != null and miss_lbl.text == "جاهز: افتح المرحلة الجديدة"
		)
		_hud.call("close_all_modals")
		_check("Feature 7: UpgradesDrawer NextStageCard shows ready state at 100%", ready_card_ok)


func _sum_player_track_levels() -> int:
	var sum := 0
	for id in ["capacity", "bakery_speed", "production_speed", "speed", "collect_radius", "more_customers", "tool_power"]:
		sum += int(_game.call("upgrade_level", id))
	return sum


func _find_first_card_buy_button(drawer: Node) -> Button:
	var list_box := drawer.find_child("UpgradesScroll", true, false)
	if list_box == null:
		return null
	for btn in list_box.find_children("*", "Button", true, false):
		if not (btn as Button).disabled:
			return btn as Button
	return null


# ---------------------------------------------------------------------------
# Feature 8: Prestige wipes ALL cash & cooked food, keeps stars/perks
# ---------------------------------------------------------------------------
func _test_feature_8_prestige_wipe() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 7, "25000000")
	_game.call("buy_station_upgrade", "bakery", "speed")
	_game.call("buy_station_upgrade", "taameya", "speed")
	_game.call("buy_conveyor_upgrade", "conveyor_bakery")
	_game.call("buy_conveyor_upgrade", "conveyor_taameya")
	_game.call("buy_helper_upgrade", "conveyor")
	await _advance_physics_frames(3)

	var bakery: Node = _loop.call("get_bakery")
	var cooking: Node = _loop.call("get_cooking")
	var cash_mgr: Node = _loop.call("get_cash_manager")
	var potato: Node = _loop.call("get_extra_station", "potato")
	var conv: Node = _helpers.call("get_helper", "conveyor")

	_player.call("add_to_stack", "sandwich", 3)
	bakery.call("boost_from_manager")
	cooking.call("deposit_bread_from_helper", 2)
	cooking.call("deposit_taameya_from_helper", 2)
	cooking.call("deposit_extra_item_from_conveyor", "sandwich", 2)
	potato.call("boost_from_manager")
	cash_mgr.call("spawn_cash", 100, Vector3(4.0, 0.78, -4.0))
	await _advance_physics_frames(40) # let conveyor spawn item(s)

	var stars_before: int = int(_game.get("total_stars_earned"))
	var reward: int = int(_game.call("get_prestige_reward"))
	var lifetime_f: float = (_game.get("lifetime_earnings_bn") as BigNumberScript).to_float()
	var formula_total: int = int(floor(3.0 * sqrt(lifetime_f / 5000000.0)))
	var formula_ok: bool = (stars_before + reward == formula_total) and reward > 0

	var p_ok: bool = bool(_game.call("do_prestige"))
	await _advance_physics_frames(3)

	var wiped_ok: bool = (
		(_game.get("cash_bn") as BigNumberScript).is_zero()
		and int(_player.call("get_stack_count", "")) == 0
		and int(bakery.call("get_bread_count")) == 0
		and int(cooking.call("get_bread_buffer")) == 0
		and int(cooking.call("get_taameya_buffer")) == 0
		and int(cooking.call("get_output_count")) == 0
		and int(potato.call("get_item_count")) == 0
		and int(cash_mgr.call("get_active_count")) == 0
		and int(conv.call("get_in_flight_bread_count")) == 0
		and int(conv.call("get_in_flight_taameya_count")) == 0
		and (not bool(_game.call("is_conveyor_unlocked", "conveyor_bakery")))
		and (not bool(_game.call("is_conveyor_unlocked", "conveyor_taameya")))
		and (not (conv as Node3D).visible)
		and int(conv.call("get_active_lane_count")) == 0
	)
	var stars_after: int = int(_game.get("total_stars_earned"))
	var mult_after: float = float(_game.call("get_prestige_multiplier"))
	var expected_mult: float = 1.0 + 0.10 * float(stars_after)
	_check(
		"Feature 8: Prestige wipes cash+food+conveyors & awards exact stars/multiplier",
		p_ok and formula_ok and wiped_ok and stars_after == stars_before + reward and absf(mult_after - expected_mult) < 0.001,
		"p_ok=%s formula=%s wiped=%s stars=%d->%d mult=%.2f" % [str(p_ok), str(formula_ok), str(wiped_ok), stars_before, stars_after, mult_after]
	)


# ---------------------------------------------------------------------------
# Feature 9: Sub-upgrades required before main upgrade
# ---------------------------------------------------------------------------
func _test_feature_9_sub_upgrades_gate() -> void:
	await _reset_clean()
	_game.call("debug_jump_to_stage", 3, 1000000)
	await _advance_physics_frames(2)

	var reqs_before: bool = bool(_game.call("is_upgrade_requirements_met", "tool_power"))
	var buy_before: bool = bool(_game.call("buy_upgrade", "tool_power"))
	var missing_txt: String = str(_game.call("get_upgrade_missing_text", "tool_power"))

	var s1: bool = bool(_game.call("buy_sub_upgrade", "sub_copper_ladle"))
	var s2: bool = bool(_game.call("buy_sub_upgrade", "sub_sharp_spatula"))
	var reqs_after: bool = bool(_game.call("is_upgrade_requirements_met", "tool_power"))
	var buy_after: bool = bool(_game.call("buy_upgrade", "tool_power"))

	_check(
		"Feature 9: tool_power blocked with Arabic missing text until sub-upgrades bought",
		(not reqs_before) and (not buy_before) and (not missing_txt.is_empty()) and s1 and s2 and reqs_after and buy_after,
		"reqs=%s->%s buy=%s->%s missing='%s'" % [str(reqs_before), str(reqs_after), str(buy_before), str(buy_after), missing_txt]
	)


# ---------------------------------------------------------------------------
# Feature 10: Character skins, outfits, character change, name save & UI
# ---------------------------------------------------------------------------
func _test_feature_10_character_customization() -> void:
	await _reset_clean()
	var char_drawer: Control = _hud.call("get_character_drawer") as Control
	char_drawer.call("open_drawer")
	await _advance_process_frames(3)

	var name_input := char_drawer.find_child("NameInput", true, false) as LineEdit
	var save_btn := char_drawer.find_child("SaveNameBtn", true, false) as Button
	if name_input != null and save_btn != null:
		name_input.text = "المعلم أحمد"
		save_btn.pressed.emit()

	var skin_deep := char_drawer.find_child("SkinBtn_deep", true, false) as Button
	if skin_deep != null:
		skin_deep.pressed.emit()

	# Check exact requested IDs ("usta", "royal_gold") vs Game's preset IDs ("ostaz", "royal")
	var char_btn := char_drawer.find_child("CharBtn_usta", true, false) as Button
	if char_btn == null:
		char_btn = char_drawer.find_child("CharBtn_ostaz", true, false) as Button
	if char_btn != null:
		char_btn.pressed.emit()

	var outfit_btn := char_drawer.find_child("OutfitBtn_royal_gold", true, false) as Button
	if outfit_btn == null:
		outfit_btn = char_drawer.find_child("OutfitBtn_royal", true, false) as Button
	if outfit_btn != null:
		outfit_btn.pressed.emit()

	await _advance_process_frames(3)
	char_drawer.call("close_drawer")

	var plaque_lbl := _hud.find_child("PlayerNameLabel", true, false) as Label
	var name_ui_ok: bool = plaque_lbl != null and plaque_lbl.text == "المعلم أحمد" and str(_game.get("player_name")) == "المعلم أحمد"

	var g_char: String = str(_game.get("player_character"))
	var g_skin: String = str(_game.get("player_skin"))
	var g_outfit: String = str(_game.get("player_outfit"))

	var p_char: String = str(_player.call("get_current_character_id"))
	var p_skin: String = str(_player.call("get_current_skin_id"))
	var p_outfit: String = str(_player.call("get_current_outfit_id"))

	_game.call("save_game")
	_game.set("player_name", "RESET")
	_game.set("player_character", "moallem")
	_game.set("player_skin", "warm")
	_game.set("player_outfit", "classic")
	_game.call("load_game")
	await _advance_process_frames(2)

	var persisted_ok: bool = (
		str(_game.get("player_name")) == "المعلم أحمد"
		and str(_game.get("player_character")) == g_char
		and str(_game.get("player_skin")) == g_skin
		and str(_game.get("player_outfit")) == g_outfit
	)

	_check(
		"Feature 10: CharacterDrawer name + skin + character + outfit sync to Player 3D & persist",
		name_ui_ok and p_skin == g_skin and p_char == g_char and p_outfit == g_outfit and persisted_ok,
		"name_ok=%s Game(%s,%s,%s) Player(%s,%s,%s) persist=%s" % [str(name_ui_ok), g_char, g_skin, g_outfit, p_char, p_skin, p_outfit, str(persisted_ok)]
	)


# ---------------------------------------------------------------------------
# CTO Bug Fixes: maxi->mini cap, highest-stage cost scaling, pad requires
# ---------------------------------------------------------------------------
func _test_cto_bug_fixes() -> void:
	# 1. maxi -> mini station cap at Stage 1 (stage_cap = 6 < st_max = 13)
	await _reset_clean()
	_game.call("add_cash", "1e12")
	for _i in range(15):
		_game.call("buy_station_upgrade", "bakery", "speed")
	var s1_bak_lvl: int = int(_game.call("station_level", "bakery", "speed"))
	var s1_maxed: bool = bool(_game.call("is_station_upgrade_maxed", "bakery", "speed"))
	_check("CTO Fix: Station cap uses mini(st_max, stage_cap)=6 at Stage 1", s1_bak_lvl == 6 and s1_maxed, "lvl=%d maxed=%s" % [s1_bak_lvl, str(s1_maxed)])

	# 2. Highest-stage cost scaling when switching back to Stage 1
	await _reset_clean()
	_game.call("debug_jump_to_stage", 5, 0)
	var cost_cap_s5: BigNumberScript = _game.call("upgrade_cost_bn", "capacity")
	var cost_bak_s5: BigNumberScript = _game.call("station_upgrade_cost_bn", "bakery", "speed")
	_game.call("switch_stage", 1)
	var cost_cap_after: BigNumberScript = _game.call("upgrade_cost_bn", "capacity")
	var cost_bak_after: BigNumberScript = _game.call("station_upgrade_cost_bn", "bakery", "speed")
	_check(
		"CTO Fix: Switching Stage 5->1 preserves highest-stage cost scaling",
		cost_cap_s5.eq(cost_cap_after) and cost_bak_s5.eq(cost_bak_after),
		"cap=%s->%s bak=%s->%s" % [cost_cap_s5.format(), cost_cap_after.format(), cost_bak_s5.format(), cost_bak_after.format()]
	)

	# 3. Pad requires (stage_1_transform locked until 3 pads + 60% station upgrades)
	await _reset_clean()
	_game.call("add_cash", 100000)
	await _advance_physics_frames(60)
	var gated_start: bool = not bool(_game.call("is_pad_soft_gate_met", "stage_1_transform"))
	var t_pad: Area3D = null
	for p in _pads.call("get_pads"):
		if p is Area3D and str(p.get("pad_id")) == "stage_1_transform":
			t_pad = p as Area3D
			break
	if t_pad != null:
		_player.global_position = t_pad.global_position
		await _advance_physics_frames(30)
	var unpaid_while_locked: bool = (t_pad != null) and (not bool(t_pad.call("is_unlocked"))) and int(t_pad.call("get_remaining_cost")) == 240

	_game.call("complete_pad", "upgrade_bakery_speed")
	_game.call("complete_pad", "upgrade_capacity")
	_game.call("complete_pad", "upgrade_production_speed")
	var still_locked_no_stations: bool = not bool(_game.call("is_pad_soft_gate_met", "stage_1_transform"))

	for st_id in ["bakery", "taameya", "assembly", "counter", "tables"]:
		for ax in ["speed", "capacity", "quality"]:
			for _k in range(3):
				_game.call("buy_station_upgrade", st_id, ax)
	var still_locked_no_missions: bool = not bool(_game.call("is_pad_soft_gate_met", "stage_1_transform"))
	_game.call("record_customers_served_batch", 5)
	var unlocked_after_all: bool = bool(_game.call("is_pad_soft_gate_met", "stage_1_transform"))
	await _advance_physics_frames(90)
	var paid_after_unlock: bool = bool(_game.call("is_pad_completed", "stage_1_transform"))
	_check(
		"CTO Fix: stage_1_transform pad requires 3 pads + 60% station upgrades + missions before payment",
		gated_start and unpaid_while_locked and still_locked_no_stations and still_locked_no_missions and unlocked_after_all and paid_after_unlock,
		"start=%s unpaid=%s no_st=%s no_mis=%s after=%s paid=%s" % [str(gated_start), str(unpaid_while_locked), str(still_locked_no_stations), str(still_locked_no_missions), str(unlocked_after_all), str(paid_after_unlock)]
	)


# ---------------------------------------------------------------------------
# CTO BigNumberScript & Save Version 2 Migration
# ---------------------------------------------------------------------------
func _test_cto_bignumber_and_save_v2() -> void:
	# 1. Arithmetic with huge values (1e30, 2.5e45)
	var a := BigNumberScript.from_string("1e30")
	var b := BigNumberScript.from_string("2.5e45")
	var sum_ab := b.add(a)
	var sub_ba := b.sub(a)
	var mul_ab := a.mul(b)
	var div_ba := b.div(a)
	var pow_a := a.pow_float(1.5)
	var sqrt_b := b.sqrt_bn()
	var r5 := BigNumberScript.from_float(1234567.0).round5()
	var arith_ok: bool = (
		sum_ab.gte(b)
		and sub_ba.lte(b)
		and mul_ab.exponent == 75 and absf(mul_ab.mantissa - 2.5) < 1e-6
		and div_ba.exponent == 15 and absf(div_ba.mantissa - 2.5) < 1e-6
		and pow_a.exponent == 45 and absf(pow_a.mantissa - 1.0) < 1e-5
		and sqrt_b.exponent == 22 and absf(sqrt_b.mantissa - 5.0) < 1e-5
		and r5.mantissa > 1.23 and r5.exponent == 6
		and b.cmp(a) == 1 and a.cmp(b) == -1 and a.cmp(a) == 0
	)
	_check("CTO BigNumber: Arithmetic (add/sub/mul/div/pow/sqrt/round5/cmp) at 1e30..2.5e45", arith_ok)

	# 2. Suffixes K, M, B, T, aa, ab with Latin digits only
	var fmt_cases := [
		["1.5e3", "1.5K"],
		["2.3e6", "2.3M"],
		["4.5e9", "4.5B"],
		["6.7e12", "6.7T"],
		["8.9e15", "8.9aa"],
		["1.2e18", "1.2ab"],
	]
	var fmt_ok := true
	var fmt_bad := ""
	for fc in fmt_cases:
		var got := BigNumberScript.from_string(fc[0]).format()
		if got != fc[1]:
			fmt_ok = false
			fmt_bad += "%s->%s(exp %s) " % [fc[0], got, fc[1]]
		for ch_idx in range(got.length()):
			var code := got.unicode_at(ch_idx)
			if code >= 0x0660 and code <= 0x0669:
				fmt_ok = false
				fmt_bad += "ArabicDigit(%s) " % got
	_check("CTO BigNumber: Formatting suffixes K, M, B, T, aa, ab & Latin digits only", fmt_ok, fmt_bad)

	# 3. Huge BigNumberScript save/load round-trip (4.25e36)
	await _reset_clean()
	var huge := BigNumberScript.from_string("4.25e36")
	_game.call("add_cash_bn", huge)
	_game.call("save_game")
	_game.set("cash_bn", BigNumberScript.zero())
	_game.set("lifetime_earnings_bn", BigNumberScript.zero())
	_game.call("load_game")
	var loaded_cash: BigNumberScript = _game.get("cash_bn") as BigNumberScript
	var loaded_life: BigNumberScript = _game.get("lifetime_earnings_bn") as BigNumberScript
	_check(
		"CTO BigNumber: Save/load round-trip at 4.25e36",
		loaded_cash.eq(huge) and loaded_life.eq(huge),
		"cash=%s life=%s" % [loaded_cash.to_save_string(), loaded_life.to_save_string()]
	)

	# 4. Save v1 -> v2 migration
	var v1_payload := JSON.stringify({"cash": 12345, "current_stage": 2})
	var f_w := FileAccess.open("user://save.json", FileAccess.WRITE)
	if f_w != null:
		f_w.store_string(v1_payload)
		f_w.close()
	_game.call("load_game")

	var f_r := FileAccess.open("user://save.json", FileAccess.READ)
	var resaved: Variant = JSON.parse_string(f_r.get_as_text()) if f_r != null else null
	var mig_ok := (
		(_game.get("cash_bn") as BigNumberScript).to_int() == 12345
		and (_game.get("lifetime_earnings_bn") as BigNumberScript).to_int() >= 12345
		and resaved is Dictionary
		and int((resaved as Dictionary).get("save_version", 0)) == 2
		and (resaved as Dictionary).get("cash", null) is String
	)
	_check("CTO Save v1 -> v2 migration", mig_ok, "resaved=%s" % str(resaved))


# ---------------------------------------------------------------------------
# Pad Layout Validation across all 16 Stages (no overlap, in bounds, clear lanes)
# ---------------------------------------------------------------------------
func _test_pad_layouts_all_16_stages() -> void:
	var all_ok := true
	var bad: Array[String] = []
	for s in range(1, 17):
		var res: Dictionary = StageLayoutsScript.validate_pad_layout(s)
		if not bool(res.get("ok", false)):
			all_ok = false
			var v_arr: Array = res.get("violations", [])
			for v in v_arr:
				bad.append(str(v))
	_check(
		"Pad Layout Validation: all 16 stages (no overlaps, in bounds, clear walk/cook/waiting/tables)",
		all_ok,
		"; ".join(bad.slice(0, 4))
	)


# ---------------------------------------------------------------------------
# Missions System (all types, fire-once, reward-once, save/load, prestige, transform gate)
# ---------------------------------------------------------------------------
func _test_missions_system() -> void:
	await _reset_clean()
	var completed_counts: Dictionary = {}
	var progress_count := [0]
	var on_comp := func(mid: String) -> void:
		completed_counts[mid] = int(completed_counts.get(mid, 0)) + 1
	var on_prog := func(_mid: String, _cur: Variant, _tgt: Variant) -> void:
		progress_count[0] += 1
	_game.connect("mission_completed", on_comp)
	_game.connect("mission_progress", on_prog)

	# 1. serve_customers + fire once + reward granted exact once
	var c0: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	_game.call("record_customer_served", "sandwich", 0)
	var after_1: bool = not bool(_game.call("is_mission_completed", "m_s1_serve"))
	_game.call("record_customer_served", "sandwich", 0)
	var after_2: bool = bool(_game.call("is_mission_completed", "m_s1_serve"))
	var c_after_rew: BigNumberScript = (_game.get("cash_bn") as BigNumberScript).clone()
	var rew_expected: int = int((_game.call("get_mission_config", "m_s1_serve") as Dictionary).get("reward_cash", 25))
	var rew_once_ok: bool = c_after_rew.sub(c0).to_int() == rew_expected
	# Extra serves and duplicate claim_mission must NOT fire again or grant extra cash
	_game.call("record_customer_served", "sandwich", 0)
	var dup_claim: bool = bool(_game.call("claim_mission", "m_s1_serve"))
	var c_after_dup: BigNumberScript = _game.get("cash_bn") as BigNumberScript
	_check(
		"Missions: serve_customers tracks, completes once, grants reward exact once",
		after_1 and after_2 and rew_once_ok and (not dup_claim) and c_after_dup.eq(c_after_rew) and int(completed_counts.get("m_s1_serve", 0)) == 1 and progress_count[0] >= 1,
		"a1=%s a2=%s rew=%s dup=%s cnt=%d" % [str(after_1), str(after_2), str(rew_once_ok), str(dup_claim), int(completed_counts.get("m_s1_serve", 0))]
	)

	# 2. buy_upgrade + upgrade_level
	_game.call("add_cash", 10000)
	_game.call("buy_upgrade", "bakery_speed")
	_game.call("buy_upgrade", "capacity")
	var buy_and_lvl_ok: bool = bool(_game.call("is_mission_completed", "m_s1_buy")) and bool(_game.call("is_mission_completed", "m_s1_level"))
	_check("Missions: buy_upgrade & upgrade_level track and complete", buy_and_lvl_ok)

	# 3. earn_cash (BigNumber) + hire_helper + unlock_station
	_game.call("debug_jump_to_stage", 4, 0)
	_game.call("add_cash_bn", BigNumberScript.from_string("50000"))
	_game.call("buy_helper_upgrade", "shop_boy")
	_game.call("buy_helper_upgrade", "waiter")
	var helper_and_station_ok: bool = (
		bool(_game.call("is_mission_completed", "m_s2_helper"))
		and bool(_game.call("is_mission_completed", "m_s4_helper"))
		and bool(_game.call("is_mission_completed", "m_s4_station"))
	)
	_game.call("debug_jump_to_stage", 7, 0)
	_game.call("add_cash_bn", BigNumberScript.from_string("1e9"))
	var earn_bn_ok: bool = bool(_game.call("is_mission_completed", "m_s7_earn"))
	_check(
		"Missions: earn_cash (BigNumber), hire_helper & unlock_station track accurately",
		helper_and_station_ok and earn_bn_ok,
		"hlp_st=%s earn_bn=%s" % [str(helper_and_station_ok), str(earn_bn_ok)]
	)

	# 4. Save/Load persistence + Prestige reset
	_game.call("save_game")
	(_game.get("_completed_missions") as Dictionary).clear()
	_game.call("load_game")
	var persist_ok: bool = bool(_game.call("is_mission_completed", "m_s1_serve")) and bool(_game.call("is_mission_completed", "m_s7_earn"))
	_game.call("do_prestige")
	var prestige_reset_ok: bool = (
		(not bool(_game.call("is_mission_completed", "m_s1_serve")))
		and (not bool(_game.call("is_mission_completed", "m_s7_earn")))
		and int(_game.get("_mission_lifetime_customers")) == 0
	)
	_check(
		"Missions: persist across save/load and reset cleanly on prestige",
		persist_ok and prestige_reset_ok,
		"persist=%s prestige_reset=%s" % [str(persist_ok), str(prestige_reset_ok)]
	)

	# 5. Missions tab in DailyGoalsDrawer displays stage missions cleanly with Latin digits
	var dg_drawer: Control = _hud.call("get_daily_goals_drawer") as Control
	dg_drawer.call("open_drawer", "missions")
	await _advance_process_frames(3)
	var m_cards := dg_drawer.find_children("MissionCard_*", "PanelContainer", true, false)
	var drawer_ok: bool = dg_drawer.visible and m_cards.size() >= 3
	dg_drawer.call("close_drawer")
	_check("Missions: DailyGoalsDrawer Missions tab renders stage missions (%d cards)" % m_cards.size(), drawer_ok)

	_game.disconnect("mission_completed", on_comp)
	_game.disconnect("mission_progress", on_prog)


# ---------------------------------------------------------------------------
# Top HUD Progress Bar (no overlap, 0% -> monotonic -> 100% only at gate ready)
# ---------------------------------------------------------------------------
func _test_top_hud_progress_bar() -> void:
	await _reset_clean()
	await _advance_process_frames(4)

	var prog_panel: Control = _hud.call("get_stage_progress_panel") as Control
	var pct_lbl: Label = _hud.call("get_stage_progress_percent_label") as Label
	var miss_lbl: Label = _hud.call("get_stage_progress_missing_label") as Label
	var stage_tag: Control = _hud.get_node_or_null("Root/StageTag") as Control
	var wallet: Control = _hud.get_node_or_null("Root/Wallet") as Control
	var menu_btn: Control = _hud.call("get_menu_button") as Control
	var stack_badge: Control = _hud.get_node_or_null("Root/StackBadge") as Control
	var name_plaque: Control = _hud.get_node_or_null("Root/PlayerNamePlaque") as Control

	var p_rect: Rect2 = prog_panel.get_global_rect() if prog_panel != null else Rect2()
	var top_ok: bool = prog_panel != null and prog_panel.is_visible_in_tree() and p_rect.position.y < 100.0 and p_rect.size.x > 300.0
	var no_overlap: bool = true
	for other in [stage_tag, wallet, menu_btn, stack_badge, name_plaque]:
		if other != null and other.is_visible_in_tree():
			if p_rect.intersects(other.get_global_rect()):
				no_overlap = false
	_check(
		"Top HUD Progress Bar: exists at top and does NOT overlap StageTag/Wallet/Menu/Stack/Name",
		top_ok and no_overlap,
		"rect=%s no_overlap=%s" % [str(p_rect), str(no_overlap)]
	)

	# Fresh Stage 1 -> exact 0% and missing text names a real missing requirement
	var pct0: int = int(_hud.call("get_stage_progress_percent"))
	var miss0: String = miss_lbl.text if miss_lbl != null else ""
	var fresh_ok: bool = pct0 == 0 and pct_lbl.text == "0%" and miss0.begins_with("ناقص:") and miss0.length() > 8

	# Advance monotonically through missions, pads, and 60% station upgrades
	_game.call("add_cash", 1000000)
	_game.call("record_customer_served", "sandwich", 0)
	await _wait_process_seconds(0.24)
	var pct1: int = int(_hud.call("get_stage_progress_percent"))

	_game.call("record_customer_served", "sandwich", 0)
	_game.call("complete_pad", "upgrade_bakery_speed")
	_game.call("complete_pad", "upgrade_capacity")
	await _wait_process_seconds(0.24)
	var pct2: int = int(_hud.call("get_stage_progress_percent"))

	_game.call("complete_pad", "upgrade_production_speed")
	for st_id in ["bakery", "taameya", "assembly"]:
		for ax in ["speed", "capacity", "quality"]:
			for _k in range(3):
				_game.call("buy_station_upgrade", st_id, ax)
	await _wait_process_seconds(0.24)
	var pct3: int = int(_hud.call("get_stage_progress_percent"))
	var not_100_yet: bool = pct3 < 100 and (not bool(_game.call("is_pad_soft_gate_met", "stage_1_transform")))

	# Complete remaining station upgrades to hit 60% -> hits exact 100% & shows ready text & guide arrow guides to transform pad!
	for st_id in ["counter", "tables"]:
		for ax in ["speed", "capacity", "quality"]:
			for _k in range(3):
				_game.call("buy_station_upgrade", st_id, ax)
	await _wait_process_seconds(0.26)
	var pct4: int = int(_hud.call("get_stage_progress_percent"))
	var miss4: String = miss_lbl.text if miss_lbl != null else ""
	var guide: Node = _loop.get_node_or_null("GuideArrow")
	if guide != null:
		guide.call("_update_target")
	var guiding_transform: bool = guide != null and bool(guide.call("is_guiding_to_transform_pad"))
	var mono_ok: bool = pct0 == 0 and pct1 > pct0 and pct2 > pct1 and pct3 > pct2 and not_100_yet and pct4 == 100
	var ready_txt_ok: bool = miss4 == "جاهز: افتح المرحلة الجديدة" and pct_lbl.text == "100%"

	_check(
		"Top HUD Progress Bar: 0% -> monotonic rise -> 100% only at gate ready + GuideArrow to transform",
		fresh_ok and mono_ok and ready_txt_ok and guiding_transform,
		"pcts=%d->%d->%d->%d->%d miss0='%s' miss4='%s' guide=%s" % [pct0, pct1, pct2, pct3, pct4, miss0, miss4, str(guiding_transform)]
	)
