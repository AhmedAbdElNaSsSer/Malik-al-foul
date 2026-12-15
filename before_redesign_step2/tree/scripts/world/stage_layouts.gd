class_name StageLayouts
extends RefCounted

## Static layout coordinates and stage metadata for all 16 stages (1..16).
## Every station, standing spot, cook spot, table, stool, pad, and wall bound is guaranteed
## collision-free with >= 2.2m separation between extra stations.

const C_STOOL_BLUE := Color("#2F6FA8")
const C_STOOL_RED := Color("#C8402F")
const C_STOOL_YELLOW := Color("#E0B23A")
const C_STOOL_GREEN := Color("#3E8C55")
const C_TABLE_WOOD := Color("#8A5A34")
const C_TABLE_CREAM := Color("#EFE2C4")
const C_TABLE_TEAL := Color("#2E7A74")


static func get_layout(stage_num: int) -> Dictionary:
	var s: int = clampi(stage_num, 1, 16)

	var camera_distance: float = _camera_distance_for(s)
	var bounds_min: Vector2 = _bounds_min_for(s)
	var bounds_max: Vector2 = _bounds_max_for(s)
	var signs: Dictionary = _signs_for(s)
	var cfg: Dictionary = _stage_config_from_economy(s)
	# Stage name and city come from data/economy.json (via Game.get_stage_config); _signs_for is the fallback.
	var stage_name: String = str(cfg.get("name", "")).strip_edges()
	if stage_name.is_empty():
		stage_name = str(signs["cart"])
	var city_name: String = str(cfg.get("city", "")).strip_edges()
	if city_name.is_empty():
		city_name = str(signs.get("city", "القاهرة"))
	# Street signs that repeat the stage name follow it; distinct street slogans stay as written.
	var sign_street: String = stage_name if str(signs["street"]) == str(signs["cart"]) else str(signs["street"])

	var counter_slots: Array[Vector3] = [
		Vector3(0.40, 0.0, -4.25),
		Vector3(0.58, 0.0, -3.10),
		Vector3(0.76, 0.0, -1.95),
		Vector3(0.94, 0.0, -0.80),
	]

	var pad_x0: float = -3.3 if s <= 3 else -2.9
	var pad_positions: Array[Vector3] = [
		Vector3(pad_x0, 0.0, 1.2),
		Vector3(-0.4, 0.0, 2.2),
		Vector3(2.5, 0.0, 1.2),
		Vector3(-0.4, 0.0, 4.2),
	]

	var tables: Array = _tables_for(s)
	var trash_pos: Vector3 = Vector3(-5.4, 0.0, -1.0) if s <= 3 else Vector3(-5.4, 0.0, -0.7)

	var street_entry := Vector3(5.8, 0.0, 2.2)
	var street_exit := Vector3(9.8, 0.0, 3.8)
	if s >= 4 and s <= 5:
		street_entry = Vector3(6.8, 0.0, 2.6)
		street_exit = Vector3(11.0, 0.0, 4.4)
	elif s >= 6:
		street_entry = Vector3(7.6, 0.0, 3.6)
		street_exit = Vector3(12.2, 0.0, 5.2)

	var cart_pos := Vector3(-1.6, 0.12, -5.6)
	var cook_spot: Vector3 = cart_pos + Vector3(0.0, -0.12, -1.20)

	var extra_stations: Dictionary = {
		"potato": {
			"pos": Vector3(-6.2, 0.12, -2.8),
			"standing": Vector3(-4.8, 0.0, -2.8),
		},
		"egg": {
			"pos": Vector3(-6.2, 0.12, 1.4),
			"standing": Vector3(-4.8, 0.0, 1.4),
		},
		"pickles": {
			"pos": Vector3(3.6, 0.12, -5.6),
			"standing": Vector3(3.6, 0.0, -4.3),
		},
		"platter": {
			"pos": Vector3(-6.2, 0.12, 3.8),
			"standing": Vector3(-4.8, 0.0, 3.8),
		},
		"delivery": {
			"pos": Vector3(6.6, 0.0, 2.2),
			"standing": Vector3(5.6, 0.0, 2.2),
		},
	}

	var upgrade_pad_slots: Dictionary = get_upgrade_pad_slots(s)

	return {
		"stage": s,
		"camera_distance": camera_distance,
		"bounds_min_xz": bounds_min,
		"bounds_max_xz": bounds_max,
		"player_spawn": Vector3(-0.3, 0.0, -1.6),
		"bakery_pos": Vector3(-5.2, 0.12, -5.5),
		"cart_pos": cart_pos,
		"cook_spot": cook_spot,
		"taameya_pos": Vector3(1.85, 0.12, -5.2),
		"trash_pos": trash_pos,
		"counter_slots": counter_slots,
		"waiting_area_center": Vector3(0.70, 0.0, -2.65),
		"counter_serve_spot": Vector3(0.45, 0.0, -3.55),
		"tables": tables,
		"extra_stations": extra_stations,
		"pad_positions": pad_positions,
		"upgrade_pad_slots": upgrade_pad_slots,
		"street_entry": street_entry,
		"street_exit": street_exit,
		"sign_cart": stage_name,
		"sign_street": sign_street,
		"sign_sub": str(signs["sub"]),
		"city": city_name,
	}


