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
		"street_entry": street_entry,
		"street_exit": street_exit,
		"sign_cart": str(signs["cart"]),
		"sign_street": str(signs["street"]),
		"sign_sub": str(signs["sub"]),
		"city": str(signs.get("city", "القاهرة")),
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
