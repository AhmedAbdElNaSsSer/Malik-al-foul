extends SceneTree

## Captures offscreen screenshots of the import pipeline test scene and Stage 1 preview props:
## - logs/step1_props_test_scene.png
## - logs/step1_props_in_game.png
## Run offscreen:
##   godot --path . --position -4000,-4000 --resolution 540x960 --script tests/capture_step1_props.gd

const TEST_SCENE_PATH := "res://scenes/world/import_pipeline_test.tscn"
const MAIN_SCENE_PATH := "res://scenes/main.tscn"

var _test_node: Node = null
var _main_node: Node = null
var _step: int = 0
var _wait_frames: int = 0


func _initialize() -> void:
	var save_abs := ProjectSettings.globalize_path("user://save.json")
	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(save_abs)

	var packed := load(TEST_SCENE_PATH) as PackedScene
	_test_node = packed.instantiate()
	root.add_child(_test_node)
	_wait_frames = 6


func _process(_delta: float) -> bool:
	if _wait_frames > 0:
		_wait_frames -= 1
		return false

	match _step:
		0:
			var img1 := root.get_texture().get_image()
			var err1 := img1.save_png("res://logs/step1_props_test_scene.png")
			print("Saved logs/step1_props_test_scene.png err=%d size=%dx%d" % [err1, img1.get_width(), img1.get_height()])
			if _test_node != null:
				_test_node.queue_free()
				_test_node = null

			var game_node := root.get_node_or_null("/root/Game")
			if game_node != null and game_node.has_method("set_skip_main_menu"):
				game_node.call("set_skip_main_menu", true)

			var main_packed := load(MAIN_SCENE_PATH) as PackedScene
			_main_node = main_packed.instantiate()
			root.add_child(_main_node)
			_step = 1
			_wait_frames = 10
		1:
			# Nudge camera rig slightly toward the back-right sidewalk so the preview props are framed.
			var cam_rig := _main_node.get_node_or_null("CameraRig") as Node3D
			if cam_rig != null:
				cam_rig.global_position = Vector3(3.2, 0.0, -3.5)
			_step = 2
			_wait_frames = 6
		2:
			var img2 := root.get_texture().get_image()
			var err2 := img2.save_png("res://logs/step1_props_in_game.png")
			print("Saved logs/step1_props_in_game.png err=%d size=%dx%d" % [err2, img2.get_width(), img2.get_height()])
			quit(0)
			return true

	return false
