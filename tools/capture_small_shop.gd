extends SceneTree
## Off-desktop renderer capture. Use fresh app data: the drawer writes a save.

var _bakery_boy := OS.get_cmdline_user_args().has("--bakery-boy")
var _all_stages := OS.get_cmdline_user_args().has("--stage-progress")
var _bread_sync := OS.get_cmdline_user_args().has("--bread-sync")
var _taameya_counter := OS.get_cmdline_user_args().has("--taameya-counter")
var _restaurant := OS.get_cmdline_user_args().has("--restaurant")
var _neighborhood := _taameya_counter or OS.get_cmdline_user_args().has("--neighborhood")


func _initialize() -> void:
	_capture.call_deferred()


func _shot(label: String, frames: int) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var prefix := "t035" if _all_stages else ("t034" if _bakery_boy else "t033")
	if _bread_sync:
		prefix = "t036"
	if _neighborhood:
		prefix = "t039" if _taameya_counter else "t038"
	if _restaurant:
		prefix = "t040"
	var path := "res://logs/captures/%s_%s.png" % [prefix, label]
	var result := root.get_texture().get_image().save_png(path)
	print(path, ": ", error_string(result))


func _capture() -> void:
	if FileAccess.file_exists("user://save.json") or DisplayServer.get_name() == "headless":
		printerr("Requires an isolated save directory and a renderer.")
		quit(2)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://logs/captures"))
	var game := root.get_node("Game")
	var main := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var hud := main.get_node("UI")
	var drawer: Control = hud.get_upgrades_drawer()
	await process_frame
	if _restaurant:
		hud.close_all_modals()
		await _capture_restaurant(game, hud, drawer)
		return
	if _neighborhood:
		hud.close_all_modals()
		await _capture_neighborhood(game, hud, drawer)
		quit()
		return
	if _bread_sync:
		hud.close_all_modals()
		hud.visible = false
		await _capture_bread(game, main)
		quit()
		return
	if _all_stages:
		hud.close_all_modals()
		game.add_cash(1700)
		game.buy_stage_upgrade("upgrade_bakery_speed")
		await _shot("stage_01", 280)
		game.buy_stage_upgrade("upgrade_capacity")
		game.buy_stage_upgrade("upgrade_production_speed")
		game.buy_stage_transform()
		game.buy_stage_upgrade("unlock_shop_boy")
		await _shot("stage_02", 280)
		drawer.open_drawer("player")
		await _shot("upgrades_tab", 80)
		hud.close_all_modals()
		game.add_cash(6600)
		for stage in [2, 3]:
			for id in game.get_transform_requirements(game.get_stage_transform_pad_id(stage)):
				if not game.is_stage_upgrade_done(id):
					game.buy_stage_upgrade(id)
			game.buy_stage_transform()
		game.buy_stage_upgrade("unlock_potato")
		await _shot("stage_04", 362)
		quit()
		return
	game.debug_jump_to_stage(2, 3025)
	game.buy_upgrade("capacity")
	game.buy_upgrade("bakery_speed")
	for id in game.get_transform_requirements("stage_2_transform"):
		game.buy_stage_upgrade(id)
	hud.close_all_modals()
	if not _bakery_boy:
		await _shot("stage_02", 280)
	drawer.open_drawer("player")
	drawer.find_child("NextStageButton", true, false).pressed.emit()
	if _bakery_boy:
		for i in 280:
			await process_frame
	else:
		await _shot("transition", 164)
		await _shot("stage_03", 116)
	drawer.open_drawer("player")
	if _bakery_boy:
		await _shot("upgrades_tab", 80)
	drawer.find_child("BuyStage_unlock_conveyor", true, false).pressed.emit()
	if _bakery_boy:
		hud.close_all_modals()
		await _shot("stage_03_bakery_boy", 79)
		await _shot("stage_03_boy_return", 128)
	else:
		await _shot("upgrades_tab", 80)
	quit()


