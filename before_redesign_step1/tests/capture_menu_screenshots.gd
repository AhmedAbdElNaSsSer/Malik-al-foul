extends SceneTree

## Captures all 6 required Main Menu & Pause Sheet screenshots at 540x960:
##   1. D:\game\logs\r2_main_menu_nosave.png
##   2. D:\game\logs\r2_main_menu_save.png
##   3. D:\game\logs\r2_main_menu_confirm.png
##   4. D:\game\logs\r2_credits.png
##   5. D:\game\logs\r2_hud_menu_button.png
##   6. D:\game\logs\r2_pause_sheet.png

const SAVE_PATH := "user://save.json"
const SAVE_BAK_PATH := "user://save.bak.json"

var _main: Node = null
var _game: Node = null
var _hud: CanvasLayer = null
var _main_menu: Control = null
var _pause_sheet: Control = null
var _credits: Control = null

var _step: int = 0
var _wait_frames: int = 0


func _initialize() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if FileAccess.file_exists(SAVE_BAK_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BAK_PATH))

	_game = root.get_node_or_null("Game")
	if _game != null:
		_game.call("set_skip_main_menu", false)
		_game.call("reset_save")

	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)


func _save_shot(filename: String) -> void:
	var img: Image = root.get_texture().get_image()
	if img != null:
		var out_path := "D:/game/logs/" + filename
		var err := img.save_png(out_path)
		print("SCREENSHOT %s err=%d size=%dx%d" % [out_path, err, img.get_width(), img.get_height()])


func _process(_delta: float) -> bool:
	if _wait_frames > 0:
		_wait_frames -= 1
		return false

	match _step:
		0:
			_hud = _main.get_node_or_null("UI") as CanvasLayer
			_main_menu = _hud.call("get_main_menu") as Control
			_pause_sheet = _hud.call("get_pause_sheet") as Control
			_credits = _hud.call("get_credits_overlay") as Control
			_wait_frames = 18
			_step = 1
		1:
			# 1. r2_main_menu_nosave.png (only لعبة جديدة)
			_save_shot("r2_main_menu_nosave.png")
			# Create a realistic Stage 6 save with 48,300 coins so main menu shows كمل + لعبة جديدة
			_game.call("debug_jump_to_stage", 6, 48300)
			_game.call("save_game")
			_game.call("debug_jump_to_stage", 1, 0)
			_main_menu.call("open_menu")
			_wait_frames = 12
			_step = 2
		2:
			# 2. r2_main_menu_save.png (كمل + لعبة جديدة + save summary)
			_save_shot("r2_main_menu_save.png")
			# Open confirm dialog via New Game button
			var new_btn: Button = _main_menu.call("get_new_game_button") as Button
			new_btn.emit_signal("pressed")
			_wait_frames = 8
			_step = 3
		3:
			# 3. r2_main_menu_confirm.png (متأكد؟ هتبدأ من الأول)
			_save_shot("r2_main_menu_confirm.png")
			# Close confirm and open Credits
			var cancel_btn: Button = _main_menu.call("get_confirm_cancel_button") as Button
			cancel_btn.emit_signal("pressed")
			_hud.call("open_credits")
			_wait_frames = 8
			_step = 4
		4:
			# 4. r2_credits.png
			_save_shot("r2_credits.png")
			# Close credits and press Continue to enter gameplay (shows HUD with ☰ MenuButton)
			_credits.call("close_credits")
			var cont_btn: Button = _main_menu.call("get_continue_button") as Button
			cont_btn.emit_signal("pressed")
			_wait_frames = 20
			_step = 5
		5:
			# 5. r2_hud_menu_button.png (gameplay HUD with ☰ menu button)
			_save_shot("r2_hud_menu_button.png")
			# Open Pause Sheet via ☰ button
			var menu_btn: Button = _hud.call("get_menu_button") as Button
			menu_btn.emit_signal("pressed")
			_wait_frames = 8
			_step = 6
		6:
			# 6. r2_pause_sheet.png
			_save_shot("r2_pause_sheet.png")
			# Clean up temporary save
			if FileAccess.file_exists(SAVE_PATH):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
			if FileAccess.file_exists(SAVE_BAK_PATH):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_BAK_PATH))
			quit(0)
			return true

	return false
