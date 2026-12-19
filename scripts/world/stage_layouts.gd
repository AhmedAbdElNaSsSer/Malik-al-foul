class_name StageLayouts
extends RefCounted

## Static layout coordinates, 5-tier visual mapping, and stage metadata for stages 1..16.
## Tier 1: stages 1-3 (hara carts, then «المحل الصغير»)
## Tier 2: reserved indoor layout
## Tier 3: stages 4-5 («مطعم متوسط»)
## Tier 4: stages 6-7 («مطعم كبير»)
## Tier 5: stages 8-16 («مطعم فاخر»)

const C_STOOL_BLUE := Color("#4E6C86")
const C_STOOL_RED := Color("#9A4C3C")
const C_STOOL_YELLOW := Color("#E0B23A")
const C_STOOL_GREEN := Color("#3E8C55")
const C_TABLE_WOOD := Color("#8A5A34")
const C_TABLE_CREAM := Color("#E2DCD0")
const C_TABLE_TEAL := Color("#2F6A64")
const C_VIP_MARBLE := Color("#E2DCD0")

const KITCHEN_BACK_Z: float = -5.0


static func tier_for_stage(s: int) -> int:
	if s <= 3:
		return 1
	if s <= 5:
		return 3
	if s <= 7:
		return 4
	return 5


static func fit_ortho_camera(half_w: float, z_back: float, z_front: float, wall_h: float = 2.2) -> Dictionary:
	# Safe box at 540x960: x in [14..526], y in [110..868] (aspect 9:16 = 0.5625).
	const ASPECT: float = 9.0 / 16.0
	const SAFE_W_FRAC: float = (526.0 - 14.0) / 540.0
	const SAFE_H_FRAC: float = (868.0 - 110.0) / 960.0
	const SAFE_V_MID_NORM: float = 0.5 - ((110.0 + 868.0) * 0.5) / 960.0

	var elev: float = deg_to_rad(54.0)
	var az: float = deg_to_rad(-10.0)
	var cos_e: float = cos(elev)
	var sin_e: float = sin(elev)
	var cos_a: float = cos(az)
	var sin_a: float = sin(az)

	# Camera forward = (-cos_e*sin_a, -sin_e, -cos_e*cos_a)
	var forward := Vector3(-cos_e * sin_a, -sin_e, -cos_e * cos_a).normalized()
	var cam_right := forward.cross(Vector3.UP).normalized()
	var cam_up := cam_right.cross(forward).normalized()

	var x_pad: float = 0.16
	var z_min: float = z_back - 0.12
	var z_max: float = z_front + 0.28
	var u_min: float = INF
	var u_max: float = -INF
	var v_min: float = INF
	var v_max: float = -INF

	for sx: float in [-half_w - x_pad, half_w + x_pad]:
		for sy: float in [0.0, wall_h]:
			for sz: float in [z_min, z_max]:
				var p := Vector3(sx, sy, sz)
				var u: float = cam_right.dot(p)
				var v: float = cam_up.dot(p)
				u_min = minf(u_min, u)
				u_max = maxf(u_max, u)
				v_min = minf(v_min, v)
				v_max = maxf(v_max, v)

	var req_size_x: float = (u_max - u_min) / (SAFE_W_FRAC * ASPECT)
	var req_size_y: float = (v_max - v_min) / SAFE_H_FRAC
	var ortho_size: float = maxf(req_size_x, req_size_y)

	var u_target: float = (u_min + u_max) * 0.5
	var v_target: float = (v_min + v_max) * 0.5 - SAFE_V_MID_NORM * ortho_size

	# Solve for ground target (tx, 0, tz) where cam_right.dot = u_target, cam_up.dot = v_target.
	var rhs_u: float = u_target
	var rhs_v: float = -v_target / sin_e
	var tx: float = cos_a * rhs_u + sin_a * rhs_v
	var tz: float = -sin_a * rhs_u + cos_a * rhs_v

	return {
		"ortho_size": ortho_size,
		"target_xz": Vector2(tx, tz),
	}


