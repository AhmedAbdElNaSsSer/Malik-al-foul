extends Node3D
## Root coordinator for core gameplay loop:
## - Global zero-allocation closest-zone-wins arbitrator (Task 0 Radius Fix)
## - BakeryStation + TaameyaStation -> CookingStation (Bread Drop-off, Assembly, Output Tray)
## - ExtraStations (potato, egg, pickles, platter) for Stages 4+
## - CustomerManager (Counter Queue -> Multiple Tables/Stools -> Cash on Table) + CashManager + TrashBin + GuideArrow.

const BakeryStationScript := preload("res://scripts/loop/bakery_station.gd")
const TaameyaStationScript := preload("res://scripts/loop/taameya_station.gd")
const CookingStationScript := preload("res://scripts/loop/cooking_station.gd")
const CustomerManagerScript := preload("res://scripts/loop/customer_manager.gd")
const CashManagerScript := preload("res://scripts/loop/cash_manager.gd")
const TrashBinScript := preload("res://scripts/loop/trash_bin.gd")
const GuideArrowScript := preload("res://scripts/loop/guide_arrow.gd")
const ExtraStationScript := preload("res://scripts/loop/extra_station.gd")
const DeliveryStationScript := preload("res://scripts/loop/delivery_station.gd")

const STAGE_LAYOUTS_PATH := "res://scripts/world/stage_layouts.gd"
const EXTRA_KINDS: Array[String] = ["potato", "egg", "pickles", "platter"]

signal cash_collected(amount: int, world_pos: Vector3)

@onready var bakery_station: BakeryStationScript = $BakeryStation
@onready var taameya_station: TaameyaStationScript = $TaameyaStation
@onready var cooking_station: CookingStationScript = $CookingStation
@onready var customer_manager: CustomerManagerScript = $CustomerManager
@onready var cash_manager: CashManagerScript = $CashManager
@onready var trash_bin: TrashBinScript = $TrashBin
@onready var guide_arrow: GuideArrowScript = $GuideArrow

var _extra_stations: Dictionary = {}
var _shop_markers: Dictionary = {}
var _delivery_station: DeliveryStationScript = null
var _player: Node3D
var _stage_layouts_script: Script = null

# Zero-allocation closest-zone arbitrator storage
var _zone_ids: PackedStringArray = PackedStringArray()
var _zone_positions: PackedVector3Array = PackedVector3Array()
var _zone_radii_sq: PackedFloat32Array = PackedFloat32Array()
var _counter_serve_area := PackedVector2Array()
var _active_zone_id: String = ""


func _ready() -> void:
	if not is_in_group("loop"):
		add_to_group("loop")

	if ResourceLoader.exists(STAGE_LAYOUTS_PATH):
		var res := load(STAGE_LAYOUTS_PATH)
		if res is Script:
			_stage_layouts_script = res as Script

	_ensure_extra_stations()
	_ensure_delivery_station()

	if customer_manager != null and cash_manager != null:
		if not customer_manager.payment_dropped.is_connected(_on_payment_dropped):
			customer_manager.payment_dropped.connect(_on_payment_dropped)

	if cash_manager != null:
		if not cash_manager.cash_collected.is_connected(_on_cash_collected):
			cash_manager.cash_collected.connect(_on_cash_collected)

	var game := get_node_or_null("/root/Game")
	if game != null:
		if game.has_signal("stage_changed") and not game.is_connected("stage_changed", _on_stage_changed):
			game.connect("stage_changed", _on_stage_changed)
		if game.has_signal("pad_completed") and not game.is_connected("pad_completed", _on_pad_completed):
			game.connect("pad_completed", _on_pad_completed)
		if game.has_signal("helper_unlocked") and not game.is_connected("helper_unlocked", _on_helper_unlocked):
			game.connect("helper_unlocked", _on_helper_unlocked)
		var stage_num := 1
		if game.has_method("get_stage_number"):
			stage_num = maxi(1, int(game.call("get_stage_number")))
		_apply_stage_layout(stage_num)
	else:
		_apply_stage_layout(1)

	if guide_arrow != null:
		guide_arrow.configure(
			bakery_station,
			taameya_station,
			cooking_station,
			customer_manager,
			cash_manager,
			trash_bin
		)


