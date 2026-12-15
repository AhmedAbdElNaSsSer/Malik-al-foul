extends Node3D

## Manages the 4 UnlockPad instances for the currently active stage.
## Reconfigures pads and positions whenever Game.stage_changed fires.

const UNLOCK_PAD_SCENE := preload("res://scenes/pads/unlock_pad.tscn")
const StageLayoutsScript := preload("res://scripts/world/stage_layouts.gd")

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

	_collect_or_spawn_pool(4)
	Game.stage_changed.connect(_on_stage_changed)
	if Game.has_signal("game_loaded"):
		Game.game_loaded.connect(_on_game_state_reloaded)
	if Game.has_signal("game_reset"):
		Game.game_reset.connect(_on_game_state_reloaded)
	var start_stage: int = int(Game.call("get_stage_number")) if Game.has_method("get_stage_number") else Game.current_stage
	_rebuild_pads(start_stage)


func get_pads() -> Array[Area3D]:
	return _pad_pool


func _collect_or_spawn_pool(min_count: int = 4) -> void:
	if _pad_pool.is_empty():
		for child in get_children():
			if child is Area3D and child.has_method("reconfigure"):
				_pad_pool.append(child as Area3D)

	while _pad_pool.size() < min_count:
		var pad := UNLOCK_PAD_SCENE.instantiate() as Area3D
		pad.name = "StagePad_%d" % (_pad_pool.size() + 1)
		add_child(pad)
		_pad_pool.append(pad)


func _rebuild_pads(stage_num: int) -> void:
	var max_stages: int = int(Game.call("get_max_stage_count")) if Game.has_method("get_max_stage_count") else 16
	var s: int = clampi(stage_num, 1, maxi(1, max_stages))
	var stage_pads: Array = Game.get_stage_pads(s)
	var positions: Array = _get_pad_positions(s)
	if stage_pads.size() > _pad_pool.size():
		_collect_or_spawn_pool(stage_pads.size())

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
		pad.rotation = Vector3(0.0, deg_to_rad(8.0), 0.0)
		pad.visible = true
		pad.monitoring = true
		pad.call("reconfigure", pid)


func _get_pad_positions(stage_num: int) -> Array:
	var layout: Dictionary = StageLayoutsScript.get_layout(stage_num)
	var pos_var: Variant = layout.get("pad_positions", [])
	if pos_var is Array and (pos_var as Array).size() > 0:
		return pos_var as Array
	return FALLBACK_POSITIONS


func _on_stage_changed(stage_number: int, _stage_name: String, _is_transformation: bool) -> void:
	_rebuild_pads(stage_number)


func _on_game_state_reloaded() -> void:
	var s: int = int(Game.call("get_stage_number")) if Game.has_method("get_stage_number") else Game.current_stage
	_rebuild_pads(s)
