extends Node3D

## Manages the 4 UnlockPad instances for the currently active stage.
## Reconfigures pads and positions whenever Game.stage_changed fires.

const UNLOCK_PAD_SCENE := preload("res://scenes/pads/unlock_pad.tscn")
const STAGE_LAYOUTS_PATH := "res://scripts/world/stage_layouts.gd"

const FALLBACK_POSITIONS: Array[Vector3] = [
	Vector3(-3.3, 0.0, 1.2),
	Vector3(-0.4, 0.0, 2.2),
	Vector3(2.5, 0.0, 1.2),
	Vector3(-0.4, 0.0, 4.2),
]

var _pad_pool: Array[Area3D] = []


func _ready() -> void:
	if not is_in_group("pad_manager"):
		add_to_group("pad_manager")

	_collect_or_spawn_pool()
	Game.stage_changed.connect(_on_stage_changed)
	Game.pad_completed.connect(_on_pad_completed)
	_rebuild_pads(Game.current_stage)


func get_pads() -> Array[Area3D]:
	return _pad_pool


func _collect_or_spawn_pool() -> void:
	_pad_pool.clear()
	for child in get_children():
		if child is Area3D and child.has_method("reconfigure"):
			_pad_pool.append(child as Area3D)

	while _pad_pool.size() < 4:
		var pad := UNLOCK_PAD_SCENE.instantiate() as Area3D
		pad.name = "StagePad_%d" % (_pad_pool.size() + 1)
		add_child(pad)
		_pad_pool.append(pad)


func _rebuild_pads(stage_num: int) -> void:
	set_physics_process(false)
	var stage_pads: Array = Game.get_stage_pads(stage_num)
	var positions: Array = _get_pad_positions(stage_num)

	for i in range(_pad_pool.size()):
		var pad: Area3D = _pad_pool[i]
		if i >= stage_pads.size():
			pad.visible = false
			pad.monitoring = false
			continue

		var p_cfg: Dictionary = stage_pads[i] as Dictionary
		var pid: String = str(p_cfg.get("id", ""))
		var pos: Vector3 = FALLBACK_POSITIONS[mini(i, FALLBACK_POSITIONS.size() - 1)]
		if i < positions.size() and positions[i] is Vector3:
			pos = positions[i] as Vector3

		pad.position = pos
		pad.rotation = Vector3.ZERO if stage_num == 1 else Vector3(0.0, deg_to_rad(8.0), 0.0)
		pad.scale = Vector3(0.72, 1.0, 0.72) if stage_num == 1 else Vector3.ONE
		pad.visible = true
		pad.monitoring = true
		pad.call("reconfigure", pid)
	if stage_num == 1:
		_refresh_insets()


func _on_pad_completed(_id: String) -> void:
	if Game.current_stage == 1:
		_refresh_insets.call_deferred()


func _refresh_insets() -> void:
	if Game.current_stage != 1:
		return
	# Bakery and taameya each stay on their own sidewalk pad.
	_pad_pool[0].visible = true
	_pad_pool[2].visible = true
	# Capacity and the stage transform still share the right curb diamond.
	var first := _pad_pool[1]
	var next := _pad_pool[3]
	var player := get_tree().get_first_node_in_group("player") as Node3D
	var waiting := false
	if not first.visible or not first.call("is_unlocked"):
		next.visible = not first.visible
	else:
		# Never charge the transform while still standing on capacity.
		var radius := float(first.get("interact_radius")) + 0.1
		first.visible = player != null and player.global_position.distance_to(first.global_position) <= radius
		next.visible = not first.visible
		waiting = first.visible
	set_physics_process(waiting)


func _physics_process(_delta: float) -> void:
	_refresh_insets()


func _get_pad_positions(stage_num: int) -> Array:
	if ResourceLoader.exists(STAGE_LAYOUTS_PATH):
		var layouts_script: Variant = load(STAGE_LAYOUTS_PATH)
		if layouts_script != null and layouts_script is GDScript:
			var layout_var: Variant = (layouts_script as GDScript).call("get_layout", stage_num)
			if layout_var is Dictionary:
				var layout: Dictionary = layout_var
				var pos_var: Variant = layout.get("pad_positions", [])
				if pos_var is Array and (pos_var as Array).size() > 0:
					return pos_var as Array
	return FALLBACK_POSITIONS


func _on_stage_changed(stage_number: int, _stage_name: String, _is_transformation: bool) -> void:
	_rebuild_pads(stage_number)