func _physics_process(_delta: float) -> void:
	var p := _get_player()
	if p == null:
		_active_zone_id = ""
		return

	var px: float = p.global_position.x
	var pz: float = p.global_position.z
	var best_sq: float = INF
	var best_id: String = ""
	var count: int = _zone_ids.size()

	for i in count:
		var zpos: Vector3 = _zone_positions[i]
		var dx: float = px - zpos.x
		var dz: float = pz - zpos.z
		var dsq: float = dx * dx + dz * dz
		if not _counter_serve_area.is_empty() and _zone_ids[i] == "counter_serve":
			if not Geometry2D.is_point_in_polygon(Vector2(px, pz), _counter_serve_area):
				continue
			# The cart plates overlap the sidewalk. Only a ready order takes
			# priority over the nearest drop-off, assembly or pickup spot.
			var item := customer_manager.get_front_ordered_item()
			if not item.is_empty() and p.get_stack_count(item) > 0:
				_active_zone_id = "counter_serve"
				return
		if dsq <= _zone_radii_sq[i] and dsq < best_sq:
			best_sq = dsq
			best_id = _zone_ids[i]

	if not _shop_markers.is_empty() and _active_zone_id != best_id:
		if _shop_markers.has(_active_zone_id):
			_shop_markers[_active_zone_id].visible = false
		if _shop_markers.has(best_id):
			_shop_markers[best_id].visible = true
	_active_zone_id = best_id


# ---------------------------------------------------------------------------
# Global Zone Arbitrator API
# ---------------------------------------------------------------------------

func register_zone(zone_id: String, pos: Vector3, radius: float) -> void:
	if zone_id.is_empty():
		return
	var r_sq := radius * radius
	var count := _zone_ids.size()
	for i in count:
		if _zone_ids[i] == zone_id:
			_zone_positions[i] = pos
			_zone_radii_sq[i] = r_sq
			return
	_zone_ids.append(zone_id)
	_zone_positions.append(pos)
	_zone_radii_sq.append(r_sq)


func unregister_zone(zone_id: String) -> void:
	var count := _zone_ids.size()
	for i in count:
		if _zone_ids[i] == zone_id:
			_zone_ids.remove_at(i)
			_zone_positions.remove_at(i)
			_zone_radii_sq.remove_at(i)
			if _active_zone_id == zone_id:
				_active_zone_id = ""
			return


func get_active_zone_id() -> String:
	return _active_zone_id


func is_zone_active(zone_id: String) -> bool:
	return not zone_id.is_empty() and _active_zone_id == zone_id


func is_any_zone_active(zone_ids: Array[String]) -> bool:
	if _active_zone_id.is_empty():
		return false
	for i in zone_ids.size():
		if zone_ids[i] == _active_zone_id:
			return true
	return false


# ---------------------------------------------------------------------------
# Helper Interaction Getters (CONTRACT_full.md)
# ---------------------------------------------------------------------------

func get_bakery() -> Node:
	return bakery_station


func get_taameya() -> Node:
	return taameya_station


func get_cooking() -> Node:
	return cooking_station


func get_customer_manager() -> Node:
	return customer_manager


func get_cash_manager() -> Node:
	return cash_manager


func get_extra_station(kind: String) -> Node:
	return _extra_stations.get(kind, null)


func get_delivery_station() -> Node:
	if _delivery_station != null and is_instance_valid(_delivery_station):
		return _delivery_station
	return get_node_or_null("DeliveryStation")


# ---------------------------------------------------------------------------
# Multi-Stage Setup & Reconfiguration
# ---------------------------------------------------------------------------