func _capture_neighborhood(game: Node, hud: Node, drawer: Control) -> void:
	# Use the normal transition: debug_jump_to_stage(4) already owns both unlocks.
	game.add_cash(11200)
	for stage in [1, 2, 3]:
		for id in game.get_transform_requirements(game.get_stage_transform_pad_id(stage)):
			if not game.is_stage_upgrade_done(id):
				game.buy_stage_upgrade(id)
		game.buy_stage_transform()
	var boy: Node = get_first_node_in_group("helpers").get_helper("bakery_boy")
	var loop := get_first_node_in_group("loop")
	var bakery: Node = loop.get_bakery()
	var cart: Node = loop.get_cooking()
	for i in 3:
		game.buy_upgrade("more_customers")
	# Work the counter during the transition so the dining room has guests.
	cart.deposit_taameya_from_helper(6)
	var player := get_first_node_in_group("player") as Node3D
	var layout := preload("res://scripts/world/stage_layouts.gd").get_layout(4)
	var customers: Node = loop.get_customer_manager()
	for i in 382:
		if i > 90 and i < 310:
			player.global_position = layout.counter_serve_spot
			var buyer: Node = customers.get_front_customer()
			if buyer != null and player.get_stack_count("sandwich") == 0:
				player.add_to_stack("sandwich", buyer.get_remaining_qty())
		elif i == 310:
			player.global_position = layout.player_spawn
		await process_frame
	while bakery.boost_from_manager():
		pass
	if not _taameya_counter:
		await _shot("stage_04_before", 1)
	drawer.open_drawer("player")
	drawer.find_child("BuyStage_unlock_potato", true, false).pressed.emit()
	for i in 60:
		await process_frame
	drawer.find_child("BuyStage_unlock_egg", true, false).pressed.emit()
	hud.close_all_modals()
	for i in 60:
		await process_frame
	# Allow one complete trip with an unblocked counter and a full oven.
	var prepared := false
	for i in 450:
		if not prepared and boy._returning and boy.get_carry_count() == 0:
			prepared = true
			cart._bread_buffer = 0
			cart._refresh_all_meshes()
			while bakery.boost_from_manager():
				pass
		if prepared and not boy._returning and boy.get_carry_count() > 0 and boy._elapsed >= 0.84:
			for loaf in 3:
				bakery.boost_from_manager()
			print("Stage 4: rack ", bakery.get_bread_count(), ", board ", boy.get_carry_count())
			await _shot("stage_04_taameya" if _taameya_counter else "stage_04_after", 1)
			return
		await physics_frame
	push_error("No loaded bakery trip")


