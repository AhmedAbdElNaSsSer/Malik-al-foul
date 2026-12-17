class_name EnvTiers
extends RefCounted

## Parametric 5-tier shop environment builder for Tiers 2-5 (economy stages 2..16).
## Builds the kitchen (wide central corridor + 6 open/locked rooms), corridor mouth
## («تسليم أكل» counter + 1.5m open walk-through), dining hall, wide horizontal rug,
## front wall with 3.0m door gap, sidewalk/street, historic stone facade, and
## MultiMesh-batched furniture, planters, lanterns, and glow halos.

const StageLayoutsScript := preload("res://scripts/world/stage_layouts.gd")

const C_STONE := Color("#D3C1A0")
const C_STONE_LIGHT := Color("#DECDAE")
const C_STONE_DARK := Color("#B8A482")
const C_SHUTTER := Color("#4D6B57")
const C_AWN_GREEN := Color("#466E5A")
const C_AWN_CREAM := Color("#E4D9C2")
const C_IRON := Color("#2F2C2A")
const C_WOOD_DARK := Color("#5A3E2C")
const C_WOOD := Color("#7A563A")
const C_WOOD_LIGHT := Color("#9C754F")
const C_COPPER := Color("#A8673C")
const C_COPPER_DARK := Color("#7E4A2A")
const C_BRASS := Color("#B89452")
const C_BRASS_DARK := Color("#8C6E3A")
const C_GOLD := Color("#C9A24A")
const C_GOLD_DARK := Color("#9C7A34")
const C_TILE_CREAM := Color("#E2D5BA")
const C_TILE_TEAL := Color("#4E7A70")
const C_TILE_OCHRE := Color("#B48E58")
const C_TILE_RED := Color("#8C4A3C")
const C_GROUT := Color("#B2A58C")
const C_MARBLE := Color("#E2DCD0")
const C_MARBLE_VEIN := Color("#B9B2A6")
const C_STOOL_BLUE := Color("#4E6C86")
const C_STOOL_RED := Color("#9A4C3C")
const C_CRIMSON := Color("#8E2F2A")
const C_TEAL_VIP := Color("#2F6A64")
const C_SIGN_GREEN := Color("#2F4F45")
const C_SIGN_CREAM := Color("#EADFC6")
const C_HANDOFF_RED := Color("#9A2E24")
const C_HANDOFF_TXT := Color("#FFF1D2")
const C_RUG_RED := Color("#8A3D32")
const C_RUG_OCHRE := Color("#C09A5C")
const C_RUG_CREAM := Color("#E0D2B4")
const C_RUG_TEAL := Color("#3F5F58")
const C_SIDEWALK := Color("#B3A48C")
const C_CURB := Color("#C9B79A")
const C_ASPHALT := Color("#9A8B78")
const C_ASPHALT_LINE := Color("#D8CEB8")
const C_TERRACOTTA := Color("#C46A4A")
const C_LEAF := Color("#4F7F3E")
const C_LEAF_LIGHT := Color("#6E9C4E")
const C_LOCK_FLOOR := Color("#606264")
const C_LOCK_FLOOR_ALT := Color("#505254")
const C_LOCK_PAD := Color("#484A4D")
const C_WIN_PANE := Color("#2D3B3E")
const C_LANTERN_GLOW := Color("#F6CF86")
const C_BREAD := Color("#D9A75E")
const C_BOWL := Color("#E4DDD0")
const C_FUL_BROWN := Color("#6E3E22")

const FONT_TITLE_PATH := "res://assets/fonts/Lalezar-Regular.ttf"
const FONT_LABEL_PATH := "res://assets/fonts/Cairo-VariableFont_slnt,wght.ttf"

const WALL_THICK: float = 0.18
const INNER_WALL_THICK: float = 0.14
const PART_WALL_THICK: float = 0.12
const OUTER_KITCHEN_H: float = 1.00
const CORRIDOR_WALL_H: float = 0.88
const PART_WALL_H: float = 0.45
const DINING_WALL_H: float = 0.78

static var _tex_cache: Dictionary = {}


static func build(
	world: Node,
	root: Node3D,
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	glass: LowPolyBuilder,
	layout: Dictionary,
	mat_matte: StandardMaterial3D,
	mat_metal: StandardMaterial3D
) -> void:
	var s: int = int(layout.get("stage", 2))
	var tier: int = int(layout.get("tier", StageLayoutsScript.tier_for_stage(s)))
	var spec: Dictionary = StageLayoutsScript.get_tier_spec(tier)

	var half_w: float = float(spec["half_w"])
	var width: float = float(spec["width"])
	var rd: float = float(spec["rd"])
	var zd: float = float(spec["zd"])
	var z_front: float = float(spec["z_front"])
	var corridor_half: float = float(spec["corridor_half"])
	var door_w: float = float(spec["door_w"])
	var z_back: float = StageLayoutsScript.KITCHEN_BACK_Z

	_build_ground_and_street(root, matte, spec, z_back)
	_build_backdrop_facade(world, root, matte, metal, layout, spec, tier, z_back)
	_build_floors(root, matte, spec, tier, z_back)
	_build_kitchen_rooms_and_walls(world, root, matte, metal, glass, spec, tier, z_back, door_w)
	_build_corridor_mouth(world, root, matte, metal, tier, spec)
	_build_dining_hall_walls_and_rug(world, root, matte, metal, spec, tier)
	_build_sidewalk_and_exterior_props(root, matte, metal, spec, tier)
	_build_multimesh_props(root, layout, spec, tier, mat_matte, mat_metal)


static func is_room_open(station_id: String) -> bool:
	if station_id in ["assembly", "bakery", "taameya"]:
		return true
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var game := tree.root.get_node_or_null("Game")
		if game != null and game.has_method("is_station_unlocked"):
			return bool(game.call("is_station_unlocked", station_id))
	return false


# ==============================================================================
# GROUND, SIDEWALK & ASPHALT STREET
# ==============================================================================

static func _build_ground_and_street(root: Node3D, matte: LowPolyBuilder, spec: Dictionary, z_back: float) -> void:
	var half_w: float = float(spec["half_w"])
	var z_front: float = float(spec["z_front"])

	# Expansive stone-paved sidewalk surrounding the shop
	var sw_w: float = half_w * 2.0 + 18.0
	var sw_z_start: float = z_back - 10.0
	var sw_z_end: float = z_front + 1.90
	var sw_d: float = sw_z_end - sw_z_start
	var sw_center_z: float = (sw_z_start + sw_z_end) * 0.5
	var pave_tex: ImageTexture = _get_pave_tex("sw_pave", C_STONE_LIGHT, C_GROUT)
	_add_floor_quad(root, "SidewalkFloor", Vector3(0.0, -0.008, sw_center_z), Vector2(sw_w, sw_d), pave_tex, Vector2(sw_w * 0.45, sw_d * 0.45))

	# Raised sidewalk curb along the front street edge
	matte.add_box_grounded(Vector3(sw_w, 0.08, 0.22), C_CURB, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.06, z_front + 1.90)))

	# Asphalt street in front (+Z)
	var street_d: float = 12.0
	var street_center_z: float = sw_z_end + street_d * 0.5
	matte.add_box_grounded(Vector3(sw_w, 0.04, street_d), C_ASPHALT, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.08, street_center_z)))

	# Dashed road lane markings
	var dash_z: float = sw_z_end + 3.4
	var x_cur: float = -half_w - 6.0
	while x_cur <= half_w + 6.0:
		matte.add_box_grounded(Vector3(1.15, 0.015, 0.14), C_ASPHALT_LINE, Transform3D(Basis.IDENTITY, Vector3(x_cur, -0.045, dash_z)))
		x_cur += 2.30


# ==============================================================================
# HISTORIC STONE FACADE BEHIND KITCHEN (z < -5.0)
# ==============================================================================