func _ensure_extra_stations() -> void:
	for kind in EXTRA_KINDS:
		var node_name := "%sStation" % kind.capitalize()
		var existing := get_node_or_null(node_name)
		var station: ExtraStationScript
		if existing is ExtraStationScript:
			station = existing as ExtraStationScript
		else:
			station = ExtraStationScript.new()
			station.name = node_name
			station.station_kind = kind
			add_child(station)
		_extra_stations[kind] = station


func _ensure_delivery_station() -> void:
	var existing := get_node_or_null("DeliveryStation")
	if existing is DeliveryStationScript:
		_delivery_station = existing as DeliveryStationScript
	else:
		_delivery_station = DeliveryStationScript.new()
		_delivery_station.name = "DeliveryStation"
		add_child(_delivery_station)


func _on_stage_changed(stage_number: int, _stage_name: String, _is_transformation: bool) -> void:
	_apply_stage_layout(stage_number)


func _on_pad_completed(_pad_id: String = "") -> void:
	_refresh_station_unlocks()


func _on_helper_unlocked(_helper_id: String = "", _level: int = 0) -> void:
	_refresh_station_unlocks()


func _refresh_station_unlocks() -> void:
	for kind in EXTRA_KINDS:
		var st: ExtraStationScript = _extra_stations.get(kind, null)
		if st != null:
			st.refresh_unlock_state()
	if _delivery_station != null:
		_delivery_station.refresh_unlock_state()


