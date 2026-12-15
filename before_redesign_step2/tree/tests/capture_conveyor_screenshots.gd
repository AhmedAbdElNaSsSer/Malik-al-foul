extends SceneTree

## Captures verification screenshots for purchasable per-machine conveyor upgrades:
## 1. D:\game\logs\r2_conveyor_locked.png — Stage 1 with UpgradesDrawer open on Stations tab showing locked conveyor card ("يفتح في لفل 3") and NO belt behind machines.
## 2. D:\game\logs\r2_conveyor_bought.png — Stage 3 after buying conveyor_bakery & conveyor_taameya with belts clearly visible carrying items behind machines.

const MAIN_SCENE_PATH := "res://scenes/main.tscn"


func _initialize() -> void:
	_run()


func _wait_frames(n: int) -> void:
	for _i in range(n):
		await process_frame


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = root.get_texture().get_image()
	var err: int = img.save_png(path)
	print("SHOT %s err=%d size=%dx%d" % [path, err, img.get_width(), img.get_height()])


func _run() -> void:
	await process_frame
	var game := root.get_node_or_null("Game")
	if game != null:
		game.call("set_skip_main_menu", true)
		game.call("reset_save")

	var main := (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	root.add_child(main)
	await _wait_frames(10)

	var ui := main.get_node_or_null("UI")
	var drawer: Control = ui.call("get_upgrades_drawer") as Control if ui != null and ui.has_method("get_upgrades_drawer") else null
	var helpers := main.get_node_or_null("Helpers")
	var loop_node := main.get_node_or_null("Loop")
	var conv: Node3D = helpers.call("get_helper", "conveyor") as Node3D

	# Shot 1: Stage 1, ground-pad / upgrades drawer state showing locked conveyor ("يفتح في لفل 3")
	# and zero belts visible in background
	if drawer != null:
		drawer.call("open_drawer", "stations")
	await _wait_frames(8)
	print("LOCKED_STATE conv_vis=%s active_lanes=%d" % [str(conv.visible), int(conv.call("get_active_lane_count"))])
	await _capture("D:/game/logs/r2_conveyor_locked.png")

	# Shot 2: Stage 3 after buying conveyor_bakery & conveyor_taameya -> belts visible and carrying bread/taameya
	if drawer != null:
		drawer.call("close_drawer")
	game.call("debug_jump_to_stage", 3, 250000)
	game.call("buy_station_upgrade", "bakery", "speed")
	game.call("buy_station_upgrade", "taameya", "speed")
	game.call("buy_conveyor_upgrade", "conveyor_bakery")
	game.call("buy_conveyor_upgrade", "conveyor_taameya")
	game.call("buy_helper_upgrade", "conveyor")
	var bakery: Node = loop_node.call("get_bakery")
	if bakery != null:
		for _i in range(4):
			bakery.call("boost_from_manager")
	for _i in range(55):
		await physics_frame
	await _wait_frames(4)
	print("BOUGHT_STATE conv_vis=%s active_lanes=%d in_flight_bread=%d in_flight_taameya=%d" % [
		str(conv.visible),
		int(conv.call("get_active_lane_count")),
		int(conv.call("get_in_flight_bread_count")),
		int(conv.call("get_in_flight_taameya_count")),
	])
	await _capture("D:/game/logs/r2_conveyor_bought.png")

	quit(0)
