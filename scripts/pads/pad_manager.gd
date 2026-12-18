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


func _rebuild_pads(_stage_num: int) -> void:
	set_physics_process(false)
	# All upgrades and stage transforms are purchased in the Upgrades drawer; no ground pads are shown.
	for pad in _pad_pool:
		pad.visible = false
		pad.monitoring = false
		pad.monitorable = false
		pad.set_physics_process(false)
		pad.set_process(false)
		var chip_layer := pad.get_node_or_null("ChipLayer") as CanvasLayer
		if chip_layer != null:
			chip_layer.visible = false
		var chip_root := pad.get_node_or_null("ChipLayer/ChipRoot") as Control
		if chip_root != null:
			chip_root.visible = false


func _on_stage_changed(stage_number: int, _stage_name: String, _is_transformation: bool) -> void:
	_rebuild_pads(stage_number)
