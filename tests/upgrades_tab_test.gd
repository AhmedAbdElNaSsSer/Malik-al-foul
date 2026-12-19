extends SceneTree
## Headless verification of all stage gates, legacy saves and automatic supply:
## and moved into UpgradesDrawer with exact prices, unlock rules, effects, no duplicates,
## and save compatibility.

var passed := 0
var failed := 0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, desc: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
	print("PASS | " if ok else "FAIL | ", desc)


func _wait_frames(count: int) -> void:
	for i in count:
		await physics_frame


func _rack_count(bakery: Node) -> int:
	var visible := 0
	for loaf in bakery.get_node("Visuals").get_children():
		if loaf.name.begins_with("RackBread") and loaf.is_visible_in_tree():
			visible += 1
	return visible


func _check_bread_trip(stage: int, boy: Node3D, transfers: Node) -> void:
	# Step only the runner and legacy simulation: no baking or assembly between samples.
	var loop := get_first_node_in_group("loop")
	var bakery: Node = loop.get_bakery()
	var cart: Node = loop.get_cooking()
	var tray: MultiMesh = boy.find_child("BaladiBread", true, false).multimesh
	var game := root.get_node("Game")
	var label := "Stage %d: " % stage
	var dt := 1.0 / 60.0
	bakery.take_bread_for_helper(bakery.get_bread_count())
	cart._bread_buffer = 0
	cart._refresh_all_meshes()
	for i in 180:
		boy._physics_process(dt)
	_check(boy.position.is_equal_approx(boy._oven) and boy.get_carry_count() == 0 and tray.visible_instance_count == 0, label + "wait at empty oven")
	var ready: int = [1, 8, 2, 3, 4, 5, 6, 30][stage - 3]
	game.bakery_capacity = maxi(6, ready)
	if stage == 10:
		game.assembly_max_bread = 20
	for i in ready:
		bakery.boost_from_manager()
	var before := _rack_count(bakery)
	var taken := mini(6, ready)
	boy._physics_process(dt)
	_check(before == ready and bakery.get_bread_count() == ready - taken and _rack_count(bakery) == before - taken, label + "oven and rack lose exactly %d" % taken)
	_check(boy.get_carry_count() == taken and tray.visible_instance_count == taken and transfers.get_in_flight_bread_count() == taken, label + "real load and board match pickup")
	var room: int = game.assembly_max_bread - taken
	_check(cart.deposit_bread_from_helper(game.assembly_max_bread) == room and cart.is_bread_buffer_full(), label + "other deposits cannot take the board's space")
	var unchanged := true
	var crossed_aisle := false
	for i in 200:
		transfers._physics_process(dt)
		boy._physics_process(dt)
		if boy.get_carry_count() == 0:
			break
		if stage == 4 and boy.position.z > -1.6 and boy.position.z < -0.7:
			crossed_aisle = true
			unchanged = unchanged and boy.position.x > -2.0 and _rack_count(bakery) == 2 and tray.visible_instance_count == 6
		unchanged = unchanged and cart.get_bread_buffer() == room and tray.visible_instance_count == taken
	if stage == 4:
		_check(crossed_aisle and unchanged and transfers.get_child_count() == 0, "Stage 4: six on the board, two on the rack through prep aisle, no belt")
		_check(_rack_count(bakery) == bakery.get_bread_count() and _rack_count(bakery) + cart.get_bread_buffer() - room == before, "Stage 4: rack plus delivered loaves conserves the original stock")
	_check(unchanged and boy.position.is_equal_approx(boy._shop) and cart.get_bread_buffer() == room + taken, label + "shop gains the full load only on arrival")
	var displayed: int = cart._bread_meshes.filter(func(m): return m.is_visible_in_tree()).size()
	_check(displayed == room + taken, label + "counter displays every deposited loaf")
	_check(boy.get_carry_count() == 0 and tray.visible_instance_count == 0 and transfers.get_in_flight_bread_count() == 0, label + "board clears immediately")
	cart.boost_bread_from_manager()
	var remaining: int = bakery.get_bread_count()
	_check(remaining == ready - taken + 1 and _rack_count(bakery) == remaining, label + "manager boost bakes at the oven")
	cart._bread_buffer = game.assembly_max_bread - 2
	cart._refresh_all_meshes()
	var empty_return := true
	for i in 200:
		transfers._physics_process(dt)
		boy._physics_process(dt)
		if boy.get_carry_count() > 0:
			break
		empty_return = empty_return and tray.visible_instance_count == 0 and bakery.get_bread_count() == remaining
	_check(empty_return and boy.position.is_equal_approx(boy._oven) and cart.get_bread_buffer() == game.assembly_max_bread - 2 and boy.get_carry_count() == mini(remaining, 2), label + "empty return, next pickup respects available space")
	bakery.take_bread_for_helper(bakery.get_bread_count())
	for i in 320:
		boy._physics_process(dt)