static func _build_backdrop_facade(
	_world: Node,
	root: Node3D,
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	layout: Dictionary,
	spec: Dictionary,
	tier: int,
	z_back: float
) -> void:
	var half_w: float = float(spec["half_w"])
	var width: float = float(spec["width"])
	var facade_w: float = width + 2.8
	var facade_h: float = 8.4
	var facade_d: float = 3.6
	var fz_center: float = z_back - facade_d * 0.5 - 0.10
	var front_face_z: float = z_back - 0.10

	# Main limestone block + cornice + plinth
	matte.add_box_grounded(Vector3(facade_w, facade_h, facade_d), C_STONE, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, fz_center)))
	matte.add_box_grounded(Vector3(facade_w + 0.18, 0.20, facade_d + 0.18), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(0.0, facade_h, fz_center)))
	matte.add_box_grounded(Vector3(facade_w + 0.12, 0.14, facade_d + 0.12), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.85, fz_center)))
	matte.add_box_grounded(Vector3(facade_w + 0.12, 0.14, facade_d + 0.12), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(0.0, 6.20, fz_center)))

	# Subtle stone wall texture overlay on the front face
	var stone_tex: ImageTexture = _get_stone_tex("facade_stone", C_STONE, C_STONE_LIGHT, C_STONE_DARK)
	_add_vertical_quad(root, "FacadeStoneTex", Vector3(0.0, facade_h * 0.5, front_face_z + 0.008), Vector2(facade_w, facade_h), 0.0, stone_tex, Vector2(facade_w / 3.0, facade_h / 3.0))

	# Vertical stone pilasters
	var pilaster_count: int = 4 if tier <= 3 else 5
	for i: int in range(pilaster_count):
		var t: float = float(i) / float(pilaster_count - 1)
		var px: float = lerpf(-facade_w * 0.46, facade_w * 0.46, t)
		matte.add_box_grounded(Vector3(0.28, facade_h, 0.12), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(px, 0.0, front_face_z + 0.04)))

	# Upper shuttered windows (2 rows x cols)
	var win_cols: Array[float] = []
	if tier <= 2:
		win_cols = [-3.4, -1.15, 1.15, 3.4]
	elif tier == 3:
		win_cols = [-4.2, -1.45, 1.45, 4.2]
	else:
		win_cols = [-5.1, -2.55, 0.0, 2.55, 5.1]

	for row_y: float in [4.95, 7.10]:
		for wx: float in win_cols:
			_add_facade_window(matte, Vector3(wx, row_y, front_face_z + 0.02))

	# Ground-floor flanking shuttered windows outside kitchen width
	for side_s: float in [-1.0, 1.0]:
		_add_facade_window(matte, Vector3(side_s * (half_w + 0.72), 2.15, front_face_z + 0.02))

	# Khedivial iron balcony across the 2nd floor
	var bal_w: float = width + 0.6
	var bal_y: float = 3.92
	var bal_z: float = front_face_z + 0.36
	matte.add_box_grounded(Vector3(bal_w, 0.12, 0.76), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(0.0, bal_y, bal_z)))
	metal.add_box_grounded(Vector3(bal_w, 0.05, 0.05), C_IRON, Transform3D(Basis.IDENTITY, Vector3(0.0, bal_y + 0.74, front_face_z + 0.71)))
	metal.add_box_grounded(Vector3(bal_w, 0.04, 0.04), C_IRON, Transform3D(Basis.IDENTITY, Vector3(0.0, bal_y + 0.14, front_face_z + 0.71)))
	var post_n: int = int(round(bal_w / 0.38))
	for p_i: int in range(post_n + 1):
		var px: float = lerpf(-bal_w * 0.49, bal_w * 0.49, float(p_i) / float(post_n))
		metal.add_box_grounded(Vector3(0.035, 0.66, 0.035), C_IRON, Transform3D(Basis.IDENTITY, Vector3(px, bal_y + 0.10, front_face_z + 0.71)))

	# Striped awning above the kitchen (#466E5A / #E4D9C2)
	var awn_w: float = width - 0.20
	var stripe_w: float = 0.42
	var stripe_count: int = maxi(10, int(round(awn_w / stripe_w)))
	var actual_sw: float = awn_w / float(stripe_count)
	var awn_tilt := Basis(Vector3.RIGHT, 0.26)
	var awn_y: float = 3.12
	var awn_z: float = front_face_z + 0.68
	for i: int in range(stripe_count):
		var sx: float = -awn_w * 0.5 + actual_sw * (float(i) + 0.5)
		var scol: Color = C_AWN_GREEN if (i % 2 == 0) else C_AWN_CREAM
		matte.add_box_centered(Vector3(actual_sw + 0.005, 0.06, 1.38), scol, Transform3D(awn_tilt, Vector3(sx, awn_y, awn_z)))
		# Scallop fringe triangles at front edge
		var edge_y: float = awn_y - 0.18
		var edge_z: float = front_face_z + 1.34
		matte.add_box_centered(Vector3(actual_sw + 0.004, 0.16, 0.04), scol, Transform3D(Basis.IDENTITY, Vector3(sx, edge_y - 0.08, edge_z)))

	# Tier 4 & 5 awning gold fringe + sign brass frame
	if tier >= 4:
		metal.add_box_centered(Vector3(awn_w + 0.04, 0.055, 0.055), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.0, awn_y - 0.25, front_face_z + 1.36)))

	# Main shop sign («ملك الفول» / «مطعم ملك الفول») mounted over awning center
	var sign_w: float = minf(4.2, width * 0.46)
	var sign_h: float = 0.92
	var sign_pos := Vector3(0.0, 3.22, front_face_z + 0.95)
	var frame_col: Color = C_BRASS if tier >= 4 else C_SIGN_CREAM
	var title_txt: String = str(layout.get("sign_street", "ملك الفول"))
	var sub_txt: String = str(layout.get("sign_sub", "فول · طعمية · عيش"))
	_add_sign_plaque(root, matte, metal if tier >= 4 else matte, sign_pos, Vector2(sign_w, sign_h), title_txt, sub_txt, 112, 42, C_SIGN_GREEN, frame_col, C_HANDOFF_TXT)


static func _add_facade_window(matte: LowPolyBuilder, pos: Vector3) -> void:
	matte.add_box_centered(Vector3(0.96, 1.32, 0.08), C_STONE_DARK, Transform3D(Basis.IDENTITY, pos))
	matte.add_box_centered(Vector3(0.76, 1.12, 0.04), C_WIN_PANE, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.0, 0.04)))
	# Cross muntins
	matte.add_box_centered(Vector3(0.04, 1.10, 0.05), C_AWN_CREAM, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.0, 0.05)))
	matte.add_box_centered(Vector3(0.74, 0.04, 0.05), C_AWN_CREAM, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.12, 0.05)))
	# Green shutters on both sides
	for sd: float in [-1.0, 1.0]:
		matte.add_box_centered(Vector3(0.30, 1.14, 0.06), C_SHUTTER, Transform3D(Basis.IDENTITY, pos + Vector3(sd * 0.56, 0.0, 0.06)))


# ==============================================================================
# FLOORS (Kitchen Corridor, Open/Locked Rooms, Dining Hall)
# ==============================================================================