static func get_tier_spec(tier: int) -> Dictionary:
	match tier:
		2:
			return {
				"tier": 2,
				"name": "محل شعبي",
				"width": 9.3,
				"half_w": 4.65,
				"kitchen_d": 6.6,
				"rd": 2.2,
				"zd": 1.6,
				"dining_d": 8.25,
				"z_front": 9.85,
				"corridor_w": 3.30,
				"corridor_half": 1.65,
				"door_w": 1.40,
				"table_cols": [2.60],
				"rug_w": 6.60,
				"rug_d": 1.70,
				"camera_distance": 50.5,
				"camera_bias_xz": Vector2(-0.25, 0.70),
			}
		3:
			return {
				"tier": 3,
				"name": "مطعم متوسط",
				"width": 10.9,
				"half_w": 5.45,
				"kitchen_d": 6.6,
				"rd": 2.2,
				"zd": 1.6,
				"dining_d": 8.25,
				"z_front": 9.85,
				"corridor_w": 3.40,
				"corridor_half": 1.70,
				"door_w": 1.40,
				"table_cols": [1.75, 3.95],
				"rug_w": 8.20,
				"rug_d": 1.70,
				"camera_distance": 55.5,
				"camera_bias_xz": Vector2(-0.20, 0.70),
			}
		4:
			return {
				"tier": 4,
				"name": "مطعم كبير",
				"width": 13.2,
				"half_w": 6.60,
				"kitchen_d": 7.8,
				"rd": 2.6,
				"zd": 2.8,
				"dining_d": 8.25,
				"z_front": 11.05,
				"corridor_w": 3.60,
				"corridor_half": 1.80,
				"door_w": 1.50,
				"table_cols": [1.75, 3.70, 5.65],
				"rug_w": 10.40,
				"rug_d": 1.70,
				"camera_distance": 64.0,
				"camera_bias_xz": Vector2(-0.30, 0.75),
			}
		_:
			return {
				"tier": 5,
				"name": "مطعم فاخر",
				"width": 13.2,
				"half_w": 6.60,
				"kitchen_d": 7.8,
				"rd": 2.6,
				"zd": 2.8,
				"dining_d": 10.6,
				"z_front": 13.40,
				"corridor_w": 3.60,
				"corridor_half": 1.80,
				"door_w": 1.50,
				"table_cols": [1.75, 3.70, 5.65],
				"rug_w": 10.40,
				"rug_d": 1.80,
				"camera_distance": 68.5,
				"camera_bias_xz": Vector2(-0.75, 0.75),
			}


static func get_layout(stage_num: int) -> Dictionary:
	var s: int = clampi(stage_num, 1, 16)
	var tier: int = tier_for_stage(s)
	var signs: Dictionary = _signs_for(s)

	if tier == 1:
		return _get_hara_layout(s, signs)
	if s in [4, 5]:
		return _neighborhood_shop(s, signs)

	return _get_tier_shop_layout(s, tier, signs)


