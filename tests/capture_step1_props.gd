extends SceneTree

## Headless verification & screenshot capture helper for the import pipeline test scene
## and Stage 1 preview props:
## - logs/step1_props_test_scene.png
## - logs/step1_props_in_game.png
## - logs/step1_arrow_pad.png (only when GuideArrow is on step "upgrade_pad")
## Run headless:
##   godot --headless --path . --script tests/capture_step1_props.gd

const TEST_SCENE_PATH := "res://scenes/world/import_pipeline_test.tscn"
const MAIN_SCENE_PATH := "res://scenes/main.tscn"

var _test_node: Node = null
var _main_node: Node = null
var _step: int = 0
var _wait_frames: int = 0
var _can_render: bool = false


func _initialize() -> void:
	var save_abs := ProjectSettings.globalize_path("user://save.json")
	if FileAccess.file_exists("user://save.json"):
		DirAccess.remove_absolute(save_abs)

	_can_render = DisplayServer.get_name() != "headless"
	if not _can_render:
		print("Headless dummy renderer active: viewport texture capture is unavailable; skipping PNG screenshots.")

	var packed := load(TEST_SCENE_PATH) as PackedScene
	_test_node = packed.instantiate()
	root.add_child(_test_node)
	_wait_frames = 6


func _try_save_viewport(vp: Viewport, out_path: String) -> void:
	if not _can_render or vp == null:
		return
	var tex := vp.get_texture()
	if tex == null:
		return
	var img := tex.get_image()
	if img == null or img.is_empty():
		return
	var err := img.save_png(out_path)
	print("Saved %s err=%d size=%dx%d" % [out_path.trim_prefix("res://"), err, img.get_width(), img.get_height()])


func _process(_delta: float) -> bool:
	if _wait_frames > 0:
		_wait_frames -= 1
		return false

	match _step:
		0:
			_try_save_viewport(root, "res://logs/step1_props_test_scene.png")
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
			_wait_frames = 12
		1:
			var preview_mmi := _main_node.find_child("Stage1CrateTomatoesMultiMesh", true, false) as MultiMeshInstance3D
			if preview_mmi != null and preview_mmi.multimesh != null and preview_mmi.multimesh.mesh != null:
				var mat := preview_mmi.multimesh.mesh.surface_get_material(0)
				print("Stage1CrateTomatoesMultiMesh surface_0_mat=%s" % [mat.resource_path if mat != null else "null"])
			_try_save_viewport(root, "res://logs/step1_props_in_game.png")

			var game_node := root.get_node_or_null("/root/Game")
			if game_node != null and game_node.has_method("add_cash"):
				game_node.call("add_cash", 500.0)
			_step = 2
			_wait_frames = 25
		2:
			var loop_node := _main_node.get_node_or_null("Loop")
			var arrow := loop_node.get_node_or_null("GuideArrow") if loop_node != null else null
			var arrow_step := ""
			if arrow != null and arrow.has_method("get_current_step"):
				arrow_step = str(arrow.call("get_current_step"))
				print("GuideArrow step=%s pos=%s" % [arrow_step, str(arrow.global_position)])
			else:
				print("GuideArrow not found or missing get_current_step")
			if arrow_step == "upgrade_pad":
				_try_save_viewport(root, "res://logs/step1_arrow_pad.png")
			quit(0)
			return true

	return false