static func _build_floors(root: Node3D, matte: LowPolyBuilder, spec: Dictionary, tier: int, z_back: float) -> void:
	var half_w: float = float(spec["half_w"])
	var width: float = float(spec["width"])
	var kitchen_d: float = float(spec["kitchen_d"])
	var rd: float = float(spec["rd"])
	var zd: float = float(spec["zd"])
	var dining_d: float = float(spec["dining_d"])
	var z_front: float = float(spec["z_front"])
	var corridor_w: float = float(spec["corridor_w"])
	var corridor_half: float = float(spec["corridor_half"])
	var room_w: float = half_w - corridor_half

	# Kitchen central corridor floor (warm cream checker)
	var corr_tex: ImageTexture = _get_tile_tex("corr_tile", C_TILE_CREAM, Color("#D6C6A4"), C_GROUT, 8)
	_add_floor_quad(root, "CorridorFloor", Vector3(0.0, 0.002, z_back + kitchen_d * 0.5), Vector2(corridor_w, kitchen_d), corr_tex, Vector2(corridor_w * 0.8, kitchen_d * 0.8))

	# 6 room floors (Open = station tile color; Locked = dark grey tile)
	var rooms: Array = _room_defs(z_back, rd)
	for r_dict: Dictionary in rooms:
		var side: float = float(r_dict["side"])
		var row_idx: int = int(r_dict["row"])
		var st_id: String = str(r_dict["station_id"])
		var opened: bool = is_room_open(st_id)
		var rx: float = side * (corridor_half + room_w * 0.5)
		var rz: float = z_back + rd * (float(row_idx) + 0.5)
		var tex: ImageTexture
		if opened:
			var col_a: Color = r_dict["tile_a"]
			var col_b: Color = r_dict["tile_b"]
			tex = _get_tile_tex("rm_%s" % st_id, col_a, col_b, C_GROUT, 8)
		else:
			tex = _get_tile_tex("rm_locked", C_LOCK_FLOOR, C_LOCK_FLOOR_ALT, Color("#3B3D3F"), 8)
		_add_floor_quad(root, "RoomFloor_%s" % st_id, Vector3(rx, 0.002, rz), Vector2(room_w, rd), tex, Vector2(room_w * 0.85, rd * 0.85))

	# Dining hall floor
	var dining_center_z: float = zd + dining_d * 0.5
	if tier >= 5:
		var marble_tex: ImageTexture = _get_marble_tex("t5_marble", C_MARBLE, C_MARBLE_VEIN, C_BRASS)
		_add_floor_quad(root, "DiningFloor", Vector3(0.0, 0.002, dining_center_z), Vector2(width, dining_d), marble_tex, Vector2(width * 0.35, dining_d * 0.35))
		# Brass inlay strips + teal/gold perimeter border
		var border_t: float = 0.24
		matte.add_box_grounded(Vector3(width - 0.3, 0.005, border_t), C_TEAL_VIP, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.001, zd + 0.22)))
		matte.add_box_grounded(Vector3(width - 0.3, 0.005, border_t), C_TEAL_VIP, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.001, z_front - 0.22)))
		matte.add_box_grounded(Vector3(border_t, 0.005, dining_d - 0.3), C_TEAL_VIP, Transform3D(Basis.IDENTITY, Vector3(-half_w + 0.22, 0.001, dining_center_z)))
		matte.add_box_grounded(Vector3(border_t, 0.005, dining_d - 0.3), C_TEAL_VIP, Transform3D(Basis.IDENTITY, Vector3(half_w - 0.22, 0.001, dining_center_z)))
		# Gold inner inlay line
		matte.add_box_grounded(Vector3(width - 0.8, 0.006, 0.05), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.001, zd + 0.42)))
		matte.add_box_grounded(Vector3(width - 0.8, 0.006, 0.05), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.001, z_front - 0.42)))
	else:
		var din_tex: ImageTexture = _get_tile_tex("din_tile", C_TILE_CREAM, Color("#D8CAA8"), C_GROUT, 8)
		_add_floor_quad(root, "DiningFloor", Vector3(0.0, 0.002, dining_center_z), Vector2(width, dining_d), din_tex, Vector2(width * 0.65, dining_d * 0.65))
		# Subtle teal border strip around dining hall
		var b_col: Color = C_RUG_TEAL
		matte.add_box_grounded(Vector3(width - 0.2, 0.004, 0.16), b_col, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.001, zd + 0.18)))
		matte.add_box_grounded(Vector3(0.16, 0.004, dining_d - 0.2), b_col, Transform3D(Basis.IDENTITY, Vector3(-half_w + 0.18, 0.001, dining_center_z)))
		matte.add_box_grounded(Vector3(0.16, 0.004, dining_d - 0.2), b_col, Transform3D(Basis.IDENTITY, Vector3(half_w - 0.18, 0.001, dining_center_z)))


# ==============================================================================
# KITCHEN ROOMS, PARTITIONS, LABELS & LOCKED/OPEN STATES
# ==============================================================================

static func _room_defs(z_back: float, rd: float) -> Array:
	return [
		{
			"side": -1.0, "row": 0, "station_id": "assembly", "label": "فول",
			"tile_a": C_TILE_TEAL, "tile_b": C_TILE_CREAM, "z0": z_back, "z1": z_back + rd,
		},
		{
			"side": -1.0, "row": 1, "station_id": "egg", "label": "شاي وعصير",
			"tile_a": Color("#638578"), "tile_b": C_TILE_CREAM, "z0": z_back + rd, "z1": z_back + rd * 2.0,
		},
		{
			"side": -1.0, "row": 2, "station_id": "potato", "label": "بطاطس",
			"tile_a": Color("#B87B4C"), "tile_b": C_TILE_CREAM, "z0": z_back + rd * 2.0, "z1": z_back + rd * 3.0,
		},
		{
			"side": 1.0, "row": 0, "station_id": "pickles", "label": "مخلل وسلطة",
			"tile_a": Color("#7F8856"), "tile_b": C_TILE_CREAM, "z0": z_back, "z1": z_back + rd,
		},
		{
			"side": 1.0, "row": 1, "station_id": "bakery", "label": "عيش",
			"tile_a": C_TILE_RED, "tile_b": Color("#B86E5C"), "z0": z_back + rd, "z1": z_back + rd * 2.0,
		},
		{
			"side": 1.0, "row": 2, "station_id": "taameya", "label": "طعمية",
			"tile_a": C_TILE_OCHRE, "tile_b": C_TILE_CREAM, "z0": z_back + rd * 2.0, "z1": z_back + rd * 3.0,
		},
	]


static func _build_kitchen_rooms_and_walls(
	_world: Node,
	root: Node3D,
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	glass: LowPolyBuilder,
	spec: Dictionary,
	tier: int,
	z_back: float,
	door_w: float
) -> void:
	var half_w: float = float(spec["half_w"])
	var width: float = float(spec["width"])
	var kitchen_d: float = float(spec["kitchen_d"])
	var rd: float = float(spec["rd"])
	var corridor_half: float = float(spec["corridor_half"])
	var room_w: float = half_w - corridor_half
	var trim_col: Color = C_GOLD if tier >= 5 else C_TILE_TEAL

	# Outer kitchen walls (1.0m high low tiled walls)
	_low_wall_x(matte, Vector3(0.0, 0.0, z_back), width + WALL_THICK, OUTER_KITCHEN_H, WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)
	_low_wall_z(matte, Vector3(-half_w, 0.0, z_back + kitchen_d * 0.5), kitchen_d, OUTER_KITCHEN_H, WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)
	_low_wall_z(matte, Vector3(half_w, 0.0, z_back + kitchen_d * 0.5), kitchen_d, OUTER_KITCHEN_H, WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)

	# Room partition walls (0.45m high so camera sees clearly inside every room)
	for div_i: int in [1, 2]:
		var pz: float = z_back + rd * float(div_i)
		_low_wall_x(matte, Vector3(-(corridor_half + room_w * 0.5), 0.0, pz), room_w, PART_WALL_H, PART_WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)
		_low_wall_x(matte, Vector3(corridor_half + room_w * 0.5, 0.0, pz), room_w, PART_WALL_H, PART_WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)

	# Corridor inner walls with doorway openings + room plaques + open/locked contents
	var rooms: Array = _room_defs(z_back, rd)
	for r_dict: Dictionary in rooms:
		var side: float = float(r_dict["side"])
		var z0: float = float(r_dict["z0"])
		var z1: float = float(r_dict["z1"])
		var z_mid: float = (z0 + z1) * 0.5
		var stub_len: float = maxf(0.20, (rd - door_w) * 0.5)
		var wall_x: float = side * corridor_half

		# Doorway piers on back and front edges of room
		_low_wall_z(matte, Vector3(wall_x, 0.0, z0 + stub_len * 0.5), stub_len, CORRIDOR_WALL_H, INNER_WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)
		_low_wall_z(matte, Vector3(wall_x, 0.0, z1 - stub_len * 0.5), stub_len, CORRIDOR_WALL_H, INNER_WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)

		# Flat green room sign plaque above the room's back pier/partition edge
		var plaque_x: float = side * (corridor_half + 0.55)
		var plaque_z: float = z0 + 0.12
		var label_txt: String = str(r_dict["label"])
		_add_sign_plaque(root, matte, metal if tier >= 4 else matte, Vector3(plaque_x, 1.02, plaque_z), Vector2(1.18, 0.34), label_txt, "", 54, 0, C_SIGN_GREEN, C_SIGN_CREAM, C_HANDOFF_TXT)

		# Room contents: Locked look vs Open look
		var st_id: String = str(r_dict["station_id"])
		var room_center := Vector3(side * (corridor_half + room_w * 0.5), 0.0, z_mid)
		if is_room_open(st_id):
			_build_open_room_props(matte, metal, glass, st_id, side, half_w, z0, z1, tier)
		else:
			_build_locked_room_marker(root, matte, metal, room_center, label_txt)


