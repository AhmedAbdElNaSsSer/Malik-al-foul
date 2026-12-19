extends Node3D
## Pooled helper workers and automatic ingredient transfers (group: "helpers").
## Connects to Game signals to activate/deactivate helpers and reposition them per stage layout.

const HelperWorkerScript := preload("res://scripts/helpers/helper_worker.gd")
const ConveyorBeltScript := preload("res://scripts/helpers/conveyor_belt.gd")
const BakeryBoyScript := preload("res://scripts/helpers/bakery_boy.gd")
const StageLayoutsScript := preload("res://scripts/world/stage_layouts.gd")

const WORKER_ROLES: Array[String] = [
	"shop_boy",
	"server",
	"waiter",
	"manager_bakery",
	"manager_cart",
	"manager_kitchen",
	"delivery_rider",
	"branch_manager",
]

var _workers: Dictionary = {}
var _conveyor: ConveyorBeltScript = null
var _bakery_boy: BakeryBoyScript
var _current_stage: int = 1
var _runner_stage := 0


func _ready() -> void:
	if not is_in_group("helpers"):
		add_to_group("helpers")

	_build_pool()
	_connect_game_signals()

	var stage_num := 1
	var game := get_node_or_null("/root/Game")
	if game != null and game.has_method("get_stage_number"):
		stage_num = maxi(1, int(game.call("get_stage_number")))

	_apply_stage_layout(stage_num)
	refresh_helpers()


func _build_pool() -> void:
	for role_id in WORKER_ROLES:
		var node_name := "Helper_%s" % role_id
		var existing := get_node_or_null(node_name)
		var worker: HelperWorkerScript
		if existing is HelperWorkerScript:
			worker = existing as HelperWorkerScript
		else:
			worker = HelperWorkerScript.new()
			worker.name = node_name
			add_child(worker)
		worker.setup(role_id)
		_workers[role_id] = worker

	var conv_existing := get_node_or_null("ConveyorBelt")
	if conv_existing is ConveyorBeltScript:
		_conveyor = conv_existing as ConveyorBeltScript
	else:
		_conveyor = ConveyorBeltScript.new()
		_conveyor.name = "ConveyorBelt"
		add_child(_conveyor)


func _connect_game_signals() -> void:
	var game := get_node_or_null("/root/Game")
	if game == null:
		return
	if game.has_signal("helper_unlocked") and not game.is_connected("helper_unlocked", _on_helper_unlocked):
		game.connect("helper_unlocked", _on_helper_unlocked)
	if game.has_signal("pad_completed") and not game.is_connected("pad_completed", _on_pad_completed):
		game.connect("pad_completed", _on_pad_completed)
	if game.has_signal("stage_changed") and not game.is_connected("stage_changed", _on_stage_changed):
		game.connect("stage_changed", _on_stage_changed)
	if game.has_signal("upgrade_changed") and not game.is_connected("upgrade_changed", _on_upgrade_changed):
		game.connect("upgrade_changed", _on_upgrade_changed)


func _on_helper_unlocked(_helper_id: String, _level: int) -> void:
	refresh_helpers()


func _on_pad_completed(_id: String) -> void:
	refresh_helpers()


func _on_upgrade_changed(_id: String, _level: int) -> void:
	refresh_helpers()


func _on_stage_changed(stage_number: int, _stage_name: String, _is_transformation: bool) -> void:
	_apply_stage_layout(stage_number)
	refresh_helpers()


func _apply_stage_layout(stage_num: int) -> void:
	_current_stage = clampi(stage_num, 1, 16)
	var layout: Dictionary = StageLayoutsScript.get_layout(_current_stage)

	for role_id in WORKER_ROLES:
		var w: HelperWorkerScript = _workers.get(role_id, null)
		if w != null:
			w.configure_for_stage(_current_stage, layout)


func refresh_helpers() -> void:
	var game := get_node_or_null("/root/Game")
	if game != null and game.has_method("get_stage_number"):
		_current_stage = clampi(int(game.call("get_stage_number")), 1, 16)

	for role_id in WORKER_ROLES:
		var w: HelperWorkerScript = _workers.get(role_id, null)
		if w == null:
			continue
		var game_id := _resolve_game_helper_id(role_id)
		var unlocked := false
		var lvl := 0
		if game != null and not game_id.is_empty():
			if game.has_method("is_helper_unlocked"):
				unlocked = bool(game.call("is_helper_unlocked", game_id))
			if game.has_method("helper_level"):
				lvl = int(game.call("helper_level", game_id))
		w.set_active(unlocked, lvl)
		if unlocked:
			w.update_level(lvl)

	if _conveyor != null:
		var conv_unlocked := false
		var conv_lvl := 0
		if game != null:
			if game.has_method("is_helper_unlocked"):
				conv_unlocked = bool(game.call("is_helper_unlocked", "conveyor"))
			if game.has_method("helper_level"):
				conv_lvl = int(game.call("helper_level", "conveyor"))
		_conveyor.set_active(conv_unlocked, conv_lvl)
		_sync_bakery_boy(conv_unlocked and _current_stage >= 3)
		if _bakery_boy != null:
			_bakery_boy.update_level(conv_lvl)


func _sync_bakery_boy(show_boy: bool) -> void:
	if show_boy and _bakery_boy == null:
		_bakery_boy = BakeryBoyScript.new()
		_bakery_boy.name = "BakeryBoy"
		add_child(_bakery_boy)
	if show_boy and _runner_stage != _current_stage:
		_runner_stage = _current_stage
		_bakery_boy.start_route(StageLayoutsScript.get_layout(_current_stage))
	elif not show_boy and _bakery_boy != null:
		_runner_stage = 0
		_bakery_boy.stop_route()
		remove_child(_bakery_boy)
		_bakery_boy.queue_free()
		_bakery_boy = null


func _resolve_game_helper_id(role_id: String) -> String:
	if role_id == "branch_manager":
		if _current_stage >= 7:
			return "branch_manager_%d" % _current_stage
		return ""
	if role_id == "delivery_rider" and _current_stage < 6:
		return ""
	return role_id


func get_active_helper_ids() -> Array[String]:
	var active_ids: Array[String] = []
	for role_id in WORKER_ROLES:
		var w: HelperWorkerScript = _workers.get(role_id, null)
		if w != null and w.is_active():
			active_ids.append(role_id)
	if _conveyor != null and _conveyor.is_active():
		active_ids.append("conveyor")
	return active_ids


func get_helper(id: String) -> Node:
	if id == "bakery_boy":
		return _bakery_boy
	if id == "conveyor" or id == "conveyor_belt":
		return _conveyor
	if id.begins_with("branch_manager"):
		return _workers.get("branch_manager", null)
	return _workers.get(id, null)