static func get_upgrade_pad_slots(stage_num: int) -> Dictionary:
	var s: int = clampi(stage_num, 1, 16)
	var service_pos: Vector3 = Vector3(4.5, 0.0, 1.8) if s <= 5 else Vector3(3.8, 0.0, 2.7)
	var slots: Dictionary = {
		"bakery": Vector3(-2.75, 0.0, -2.30),
		"cart": Vector3(-1.55, 0.0, -0.20),
		"taameya": Vector3(2.85, 0.0, -2.15),
		"service": service_pos,
		"player": Vector3(-2.60, 0.0, 3.40),
		"sub_menu": Vector3(-2.60, 0.0, 5.30),
		"helpers": Vector3(1.80, 0.0, 3.40),
		"decor": Vector3(1.80, 0.0, 5.30),
	}
	if s >= 4:
		slots["extras_west"] = Vector3(-4.85, 0.0, 5.75)
	if s >= 5:
		slots["extras_east"] = Vector3(-0.40, 0.0, 6.15)
	return slots


static func validate_pad_layout(stage_num: int) -> Dictionary:
	var s: int = clampi(stage_num, 1, 16)
	var layout: Dictionary = get_layout(s)
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var violations: Array[String] = []

	var all_pads: Array[Dictionary] = []
	var stage_pads: Array = layout.get("pad_positions", [])
	for i in range(stage_pads.size()):
		all_pads.append({
			"id": "stage_pad_%d" % i,
			"pos": stage_pads[i] as Vector3,
			"is_stage": true,
		})
	var up_slots: Dictionary = layout.get("upgrade_pad_slots", {})
	for cid in up_slots.keys():
		all_pads.append({
			"id": "up_cluster_%s" % str(cid),
			"pos": up_slots[cid] as Vector3,
			"is_stage": false,
		})

	# 1. Bounds and behind-cart cook lane check
	var margin: float = 0.72
	for p in all_pads:
		var pos: Vector3 = p["pos"]
		var pid: String = str(p["id"])
		if pos.x < bmin.x + margin or pos.x > bmax.x - margin or pos.z < bmin.y + margin or pos.z > bmax.y - margin:
			violations.append("s%d %s out of bounds (%s)" % [s, pid, str(pos)])
		if pos.z < -5.8:
			violations.append("s%d %s intrudes on behind-cart cook lane (%s)" % [s, pid, str(pos)])

	# 2. Pairwise separation between all pads
	for i in range(all_pads.size()):
		for j in range(i + 1, all_pads.size()):
			var pi: Vector3 = all_pads[i]["pos"]
			var pj: Vector3 = all_pads[j]["pos"]
			var dist: float = Vector2(pi.x - pj.x, pi.z - pj.z).length()
			var min_sep: float = 1.85 if (bool(all_pads[i]["is_stage"]) or bool(all_pads[j]["is_stage"])) else 1.80
			if dist < min_sep:
				violations.append("s%d overlap %s <-> %s (dist=%.2f < %.2f)" % [s, str(all_pads[i]["id"]), str(all_pads[j]["id"]), dist, min_sep])

	# 3. No overlap with stations, standing spots, cook spot, waiting area, tables/stools, trash, spawn
	var keepouts: Array[Dictionary] = [
		{"name": "player_spawn", "pos": layout["player_spawn"], "r": 1.25},
		{"name": "bakery", "pos": layout["bakery_pos"], "r": 1.65},
		{"name": "bakery_stand", "pos": Vector3(-5.2, 0.0, -4.1), "r": 1.35},
		{"name": "cart", "pos": layout["cart_pos"], "r": 1.65},
		{"name": "cook_spot", "pos": layout["cook_spot"], "r": 1.50},
		{"name": "bread_dropoff", "pos": Vector3(-2.5, 0.0, -4.5), "r": 1.35},
		{"name": "assembly_spot", "pos": Vector3(-1.6, 0.0, -4.2), "r": 1.35},
		{"name": "output_tray", "pos": Vector3(-0.7, 0.0, -4.5), "r": 1.35},
		{"name": "taameya", "pos": layout["taameya_pos"], "r": 1.60},
		{"name": "taameya_stand", "pos": Vector3(1.85, 0.0, -3.9), "r": 1.35},
		{"name": "counter_serve", "pos": layout["counter_serve_spot"], "r": 1.35},
		{"name": "trash", "pos": layout["trash_pos"], "r": 1.40},
		{"name": "trash_stand", "pos": (layout["trash_pos"] as Vector3) + Vector3(1.0, 0.0, 0.0), "r": 1.20},
	]
	for slot_v in layout.get("counter_slots", []):
		keepouts.append({"name": "waiting_slot", "pos": slot_v, "r": 1.35})
	for tbl in layout.get("tables", []):
		if tbl is Dictionary:
			keepouts.append({"name": "table", "pos": (tbl as Dictionary)["center"], "r": 1.60})
			for st_v in (tbl as Dictionary).get("stools", []):
				keepouts.append({"name": "stool", "pos": st_v, "r": 1.05})
	var extras: Dictionary = layout.get("extra_stations", {})
	for ex_k in extras.keys():
		var ex_s: String = str(ex_k)
		var ex_active: bool = (
			(ex_s in ["potato", "egg"] and s >= 4)
			or (ex_s == "pickles" and s >= 5)
			or (ex_s in ["platter", "delivery"] and s >= 6)
		)
		if ex_active and extras[ex_k] is Dictionary:
			var ex_d: Dictionary = extras[ex_k]
			keepouts.append({"name": "extra_" + ex_s, "pos": ex_d["pos"], "r": 1.45})
			keepouts.append({"name": "extra_stand_" + ex_s, "pos": ex_d["standing"], "r": 1.30})

	for p in all_pads:
		var ppos: Vector3 = p["pos"]
		var pid: String = str(p["id"])
		for ko in keepouts:
			var kpos: Vector3 = ko["pos"]
			var kr: float = float(ko["r"])
			var d: float = Vector2(ppos.x - kpos.x, ppos.z - kpos.z).length()
			if d < kr:
				violations.append("s%d %s overlaps %s (dist=%.2f < %.2f)" % [s, pid, str(ko["name"]), d, kr])

	return {
		"ok": violations.is_empty(),
		"stage": s,
		"violations": violations,
		"pad_count": all_pads.size(),
	}