func _capture_restaurant(game: Node, hud: Node, drawer: Control) -> void:
	game.add_cash(45000)
	for stage in range(1, 5):
		for id in game.get_transform_requirements(game.get_stage_transform_pad_id(stage)):
			if not game.is_stage_upgrade_done(id):
				game.buy_stage_upgrade(id)
		game.buy_stage_transform()
	if game.current_stage != 5 or game.is_station_unlocked("pickles"):
		quit(2)
		return
	var layout := preload("res://scripts/world/stage_layouts.gd").get_layout(5)
	var helpers := get_first_node_in_group("helpers")
	var loop := get_first_node_in_group("loop")
	var cart: Node = loop.get_cooking()
	var bakery: Node = loop.get_bakery()
	var customers: Node = loop.get_customer_manager()
	var player := get_first_node_in_group("player") as Node3D
	for i in 4:
		game.buy_upgrade("more_customers")
	for i in 6:
		if bakery.get_capacity() >= 12 or not game.buy_station_upgrade("bakery", "capacity"):
			break
	cart.deposit_taameya_from_helper(6)
	# Serve the first few orders to seat guests on the terrace.
	for i in 390:
		if i > 80 and i < 294:
			player.global_position = layout.counter_serve_spot
			var buyer: Node = customers.get_front_customer()
			if buyer != null and player.get_stack_count(buyer.get_ordered_item()) == 0:
				player.add_to_stack(buyer.get_ordered_item(), buyer.get_remaining_qty())
		elif i == 294:
			player.global_position = layout.player_spawn
		await process_frame
	while bakery.boost_from_manager():
		pass
	hud.visible = false
	await _shot("stage_05_before", 1)
	hud.visible = true
	drawer.open_drawer("player")
	for id in ["unlock_pickles", "unlock_manager_bakery", "unlock_manager_cart"]:
		drawer.find_child("BuyStage_" + id, true, false).pressed.emit()
		for i in 6:
			await process_frame
	hud.close_all_modals()
	hud.visible = false
	if not game.is_station_unlocked("pickles") or not helpers.get_helper("manager_bakery").is_active() or not helpers.get_helper("manager_cart").is_active():
		quit(2)
		return
	var boy: Node = helpers.get_helper("bakery_boy")
	var prepared := false
	for i in 480:
		if not prepared and boy._returning and boy.get_carry_count() == 0:
			prepared = true
			cart._bread_buffer = 0
			cart._refresh_all_meshes()
			while bakery.boost_from_manager():
				pass
		if prepared and not boy._returning and boy.get_carry_count() > 0 and boy._elapsed >= 0.60:
			while bakery.boost_from_manager():
				pass
			print("Stage 5: rack ", bakery.get_bread_count(), ", board ", boy.get_carry_count())
			await _shot("stage_05_after", 1)
			quit()
			return
		await physics_frame
	push_error("No loaded bakery trip")
	quit(2)


func _capture_bread(game: Node, main: Node) -> void:
	var camera := Camera3D.new()
	root.add_child(camera)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	var bakery: Node3D = get_first_node_in_group("loop").get_bakery()
	for stage in [3, 4]:
		main.process_mode = Node.PROCESS_MODE_INHERIT
		game.debug_jump_to_stage(stage, 1000)
		if stage == 3:
			game.buy_stage_upgrade("unlock_conveyor")
		var boy: Node3D = get_first_node_in_group("helpers").get_helper("bakery_boy")
		boy.set_physics_process(false)
		for i in 90:
			await process_frame
		# Freeze other production and advance real trips one physics tick at a time.
		main.process_mode = Node.PROCESS_MODE_DISABLED
		camera.make_current()
		var center := bakery.global_position + Vector3(0.7, 1.15, 0)
		camera.size = 6.9
		var view := Vector3(-1.45, 5, 7)
		if stage == 4:
			var cart: Node = get_first_node_in_group("loop").get_cooking()
			cart._bread_buffer = 0
			cart._refresh_all_meshes()
			center = boy.global_position.lerp(bakery.global_position, 0.5) + Vector3.UP
			camera.size = 6.0
			view = Vector3(0, 8, 6)
		camera.look_at_from_position(center + view, center)
		bakery.take_bread_for_helper(bakery.get_bread_count())
		if stage == 3:
			bakery.boost_from_manager()
			boy._physics_process(1.0 / 60.0)
		for amount in ([8, 3] if stage == 3 else [8]):
			game.bakery_capacity = 8
			bakery.take_bread_for_helper(bakery.get_bread_count())
			for i in amount:
				bakery.boost_from_manager()
			for tick in 360:
				if boy._returning and boy.get_carry_count() == 0 and boy._elapsed + 1.0 / 60.0 >= boy.WALK_TIME:
					break
				boy._physics_process(1.0 / 60.0)
			if stage == 3 and amount == 8:
				await _shot("before_pickup", 8)
			boy._physics_process(1.0 / 60.0)
			print("Stage ", stage, ": rack ", bakery.get_bread_count(), ", board ", boy.get_carry_count())
			if stage == 4:
				await _shot("indoor_after_pickup", 8)
			else:
				await _shot("after_pickup" if amount == 8 else "partial_or_return", 4)