static func _neighborhood_shop(stage: int, signs: Dictionary) -> Dictionary:
	# Share the medium shop's footprint, dining seats and street entrance, not its six rooms.
	var layout := _get_tier_shop_layout(stage, 3, signs)
	var counter := Vector3(-1.45, 0.12, 1.60)
	var queue: Array[Vector3] = [
		Vector3(-2.80, 0, 2.59), Vector3(-1.87, 0, 2.85), Vector3(-0.94, 0, 3.11),
		Vector3(0, 0, 3.38), Vector3(0, 0, 4.35), Vector3(0, 0, 5.32),
	]
	layout.merge({
		"camera_ortho_size": 24.4, "camera_min_width": 13.35, "camera_elevation_deg": 50.0,
		"camera_azimuth_deg": -9.0, "camera_bias_xz": Vector2(0.23, -1.55),
		"player_spawn": Vector3(0.65, 0, 2.65),
		"bakery_pos": Vector3(-2.62, 0.12, -3.28),
		"bakery_standing": Vector3(-2.0, 0, -2.18), "bakery_rot_y": 0.0,
		"hearth_pots": [Vector3(3.03, 1.24, -4.18), Vector3(3.96, 1.24, -4.18), Vector3(4.89, 1.24, -4.18)],
		"taameya_pos": Vector3(2.40, 0.0, -1.78),
		"taameya_standing": Vector3(0.97, 0, -1.43), "taameya_rot_y": 0.0,
		"extra_stations": {
			"potato": {"pos": Vector3(4.34, 0.0, -1.78), "standing": Vector3(4.34, 0, -0.55),
				"size": Vector3(1.98, 1.4, 1.22)},
			"egg": {"pos": Vector3(2.51, 0.12, 1.32), "standing": Vector3(1.20, 0, 1.15),
				"size": Vector3(1.72, 1.4, 1.35)},
		},
		"shop_counter": true, "cart_pos": counter, "cart_yaw": 0.0,
		"cart_pots": [Vector3(-3.12, 1.05, 0)], "cart_compact_z": -1.08,
		"cook_spot": Vector3(counter.x, 0, 0.52), "counter_slots": queue,
		"counter_serve_spot": Vector3(-1.03, 0, 0.52),
		"entry_path": [queue[3]],
		"waiting_area_center": queue[1], "trash_pos": Vector3(0, 0, -4.84),
		"pad_positions": [],
	}, true)
	layout.helper_homes.server = Vector3(-2.06, 0.09, 0.54)
	layout.helper_homes.shop_boy = Vector3(0.64, 0, -0.48)
	layout.helper_homes.manager_bakery = Vector3(-3.72, 0, -2.38)
	layout.helper_homes.manager_cart = Vector3(-4.09, 0, 0.42)
	if stage == 5:
		# The counter itself owns the collision, even before torshi is bought.
		layout.counter_extension = 0.90
		layout.player_spawn = Vector3(0.81, 0, 2.65)
		layout.extra_stations.pickles = {
			"pos": counter + Vector3(1.47, 0, 0),
			"standing": Vector3(0.02, 0, 0.52),
			"on_counter": true,
		}
		layout.helper_homes.manager_bakery = Vector3(-3.55, 0, -2.34)
		layout.helper_homes.manager_cart = Vector3(-3.65, 0, 0.47)
	return layout