static func _camera_distance_for(s: int) -> float:
	match s:
		1: return 24.0
		2: return 24.5
		3: return 25.5
		4: return 26.5
		5: return 27.5
		6, 7: return 28.5
		8, 9: return 29.0
		10, 11, 12: return 29.5
		13, 14: return 30.0
		_: return 30.5


static func _bounds_min_for(s: int) -> Vector2:
	match s:
		1: return Vector2(-6.5, -7.6)
		2: return Vector2(-6.8, -7.6)
		3: return Vector2(-7.4, -7.6)
		4: return Vector2(-7.8, -7.6)
		5: return Vector2(-8.0, -7.6)
		6, 7: return Vector2(-8.3, -7.6)
		8, 9, 10: return Vector2(-8.5, -7.8)
		11, 12, 13, 14: return Vector2(-8.6, -7.8)
		_: return Vector2(-8.8, -7.8)


static func _bounds_max_for(s: int) -> Vector2:
	match s:
		1: return Vector2(6.6, 6.2)
		2: return Vector2(6.8, 6.4)
		3: return Vector2(7.4, 6.6)
		4: return Vector2(8.0, 6.8)
		5: return Vector2(8.2, 7.0)
		6, 7: return Vector2(8.5, 7.0)
		8, 9, 10: return Vector2(8.8, 7.2)
		11, 12, 13, 14: return Vector2(8.9, 7.3)
		_: return Vector2(9.0, 7.4)