func _apply_stage_layout(stage_num: int) -> void:
	var layout := _fetch_stage_layout(stage_num)
	var hara: bool = layout.get("tier", 1) == 1
	var neighborhood := stage_num in [4, 5]
	var shop_counter: bool = layout.get("shop_counter", false)
	if guide_arrow != null:
		guide_arrow.shop_counter = shop_counter
	_counter_serve_area = layout.get("counter_serve_area", PackedVector2Array())

	if bakery_station != null and layout.has("bakery_pos"):
		bakery_station.global_position = layout["bakery_pos"]
		var brot: float = float(layout.get("bakery_rot_y", 0.0))
		bakery_station.rotation.y = brot
		if bakery_station.has_method("set_compact_stage1"):
			bakery_station.call("set_compact_stage1", hara or neighborhood, 1.90 if neighborhood else 3.24, stage_num == 5)
		if bakery_station.has_method("set_standing_offset"):
			if layout.has("bakery_standing") and layout["bakery_standing"] is Vector3:
				var world_off: Vector3 = (layout["bakery_standing"] as Vector3) - bakery_station.global_position
				var local_off: Vector3 = Basis(Vector3.UP, -brot) * world_off
				bakery_station.call("set_standing_offset", Vector3(local_off.x, world_off.y, local_off.z))
			else:
				bakery_station.call("set_standing_offset", Vector3(0.05, -bakery_station.global_position.y, 1.65))
		elif bakery_station.has_method("update_zones"):
			bakery_station.call("update_zones")

	if taameya_station != null and layout.has("taameya_pos"):
		taameya_station.global_position = layout["taameya_pos"]
		var trot: float = float(layout.get("taameya_rot_y", 0.0))
		taameya_station.rotation.y = trot
		if taameya_station.has_method("set_compact_stage1"):
			taameya_station.call("set_compact_stage1", hara or neighborhood)
		if taameya_station.has_method("set_standing_offset"):
			if layout.has("taameya_standing") and layout["taameya_standing"] is Vector3:
				var world_off: Vector3 = (layout["taameya_standing"] as Vector3) - taameya_station.global_position
				var local_off: Vector3 = Basis(Vector3.UP, -trot) * world_off
				taameya_station.call("set_standing_offset", Vector3(local_off.x, world_off.y, local_off.z))
			else:
				taameya_station.call("set_standing_offset", Vector3(0.15, -taameya_station.global_position.y, 1.35))
		elif taameya_station.has_method("update_zones"):
			taameya_station.call("update_zones")

	if cooking_station != null:
		var cpos: Variant = layout.get("cart_pos", layout.get("cooking_pos", null))
		if cpos is Vector3:
			cooking_station.global_position = cpos as Vector3
		cooking_station.rotation.y = float(layout.get("cart_yaw", 0.0))
		if cooking_station.has_method("set_cart_pots"):
			cooking_station.call("set_cart_pots", layout.get("cart_pots", []), shop_counter)
		if layout.has("cart_compact_z") and cooking_station.has_method("set_zone_z_offset"):
			cooking_station.call("set_zone_z_offset", float(layout["cart_compact_z"]), float(layout.get("cart_zone_spread", 0.85)))
		elif cooking_station.has_method("reset_default_zones"):
			cooking_station.call("reset_default_zones")
		elif cooking_station.has_method("update_zones"):
			cooking_station.call("update_zones")

	if trash_bin != null and layout.has("trash_pos"):
		trash_bin.global_position = layout["trash_pos"]
		if trash_bin.has_method("update_zones"):
			trash_bin.call("update_zones")

	var extra_cfg: Dictionary = layout.get("extra_stations", {})
	for kind in EXTRA_KINDS:
		var st: ExtraStationScript = _extra_stations.get(kind, null)
		if st == null:
			continue
		if extra_cfg.has(kind):
			var cfg_val: Variant = extra_cfg[kind]
			if cfg_val is Vector3:
				st.global_position = cfg_val as Vector3
			elif cfg_val is Dictionary:
				var d := cfg_val as Dictionary
				if d.has("pos") and d["pos"] is Vector3:
					st.global_position = d["pos"]
				var erot: float = float(d.get("rot_y", 0.0))
				st.rotation.y = erot
				if d.has("standing_offset") and d["standing_offset"] is Vector3:
					st.set_standing_offset(d["standing_offset"])
				elif d.has("standing") and d["standing"] is Vector3:
					var world_off: Vector3 = (d["standing"] as Vector3) - st.global_position
					var local_off: Vector3 = Basis(Vector3.UP, -erot) * world_off
					st.set_standing_offset(Vector3(local_off.x, -0.12, local_off.z))
		elif layout.has(kind + "_pos") and layout[kind + "_pos"] is Vector3:
			st.global_position = layout[kind + "_pos"]
		st.refresh_unlock_state()

	if _delivery_station != null:
		if extra_cfg.has("delivery"):
			var d_val: Variant = extra_cfg["delivery"]
			if d_val is Vector3:
				_delivery_station.global_position = d_val as Vector3
			elif d_val is Dictionary:
				var dd := d_val as Dictionary
				if dd.has("pos") and dd["pos"] is Vector3:
					_delivery_station.global_position = dd["pos"]
				var drot: float = float(dd.get("rot_y", 0.0))
				_delivery_station.rotation.y = drot
				if dd.has("standing_offset") and dd["standing_offset"] is Vector3:
					_delivery_station.set_standing_offset(dd["standing_offset"])
				elif dd.has("standing") and dd["standing"] is Vector3:
					var world_off: Vector3 = (dd["standing"] as Vector3) - _delivery_station.global_position
					var local_off: Vector3 = Basis(Vector3.UP, -drot) * world_off
					_delivery_station.set_standing_offset(Vector3(local_off.x, 0.0, local_off.z))
		_delivery_station.refresh_unlock_state()

	if customer_manager != null and customer_manager.has_method("configure_for_stage"):
		customer_manager.call("configure_for_stage", stage_num, layout)
	# Keep the shop floor clear except for the pickup currently underfoot.
	for ring in _shop_markers.values():
		ring.visible = true
	_shop_markers.clear()
	if neighborhood:
		_shop_markers = {
			"bakery": bakery_station.get_node("FloorRing"),
			"taameya_fryer": taameya_station.get_node("FloorRing"),
			"trash_bin": trash_bin.get_node("FloorRing"),
			"station_egg": get_extra_station("egg").get_node("FloorRing"),
			"station_potato": get_extra_station("potato").get_node("FloorRing"),
		}
		if stage_num == 5:
			_shop_markers["station_pickles"] = get_extra_station("pickles").get_node("FloorRing")
		for id in _shop_markers:
			_shop_markers[id].visible = id == _active_zone_id


