extends SceneTree
## Captures one PNG per stage into logs/captures/ (not tracked in git).
## Run (needs a renderer, so not --headless):
##   godot --path . --script tools/capture_world.gd
## Optional env: CAPTURE_STAGES=1,4,7  CAPTURE_PREFIX=before  CAPTURE_FRAMES=40

var _main: Node = null
var _frame: int = 0
var _stages: Array[int] = []
var _idx: int = 0
var _wait: int = 0
var _prefix: String = "shot"
var _settle_frames: int = 40
var _phase: int = 0


func _initialize() -> void:
	var env_stages: String = OS.get_environment("CAPTURE_STAGES")
	if env_stages.is_empty():
		for i in range(1, 17):
			_stages.append(i)
	else:
		for part in env_stages.split(","):
			_stages.append(clampi(int(part), 1, 16))
	var p: String = OS.get_environment("CAPTURE_PREFIX")
	if not p.is_empty():
		_prefix = p
	var ff: String = OS.get_environment("CAPTURE_FRAMES")
	if not ff.is_empty():
		_settle_frames = maxi(10, int(ff))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://logs/captures"))
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)
	_wait = 50


func _close_open_modals() -> void:
	for n in get_nodes_in_group("ui_modal"):
		if n is CanvasItem and (n as CanvasItem).visible:
			if n.has_method("close_drawer"):
				n.call("close_drawer")
			elif n.has_method("close"):
				n.call("close")
			else:
				(n as CanvasItem).visible = false
	if _main != null:
		var hud: Node = _main.get_node_or_null("UI")
		if hud != null and hud.has_method("close_all_modals"):
			hud.call("close_all_modals")


func _shot(label: String) -> void:
	_close_open_modals()
	await process_frame
	_close_open_modals()
	await process_frame
	var img: Image = root.get_texture().get_image()
	var path: String = ProjectSettings.globalize_path("res://logs/captures/%s_%s.png" % [_prefix, label])
	img.save_png(path)
	print("SAVED ", path)


func _process(_d: float) -> bool:
	_frame += 1
	if _wait > 0:
		_wait -= 1
		return false
	if _idx >= _stages.size():
		return true
	var game: Node = root.get_node_or_null("/root/Game")
	var s: int = _stages[_idx]
	if _phase == 0:
		if game != null and game.has_method("debug_jump_to_stage") and int(game.call("get_stage_number")) != s:
			game.call("debug_jump_to_stage", s, 0)
		_close_open_modals()
		var pl_env: String = OS.get_environment("CAPTURE_PLAYER")
		if not pl_env.is_empty():
			var parts2: PackedStringArray = pl_env.split(",")
			var pl: Node3D = _main.get_node_or_null("Player") as Node3D
			if pl != null and parts2.size() >= 2:
				pl.global_position = Vector3(float(parts2[0]), 0.0, float(parts2[1]))
		var zoom_env: String = OS.get_environment("CAPTURE_ZOOM")
		if not zoom_env.is_empty():
			var rig: Node = _main.get_node_or_null("CameraRig")
			if rig != null and rig.has_method("set_zoom_factor"):
				rig.call("set_zoom_factor", float(zoom_env), true)
		_phase = 1
		_wait = _settle_frames
		return false
	if _phase == 1:
		_phase = 2
		_report_tris(s)
		_report_render_info()
		_report_projection()
		_shot("stage_%02d" % s)
		return false
	# phase 2: shot awaited; advance after a short delay
	_idx += 1
	_phase = 0
	_wait = 12
	return false


func _report_tris(s: int) -> void:
	var world: Node = _main.get_node_or_null("World")
	if world == null:
		return
	var art: Node = world.get_node_or_null("GeneratedArt")
	if art == null:
		print("TRIS stage=%d (no art)" % s)
		return
	var total: int = 0
	var parts: Array[String] = []
	for mesh_name in ["WorldMatteMesh", "WorldMetalMesh", "WorldGlassMesh"]:
		var mi: MeshInstance3D = art.get_node_or_null(mesh_name) as MeshInstance3D
		if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
			var tris: int = mi.mesh.surface_get_array_len(0) / 3
			total += tris
			parts.append("%s=%d" % [mesh_name.replace("World", "").replace("Mesh", ""), tris])
	print("TRIS stage=%d total=%d %s" % [s, total, " ".join(parts)])
	var mm_tris: int = 0
	for child in art.get_children():
		if child is MultiMeshInstance3D:
			var mmi := child as MultiMeshInstance3D
			if mmi.multimesh != null and mmi.multimesh.mesh != null:
				var m_tris: int = 2
				if mmi.multimesh.mesh is ArrayMesh and mmi.multimesh.mesh.get_surface_count() > 0:
					m_tris = mmi.multimesh.mesh.surface_get_array_len(0) / 3
				var inst_n: int = mmi.multimesh.visible_instance_count if mmi.multimesh.visible_instance_count >= 0 else mmi.multimesh.instance_count
				mm_tris += m_tris * inst_n
	print("TRIS_WITH_MM stage=%d static=%d mm=%d combined=%d" % [s, total, mm_tris, total + mm_tris])
	for mesh_name in ["WorldMatteMesh", "WorldMetalMesh", "WorldGlassMesh"]:
		var mi2: MeshInstance3D = art.get_node_or_null(mesh_name) as MeshInstance3D
		if mi2 != null:
			print("AABB %s %s" % [mesh_name, str(mi2.get_aabb())])


func _report_render_info() -> void:
	var rid: RID = root.get_viewport().get_viewport_rid()
	var prims: int = RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
	var draws: int = RenderingServer.viewport_get_render_info(rid, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("RENDER_INFO prims=%d draw_calls=%d viewport=%s" % [prims, draws, str(root.size)])


func _report_projection() -> void:
	var cam: Camera3D = null
	for c in _main.find_children("*", "Camera3D", true, false):
		if (c as Camera3D).current:
			cam = c as Camera3D
			break
	if cam == null:
		print("CAM none")
		return
	print("CAM pos=", cam.global_position, " size=", root.size)
	var pts: Array = [
		["player", Vector3(0, 0, 0)],
		["wall_front_c", Vector3(0.0, 0.6, 7.45)],
		["wall_front_r", Vector3(6.0, 0.6, 7.45)],
		["checker_r", Vector3(4.65, 0.0, 3.75)],
		["sidewalk_mid", Vector3(2.0, 0.0, 8.6)],
		["facade_base", Vector3(2.0, 0.0, 10.05)],
		["facade_top", Vector3(2.0, 5.0, 10.05)],
		["ground_0_0", Vector3(0, 0, 0)],
		["ground_0_6", Vector3(0, 0, 6)],
		["ground_0_8", Vector3(0, 0, 8)],
		["ground_0_10", Vector3(0, 0, 10)],
		["ground_0_12", Vector3(0, 0, 12)],
	]
	for e in pts:
		var sp: Vector2 = cam.unproject_position(e[1])
		print("PROJ %s world=%s -> (%.0f, %.0f)" % [e[0], str(e[1]), sp.x, sp.y])
