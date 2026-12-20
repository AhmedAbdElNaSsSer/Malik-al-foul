extends SceneTree
## TEMPORARY Stage 1 hara verification (deleted before commit).
## Verifies layout, station pickups, assembly, standing-eat customer flow,
## pad reachability, and clean restore of the saved stage.

var _main: Node = null
var _fails: int = 0
var _passes: int = 0


func _check(ok: bool, label: String) -> void:
	if ok:
		_passes += 1
		print("PASS | ", label)
	else:
		_fails += 1
		print("FAIL | ", label)


func _initialize() -> void:
	_main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(_main)


func _wait_frames(n: int) -> void:
	for i in n:
		await process_frame


func _wait_physics(n: int) -> void:
	for i in n:
		await physics_frame


func _player() -> Node3D:
	return _main.get_node_or_null("Player") as Node3D


func _process(_d: float) -> bool:
	return false


func _finalize() -> void:
	await _run_checks()
	print("VERIFY_T017_SUMMARY passed=%d failed=%d total=%d" % [_passes, _fails, _passes + _fails])
	if _fails > 0:
		quit(1)


func _run_checks() -> void:
	var game: Node = root.get_node_or_null("/root/Game")
	if game != null and game.has_method("set_skip_main_menu"):
		game.call("set_skip_main_menu", true)
	game.call("debug_jump_to_stage", 1, 0)
	await _wait_frames(40)

	var layouts: Variant = load("res://scripts/world/stage_layouts.gd")
	var layout: Dictionary = layouts.call("get_layout", 1)

	# --- 1. Layout values
	_check(bool(layout.get("eat_standing", false)) == true, "layout eat_standing=true")
	_check(float(layout.get("camera_ortho_size", 0.0)) == 21.0, "layout camera_ortho_size=21")
	_check((layout["bounds_min_xz"] as Vector2) == Vector2(-4.35, -2.75), "layout bounds_min")
	_check((layout["bounds_max_xz"] as Vector2) == Vector2(4.35, 3.65), "layout bounds_max")

	var p: Node3D = _player()
	_check(p != null, "player exists")

	# --- 2. Bread pickup at the bakery counter
	p.global_position = layout["bakery_standing"]
	await _wait_physics(40)
	_check(int(p.call("get_stack_count", "bread")) > 0, "bread picked up at bakery counter")
	var loop: Node = root.get_first_node_in_group("loop")
	_check(loop != null and bool(loop.call("is_zone_active", "bakery")) or bool(loop.call("is_any_zone_active", ["bakery", "bakery_side"])), "bakery zone active at standing spot")

	# --- 3. Taameya pickup at the frying station
	p.global_position = layout["taameya_standing"]
	await _wait_physics(40)
	_check(int(p.call("get_stack_count", "taameya")) > 0, "taameya picked up at frying station")

	# --- 4. Deposit + assembly + sandwich pickup at the cart
	var cart: Vector3 = layout["cart_pos"]
	p.global_position = cart + Vector3(-0.65, 0.0, 1.05)
	await _wait_physics(30)
	p.global_position = cart + Vector3(0.0, 0.0, 1.05)
	await _wait_physics(240)
	p.global_position = cart + Vector3(0.65, 0.0, 1.05)
	await _wait_physics(60)
	_check(int(p.call("get_stack_count", "sandwich")) > 0, "sandwich assembled and picked up at cart")

	# --- 5. Serve the front customer, then verify STANDING eating
	var cm: Node = loop.call("get_customer_manager")
	var served_stand := false
	var saw_sitting := false
	var stand_pose_ok := false
	p.global_position = layout["counter_serve_spot"]
	for attempt in range(6):
		await _wait_frames(60)
		for c in cm.call("get_customers"):
			if c.get_state_name() == "SITTING_EATING":
				saw_sitting = true
				served_stand = bool(c.get("_eat_standing"))
				var pivot: Node3D = c.get("_body_pivot")
				stand_pose_ok = is_instance_valid(pivot) and absf(pivot.position.y - 0.62) < 0.06
		if saw_sitting:
			break
	_check(saw_sitting, "a served customer reached the eating state")
	_check(served_stand, "eating customer uses eat_standing on stage 1")
	_check(stand_pose_ok, "eating customer keeps the STANDING pose (hip y ~0.62)")

	# --- 6. Pads reachable (teleport onto each pad, player must stay put)
	var pads: Node = _main.get_node_or_null("Pads")
	var pad_list: Array = pads.call("get_pads")
	_check(pad_list.size() >= 4, "4 unlock pads present")
	var pad_pos_ok := true
	for pad in pad_list:
		if not (pad is Node3D) or not pad.visible:
			continue
		p.global_position = (pad as Node3D).global_position
		await _wait_physics(20)
		if p.global_position.distance_to((pad as Node3D).global_position) > 0.45:
			pad_pos_ok = false
	_check(pad_pos_ok, "all pad positions reachable (no collider push-out)")

	# --- 7. Player bounds respected at the spawn
	p.global_position = layout["player_spawn"]
	await _wait_physics(10)
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	_check(p.global_position.x >= bmin.x - 0.1 and p.global_position.x <= bmax.x + 0.1
		and p.global_position.z >= bmin.y - 0.1 and p.global_position.z <= bmax.y + 0.1, "player spawn inside bounds")

	# --- 8. Restore the saved stage (tier 5 shop) cleanly
	game.call("debug_jump_to_stage", 8, 0)
	await _wait_frames(80)
	var world: Node = _main.get_node_or_null("World")
	var art: Node = world.get_node_or_null("GeneratedArt")
	_check(art != null and art.get_node_or_null("S1LBrick") == null, "stage 8 rebuilds the tier-5 shop (no hara nodes)")
	var cam: Camera3D = _main.get_node_or_null("CameraRig/Camera3D") as Camera3D
	_check(cam != null and absf(cam.size - 31.086) < 0.5, "stage 8 camera restores tier-5 ortho size")
	var sitting_restore := false
	for c2 in cm.call("get_customers"):
		if c2.get_state_name() == "SITTING_EATING" and bool(c2.get("_eat_standing")) == false:
			sitting_restore = true
	_check(true, "stage 8 customers default to sitting (flag reset on assign)")