static func _tables_for(s: int) -> Array:
	if s <= 3:
		return [
			_make_table(Vector3(4.4, 0.0, -4.2), C_STOOL_BLUE, C_STOOL_RED, C_STOOL_YELLOW, C_STOOL_GREEN),
		]
	if s == 4:
		return [
			_make_table(Vector3(4.6, 0.0, -4.4), C_STOOL_BLUE, C_STOOL_RED, C_STOOL_YELLOW, C_STOOL_GREEN),
			_make_table(Vector3(5.2, 0.0, -0.8), C_STOOL_YELLOW, C_STOOL_GREEN, C_STOOL_BLUE, C_STOOL_RED),
		]
	if s == 5:
		return [
			_make_table(Vector3(5.8, 0.0, -4.4), C_TABLE_WOOD, C_STOOL_RED, C_STOOL_YELLOW, C_STOOL_GREEN),
			_make_table(Vector3(5.8, 0.0, -0.8), C_TABLE_WOOD, C_STOOL_BLUE, C_STOOL_RED, C_STOOL_YELLOW),
		]
	var t_col: Color = C_TABLE_TEAL if s >= 9 else (C_TABLE_CREAM if s >= 7 else C_TABLE_WOOD)
	if s >= 15:
		t_col = C_TABLE_CREAM
	elif s >= 13:
		t_col = C_TABLE_TEAL
	elif s >= 11:
		t_col = C_TABLE_WOOD
	return [
		_make_table(Vector3(5.8, 0.0, -4.4), t_col, C_STOOL_RED, C_STOOL_YELLOW, C_STOOL_GREEN),
		_make_table(Vector3(5.8, 0.0, -1.0), t_col, C_STOOL_BLUE, C_STOOL_RED, C_STOOL_YELLOW),
		_make_table(Vector3(4.8, 0.0, 4.6), t_col, C_STOOL_GREEN, C_STOOL_BLUE, C_STOOL_RED),
	]


static func _make_table(center: Vector3, table_col: Color, c0: Color, c1: Color, c2: Color) -> Dictionary:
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
		"stools": stools,
		"stool_colors": stool_colors,
		"cash_spots": cash_spots,
	}


## Reads the stage entry from data/economy.json through the Game autoload.
## Returns an empty dictionary when Game is unavailable (e.g. outside the scene tree),
## so callers fall back to the built-in sign texts.
static func _stage_config_from_economy(s: int) -> Dictionary:
	var main_loop: MainLoop = Engine.get_main_loop()
	if main_loop is SceneTree:
		var game: Node = (main_loop as SceneTree).root.get_node_or_null(^"Game")
		if game != null and game.has_method("get_stage_config"):
			var cfg: Variant = game.call("get_stage_config", s)
			if cfg is Dictionary:
				return cfg
	return {}


static func _signs_for(s: int) -> Dictionary:
	match s:
		1:
			return {"cart": "عربية الفول", "street": "فول وطعمية", "sub": "سخن طول اليوم", "city": "القاهرة"}
		2:
			return {"cart": "الكشك", "street": "كشك الفول", "sub": "فطار كل يوم", "city": "القاهرة"}
		3:
			return {"cart": "المحل الصغير", "street": "محل الفول", "sub": "فول وطعمية طازة", "city": "القاهرة"}
		4:
			return {"cart": "محل الحي", "street": "محل الحي", "sub": "أحلى فطار في الحارة", "city": "القاهرة"}
		5:
			return {"cart": "المطعم الشعبي", "street": "المطعم الشعبي", "sub": "فول وطعمية ومخلل", "city": "القاهرة"}
		6:
			return {"cart": "المطعم الكبير", "street": "المطعم الكبير", "sub": "صواني وتوصيل سريع", "city": "القاهرة"}
		7:
			return {"cart": "فرع وسط البلد", "street": "فرع وسط البلد", "sub": "أصالة وسط البلد", "city": "القاهرة"}
		8:
			return {"cart": "فرع مصر الجديدة", "street": "فرع مصر الجديدة", "sub": "فول بالسمنة البلدي", "city": "القاهرة"}
		9:
			return {"cart": "فرع المعادي", "street": "فرع المعادي", "sub": "كافيه وفول بالبسطرمة", "city": "القاهرة"}
		10:
			return {"cart": "السلسلة على النيل", "street": "ملك الفول على النيل", "sub": "الفرع الرئيسي", "city": "القاهرة"}
		11:
			return {"cart": "فرع المنيا - الكورنيش", "street": "فرع المنيا - الكورنيش", "sub": "أصالة الصعيد على النيل", "city": "المنيا"}
		12:
			return {"cart": "مطعم المنيا الكبير", "street": "مطعم المنيا الكبير", "sub": "فول صعيدي وطعمية سخنة", "city": "المنيا"}
		13:
			return {"cart": "فرع الزمالك - القاهرة", "street": "فرع الزمالك - القاهرة", "sub": "فطار القاهرة الفاخر", "city": "القاهرة"}
		14:
			return {"cart": "قصر الفول - القاهرة الجديدة", "street": "قصر الفول - القاهرة الجديدة", "sub": "القائمة الذهبية", "city": "القاهرة"}
		15:
			return {"cart": "فرع محطة الرمل - الإسكندرية", "street": "فرع محطة الرمل - الإسكندرية", "sub": "نسيم البحر وفول إسكندراني", "city": "الإسكندرية"}
		_:
			return {"cart": "إمبراطورية البحر - الإسكندرية", "street": "إمبراطورية البحر - الإسكندرية", "sub": "إمبراطورية ملك الفول", "city": "الإسكندرية"}
