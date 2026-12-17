extends Node3D

## Manages the 4 Stage UnlockPads AND the pooled Ground Upgrade Pads for the active stage.
## Only core clusters from Game.get_ground_pad_clusters() (bakery, taameya, cart) are placed on
## ground pads; all other upgrade clusters are bought in the Upgrades drawer.

const UNLOCK_PAD_SCENE := preload("res://scenes/pads/unlock_pad.tscn")
const StageLayoutsScript := preload("res://scripts/world/stage_layouts.gd")

const FALLBACK_POSITIONS: Array[Vector3] = [
	Vector3(-3.3, 0.0, 1.2),
	Vector3(-0.4, 0.0, 2.2),
	Vector3(2.5, 0.0, 1.2),
	Vector3(-0.4, 0.0, 4.2),
]

const DEFAULT_GROUND_CLUSTERS: Array[String] = [
	"bakery",
	"taameya",
	"cart",
]

var _pad_pool: Array[Area3D] = []
var _upgrade_pad_pool: Array[Area3D] = []
var _upgrade_pads_by_cluster: Dictionary = {}


func _ready() -> void:
	if not is_in_group("pad_manager"):
		add_to_group("pad_manager")

	_collect_or_spawn_pool(4)
	var ground_clusters: Array[String] = _get_ground_clusters()
	_ensure_upgrade_pad_pool(ground_clusters.size())
	Game.stage_changed.connect(_on_stage_changed)
	if Game.has_signal("game_loaded"):
		Game.game_loaded.connect(_on_game_state_reloaded)
	if Game.has_signal("game_reset"):
		Game.game_reset.connect(_on_game_state_reloaded)
	Game.prestige_completed.connect(_on_prestige_completed)
	var start_stage: int = int(Game.call("get_stage_number")) if Game.has_method("get_stage_number") else Game.current_stage
	_rebuild_pads(start_stage)


func _get_ground_clusters() -> Array[String]:
	if Game.has_method("get_ground_pad_clusters"):
		var raw: Variant = Game.call("get_ground_pad_clusters")
		if raw is Array and not (raw as Array).is_empty():
			var out: Array[String] = []
			for c_var in (raw as Array):
				var cs: String = str(c_var)
				if not cs.is_empty():
					out.append(cs)
			if not out.is_empty():
				return out
	return DEFAULT_GROUND_CLUSTERS.duplicate()


func get_pads() -> Array[Area3D]:
	return _pad_pool


func get_upgrade_pads() -> Array[Area3D]:
	return _upgrade_pad_pool


func get_all_pads() -> Array[Area3D]:
	var all: Array[Area3D] = []
	for p in _pad_pool:
		all.append(p)
	for up in _upgrade_pad_pool:
		all.append(up)
	return all


func get_upgrade_pad_for_cluster(cluster_id: String) -> Area3D:
	var node: Variant = _upgrade_pads_by_cluster.get(cluster_id, null)
	if node is Area3D and is_instance_valid(node):
		return node as Area3D
	return null


func find_upgrade_pad_for(target_type: String, target_id: String, axis: String = "", focus: bool = true) -> Area3D:
	for up in _upgrade_pad_pool:
		if not is_instance_valid(up):
			continue
		if not up.visible:
			continue
		var entries: Array = up.get("_cluster_entries") if up.get("_cluster_entries") is Array else []
		for e_var in entries:
			if not (e_var is Dictionary):
				continue
			var e: Dictionary = e_var
			if str(e.get("target_type", "")) == target_type and str(e.get("target_id", "")) == target_id and str(e.get("axis", "")) == axis:
				if focus and up.has_method("focus_entry"):
					up.call("focus_entry", target_type, target_id, axis)
				return up
	return null


func _collect_or_spawn_pool(min_count: int = 4) -> void:
	if _pad_pool.is_empty():
		for child in get_children():
			if child is Area3D and child.has_method("reconfigure") and not child.name.begins_with("UpgradePad_"):
				_pad_pool.append(child as Area3D)

	while _pad_pool.size() < min_count:
		var pad := UNLOCK_PAD_SCENE.instantiate() as Area3D
		pad.name = "StagePad_%d" % (_pad_pool.size() + 1)
		add_child(pad)
		_pad_pool.append(pad)


func _ensure_upgrade_pad_pool(min_count: int) -> void:
	while _upgrade_pad_pool.size() < min_count:
		var pad := UNLOCK_PAD_SCENE.instantiate() as Area3D
		pad.name = "UpgradePad_%d" % (_upgrade_pad_pool.size() + 1)
		add_child(pad)
		_upgrade_pad_pool.append(pad)


func _rebuild_pads(stage_num: int) -> void:
	var max_stages: int = int(Game.call("get_max_stage_count")) if Game.has_method("get_max_stage_count") else 16
	var s: int = clampi(stage_num, 1, maxi(1, max_stages))

	# 1. Stage progression pads (4 per stage)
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

	# 2. Pooled Ground Upgrade Pads (data-driven core clusters in free layout slots)
	var ground_clusters: Array[String] = _get_ground_clusters()
	var slots: Dictionary = StageLayoutsScript.get_upgrade_pad_slots(s)
	_ensure_upgrade_pad_pool(ground_clusters.size())
	_upgrade_pads_by_cluster.clear()

	for idx in range(_upgrade_pad_pool.size()):
		var upad: Area3D = _upgrade_pad_pool[idx]
		if idx >= ground_clusters.size():
			upad.visible = false
			upad.monitoring = false
			continue

		var cid: String = ground_clusters[idx]
		if not slots.has(cid):
			upad.visible = false
			upad.monitoring = false
			continue

		var entries: Array = Game.get_upgrade_pads_for_cluster(cid) if Game.has_method("get_upgrade_pads_for_cluster") else []
		if entries.is_empty():
			upad.visible = false
			upad.monitoring = false
			continue

		upad.position = slots[cid] as Vector3
		upad.rotation = Vector3(0.0, deg_to_rad(4.0), 0.0)
		upad.visible = true
		upad.monitoring = true
		upad.call("configure_upgrade_cluster", cid, entries)
		_upgrade_pads_by_cluster[cid] = upad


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


func _on_prestige_completed(_gen: int, _mult: float) -> void:
	var s: int = int(Game.call("get_stage_number")) if Game.has_method("get_stage_number") else Game.current_stage
	_rebuild_pads(s)