static func _get_hara_layout(s: int, signs: Dictionary) -> Dictionary:
	# At -45° the screen axes follow x+z (right) and z-x (down).
	# Keep the queue in single file on the approach, not across it toward the fryer.
	var curb := Vector3(-7.50, 0, 1.62)
	var approach := Vector3(-4.35, 0, 1.68)
	var front := Vector3(0.32, 0, 0.45)
	var back := front.direction_to(approach) * 1.35
	var counter_slots: Array[Vector3] = [
		front, front + back, front + back * 2.0,
	]
	# Continue beyond the curb until even the customer's head is below the frame.
	var street_exit := Vector3(-19.5, 0, 13.5)
	var cart_pos := Vector3(2.45, 0, 0.96)
	var serve_spot := Vector3(1.00, 0, 1.39)
	# Cart-local positions shared by the batched brass shells and the cooking station.
	var pots: Array[Vector3] = [Vector3(0.66, 1.38, -0.07)]
	var helper_homes := {}
	if s == 2:
		pots = [Vector3(0.61, 1.38, 0.0), Vector3(-0.83, 1.38, 0.0)]
		helper_homes = {"server": serve_spot, "shop_boy": Vector3(0.85, 0, -1.0)}
	elif s == 3:
		# Open pots along the front and right return of the shop counter.
		pots = [Vector3(0.32, 1.04, 0.48), Vector3(1.16, 1.04, 0.38), Vector3(1.25, 1.04, -0.50)]
		helper_homes = {"server": cart_pos + Vector3(0.46, 0.20, -0.38), "shop_boy": Vector3(0.85, 0, -1.0)}
	# Legacy positions for disabled pads. Purchases live in the drawer.
	var left := Vector3(-6.12, 0, 3.78)
	var right := Vector3(-3.78, 0, 6.12)
	var taameya := Vector3(-2.40, 0, 4.20)
	var pad_positions: Array[Vector3] = [
		left, right, taameya, right,
	]
	var extra_stations: Dictionary = {
		"potato": {
			"pos": Vector3(-3.2, 0.0, -0.2),
			"standing": Vector3(-2.2, 0.0, -0.2),
		},
		"egg": {
			"pos": Vector3(-3.2, 0.0, 1.2),
			"standing": Vector3(-2.2, 0.0, 1.2),
		},
		"pickles": {
			"pos": Vector3(3.1, 0.0, -2.1),
			"standing": Vector3(2.2, 0.0, -2.1),
		},
		"platter": {
			"pos": Vector3(-3.2, 0.0, 2.0),
			"standing": Vector3(-2.2, 0.0, 2.0),
		},
		"delivery": {
			"pos": Vector3(3.2, 0.0, 2.1),
			"standing": Vector3(2.4, 0.0, 2.1),
		},
	}

	return {
		"stage": s,
		"tier": 1,
		"camera_use_ortho": true,
		"camera_distance": 24.0,
		"camera_ortho_size": 22.6,
		"camera_elevation_deg": 30.0,
		"camera_azimuth_deg": -45.0,
		"camera_target_y": 2.05,
		"camera_bias_xz": Vector2(0, -1.6),
		"bounds_min_xz": Vector2(-7.0, -3.8),
		"bounds_max_xz": Vector2(3.6, 7.0),
		"player_spawn": Vector3(-3.72, 0, 0.93),
		"bakery_pos": Vector3(-2.9, 0, -2.25),
		"bakery_standing": Vector3(-3.22, 0, -1.18),
		"cart_pos": cart_pos,
		"cart_yaw": -PI * 0.5,
		"shop_counter": s == 3,
		"cart_pots": pots,
		"helper_homes": helper_homes,
		"cook_spot": Vector3(1.15, 0, 0.96),
		"cart_compact_z": 1.30,
		"cart_zone_spread": 0.86,
		"taameya_pos": Vector3(2.10, 0, 4.58),
		"taameya_standing": Vector3(0.55, 0, 5.40),
		"trash_pos": Vector3(-5.79, 0, -1.65),
		"counter_slots": counter_slots,
		# Retain the small idle focus so empty-handed players can still use the plates.
		"counter_serve_spot": serve_spot,
		"counter_serve_radius": 0.46,
		# With the ordered item, serve across the cart front. In XZ the cart
		# runs along +Z; the sidewalk edge follows z-x, notching around the queue.
		"counter_serve_area": PackedVector2Array([
			Vector2(1.65, -0.55), Vector2(1.65, 2.05),
			Vector2(0.85, 2.85), Vector2(0.30, 2.85),
			Vector2(-0.65, 1.90), Vector2(-0.65, 1.60),
			Vector2(-0.25, 1.22), Vector2(0.68, 1.22),
			Vector2(1.10, 0.78), Vector2(1.10, 0.12),
			Vector2(0.52, -0.55),
		]),
		# Nose toward the cart. Character faces local +Z.
		"counter_yaw": atan2(cart_pos.x - counter_slots[0].x, cart_pos.z - counter_slots[0].z),
		"waiting_area_center": counter_slots[0],
		"table_approach": Vector3(-2.4, 0, 2.75),
		"table_wait_spot": Vector3(-2.5, 0, 3.5),
		"tables": [],
		"entry_path": [approach],
		"exit_path": [
			Vector3(-0.32, 0, 2.42),
			Vector3(-4.95, 0, 3.65),
			Vector3(-6.20, 0, 5.20),
			street_exit,
		],
		# Same standing tile, clear of the next buyer's feet.
		"sidewalk_payment": front + Vector3(0.05, 0.14, 0.40),
		"extra_stations": extra_stations,
		"pad_positions": pad_positions,
		"street_entry": curb,
		"street_exit": street_exit,
		"sign_cart": str(signs["cart"]),
		"sign_street": str(signs["street"]),
		"sign_sub": str(signs["sub"]),
	}


