extends SceneTree

## Captures Round 3 verification screenshots in windowed mode (540x960):
## 1. D:/game/logs/r3_hud_progress.png       - Top HUD stage progress bar with partial progress
## 2. D:/game/logs/r3_missions.png           - Missions tab open in DailyGoalsDrawer
## 3. D:/game/logs/r3_ground_pad.png         - Ground upgrade pad with readable price/level chip
## 4. D:/game/logs/r3_ground_pad_locked.png  - Locked ground pad with lock icon & Arabic requirement text

var _main: Node = null
var _game: Node = null
var _cam_rig: Node = null
var _player: Node3D = null
var _pads: Node = null
var _hud: Node = null

var _step: int = 0
var _wait_frames: int = 0


func _initialize() -> void:
	var save_abs := ProjectSettings.globalize_path("user://save.json")
	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(save_abs)

	var game_node := root.get_node_or_null("Game")
	if game_node != null and game_node.has_method("set_skip_main_menu"):
		game_node.call("set_skip_main_menu", true)

	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	if _wait_frames > 0:
		_wait_frames -= 1
		return false

	match _step:
		0:
			_game = root.get_node_or_null("/root/Game")
			_cam_rig = _main.get_node_or_null("CameraRig")
			_player = _main.get_node_or_null("Player") as Node3D
			_pads = _main.get_node_or_null("Pads")
			_hud = _main.get_node_or_null("UI")
			_wait_frames = 15
			_step = 1
		1:
			# 1. r3_hud_progress.png — Stage 1 partial progress (not 0%, not 100%)
			_game.call("reset_save")
			_game.call("add_cash", 1500)
			_game.call("record_customer_served", "sandwich", 0)
			_game.call("complete_pad", "upgrade_bakery_speed")
			_game.call("buy_station_upgrade", "bakery", "speed")
			_game.call("buy_station_upgrade", "taameya", "speed")
			_player.global_position = Vector3(-0.4, 0.0, -1.6)
			if _cam_rig != null and _cam_rig.has_method("set_zoom_factor"):
				_cam_rig.call("set_zoom_factor", 1.0, true)
			_wait_frames = 25
			_step = 2
		2:
			_save_shot("r3_hud_progress.png")
			# 2. r3_missions.png — Open Missions tab with partial & completed missions
			_game.call("record_customer_served", "sandwich", 0)
			var dg_drawer: Control = _hud.call("get_daily_goals_drawer") as Control
			if dg_drawer != null:
				dg_drawer.call("open_drawer", "missions")
			_wait_frames = 15
			_step = 3
		3:
			_save_shot("r3_missions.png")
			if _hud != null and _hud.has_method("close_all_modals"):
				_hud.call("close_all_modals")
			# 3. r3_ground_pad.png — Ground upgrade pad with readable price/level chip
			_game.call("reset_save")
			_game.call("add_cash", 500)
			var cap_pad: Area3D = _pads.call("find_upgrade_pad_for", "upgrade", "capacity", "", true) as Area3D
			if cap_pad != null:
				_player.global_position = cap_pad.global_position + Vector3(1.15, 0.0, 0.25)
			if _cam_rig != null and _cam_rig.has_method("set_zoom_factor"):
				_cam_rig.call("set_zoom_factor", 0.85, true)
			_wait_frames = 25
			_step = 4
		4:
			_save_shot("r3_ground_pad.png")
			# 4. r3_ground_pad_locked.png — Locked ground pad with lock icon & Arabic requirement text
			_game.call("reset_save")
			_game.call("add_cash", 1000)
			var t_pad: Area3D = null
			for p in _pads.call("get_pads"):
				if p is Area3D and str(p.get("pad_id")) == "stage_1_transform":
					t_pad = p as Area3D
					break
			# Also focus locked level-gated entry on nearby player pad if visible
			_pads.call("find_upgrade_pad_for", "upgrade", "speed", "", true)
			if t_pad != null:
				_player.global_position = t_pad.global_position + Vector3(0.0, 0.0, -1.9)
			if _cam_rig != null and _cam_rig.has_method("set_zoom_factor"):
				_cam_rig.call("set_zoom_factor", 0.90, true)
			_wait_frames = 25
			_step = 5
		5:
			_save_shot("r3_ground_pad_locked.png")
			print("R3_SCREENSHOTS_ALL_4_CAPTURED")
			return true
	return false


func _save_shot(filename: String) -> void:
	DirAccess.make_dir_recursive_absolute("D:/game/logs")
	var path := "D:/game/logs/" + filename
	var img := root.get_texture().get_image()
	if img != null:
		var err := img.save_png(path)
		print("SHOT %s err=%d size=%dx%d" % [filename, err, img.get_width(), img.get_height()])
	else:
		print("SHOT_ERR %s null_image" % filename)
