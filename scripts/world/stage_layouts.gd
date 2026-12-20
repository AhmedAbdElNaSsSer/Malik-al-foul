class_name StageLayouts
extends RefCounted

## Static layout coordinates, 5-tier visual mapping, and stage metadata for stages 1..16.
## Tier 1: stage 1 («عربية الفول»)
## Tier 2: stages 2-3 («محل شعبي»)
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
	if s <= 1:
		return 1
	if s <= 3:
		return 2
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
		return _get_stage_1_layout(s, signs)

	return _get_tier_shop_layout(s, tier, signs)


static func _get_stage_1_layout(s: int, signs: Dictionary) -> Dictionary:
	# Stage 1: Egyptian Hara Shaabi corner (no carpets/rugs, no tables/stools).
	# Camera sits in (-X, +Y, +Z) octant (azimuth -42 deg, elevation 35 deg):
	# - Left building («فرن الحاج سيد» + «صباح الفل») along z = -3.8 facing +Z
	# - Right building («مكوجي الأمانة») along x = +3.5 facing -X
	# - Alley between the two buildings at back-center
	# - Curbs along x = -4.2 and z = +3.8 meeting at bottom-center
	var counter_slots: Array[Vector3] = [
		Vector3(-0.35, 0.0, 0.55),
		Vector3(0.45, 0.0, 0.80),
		Vector3(1.20, 0.0, 1.05),
	]
	# Order matches economy.json Stage 1 pads:
	# [0] upgrade_bakery_speed, [1] upgrade_capacity, [2] upgrade_production_speed, [3] stage_1_transform
	# Placed as inlaid squares near the curb, aligned with the sidewalk grid.
	var pad_positions: Array[Vector3] = [
		Vector3(-2.65, 0.0, 2.75),
		Vector3(-1.10, 0.0, 2.95),
		Vector3(0.50, 0.0, 2.95),
		Vector3(-3.35, 0.0, 1.25),
	]
	var tables: Array = []
	var extra_stations: Dictionary = {
		"potato": {
			"pos": Vector3(-3.4, 0.0, -0.4),
			"standing": Vector3(-2.4, 0.0, -0.4),
		},
		"egg": {
			"pos": Vector3(-3.4, 0.0, 0.8),
			"standing": Vector3(-2.4, 0.0, 0.8),
		},
		"pickles": {
			"pos": Vector3(2.8, 0.0, -2.0),
			"standing": Vector3(2.0, 0.0, -2.0),
		},
		"platter": {
			"pos": Vector3(-3.4, 0.0, 1.8),
			"standing": Vector3(-2.4, 0.0, 1.8),
		},
		"delivery": {
			"pos": Vector3(2.8, 0.0, 2.0),
			"standing": Vector3(2.0, 0.0, 2.0),
		},
	}

	return {
		"stage": s,
		"tier": 1,
		"camera_use_ortho": true,
		"camera_distance": 40.0,
		"camera_ortho_size": 17.6,
		"camera_elevation_deg": 35.0,
		"camera_azimuth_deg": -42.0,
		"camera_target_y": 1.15,
		"camera_bias_xz": Vector2(-0.15, -0.35),
		"bounds_min_xz": Vector2(-3.8, -3.35),
		"bounds_max_xz": Vector2(3.05, 3.30),
		"player_spawn": Vector3(-1.85, 0.0, 0.65),
		"bakery_pos": Vector3(-2.75, 0.0, -2.55),
		"bakery_standing": Vector3(-2.65, 0.0, -1.45),
		"cart_pos": Vector3(-0.35, 0.0, -1.55),
		"cook_spot": Vector3(-0.35, 0.0, -0.50),
		"cart_compact_z": 1.05,
		"cart_zone_spread": 0.62,
		"taameya_pos": Vector3(1.80, 0.0, -0.70),
		"taameya_standing": Vector3(1.25, 0.0, 0.30),
		"trash_pos": Vector3(-3.65, 0.0, -0.55),
		"counter_slots": counter_slots,
		"counter_serve_spot": Vector3(-0.30, 0.0, 0.15),
		"counter_serve_radius": 1.35,
		"counter_yaw": PI,
		"cash_drop_spot": Vector3(-0.95, 0.04, 0.15),
		"waiting_area_center": Vector3(0.45, 0.0, 0.80),
		"table_approach": Vector3(0.45, 0.0, 1.50),
		"table_wait_spot": Vector3(0.45, 0.0, 1.80),
		"tables": tables,
		"table_count": 0,
		"extra_stations": extra_stations,
		"pad_positions": pad_positions,
		"street_entry": Vector3(2.8, 0.0, 3.5),
		"street_exit": Vector3(-4.0, 0.0, 3.5),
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


static func _tables_for_tier_1() -> Array:
	var c0 := Vector3(2.0, 0.0, -0.3)
	var c1 := Vector3(2.0, 0.0, 1.9)
	return [
		{
			"center": c0,
			"color": C_TABLE_CREAM,
			"is_vip": false,
			"stools": [
				c0 + Vector3(-0.35, 0.0, -0.56),
				c0 + Vector3(-0.55, 0.0, 0.42),
				c0 + Vector3(0.58, 0.0, 0.15),
			],
			"stool_colors": [C_STOOL_BLUE, C_STOOL_RED, C_STOOL_BLUE],
			"cash_spots": [
				c0 + Vector3(-0.15, 0.72, -0.22),
				c0 + Vector3(-0.20, 0.72, 0.18),
				c0 + Vector3(0.22, 0.72, 0.08),
			],
		},
		{
			"center": c1,
			"color": C_TABLE_CREAM,
			"is_vip": false,
			"stools": [
				c1 + Vector3(-0.55, 0.0, 0.12),
				c1 + Vector3(0.52, 0.0, -0.30),
				c1 + Vector3(0.15, 0.0, 0.50),
			],
			"stool_colors": [C_STOOL_RED, C_STOOL_RED, C_STOOL_RED],
			"cash_spots": [
				c1 + Vector3(-0.20, 0.72, 0.05),
				c1 + Vector3(0.18, 0.72, -0.14),
				c1 + Vector3(0.06, 0.72, 0.20),
			],
		},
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
		1:
			return {"cart": "عربية الفول", "street": "فول وطعمية", "sub": "سخن طول اليوم"}
		2:
			return {"cart": "الكشك", "street": "ملك الفول", "sub": "فول · طعمية · عيش"}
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