static func _get_tier_shop_layout(s: int, tier: int, signs: Dictionary) -> Dictionary:
	var spec: Dictionary = get_tier_spec(tier)
	var half_w: float = float(spec["half_w"])
	var rd: float = float(spec["rd"])
	var zd: float = float(spec["zd"])
	var z_front: float = float(spec["z_front"])
	var corridor_half: float = float(spec["corridor_half"])
	var z_back: float = KITCHEN_BACK_Z

	var z_r0: float = z_back + rd * 0.5
	var z_r1: float = z_back + rd * 1.5
	var z_r2: float = z_back + rd * 2.5

	var cart_pos := Vector3(-half_w + 1.55, 0.12, z_back + 0.68)
	var cook_spot := Vector3(cart_pos.x + 0.10, 0.0, z_back + rd - 0.50)

	var bakery_pos := Vector3(half_w - 0.78, 0.12, z_r1)
	var bakery_standing := Vector3(corridor_half + 0.72, 0.0, z_r1)

	var taameya_pos := Vector3(half_w - 0.78, 0.12, z_r2)
	var taameya_standing := Vector3(corridor_half + 0.72, 0.0, z_r2)

	var platter_x: float = -minf(half_w - 0.85, 3.85)
	var deliv_x: float = minf(half_w - 0.85, 3.45)
	var extra_stations: Dictionary = {
		"egg": {
			"pos": Vector3(-half_w + 0.72, 0.12, z_r1),
			"standing": Vector3(-corridor_half - 0.72, 0.0, z_r1),
			"rot_y": PI * 0.5,
		},
		"potato": {
			"pos": Vector3(-half_w + 0.72, 0.12, z_r2),
			"standing": Vector3(-corridor_half - 0.72, 0.0, z_r2),
			"rot_y": PI * 0.5,
		},
		"pickles": {
			"pos": Vector3(half_w - 0.72, 0.12, z_r0),
			"standing": Vector3(corridor_half + 0.72, 0.0, z_r0),
			"rot_y": -PI * 0.5,
		},
		"platter": {
			"pos": Vector3(platter_x, 0.12, zd + 0.65),
			"standing": Vector3(platter_x, 0.0, zd + 1.75),
			"rot_y": 0.0,
		},
		"delivery": {
			"pos": Vector3(deliv_x, 0.0, z_front + 0.95),
			"standing": Vector3(deliv_x - 1.00, 0.0, z_front + 0.95),
			"rot_y": 0.0,
		},
	}

	var counter_slots: Array[Vector3] = [
		Vector3(-0.95, 0.0, zd + 1.00),
		Vector3(-1.75, 0.0, zd + 1.12),
		Vector3(-2.55, 0.0, zd + 1.24),
	]

	var pad_positions: Array[Vector3] = _pads_for_stage(s, tier, spec)
	var tables: Array = _tables_for_tier(tier, spec)

	var helper_homes: Dictionary = {
		"shop_boy": Vector3(-0.85, 0.0, z_r1),
		"server": Vector3(-0.95, 0.0, zd - 0.80),
		"manager_bakery": Vector3(corridor_half + 0.65, 0.0, z_r1 + 0.35),
		"manager_cart": Vector3(cook_spot.x + 0.70, 0.0, cook_spot.z + 0.10),
		"manager_kitchen": Vector3(0.55, 0.0, z_r2),
		"branch_manager": Vector3(2.45, 0.0, zd + 1.85),
	}

	var fit: Dictionary = fit_ortho_camera(half_w, z_back, z_front, 2.2)
	var fit_target: Vector2 = fit["target_xz"]
	var center_z: float = (z_back + z_front) * 0.5

	return {
		"stage": s,
		"tier": tier,
		"camera_distance": float(spec["camera_distance"]),
		"camera_ortho_size": float(fit["ortho_size"]),
		"camera_elevation_deg": 54.0,
		"camera_azimuth_deg": -10.0,
		"camera_target_y": 0.0,
		"camera_bias_xz": fit_target - Vector2(0.0, center_z),
		"bounds_min_xz": Vector2(-half_w, z_back),
		"bounds_max_xz": Vector2(half_w, z_front),
		"player_spawn": Vector3(0.95, 0.0, zd + 0.85),
		"bakery_pos": bakery_pos,
		"bakery_standing": bakery_standing,
		"bakery_rot_y": -PI * 0.5,
		"cart_pos": cart_pos,
		"cook_spot": cook_spot,
		"cart_compact_z": cook_spot.z - cart_pos.z,
		"taameya_pos": taameya_pos,
		"taameya_standing": taameya_standing,
		"taameya_rot_y": -PI * 0.5,
		"trash_pos": Vector3(0.0, 0.0, z_back + 0.65),
		"counter_slots": counter_slots,
		"counter_serve_spot": Vector3(-0.95, 0.0, zd - 0.80),
		"counter_serve_radius": 1.75,
		"counter_yaw": PI,
		"waiting_area_center": Vector3(-1.60, 0.0, zd + 1.15),
		"table_approach": Vector3(0.85, 0.0, zd + 2.20),
		"table_wait_spot": Vector3(0.85, 0.0, zd + 2.55),
		"tables": tables,
		"extra_stations": extra_stations,
		"pad_positions": pad_positions,
		"helper_homes": helper_homes,
		"street_entry": Vector3(0.0, 0.0, z_front + 0.90),
		"street_exit": Vector3(0.0, 0.0, z_front + 1.35),
		"sign_cart": str(signs["cart"]),
		"sign_street": str(signs["street"]),
		"sign_sub": str(signs["sub"]),
	}


