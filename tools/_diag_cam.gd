extends SceneTree
## TEMPORARY diagnostic (deleted before commit): prints camera rig state for stage 1.

var _main: Node = null
var _frames: int = 0


func _initialize() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)


func _process(_d: float) -> bool:
	_frames += 1
	if _frames < 240:
		return false
	var game: Node = root.get_node_or_null("/root/Game")
	print("game stage=", game.call("get_stage_number") if game != null else "?")
	var rig: Node = _main.get_node_or_null("CameraRig")
	if rig != null:
		for prop in ["_use_ortho", "_base_ortho_size", "_base_distance", "_current_zoom", "_target_zoom", "target_bias_xz", "clamp_min_xz", "clamp_max_xz", "elevation_deg", "azimuth_deg", "distance"]:
			var v: Variant = rig.get(prop)
			print("RIG ", prop, "=", v)
		print("RIG pos=", rig.global_position)
	var cam: Camera3D = _main.get_node_or_null("CameraRig/Camera3D") as Camera3D
	if cam != null:
		print("CAM proj=", cam.projection, " size=", cam.size, " fov=", cam.fov, " near=", cam.near, " far=", cam.far)
		print("CAM global_pos=", cam.global_position)
		for pt in [Vector3(0, 0, 0), Vector3(6, 0, 0), Vector3(0, 0, 6), Vector3(-2.55, 0, -2.9), Vector3(4.35, 0, 3.65), Vector3(-4.35, 0, 3.65), Vector3(0, 12, -3.5), Vector3(3.8, 0, 5.75)]:
			var sp: Vector2 = cam.unproject_position(pt)
			print("PROJ ", pt, " -> (", sp.x, ", ", sp.y, ")")
	return true
