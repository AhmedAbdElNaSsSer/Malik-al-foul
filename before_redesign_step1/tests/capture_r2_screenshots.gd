extends SceneTree

## Captures all 10 required Round 2 screenshots in windowed mode (540x960)
## so every new feature and UI screen can be visually inspected.

var _main: Node = null
var _game: Node = null
var _world: Node = null
var _cam_rig: Node = null
var _player: Node3D = null
var _loop: Node = null
var _helpers: Node = null
var _hud: Node = null

var _step: int = 0
var _wait_frames: int = 0


func _initialize() -> void:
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
			_world = _main.get_node_or_null("World")
			_cam_rig = _main.get_node_or_null("CameraRig")
			_player = _main.get_node_or_null("Player") as Node3D
			_loop = _main.get_node_or_null("Loop")
			_helpers = _main.get_node_or_null("Helpers")
			_hud = _main.get_node_or_null("UI")
			_wait_frames = 25
			_step = 1
		1:
			# 1. r2_stage_01.png
			_save_shot("r2_stage_01.png")
			# Prepare cook behind cart on Stage 3 (open indoor counter without low awning)
			_game.call("debug_jump_to_stage", 3, 25000)
			_game.call("buy_helper_upgrade", "cook")
			var cooking: Node = _loop.call("get_cooking")
			cooking.call("deposit_bread_from_helper", 5)
			cooking.call("deposit_taameya_from_helper", 5)
			_player.global_position = Vector3(-2.4, 0.0, -3.5)
			_cam_rig.call("set_zoom_factor", 0.72, true)
			_wait_frames = 40
			_step = 2
		2:
			# 2. r2_cook_behind_cart.png
			_save_shot("r2_cook_behind_cart.png")
			# Prepare waiting area shot (multiple customers with varied patience bars)
			_cam_rig.call("set_zoom_factor", 0.85, true)
			_player.global_position = Vector3(0.6, 0.0, -2.5)
			_game.call("debug_jump_to_stage", 3, 20000)
			_game.call("buy_upgrade", "more_customers")
			_game.call("buy_upgrade", "more_customers")
			_game.call("buy_helper_upgrade", "tea_boy")
			_wait_frames = 85
			_step = 3
		3:
			# Set varied patience levels on waiting customers so green/yellow/red bars are clear
			var cm: Node = _loop.call("get_customer_manager")
			var waiting: Array = cm.call("get_waiting_customers")
			for i in range(waiting.size()):
				var c: Node = waiting[i]
				if i == 0:
					c.call("set_patience_remaining", 10.0) # yellow/orange
				elif i == 1:
					c.call("set_patience_remaining", 22.0) # green
				else:
					c.call("set_patience_remaining", 5.0) # red
			_wait_frames = 12
			_step = 4
		4:
			# 3. r2_waiting_area.png
			_save_shot("r2_waiting_area.png")
			# Trigger angry leave comment on front waiting customer
			var cm: Node = _loop.call("get_customer_manager")
			var fc: Node = cm.call("get_front_customer")
			if fc == null:
				var waiting: Array = cm.call("get_waiting_customers")
				if waiting.size() > 0:
					fc = waiting[0]
			if fc != null:
				fc.call("set_patience_remaining", 0.05)
				_player.global_position = Vector3(fc.global_position.x - 1.5, 0.0, fc.global_position.z + 1.0)
			_wait_frames = 18
			_step = 5
		5:
			# 4. r2_angry_comment.png
			_save_shot("r2_angry_comment.png")
			# Prepare Stage 5 shot
			_game.call("debug_jump_to_stage", 5, 1000000)
			_game.call("buy_helper_upgrade", "shop_boy")
			_game.call("buy_helper_upgrade", "server")
			_game.call("buy_helper_upgrade", "waiter")
			_game.call("buy_helper_upgrade", "cleaner")
			_game.call("buy_helper_upgrade", "fryer_chef")
			_cam_rig.call("set_zoom_factor", 1.0, true)
			_wait_frames = 40
			_step = 6
		6:
			# 5. r2_stage_05.png
			_save_shot("r2_stage_05.png")
			# Prepare conveyors shot on Stage 6 with ALL 6 machines unlocked + conveyor Lv 3
			_game.call("debug_jump_to_stage", 6, 50000000)
			for _i in range(3):
				_game.call("buy_helper_upgrade", "conveyor")
			_player.global_position = Vector3(-2.5, 0.0, -3.5)
			_cam_rig.call("set_zoom_factor", 1.18, true)
			_wait_frames = 55
			_step = 7
		7:
			# 6. r2_conveyors.png
			_save_shot("r2_conveyors.png")
			# Prepare Stage 10 flagship shot
			_game.call("debug_jump_to_stage", 10, 500000000)
			_game.set("decor_tokens", 50)
			for d_id in ["lights", "plants", "banners", "lanterns"]:
				_game.call("buy_decor", 10, d_id)
			_game.call("buy_helper_upgrade", "cashier")
			_game.call("buy_helper_upgrade", "delivery_rider")
			_game.call("buy_helper_upgrade", "branch_manager_10")
			_cam_rig.call("set_zoom_factor", 1.05, true)
			_wait_frames = 45
			_step = 8
		8:
			# 7. r2_stage_10.png
			_save_shot("r2_stage_10.png")
			# Open Upgrades Drawer showing sub-upgrades & level gating (jump back to stage 3? No, keep stage 3 so level gating + sub-upgrades both show!)
			_game.call("reset_save")
			_game.call("debug_jump_to_stage", 3, 10000)
			_wait_frames = 15
			_step = 9
		9:
			if _hud.has_method("get_upgrades_drawer"):
				var up_drawer: Control = _hud.call("get_upgrades_drawer")
				if up_drawer != null:
					up_drawer.call("open_drawer", "player")
			_wait_frames = 12
			_step = 10
		10:
			# Scroll cleanly so tool_power + foul_oil sub-upgrades & locked indicators are visible
			if _hud.has_method("get_upgrades_drawer"):
				var up_drawer_node: Node = _hud.call("get_upgrades_drawer")
				if up_drawer_node != null:
					var scroll: Node = up_drawer_node.find_child("UpgradesScroll", true, false)
					if scroll != null and scroll.has_method("set_scroll_y"):
						scroll.call("set_scroll_y", 720.0)
			_wait_frames = 10
			_step = 11
		11:
			# 8. r2_upgrades_drawer.png
			_save_shot("r2_upgrades_drawer.png")
			_hud.call("close_all_modals")
			# Open Character / Wardrobe Screen
			_game.call("set_player_name", "المعلم أحمد")
			_game.call("set_player_character", "chef")
			_game.call("set_player_outfit", "royal")
			var char_drawer: Control = _hud.call("get_character_drawer")
			char_drawer.call("open_drawer")
			_wait_frames = 12
			_step = 12
		12:
			# 9. r2_character_screen.png
			_save_shot("r2_character_screen.png")
			_hud.call("close_all_modals")
			# Open Branch Map & Prestige Screen at Stage 10 with lifetime earnings >= 50M
			_game.call("debug_jump_to_stage", 10, 50000000)
			var br_drawer: Control = _hud.call("get_branch_map_drawer")
			br_drawer.call("open_drawer")
			_wait_frames = 15
			_step = 13
		13:
			# 10. r2_prestige.png
			_save_shot("r2_prestige.png")
			print("SCREENSHOTS_ALL_10_CAPTURED")
			return true
	return false


func _save_shot(filename: String) -> void:
	var path := "D:/game/logs/" + filename
	var img := root.get_texture().get_image()
	if img != null:
		var err := img.save_png(path)
		print("SHOT %s err=%d size=%dx%d" % [filename, err, img.get_width(), img.get_height()])
	else:
		print("SHOT_ERR %s null_image" % filename)