static func _pads_for_stage(s: int, tier: int, spec: Dictionary) -> Array[Vector3]:
	var rd: float = float(spec["rd"])
	var zd: float = float(spec["zd"])
	var z_front: float = float(spec["z_front"])
	var z_back: float = KITCHEN_BACK_Z

	if tier == 2:
		return [
			Vector3(-2.85, 0.0, zd + 1.70),
			Vector3(2.85, 0.0, zd + 1.70),
			Vector3(-0.15, 0.0, zd + 3.30),
			Vector3(0.0, 0.0, zd + 6.75),
		]
	if tier == 3:
		if s == 4:
			# Pad 0 = unlock_potato, Pad 1 = unlock_waiter, Pad 2 = unlock_egg, Pad 3 = stage_4_transform
			return [
				Vector3(-1.05, 0.0, z_back + rd * 2.5),
				Vector3(2.85, 0.0, zd + 1.65),
				Vector3(-1.05, 0.0, z_back + rd * 1.5),
				Vector3(0.0, 0.0, zd + 6.75),
			]
		# Stage 5: Pad 0 = unlock_pickles
		return [
			Vector3(1.05, 0.0, z_back + rd * 0.5),
			Vector3(2.85, 0.0, zd + 1.65),
			Vector3(-2.85, 0.0, zd + 1.65),
			Vector3(0.0, 0.0, zd + 6.75),
		]
	if tier == 4:
		return [
			Vector3(-3.20, 0.0, zd + 1.65),
			Vector3(0.0, 0.0, z_front - 1.10),
			Vector3(2.85, 0.0, zd + 1.65),
			Vector3(0.0, 0.0, zd + 3.30),
		]
	# Tier 5
	return [
		Vector3(-3.20, 0.0, zd + 1.65),
		Vector3(2.85, 0.0, zd + 1.65),
		Vector3(0.0, 0.0, zd + 3.30),
		Vector3(0.0, 0.0, zd + 7.85),
	]


static func _tables_for_tier(tier: int, spec: Dictionary) -> Array:
	var zd: float = float(spec["zd"])
	var cols: Array = spec["table_cols"]
	var r1: float = zd + 3.30
	var r2: float = zd + 6.75
	var t_col: Color = C_TABLE_CREAM if tier >= 4 else C_TABLE_WOOD
	var out: Array = []

	for row_z: float in [r1, r2]:
		for cx_var in cols:
			var cx: float = float(cx_var)
			out.append(_make_round_table_4(Vector3(-cx, 0.0, row_z), t_col))
			out.append(_make_round_table_4(Vector3(cx, 0.0, row_z), t_col))

	if tier == 5:
		var r3: float = zd + 9.10
		for cx: float in [-4.85, -1.95, 1.95, 4.85]:
			out.append(_make_vip_table_6(Vector3(cx, 0.0, r3)))

	return out


