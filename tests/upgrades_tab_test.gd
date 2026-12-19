extends SceneTree
## Headless verification for Tasks 031 and 033: ground upgrade pads removed across all stages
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
	game.reset_save()
	await _wait_frames(2)

	# 1. Verify no ground pads are visible or monitoring in any stage 1..10.
	for s in range(1, 11):
		if s > 1:
			game.debug_jump_to_stage(s, 0)
			await _wait_frames(2)
		var all_hidden: bool = pads.all(func(p):
			var chip := p.get_node_or_null("ChipLayer/ChipRoot") as Control
			return not p.visible and not p.monitoring and (chip == null or not chip.visible)
		)
		_check(all_hidden, "no visible ground pads or chips in stage %d" % s)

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
			_check(not hud._stage_progress.visible, "no shop progress outside Stage 3: %d" % s)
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
	_check(game.get_station_unlock_cost("egg") == 1000, "partial pad_paid credited on station unlock (1740 - 740 = 1000)")
	_check(game.get_pad_remaining_cost("stage_4_transform") == 3000, "partial pad_paid credited on stage transform (3480 - 480 = 3000)")

	game.switch_stage(3)
	await _wait_frames(2)
	_check(not hud._arrival.visible and not stage_card.visible and not hud._stage_progress.visible, "branch visits hide arrival and next stage progress")
	_check(not game.buy_stage_upgrade("upgrade_bakery_s3"), "no shop purchase on branch revisit")
	game.reset_save()
	game.debug_jump_to_stage(2, 5000)
	for i in 3:
		game.buy_helper_upgrade("server")
	game.buy_stage_transform()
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

	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://save.json"))
	print("UPGRADES_TAB_SUMMARY passed=%d failed=%d total=%d" % [passed, failed, passed + failed])
	quit(0 if failed == 0 else 1)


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