func _fetch_stage_layout(stage_num: int) -> Dictionary:
	var base := _get_fallback_layout(stage_num)
	if _stage_layouts_script == null and ResourceLoader.exists(STAGE_LAYOUTS_PATH):
		var res := load(STAGE_LAYOUTS_PATH)
		if res is Script:
			_stage_layouts_script = res as Script
	if _stage_layouts_script != null and _stage_layouts_script.has_method("get_layout"):
		var ext: Variant = _stage_layouts_script.call("get_layout", stage_num)
		if ext is Dictionary:
			var ext_dict := ext as Dictionary
			for k in ext_dict.keys():
				base[k] = ext_dict[k]
	return base


func _get_fallback_layout(stage_num: int) -> Dictionary:
	var table_count := 1
	if stage_num >= 6:
		table_count = 3
	elif stage_num >= 4:
		table_count = 2

	var extra_positions: Dictionary = {
		"potato": {"pos": Vector3(-5.6, 0.12, -2.5), "standing_offset": Vector3(1.2, -0.12, 0.0)},
		"egg": {"pos": Vector3(-5.6, 0.12, 1.5), "standing_offset": Vector3(1.2, -0.12, 0.0)},
		"pickles": {"pos": Vector3(1.85, 0.12, 1.5), "standing_offset": Vector3(0.0, -0.12, -1.3)},
		"platter": {"pos": Vector3(-2.6, 0.12, 2.8), "standing_offset": Vector3(0.0, -0.12, -1.3)},
		"delivery": {"pos": Vector3(6.6, 0.0, 2.2), "standing": Vector3(5.6, 0.0, 2.2)},
	}

	if stage_num <= 2:
		return {
			"tier": 1,
			"bakery_pos": Vector3(-5.2, 0.12, -5.5),
			"cooking_pos": Vector3(-1.6, 0.12, -5.6),
			"taameya_pos": Vector3(1.85, 0.12, -5.2),
			"trash_pos": Vector3(-5.4, 0.0, -1.0),
			"counter_serve_pos": Vector3(0.45, 0.0, -3.55),
			"table_count": 1,
			"extra_stations": extra_positions,
		}

	var x_shift := 0.0 if stage_num <= 3 else (-0.4 if stage_num <= 6 else -0.6)
	return {
		"tier": 2,
		"bakery_pos": Vector3(-5.2 + x_shift, 0.12, -5.6),
		"cooking_pos": Vector3(-1.6 + x_shift, 0.12, -5.6),
		"taameya_pos": Vector3(1.85 + x_shift, 0.12, -5.2),
		"trash_pos": Vector3(-5.6 + x_shift, 0.0, 2.2),
		"counter_serve_pos": Vector3(0.45 + x_shift, 0.0, -3.55),
		"table_count": table_count,
		"extra_stations": extra_positions,
	}


func _on_payment_dropped(amount: int, drop_pos: Vector3) -> void:
	if cash_manager != null:
		cash_manager.spawn_cash(amount, drop_pos)


func _on_cash_collected(amount: int, world_pos: Vector3) -> void:
	cash_collected.emit(amount, world_pos)


func _get_player() -> Node3D:
	if _player != null and is_instance_valid(_player):
		return _player
	var tree := get_tree()
	if tree == null:
		return null
	var node := tree.get_first_node_in_group("player")
	if node is Node3D:
		_player = node as Node3D
	return _player