static func _make_table_3(center: Vector3, table_col: Color, c0: Color, c1: Color, c2: Color) -> Dictionary:
	var stools: Array[Vector3] = [
		center + Vector3(-0.6, 0.0, 0.5),
		center + Vector3(0.7, 0.0, 0.4),
		center + Vector3(0.1, 0.0, -0.8),
	]
	var stool_colors: Array[Color] = [c0, c1, c2]
	var cash_spots: Array[Vector3] = [
		center + Vector3(-0.22, 0.78, 0.24),
		center + Vector3(0.18, 0.78, 0.18),
		center + Vector3(-0.05, 0.78, -0.22),
	]
	return {
		"center": center,
		"color": table_col,
		"is_vip": false,
		"stools": stools,
		"stool_colors": stool_colors,
		"cash_spots": cash_spots,
	}


static func _make_round_table_4(center: Vector3, table_col: Color) -> Dictionary:
	var r_stool: float = 0.72
	var stools: Array[Vector3] = [
		center + Vector3(0.0, 0.0, -r_stool),
		center + Vector3(r_stool, 0.0, 0.0),
		center + Vector3(0.0, 0.0, r_stool),
		center + Vector3(-r_stool, 0.0, 0.0),
	]
	var stool_colors: Array[Color] = [C_STOOL_BLUE, C_STOOL_RED, C_STOOL_BLUE, C_STOOL_RED]
	var cash_spots: Array[Vector3] = [
		center + Vector3(-0.18, 0.78, -0.18),
		center + Vector3(0.18, 0.78, -0.18),
		center + Vector3(0.18, 0.78, 0.18),
		center + Vector3(-0.18, 0.78, 0.18),
	]
	return {
		"center": center,
		"color": table_col,
		"is_vip": false,
		"stools": stools,
		"stool_colors": stool_colors,
		"cash_spots": cash_spots,
	}


static func _make_vip_table_6(center: Vector3) -> Dictionary:
	var stools: Array[Vector3] = [
		center + Vector3(-0.46, 0.0, -0.68),
		center + Vector3(0.0, 0.0, -0.68),
		center + Vector3(0.46, 0.0, -0.68),
		center + Vector3(-0.46, 0.0, 0.68),
		center + Vector3(0.0, 0.0, 0.68),
		center + Vector3(0.46, 0.0, 0.68),
	]
	var c_crimson := Color("#8E2F2A")
	var c_teal := Color("#2F6A64")
	var stool_colors: Array[Color] = [c_crimson, c_teal, c_crimson, c_teal, c_crimson, c_teal]
	var cash_spots: Array[Vector3] = [
		center + Vector3(-0.35, 0.78, -0.18),
		center + Vector3(0.0, 0.78, -0.18),
		center + Vector3(0.35, 0.78, -0.18),
		center + Vector3(-0.35, 0.78, 0.18),
		center + Vector3(0.0, 0.78, 0.18),
		center + Vector3(0.35, 0.78, 0.18),
	]
	return {
		"center": center,
		"color": C_VIP_MARBLE,
		"is_vip": true,
		"stools": stools,
		"stool_colors": stool_colors,
		"cash_spots": cash_spots,
	}


static func _signs_for(s: int) -> Dictionary:
	match s:
		1, 2:
			return {"cart": "عربية الفول", "street": "فول وطعمية", "sub": "سخن طول اليوم"}
		3:
			return {"cart": "المحل الصغير", "street": "ملك الفول", "sub": "فول · طعمية · عيش"}
		4:
			return {"cart": "محل الحي", "street": "مطعم ملك الفول", "sub": "فول · طعمية · عيش"}
		5:
			return {"cart": "المطعم الشعبي", "street": "مطعم ملك الفول", "sub": "فول · طعمية · عيش"}
		6:
			return {"cart": "المطعم الكبير", "street": "مطعم ملك الفول", "sub": "فول · طعمية · عيش"}
		7:
			return {"cart": "فرع وسط البلد", "street": "مطعم ملك الفول", "sub": "فول · طعمية · عيش"}
		8:
			return {"cart": "فرع مصر الجديدة", "street": "مطعم ملك الفول", "sub": "فول · طعمية · عيش"}
		9:
			return {"cart": "فرع المعادي", "street": "مطعم ملك الفول", "sub": "فول · طعمية · عيش"}
		_:
			return {"cart": "السلسلة على النيل", "street": "مطعم ملك الفول", "sub": "فول · طعمية · عيش"}