static func _build_locked_room_marker(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, center: Vector3, _room_label: String) -> void:
	# Flat dark pad frame on the floor
	matte.add_box_grounded(Vector3(1.16, 0.018, 1.16), C_LOCK_PAD, Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.002, 0.0)))
	matte.add_box_grounded(Vector3(0.98, 0.022, 0.98), Color("#6E7073"), Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.003, 0.0)))
	# Padlock icon resting flat on the center
	metal.add_box_grounded(Vector3(0.34, 0.030, 0.28), C_BRASS_DARK, Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.006, 0.08)))
	metal.add_box_grounded(Vector3(0.22, 0.026, 0.06), C_MARBLE_VEIN, Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.006, -0.14)))
	metal.add_box_grounded(Vector3(0.06, 0.026, 0.14), C_MARBLE_VEIN, Transform3D(Basis.IDENTITY, center + Vector3(-0.08, 0.006, -0.08)))
	metal.add_box_grounded(Vector3(0.06, 0.026, 0.14), C_MARBLE_VEIN, Transform3D(Basis.IDENTITY, center + Vector3(0.08, 0.006, -0.08)))

	var lbl := Label3D.new()
	lbl.text = "مغلق"
	lbl.font = load(FONT_LABEL_PATH) if ResourceLoader.exists(FONT_LABEL_PATH) else null
	lbl.font_size = 42
	lbl.pixel_size = 0.0036
	lbl.modulate = C_SIGN_CREAM
	lbl.outline_size = 0
	lbl.shaded = false
	lbl.double_sided = false
	lbl.text_direction = TextServer.DIRECTION_RTL
	lbl.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	lbl.position = center + Vector3(0.0, 0.032, 0.34)
	root.add_child(lbl)


static func _build_open_room_props(
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	glass: LowPolyBuilder,
	st_id: String,
	side: float,
	half_w: float,
	z0: float,
	z1: float,
	tier: int
) -> void:
	var wall_x: float = side * (half_w - 0.34)
	var accent: Color = C_GOLD if tier >= 5 else C_COPPER

	match st_id:
		"assembly":
			# Extra copper qidras & prep shelf along the outer left corner of Ful room
			matte.add_box_grounded(Vector3(0.46, 0.72, 0.90), C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z1 - 0.52)))
			for k: int in range(2):
				var qz: float = z1 - 0.72 + float(k) * 0.38
				metal.add_cylinder_grounded(0.14, 0.11, 0.24, 8, accent, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.72, qz)))
				metal.add_cylinder_grounded(0.10, 0.14, 0.08, 8, C_COPPER_DARK, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.96, qz)))
		"egg":
			# Tea & juice samovar counter along the back corner of «شاي وعصير»
			matte.add_box_grounded(Vector3(0.86, 0.68, 0.42), C_WOOD, Transform3D(Basis.IDENTITY, Vector3(side * (half_w - 0.72), 0.0, z0 + 0.34)))
			metal.add_cylinder_grounded(0.15, 0.12, 0.40, 8, C_BRASS, Transform3D(Basis.IDENTITY, Vector3(side * (half_w - 0.90), 0.68, z0 + 0.34)))
			metal.add_cone_centered(0.11, 0.14, 8, C_COPPER, Transform3D(Basis.IDENTITY, Vector3(side * (half_w - 0.90), 1.15, z0 + 0.34)))
			glass.add_cylinder_grounded(0.08, 0.07, 0.18, 6, Color(0.92, 0.55, 0.22, 0.75), Transform3D(Basis.IDENTITY, Vector3(side * (half_w - 0.54), 0.68, z0 + 0.34)))
		"potato":
			# Potato sacks & oil cans in corners of «بطاطس»
			matte.add_box_grounded(Vector3(0.42, 0.36, 0.42), C_WOOD_LIGHT, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z0 + 0.34)))
			matte.add_sphere(0.18, 6, 4, Color("#C69B56"), Vector3(1.1, 0.85, 1.0), Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.46, z0 + 0.34)))
			metal.add_cylinder_grounded(0.13, 0.13, 0.34, 6, C_BRASS_DARK, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z1 - 0.34)))
		"pickles":
			# Pickles wooden barrels & colorful jars in «مخلل وسلطة»
			for k: int in range(2):
				var bx: float = side * (half_w - 0.48 - float(k) * 0.48)
				matte.add_cylinder_grounded(0.19, 0.17, 0.52, 8, C_WOOD, Transform3D(Basis.IDENTITY, Vector3(bx, 0.0, z0 + 0.34)))
				metal.add_cylinder_grounded(0.195, 0.195, 0.05, 8, C_IRON, Transform3D(Basis.IDENTITY, Vector3(bx, 0.14, z0 + 0.34)))
				metal.add_cylinder_grounded(0.195, 0.195, 0.05, 8, C_IRON, Transform3D(Basis.IDENTITY, Vector3(bx, 0.38, z0 + 0.34)))
			glass.add_cylinder_grounded(0.10, 0.10, 0.28, 6, Color(0.85, 0.35, 0.32, 0.72), Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z1 - 0.34)))
		"bakery":
			# Flour sacks & wooden dough bench in «عيش»
			matte.add_box_grounded(Vector3(0.42, 0.52, 0.48), C_WOOD_LIGHT, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z0 + 0.36)))
			matte.add_cylinder_grounded(0.18, 0.22, 0.38, 7, C_AWN_CREAM, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z1 - 0.36)))
		"taameya":
			# Green herb bowls & oil tin in «طعمية»
			matte.add_box_grounded(Vector3(0.42, 0.56, 0.48), C_WOOD, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z0 + 0.36)))
			matte.add_cylinder_grounded(0.16, 0.12, 0.12, 7, Color("#567A34"), Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.56, z0 + 0.36)))
			metal.add_box_grounded(Vector3(0.24, 0.32, 0.24), C_BRASS, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z1 - 0.34)))


# ==============================================================================
# CORRIDOR MOUTH («تسليم أكل» COUNTER + 1.5M OPEN WALK-THROUGH)
# ==============================================================================

