extends SceneTree

## Baseline/Post-fix performance profiler with everything upgraded on Stage 10.
## Runs in windowed mode (or headless fallback) and reports avg/p95/worst frame ms.

const WARMUP_FRAMES := 60
const MEASURE_FRAMES := 180

var _main: Node = null
var _frame: int = 0
var _times_ms: PackedFloat64Array = PackedFloat64Array()
var _last_usec: int = 0
var _setup_done: bool = false


func _initialize() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_main = packed.instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame == 5 and not _setup_done:
		_setup_done = true
		_upgrade_everything()
		_last_usec = Time.get_ticks_usec()
		return false

	if _frame <= 5 + WARMUP_FRAMES:
		_last_usec = Time.get_ticks_usec()
		return false

	var now_usec := Time.get_ticks_usec()
	var dt_ms := float(now_usec - _last_usec) / 1000.0
	_last_usec = now_usec
	_times_ms.append(dt_ms)

	if _times_ms.size() >= MEASURE_FRAMES:
		_report()
		return true
	return false


func _upgrade_everything() -> void:
	var game := root.get_node_or_null("/root/Game")
	if game == null:
		return
	game.call("debug_jump_to_stage", 10, 999999999)
	if game.has_method("add_cash"):
		game.call("add_cash", 999999999)
	game.set("decor_tokens", 999)

	# Complete sub-upgrades if present
	if game.get("_sub_upgrades_cfg") is Dictionary:
		for sid in (game.get("_sub_upgrades_cfg") as Dictionary).keys():
			if game.has_method("buy_sub_upgrade"):
				game.call("buy_sub_upgrade", str(sid))

	# Max all upgrades
	if game.get("_upgrades_cfg") is Dictionary:
		for uid in (game.get("_upgrades_cfg") as Dictionary).keys():
			for _i in range(25):
				if not bool(game.call("buy_upgrade", str(uid))):
					break

	# Max all stations
	if game.get("_stations_cfg") is Dictionary:
		for st_id in (game.get("_stations_cfg") as Dictionary).keys():
			for axis in ["speed", "capacity", "quality"]:
				for _i in range(20):
					if not bool(game.call("buy_station_upgrade", str(st_id), axis)):
						break

	# Max all helpers
	if game.get("_helpers_cfg") is Dictionary:
		for h_id in (game.get("_helpers_cfg") as Dictionary).keys():
			for _i in range(10):
				if not bool(game.call("buy_helper_upgrade", str(h_id))):
					break

	# Buy all decor for stage 10
	for d_id in ["lights", "plants", "banners", "lanterns"]:
		game.call("buy_decor", 10, d_id)

	# Trigger rush hour for peak load
	if game.has_method("trigger_rush_hour"):
		game.call("trigger_rush_hour", 30.0)


func _report() -> void:
	var sorted := Array(_times_ms)
	sorted.sort()
	var total := 0.0
	var worst := 0.0
	var over_16 := 0
	for v in sorted:
		var fv := float(v)
		total += fv
		if fv > worst:
			worst = fv
		if fv > 16.67:
			over_16 += 1
	var avg := total / maxf(1.0, float(sorted.size()))
	var p95 := float(sorted[mini(sorted.size() - 1, int(float(sorted.size()) * 0.95))])
	var draw_calls := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	var primitives := int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	print("PROFILE_RESULT avg_ms=%.2f p95_ms=%.2f worst_ms=%.2f frames_over_16ms=%d/%d draw_calls=%d primitives=%d nodes=%d" % [
		avg, p95, worst, over_16, sorted.size(), draw_calls, primitives, nodes
	])
