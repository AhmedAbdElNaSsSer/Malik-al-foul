extends SceneTree
## Off-desktop renderer capture. Use fresh app data: the drawer writes a save.

var _bakery_boy := OS.get_cmdline_user_args().has("--bakery-boy")
var _all_stages := OS.get_cmdline_user_args().has("--stage-progress")


func _initialize() -> void:
	_capture.call_deferred()


func _shot(label: String, frames: int) -> void:
	for i in frames:
		await process_frame
	await RenderingServer.frame_post_draw
	var prefix := "t035" if _all_stages else ("t034" if _bakery_boy else "t033")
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