static func _build_corridor_mouth(
	_world: Node,
	root: Node3D,
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	tier: int,
	spec: Dictionary
) -> void:
	var half_w: float = float(spec["half_w"])
	var zd: float = float(spec["zd"])
	var corridor_half: float = float(spec["corridor_half"])
	var trim_col: Color = C_GOLD if tier >= 5 else C_TILE_TEAL

	# Left & right dividing walls between rooms and dining hall
	var left_wall_w: float = half_w - corridor_half
	var right_wall_w: float = half_w - corridor_half
	_low_wall_x(matte, Vector3(-corridor_half - left_wall_w * 0.5, 0.0, zd), left_wall_w, CORRIDOR_WALL_H, INNER_WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)
	_low_wall_x(matte, Vector3(corridor_half + right_wall_w * 0.5, 0.0, zd), right_wall_w, CORRIDOR_WALL_H, INNER_WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)

	# Full-size «تسليم أكل» handoff counter on the LEFT of the corridor mouth (1.75m wide at x = -0.95)
	var cnt_x: float = -0.95
	var cnt_w: float = 1.75
	var cnt_h: float = 0.94
	var cnt_d: float = 0.62
	var cnt_col: Color = C_WOOD_DARK if tier >= 5 else C_SIGN_CREAM
	var top_col: Color = C_MARBLE if tier >= 4 else C_WOOD_LIGHT
	matte.add_box_grounded(Vector3(cnt_w, cnt_h - 0.08, cnt_d), cnt_col, Transform3D(Basis.IDENTITY, Vector3(cnt_x, 0.0, zd)))
	matte.add_box_grounded(Vector3(cnt_w + 0.06, 0.08, cnt_d + 0.06), top_col, Transform3D(Basis.IDENTITY, Vector3(cnt_x, cnt_h - 0.08, zd)))
	if tier >= 5:
		metal.add_box_grounded(Vector3(cnt_w + 0.08, 0.04, cnt_d + 0.08), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(cnt_x, 0.10, zd)))

	# Serving tray & stacked plates on top of the handoff counter
	metal.add_cylinder_grounded(0.22, 0.20, 0.04, 10, C_BRASS, Transform3D(Basis.IDENTITY, Vector3(cnt_x - 0.42, cnt_h, zd)))
	for p_i: int in range(4):
		matte.add_cylinder_grounded(0.16, 0.15, 0.035, 8, C_BOWL, Transform3D(Basis.IDENTITY, Vector3(cnt_x + 0.42, cnt_h + float(p_i) * 0.038, zd)))

	# Red «تسليم أكل» sign (1.72 x 0.56 m, #9A2E24 with text #FFF1D2) on front (+Z) of counter
	var sign_center := Vector3(cnt_x, 0.52, zd + cnt_d * 0.5 + 0.03)
	_add_sign_plaque(root, matte, metal if tier >= 4 else matte, sign_center, Vector2(1.72, 0.56), "تسليم أكل", "", 96, 0, C_HANDOFF_RED, C_GOLD if tier >= 5 else C_HANDOFF_TXT, C_HANDOFF_TXT)

	# 1.5m+ wide OPEN walk-through entrance right next to counter (x from -0.075 to +corridor_half)
	var wt_left: float = cnt_x + cnt_w * 0.5
	var wt_right: float = corridor_half
	var wt_w: float = wt_right - wt_left
	var wt_cx: float = (wt_left + wt_right) * 0.5
	matte.add_box_grounded(Vector3(wt_w, 0.016, 0.46), C_MARBLE, Transform3D(Basis.IDENTITY, Vector3(wt_cx, 0.001, zd)))
	matte.add_box_grounded(Vector3(wt_w - 0.08, 0.018, 0.05), C_MARBLE_VEIN, Transform3D(Basis.IDENTITY, Vector3(wt_cx, 0.002, zd)))


# ==============================================================================
# DINING HALL WALLS, WIDE RUG, VIP EXTRAS & MASHRABIYA
# ==============================================================================

static func _build_dining_hall_walls_and_rug(
	_world: Node,
	root: Node3D,
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	spec: Dictionary,
	tier: int
) -> void:
	var half_w: float = float(spec["half_w"])
	var zd: float = float(spec["zd"])
	var dining_d: float = float(spec["dining_d"])
	var z_front: float = float(spec["z_front"])
	var rug_w: float = float(spec["rug_w"])
	var rug_d: float = float(spec["rug_d"])
	var trim_col: Color = C_GOLD if tier >= 5 else C_TILE_TEAL

	# Left and right dining walls
	var mid_dining_z: float = zd + dining_d * 0.5
	_low_wall_z(matte, Vector3(-half_w, 0.0, mid_dining_z), dining_d, DINING_WALL_H, WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)
	_low_wall_z(matte, Vector3(half_w, 0.0, mid_dining_z), dining_d, DINING_WALL_H, WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)

	# Front wall with 3.0m central door gap (x in [-1.50, +1.50])
	var side_seg_w: float = half_w - 1.50
	_low_wall_x(matte, Vector3(-1.50 - side_seg_w * 0.5, 0.0, z_front), side_seg_w, DINING_WALL_H - 0.04, WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)
	_low_wall_x(matte, Vector3(1.50 + side_seg_w * 0.5, 0.0, z_front), side_seg_w, DINING_WALL_H - 0.04, WALL_THICK, C_TILE_CREAM, C_STONE_DARK, trim_col)

	# Doorway end pillars & 3.0m marble threshold
	for sd: float in [-1.0, 1.0]:
		matte.add_box_grounded(Vector3(0.28, DINING_WALL_H + 0.14, 0.28), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(sd * 1.58, 0.0, z_front)))
		if tier >= 4:
			metal.add_box_grounded(Vector3(0.32, 0.06, 0.32), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(sd * 1.58, DINING_WALL_H + 0.14, z_front)))
	matte.add_box_grounded(Vector3(3.00, 0.018, 0.48), C_MARBLE, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.001, z_front)))
	matte.add_box_grounded(Vector3(2.86, 0.020, 0.06), C_MARBLE_VEIN, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.002, z_front)))

	# Wide horizontal rug centred on the dining hall at rugZ = zd + 5.0
	var rug_z: float = zd + 5.0
	var rug_tex: ImageTexture
	if tier >= 5:
		rug_tex = _get_rug_tex("rug_t5", C_CRIMSON, C_GOLD, C_TEAL_VIP, C_RUG_CREAM)
	else:
		rug_tex = _get_rug_tex("rug_std", C_RUG_RED, C_RUG_OCHRE, C_RUG_TEAL, C_RUG_CREAM)
	_add_floor_quad(root, "DiningWideRug", Vector3(0.0, 0.006, rug_z), Vector2(rug_w, rug_d), rug_tex, Vector2(1.0, 1.0))

	# Tier 4 front VIP pad preview marking («صالة VIP · 3.2M»)
	if tier == 4:
		var vip_center := Vector3(0.0, 0.012, z_front - 0.90)
		matte.add_box_grounded(Vector3(1.50, 0.014, 0.72), C_MARBLE, Transform3D(Basis.IDENTITY, vip_center))
		metal.add_box_grounded(Vector3(1.56, 0.010, 0.78), C_BRASS, Transform3D(Basis.IDENTITY, vip_center + Vector3(0.0, -0.001, 0.0)))
		var vip_lbl := Label3D.new()
		vip_lbl.text = "صالة VIP · 3.2M"
		vip_lbl.font = load(FONT_LABEL_PATH) if ResourceLoader.exists(FONT_LABEL_PATH) else null
		vip_lbl.font_size = 48
		vip_lbl.pixel_size = 0.0036
		vip_lbl.modulate = C_WOOD_DARK
		vip_lbl.outline_size = 0
		vip_lbl.shaded = false
		vip_lbl.double_sided = false
		vip_lbl.text_direction = TextServer.DIRECTION_RTL
		vip_lbl.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
		vip_lbl.position = vip_center + Vector3(0.0, 0.022, 0.0)
		root.add_child(vip_lbl)

	# Tier 5 wooden mashrabiya lattice screens separating the VIP tables
	if tier == 5:
		var vip_z: float = zd + 9.10
		var mash_tex: ImageTexture = _get_mashrabiya_tex()
		for mx: float in [-3.40, 3.40]:
			_add_mashrabiya_screen(root, matte, metal, Vector3(mx, 0.0, vip_z), mash_tex)


static func _add_mashrabiya_screen(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, pos: Vector3, mash_tex: ImageTexture) -> void:
	# Outer dark wood posts & top/bottom rails
	matte.add_box_grounded(Vector3(0.08, 1.28, 0.08), C_WOOD_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.0, -0.62)))
	matte.add_box_grounded(Vector3(0.08, 1.28, 0.08), C_WOOD_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.0, 0.62)))
	matte.add_box_grounded(Vector3(0.08, 0.08, 1.32), C_WOOD_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 1.22, 0.0)))
	matte.add_box_grounded(Vector3(0.08, 0.14, 1.32), C_WOOD_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.0, 0.0)))
	metal.add_box_grounded(Vector3(0.10, 0.04, 1.34), C_GOLD, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 1.30, 0.0)))

	# Single alpha-scissor quad for latticework (2 tris)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.18, 1.08)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = mash_tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.5
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.85
	var mi := MeshInstance3D.new()
	mi.name = "MashrabiyaLattice"
	mi.mesh = quad
	mi.material_override = mat
	mi.position = pos + Vector3(0.0, 0.68, 0.0)
	mi.rotation.y = PI * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	root.add_child(mi)