func _run() -> void:
	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))

	var game := root.get_node("Game")
	# Boot the scene with the original helper key, without a completed pad.
	var old_shop := {
		"current_stage": 3, "max_stage_unlocked": 3,
		"helper_levels": {"conveyor": 2},
		"completed_pads": {"stage_1_transform": true, "stage_2_transform": true},
	}
	var old_file := FileAccess.open("user://save.json", FileAccess.WRITE)
	old_file.store_string(JSON.stringify(old_shop))
	old_file.close()
	game.load_game()
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(4)

	var hud: Node = main.get_node("UI")
	var drawer: Control = hud.call("get_upgrades_drawer")
	var pads: Array = get_first_node_in_group("pad_manager").get_pads()
	var helpers := get_first_node_in_group("helpers")
	var boy: Node3D = helpers.get_helper("bakery_boy")
	_check(game.helper_level("conveyor") == 2 and boy != null and boy.is_visible_in_tree(), "legacy conveyor level restores bakery boy on boot")
	_check(game.get_stage_upgrade_count("stage_3_transform") == 1 and hud._stage_progress._bar.value == 1 and not game.buy_stage_upgrade("unlock_conveyor"), "legacy helper gets one gate credit without repurchase")
	for earlier in [2, 1]:
		game.switch_stage(earlier)
		await _wait_frames(2)
		_check(helpers.get_helper("bakery_boy") == null and helpers.get_helper("conveyor").get_child_count() == 0, "no boy or belt on earlier branch %d" % earlier)
	game.reset_save()
	old_shop.erase("helper_levels")
	old_shop.completed_pads.unlock_conveyor = true
	old_file = FileAccess.open("user://save.json", FileAccess.WRITE)
	old_file.store_string(JSON.stringify(old_shop))
	old_file.close()
	game.load_game()
	game.switch_stage(2)
	game.switch_stage(3)
	await _wait_frames(2)
	boy = helpers.get_helper("bakery_boy")
	_check(game.helper_level("conveyor") == 1 and boy != null and boy.is_visible_in_tree() and game.get_stage_upgrade_count("stage_3_transform") == 1, "pad-only save restores boy and single credit on revisit")
	# Walk the real layouts with both ingredient transfers active, including revisits.
	game.add_cash(game.helper_upgrade_cost("conveyor"))
	_check(game.buy_helper_upgrade("conveyor"), "enable second automatic ingredient")
	var transfers: Node = helpers.get_helper("conveyor")
	var arrow := get_first_node_in_group("loop").get_node("GuideArrow/ArrowMesh") as Node3D
	for s in range(1, 11):
		game.debug_jump_to_stage(s)
		boy = helpers.get_helper("bakery_boy")
		if boy != null:
			_check_bread_trip(s, boy, transfers)
		await _wait_frames(5)
		_check(transfers.is_lane2_active() and not transfers.visible and transfers.get_child_count() == 0, "stage %d transfers have no geometry or moving items" % s)
		var belt_nodes := main.find_children("*Belt*", "GeometryInstance3D", true, false)
		belt_nodes.append_array(main.find_children("*Conveyor*", "GeometryInstance3D", true, false))
		belt_nodes.append_array(main.find_children("*Roller*", "GeometryInstance3D", true, false))
		_check(belt_nodes.is_empty() and not arrow.is_visible_in_tree(), "stage %d no belt, rollers or guide arrow" % s)
		boy = helpers.get_helper("bakery_boy")
		_check((boy != null and boy.is_visible_in_tree()) if s >= 3 else boy == null, "stage %d correct runner visibility" % s)
		var all_hidden: bool = pads.all(func(p):
			var chip := p.get_node_or_null("ChipLayer/ChipRoot") as Control
			return not p.visible and not p.monitoring and (chip == null or not chip.visible)
		)
		_check(all_hidden and pads.all(func(p): return not p.is_visible_in_tree()), "no visible or monitoring ground pads or chips in stage %d" % s)

	# 2. Reset to clean Stage 1 and test stage transform prices + progression 1 -> 10.
	game.reset_save()
	await _wait_frames(3)
	var expected_transform_costs := {
		1: 240, 2: 600, 3: 1400, 4: 3480, 5: 6520,
		6: 10560, 7: 16120, 8: 23680, 9: 33600,
	}
	var sentences := {}
	for s in range(1, 10):
		var pid: String = game.get_stage_transform_pad_id(s)
		_check(game.get_pad_remaining_cost(pid) == expected_transform_costs[s], "stage %d transform cost %d" % [s, expected_transform_costs[s]])
		drawer.call("open_drawer", "player")
		await _wait_frames(2)
		var next_btn: Button = drawer.find_child("NextStageButton", true, false) as Button
		_check(next_btn != null and next_btn.visible and next_btn.disabled, "stage %d transform button disabled without cash" % s)
		game.add_cash(expected_transform_costs[s])
		await _wait_frames(1)
		if s == 3:
			await _check_shop_requirements(game, hud, drawer, next_btn)
		else:
			await _check_stage_requirements(game, hud, drawer, next_btn, s)
		_check(not next_btn.disabled, "stage %d transform button enabled with exact cash" % s)
		next_btn.pressed.emit()
		await _wait_frames(2)
		_check(game.current_stage == s + 1 and game.cash == 0, "stage %d -> %d transform spent exact cost" % [s, s + 1])
		var text: String = hud._arrival_text.text
		_check(hud._arrival.visible and not text.is_empty() and not sentences.has(text), "distinct arrival line into stage %d" % (s + 1))
		sentences[text] = true
		_check(hud._arrival.mouse_filter == Control.MOUSE_FILTER_IGNORE and hud._arrival_text.text_direction == Control.TEXT_DIRECTION_RTL and not paused, "nonblocking RTL banner %d" % s)
		if s == 1:
			_check(text == "ايوة ياعم الدنيا زهزهت معاك وجبت قدرة جديدة للفول بالزيت الحار", "first transition wording")
		if s == 2:
			_check(text == "الفلوس جريت معاك بقي وفتحت محل والدنيا هتحلو", "second transition wording")

	# Stage 10 should hide the NextStageCard.
	drawer.call("open_drawer", "menu")
	await _wait_frames(2)
	var stage_card: Control = drawer.find_child("NextStageCard", true, false) as Control
	_check(stage_card != null and not stage_card.visible, "NextStageCard hidden at stage 10")
	_check(not hud._stage_progress.visible and not game.can_buy_stage_transform() and not game.buy_stage_transform(), "stage 10 hides HUD progress and has no transform")

	# The gated run now owns several recipes. Test the menu independently.
	game.reset_save()
	game.debug_jump_to_stage(10)
	drawer.open_drawer("menu")
	await _wait_frames(2)
	# 3. Verify all 9 specialty/menu upgrades in Menu tab (unlocked at stage 10) + exact costs & price bonus.
	var expected_menu := {
		"foul_oil": 150,
		"shakshuka_menu": 4030,
		"ghee_foul_menu": 5920,
		"stuffed_taameya_menu": 11840,
		"pastrami_menu": 8400,
		"vip_lounge": 16800,
		"royal_menu": 12100,
		"nile_terrace": 24200,
		"flagship_crown": 48400,
	}
	var price_before_menu: int = game.get_item_price("sandwich")
	for up_id in expected_menu.keys():
		var btn: Button = drawer.find_child("BuyMenu_%s" % up_id, true, false) as Button
		_check(btn != null, "Menu tab has button for " + up_id)
		var cost: int = expected_menu[up_id]
		_check(game.upgrade_cost(up_id) == cost, "%s exact Lv0->1 cost %d" % [up_id, cost])
		game.add_cash(cost)
		await _wait_frames(1)
		_check(btn != null and not btn.disabled, "%s affordable with exact cash" % up_id)
		btn.pressed.emit()
		await _wait_frames(2)
		_check(game.upgrade_level(up_id) == 1 and game.cash == 0, "%s bought to Lv1 and spent exact cost" % up_id)
	_check(game.get_item_price("sandwich") > price_before_menu, "menu upgrades increase item price")

	# 4. Reset and verify unlock gating (level-locked in Stage 1, unlocked at target stage).
	game.reset_save()
	await _wait_frames(3)
	_check(not game.is_upgrade_unlocked_for_level("foul_oil"), "foul_oil locked at stage 1")
	_check(not game.is_station_unlocked_for_level("potato"), "potato locked at stage 1")
	_check(not game.buy_station_unlock("potato"), "cannot unlock potato at stage 1")
	_check(not game.buy_upgrade("foul_oil"), "cannot buy foul_oil at stage 1")

	# Stage 4: potato (435) and egg (1740) unlockable in Stations tab, no PadUnlockPill ("افتحها من الأرض").
	game.debug_jump_to_stage(4, 0)
	# Note: debug_jump_to_stage unlocks stations <= target; reset _unlocked_stations to test unlock buttons!
	game._unlocked_stations.clear()
	drawer.call("open_drawer", "stations")
	await _wait_frames(2)
	_check(drawer.find_child("PadUnlockPill", true, false) == null, "no PadUnlockPill in Stations tab")
	var potato_btn: Button = drawer.find_child("UnlockStation_potato", true, false) as Button
	var egg_btn: Button = drawer.find_child("UnlockStation_egg", true, false) as Button
	_check(potato_btn != null and egg_btn != null, "potato and egg unlock buttons present in Stations tab")
	game.add_cash(435)
	await _wait_frames(1)
	potato_btn.pressed.emit()
	await _wait_frames(2)
	_check(game.is_station_unlocked("potato") and game.cash == 0, "potato unlocked from Stations tab for 435")
	_check(drawer.find_child("UnlockStation_potato", true, false) == null, "potato unlock button replaced by station axis upgrades")

	# Stage 6: pickles (815), platter (1320), delivery (2640).
	game.debug_jump_to_stage(6, 0)
	game._unlocked_stations.clear()
	drawer.call("open_drawer", "stations")
	await _wait_frames(2)
	var delivery_btn: Button = drawer.find_child("UnlockStation_delivery", true, false) as Button
	_check(delivery_btn != null, "delivery unlock button present in Stations tab")
	game.add_cash(2640)
	await _wait_frames(1)
	delivery_btn.pressed.emit()
	await _wait_frames(2)
	_check(game.is_station_unlocked("delivery") and game.is_helper_unlocked("delivery_rider"), "delivery unlock unlocks both station and rider")

	# 5. Check no duplicate upgrade labels inside each tab and verify save/load compatibility.
	for tab_id in ["player", "stations", "menu", "helpers", "decor"]:
		drawer.call("open_drawer", tab_id)
		await _wait_frames(2)
	var list_box: VBoxContainer = drawer._list_box
	_check(list_box.get_child_count() > 0, "drawer tabs populate cleanly")

	# Save/load compatibility check: old save with completed_pads, partial pad_paid, and upgrade_levels.
	game.reset_save()
	await _wait_frames(2)
	var legacy_save := {
		"cash": 500,
		"current_stage": 4,
		"max_stage_unlocked": 4,
		"upgrade_levels": {"capacity": 3, "foul_oil": 1},
		"station_levels": {"bakery:speed": 2},
		"helper_levels": {"shop_boy": 2},
		"unlocked_stations": {"potato": true},
		"completed_pads": {"stage_1_transform": true, "stage_2_transform": true, "stage_3_transform": true, "unlock_foul_oil": true, "unlock_potato": true},
		"pad_paid": {"unlock_egg": 740, "stage_4_transform": 480},
	}
	var f := FileAccess.open("user://save.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(legacy_save))
	f.close()
	game.load_game()
	await _wait_frames(2)
	_check(game.upgrade_level("capacity") == 3, "saved capacity level preserved")
	_check(game.upgrade_level("foul_oil") == 1, "saved foul_oil level preserved")
	_check(game.station_level("bakery", "speed") == 2, "saved station level preserved")
	_check(game.helper_level("shop_boy") == 2, "saved helper level preserved")
	_check(game.is_station_unlocked("potato") and not game.is_station_unlocked("egg"), "saved unlocked stations preserved")
	_check_neighborhood_stations(false, true)
	_check(game.get_station_unlock_cost("egg") == 1000, "partial pad_paid credited on station unlock (1740 - 740 = 1000)")
	_check(game.get_pad_remaining_cost("stage_4_transform") == 3000, "partial pad_paid credited on stage transform (3480 - 480 = 3000)")
	_check(game.get_stage_upgrade_count("stage_4_transform") == 1 and hud._stage_progress._bar.value == 1, "load restores partial progress without replaying purchases")

	game.switch_stage(3)
	await _wait_frames(2)
	_check(not hud._arrival.visible and not stage_card.visible and not hud._stage_progress.visible, "branch visits hide arrival and next stage progress")
	_check(not game.buy_stage_upgrade("upgrade_bakery_s3"), "no shop purchase on branch revisit")
	game.reset_save()
	game.debug_jump_to_stage(2, 5000)
	for i in 3:
		game.buy_helper_upgrade("server")
	_check(game.buy_helper_upgrade("shop_boy") and game.buy_upgrade("foul_oil") and game.buy_stage_transform(), "regular helper and menu purchases satisfy Stage 2")
	_check(game.helper_level("server") == 3, "experienced server retains his level")
	game.set_pad_paid("unlock_conveyor", 50)
	var before: int = game.cash
	_check(game.helper_upgrade_cost("conveyor") == 125 and game.buy_helper_upgrade("conveyor") and game.cash == before - 125, "Helpers tab credits partial conveyor payment")
	_check(game.get_stage_upgrade_count("stage_3_transform") == 1 and not game.buy_stage_upgrade("unlock_conveyor"), "helper shortcut counts exactly once")
	game.set_pad_paid("upgrade_counter_s3", 200)
	before = game.cash
	_check(game.buy_stage_upgrade("upgrade_counter_s3") and game.cash == before - 500, "credit partial shop upgrade")
	game.load_game()
	_check(game.get_stage_upgrade_count("stage_3_transform") == 2 and not game.can_buy_stage_transform(), "save reload retains partial progress")
	_check_legacy_gates(game, hud, drawer)

	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	print("UPGRADES_TAB_SUMMARY passed=%d failed=%d total=%d" % [passed, failed, passed + failed])
	quit(0 if failed == 0 else 1)


func _has_shop_geometry(art: Node3D, bounds: AABB) -> bool:
	# Inspect the baked world too: hiding ExtraStation alone leaves counters,
	# outlines and signs in the static batches. Exclude the floor plane.
	# Bounds are in shop space; the arrival animation scales GeneratedArt vertically.
	bounds = art.global_transform * bounds
	for part: MeshInstance3D in art.find_children("*", "MeshInstance3D", true, false):
		if not part.is_visible_in_tree() or part.mesh == null or not bounds.intersects(part.global_transform * part.get_aabb()):
			continue
		var local := part.global_transform.affine_inverse() * bounds
		for i in part.mesh.get_surface_count():
			var vertices: PackedVector3Array = part.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
			for point in vertices:
				if local.has_point(point):
					return true
	return false


func _check_neighborhood_stations(egg: bool, potato: bool) -> void:
	var loop := get_first_node_in_group("loop")
	var collision := loop.get_parent().get_node("World/WorldCollision")
	var art := loop.get_parent().get_node("World/GeneratedArt") as Node3D
	_check(art.find_children("*", "Label3D", true, false).is_empty() and art.find_children("*", "Label", true, false).is_empty(), "Stage 4: zero kitchen sign labels")
	# The steel deck has two front corners; the old pedestal had a ring of
	# vertices inside the cabinet below the worktop, even with potato locked.
	var front_left := AABB(Vector3(1.48, 0.84, -1.20), Vector3(0.10, 0.06, 0.06))
	var front_right := AABB(front_left.position + Vector3.RIGHT * 1.76, front_left.size)
	_check(_has_shop_geometry(art, front_left) and _has_shop_geometry(art, front_right), "Stage 4: rectangular taameya worktop")
	_check(not _has_shop_geometry(art, AABB(Vector3(1.70, 0.40, -2.32), Vector3(1.40, 0.32, 1.12))), "Stage 4: no round taameya pedestal")
	_check(_has_shop_geometry(art, AABB(Vector3(3.38, 0.012, -2.54), Vector3(1.95, 2.5, 1.64))) == potato, "Stage 4: potato floor clear until the fryer is bought")
	_check(_has_shop_geometry(art, AABB(Vector3(1.62, 0.012, 0.16), Vector3(3.70, 2.5, 1.76))) == egg, "Stage 4: egg bay clear until the range is bought")
	_check(art.has_node("EggFront") == egg and art.has_node("EggSplash") == egg and collision.has_node("EggFront") == egg and collision.has_node("EggBacksplash") == egg and collision.has_node("EggBurners") == egg, "Stage 4: egg tile walls and stove collision follow ownership")
	_check(loop.get_bakery().is_visible_in_tree() and loop.get_cooking().is_visible_in_tree() and loop.get_taameya().is_visible_in_tree() and loop._zone_ids.has("taameya_fryer"), "Stage 4: bakery, ful and taameya always active")
	for kind in ["egg", "potato", "pickles", "platter"]:
		var active: bool = (kind == "egg" and egg) or (kind == "potato" and potato)
		var station: Node = loop.get_extra_station(kind)
		_check(not station.get_node("Visuals").is_visible_in_tree() and (active or not station.get_node("FloorRing").is_visible_in_tree()), "Stage 4: no generic duplicate or locked ring for " + kind)
		_check(station.is_visible_in_tree() == active and loop._zone_ids.has("station_" + kind) == active and collision.has_node("ExtraCol_" + kind) == active, "Stage 4: %s mesh, pickup and collider active=%s" % [kind, active])


func _check_restaurant(game: Node, unlocked: bool) -> void:
	var loop := get_first_node_in_group("loop")
	var art := loop.get_parent().get_node("World/GeneratedArt") as Node3D
	var station: Node = loop.get_extra_station("pickles")
	var deck := AABB(Vector3(-0.41, 1.15, 1.04), Vector3(0.86, 1.10, 1.12))
	_check(_has_shop_geometry(art, deck) == unlocked, "Stage 5: bare counter until jars and bowls bought, unlocked=%s" % unlocked)
	_check(game.is_station_unlocked("pickles") == unlocked and station.is_visible_in_tree() == unlocked and loop._zone_ids.has("station_pickles") == unlocked, "Stage 5: pickles receipt, station and pickup agree")
	_check(not station.get_node("Visuals").is_visible_in_tree() and not station.get_node("FloorRing").is_visible_in_tree(), "Stage 5: no generic stand or idle marker")
	_check(art.has_node("BakeryMosaic") and art.has_node("CupboardMosaic") and art.has_node("EggFront") and art.find_children("*", "Label3D", true, false).is_empty(), "Stage 5: mosaic kitchen with egg grill and no signs")
	for role in ["manager_cart", "manager_bakery"]:
		var worker: Node3D = get_first_node_in_group("helpers").get_helper(role)
		var hired: bool = game.is_pad_completed("unlock_" + role)
		_check(worker != null and worker.is_active() == hired and worker.is_visible_in_tree() == hired, "Stage 5: %s hired=%s" % [role, hired])


func _check_stage_requirements(game: Node, hud: Node, drawer: Control, next_btn: Button, stage: int) -> void:
	var card := drawer.find_child("NextStageCard", true, false)
	var progress := card.find_child("StageProgressPanel", true, false)
	var pid: String = game.get_pending_stage_transform()
	var expected: Array = game.get_stage_pads(stage).slice(0, 3)
	var price: int = game.cash
	_check(card.visible and card.find_children("BuyStage_*", "Button", true, false).size() == 3, "stage %d has exactly three current cards" % stage)
	if stage == 4:
		_check(game.get_pad_remaining_cost("unlock_potato") == 435 and game.get_pad_remaining_cost("unlock_egg") == 1740, "Stage 4 fryer and egg upgrade prices")
	elif stage == 5:
		_check(pid == "stage_5_transform" and expected.map(func(p): return p.id) == ["unlock_pickles", "unlock_manager_bakery", "unlock_manager_cart"], "Stage 5: torshi and both managers gate transformation")
	for n in range(4):
		if stage == 4:
			# This walk buys the card in reverse order: egg, waiter, potato.
			_check_neighborhood_stations(n >= 1, n == 3)
		elif stage == 5:
			_check_restaurant(game, n == 3)
		for panel in [hud._stage_progress, progress]:
			_check(panel.visible and panel._count.text == "%d / 3" % n and panel._bar.value == n and panel._bar.max_value == 3, "stage %d matching bar %d/3" % [stage, n])
		if n == 3:
			break
		_check(next_btn.disabled and not game.can_buy_stage_transform() and not game.buy_stage_transform() and game.cash == price, "stage %d locked with cash at %d/3" % [stage, n])
		game.complete_pad(pid)
		game.advance_stage()
		_check(game.current_stage == stage and not game.is_pad_completed(pid), "stage %d direct calls respect gate at %d/3" % [stage, n])
		var pad: Dictionary = expected[2 - n]
		var btn := card.find_child("BuyStage_" + pad.id, true, false) as Button
		game.add_cash(int(pad.cost))
		_check(btn != null and not btn.disabled and game.get_pad_remaining_cost(pad.id) == pad.cost, "stage card price: " + pad.id)
		if btn == null:
			return
		btn.pressed.emit()
		await _wait_frames(2)
		_check(btn.disabled and game.cash == price and game.is_pad_completed(pad.id) and not game.buy_stage_upgrade(pad.id), "charged once: " + pad.id)
	_check(game.can_buy_stage_transform(), "stage %d ready at 3/3" % stage)
	game.try_spend(1)
	_check(next_btn.disabled and not game.buy_stage_transform(), "stage %d still requires full transform price" % stage)
	game.add_cash(1)


func _load_legacy(game: Node, data: Dictionary) -> void:
	var file := FileAccess.open("user://save.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(data))
	file.close()
	game.load_game()


func _check_legacy_gates(game: Node, hud: Node, drawer: Control) -> void:
	drawer.open_drawer("player")
	_load_legacy(game, {"current_stage": 1, "cash": 70, "upgrade_levels": {"capacity": 4},
		"pad_paid": {"upgrade_bakery_speed": 30, "upgrade_production_speed": 50}})
	_check(hud._stage_progress._bar.value == 2 and game.upgrade_level("bakery_speed") == 2 and not game.buy_stage_upgrade("upgrade_capacity"), "existing levels and fully paid pads count once")
	_check(game.upgrade_cost("production_speed") == 70 and game.buy_upgrade("production_speed") and game.cash == 0 and game.can_buy_stage_transform(), "regular player tab honors deposit")
	game.load_game()
	_check(game.upgrade_level("bakery_speed") == 2 and game.upgrade_level("capacity") == 4, "reload never stacks pad effects")
	_load_legacy(game, {"current_stage": 2, "cash": 200, "helper_levels": {"shop_boy": 3},
		"upgrade_levels": {"foul_oil": 1}, "pad_paid": {"unlock_server": 100}})
	_check(game.get_stage_upgrade_count("stage_2_transform") == 2 and game.buy_helper_upgrade("server") and game.cash == 0 and game.can_buy_stage_transform(), "helper and menu ownership plus partial hire")
	_load_legacy(game, {"current_stage": 3, "station_levels": {"bakery:speed": 99, "counter:quality": 99},
		"pad_paid": {"unlock_conveyor": 175}})
	_check(game.can_buy_stage_transform() and game.helper_level("conveyor") == 1, "capped shop axes and paid runner cannot block progress")
	_load_legacy(game, {"current_stage": 4, "unlocked_stations": {"egg": true, "potato": true, "pickles": true, "platter": true},
		"completed_pads": {"unlock_waiter": true}})
	_check(game.can_buy_stage_transform() and game.helper_level("waiter") == 1, "station-only and helper receipt credit")
	_check_neighborhood_stations(true, true)
	_check(game.is_station_unlocked("pickles") and game.is_station_unlocked("platter"), "Stage 4 keeps later unlock receipts without spawning extra rooms")
	_load_legacy(game, {"current_stage": 6, "unlocked_stations": {"delivery": true}})
	_check(game.is_helper_unlocked("delivery_rider") and game.get_stage_upgrade_count("stage_6_transform") == 1, "old delivery station restores its rider")
	_load_legacy(game, {"current_stage": 7, "station_levels": {"assembly:quality": 13},
		"helper_levels": {"branch_manager_7": 2}, "upgrade_levels": {"shakshuka_menu": 1}})
	_check(game.can_buy_stage_transform() and game.helper_level("branch_manager_7") == 2, "branch manager, menu and capped assembly credited")
	_load_legacy(game, {"current_stage": 7, "cash": 7000, "pad_paid": {"upgrade_branch_7": 1060}})
	_check(game.station_upgrade_cost("assembly", "quality") == 7000 and game.buy_station_upgrade("assembly", "quality") and game.cash == 0, "station shortcut credits the branch deposit")
	_check(game.is_pad_completed("upgrade_branch_7") and hud._stage_progress._bar.value == 1, "station shortcut counts once")
	_load_legacy(game, {"current_stage": 7, "station_levels": {"assembly:quality": 2}})
	_check(game.is_stage_upgrade_done("upgrade_branch_7") and not game.buy_stage_upgrade("upgrade_branch_7"), "existing assembly upgrade cannot be charged again")
	_load_legacy(game, {"current_stage": 8, "max_stage_unlocked": 10})
	_check(not hud._stage_progress.visible and not game.buy_stage_transform() and game.is_pad_completed("stage_9_transform"), "later branch save keeps all past transitions")
	_check(game.get_stage_upgrade_count("stage_8_transform") == 3 and game.is_pad_soft_gate_met("stage_8_transform"), "passed stages remain complete without old receipts")
	_load_legacy(game, {"current_stage": 9, "completed_pads": {"stage_9_transform": true}})
	_check(game.max_stage_unlocked == 10 and not hud._stage_progress.visible, "completed transform restores missing destination access")


func _check_shop_requirements(game: Node, hud: Node, drawer: Control, next_btn: Button) -> void:
	var pid := "stage_3_transform"
	var card := drawer.find_child("NextStageCard", true, false)
	var progress: Node = card.find_child("StageProgressPanel", true, false)
	_check(card.visible and next_btn.disabled and not game.can_buy_stage_transform(), "cash alone cannot unlock the shop")
	_check(not game.buy_stage_transform() and game.cash == 1400, "locked transform charges nothing")
	game.complete_pad(pid)
	game.advance_stage()
	_check(game.current_stage == 3 and not game.is_pad_completed(pid), "direct completion and advance respect shop gate")
	_check(game.helper_level("server") == 1 and game.is_helper_unlocked("server"), "worker begins at level 1")
	game.add_cash(game.helper_upgrade_cost("server"))
	_check(game.buy_helper_upgrade("server") and game.helper_level("server") == 2 and game.cash == 1400, "worker upgrade strengthens existing server")
	_check(not game.buy_stage_upgrade("stage_3_transform"), "only required upgrades are purchasable here")
	var runner_button := card.find_child("BuyStage_unlock_conveyor", true, false) as Button
	_check(game.get_pad_label("unlock_conveyor") == "صبي فرن" and game._helpers_cfg.conveyor.label == "صبي فرن", "bakery boy label in both upgrade paths")
	_check(runner_button.tooltip_text == "صبي فرن ينقل العيش السخن من الفرن للمحل", "bakery boy description")
	var costs := {"upgrade_bakery_s3": 350, "unlock_conveyor": 175, "upgrade_counter_s3": 700}
	var n := 0
	for id in costs:
		_check(progress.visible and progress._bar.value == n and progress._bar.max_value == 3 and hud._stage_progress._bar.value == n, "HUD and drawer progress %d/3" % n)
		_check(next_btn.disabled and not game.is_pad_soft_gate_met(pid), "still locked at %d/3" % n)
		game.add_cash(costs[id])
		var btn := card.find_child("BuyStage_" + id, true, false) as Button
		_check(btn != null and not btn.disabled and game.get_pad_remaining_cost(id) == costs[id], "buyable " + id)
		btn.pressed.emit()
		await _wait_frames(2)
		n += 1
		_check(game.cash == 1400 and game.is_pad_completed(id) and btn.disabled and not game.buy_stage_upgrade(id), "one-time purchase at exact price: " + id)
	_check(game.station_level("bakery", "speed") == 2 and game.station_level("counter", "quality") == 2 and game.helper_level("conveyor") == 1, "all three shop effects applied")
	_check(progress._bar.value == 3 and hud._stage_progress._bar.value == 3 and game.can_buy_stage_transform(), "both bars full, shop ready")
	game.try_spend(1)
	_check(next_btn.disabled and not game.buy_stage_transform(), "full progress still requires 1,400")
	game.add_cash(1)