# ==============================================================================
# SIDEWALK PROPS (Bench, Vegetable Stand, Street Lamps)
# ==============================================================================

static func _build_sidewalk_and_exterior_props(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, spec: Dictionary, tier: int) -> void:
	var half_w: float = float(spec["half_w"])
	var z_front: float = float(spec["z_front"])

	# Wooden sidewalk bench on the left side of the entrance
	var bench_pos := Vector3(-minf(half_w - 1.2, 3.10), 0.0, z_front + 0.92)
	matte.add_box_grounded(Vector3(1.36, 0.06, 0.44), C_WOOD, Transform3D(Basis.IDENTITY, bench_pos + Vector3(0.0, 0.42, 0.0)))
	matte.add_box_grounded(Vector3(1.36, 0.34, 0.06), C_WOOD, Transform3D(Basis.IDENTITY, bench_pos + Vector3(0.0, 0.52, -0.20)))
	for sx: float in [-0.56, 0.56]:
		metal.add_box_grounded(Vector3(0.06, 0.42, 0.42), C_IRON, Transform3D(Basis.IDENTITY, bench_pos + Vector3(sx, 0.0, 0.0)))

	# Vegetable crate stand on the right sidewalk (clear of delivery at x=2.35)
	var veg_pos := Vector3(minf(half_w - 0.55, 4.10), 0.0, z_front + 0.92)
	matte.add_box_grounded(Vector3(1.06, 0.56, 0.62), C_WOOD_DARK, Transform3D(Basis.IDENTITY, veg_pos))
	matte.add_box_grounded(Vector3(1.12, 0.05, 0.68), C_WOOD_LIGHT, Transform3D(Basis.IDENTITY, veg_pos + Vector3(0.0, 0.56, 0.0)))
	var crate_cols: Array[Color] = [Color("#C83E2B"), Color("#568238"), Color("#E09B32")]
	for ci: int in range(3):
		var cx: float = -0.34 + float(ci) * 0.34
		matte.add_box_grounded(Vector3(0.30, 0.14, 0.44), C_WOOD, Transform3D(Basis.IDENTITY, veg_pos + Vector3(cx, 0.61, 0.0)))
		for p_k: int in range(3):
			matte.add_sphere(0.075, 5, 4, crate_cols[ci], Vector3.ONE, Transform3D(Basis.IDENTITY, veg_pos + Vector3(cx + (float(p_k) - 1.0) * 0.07, 0.77, 0.0)))
	_add_sign_plaque(root, matte, matte, veg_pos + Vector3(0.0, 0.98, 0.0), Vector2(0.76, 0.22), "خضار طازة", "", 36, 0, C_SIGN_GREEN, C_SIGN_CREAM, C_HANDOFF_TXT)

	# Street lamps flanking the sidewalk outside the front corners
	for sd: float in [-1.0, 1.0]:
		var lp_pos := Vector3(sd * (half_w + 0.65), 0.0, z_front + 1.50)
		metal.add_cylinder_grounded(0.06, 0.09, 2.35, 6, C_IRON, Transform3D(Basis.IDENTITY, lp_pos))
		metal.add_box_centered(Vector3(0.28, 0.06, 0.28), C_IRON, Transform3D(Basis.IDENTITY, lp_pos + Vector3(0.0, 2.38, 0.0)))
		matte.add_cylinder_grounded(0.12, 0.10, 0.24, 6, C_LANTERN_GLOW, Transform3D(Basis.IDENTITY, lp_pos + Vector3(0.0, 2.41, 0.0)))
		metal.add_cone_centered(0.16, 0.14, 6, C_IRON, Transform3D(Basis.IDENTITY, lp_pos + Vector3(0.0, 2.72, 0.0)))


# ==============================================================================
# MULTIMESH INSTANCED PROPS (Tables+Stools, Planters, Lanterns+Halos, Plates)
# ==============================================================================

static func _build_multimesh_props(
	root: Node3D,
	layout: Dictionary,
	spec: Dictionary,
	tier: int,
	mat_matte: StandardMaterial3D,
	mat_metal: StandardMaterial3D
) -> void:
	var half_w: float = float(spec["half_w"])
	var zd: float = float(spec["zd"])
	var z_front: float = float(spec["z_front"])
	var z_back: float = StageLayoutsScript.KITCHEN_BACK_Z

	# 1. Round tables + 4 stools (merged low-poly mesh, 1 MultiMeshInstance3D)
	var round_xforms: Array[Transform3D] = []
	var vip_xforms: Array[Transform3D] = []
	var plate_xforms: Array[Transform3D] = []
	var tables: Array = layout.get("tables", [])

	for t_var in tables:
		if not (t_var is Dictionary):
			continue
		var td: Dictionary = t_var
		var c: Vector3 = td["center"]
		var is_vip: bool = bool(td.get("is_vip", false))
		var xf := Transform3D(Basis.IDENTITY, c)
		if is_vip:
			vip_xforms.append(xf)
			plate_xforms.append(Transform3D(Basis.IDENTITY, c + Vector3(-0.32, 0.77, 0.0)))
			plate_xforms.append(Transform3D(Basis.IDENTITY, c + Vector3(0.32, 0.77, 0.0)))
		else:
			round_xforms.append(xf)
			plate_xforms.append(Transform3D(Basis.IDENTITY, c + Vector3(0.0, 0.76, 0.0)))

	if not round_xforms.is_empty():
		var round_mesh: ArrayMesh = _build_round_table_unit_mesh(tier)
		_spawn_multimesh(root, "MM_RoundTables", round_mesh, round_xforms, mat_matte, true)

	if not vip_xforms.is_empty():
		var vip_mesh: ArrayMesh = _build_vip_table_unit_mesh()
		_spawn_multimesh(root, "MM_VIPTables", vip_mesh, vip_xforms, mat_matte, true)

	if not plate_xforms.is_empty():
		var plate_mesh: ArrayMesh = _build_table_plates_mesh()
		_spawn_multimesh(root, "MM_TablePlates", plate_mesh, plate_xforms, mat_matte, false)

	# 2. Terracotta planters (Tiers 2-3: 2, Tier 4: 6, Tier 5: 8)
	var planter_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(-half_w + 0.50, 0.0, zd + 0.45)),
		Transform3D(Basis.IDENTITY, Vector3(half_w - 0.50, 0.0, zd + 0.45)),
	]
	if tier >= 4:
		planter_xforms.append(Transform3D(Basis.IDENTITY, Vector3(-2.15, 0.0, z_front + 0.42)))
		planter_xforms.append(Transform3D(Basis.IDENTITY, Vector3(2.15, 0.0, z_front + 0.42)))
		planter_xforms.append(Transform3D(Basis.IDENTITY, Vector3(-half_w + 0.50, 0.0, z_front + 0.42)))
		planter_xforms.append(Transform3D(Basis.IDENTITY, Vector3(half_w - 0.50, 0.0, z_front + 0.42)))
	if tier >= 5:
		planter_xforms.append(Transform3D(Basis.IDENTITY, Vector3(-half_w + 0.50, 0.0, zd + 5.0)))
		planter_xforms.append(Transform3D(Basis.IDENTITY, Vector3(half_w - 0.50, 0.0, zd + 5.0)))
	var planter_mesh: ArrayMesh = _build_planter_mesh()
	_spawn_multimesh(root, "MM_Planters", planter_mesh, planter_xforms, mat_matte, true)

	# 3. Wall lanterns + emissive glass + additive halo sprites
	var lantern_positions: Array[Vector3] = [
		Vector3(-half_w + 0.14, 1.05, z_front),
		Vector3(half_w - 0.14, 1.05, z_front),
		Vector3(-1.58, 1.10, z_front),
		Vector3(1.58, 1.10, z_front),
	]
	if tier >= 4:
		lantern_positions.append(Vector3(-half_w + 0.14, 1.05, zd))
		lantern_positions.append(Vector3(half_w - 0.14, 1.05, zd))
		lantern_positions.append(Vector3(-half_w + 0.14, 1.05, zd + 4.8))
		lantern_positions.append(Vector3(half_w - 0.14, 1.05, zd + 4.8))
		lantern_positions.append(Vector3(-3.2, 2.90, z_back + 0.18))
		lantern_positions.append(Vector3(3.2, 2.90, z_back + 0.18))
	if tier >= 5:
		lantern_positions.append(Vector3(-half_w + 0.14, 1.05, zd + 8.6))
		lantern_positions.append(Vector3(half_w - 0.14, 1.05, zd + 8.6))
		lantern_positions.append(Vector3(-5.2, 2.90, z_back + 0.18))
		lantern_positions.append(Vector3(5.2, 2.90, z_back + 0.18))

	var body_xforms: Array[Transform3D] = []
	var glass_xforms: Array[Transform3D] = []
	var halo_xforms: Array[Transform3D] = []
	for lp: Vector3 in lantern_positions:
		body_xforms.append(Transform3D(Basis.IDENTITY, lp))
		glass_xforms.append(Transform3D(Basis.IDENTITY, lp + Vector3(0.0, 0.14, 0.0)))
		halo_xforms.append(Transform3D(Basis.IDENTITY, lp + Vector3(0.0, 0.14, 0.0)))

	_spawn_multimesh(root, "MM_LanternBodies", _build_lantern_body_mesh(), body_xforms, mat_metal, false)

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = C_LANTERN_GLOW
	glass_mat.emission_enabled = true
	glass_mat.emission = C_LANTERN_GLOW
	glass_mat.emission_energy_multiplier = 1.65
	glass_mat.roughness = 0.3
	_spawn_multimesh(root, "MM_LanternGlass", _build_lantern_glass_mesh(), glass_xforms, glass_mat, false)

	var halo_quad := QuadMesh.new()
	halo_quad.size = Vector2(0.90, 0.90)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_texture = _get_halo_tex()
	halo_mat.albedo_color = Color(1.0, 0.84, 0.50, 0.42)
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_spawn_multimesh(root, "MM_LanternHalos", halo_quad, halo_xforms, halo_mat, false)


static func _build_round_table_unit_mesh(tier: int) -> ArrayMesh:
	var b := LowPolyBuilder.new()
	var top_col: Color = C_MARBLE if tier >= 4 else C_WOOD_LIGHT
	var leg_col: Color = C_WOOD_DARK
	b.add_cylinder_grounded(0.56, 0.56, 0.06, 8, top_col, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.68, 0.0)))
	b.add_cylinder_grounded(0.06, 0.08, 0.68, 6, leg_col, Transform3D.IDENTITY)
	b.add_cylinder_grounded(0.28, 0.32, 0.05, 8, leg_col, Transform3D.IDENTITY)
	if tier >= 5:
		b.add_cylinder_grounded(0.58, 0.58, 0.025, 8, C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.665, 0.0)))

	var r_stool: float = 0.72
	var offsets: Array[Vector3] = [
		Vector3(0.0, 0.0, -r_stool),
		Vector3(r_stool, 0.0, 0.0),
		Vector3(0.0, 0.0, r_stool),
		Vector3(-r_stool, 0.0, 0.0),
	]
	for i: int in range(4):
		var sc: Color = C_STOOL_BLUE if (i % 2 == 0) else C_STOOL_RED
		var o: Vector3 = offsets[i]
		b.add_cylinder_grounded(0.19, 0.17, 0.05, 6, sc, Transform3D(Basis.IDENTITY, o + Vector3(0.0, 0.38, 0.0)))
		b.add_cylinder_grounded(0.04, 0.05, 0.38, 6, C_WOOD_DARK, Transform3D(Basis.IDENTITY, o))
	return b.commit()


static func _build_vip_table_unit_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	# Marble tabletop + gold rim + dark wood legs
	b.add_box_grounded(Vector3(1.42, 0.065, 0.86), C_MARBLE, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.70, 0.0)))
	b.add_box_grounded(Vector3(1.46, 0.028, 0.90), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.675, 0.0)))
	for sx: float in [-0.56, 0.56]:
		for sz: float in [-0.30, 0.30]:
			b.add_box_grounded(Vector3(0.07, 0.68, 0.07), C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(sx, 0.0, sz)))

	# 6 upholstered dining chairs (3 per long side)
	for side_z: float in [-1.0, 1.0]:
		for idx: int in range(3):
			var cx: float = (float(idx) - 1.0) * 0.46
			var cz: float = side_z * 0.66
			var seat_col: Color = C_CRIMSON if ((idx + (0 if side_z < 0.0 else 1)) % 2 == 0) else C_TEAL_VIP
			b.add_box_grounded(Vector3(0.32, 0.06, 0.32), seat_col, Transform3D(Basis.IDENTITY, Vector3(cx, 0.38, cz)))
			b.add_box_grounded(Vector3(0.32, 0.36, 0.05), seat_col, Transform3D(Basis.IDENTITY, Vector3(cx, 0.44, cz + side_z * 0.14)))
			b.add_box_grounded(Vector3(0.28, 0.38, 0.28), C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, cz)))
	return b.commit()


static func _build_table_plates_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	b.add_cylinder_grounded(0.14, 0.12, 0.03, 6, C_BOWL, Transform3D(Basis.IDENTITY, Vector3(-0.10, 0.0, 0.04)))
	b.add_cylinder_grounded(0.10, 0.08, 0.04, 6, C_FUL_BROWN, Transform3D(Basis.IDENTITY, Vector3(-0.10, 0.02, 0.04)))
	b.add_cylinder_grounded(0.12, 0.12, 0.035, 6, C_BREAD, Transform3D(Basis.IDENTITY, Vector3(0.14, 0.0, -0.04)))
	return b.commit()


static func _build_planter_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	b.add_cylinder_grounded(0.22, 0.16, 0.28, 6, C_TERRACOTTA, Transform3D.IDENTITY)
	for i: int in range(5):
		var a: float = float(i) / 5.0 * TAU
		var lcol: Color = C_LEAF if (i % 2 == 0) else C_LEAF_LIGHT
		var lbasis := Basis.from_euler(Vector3(sin(a) * 0.32, 0.0, -cos(a) * 0.32))
		b.add_cone_centered(0.13, 0.52, 5, lcol, Transform3D(lbasis, Vector3(cos(a) * 0.10, 0.48, sin(a) * 0.10)))
	return b.commit()


static func _build_lantern_body_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	b.add_box_centered(Vector3(0.16, 0.04, 0.16), C_IRON, Transform3D.IDENTITY)
	b.add_cone_centered(0.13, 0.10, 6, C_IRON, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.29, 0.0)))
	return b.commit()


static func _build_lantern_glass_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	b.add_cylinder_centered(0.09, 0.075, 0.20, 6, C_LANTERN_GLOW, Transform3D.IDENTITY)
	return b.commit()


static func _spawn_multimesh(
	root: Node3D,
	node_name: String,
	mesh: Mesh,
	xforms: Array[Transform3D],
	mat: Material,
	cast_shadow: bool
) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i: int in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])

	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


# ==============================================================================
# HELPERS & PROCEDURAL TEXTURES
# ==============================================================================

static func _low_wall_x(
	matte: LowPolyBuilder,
	pos: Vector3,
	len_x: float,
	h: float,
	thick: float,
	wall_col: Color,
	cap_col: Color,
	trim_col: Color
) -> void:
	matte.add_box_grounded(Vector3(len_x, h, thick), wall_col, Transform3D(Basis.IDENTITY, pos))
	matte.add_box_grounded(Vector3(len_x + 0.04, 0.07, thick + 0.05), cap_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h, 0.0)))
	if h >= 0.60:
		matte.add_box_grounded(Vector3(len_x + 0.02, 0.14, thick + 0.02), trim_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h * 0.55, 0.0)))


static func _low_wall_z(
	matte: LowPolyBuilder,
	pos: Vector3,
	len_z: float,
	h: float,
	thick: float,
	wall_col: Color,
	cap_col: Color,
	trim_col: Color
) -> void:
	matte.add_box_grounded(Vector3(thick, h, len_z), wall_col, Transform3D(Basis.IDENTITY, pos))
	matte.add_box_grounded(Vector3(thick + 0.05, 0.07, len_z + 0.04), cap_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h, 0.0)))
	if h >= 0.60:
		matte.add_box_grounded(Vector3(thick + 0.02, 0.14, len_z + 0.02), trim_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h * 0.55, 0.0)))


static func _add_sign_plaque(
	parent: Node3D,
	matte: LowPolyBuilder,
	frame_builder: LowPolyBuilder,
	center: Vector3,
	size: Vector2,
	title_text: String,
	sub_text: String,
	title_px: int,
	sub_px: int,
	bg_col: Color,
	border_col: Color,
	fg_col: Color
) -> void:
	frame_builder.add_box_centered(Vector3(size.x, size.y, 0.04), border_col, Transform3D(Basis.IDENTITY, center))
	matte.add_box_centered(Vector3(size.x - 0.08, size.y - 0.08, 0.048), bg_col, Transform3D(Basis.IDENTITY, center))

	var title_font: Font = load(FONT_TITLE_PATH) if ResourceLoader.exists(FONT_TITLE_PATH) else null
	var lbl := Label3D.new()
	lbl.text = title_text
	lbl.font = title_font
	lbl.font_size = title_px
	lbl.pixel_size = 0.0038
	lbl.modulate = fg_col
	lbl.outline_size = 0
	lbl.shaded = false
	lbl.double_sided = false
	lbl.text_direction = TextServer.DIRECTION_RTL
	lbl.position = center + Vector3(0.0, size.y * (0.12 if not sub_text.is_empty() else 0.02), 0.032)
	parent.add_child(lbl)

	if not sub_text.is_empty():
		var sub_font: Font = load(FONT_LABEL_PATH) if ResourceLoader.exists(FONT_LABEL_PATH) else null
		var sub := Label3D.new()
		sub.text = sub_text
		sub.font = sub_font
		sub.font_size = sub_px
		sub.pixel_size = 0.0036
		sub.modulate = C_SIGN_CREAM
		sub.outline_size = 0
		sub.shaded = false
		sub.double_sided = false
		sub.text_direction = TextServer.DIRECTION_RTL
		sub.position = center + Vector3(0.0, -size.y * 0.24, 0.032)
		parent.add_child(sub)


static func _add_floor_quad(root: Node3D, node_name: String, center: Vector3, size: Vector2, tex: Texture2D, uv_repeat: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(uv_repeat.x, uv_repeat.y, 1.0)
	mat.roughness = 0.90
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = plane
	mi.material_override = mat
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _add_vertical_quad(root: Node3D, node_name: String, pos: Vector3, size: Vector2, rot_y: float, tex: Texture2D, uv_repeat: Vector2) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(uv_repeat.x, uv_repeat.y, 1.0)
	mat.roughness = 0.94
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = quad
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func _get_tile_tex(key: String, col_a: Color, col_b: Color, grout: Color, n: int) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(grout)
	var cell: int = sz / n
	for i: int in range(n):
		for j: int in range(n):
			var c: Color = col_a if ((i + j) % 2 == 0) else col_b
			img.fill_rect(Rect2i(i * cell + 1, j * cell + 1, cell - 2, cell - 2), c)
	img.generate_mipmaps()
	_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


static func _get_pave_tex(key: String, base: Color, line_col: Color) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz: int = 128
	var n: int = 8
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(base)
	var cell: int = sz / n
	for j: int in range(n):
		var y: int = j * cell
		img.fill_rect(Rect2i(0, y, sz, 2), line_col)
		var x_off: int = (cell / 2) if (j % 2 == 1) else 0
		for i: int in range(n + 1):
			img.fill_rect(Rect2i((i * cell + x_off) % sz, y, 2, cell), line_col)
	img.generate_mipmaps()
	_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


static func _get_stone_tex(key: String, base: Color, light: Color, dark: Color) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(base)
	var rows: int = 8
	var ch: int = sz / rows
	for j: int in range(rows):
		var y: int = j * ch
		img.fill_rect(Rect2i(0, y, sz, 2), dark)
		var x_off: int = 16 if (j % 2 == 1) else 0
		for i: int in range(4):
			var x: int = (i * 32 + x_off) % sz
			img.fill_rect(Rect2i(x, y, 2, ch), dark)
			if (i + j) % 3 == 0:
				img.fill_rect(Rect2i(x + 3, y + 3, 24, ch - 6), light)
	img.generate_mipmaps()
	_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


static func _get_marble_tex(key: String, base: Color, vein: Color, gold: Color) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(base)
	img.fill_rect(Rect2i(0, 0, sz, 2), gold)
	img.fill_rect(Rect2i(0, 0, 2, sz), gold)
	img.fill_rect(Rect2i(0, 64, sz, 1), vein)
	img.fill_rect(Rect2i(64, 0, 1, sz), vein)
	for k: int in range(18):
		var vx: int = (k * 19) % (sz - 12)
		var vy: int = (k * 23) % (sz - 4)
		img.fill_rect(Rect2i(vx, vy, 10, 1), vein)
	img.generate_mipmaps()
	_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


static func _get_rug_tex(key: String, base: Color, border: Color, accent: Color, cream: Color) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var w: int = 256
	var h: int = 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(cream)
	img.fill_rect(Rect2i(4, 4, w - 8, h - 8), border)
	img.fill_rect(Rect2i(10, 10, w - 20, h - 20), base)
	img.fill_rect(Rect2i(14, 14, w - 28, 2), cream)
	img.fill_rect(Rect2i(14, h - 16, w - 28, 2), cream)
	img.fill_rect(Rect2i(14, 14, 2, h - 28), cream)
	img.fill_rect(Rect2i(w - 16, 14, 2, h - 28), cream)

	# Central diamond medallion + flanking diamonds
	for cx: int in [w / 2, w / 4, (3 * w) / 4]:
		var rx: int = 22 if cx == w / 2 else 10
		var ry: int = 16 if cx == w / 2 else 8
		for dy: int in range(-ry, ry + 1):
			var span: int = int(float(rx) * (1.0 - absf(float(dy)) / float(ry + 1)))
			img.fill_rect(Rect2i(cx - span, h / 2 + dy, span * 2 + 1, 1), border)
		var irx: int = rx - 5
		var iry: int = ry - 4
		if irx > 2 and iry > 2:
			for dy: int in range(-iry, iry + 1):
				var span: int = int(float(irx) * (1.0 - absf(float(dy)) / float(iry + 1)))
				img.fill_rect(Rect2i(cx - span, h / 2 + dy, span * 2 + 1, 1), accent)

	img.generate_mipmaps()
	_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


static func _get_mashrabiya_tex() -> ImageTexture:
	if _tex_cache.has("mashrabiya"):
		return _tex_cache["mashrabiya"]
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.0, 0.0, 0.0, 0.0))
	for y: int in range(sz):
		for x: int in range(sz):
			var gx: int = x % 16
			var gy: int = y % 16
			var diag1: int = absi(gx - gy)
			var diag2: int = absi(gx + gy - 15)
			if gx < 2 or gy < 2 or diag1 <= 1 or diag2 <= 1:
				img.set_pixel(x, y, C_WOOD_DARK)
	_tex_cache["mashrabiya"] = ImageTexture.create_from_image(img)
	return _tex_cache["mashrabiya"]


static func _get_halo_tex() -> ImageTexture:
	if _tex_cache.has("halo"):
		return _tex_cache["halo"]
	var sz: int = 48
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var half: float = float(sz) * 0.5
	for y: int in range(sz):
		for x: int in range(sz):
			var d: float = Vector2(float(x) + 0.5 - half, float(y) + 0.5 - half).length() / half
			var a: float = pow(clampf(1.0 - d, 0.0, 1.0), 2.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_tex_cache["halo"] = ImageTexture.create_from_image(img)
	return _tex_cache["halo"]
