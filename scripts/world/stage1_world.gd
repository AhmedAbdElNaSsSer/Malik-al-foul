@tool
extends Node3D

## Multi-stage world builder for "ملك الفول" (Stages 1..16).
## Stage 1 preserves the approved alley layout and visuals from design/02-gameplay-stage1.png.
## Batches static low-poly geometry into 3 ArrayMeshes (WorldMatteMesh, WorldMetalMesh, WorldGlassMesh)
## sharing mat_matte, mat_metal, and mat_glass + toggleable Decor/Tier overlay meshes + Label3D signs.

const StageLayoutsScript := preload("res://scripts/world/stage_layouts.gd")
const PropMultiMesh := preload("res://scripts/world/prop_multimesh.gd")

const STAGE1_PROP_PATHS := {
	"crate_tomatoes": "res://assets/models/prp_food_crate_tomatoes.gltf",
	"crate_buns": "res://assets/models/prp_food_crate_buns.gltf",
	"crate_onions": "res://assets/models/prp_food_crate_onions.gltf",
	"pot_stew": "res://assets/models/prp_food_pot_stew.gltf",
	"stool": "res://assets/models/prp_furniture_stool.gltf",
	"table_round": "res://assets/models/prp_furniture_table_round.gltf",
	"bench": "res://assets/models/prp_street_bench.glb",
	"lantern": "res://assets/models/prp_street_lantern.glb",
	"lamp_post": "res://assets/models/prp_street_lamp_post.glb",
	"planter": "res://assets/models/prp_street_planter.glb",
	"trashcan": "res://assets/models/prp_street_trashcan.glb",
	"stall_red": "res://assets/models/prp_street_stall_red.glb",
	"stall_green": "res://assets/models/prp_street_stall_green.glb",
	"street_cart": "res://assets/models/prp_street_cart.glb",
	"taxi": "res://assets/models/prp_vehicle_taxi.glb",
}

# Palette (design/specs.md & design/src/lib.js)
const C_ASPHALT := Color("#9A8B78")
const C_PAVE_LINE := Color("#6F6257")
const C_SIDEWALK := Color("#B3A48C")
const C_CURB := Color("#C9B79A")
const C_OCHRE := Color("#C9A063")
const C_OCHRE_LIGHT := Color("#D8B67C")
const C_ROSE := Color("#B97A66")
const C_ROSE_LIGHT := Color("#C98E7A")
const C_CREAM_WALL := Color("#C8B48E")
const C_CREAM_WALL_LIGHT := Color("#D8C8A4")
const C_BLUE_WALL := Color("#7E9AA3")
const C_BLUE_WALL_LIGHT := Color("#96AEB5")
const C_DOWNTOWN_STONE := Color("#D2BE98")
const C_DOWNTOWN_STONE_LIGHT := Color("#E2D2B2")
const C_MAADI_SAGE := Color("#7F9B82")
const C_MAADI_SAGE_LIGHT := Color("#97B29A")
const C_NILE_WATER := Color("#2E668A")
const C_NILE_SHIMMER := Color("#4F8EB2")
const C_NILE_FOAM := Color("#7CB2C7")
const C_TERRACOTTA := Color("#C46A4A")
const C_VIP_VELVET := Color("#8E1E2B")
const C_MINYA_SAND := Color("#D9B88C")
const C_MINYA_SAND_LIGHT := Color("#E8CCA2")
const C_ALEX_WHITE := Color("#F2EFE8")
const C_ALEX_COBALT := Color("#265896")
const C_ALEX_SEA := Color("#1F5B8C")
const C_ALEX_SEA_LIGHT := Color("#4A89B8")
const C_ZAMALEK_EMERALD := Color("#235C52")
const C_ZAMALEK_LIMESTONE := Color("#E6DBC4")
const C_BOUGAINVILLEA := Color("#C93D6B")
const C_BURLAP := Color("#B8986B")
const C_BURLAP_DARK := Color("#96784E")

const C_TILE_WHITE := Color("#E9E2D0")
const C_TILE_CREAM := Color("#E3D6BA")
const C_TILE_GREEN := Color("#3E7566")
const C_TILE_BLUE := Color("#3C6C8C")
const C_TILE_RED := Color("#9E4A3A")
const C_GROUT := Color("#B9AE98")

const C_LEDGE := Color("#D8CBB0")
const C_ROOF := Color("#B9A68A")
const C_WIN_FRAME := Color("#6B4A2E")
const C_WIN_PANE := Color("#3E5560")
const C_SHUTTER := Color("#8A6A48")

const C_CART_TEAL := Color("#2E7A74")
const C_CART_TEAL_DARK := Color("#1F4F4C")
const C_CART_CREAM := Color("#EFE2C4")
const C_CART_RED := Color("#B8402F")
const C_STEEL := Color("#9AA1A3")
const C_STEEL_DARK := Color("#5E676B")
const C_COPPER := Color("#B5703A")
const C_COPPER_LIGHT := Color("#D08F55")
const C_COPPER_DARK := Color("#8A4F26")
const C_GOLD := Color("#E0B23A")
const C_IRON := Color("#3A3633")

const C_WOOD := Color("#8A5A34")
const C_WOOD_LIGHT := Color("#A87347")
const C_WOOD_DARK := Color("#5E3C22")
const C_BREAD := Color("#D9A75E")
const C_BREAD_TOP := Color("#E8BF78")
const C_TAAMEYA := Color("#6B7A2E")
const C_OIL := Color("#5A3A18")
const C_BOWL := Color("#D9D2C0")
const C_GAS := Color("#C9C2B0")
const C_MENU := Color("#2A2520")

const C_GLASS := Color(0.812, 0.890, 0.894, 0.28)
const C_JAR := Color(0.847, 0.894, 0.816, 0.70)

const C_STOOL_BLUE := Color("#2F6FA8")
const C_STOOL_RED := Color("#C8402F")
const C_STOOL_YELLOW := Color("#E0B23A")
const C_STOOL_GREEN := Color("#3E8C55")

const C_POT_CLAY := Color("#A8593A")
const C_LEAF := Color("#4F7F3E")
const C_LEAF_LIGHT := Color("#6E9C4E")
const C_CHILI_RED := Color("#C83E2B")
const C_GARLIC := Color("#ECE2CE")

const C_WIRE := Color("#2E2A27")
const C_SIGN_BG := Color("#1F4F4C")
const C_SIGN_FG := Color("#F2D27A")
const C_SIGN_BORDER := Color("#E9D9B0")
const C_SIGN_WARM_BG := Color("#F2E4C4")
const C_SIGN_WARM_FG := Color("#2A211B")

const MAT_MATTE_PATH := "res://assets/materials/mat_matte.tres"
const MAT_METAL_PATH := "res://assets/materials/mat_metal.tres"
const MAT_GLASS_PATH := "res://assets/materials/mat_glass.tres"
const FONT_TITLE_PATH := "res://assets/fonts/Lalezar-Regular.ttf"
const FONT_LABEL_PATH := "res://assets/fonts/Cairo-VariableFont_slnt,wght.ttf"

const BASE_SUN_ENERGY: float = 1.48

var _mat_matte: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _glow_mat: StandardMaterial3D
var _tex_cache: Dictionary = {}

var _current_stage: int = 1
var _last_assembly_tier: int = 0
var _last_taameya_tier: int = 0
var _build_stage_count: int = 0
var _base_sun_energy: float = BASE_SUN_ENERGY
var _decor_nodes: Dictionary = {}
var _cart_tier_nodes: Dictionary = {}
var _pan_tier_nodes: Dictionary = {}
var _ceiling_fans: Array[MeshInstance3D] = []
var _fan_rotor_mesh: ArrayMesh = null
var _transform_tween: Tween = null
var _sweep_quad: MeshInstance3D = null


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _ceiling_fans.is_empty():
		return
	for i: int in range(_ceiling_fans.size()):
		var fan: MeshInstance3D = _ceiling_fans[i]
		if is_instance_valid(fan):
			var spd: float = 4.2 if (i % 2 == 0) else -3.85
			fan.rotation.y = wrapf(fan.rotation.y + delta * spd, 0.0, TAU)


func _ready() -> void:
	var initial_stage: int = 1
	if not Engine.is_editor_hint() and is_inside_tree():
		var game: Node = get_node_or_null("/root/Game")
		if game != null:
			if game.has_method("get_stage_number"):
				initial_stage = clampi(int(game.call("get_stage_number")), 1, 16)
			if game.has_signal("stage_changed"):
				game.connect("stage_changed", Callable(self, "_on_stage_changed"))
			if game.has_signal("decor_unlocked"):
				game.connect("decor_unlocked", Callable(self, "_on_decor_unlocked"))
			if game.has_signal("station_upgraded"):
				game.connect("station_upgraded", Callable(self, "_on_station_upgraded"))
	build_stage(initial_stage, false)


func get_build_stage_count() -> int:
	return _build_stage_count


func _on_stage_changed(stage_number: int, _stage_name: String, is_transformation: bool) -> void:
	build_stage(stage_number, is_transformation)


func _on_decor_unlocked(stage_num: int, _decor_id: String) -> void:
	if stage_num == _current_stage:
		_refresh_decor_visibility()


func _on_station_upgraded(station_id: String, _axis: String, _level: int) -> void:
	if station_id != "assembly" and station_id != "taameya":
		return
	var new_assembly_tier: int = _get_visual_tier("assembly")
	var new_taameya_tier: int = _get_visual_tier("taameya")
	if new_assembly_tier == _last_assembly_tier and new_taameya_tier == _last_taameya_tier:
		return
	_last_assembly_tier = new_assembly_tier
	_last_taameya_tier = new_taameya_tier
	_refresh_station_tier_visibility()


func _get_visual_tier(station_id: String) -> int:
	if Engine.is_editor_hint() or not is_inside_tree():
		return 0
	var game: Node = get_node_or_null("/root/Game")
	if game == null or not game.has_method("get_station_visual_tier"):
		return 0
	# Game.get_station_visual_tier returns 1 (base), 2 (Lv 3+ upgrades), 3 (Lv 6+ upgrades).
	return maxi(0, int(game.call("get_station_visual_tier", station_id)) - 1)


func build_stage(stage_num: int, animate_transform: bool = false) -> void:
	_build_stage_count += 1
	var s: int = clampi(stage_num, 1, 16)
	_current_stage = s
	var layout: Dictionary = StageLayoutsScript.get_layout(s)
	_ceiling_fans.clear()
	_decor_nodes.clear()
	_cart_tier_nodes.clear()
	_pan_tier_nodes.clear()

	_last_assembly_tier = _get_visual_tier("assembly")
	_last_taameya_tier = _get_visual_tier("taameya")

	var existing: Node = get_node_or_null("GeneratedArt")
	if existing != null:
		remove_child(existing)
		existing.queue_free()

	_mat_matte = _load_or_make_mat(MAT_MATTE_PATH, 0.86, 0.0, false)
	_mat_metal = _load_or_make_mat(MAT_METAL_PATH, 0.36, 0.45, false)
	_mat_glass = _load_or_make_mat(MAT_GLASS_PATH, 0.18, 0.18, true)

	var root := Node3D.new()
	root.name = "GeneratedArt"
	add_child(root)

	var matte := LowPolyBuilder.new()
	var metal := LowPolyBuilder.new()
	var glass := LowPolyBuilder.new()

	match s:
		1:
			_build_stage_1(root, matte, metal, glass, layout)
		2:
			_build_stage_2(root, matte, metal, glass, layout)
		3:
			_build_stage_3(root, matte, metal, glass, layout)
		4:
			_build_stage_4(root, matte, metal, glass, layout)
		5:
			_build_stage_5(root, matte, metal, glass, layout)
		6:
			_build_stage_6(root, matte, metal, glass, layout)
		7:
			_build_stage_7(root, matte, metal, glass, layout)
		8:
			_build_stage_8(root, matte, metal, glass, layout)
		9:
			_build_stage_9(root, matte, metal, glass, layout)
		10:
			_build_stage_10(root, matte, metal, glass, layout)
		_:
			_build_stage_11_to_16(root, matte, metal, glass, layout, s)

	_build_waiting_area(root, matte, metal, layout, s)
	_add_dense_street_dressing(root, matte, metal, glass, layout, s)

	# Commit batched static meshes (strictly 3 ArrayMeshes)
	_spawn_mesh(root, "WorldMatteMesh", matte.commit(), _mat_matte, true)
	_spawn_mesh(root, "WorldMetalMesh", metal.commit(), _mat_metal, true)
	_spawn_mesh(root, "WorldGlassMesh", glass.commit(), _mat_glass, false)

	# Toggleable Decor & Station Tier overlays (zero rebuild on unlock/upgrade)
	_build_decor_overlays(root, layout, s)
	_build_station_tier_overlays(root, layout, s)
	_refresh_decor_visibility()
	_refresh_station_tier_visibility()

	_apply_stage_lighting(s)
	_rebuild_world_collision(layout, s)

	if animate_transform and not Engine.is_editor_hint():
		_play_transformation_effect(root)


# ==============================================================================
# STAGE 1: عربية الفول (v2 warm alley + sourced CC0 props + MultiMesh batching)
# ==============================================================================

func _build_stage_1(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	_build_ground(root, C_ASPHALT, C_PAVE_LINE, 8)
	_add_stage1_ground_details(matte, metal)

	# Sidewalk along the back + painted curb edge
	matte.add_box_grounded(Vector3(30.0, 0.12, 3.2), C_SIDEWALK, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -6.2)))
	matte.add_box_grounded(Vector3(30.0, 0.125, 0.16), C_CURB, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -4.62)))
	for ci: int in range(18):
		var cx: float = -12.0 + float(ci) * 1.4
		var ccol: Color = C_CART_TEAL_DARK if (ci % 2 == 0) else C_CART_CREAM
		matte.add_box_grounded(Vector3(0.65, 0.128, 0.17), ccol, Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, -4.62)))

	# Alley buildings
	_build_building(root, matte, Vector3(-4.2, 0.0, -9.6), Vector3(6.5, 7.5, 4.0),
		C_OCHRE, C_OCHRE_LIGHT, C_TILE_WHITE, C_TILE_GREEN, C_TILE_BLUE, true, false, 11, layout)
	_build_building(root, matte, Vector3(3.0, 0.0, -9.8), Vector3(7.5, 6.4, 4.0),
		C_ROSE, C_ROSE_LIGHT, C_TILE_WHITE, C_TILE_BLUE, C_TILE_GREEN, true, true, 23, layout)
	_build_building(root, matte, Vector3(9.2, 0.0, -9.4), Vector3(5.0, 8.2, 4.0),
		C_CREAM_WALL, C_CREAM_WALL_LIGHT, C_TILE_WHITE, C_TILE_RED, C_TILE_GREEN, true, false, 37, layout)
	_build_building(root, matte, Vector3(-8.6, 0.0, -1.5), Vector3(4.0, 7.0, 12.0),
		C_BLUE_WALL, C_BLUE_WALL_LIGHT, C_TILE_WHITE, C_TILE_GREEN, C_TILE_BLUE, false, false, 53, layout)

	# Ful cart + Taameya pan stand (base tier 0; tier 1/2 overlays toggled cleanly)
	var cart_pos: Vector3 = layout["cart_pos"]
	_build_ful_cart(root, matte, metal, glass, cart_pos, str(layout["sign_cart"]), true, 0)
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0)

	# Stage 1 dining table (imported round table + stools + striped umbrella)
	_build_stage1_dining_tables(root, matte, metal, layout["tables"])

	# String lights across the alley + additive glow sprites
	var glow_points: Array[Vector3] = []
	_collect_string_light_points(Vector3(-6.6, 5.2, -7.4), Vector3(6.5, 5.0, -7.6), 0.9, 12, glow_points)
	_collect_string_light_points(Vector3(-6.6, 5.6, -3.0), Vector3(-1.0, 5.6, -7.4), 0.7, 8, glow_points)
	_add_string_lights(matte, Vector3(-6.6, 5.2, -7.4), Vector3(6.5, 5.0, -7.6), 0.9, 12)
	_add_string_lights(matte, Vector3(-6.6, 5.6, -3.0), Vector3(-1.0, 5.6, -7.4), 0.7, 8)

	_add_stage1_imported_props(root, cart_pos, glow_points)
	_add_glow_sprites(root, glow_points, 0.78)


func _build_stage1_dining_tables(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, tables: Array) -> void:
	var tbl_scene := load(STAGE1_PROP_PATHS["table_round"]) as PackedScene
	var stool_scene := load(STAGE1_PROP_PATHS["stool"]) as PackedScene
	var stool_xforms: Array[Transform3D] = []
	var s_tbl := Vector3(0.85, 0.85, 0.85)
	var s_stool := Vector3(0.80, 0.80, 0.80)

	for tbl in tables:
		var c: Vector3 = tbl["center"]
		if tbl_scene != null:
			_spawn_prop_instance(root, "Stage1Table", tbl_scene, Transform3D(Basis.IDENTITY.scaled(s_tbl), c))
		else:
			matte.add_cylinder_grounded(0.75, 0.75, 0.74, 10, C_WOOD, Transform3D(Basis.IDENTITY, c))
		_add_striped_umbrella(matte, metal, c + Vector3(0.0, 0.75, 0.0), C_CART_RED, C_CART_CREAM, 1.05)

		var stools: Array = tbl.get("stools", [])
		for i: int in range(stools.size()):
			var sp: Vector3 = stools[i]
			stool_xforms.append(Transform3D(Basis(Vector3.UP, float(i) * 1.1).scaled(s_stool), sp))

	if stool_scene != null and not stool_xforms.is_empty():
		var mmi := PropMultiMesh.build_from_scene(stool_scene, stool_xforms, null, false)
		if mmi != null:
			mmi.name = "Stage1StoolMultiMesh"
			root.add_child(mmi)


func _add_stage1_ground_details(matte: LowPolyBuilder, metal: LowPolyBuilder) -> void:
	# Cracked asphalt patches, tile breaks, and storm drains across visible alley (y <= 0.004, below rings at 0.028)
	var crack_col := Color("#5F544A")
	var patch_col := Color("#887A68")
	var tile_a := Color("#D8CCB4")
	var tile_b := Color("#3E7566")
	var tile_c := Color("#9E4A3A")

	# Checkerboard tile apron around dining table area (matches board 03-world-stage01)
	var tx0: float = 2.6
	var tz0: float = -4.5
	for gx: int in range(6):
		for gz: int in range(5):
			var p := Vector3(tx0 + float(gx) * 0.62, 0.002, tz0 + float(gz) * 0.62)
			var col: Color = tile_a if ((gx + gz) % 2 == 0) else (tile_b if ((gx * 3 + gz) % 3 != 0) else tile_c)
			matte.add_box_grounded(Vector3(0.58, 0.002, 0.58), col, Transform3D(Basis.IDENTITY, p))

	# Storm drain grates along curb & queue edge
	for dx: float in [-2.4, 2.2]:
		metal.add_box_grounded(Vector3(0.85, 0.003, 0.45), C_IRON, Transform3D(Basis.IDENTITY, Vector3(dx, 0.001, -4.25)))
		for bar: int in range(4):
			metal.add_box_grounded(Vector3(0.75, 0.004, 0.04), C_STEEL_DARK,
				Transform3D(Basis.IDENTITY, Vector3(dx, 0.001, -4.38 + float(bar) * 0.09)))

	# Asphalt cracks & stone patches distributed across 2x2m alley cells
	var patches: Array = [
		[Vector3(-4.2, 0.0015, -3.2), Vector3(1.1, 0.002, 0.65), 0.25, patch_col],
		[Vector3(-3.8, 0.0020, -0.4), Vector3(0.95, 0.002, 0.10), -0.42, crack_col],
		[Vector3(-1.8, 0.0015, 1.4), Vector3(1.2, 0.002, 0.70), -0.18, patch_col],
		[Vector3(-4.5, 0.0020, 2.8), Vector3(1.15, 0.002, 0.09), 0.55, crack_col],
		[Vector3(-1.2, 0.0020, 3.6), Vector3(0.90, 0.002, 0.08), -0.60, crack_col],
		[Vector3(1.6, 0.0015, 0.4), Vector3(1.05, 0.002, 0.60), 0.32, patch_col],
		[Vector3(3.4, 0.0020, 2.8), Vector3(1.10, 0.002, 0.09), 0.22, crack_col],
		[Vector3(0.2, 0.0015, 5.2), Vector3(1.25, 0.002, 0.65), -0.15, patch_col],
		[Vector3(-3.2, 0.0015, 5.4), Vector3(0.95, 0.002, 0.55), 0.40, patch_col],
		[Vector3(4.2, 0.0015, 5.0), Vector3(1.00, 0.002, 0.55), -0.35, patch_col],
	]
	for pd in patches:
		matte.add_box_grounded(pd[1], pd[3], Transform3D(Basis(Vector3.UP, float(pd[2])), pd[0]))


func _add_stage1_imported_props(root: Node3D, cart_pos: Vector3, glow_points: Array[Vector3]) -> void:
	var props := Node3D.new()
	props.name = "Stage1ImportedProps"
	root.add_child(props)

	# 1. Batched Tomato Crates (MultiMesh)
	var tomato_scene := load(STAGE1_PROP_PATHS["crate_tomatoes"]) as PackedScene
	if tomato_scene != null:
		var s_cr := Vector3(0.36, 0.36, 0.36)
		var xforms: Array[Transform3D] = [
			Transform3D(Basis.IDENTITY.scaled(s_cr), Vector3(-0.25, 0.12, -5.95)),
			Transform3D(Basis(Vector3.UP, 0.35).scaled(s_cr), Vector3(0.35, 0.12, -5.90)),
			Transform3D(Basis(Vector3.UP, -0.22).scaled(s_cr), Vector3(-1.45, 0.015, 7.80)),
		]
		var mmi := PropMultiMesh.build_from_scene(tomato_scene, xforms, null, false)
		if mmi != null:
			mmi.name = "Stage1CrateTomatoesMultiMesh"
			props.add_child(mmi)

	# 2. Batched Baladi Bread / Bun Crates (MultiMesh)
	var buns_scene := load(STAGE1_PROP_PATHS["crate_buns"]) as PackedScene
	if buns_scene != null:
		var s_bun := Vector3(0.36, 0.36, 0.36)
		var xforms: Array[Transform3D] = [
			Transform3D(Basis(Vector3.UP, 0.15).scaled(s_bun), Vector3(-6.15, 0.12, -5.15)),
			Transform3D(Basis(Vector3.UP, -0.30).scaled(s_bun), Vector3(-4.05, 0.12, -6.85)),
			Transform3D(Basis(Vector3.UP, 0.45).scaled(s_bun), Vector3(-2.85, 0.015, 7.75)),
			Transform3D(Basis(Vector3.UP, -0.10).scaled(s_bun), Vector3(8.55, 0.0, -3.20)),
		]
		var mmi := PropMultiMesh.build_from_scene(buns_scene, xforms, null, false)
		if mmi != null:
			mmi.name = "Stage1CrateBunsMultiMesh"
			props.add_child(mmi)

	# 3. Batched Onion Crates (MultiMesh)
	var onions_scene := load(STAGE1_PROP_PATHS["crate_onions"]) as PackedScene
	if onions_scene != null:
		var s_on := Vector3(0.36, 0.36, 0.36)
		var xforms: Array[Transform3D] = [
			Transform3D(Basis(Vector3.UP, -0.20).scaled(s_on), Vector3(0.95, 0.12, -6.05)),
			Transform3D(Basis(Vector3.UP, 0.40).scaled(s_on), Vector3(3.05, 0.12, -6.55)),
			Transform3D(Basis(Vector3.UP, 0.25).scaled(s_on), Vector3(8.55, 0.0, -2.10)),
		]
		var mmi := PropMultiMesh.build_from_scene(onions_scene, xforms, null, false)
		if mmi != null:
			mmi.name = "Stage1CrateOnionsMultiMesh"
			props.add_child(mmi)

	# 4. Batched Copper Pots / Qidras (MultiMesh)
	var pot_scene := load(STAGE1_PROP_PATHS["pot_stew"]) as PackedScene
	if pot_scene != null:
		var s_pot := Vector3(0.42, 0.48, 0.42)
		var xforms: Array[Transform3D] = [
			Transform3D(Basis.IDENTITY.scaled(s_pot), cart_pos + Vector3(-0.72, 1.30, -0.30)),
			Transform3D(Basis(Vector3.UP, 0.6).scaled(s_pot), Vector3(2.85, 0.12, -5.85)),
		]
		var mmi := PropMultiMesh.build_from_scene(pot_scene, xforms, null, false)
		if mmi != null:
			mmi.name = "Stage1PotMultiMesh"
			props.add_child(mmi)

	# 5. Batched Potted Planters (MultiMesh)
	var planter_scene := load(STAGE1_PROP_PATHS["planter"]) as PackedScene
	if planter_scene != null:
		var s_pl := Vector3(1.55, 1.55, 1.55)
		var xforms: Array[Transform3D] = [
			Transform3D(Basis.IDENTITY.scaled(s_pl), Vector3(-6.15, 0.12, -6.95)),
			Transform3D(Basis(Vector3.UP, 0.8).scaled(s_pl), Vector3(-6.35, 0.0, -3.75)),
			Transform3D(Basis(Vector3.UP, -0.5).scaled(s_pl), Vector3(6.15, 0.12, -6.95)),
			Transform3D(Basis(Vector3.UP, 1.2).scaled(s_pl), Vector3(-5.80, 0.015, 7.55)),
			Transform3D(Basis(Vector3.UP, 0.3).scaled(s_pl), Vector3(0.55, 0.015, 7.55)),
		]
		var mmi := PropMultiMesh.build_from_scene(planter_scene, xforms, null, false)
		if mmi != null:
			mmi.name = "Stage1PlanterMultiMesh"
			props.add_child(mmi)

	# 6. Batched Street Trashcans (MultiMesh)
	var trash_scene := load(STAGE1_PROP_PATHS["trashcan"]) as PackedScene
	if trash_scene != null:
		var s_tr := Vector3(0.75, 0.75, 0.75)
		var xforms: Array[Transform3D] = [
			Transform3D(Basis.IDENTITY.scaled(s_tr), Vector3(-6.25, 0.0, -0.95)),
			Transform3D(Basis(Vector3.UP, 0.5).scaled(s_tr), Vector3(6.35, 0.12, -5.05)),
			Transform3D(Basis(Vector3.UP, -0.3).scaled(s_tr), Vector3(4.20, 0.015, 7.35)),
		]
		var mmi := PropMultiMesh.build_from_scene(trash_scene, xforms, null, false)
		if mmi != null:
			mmi.name = "Stage1TrashcanMultiMesh"
			props.add_child(mmi)

	# 7. Batched Street Benches (MultiMesh)
	var bench_scene := load(STAGE1_PROP_PATHS["bench"]) as PackedScene
	if bench_scene != null:
		var s_bn := Vector3(2.2, 2.2, 2.2)
		var xforms: Array[Transform3D] = [
			Transform3D(Basis.IDENTITY.scaled(s_bn), Vector3(0.55, 0.12, -6.85)),
			Transform3D(Basis(Vector3.UP, PI).scaled(s_bn), Vector3(-4.40, 0.015, 8.20)),
			Transform3D(Basis(Vector3.UP, PI).scaled(s_bn), Vector3(1.60, 0.015, 8.20)),
		]
		var mmi := PropMultiMesh.build_from_scene(bench_scene, xforms, null, false)
		if mmi != null:
			mmi.name = "Stage1BenchMultiMesh"
			props.add_child(mmi)

	# 8. Batched Street Lanterns (MultiMesh) + glow sprite positions at lantern heads
	var lantern_scene := load(STAGE1_PROP_PATHS["lantern"]) as PackedScene
	if lantern_scene != null:
		var s_lt := Vector3(0.72, 0.72, 0.72)
		var lantern_positions: Array[Vector3] = [
			Vector3(-3.65, 0.12 + 0.14, -6.95),
			Vector3(-0.35, 0.12 + 0.14, -6.95),
			Vector3(3.15, 0.12 + 0.14, -6.95),
			Vector3(-6.20, 0.015 + 0.14, 7.45),
		]
		var xforms: Array[Transform3D] = []
		for lp in lantern_positions:
			xforms.append(Transform3D(Basis.IDENTITY.scaled(s_lt), lp))
			glow_points.append(lp + Vector3(0.0, 2.95, 0.0))
		var mmi := PropMultiMesh.build_from_scene(lantern_scene, xforms, null, false)
		if mmi != null:
			mmi.name = "Stage1LanternMultiMesh"
			props.add_child(mmi)

	# 9. Hero Props (Neighboring stalls, street lamp post, bread street cart, parked taxi)
	var stall_red := load(STAGE1_PROP_PATHS["stall_red"]) as PackedScene
	if stall_red != null:
		_spawn_prop_instance(props, "Stage1NeighborStallRed", stall_red,
			Transform3D(Basis.IDENTITY.scaled(Vector3(2.1, 2.1, 2.1)), Vector3(4.95, 0.12, -6.75)))

	var stall_green := load(STAGE1_PROP_PATHS["stall_green"]) as PackedScene
	if stall_green != null:
		_spawn_prop_instance(props, "Stage1NeighborStallGreen", stall_green,
			Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(2.1, 2.1, 2.1)), Vector3(-7.45, 0.0, 2.80)))

	var lamp_post := load(STAGE1_PROP_PATHS["lamp_post"]) as PackedScene
	if lamp_post != null:
		var lamp_pos := Vector3(-6.35, 0.12, -4.85)
		_spawn_prop_instance(props, "Stage1StreetLampPost", lamp_post,
			Transform3D(Basis(Vector3.UP, 0.45).scaled(Vector3(0.75, 0.75, 0.75)), lamp_pos))
		glow_points.append(lamp_pos + Vector3(0.55, 3.85, 0.65))

	var street_cart := load(STAGE1_PROP_PATHS["street_cart"]) as PackedScene
	if street_cart != null:
		_spawn_prop_instance(props, "Stage1BreadCart", street_cart,
			Transform3D(Basis(Vector3.UP, 0.35).scaled(Vector3(1.35, 1.35, 1.35)), Vector3(-5.95, 0.0, 5.20)))

	var taxi_scene := load(STAGE1_PROP_PATHS["taxi"]) as PackedScene
	if taxi_scene != null:
		_spawn_prop_instance(props, "Stage1Taxi", taxi_scene,
			Transform3D(Basis(Vector3.UP, -PI * 0.48).scaled(Vector3(1.05, 1.05, 1.05)), Vector3(7.80, 0.0, 9.20)))


func _spawn_prop_instance(parent: Node3D, node_name: String, scene: PackedScene, xform: Transform3D) -> Node3D:
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return null
	inst.name = node_name
	inst.transform = xform
	parent.add_child(inst)
	return inst


func _collect_string_light_points(p0: Vector3, p2: Vector3, sag: float, bulb_count: int, out: Array[Vector3]) -> void:
	var mid := (p0 + p2) * 0.5 + Vector3(0.0, -sag, 0.0)
	for i: int in range(bulb_count):
		var t: float = float(i + 1) / float(bulb_count + 1)
		var q := (1.0 - t) * (1.0 - t) * p0 + 2.0 * (1.0 - t) * t * mid + t * t * p2
		out.append(q - Vector3(0.0, 0.08, 0.0))


func _get_glow_sprite_material() -> StandardMaterial3D:
	if _glow_mat != null:
		return _glow_mat
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y: int in range(64):
		for x: int in range(64):
			var dx := (float(x) + 0.5) / 32.0 - 1.0
			var dy := (float(y) + 0.5) / 32.0 - 1.0
			var dist := sqrt(dx * dx + dy * dy)
			var alpha := clampf(1.0 - dist, 0.0, 1.0)
			alpha = alpha * alpha * (3.0 - 2.0 * alpha)
			img.set_pixel(x, y, Color(1.0, 0.78, 0.45, alpha))
	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color(1.0, 0.70, 0.28, 0.55)
	mat.albedo_texture = tex
	_glow_mat = mat
	return _glow_mat


func _add_glow_sprites(root: Node3D, positions: Array[Vector3], sprite_size: float = 0.75) -> void:
	var count := mini(positions.size(), 40)
	if count <= 0:
		return
	var quad := QuadMesh.new()
	quad.size = Vector2(sprite_size, sprite_size)
	quad.surface_set_material(0, _get_glow_sprite_material())

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = count
	for i: int in range(count):
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, positions[i]))

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "Stage1GlowSprites"
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mmi)


# ==============================================================================
# STAGE 2: الكشك (Wooden painted kiosk booth + striped awning + lanterns + garlands)
# ==============================================================================

func _build_stage_2(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	_build_ground(root, C_ASPHALT, C_PAVE_LINE, 8)

	var bmin: Vector2 = layout["bounds_min_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1

	# Wider sidewalk apron extending back past behind-cart cook lane
	matte.add_box_grounded(Vector3(32.0, 0.12, 3.9), C_SIDEWALK, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -6.35)))
	matte.add_box_grounded(Vector3(32.0, 0.125, 0.16), C_CURB, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -4.42)))

	# Surrounding alley buildings pushed outside expanded bounds
	_build_building(root, matte, Vector3(-4.2, 0.0, back_z - 2.0), Vector3(6.8, 7.5, 4.0),
		C_OCHRE, C_OCHRE_LIGHT, C_TILE_WHITE, C_TILE_GREEN, C_TILE_BLUE, true, false, 11, layout)
	_build_building(root, matte, Vector3(3.2, 0.0, back_z - 2.2), Vector3(7.6, 6.4, 4.0),
		C_ROSE, C_ROSE_LIGHT, C_TILE_WHITE, C_TILE_BLUE, C_TILE_GREEN, true, false, 23, layout)
	_build_building(root, matte, Vector3(9.6, 0.0, back_z - 1.8), Vector3(5.2, 8.2, 4.0),
		C_CREAM_WALL, C_CREAM_WALL_LIGHT, C_TILE_WHITE, C_TILE_RED, C_TILE_GREEN, true, false, 37, layout)
	_build_building(root, matte, Vector3(left_x - 2.0, 0.0, -1.2), Vector3(4.0, 7.0, 14.0),
		C_BLUE_WALL, C_BLUE_WALL_LIGHT, C_TILE_WHITE, C_TILE_GREEN, C_TILE_BLUE, false, false, 53, layout)

	# Wooden painted kiosk booth pushed back (back wall at z = -7.65) with open side gaps at x = -4.0 and x = +0.5
	var kiosk_center := Vector3(-1.8, 0.12, -7.15)
	# Back wooden + teal paneled wall (clear behind cook_spot z = -6.80)
	matte.add_box_grounded(Vector3(7.6, 2.75, 0.24), C_WOOD, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(0.0, 0.0, -0.50)))
	matte.add_box_grounded(Vector3(7.5, 1.15, 0.28), C_CART_TEAL, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(0.0, 0.0, -0.48)))
	matte.add_box_grounded(Vector3(7.65, 0.08, 0.30), C_CART_CREAM, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(0.0, 1.15, -0.48)))
	# Wood timber ribs & back-corner support posts (leaving x = -4.0 and x = +0.5 completely open at ground level)
	for px: float in [-3.7, -1.85, 0.0, 1.85, 3.7]:
		matte.add_box_grounded(Vector3(0.16, 2.85, 0.32), C_WOOD_DARK, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(px, 0.0, -0.47)))
	for sd: float in [-1.0, 1.0]:
		# Overhead side valance beams only (y >= 2.25) so walk aisles x=-4.0 and x=+0.5 stay unobstructed
		matte.add_box_grounded(Vector3(0.20, 0.55, 1.65), C_WOOD, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(sd * 3.75, 2.20, 0.22)))
		matte.add_box_grounded(Vector3(0.24, 0.20, 1.67), C_CART_TEAL_DARK, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(sd * 3.75, 2.20, 0.22)))

	# Pitched striped corrugated awning spanning over kiosk front
	var roof_origin: Vector3 = kiosk_center + Vector3(0.0, 2.82, -0.50)
	var roof_tilt := Basis(Vector3.RIGHT, 0.22)
	for i: int in range(16):
		var scol: Color = C_CART_CREAM if (i % 2 == 1) else (C_CART_TEAL if (i % 4 == 0) else C_CART_RED)
		var sx: float = -3.84 + 0.24 + float(i) * 0.48
		matte.add_box_centered(Vector3(0.48, 0.07, 2.35), scol, Transform3D(roof_tilt, roof_origin + Vector3(sx, -0.10, 1.06)))
		# Hanging scallops
		var ey: float = roof_origin.y - 0.35
		var ez: float = roof_origin.z + 2.21
		matte.add_tri_double(
			Vector3(roof_origin.x + sx - 0.24, ey, ez),
			Vector3(roof_origin.x + sx + 0.24, ey, ez),
			Vector3(roof_origin.x + sx, ey - 0.22, ez),
			scol
		)

	# Kiosk fascia sign ("الكشك")
	_add_sign_plaque(root, matte, kiosk_center + Vector3(0.0, 3.22, 0.22), Vector2(3.1, 0.78),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 94, 34)

	# Hanging garlic & pepper garlands along kiosk eaves
	for gx: float in [-2.8, -0.9, 1.0, 2.7]:
		_add_garlic_pepper_garland(matte, kiosk_center + Vector3(gx, 2.40, 1.58))

	# Two flanking wooden lantern posts (behind sidewalk edge, zero walk block)
	_add_lantern_post(matte, metal, Vector3(-6.2, 0.12, -6.9), 2.95)
	_add_lantern_post(matte, metal, Vector3(2.8, 0.12, -6.9), 2.95)

	# Ful cart + pan stand + table + stools
	_build_ful_cart(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), true, 0)
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0)
	_build_tables_and_stools(matte, layout["tables"], false)

	_add_plant(matte, Vector3(-6.4, 0.12, -4.8), 1.05)
	_add_string_lights(matte, Vector3(-6.8, 5.1, -7.4), Vector3(6.8, 5.0, -7.6), 0.85, 13)


# ==============================================================================
# STAGE 3: المحل الصغير (Indoor-outdoor tiled shopfront, glass display, indoor counter)
# ==============================================================================

func _build_stage_3(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	_build_ground(root, C_ASPHALT, C_PAVE_LINE, 8)

	var bmin: Vector2 = layout["bounds_min_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1

	# Checkerboard cream/green/red shop floor inside the shop zone (y = 0.005 so pads & rings render cleanly on top)
	var shop_tile_tex: ImageTexture = _get_tile_tex("s3_floor", C_TILE_CREAM, C_TILE_GREEN, C_TILE_RED, 10)
	_add_flat_floor_quad(root, Vector3(-0.4, 0.005, -4.8), Vector2(14.2, 6.2), shop_tile_tex, Vector2(7.0, 3.1))
	matte.add_box_grounded(Vector3(14.3, 0.008, 0.18), C_CURB, Transform3D(Basis.IDENTITY, Vector3(-0.4, 0.0, -1.70)))

	# Back & left tiled shopfront walls (low-poly dado + upper plaster + display window)
	_build_shop_wall_back(root, matte, glass, Vector3(-0.2, 0.0, back_z), 15.2, 5.6, C_CREAM_WALL, C_TILE_GREEN, C_TILE_WHITE, C_TILE_RED)
	_build_shop_wall_left(root, matte, Vector3(left_x, 0.0, -2.0), 12.6, 5.4, C_CREAM_WALL_LIGHT, C_TILE_GREEN, C_TILE_WHITE, C_TILE_BLUE)

	# Neighboring background buildings behind shop roof for skyline depth
	_build_building(root, matte, Vector3(-4.5, 0.0, back_z - 2.4), Vector3(7.0, 8.0, 4.0),
		C_OCHRE, C_OCHRE_LIGHT, C_TILE_WHITE, C_TILE_GREEN, C_TILE_BLUE, true, false, 17, layout)
	_build_building(root, matte, Vector3(4.2, 0.0, back_z - 2.4), Vector3(7.6, 7.2, 4.0),
		C_ROSE, C_ROSE_LIGHT, C_TILE_WHITE, C_TILE_BLUE, C_TILE_GREEN, true, false, 29, layout)

	# Shopfront glass display window on back-right wall
	var win_pos := Vector3(4.6, 2.1, back_z + 0.16)
	matte.add_box_centered(Vector3(2.8, 1.7, 0.12), C_WOOD_DARK, Transform3D(Basis.IDENTITY, win_pos))
	glass.add_box_centered(Vector3(2.56, 1.46, 0.05), C_GLASS, Transform3D(Basis.IDENTITY, win_pos + Vector3(0.0, 0.0, 0.03)))
	matte.add_box_centered(Vector3(0.08, 1.5, 0.14), C_WOOD_DARK, Transform3D(Basis.IDENTITY, win_pos + Vector3(0.0, 0.0, 0.03)))

	# Warm painted shop sign ("المحل الصغير") mounted on fascia
	_add_sign_plaque(root, matte, Vector3(-1.4, 3.85, back_z + 0.25), Vector2(4.2, 0.95),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 104, 36, true)

	# Shop canopy overhang along back wall
	matte.add_box_centered(Vector3(14.0, 0.10, 1.45), C_CART_TEAL_DARK,
		Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(-0.2, 3.25, back_z + 0.72)))

	# Indoor steel counter (replaces wheeled cart with built-in tiled/steel counter)
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0)
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
	_build_tables_and_stools(matte, layout["tables"], false)

	_add_plant(matte, Vector3(-6.8, 0.005, -6.8), 1.15)
	_add_plant(matte, Vector3(6.4, 0.005, -6.6), 1.1)
	_add_string_lights(matte, Vector3(-7.0, 4.8, back_z + 1.1), Vector3(6.8, 4.8, back_z + 1.1), 0.7, 14)


# ==============================================================================
# STAGE 4: محل الحي (Full neighbourhood shopfront, canopy, 2 terrace tables, lamps)
# ==============================================================================

func _build_stage_4(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	_build_ground(root, C_ASPHALT, C_PAVE_LINE, 8)

	var bmin: Vector2 = layout["bounds_min_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1

	# Full indoor tiled shop floor + right-side sidewalk dining terrace (y <= 0.005)
	var shop_tile_tex: ImageTexture = _get_tile_tex("s4_floor", C_TILE_CREAM, C_TILE_GREEN, C_TILE_RED, 10)
	_add_flat_floor_quad(root, Vector3(-0.2, 0.005, -4.9), Vector2(15.6, 6.0), shop_tile_tex, Vector2(7.8, 3.0))
	var terrace_tex: ImageTexture = _get_tile_tex("s4_terrace", C_SIDEWALK, C_TILE_CREAM, C_CURB, 8)
	_add_flat_floor_quad(root, Vector3(5.3, 0.004, -2.0), Vector2(5.4, 6.2), terrace_tex, Vector2(2.7, 3.1))
	matte.add_box_grounded(Vector3(15.7, 0.008, 0.18), C_CURB, Transform3D(Basis.IDENTITY, Vector3(-0.2, 0.0, -1.90)))

	# Neighbourhood shopfront facade & left tiled wall
	_build_shop_wall_back(root, matte, glass, Vector3(0.1, 0.0, back_z), 16.4, 6.2, C_OCHRE_LIGHT, C_TILE_GREEN, C_TILE_WHITE, C_TILE_RED)
	_build_shop_wall_left(root, matte, Vector3(left_x, 0.0, -1.5), 14.2, 5.8, C_CREAM_WALL_LIGHT, C_TILE_BLUE, C_TILE_WHITE, C_TILE_GREEN)

	# Upper shuttered neighbourhood windows above canopy
	for wx: float in [-4.8, -1.2, 2.4, 5.8]:
		_add_shuttered_window(matte, Vector3(wx, 4.65, back_z + 0.12))

	# Extended red & cream striped storefront canopy (cantilevered from back facade)
	var canopy_origin := Vector3(0.0, 3.45, back_z + 0.15)
	var canopy_tilt := Basis(Vector3.RIGHT, 0.18)
	for i: int in range(22):
		var scol: Color = C_CART_CREAM if (i % 2 == 1) else C_CART_RED
		var sx: float = -6.6 + 0.3 + float(i) * 0.6
		matte.add_box_centered(Vector3(0.6, 0.08, 2.1), scol, Transform3D(canopy_tilt, canopy_origin + Vector3(sx, -0.10, 0.98)))
		var ey: float = canopy_origin.y - 0.32
		var ez: float = canopy_origin.z + 2.02
		matte.add_tri_double(
			Vector3(canopy_origin.x + sx - 0.3, ey, ez),
			Vector3(canopy_origin.x + sx + 0.3, ey, ez),
			Vector3(canopy_origin.x + sx, ey - 0.22, ez),
			scol
		)

	# Neighbourhood sign ("محل الحي")
	_add_sign_plaque(root, matte, Vector3(0.0, 4.05, back_z + 0.35), Vector2(4.6, 1.02),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 108, 36, true)

	# Indoor counter + pan stand + 2 sidewalk tables (6 stools)
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0)
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
	_build_tables_and_stools(matte, layout["tables"], false)

	# Street lamp posts along right terrace edge + potted plants
	_add_lantern_post(matte, metal, Vector3(7.4, 0.005, -6.5), 3.3)
	_add_lantern_post(matte, metal, Vector3(7.4, 0.005, 0.9), 3.3)
	_add_plant(matte, Vector3(-7.0, 0.005, -6.8), 1.15)
	_add_plant(matte, Vector3(7.1, 0.005, -3.0), 1.05)
	_add_string_lights(matte, Vector3(-7.2, 5.0, back_z + 1.2), Vector3(7.4, 5.0, back_z + 1.2), 0.75, 16)


# ==============================================================================
# STAGE 5: المطعم الشعبي (Popular Restaurant: indoor hall, ceiling fans, pickle shelf)
# ==============================================================================

func _build_stage_5(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1
	var span_w: float = (bmax.x - bmin.x) + 1.0
	var center_x: float = (bmin.x + bmax.x) * 0.5

	_build_hall_shell(root, matte, layout, 5, 6.4, 2.2, C_ROSE_LIGHT, C_OCHRE_LIGHT,
		C_TILE_CREAM, C_TILE_GREEN, C_TILE_RED, C_ASPHALT)

	# Structural wall pilasters framing the popular restaurant hall
	for px: float in [-7.6, -3.8, 0.0, 3.8, 7.6]:
		matte.add_box_grounded(Vector3(0.36, 6.4, 0.24), C_CREAM_WALL_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(px, 0.0, back_z + 0.12)))

	# Warm timber ceiling beams high along the back bay (zero occlusion of signs/stations)
	matte.add_box_centered(Vector3(span_w + 1.0, 0.24, 0.28), C_WOOD_DARK,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 5.95, back_z + 0.35)))
	matte.add_box_centered(Vector3(span_w + 1.0, 0.24, 0.28), C_WOOD_DARK,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 5.95, back_z + 2.25)))
	for bx: float in [-6.0, -2.0, 2.0, 6.0]:
		matte.add_box_centered(Vector3(0.24, 0.28, 2.4), C_WOOD,
			Transform3D(Basis.IDENTITY, Vector3(bx, 6.02, back_z + 1.25)))

	# Glowing-look painted restaurant tin sign ("المطعم الشعبي" / "فول وطعمية ومخلل")
	_add_sign_plaque(root, matte, Vector3(-0.3, 4.35, back_z + 0.38), Vector2(5.2, 1.12),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 112, 38, true)
	# Decorative warm matte tin-sign marquee bulbs along top rim (NO real-time lights)
	for i: int in range(9):
		var lx: float = -2.7 + float(i) * 0.60
		matte.add_sphere(0.065, 6, 4, Color("#FFE49E"), Vector3.ONE,
			Transform3D(Basis.IDENTITY, Vector3(lx, 4.96, back_z + 0.42)))

	# Decorative chalkboard menu boards on back wall
	_add_menu_board(root, matte, Vector3(-4.8, 2.95, back_z + 0.14), Vector2(2.2, 1.05),
		"فول بالزيت الحار\nطعمية سخنة وبطاطس")
	_add_menu_board(root, matte, Vector3(0.8, 2.95, back_z + 0.14), Vector2(2.0, 1.05),
		"سندوتش مشكل\nعيش بلدي طازة")

	# Pickle-shelf backdrop behind pickles station (3.6, 0.12, -5.6)
	_add_pickle_shelf_backdrop(matte, metal, glass, Vector3(4.3, 2.05, back_z + 0.22))

	# 2 animated low-poly ceiling fans (rotate in _process with zero allocations)
	_add_ceiling_fan(root, metal, Vector3(-2.6, 5.25, back_z + 1.85))
	_add_ceiling_fan(root, metal, Vector3(3.0, 5.25, back_z + 1.85))

	# Stations + wooden dining tables & colorful stools
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0)
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
	_build_tables_and_stools(matte, layout["tables"], true)

	_add_plant(matte, Vector3(bmin.x + 0.45, 0.005, back_z + 0.75), 1.15)
	_add_plant(matte, Vector3(bmax.x - 0.45, 0.005, back_z + 0.75), 1.15)
	_add_string_lights(matte, Vector3(bmin.x + 0.2, 5.3, back_z + 1.3), Vector3(bmax.x - 0.2, 5.3, back_z + 1.3), 0.7, 16)


# ==============================================================================
# STAGE 6: المطعم الكبير (Big Restaurant, 2 Floors: mezzanine, stairs, lamps, bay)
# ==============================================================================

func _build_stage_6(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1
	var span_w: float = (bmax.x - bmin.x) + 1.0
	var center_x: float = (bmin.x + bmax.x) * 0.5

	_build_hall_shell(root, matte, layout, 6, 7.2, 2.0, C_OCHRE_LIGHT, C_CREAM_WALL_LIGHT,
		C_TILE_CREAM, C_TILE_RED, C_TILE_GREEN, C_ASPHALT)

	# 2nd-floor mezzanine balcony along the back wall (z = back_z .. back_z + 1.45, y = 3.55)
	var mez_w: float = span_w + 1.2
	var mez_y: float = 3.55
	var mez_front_z: float = back_z + 1.42
	matte.add_box_grounded(Vector3(mez_w, 0.26, 1.45), C_WOOD_DARK,
		Transform3D(Basis.IDENTITY, Vector3(center_x, mez_y, back_z + 0.72)))
	matte.add_box_grounded(Vector3(mez_w + 0.08, 0.10, 0.16), C_WOOD_LIGHT,
		Transform3D(Basis.IDENTITY, Vector3(center_x, mez_y + 0.24, mez_front_z)))
	# End corner pillars & underside wall corbels supporting the mezzanine safely behind stations
	for cx: float in [bmin.x + 0.15, bmax.x - 0.15]:
		matte.add_box_grounded(Vector3(0.32, mez_y, 0.32), C_WOOD_DARK,
			Transform3D(Basis.IDENTITY, Vector3(cx, 0.005, mez_front_z - 0.14)))
	for ax: float in [-5.8, -2.0, 2.0, 5.8]:
		matte.add_box_grounded(Vector3(0.24, 0.55, 1.15), C_WOOD,
			Transform3D(Basis.IDENTITY, Vector3(ax, mez_y - 0.50, back_z + 0.62)))

	# Wooden & brass balustrade railing along the mezzanine edge
	var rail_y: float = mez_y + 0.28
	matte.add_box_grounded(Vector3(mez_w - 0.2, 0.08, 0.08), C_WOOD_LIGHT,
		Transform3D(Basis.IDENTITY, Vector3(center_x, rail_y + 0.74, mez_front_z)))
	matte.add_box_grounded(Vector3(mez_w - 0.2, 0.06, 0.07), C_WOOD_DARK,
		Transform3D(Basis.IDENTITY, Vector3(center_x, rail_y + 0.06, mez_front_z)))
	var post_count: int = 11
	for i: int in range(post_count):
		var px: float = (center_x - mez_w * 0.46) + float(i) * (mez_w * 0.92 / float(post_count - 1))
		matte.add_box_grounded(Vector3(0.11, 0.84, 0.11), C_WOOD_DARK,
			Transform3D(Basis.IDENTITY, Vector3(px, rail_y, mez_front_z)))
		metal.add_sphere(0.07, 6, 4, C_GOLD, Vector3.ONE,
			Transform3D(Basis.IDENTITY, Vector3(px, rail_y + 0.90, mez_front_z)))
	var baluster_count: int = 34
	for j: int in range(baluster_count):
		var bx: float = (center_x - mez_w * 0.45) + float(j) * (mez_w * 0.90 / float(baluster_count - 1))
		metal.add_cylinder_grounded(0.022, 0.022, 0.68, 6, C_COPPER_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(bx, rail_y + 0.08, mez_front_z)))

	# Upper 2nd-floor shuttered windows on back & left walls above mezzanine
	for wx: float in [-5.6, -2.8, 2.8, 5.6]:
		_add_shuttered_window(matte, Vector3(wx, 5.55, back_z + 0.12))
	for wz: float in [-5.0, -1.0, 3.0]:
		_add_shuttered_window_rot_y(matte, Vector3(left_x + 0.12, 5.15, wz), PI * 0.5)

	# Staircase hints in far-left and far-right back corners (completely clear of stations & stools)
	_add_corner_stair_hint(matte, metal, Vector3(-7.75, 0.005, back_z + 0.95), 1.0)
	_add_corner_stair_hint(matte, metal, Vector3(7.85, 0.005, back_z + 0.95), -1.0)

	# Grand restaurant sign ("المطعم الكبير" / "صواني وتوصيل سريع")
	_add_sign_plaque(root, matte, Vector3(0.0, 5.25, back_z + 0.48), Vector2(5.6, 1.18),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 116, 40, true)

	# Striped canopy below mezzanine edge
	for i: int in range(22):
		var scol: Color = C_CART_CREAM if (i % 2 == 1) else C_CART_RED
		var sx: float = -6.6 + 0.3 + float(i) * 0.62
		matte.add_box_centered(Vector3(0.62, 0.07, 1.25), scol,
			Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(center_x + sx, 3.30, mez_front_z + 0.56)))

	# Hanging vintage pendant lamps (matte warm bulbs, ZERO real-time lights)
	for lx: float in [-4.8, -1.6, 1.8, 5.0]:
		_add_pendant_lamp(matte, metal, Vector3(lx, mez_y - 0.02, mez_front_z + 0.45), 0.72)
	_add_pendant_lamp(matte, metal, Vector3(5.6, 5.85, -3.8), 1.15)
	_add_pendant_lamp(matte, metal, Vector3(5.6, 5.85, -0.5), 1.15)

	# Overhead timber ceiling rafters + 2 animated ceiling fans (Stages 5-6)
	for bx: float in [-3.4, 3.6]:
		matte.add_box_centered(Vector3(0.24, 0.24, 2.2), C_WOOD_DARK,
			Transform3D(Basis.IDENTITY, Vector3(bx, 6.25, back_z + 2.1)))
	_add_ceiling_fan(root, metal, Vector3(-3.4, 5.55, back_z + 2.25))
	_add_ceiling_fan(root, metal, Vector3(3.6, 5.55, back_z + 2.25))

	# Painted delivery parking bay lines near right-front delivery point (6.6, 0.0, 2.2)
	var extra_st: Dictionary = layout["extra_stations"]
	var deliv_pos: Vector3 = (extra_st["delivery"] as Dictionary)["pos"]
	_add_delivery_bay_markings(matte, metal, deliv_pos)

	# Stations + 3 family dining tables with colorful stools
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0)
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
	_build_tables_and_stools(matte, layout["tables"], true)

	_add_plant(matte, Vector3(bmin.x + 0.55, 0.005, bmax.y - 0.55), 1.15)
	_add_plant(matte, Vector3(bmax.x - 0.55, 0.005, back_z + 2.05), 1.10)


# ==============================================================================
# STAGE 7: فرع وسط البلد (Downtown Cairo Khedivial stone, arches, wrought iron)
# ==============================================================================

func _build_stage_7(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1
	var span_w: float = (bmax.x - bmin.x) + 1.0
	var span_d: float = (bmax.y - bmin.y) + 0.6
	var center_x: float = (bmin.x + bmax.x) * 0.5
	var center_z: float = (bmin.y + bmax.y) * 0.5

	_build_hall_shell(root, matte, layout, 7, 7.6, 1.6, C_DOWNTOWN_STONE, C_DOWNTOWN_STONE_LIGHT,
		C_TILE_CREAM, C_TILE_BLUE, C_TILE_RED, Color("#8D8070"))

	# Classic Khedivial stone belt-course cornices & dentil roof cornice
	matte.add_box_grounded(Vector3(span_w + 1.6, 0.24, 0.44), C_DOWNTOWN_STONE_LIGHT,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 3.65, back_z + 0.08)))
	matte.add_box_grounded(Vector3(0.44, 0.24, span_d + 1.8), C_DOWNTOWN_STONE_LIGHT,
		Transform3D(Basis.IDENTITY, Vector3(left_x + 0.08, 3.65, center_z)))
	matte.add_box_grounded(Vector3(span_w + 1.8, 0.34, 0.62), C_LEDGE,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 7.45, back_z + 0.12)))
	# Dentil cornice blocks along top eaves
	for i: int in range(18):
		var dx: float = -7.65 + float(i) * 0.90
		matte.add_box_grounded(Vector3(0.32, 0.22, 0.26), C_DOWNTOWN_STONE_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(dx, 7.22, back_z + 0.28)))

	# Tall Khedivial stone pilasters on back & left facades
	for px: float in [-7.6, -3.8, 0.0, 3.8, 7.6]:
		matte.add_box_grounded(Vector3(0.48, 7.45, 0.36), C_DOWNTOWN_STONE_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(px, 0.0, back_z + 0.16)))
		matte.add_box_grounded(Vector3(0.62, 0.18, 0.44), C_LEDGE,
			Transform3D(Basis.IDENTITY, Vector3(px, 7.28, back_z + 0.18)))
	for pz: float in [-5.8, -1.8, 2.2, 6.2]:
		matte.add_box_grounded(Vector3(0.36, 7.05, 0.48), C_DOWNTOWN_STONE_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(left_x + 0.16, 0.0, pz)))

	# Arched tall shuttered windows on 2nd story (back + left facades)
	for wx: float in [-5.7, -1.9, 1.9, 5.7]:
		_add_arched_shuttered_window(matte, Vector3(wx, 5.45, back_z + 0.10), 0.0)
	for wz: float in [-3.8, 0.2, 4.2]:
		_add_arched_shuttered_window(matte, Vector3(left_x + 0.10, 5.25, wz), PI * 0.5)

	# Wrought-iron balcony railings on projecting Khedivial stone balconies
	_add_khedivial_balcony(matte, metal, Vector3(-4.2, 4.00, back_z + 0.42), 3.2, 0.0)
	_add_khedivial_balcony(matte, metal, Vector3(4.2, 4.00, back_z + 0.42), 3.2, 0.0)
	_add_khedivial_balcony(matte, metal, Vector3(left_x + 0.42, 3.95, 0.2), 2.8, PI * 0.5)

	# Classic teal-and-cream café storefront awning with wrought-iron brackets
	var awn_y: float = 3.28
	for i: int in range(24):
		var scol: Color = C_CART_CREAM if (i % 2 == 1) else C_CART_TEAL
		var sx: float = -7.2 + 0.3 + float(i) * 0.62
		matte.add_box_centered(Vector3(0.62, 0.08, 1.85), scol,
			Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(center_x + sx, awn_y, back_z + 0.98)))
		var ey: float = awn_y - 0.22
		var ez: float = back_z + 1.90
		matte.add_tri_double(
			Vector3(center_x + sx - 0.31, ey, ez),
			Vector3(center_x + sx + 0.31, ey, ez),
			Vector3(center_x + sx, ey - 0.20, ez),
			scol
		)
	for bx: float in [-6.0, -2.0, 2.0, 6.0]:
		metal.add_box_centered(Vector3(0.06, 0.06, 1.55), C_IRON,
			Transform3D(Basis(Vector3.RIGHT, -0.35), Vector3(bx, awn_y - 0.38, back_z + 0.72)))

	# Classic Downtown Cairo sign ("فرع وسط البلد" / "أصالة وسط البلد")
	_add_sign_plaque(root, matte, Vector3(0.0, 4.45, back_z + 0.45), Vector2(4.9, 1.10),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 112, 38, true)

	# Vintage cast-iron streetlamps along the tiled terrace perimeter (clear of tables/delivery)
	_add_vintage_streetlamp(matte, metal, Vector3(bmax.x + 0.18, 0.005, -5.9), 3.6)
	_add_vintage_streetlamp(matte, metal, Vector3(bmax.x + 0.18, 0.005, 0.4), 3.6)
	_add_vintage_streetlamp(matte, metal, Vector3(bmin.x + 0.45, 0.005, bmax.y - 0.25), 3.6)

	# Painted delivery bay markings also kept clean for Stage 7 delivery point
	var extra_st: Dictionary = layout["extra_stations"]
	var deliv_pos: Vector3 = (extra_st["delivery"] as Dictionary)["pos"]
	_add_delivery_bay_markings(matte, metal, deliv_pos)

	# Stations + cream-topped café tables & colorful stools
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0)
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
	_build_tables_and_stools(matte, layout["tables"], true)

	_add_plant(matte, Vector3(bmin.x + 0.55, 0.005, back_z + 0.85), 1.15)
	_add_plant(matte, Vector3(bmax.x - 0.55, 0.005, back_z + 0.85), 1.15)
	_add_string_lights(matte, Vector3(bmin.x + 0.2, 5.1, back_z + 1.3), Vector3(bmax.x - 0.2, 5.1, back_z + 1.3), 0.7, 16)


# ==============================================================================
# STAGE 8: فرع مصر الجديدة (Heliopolis arched colonnade, palms, boulevard tiles)
# ==============================================================================

func _build_stage_8(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1
	var span_w: float = (bmax.x - bmin.x) + 1.0
	var span_d: float = (bmax.y - bmin.y) + 0.6
	var center_x: float = (bmin.x + bmax.x) * 0.5
	var center_z: float = (bmin.y + bmax.y) * 0.5

	_build_ground(root, Color("#A89A82"), C_PAVE_LINE, 10)

	# Wide clean cream-and-terracotta geometric boulevard sidewalk tiles (y = 0.005)
	var floor_tex: ImageTexture = _get_tile_tex("s8_heliopolis", C_TILE_CREAM, C_TERRACOTTA, C_OCHRE_LIGHT, 12)
	_add_flat_floor_quad(root, Vector3(center_x, 0.005, center_z - 0.1), Vector2(span_w, span_d),
		floor_tex, Vector2(span_w * 0.5, span_d * 0.5))
	matte.add_box_grounded(Vector3(span_w + 0.2, 0.008, 0.22), C_CURB,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 0.0, bmax.y + 0.2)))

	# Heliopolis cream sandstone back & left facades
	var wall_h: float = 7.4
	var w_back: float = span_w + 1.4
	var d_left: float = span_d + 1.6
	matte.add_box_grounded(Vector3(w_back, wall_h, 0.6), C_DOWNTOWN_STONE_LIGHT,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 0.0, back_z - 0.3)))
	matte.add_box_grounded(Vector3(w_back + 0.3, 0.32, 0.90), C_LEDGE,
		Transform3D(Basis.IDENTITY, Vector3(center_x, wall_h, back_z - 0.2)))
	matte.add_box_grounded(Vector3(w_back + 0.08, 0.10, 0.68), C_TERRACOTTA,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 1.9, back_z - 0.3)))

	matte.add_box_grounded(Vector3(0.6, wall_h - 0.4, d_left), C_CREAM_WALL_LIGHT,
		Transform3D(Basis.IDENTITY, Vector3(left_x - 0.3, 0.0, center_z)))
	matte.add_box_grounded(Vector3(0.8, 0.26, d_left + 0.2), C_LEDGE,
		Transform3D(Basis.IDENTITY, Vector3(left_x - 0.3, wall_h - 0.4, center_z)))
	matte.add_box_grounded(Vector3(0.68, 0.10, d_left + 0.08), C_TERRACOTTA,
		Transform3D(Basis.IDENTITY, Vector3(left_x - 0.3, 1.9, center_z)))

	var dado_tex: ImageTexture = _get_tile_tex("s8_dado", C_TILE_CREAM, C_TERRACOTTA, C_TILE_GREEN, 10)
	_add_textured_quad(root, Vector3(center_x, 0.95, back_z + 0.015), Vector2(w_back, 1.9),
		0.0, dado_tex, Vector2(w_back / 1.6, 1.2))
	_add_textured_quad(root, Vector3(left_x + 0.015, 0.95, center_z), Vector2(d_left, 1.9),
		PI * 0.5, dado_tex, Vector2(d_left / 1.6, 1.2))

	# Iconic Heliopolis arched colonnade portico along the back facade
	var col_z: float = back_z + 0.85
	var col_xs: Array[float] = [-7.6, -3.8, 0.0, 3.8, 7.6]
	for cx_p: float in col_xs:
		_add_colonnade_column(matte, metal, Vector3(cx_p, 0.005, col_z), 3.35)
		matte.add_box_centered(Vector3(0.36, 0.18, 0.95), C_DOWNTOWN_STONE,
			Transform3D(Basis.IDENTITY, Vector3(cx_p, 3.95, back_z + 0.42)))
	for i: int in range(col_xs.size() - 1):
		var mid_x: float = (col_xs[i] + col_xs[i + 1]) * 0.5
		_add_colonnade_arch(matte, Vector3(mid_x, 3.35, col_z), 3.8, 0.44)

	# Sandstone cornice beam + upper Heliopolis arched windows + stepped parapet crest
	matte.add_box_grounded(Vector3(span_w + 1.4, 0.34, 1.05), C_DOWNTOWN_STONE,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 4.35, back_z + 0.45)))
	matte.add_box_grounded(Vector3(span_w + 1.5, 0.14, 1.15), C_LEDGE,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 4.68, back_z + 0.46)))
	for wx: float in [-5.7, -1.9, 1.9, 5.7]:
		_add_arched_shuttered_window(matte, Vector3(wx, 5.75, back_z + 0.12), 0.0)
	for wz: float in [-4.0, 0.2, 4.4]:
		_add_arched_shuttered_window(matte, Vector3(left_x + 0.10, 5.35, wz), PI * 0.5)
	for dx: float in [-6.8, -3.4, 0.0, 3.4, 6.8]:
		matte.add_box_grounded(Vector3(0.90, 0.36, 0.28), C_TERRACOTTA,
			Transform3D(Basis.IDENTITY, Vector3(dx, wall_h + 0.28, back_z + 0.04)))

	# Red / Cream / Gold striped terrace awning cantilevered from colonnade
	var awn_y: float = 3.28
	for i: int in range(26):
		var mod3: int = i % 3
		var scol: Color = C_CART_RED if mod3 == 0 else (C_CART_CREAM if mod3 == 1 else C_GOLD)
		var sx: float = -7.65 + 0.31 + float(i) * 0.61
		matte.add_box_centered(Vector3(0.61, 0.08, 1.55), scol,
			Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(center_x + sx, awn_y, col_z + 0.72)))
		var ey: float = awn_y - 0.19
		var ez: float = col_z + 1.48
		matte.add_tri_double(
			Vector3(center_x + sx - 0.305, ey, ez),
			Vector3(center_x + sx + 0.305, ey, ez),
			Vector3(center_x + sx, ey - 0.18, ez),
			scol
		)

	# Heliopolis branch sign ("فرع مصر الجديدة" / "فول بالسمنة البلدي")
	_add_sign_plaque(root, matte, Vector3(0.0, 5.08, back_z + 0.78), Vector2(5.4, 1.15),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 112, 38, true)

	# 3 low-poly palm trees framing the boulevard perimeter (clear of stations/tables/paths)
	_add_palm_tree(matte, Vector3(-8.1, 0.005, 6.5), 1.15, 0.4)
	_add_palm_tree(matte, Vector3(8.3, 0.005, -7.1), 1.25, -0.5)
	_add_palm_tree(matte, Vector3(8.9, 0.0, 0.4), 1.20, 0.9)

	# Ornate warm brass streetlamps (matte warm bulbs, ZERO real-time lights)
	_add_brass_streetlamp(matte, metal, Vector3(8.75, 0.0, -5.8), 3.7)
	_add_brass_streetlamp(matte, metal, Vector3(8.75, 0.0, 6.4), 3.7)
	_add_brass_streetlamp(matte, metal, Vector3(-8.2, 0.005, -0.6), 3.7)

	var extra_st: Dictionary = layout["extra_stations"]
	var deliv_pos: Vector3 = (extra_st["delivery"] as Dictionary)["pos"]
	_add_delivery_bay_markings(matte, metal, deliv_pos)

	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0)
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
	_build_tables_and_stools(matte, layout["tables"], true)

	_add_plant(matte, Vector3(bmin.x + 0.55, 0.005, back_z + 0.9), 1.15)
	_add_plant(matte, Vector3(bmax.x - 0.55, 0.005, back_z + 0.9), 1.15)
	_add_string_lights(matte, Vector3(bmin.x + 0.2, 4.9, col_z + 0.6), Vector3(bmax.x - 0.2, 4.9, col_z + 0.6), 0.7, 16)


# ==============================================================================
# STAGE 9: فرع المعادي (Modern leafy Maadi café pergola, planters, VIP Lounge)
# ==============================================================================

func _build_stage_9(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1
	var span_w: float = (bmax.x - bmin.x) + 1.0
	var span_d: float = (bmax.y - bmin.y) + 0.6
	var center_x: float = (bmin.x + bmax.x) * 0.5
	var center_z: float = (bmin.y + bmax.y) * 0.5

	var wall_h: float = 7.2
	_build_hall_shell(root, matte, layout, 9, wall_h, 2.0, C_MAADI_SAGE, C_MAADI_SAGE_LIGHT,
		C_TILE_CREAM, C_MAADI_SAGE, C_WOOD_LIGHT, Color("#8F8978"))

	# Horizontal cedar slat accents along upper café dado + modern tall windows
	for slat_y: float in [2.35, 2.65, 2.95]:
		matte.add_box_grounded(Vector3(span_w + 1.2, 0.08, 0.12), C_WOOD_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(center_x, slat_y, back_z + 0.04)))
		matte.add_box_grounded(Vector3(0.12, 0.08, span_d + 1.4), C_WOOD_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(left_x + 0.04, slat_y, center_z)))
	for wx: float in [-5.6, -2.0, 1.8, 5.4]:
		_add_shuttered_window(matte, Vector3(wx, 5.35, back_z + 0.10))
	for wz: float in [-4.0, 0.2, 4.4]:
		_add_shuttered_window_rot_y(matte, Vector3(left_x + 0.10, 5.15, wz), PI * 0.5)

	# Warm cedar & teal wooden pergola stretching over the dining terrace with climbing greenery
	_add_maadi_pergola(matte, metal, back_z)

	# Modern wood-and-teal kitchen overhang + Maadi branch sign ("فرع المعادي")
	matte.add_box_centered(Vector3(9.6, 0.14, 1.55), C_CART_TEAL_DARK,
		Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(-1.4, 3.45, back_z + 0.85)))
	matte.add_box_centered(Vector3(9.65, 0.10, 0.14), C_WOOD_LIGHT,
		Transform3D(Basis.IDENTITY, Vector3(-1.4, 3.35, back_z + 1.62)))
	_add_sign_plaque(root, matte, Vector3(-0.6, 4.55, back_z + 0.45), Vector2(5.2, 1.12),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 112, 38, true)

	# Distinct VIP Lounge corner framing Table 1 (tables[0] at 5.8, 0.0, -4.4)
	var tables: Array = layout["tables"]
	if not tables.is_empty():
		var vip_center: Vector3 = (tables[0] as Dictionary)["center"]
		_add_vip_lounge_corner(root, matte, metal, vip_center)

	# Lush clay/wood planter boxes lining the terrace border + potted palms & shrubs
	for px: float in [-4.8, -2.2, 7.4]:
		_add_planter_box(matte, Vector3(px, 0.005, 6.85), 0.0)
	_add_planter_box(matte, Vector3(-8.1, 0.005, 6.45), PI * 0.5)
	_add_planter_box(matte, Vector3(8.1, 0.005, -7.25), 0.0)

	_add_palm_tree(matte, Vector3(-8.0, 0.005, -7.2), 0.85, 0.5)
	_add_palm_tree(matte, Vector3(8.4, 0.005, -2.5), 0.90, -0.7)
	_add_plant(matte, Vector3(-8.1, 0.005, -0.6), 1.20)
	_add_plant(matte, Vector3(bmax.x - 0.5, 0.005, back_z + 0.95), 1.15)

	var extra_st: Dictionary = layout["extra_stations"]
	var deliv_pos: Vector3 = (extra_st["delivery"] as Dictionary)["pos"]
	_add_delivery_bay_markings(matte, metal, deliv_pos)

	# Modern wood-and-teal service counter fascia + pan stand + tables (Table 1 has velvet VIP stools)
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0, "maadi")
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
	_build_tables_and_stools(matte, tables, true, true)

	_add_string_lights(matte, Vector3(bmin.x + 0.2, 4.95, back_z + 1.3), Vector3(bmax.x - 0.2, 4.95, back_z + 1.3), 0.65, 16)


# ==============================================================================
# STAGE 10: السلسلة على النيل (Grand Nile Corniche Flagship HQ, river & feluccas)
# ==============================================================================

func _build_stage_10(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1
	var span_w: float = (bmax.x - bmin.x) + 1.0
	var span_d: float = (bmax.y - bmin.y) + 0.6
	var center_x: float = (bmin.x + bmax.x) * 0.5
	var center_z: float = (bmin.y + bmax.y) * 0.5

	_build_ground(root, Color("#B4A892"), C_PAVE_LINE, 10)

	# Luxury tiled Corniche promenade floor (y = 0.005)
	var floor_tex: ImageTexture = _get_tile_tex("s10_corniche", C_TILE_WHITE, C_TILE_BLUE, C_GOLD, 12)
	_add_flat_floor_quad(root, Vector3(center_x, 0.005, center_z - 0.1), Vector2(span_w, span_d),
		floor_tex, Vector2(span_w * 0.5, span_d * 0.5))
	matte.add_box_grounded(Vector3(span_w + 0.2, 0.008, 0.22), C_CURB,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 0.0, bmax.y + 0.2)))

	# Left flagship pavilion wing wall (cream stone & royal-blue tile wainscot + gold cornice)
	var wing_h: float = 6.8
	var d_left: float = span_d + 1.6
	_build_shop_wall_left(root, matte, Vector3(left_x, 0.0, center_z), d_left, wing_h,
		C_DOWNTOWN_STONE_LIGHT, C_TILE_BLUE, C_TILE_WHITE, C_GOLD)
	matte.add_box_grounded(Vector3(0.75, 0.14, d_left + 0.3), C_GOLD,
		Transform3D(Basis.IDENTITY, Vector3(left_x - 0.3, wing_h + 0.18, center_z)))
	for wz: float in [-4.4, -0.2, 4.0]:
		_add_arched_shuttered_window(matte, Vector3(left_x + 0.10, 4.85, wz), PI * 0.5)

	# Back backdrop (z <= -7.8): Cairo Nile Corniche cream stone balustrade + Nile River + 2 Feluccas
	_add_corniche_balustrade(matte, metal, -11.5, 13.5, -8.35)
	_add_nile_river_backdrop(matte, -8.55)
	_add_felucca(matte, metal, Vector3(-4.2, -0.20, -13.6), 0.28, 1.25)
	_add_felucca(matte, metal, Vector3(5.6, -0.20, -16.8), -0.35, 1.12)

	# Grand Nile Flagship Archway Portal behind the main counter (z = -7.6, completely clear of stations)
	var arch_z: float = -7.6
	for px: float in [-3.8, 3.4]:
		matte.add_box_grounded(Vector3(0.58, 0.42, 0.58), C_DOWNTOWN_STONE,
			Transform3D(Basis.IDENTITY, Vector3(px, 0.005, arch_z)))
		matte.add_box_grounded(Vector3(0.44, 4.2, 0.44), C_DOWNTOWN_STONE_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(px, 0.42, arch_z)))
		metal.add_box_grounded(Vector3(0.48, 0.10, 0.48), C_GOLD,
			Transform3D(Basis.IDENTITY, Vector3(px, 4.62, arch_z)))
		metal.add_sphere(0.18, 8, 5, C_GOLD, Vector3.ONE,
			Transform3D(Basis.IDENTITY, Vector3(px, 4.92, arch_z)))
	# Flagship teal-and-gold arch entablature & scalloped awning
	matte.add_box_grounded(Vector3(8.2, 0.65, 0.56), C_CART_TEAL_DARK,
		Transform3D(Basis.IDENTITY, Vector3(-0.2, 4.30, arch_z)))
	metal.add_box_grounded(Vector3(8.35, 0.10, 0.62), C_GOLD,
		Transform3D(Basis.IDENTITY, Vector3(-0.2, 4.95, arch_z)))
	for i: int in range(14):
		var scol: Color = C_CART_CREAM if (i % 2 == 1) else C_CART_TEAL
		var sx: float = -3.7 + 0.26 + float(i) * 0.53
		matte.add_box_centered(Vector3(0.53, 0.08, 1.35), scol,
			Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(sx, 3.42, arch_z + 0.68)))

	# Flagship sign ("السلسلة على النيل" / "الفرع الرئيسي") + golden crown emblem ("ملك الفول")
	_add_sign_plaque(root, matte, Vector3(-0.2, 4.95, arch_z + 0.34), Vector2(5.6, 1.18),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 112, 38, true)
	_add_sign_plaque(root, matte, Vector3(-0.2, 5.95, arch_z + 0.34), Vector2(2.6, 0.62),
		"ملك الفول", "", 84, 0, true)
	# Golden crown crest above flagship sign
	for cx_off: float in [-0.45, 0.0, 0.45]:
		var h_crown: float = 0.34 if cx_off == 0.0 else 0.24
		metal.add_cone_centered(0.13, h_crown, 5, C_GOLD,
			Transform3D(Basis.IDENTITY, Vector3(-0.2 + cx_off, 6.42, arch_z + 0.34)))

	# Tall Nile Corniche palm trees
	_add_palm_tree(matte, Vector3(-8.0, 0.005, -7.4), 1.35, 0.3)
	_add_palm_tree(matte, Vector3(8.2, 0.005, -7.4), 1.38, -0.4)
	_add_palm_tree(matte, Vector3(-8.0, 0.005, 6.5), 1.28, 0.7)
	_add_palm_tree(matte, Vector3(8.9, 0.0, -2.4), 1.32, -0.8)

	# Twin-globe Cairo Corniche lampposts (mounted cleanly on stone balustrade piers & promenade corners, ZERO real-time lights)
	_add_corniche_lamppost(matte, metal, Vector3(-5.25, 1.06, -8.35), 2.75)
	_add_corniche_lamppost(matte, metal, Vector3(7.25, 1.06, -8.35), 2.75)
	_add_corniche_lamppost(matte, metal, Vector3(8.65, 0.0, 6.4), 3.7)
	_add_corniche_lamppost(matte, metal, Vector3(-8.2, 0.005, -0.5), 3.7)

	var extra_st: Dictionary = layout["extra_stations"]
	var deliv_pos: Vector3 = (extra_st["delivery"] as Dictionary)["pos"]
	_add_delivery_bay_markings(matte, metal, deliv_pos)

	# Grand brass-and-teal flagship counter with golden crown accent + pan stand + 3 tables
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0, "flagship")
	_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
	_build_tables_and_stools(matte, layout["tables"], true)

	_add_plant(matte, Vector3(bmin.x + 0.55, 0.005, back_z + 1.0), 1.15)
	_add_plant(matte, Vector3(bmax.x - 0.55, 0.005, back_z + 1.0), 1.15)
	_add_string_lights(matte, Vector3(bmin.x + 0.2, 5.2, back_z + 1.3), Vector3(bmax.x - 0.2, 5.2, back_z + 1.3), 0.7, 16)


# ==============================================================================
# STAGES 11-16: EXPANSION BRANCHES (Minya, Cairo Zamalek/New Cairo, Alexandria)
# ==============================================================================

func _build_stage_11_to_16(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary, s: int) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1
	var span_w: float = (bmax.x - bmin.x) + 1.0
	var span_d: float = (bmax.y - bmin.y) + 0.6
	var center_x: float = (bmin.x + bmax.x) * 0.5
	var center_z: float = (bmin.y + bmax.y) * 0.5

	var extra_st: Dictionary = layout["extra_stations"]
	var deliv_pos: Vector3 = (extra_st["delivery"] as Dictionary)["pos"]

	if s <= 12:
		# STAGES 11-12: Minya Corniche (Upper Egypt warm sandstone, Nubian/Saidi dado, palm grove & Nile)
		_build_ground(root, Color("#B8A487"), C_PAVE_LINE, 10)
		var floor_tex: ImageTexture = _get_tile_tex("s%d_minya" % s, C_TILE_CREAM, C_TERRACOTTA, C_MINYA_SAND, 12)
		_add_flat_floor_quad(root, Vector3(center_x, 0.005, center_z - 0.1), Vector2(span_w, span_d),
			floor_tex, Vector2(span_w * 0.5, span_d * 0.5))
		matte.add_box_grounded(Vector3(span_w + 0.2, 0.008, 0.22), C_CURB,
			Transform3D(Basis.IDENTITY, Vector3(center_x, 0.0, bmax.y + 0.2)))

		# Left Upper Egypt sandstone wing with Nubian/Saidi geometric terracotta & ochre dado
		var d_left: float = span_d + 1.6
		_build_shop_wall_left(root, matte, Vector3(left_x, 0.0, center_z), d_left, 6.8,
			C_MINYA_SAND_LIGHT, C_TERRACOTTA, C_TILE_CREAM, C_OCHRE)
		# Saidi triangular frieze crest along left wall top
		for k: int in range(10):
			var fz: float = bmin.y + 0.4 + float(k) * ((span_d - 0.4) / 9.0)
			matte.add_box_grounded(Vector3(0.32, 0.34, 0.48), C_TERRACOTTA if (k % 2 == 0) else C_OCHRE,
				Transform3D(Basis.IDENTITY, Vector3(left_x - 0.2, 6.85, fz)))
		for wz: float in [-4.4, -0.2, 4.0]:
			_add_arched_shuttered_window(matte, Vector3(left_x + 0.10, 4.85, wz), PI * 0.5)

		# Back Nile Corniche balustrade + Nile River + Feluccas (z <= -8.35)
		_add_corniche_balustrade(matte, metal, -12.0, 14.0, -8.35)
		_add_nile_river_backdrop(matte, -8.55)
		_add_felucca(matte, metal, Vector3(-4.8, -0.20, -13.4), 0.25, 1.25)
		_add_felucca(matte, metal, Vector3(5.8, -0.20, -16.2), -0.32, 1.15)

		# Upper Egypt Sandstone Colonnade Pavilion behind main counter (z = -7.6)
		var arch_z: float = -7.6
		var col_xs: Array[float] = [-4.4, -0.2, 4.0]
		if s != 12:
			col_xs = [-3.8, 3.4]
		for cx_p: float in col_xs:
			_add_colonnade_column(matte, metal, Vector3(cx_p, 0.005, arch_z), 3.95)
		for i: int in range(col_xs.size() - 1):
			_add_colonnade_arch(matte, Vector3((col_xs[i] + col_xs[i + 1]) * 0.5, 3.65, arch_z),
				col_xs[i + 1] - col_xs[i], 0.48)
		matte.add_box_grounded(Vector3(9.2 if s == 12 else 8.2, 0.65, 0.58), C_TERRACOTTA,
			Transform3D(Basis.IDENTITY, Vector3(-0.2, 4.55, arch_z)))
		metal.add_box_grounded(Vector3(9.35 if s == 12 else 8.35, 0.10, 0.64), C_GOLD,
			Transform3D(Basis.IDENTITY, Vector3(-0.2, 5.20, arch_z)))
		for i: int in range(16):
			var scol: Color = C_CART_CREAM if (i % 2 == 1) else C_TERRACOTTA
			var sx: float = -4.2 + 0.26 + float(i) * 0.52
			matte.add_box_centered(Vector3(0.52, 0.08, 1.35), scol,
				Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(sx, 3.45, arch_z + 0.68)))

		_add_sign_plaque(root, matte, Vector3(-0.2, 5.15, arch_z + 0.34), Vector2(5.8, 1.18),
			str(layout["sign_cart"]), str(layout["sign_sub"]), 104, 36, true)

		# Minya Palm Grove + Corniche Lampposts
		_add_palm_tree(matte, Vector3(-8.2, 0.005, -7.4), 1.38, 0.3)
		_add_palm_tree(matte, Vector3(8.3, 0.005, -7.4), 1.40, -0.4)
		_add_palm_tree(matte, Vector3(-8.2, 0.005, 6.6), 1.30, 0.7)
		_add_palm_tree(matte, Vector3(9.1, 0.0, -2.5), 1.34, -0.8)
		_add_palm_tree(matte, Vector3(9.6, 0.0, -6.2), 1.24, 0.5)
		_add_corniche_lamppost(matte, metal, Vector3(-5.6, 1.06, -8.35), 2.75)
		_add_corniche_lamppost(matte, metal, Vector3(7.4, 1.06, -8.35), 2.75)
		_add_corniche_lamppost(matte, metal, Vector3(8.7, 0.0, 6.5), 3.7)

		if s == 12:
			for lx: float in [-3.2, 0.0, 3.2]:
				_add_hanging_fanous(matte, metal, Vector3(lx, 3.50, arch_z + 1.15))

		_add_delivery_bay_markings(matte, metal, deliv_pos)
		_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0, "flagship")
		_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
		_build_tables_and_stools(matte, layout["tables"], true, s == 12)
		_add_plant(matte, Vector3(bmin.x + 0.55, 0.005, back_z + 1.0), 1.15)
		_add_plant(matte, Vector3(bmax.x - 0.55, 0.005, back_z + 1.0), 1.15)
		_add_string_lights(matte, Vector3(bmin.x + 0.2, 5.2, back_z + 1.3), Vector3(bmax.x - 0.2, 5.2, back_z + 1.3), 0.7, 16)

	elif s <= 14:
		# STAGES 13-14: Cairo (Zamalek / New Cairo) — Grand limestone & emerald pavilion, mashrabiya & fountain
		_build_hall_shell(root, matte, layout, s, 7.6, 2.1, C_ZAMALEK_LIMESTONE, C_ZAMALEK_LIMESTONE,
			C_TILE_WHITE, C_ZAMALEK_EMERALD, C_GOLD, Color("#A99E8C"))

		# Emerald & gold pavilion pilasters + mashrabiya bay screens on back wall
		for px: float in [-7.8, -3.9, 0.0, 3.9, 7.8]:
			matte.add_box_grounded(Vector3(0.46, 7.6, 0.34), C_ZAMALEK_EMERALD,
				Transform3D(Basis.IDENTITY, Vector3(px, 0.0, back_z + 0.14)))
			metal.add_box_grounded(Vector3(0.54, 0.14, 0.40), C_GOLD,
				Transform3D(Basis.IDENTITY, Vector3(px, 7.35, back_z + 0.16)))
		for mx: float in [-5.8, -1.9, 1.9, 5.8]:
			_add_mashrabiya_window(matte, Vector3(mx, 5.25, back_z + 0.12), 0.0)
		for wz: float in [-4.0, 0.2, 4.4]:
			_add_mashrabiya_window(matte, Vector3(left_x + 0.12, 5.05, wz), PI * 0.5)

		# Brass arches framing the Zamalek / New Cairo grand kitchen bay
		var port_z: float = back_z + 0.90
		for cx_p: float in [-3.9, 0.0, 3.9]:
			_add_colonnade_column(matte, metal, Vector3(cx_p, 0.005, port_z), 3.45)
		_add_colonnade_arch(matte, Vector3(-1.95, 3.45, port_z), 3.9, 0.45)
		_add_colonnade_arch(matte, Vector3(1.95, 3.45, port_z), 3.9, 0.45)
		metal.add_box_centered(Vector3(10.2, 0.12, 0.55), C_GOLD,
			Transform3D(Basis.IDENTITY, Vector3(0.0, 4.50, port_z)))

		# Emerald & gold striped awning
		for i: int in range(24):
			var scol: Color = C_TILE_WHITE if (i % 2 == 1) else C_ZAMALEK_EMERALD
			var sx: float = -7.2 + 0.30 + float(i) * 0.62
			matte.add_box_centered(Vector3(0.62, 0.08, 1.50), scol,
				Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(center_x + sx, 3.35, port_z + 0.72)))

		# Grand Pavilion Sign + Golden Palace Dome Crest (Stage 14)
		_add_sign_plaque(root, matte, Vector3(0.0, 5.25, back_z + 0.55), Vector2(6.2, 1.22),
			str(layout["sign_cart"]), str(layout["sign_sub"]), 100, 36, true)
		if s == 14:
			metal.add_sphere(0.95, 10, 6, C_GOLD, Vector3(1.0, 0.75, 1.0),
				Transform3D(Basis.IDENTITY, Vector3(0.0, 8.05, back_z + 0.10)))
			metal.add_cone_centered(0.14, 0.48, 6, C_GOLD,
				Transform3D(Basis.IDENTITY, Vector3(0.0, 8.85, back_z + 0.10)))

		# Courtyard fountain backdrop perched on right-rear garden terrace (outside playable right bound)
		_add_courtyard_fountain(matte, metal, Vector3(bmax.x + 2.6, 0.0, -5.2))
		_add_palm_tree(matte, Vector3(-8.2, 0.005, 6.7), 1.30, 0.4)
		_add_palm_tree(matte, Vector3(bmax.x + 0.9, 0.0, -7.2), 1.32, -0.5)
		_add_brass_streetlamp(matte, metal, Vector3(bmax.x + 0.45, 0.0, 0.4), 3.7)
		_add_brass_streetlamp(matte, metal, Vector3(bmax.x + 0.45, 0.0, 6.4), 3.7)

		_add_delivery_bay_markings(matte, metal, deliv_pos)
		_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0, "flagship")
		_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
		_build_tables_and_stools(matte, layout["tables"], true, true)
		_add_plant(matte, Vector3(bmin.x + 0.55, 0.005, back_z + 0.95), 1.15)
		_add_plant(matte, Vector3(bmax.x - 0.55, 0.005, back_z + 0.95), 1.15)
		_add_string_lights(matte, Vector3(bmin.x + 0.2, 5.1, port_z + 0.5), Vector3(bmax.x - 0.2, 5.1, port_z + 0.5), 0.7, 16)

	else:
		# STAGES 15-16: Alexandria Coast — Crisp white & cobalt facade, Mediterranean sea, lighthouse & sailboats
		_build_ground(root, Color("#C2B8A6"), C_PAVE_LINE, 10)
		var floor_tex: ImageTexture = _get_tile_tex("s%d_alex" % s, C_ALEX_WHITE, C_ALEX_COBALT, C_ALEX_SEA_LIGHT, 12)
		_add_flat_floor_quad(root, Vector3(center_x, 0.005, center_z - 0.1), Vector2(span_w, span_d),
			floor_tex, Vector2(span_w * 0.5, span_d * 0.5))
		matte.add_box_grounded(Vector3(span_w + 0.2, 0.008, 0.22), C_ALEX_WHITE,
			Transform3D(Basis.IDENTITY, Vector3(center_x, 0.0, bmax.y + 0.2)))

		# Left Mediterranean white & cobalt pavilion wall
		var d_left: float = span_d + 1.6
		_build_shop_wall_left(root, matte, Vector3(left_x, 0.0, center_z), d_left, 6.8,
			C_ALEX_WHITE, C_ALEX_COBALT, C_ALEX_WHITE, C_GOLD)
		matte.add_box_grounded(Vector3(0.75, 0.14, d_left + 0.3), C_ALEX_COBALT,
			Transform3D(Basis.IDENTITY, Vector3(left_x - 0.3, 6.95, center_z)))
		for wz: float in [-4.4, -0.2, 4.0]:
			_add_arched_shuttered_window(matte, Vector3(left_x + 0.10, 4.85, wz), PI * 0.5)

		# Sea Corniche Balustrade + Deep Mediterranean Sea + White Lighthouse Silhouette + Coastal Sailboats
		_add_corniche_balustrade(matte, metal, -13.0, 15.0, -8.35)
		_add_sea_backdrop(matte, -8.55)
		_add_alexandria_lighthouse(matte, metal, Vector3(-11.2, -0.20, -22.5))
		_add_felucca(matte, metal, Vector3(-3.8, -0.20, -13.2), 0.30, 1.28)
		_add_felucca(matte, metal, Vector3(6.2, -0.20, -16.8), -0.28, 1.18)

		# Grand White-and-Cobalt Archway Pavilion behind main counter (z = -7.6)
		var arch_z: float = -7.6
		for px: float in [-4.2, 3.8]:
			matte.add_box_grounded(Vector3(0.62, 0.44, 0.62), C_ALEX_WHITE,
				Transform3D(Basis.IDENTITY, Vector3(px, 0.005, arch_z)))
			matte.add_box_grounded(Vector3(0.46, 4.3, 0.46), C_ALEX_WHITE,
				Transform3D(Basis.IDENTITY, Vector3(px, 0.44, arch_z)))
			metal.add_box_grounded(Vector3(0.52, 0.12, 0.52), C_GOLD,
				Transform3D(Basis.IDENTITY, Vector3(px, 4.74, arch_z)))
			metal.add_sphere(0.18, 8, 5, C_GOLD, Vector3.ONE,
				Transform3D(Basis.IDENTITY, Vector3(px, 5.04, arch_z)))
		matte.add_box_grounded(Vector3(9.0, 0.68, 0.58), C_ALEX_COBALT,
			Transform3D(Basis.IDENTITY, Vector3(-0.2, 4.40, arch_z)))
		metal.add_box_grounded(Vector3(9.15, 0.12, 0.64), C_GOLD,
			Transform3D(Basis.IDENTITY, Vector3(-0.2, 5.08, arch_z)))
		for i: int in range(16):
			var scol: Color = C_ALEX_WHITE if (i % 2 == 1) else C_ALEX_COBALT
			var sx: float = -4.1 + 0.26 + float(i) * 0.52
			matte.add_box_centered(Vector3(0.52, 0.08, 1.38), scol,
				Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(sx, 3.45, arch_z + 0.68)))

		_add_sign_plaque(root, matte, Vector3(-0.2, 5.05, arch_z + 0.34), Vector2(6.4, 1.22),
			str(layout["sign_cart"]), str(layout["sign_sub"]), 96, 34, true)
		if s == 16:
			# Imperial Empire Crown Emblem + Twin Coastal Domes
			_add_sign_plaque(root, matte, Vector3(-0.2, 6.08, arch_z + 0.34), Vector2(2.8, 0.64),
				"ملك الفول", "", 84, 0, true)
			for cx_off: float in [-0.50, 0.0, 0.50]:
				var h_crown: float = 0.38 if cx_off == 0.0 else 0.26
				metal.add_cone_centered(0.14, h_crown, 5, C_GOLD,
					Transform3D(Basis.IDENTITY, Vector3(-0.2 + cx_off, 6.58, arch_z + 0.34)))
			for dx: float in [-4.2, 3.8]:
				matte.add_sphere(0.46, 8, 5, C_ALEX_COBALT, Vector3(1.0, 0.85, 1.0),
					Transform3D(Basis.IDENTITY, Vector3(dx, 5.38, arch_z)))

		_add_palm_tree(matte, Vector3(-8.4, 0.005, -7.4), 1.38, 0.3)
		_add_palm_tree(matte, Vector3(8.5, 0.005, -7.4), 1.40, -0.4)
		_add_palm_tree(matte, Vector3(-8.4, 0.005, 6.7), 1.30, 0.7)
		_add_palm_tree(matte, Vector3(9.3, 0.0, -2.4), 1.35, -0.8)
		_add_corniche_lamppost(matte, metal, Vector3(-5.8, 1.06, -8.35), 2.75)
		_add_corniche_lamppost(matte, metal, Vector3(7.5, 1.06, -8.35), 2.75)
		_add_corniche_lamppost(matte, metal, Vector3(8.9, 0.0, 6.5), 3.7)

		_add_delivery_bay_markings(matte, metal, deliv_pos)
		_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), 0, "flagship")
		_build_pan_stand(matte, metal, layout["taameya_pos"], 0, true)
		_build_tables_and_stools(matte, layout["tables"], true, s == 16)
		_add_plant(matte, Vector3(bmin.x + 0.55, 0.005, back_z + 1.0), 1.15)
		_add_plant(matte, Vector3(bmax.x - 0.55, 0.005, back_z + 1.0), 1.15)
		_add_string_lights(matte, Vector3(bmin.x + 0.2, 5.2, back_z + 1.3), Vector3(bmax.x - 0.2, 5.2, back_z + 1.3), 0.7, 16)


# ==============================================================================
# CUSTOMER WAITING AREA VISUALS (Runner mat, stanchions, sign)
# ==============================================================================

func _build_waiting_area(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, layout: Dictionary, s: int) -> void:
	var wait_center: Vector3 = layout.get("waiting_area_center", Vector3(0.70, 0.0, -2.65))
	var base_y: float = 0.005 if s >= 3 else 0.0
	var mat_center := Vector3(wait_center.x, 0.0052, wait_center.z + 0.12)

	# Flat woven/tiled runner mat (top <= 0.007 so floor rings at y=0.028 stay clearly above)
	matte.add_box_grounded(Vector3(1.12, 0.0014, 4.10), C_CART_TEAL_DARK,
		Transform3D(Basis.IDENTITY, mat_center))
	matte.add_box_grounded(Vector3(0.98, 0.0016, 3.96), C_TILE_CREAM,
		Transform3D(Basis.IDENTITY, Vector3(mat_center.x, 0.0054, mat_center.z)))
	for k: int in range(4):
		var sz: float = -4.25 + float(k) * 1.15
		matte.add_box_grounded(Vector3(0.68, 0.0018, 0.22), C_TERRACOTTA,
			Transform3D(Basis.IDENTITY, Vector3(wait_center.x + float(k) * 0.12 - 0.18, 0.0055, sz)))

	# Two slim brass/teal stanchion posts on outer right edge of queue (keeps serve spot & table path 100% open)
	var post_x: float = wait_center.x + 0.62
	var post_z0: float = -3.20
	var post_z1: float = -1.00
	for pz: float in [post_z0, post_z1]:
		metal.add_cylinder_grounded(0.11, 0.13, 0.04, 8, C_GOLD,
			Transform3D(Basis.IDENTITY, Vector3(post_x, base_y, pz)))
		metal.add_cylinder_grounded(0.028, 0.032, 0.88, 6, C_CART_TEAL_DARK,
			Transform3D(Basis.IDENTITY, Vector3(post_x, base_y + 0.04, pz)))
		metal.add_sphere(0.055, 6, 4, C_GOLD, Vector3.ONE,
			Transform3D(Basis.IDENTITY, Vector3(post_x, base_y + 0.94, pz)))

	# Connecting queue rope bar
	var rope_mid_z: float = (post_z0 + post_z1) * 0.5
	matte.add_cylinder_centered(0.022, 0.022, absf(post_z1 - post_z0), 6, C_VIP_VELVET,
		Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(post_x, base_y + 0.74, rope_mid_z)))

	# Tasteful small overhead/post sign ("منطقة الانتظار")
	metal.add_cylinder_grounded(0.020, 0.022, 0.42, 6, C_GOLD,
		Transform3D(Basis.IDENTITY, Vector3(post_x, base_y + 0.94, post_z1)))
	_add_sign_plaque(root, matte, Vector3(post_x, base_y + 1.48, post_z1 + 0.02), Vector2(1.05, 0.30),
		"منطقة الانتظار", "", 42, 0, true)


# ==============================================================================
# DENSE STREET DRESSING (Batched into WorldMatteMesh / WorldMetalMesh / WorldGlassMesh)
# ==============================================================================

func _add_dense_street_dressing(_root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary, s: int) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]

	# Foreground neighborhood sidewalk apron & painted curb along +Z boundary (keeps street_exit lane paved & unobstructed)
	var fg_z: float = bmax.y + 1.15
	matte.add_box_grounded(Vector3((bmax.x - bmin.x) + 16.0, 0.015, 3.6), C_SIDEWALK,
		Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, fg_z + 1.3)))
	matte.add_box_grounded(Vector3((bmax.x - bmin.x) + 16.0, 0.022, 0.22), C_CURB,
		Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, fg_z - 0.45)))

	# Painted alternating curb stripes along foreground street edge
	for i: int in range(14):
		var cx: float = bmin.x - 4.0 + float(i) * 1.45
		var stripe_col: Color = C_CART_TEAL_DARK if (i % 2 == 0) else C_CART_CREAM
		matte.add_box_grounded(Vector3(0.68, 0.025, 0.24), stripe_col,
			Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, fg_z - 0.45)))

	# Outer foreground street seating, market stalls, crates, bean sacks & clay zir (completely outside playable bmax.y)
	_add_street_bench(matte, metal, Vector3(-4.4, 0.015, fg_z + 0.95), 0.0)
	_add_street_bench(matte, metal, Vector3(1.6, 0.015, fg_z + 0.95), 0.0)
	_add_market_stall(matte, metal, Vector3(-7.6, 0.015, fg_z + 1.45), 0.18, C_CART_RED)
	_add_market_stall(matte, metal, Vector3(5.2, 0.015, fg_z + 2.35), -0.22, C_CART_TEAL)

	_add_produce_crate(matte, Vector3(-2.3, 0.015, fg_z + 0.55), "tomato", 0.25)
	_add_produce_crate(matte, Vector3(-1.45, 0.015, fg_z + 0.72), "lemon", -0.18)
	_add_bean_sacks(matte, Vector3(-0.45, 0.015, fg_z + 0.65), 0.12)
	_add_zir_stand(matte, metal, Vector3(3.35, 0.015, fg_z + 0.65), -0.25)
	_add_bougainvillea_planter(matte, Vector3(-5.9, 0.015, fg_z + 0.55), 1.05)
	_add_bougainvillea_planter(matte, Vector3(0.45, 0.015, fg_z + 0.55), 0.95)
	_add_curb_bollard(matte, metal, Vector3(-6.4, 0.015, fg_z - 0.15))
	_add_curb_bollard(matte, metal, Vector3(3.8, 0.015, fg_z - 0.15))

	# Far-foreground across-the-street market row & planters (fills 1.6x zoom-out viewport bottom)
	var far_z: float = bmax.y + 6.8
	matte.add_box_grounded(Vector3(34.0, 0.018, 3.8), C_SIDEWALK,
		Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, far_z)))
	_add_market_stall(matte, metal, Vector3(-9.2, 0.018, far_z - 0.2), PI, C_OCHRE)
	_add_market_stall(matte, metal, Vector3(-3.2, 0.018, far_z + 0.2), PI + 0.12, C_CART_TEAL)
	_add_market_stall(matte, metal, Vector3(3.0, 0.018, far_z), PI - 0.10, C_CART_RED)
	_add_market_stall(matte, metal, Vector3(9.4, 0.018, far_z + 0.3), PI, C_TERRACOTTA)
	for px: float in [-6.2, 0.0, 6.2]:
		_add_palm_tree(matte, Vector3(px, 0.018, far_z + 0.8), 1.05, px * 0.2)
		_add_bean_sacks(matte, Vector3(px + 1.4, 0.018, far_z - 0.9), 0.4)

	# Right-side outer flank (strictly avoids z = 1.0..6.2 street_entry/street_exit/delivery avenue)
	var rx: float = bmax.x + 2.35
	_add_tea_samovar_corner(matte, metal, glass, Vector3(rx, 0.0, -4.4), -0.35)
	_add_striped_umbrella(matte, metal, Vector3(rx + 0.5, 0.0, -4.4), C_CART_RED, C_CART_CREAM, 1.05)
	_add_produce_crate(matte, Vector3(rx - 0.35, 0.0, -2.2), "onion", 0.35)
	_add_bean_sacks(matte, Vector3(rx + 0.45, 0.0, -1.6), -0.4)
	_add_zir_stand(matte, metal, Vector3(rx - 0.2, 0.0, -0.45), 0.3)
	_add_bougainvillea_planter(matte, Vector3(rx + 0.3, 0.0, -6.2), 1.05)
	_add_market_stall(matte, metal, Vector3(rx + 2.8, 0.0, -3.2), -PI * 0.5, C_CART_TEAL)
	_add_street_bench(matte, metal, Vector3(rx + 0.2, 0.0, 7.6), -PI * 0.5)
	_add_bougainvillea_planter(matte, Vector3(rx + 0.5, 0.0, 9.4), 1.1)

	# Left-side outer flank extension (fills left edge when zoomed out at 1.6x)
	var lx: float = bmin.x - 2.35
	_add_produce_crate(matte, Vector3(lx + 0.2, 0.0, bmax.y - 0.4), "herb", 0.15)
	_add_bean_sacks(matte, Vector3(lx - 0.3, 0.0, bmax.y + 0.6), 0.5)
	_add_bougainvillea_planter(matte, Vector3(lx + 0.2, 0.0, bmax.y + 1.8), 1.0)
	if s <= 2:
		_add_market_stall(matte, metal, Vector3(lx - 0.5, 0.0, 5.4), PI * 0.5, C_OCHRE)
		_add_zir_stand(matte, metal, Vector3(lx + 0.4, 0.0, 3.6), 0.2)


# ==============================================================================
# DECOR OVERLAYS (Built once, toggled via .visible with zero rebuild)
# ==============================================================================

func _build_decor_overlays(root: Node3D, layout: Dictionary, s: int) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var front_y: float = 0.005 if s >= 3 else 0.0
	var back_y: float = 0.005 if s >= 3 else 0.12
	var garland_z: float = back_z + (2.25 if s >= 6 else 1.55)

	# 1. lights
	var lights_node := Node3D.new()
	lights_node.name = "Decor_lights"
	root.add_child(lights_node)
	var lm := LowPolyBuilder.new()
	_add_string_lights(lm, Vector3(bmin.x + 0.2, 5.45, back_z + 1.8), Vector3(bmax.x - 0.2, 5.45, back_z + 1.8), 0.95, 18)
	_add_string_lights(lm, Vector3(bmin.x + 0.3, 5.35, -1.5), Vector3(bmin.x + 0.3, 5.35, bmax.y - 1.0), 0.7, 10)
	if s >= 4:
		_add_string_lights(lm, Vector3(3.2, 4.95, back_z + 2.4), Vector3(bmax.x - 0.2, 4.95, bmax.y - 1.2), 0.65, 12)
	_spawn_mesh(lights_node, "Decor_lights_Matte", lm.commit(), _mat_matte, false)
	_decor_nodes["lights"] = lights_node

	# 2. plants
	var plants_node := Node3D.new()
	plants_node.name = "Decor_plants"
	root.add_child(plants_node)
	var pm := LowPolyBuilder.new()
	_add_plant(pm, Vector3(bmin.x + 0.55, front_y, bmax.y - 0.55), 1.15)
	_add_plant(pm, Vector3(bmax.x - 0.55, back_y, back_z + 1.25), 1.15)
	_add_plant(pm, Vector3(0.0, back_y, back_z + 0.80), 0.95)
	_add_plant(pm, Vector3(bmax.x - 0.55, front_y, bmax.y - 0.55), 1.05)
	_spawn_mesh(plants_node, "Decor_plants_Matte", pm.commit(), _mat_matte, true)
	_decor_nodes["plants"] = plants_node

	# 3. banners
	var banners_node := Node3D.new()
	banners_node.name = "Decor_banners"
	root.add_child(banners_node)
	var bm := LowPolyBuilder.new()
	_add_bunting_garland(bm, Vector3(bmin.x + 0.8, 3.85, garland_z), Vector3(bmax.x - 0.8, 3.85, garland_z), 16)
	_add_bunting_garland(bm, Vector3(bmin.x + 0.45, 3.95, -5.0), Vector3(bmin.x + 0.45, 3.95, bmax.y - 1.2), 10)
	_spawn_mesh(banners_node, "Decor_banners_Matte", bm.commit(), _mat_matte, false)
	_decor_nodes["banners"] = banners_node

	# 4. lanterns
	var lanterns_node := Node3D.new()
	lanterns_node.name = "Decor_lanterns"
	root.add_child(lanterns_node)
	var nm := LowPolyBuilder.new()
	var nmet := LowPolyBuilder.new()
	var lan_y: float = 3.55 if s >= 6 else 3.15
	for lx: float in [-4.5, -1.5, 1.5, 4.5]:
		_add_hanging_fanous(nm, nmet, Vector3(lx, lan_y, garland_z + 0.15))
	_add_standing_fanous_pedestal(nm, nmet, Vector3(bmin.x + 0.55, front_y, bmax.y - 1.45))
	_add_standing_fanous_pedestal(nm, nmet, Vector3(bmax.x - 0.55, back_y, back_z + 1.85))
	_spawn_mesh(lanterns_node, "Decor_lanterns_Matte", nm.commit(), _mat_matte, true)
	_spawn_mesh(lanterns_node, "Decor_lanterns_Metal", nmet.commit(), _mat_metal, true)
	_decor_nodes["lanterns"] = lanterns_node


func _refresh_decor_visibility() -> void:
	var game: Node = null
	if not Engine.is_editor_hint() and is_inside_tree():
		game = get_node_or_null("/root/Game")
	for decor_id: String in ["lights", "plants", "banners", "lanterns"]:
		var node: Node3D = _decor_nodes.get(decor_id, null) as Node3D
		if node != null and is_instance_valid(node):
			var unlocked: bool = false
			if game != null and game.has_method("is_decor_unlocked"):
				unlocked = bool(game.call("is_decor_unlocked", _current_stage, decor_id))
			node.visible = unlocked


# ==============================================================================
# STATION TIER OVERLAYS (Built once, toggled via .visible with zero rebuild)
# ==============================================================================

func _build_station_tier_overlays(root: Node3D, layout: Dictionary, s: int) -> void:
	var cart_pos: Vector3 = layout["cart_pos"]
	var taameya_pos: Vector3 = layout["taameya_pos"]
	var is_counter: bool = s >= 3

	for tier_idx: int in [1, 2]:
		var cart_tier := Node3D.new()
		cart_tier.name = "CartTier_%d" % tier_idx
		root.add_child(cart_tier)
		var cm := LowPolyBuilder.new()
		var cmet := LowPolyBuilder.new()
		if not is_counter:
			var awn_origin: Vector3 = cart_pos + Vector3(0.0, 2.72, -0.62)
			cmet.add_box_centered(Vector3(2.94, 0.06, 0.06), C_GOLD,
				Transform3D(Basis.IDENTITY, awn_origin + Vector3(0.0, -0.20, 1.24)))
			for sd: float in [-1.0, 1.0]:
				cmet.add_sphere(0.075, 6, 4, C_GOLD, Vector3.ONE,
					Transform3D(Basis.IDENTITY, awn_origin + Vector3(sd * 1.48, -0.18, 1.24)))
		_add_assembly_tier_details(cm, cmet, cart_pos, tier_idx, is_counter)
		_spawn_mesh(cart_tier, "CartTier_%d_Matte" % tier_idx, cm.commit(), _mat_matte, true)
		_spawn_mesh(cart_tier, "CartTier_%d_Metal" % tier_idx, cmet.commit(), _mat_metal, true)
		_cart_tier_nodes[tier_idx] = cart_tier

		var pan_tier := Node3D.new()
		pan_tier.name = "PanTier_%d" % tier_idx
		root.add_child(pan_tier)
		var pm := LowPolyBuilder.new()
		var pmet := LowPolyBuilder.new()
		_add_pan_tier_details(pm, pmet, taameya_pos, tier_idx)
		_spawn_mesh(pan_tier, "PanTier_%d_Matte" % tier_idx, pm.commit(), _mat_matte, true)
		_spawn_mesh(pan_tier, "PanTier_%d_Metal" % tier_idx, pmet.commit(), _mat_metal, true)
		_pan_tier_nodes[tier_idx] = pan_tier


func _refresh_station_tier_visibility() -> void:
	var c1: Node3D = _cart_tier_nodes.get(1, null) as Node3D
	var c2: Node3D = _cart_tier_nodes.get(2, null) as Node3D
	if c1 != null and is_instance_valid(c1):
		c1.visible = (_last_assembly_tier == 1)
	if c2 != null and is_instance_valid(c2):
		c2.visible = (_last_assembly_tier >= 2)

	var p1: Node3D = _pan_tier_nodes.get(1, null) as Node3D
	var p2: Node3D = _pan_tier_nodes.get(2, null) as Node3D
	if p1 != null and is_instance_valid(p1):
		p1.visible = (_last_taameya_tier == 1)
	if p2 != null and is_instance_valid(p2):
		p2.visible = (_last_taameya_tier >= 2)


# ==============================================================================
# PER-STAGE LIGHTING POLISH (Strictly ONE DirectionalLight3D)
# ==============================================================================

func _apply_stage_lighting(s: int) -> void:
	var sun_col := Color(1.0, 0.94, 0.82)
	var sun_energy: float = BASE_SUN_ENERGY
	var fog_col := Color("#E8D6BC")
	var amb_col := Color(0.95, 0.86, 0.75)
	var shadow_blur: float = 1.2

	if s == 1:
		# Art direction v2: golden-hour / early evening warm lighting
		sun_col = Color("#FFC98A")
		sun_energy = 1.20
		fog_col = Color("#D9A978")
		amb_col = Color("#FFD9A6")
		shadow_blur = 2.0
	elif s >= 5 and s <= 8:
		sun_col = Color(1.0, 0.95, 0.85)
		sun_energy = 1.50
		fog_col = Color("#EDE0C8")
	elif s >= 9 and s <= 10:
		sun_col = Color(1.0, 0.92, 0.79)
		sun_energy = 1.52
		fog_col = Color("#EAD2B5")
	elif s >= 11 and s <= 12:
		sun_col = Color(1.0, 0.93, 0.77)
		sun_energy = 1.54
		fog_col = Color("#ECD5B4")
	elif s >= 13 and s <= 14:
		sun_col = Color(1.0, 0.96, 0.88)
		sun_energy = 1.50
		fog_col = Color("#EAE2D2")
	elif s >= 15:
		sun_col = Color(0.97, 0.96, 0.92)
		sun_energy = 1.52
		fog_col = Color("#D8E4EE")
		amb_col = Color(0.89, 0.93, 0.96)

	_base_sun_energy = sun_energy
	var sun := get_node_or_null("SunLight") as DirectionalLight3D
	if sun != null:
		sun.light_color = sun_col
		sun.light_energy = sun_energy
		sun.shadow_blur = shadow_blur

	var world_env := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world_env != null and world_env.environment != null:
		world_env.environment.fog_light_color = fog_col
		world_env.environment.ambient_light_color = amb_col
		world_env.environment.glow_enabled = false
		if world_env.environment.sky != null and world_env.environment.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat := world_env.environment.sky.sky_material as ProceduralSkyMaterial
			sky_mat.ground_bottom_color = Color("#7A5446") if s == 1 else Color(0.541176, 0.415686, 0.313725, 1.0)


# ==============================================================================
# WORLD COLLISION (dynamically matched to StageLayouts)
# ==============================================================================

func _rebuild_world_collision(layout: Dictionary, _s: int) -> void:
	var wc := get_node_or_null("WorldCollision") as StaticBody3D
	if wc == null:
		wc = StaticBody3D.new()
		wc.name = "WorldCollision"
		add_child(wc)

	for child: Node in wc.get_children():
		if child.name == "GroundCollider":
			continue
		wc.remove_child(child)
		child.queue_free()

	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var stage_num: int = int(layout["stage"])

	var wall_span_x: float = (bmax.x - bmin.x) + 6.0
	var wall_span_z: float = (bmax.y - bmin.y) + 6.0
	var mid_x: float = (bmin.x + bmax.x) * 0.5
	var mid_z: float = (bmin.y + bmax.y) * 0.5

	# Outer wall colliders (BackWallCollider always at z <= -8.1 -> front face <= -7.6 for behind-cart cook lane)
	var back_z_col: float = -8.1 if stage_num == 1 else minf(-8.1, bmin.y - 0.86)
	var left_x_col: float = -7.1 if stage_num == 1 else (bmin.x - 0.86)
	var right_x_col: float = 7.2 if stage_num == 1 else (bmax.x + 0.86)
	var front_z_col: float = 7.0 if stage_num == 1 else (bmax.y + 0.86)

	_add_collider(wc, "BackWallCollider", Vector3(wall_span_x, 6.0, 1.0), Vector3(mid_x, 3.0, back_z_col))
	_add_collider(wc, "LeftWallCollider", Vector3(1.0, 6.0, wall_span_z), Vector3(left_x_col, 3.0, mid_z))
	_add_collider(wc, "RightBoundCollider", Vector3(1.0, 6.0, wall_span_z), Vector3(right_x_col, 3.0, mid_z))
	_add_collider(wc, "FrontBoundCollider", Vector3(wall_span_x, 6.0, 1.0), Vector3(mid_x, 3.0, front_z_col))

	# Core station colliders
	var cart_pos: Vector3 = layout["cart_pos"]
	var bakery_pos: Vector3 = layout["bakery_pos"]
	var taameya_pos: Vector3 = layout["taameya_pos"]
	_add_collider(wc, "CartCollider", Vector3(2.8, 2.2, 1.36), Vector3(cart_pos.x, 1.1, cart_pos.z))
	_add_collider(wc, "BakeryCollider", Vector3(1.4, 1.5, 1.1), Vector3(bakery_pos.x, 0.75, bakery_pos.z))
	_add_collider(wc, "PanStandCollider", Vector3(1.4, 1.5, 1.1), Vector3(taameya_pos.x, 0.75, taameya_pos.z))

	# Dynamic table colliders for all tables in this stage
	var tables: Array = layout["tables"]
	for i: int in range(tables.size()):
		var t_dict: Dictionary = tables[i]
		var tc: Vector3 = t_dict["center"]
		_add_collider(wc, "TableCollider_%d" % i, Vector3(1.6, 1.2, 1.6), Vector3(tc.x, 0.6, tc.z))


func _add_collider(parent: StaticBody3D, col_name: String, box_size: Vector3, pos: Vector3) -> void:
	var cs := CollisionShape3D.new()
	cs.name = col_name
	var box := BoxShape3D.new()
	box.size = box_size
	cs.shape = box
	cs.position = pos
	parent.add_child(cs)


# ==============================================================================
# TRANSFORMATION EFFECT (SweepQuad + SunLight pulse + GeneratedArt bounce)
# ==============================================================================

func _play_transformation_effect(art_root: Node3D) -> void:
	if _transform_tween != null and _transform_tween.is_valid():
		_transform_tween.kill()

	var sun := get_node_or_null("SunLight") as DirectionalLight3D
	if sun != null:
		sun.light_energy = _base_sun_energy

	if _sweep_quad == null or not is_instance_valid(_sweep_quad):
		_sweep_quad = MeshInstance3D.new()
		_sweep_quad.name = "SweepQuad"
		var qm := QuadMesh.new()
		qm.size = Vector2(2.6, 8.5)
		var qmat := StandardMaterial3D.new()
		qmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		qmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		qmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		qmat.albedo_color = Color(0.96, 0.78, 0.30, 0.38)
		_sweep_quad.mesh = qm
		_sweep_quad.material_override = qmat
		_sweep_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_sweep_quad)

	_sweep_quad.visible = true
	_sweep_quad.position = Vector3(-10.0, 3.2, -1.0)
	_sweep_quad.rotation = Vector3(-0.35, 0.25, 0.0)

	art_root.scale = Vector3(1.0, 0.08, 1.0)

	_transform_tween = create_tween()
	_transform_tween.set_parallel(true)
	_transform_tween.tween_property(art_root, "scale", Vector3.ONE, 0.55) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_transform_tween.tween_property(_sweep_quad, "position:x", 10.0, 0.85) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if sun != null:
		_transform_tween.tween_property(sun, "light_energy", _base_sun_energy + 0.37, 0.42) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_transform_tween.tween_property(sun, "light_energy", _base_sun_energy, 0.43) \
			.set_delay(0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)

	_transform_tween.chain().tween_callback(func() -> void:
		if _sweep_quad != null and is_instance_valid(_sweep_quad):
			_sweep_quad.visible = false
	)


# ==============================================================================
# SHARED ARCHITECTURE & PROP BUILDERS
# ==============================================================================

func _load_or_make_mat(path: String, rough: float, met: float, alpha: bool) -> StandardMaterial3D:
	if ResourceLoader.exists(path):
		var res: Resource = load(path)
		if res is StandardMaterial3D:
			return res as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.metallic = met
	if alpha:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _spawn_mesh(parent: Node3D, node_name: String, mesh: ArrayMesh, mat: Material, cast_shadow: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


func _build_ground(parent: Node3D, base_col: Color, line_col: Color, n: int) -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2(70.0, 70.0)
	var mat := StandardMaterial3D.new()
	var key := "pave_%s_%d" % [base_col.to_html(false), n]
	if not _tex_cache.has(key):
		_tex_cache[key] = _make_paving_texture(base_col, line_col, n)
	mat.albedo_texture = _tex_cache[key]
	mat.uv1_scale = Vector3(13.0, 13.0, 1.0)
	mat.roughness = 0.95
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var mi := MeshInstance3D.new()
	mi.name = "AlleyGround"
	mi.mesh = plane
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_flat_floor_quad(parent: Node3D, center: Vector3, size: Vector2, tex: Texture2D, uv_repeat: Vector2) -> void:
	var plane := PlaneMesh.new()
	plane.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(uv_repeat.x, uv_repeat.y, 1.0)
	mat.roughness = 0.92
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position = center
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _build_building(
	parent: Node3D,
	matte: LowPolyBuilder,
	pos: Vector3,
	dims: Vector3,
	wall_col: Color,
	patch_col: Color,
	tile_a: Color,
	tile_b: Color,
	tile_c: Color,
	has_windows: bool,
	has_street_sign: bool,
	seed_val: int,
	layout: Dictionary
) -> void:
	var w: float = dims.x
	var h: float = dims.y
	var d: float = dims.z

	matte.add_box_grounded(Vector3(w, h, d), wall_col, Transform3D(Basis.IDENTITY, pos))
	matte.add_box_grounded(Vector3(w + 0.06, 0.06, d + 0.06), C_LEDGE, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 1.3, 0.0)))
	matte.add_box_grounded(Vector3(w + 0.2, 0.18, d + 0.2), C_ROOF, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h, 0.0)))

	var wall_tex: ImageTexture = _get_wall_tex("w_%d_%s" % [seed_val, wall_col.to_html(false)], wall_col, patch_col, seed_val)
	_add_textured_quad(parent, pos + Vector3(0.0, h * 0.5, d * 0.5 + 0.008), Vector2(w, h), 0.0, wall_tex, Vector2(w / 3.0, h / 3.0))
	_add_textured_quad(parent, pos + Vector3(w * 0.5 + 0.008, h * 0.5, 0.0), Vector2(d, h), PI * 0.5, wall_tex, Vector2(d / 3.0, h / 3.0))

	var tile_tex: ImageTexture = _get_tile_tex("t_%s_%s" % [tile_b.to_html(false), tile_c.to_html(false)], tile_a, tile_b, tile_c, 8)
	_add_textured_quad(parent, pos + Vector3(0.0, 0.65, d * 0.5 + 0.015), Vector2(w, 1.3), 0.0, tile_tex, Vector2(w / 1.6, 1.0))
	_add_textured_quad(parent, pos + Vector3(w * 0.5 + 0.015, 0.65, 0.0), Vector2(d, 1.3), PI * 0.5, tile_tex, Vector2(d / 1.6, 1.0))

	if has_windows:
		if seed_val % 2 == 1:
			_add_mashrabiya_window(matte, Vector3(pos.x - w * 0.24, pos.y + h * 0.62, pos.z + d * 0.5), 0.0)
			_add_shuttered_window(matte, Vector3(pos.x + w * 0.26, pos.y + h * 0.62, pos.z + d * 0.5))
		else:
			for sx: float in [-0.25, 0.25]:
				_add_shuttered_window(matte, Vector3(pos.x + w * sx, pos.y + h * 0.62, pos.z + d * 0.5))

	_add_rooftop_details(matte, pos + Vector3(0.0, h + 0.18, 0.0), w, d, seed_val)

	if has_street_sign:
		var sp: Vector3 = pos + Vector3(0.0, h * 0.45, d * 0.5 + 0.05)
		_add_sign_plaque(parent, matte, sp, Vector2(2.4, 0.75), str(layout["sign_street"]), str(layout["sign_sub"]), 92, 34)


func _build_shop_wall_back(
	parent: Node3D,
	matte: LowPolyBuilder,
	_glass: LowPolyBuilder,
	center: Vector3,
	width: float,
	height: float,
	wall_col: Color,
	tile_b: Color,
	tile_a: Color,
	tile_c: Color
) -> void:
	matte.add_box_grounded(Vector3(width, height, 0.6), wall_col, Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.0, -0.3)))
	matte.add_box_grounded(Vector3(width + 0.2, 0.22, 0.8), C_ROOF, Transform3D(Basis.IDENTITY, center + Vector3(0.0, height, -0.3)))
	matte.add_box_grounded(Vector3(width + 0.08, 0.08, 0.66), C_LEDGE, Transform3D(Basis.IDENTITY, center + Vector3(0.0, 1.6, -0.3)))

	var tile_tex: ImageTexture = _get_tile_tex("swb_%s_%s" % [tile_b.to_html(false), tile_c.to_html(false)], tile_a, tile_b, tile_c, 8)
	_add_textured_quad(parent, center + Vector3(0.0, 0.8, 0.015), Vector2(width, 1.6), 0.0, tile_tex, Vector2(width / 1.6, 1.0))


func _build_shop_wall_left(
	parent: Node3D,
	matte: LowPolyBuilder,
	center: Vector3,
	depth: float,
	height: float,
	wall_col: Color,
	tile_b: Color,
	tile_a: Color,
	tile_c: Color
) -> void:
	matte.add_box_grounded(Vector3(0.6, height, depth), wall_col, Transform3D(Basis.IDENTITY, center + Vector3(-0.3, 0.0, 0.0)))
	matte.add_box_grounded(Vector3(0.8, 0.20, depth + 0.2), C_ROOF, Transform3D(Basis.IDENTITY, center + Vector3(-0.3, height, 0.0)))
	matte.add_box_grounded(Vector3(0.66, 0.08, depth + 0.08), C_LEDGE, Transform3D(Basis.IDENTITY, center + Vector3(-0.3, 1.6, 0.0)))

	var tile_tex: ImageTexture = _get_tile_tex("swl_%s_%s" % [tile_b.to_html(false), tile_c.to_html(false)], tile_a, tile_b, tile_c, 8)
	_add_textured_quad(parent, center + Vector3(0.015, 0.8, 0.0), Vector2(depth, 1.6), PI * 0.5, tile_tex, Vector2(depth / 1.6, 1.0))


func _add_shuttered_window(matte: LowPolyBuilder, face_pos: Vector3) -> void:
	matte.add_box_centered(Vector3(0.9, 1.3, 0.08), C_WIN_FRAME, Transform3D(Basis.IDENTITY, face_pos + Vector3(0.0, 0.0, 0.03)))
	matte.add_box_centered(Vector3(0.72, 1.1, 0.03), C_WIN_PANE, Transform3D(Basis.IDENTITY, face_pos + Vector3(0.0, 0.0, 0.07)))
	var slat_basis := Basis(Vector3.RIGHT, 0.4)
	for k: int in range(5):
		var sy: float = face_pos.y - 0.46 + float(k) * 0.22
		matte.add_box_centered(Vector3(0.74, 0.05, 0.04), C_SHUTTER, Transform3D(slat_basis, Vector3(face_pos.x, sy, face_pos.z + 0.10)))


func _add_textured_quad(parent: Node3D, pos: Vector3, size: Vector2, rot_y: float, tex: Texture2D, uv_repeat: Vector2) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(uv_repeat.x, uv_repeat.y, 1.0)
	mat.roughness = 0.94
	mat.metallic = 0.0
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	var mi := MeshInstance3D.new()
	mi.mesh = quad
	mi.material_override = mat
	mi.position = pos
	mi.rotation.y = rot_y
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)


func _add_sign_plaque(
	parent: Node3D,
	matte: LowPolyBuilder,
	center: Vector3,
	size: Vector2,
	title_text: String,
	sub_text: String,
	title_px: int,
	sub_px: int,
	warm_illuminated: bool = false
) -> void:
	var border_col: Color = C_GOLD if warm_illuminated else C_SIGN_BORDER
	var bg_col: Color = C_SIGN_WARM_BG if warm_illuminated else C_SIGN_BG
	var fg_col: Color = C_SIGN_WARM_FG if warm_illuminated else C_SIGN_FG
	var sub_col: Color = C_CART_RED if warm_illuminated else C_SIGN_BORDER

	matte.add_box_centered(Vector3(size.x, size.y, 0.04), border_col, Transform3D(Basis.IDENTITY, center))
	matte.add_box_centered(Vector3(size.x - 0.09, size.y - 0.09, 0.048), bg_col, Transform3D(Basis.IDENTITY, center))

	var title_font: Font = load(FONT_TITLE_PATH) if ResourceLoader.exists(FONT_TITLE_PATH) else null
	var lbl := Label3D.new()
	lbl.text = title_text
	lbl.font = title_font
	lbl.font_size = title_px
	lbl.pixel_size = 0.0038
	lbl.modulate = fg_col
	lbl.outline_size = 0
	lbl.shaded = not warm_illuminated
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
		sub.pixel_size = 0.0038
		sub.modulate = sub_col
		sub.outline_size = 0
		sub.shaded = not warm_illuminated
		sub.double_sided = false
		sub.text_direction = TextServer.DIRECTION_RTL
		sub.position = center + Vector3(0.0, -size.y * 0.24, 0.032)
		parent.add_child(sub)


func _build_ful_cart(parent: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, origin: Vector3, sign_text: String, with_awning: bool, tier: int = 0) -> void:
	var base := Transform3D(Basis.IDENTITY, origin)

	matte.add_box_grounded(Vector3(2.6, 1.25, 1.2), C_CART_TEAL, base)
	matte.add_box_centered(Vector3(2.64, 0.18, 1.24), C_CART_CREAM, base * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.55, 0.0)))
	matte.add_box_centered(Vector3(2.66, 0.05, 1.26), C_CART_RED, base * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, 0.0)))
	matte.add_box_centered(Vector3(2.66, 0.05, 1.26), C_CART_RED, base * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 0.0)))
	for i: int in range(6):
		var rx: float = -1.1 + float(i) * 0.44
		matte.add_box_centered(Vector3(0.03, 0.45, 1.22), C_CART_TEAL_DARK, base * Transform3D(Basis.IDENTITY, Vector3(rx, 0.98, 0.0)))
	matte.add_box_grounded(Vector3(2.5, 0.25, 1.1), C_CART_TEAL_DARK, base)

	metal.add_box_centered(Vector3(2.8, 0.10, 1.36), C_STEEL, base * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, 0.0)))

	# Front iron wheels
	var wheel_basis := Basis(Vector3.BACK, PI * 0.5)
	for sd: float in [-1.0, 1.0]:
		var wpos := Vector3(sd * 0.9, 0.36, 0.62)
		metal.add_cylinder_centered(0.36, 0.36, 0.12, 12, C_IRON, base * Transform3D(wheel_basis, wpos))
		matte.add_cylinder_centered(0.10, 0.10, 0.14, 8, C_CART_CREAM, base * Transform3D(wheel_basis, wpos))
		for k: int in range(3):
			metal.add_box_centered(Vector3(0.13, 0.66, 0.04), C_STEEL_DARK,
				base * Transform3D(Basis(Vector3.RIGHT, float(k) * PI / 3.0), wpos))

	# Front glass display case with baladi bread
	matte.add_box_grounded(Vector3(1.5, 0.04, 0.3), C_WOOD, base * Transform3D(Basis.IDENTITY, Vector3(-0.35, 0.80, 0.50)))
	for i: int in range(4):
		var layers: int = 2 + (i % 2)
		for k: int in range(layers):
			var bcol: Color = C_BREAD if (k % 2 == 1) else C_BREAD_TOP
			matte.add_cylinder_grounded(0.16, 0.16, 0.05, 8, bcol,
				base * Transform3D(Basis.IDENTITY, Vector3(-0.95 + float(i) * 0.38, 0.84 + float(k) * 0.05, 0.50)))
	glass.add_box_centered(Vector3(1.5, 0.44, 0.03), C_GLASS, base * Transform3D(Basis.IDENTITY, Vector3(-0.35, 1.02, 0.63)))
	metal.add_box_centered(Vector3(1.56, 0.04, 0.05), C_STEEL, base * Transform3D(Basis.IDENTITY, Vector3(-0.35, 1.24, 0.63)))

	_add_sign_plaque(parent, matte, origin + Vector3(-0.35, 0.32, 0.625), Vector2(1.42, 0.38), sign_text, "", 64, 0)
	matte.add_box_centered(Vector3(0.48, 0.40, 0.03), C_MENU, base * Transform3D(Basis.IDENTITY, Vector3(0.86, 0.38, 0.615)))

	_add_qidra(matte, metal, origin + Vector3(0.18, 1.30, -0.35), 0.72)
	glass.add_cylinder_grounded(0.13, 0.13, 0.30, 8, C_JAR, base * Transform3D(Basis.IDENTITY, Vector3(1.10, 1.30, -0.35)))
	matte.add_cylinder_grounded(0.22, 0.22, 0.60, 8, C_GAS, base * Transform3D(Basis.IDENTITY, Vector3(1.65, 0.0, -0.30)))

	if with_awning:
		for sd: float in [-1.0, 1.0]:
			metal.add_cylinder_grounded(0.035, 0.035, 1.42, 6, C_STEEL_DARK,
				base * Transform3D(Basis.IDENTITY, Vector3(sd * 1.3, 1.30, -0.58)))
		matte.add_box_centered(Vector3(2.9, 0.22, 0.04), C_CART_TEAL, base * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.52, -0.62)))

		var awn_origin: Vector3 = origin + Vector3(0.0, 2.72, -0.62)
		var tilt := Basis(Vector3.RIGHT, 0.20)
		for i: int in range(8):
			var scol: Color = C_CART_CREAM if (i % 2 == 1) else C_CART_RED
			var sx: float = -1.44 + 0.18 + float(i) * 0.36
			matte.add_box_centered(Vector3(0.36, 0.05, 1.25), scol, Transform3D(tilt, awn_origin + Vector3(sx, -0.08, 0.60)))
			var edge_y: float = awn_origin.y - 0.22
			var edge_z: float = awn_origin.z + 1.22
			matte.add_tri_double(
				Vector3(awn_origin.x + sx - 0.18, edge_y, edge_z),
				Vector3(awn_origin.x + sx + 0.18, edge_y, edge_z),
				Vector3(awn_origin.x + sx, edge_y - 0.22, edge_z),
				scol
			)
		if tier >= 1:
			# Decorative gold canopy fringe & finials on Tier 1+ cart awning
			metal.add_box_centered(Vector3(2.94, 0.06, 0.06), C_GOLD,
				Transform3D(Basis.IDENTITY, awn_origin + Vector3(0.0, -0.20, 1.24)))
			for sd: float in [-1.0, 1.0]:
				metal.add_sphere(0.075, 6, 4, C_GOLD, Vector3.ONE,
					Transform3D(Basis.IDENTITY, awn_origin + Vector3(sd * 1.48, -0.18, 1.24)))

	if tier >= 1:
		_add_assembly_tier_details(matte, metal, origin, tier, false)


func _build_indoor_counter(parent: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, origin: Vector3, sign_text: String, tier: int = 0, style: String = "default") -> void:
	var base := Transform3D(Basis.IDENTITY, origin)
	var body_col: Color = C_CART_TEAL_DARK
	var mid_col: Color = C_TILE_CREAM
	var band_col: Color = C_CART_RED
	if style == "maadi":
		body_col = C_CART_TEAL
		mid_col = C_WOOD_LIGHT
		band_col = C_CART_TEAL_DARK
	elif style == "flagship":
		body_col = C_CART_TEAL_DARK
		mid_col = C_TILE_WHITE
		band_col = C_GOLD

	# Flush plinth down to y = 0.005 indoor floor so counter never floats
	matte.add_box_grounded(Vector3(2.68, 0.115, 1.23), C_WOOD_DARK if style == "maadi" else C_CART_TEAL_DARK,
		base * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.115, 0.0)))

	# Tiled/teal built-in shop counter with steel countertop & glass guard
	matte.add_box_grounded(Vector3(2.7, 1.22, 1.25), body_col, base)
	matte.add_box_centered(Vector3(2.74, 0.72, 1.27), mid_col, base * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.56, 0.0)))
	matte.add_box_centered(Vector3(2.76, 0.08, 1.29), band_col, base * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.96, 0.0)))
	metal.add_box_centered(Vector3(2.86, 0.10, 1.38), C_GOLD if style == "flagship" else C_STEEL, base * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.25, 0.0)))

	if style == "maadi":
		# Modern vertical cedar slat accents across counter front
		for sx: float in [-1.18, -0.96, 0.62, 0.84, 1.06]:
			matte.add_box_centered(Vector3(0.08, 0.72, 1.29), C_WOOD_DARK,
				base * Transform3D(Basis.IDENTITY, Vector3(sx, 0.56, 0.0)))
	elif style == "flagship":
		# Grand brass corner pillars + golden crown badge on counter front
		for sx: float in [-1.36, 1.36]:
			metal.add_box_grounded(Vector3(0.09, 1.26, 1.30), C_GOLD,
				base * Transform3D(Basis.IDENTITY, Vector3(sx, 0.0, 0.0)))
		metal.add_cone_centered(0.14, 0.22, 5, C_GOLD,
			base * Transform3D(Basis.IDENTITY, Vector3(0.92, 1.08, 0.66)))

	# Glass sneeze guard along front top
	glass.add_box_centered(Vector3(1.6, 0.46, 0.04), C_GLASS, base * Transform3D(Basis.IDENTITY, Vector3(-0.35, 1.52, 0.58)))
	metal.add_box_centered(Vector3(1.66, 0.04, 0.06), C_GOLD if style == "flagship" else C_STEEL_DARK, base * Transform3D(Basis.IDENTITY, Vector3(-0.35, 1.76, 0.58)))

	_add_sign_plaque(parent, matte, origin + Vector3(-0.25, 0.55, 0.65), Vector2(1.55, 0.42), sign_text, "", 62, 0, true)
	_add_qidra(matte, metal, origin + Vector3(0.18, 1.30, -0.35), 0.78)
	glass.add_cylinder_grounded(0.13, 0.13, 0.30, 8, C_JAR, base * Transform3D(Basis.IDENTITY, Vector3(1.10, 1.30, -0.35)))

	if tier >= 1:
		_add_assembly_tier_details(matte, metal, origin, tier, true)


func _add_assembly_tier_details(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, tier: int, is_counter: bool) -> void:
	var base := Transform3D(Basis.IDENTITY, origin)
	var half_x: float = 1.36 if is_counter else 1.31
	var half_z: float = 0.63 if is_counter else 0.61

	# Tier 1 (Lv 3+): Brass corner trim, front brass countertop rail, extra copper pot / garnish bowl
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			metal.add_box_grounded(Vector3(0.07, 1.24, 0.07), C_GOLD,
				base * Transform3D(Basis.IDENTITY, Vector3(sx * half_x, 0.0, sz * half_z)))
	metal.add_box_centered(Vector3(2.84, 0.045, 0.045), C_GOLD,
		base * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.27, 0.70)))

	# Extra copper garnish pot / sesame-tahina bowl on left side of countertop
	if tier == 1:
		_add_qidra(matte, metal, origin + Vector3(-0.68, 1.30, -0.35), 0.46)
	else:
		# Tier 2+ (Lv 6+): Double full copper qidras + small garnish bowl beside them
		_add_qidra(matte, metal, origin + Vector3(-0.56, 1.30, -0.35), 0.66)
		metal.add_cylinder_grounded(0.14, 0.10, 0.12, 8, C_COPPER_LIGHT,
			base * Transform3D(Basis.IDENTITY, Vector3(-1.12, 1.30, -0.24)))

	if is_counter:
		# Decorative counter canopy fringe / valance on slim brass uprights
		for sd: float in [-1.0, 1.0]:
			metal.add_cylinder_grounded(0.03, 0.03, 1.15, 6, C_GOLD,
				base * Transform3D(Basis.IDENTITY, Vector3(sd * 1.30, 1.30, -0.58)))
		matte.add_box_centered(Vector3(2.80, 0.14, 0.65), C_CART_RED,
			base * Transform3D(Basis(Vector3.RIGHT, 0.16), Vector3(0.0, 2.46, -0.34)))
		metal.add_box_centered(Vector3(2.82, 0.05, 0.06), C_GOLD,
			base * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.35, -0.02)))

	if tier >= 2:
		# Tier 2+ (Lv 6+): Ornate gold-trim counter fascia & brass base kickplate
		metal.add_box_centered(Vector3(2.78, 0.055, 1.30), C_GOLD,
			base * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.14, 0.0)))
		metal.add_box_centered(Vector3(2.78, 0.055, 1.30), C_GOLD,
			base * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.0)))
		for mx: float in [-1.05, 0.68, 1.05]:
			metal.add_sphere(0.055, 6, 4, C_GOLD, Vector3(1.0, 1.0, 0.5),
				base * Transform3D(Basis.IDENTITY, Vector3(mx, 0.84, 0.65)))


func _add_qidra(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, sc: float) -> void:
	var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), origin)
	var body_pts: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.34, 0.0), Vector2(0.46, 0.08),
		Vector2(0.52, 0.26), Vector2(0.50, 0.46), Vector2(0.40, 0.62),
		Vector2(0.33, 0.70), Vector2(0.35, 0.76), Vector2(0.30, 0.78),
	]
	metal.add_lathe(body_pts, 12, C_COPPER, xf)

	var lid_pts: Array[Vector2] = [
		Vector2(0.30, 0.78), Vector2(0.36, 0.78), Vector2(0.34, 0.82),
		Vector2(0.24, 0.90), Vector2(0.10, 0.96), Vector2(0.0, 0.98),
	]
	metal.add_lathe(lid_pts, 12, C_COPPER_LIGHT, xf)
	matte.add_sphere(0.06, 6, 4, C_WOOD_DARK, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.0, 0.0)))

	for sd: float in [-1.0, 1.0]:
		var hb := Basis(Vector3.BACK, -PI * 0.5 if sd > 0.0 else PI * 0.5)
		metal.add_torus(0.09, 0.025, 5, 8, PI, C_COPPER_DARK, xf * Transform3D(hb, Vector3(sd * 0.52, 0.42, 0.0)))


func _build_pan_stand(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, tier: int = 0, with_plinth: bool = false) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	if with_plinth:
		matte.add_box_grounded(Vector3(1.28, 0.115, 0.98), C_CART_TEAL_DARK,
			xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.115, 0.0)))
	matte.add_box_grounded(Vector3(1.3, 0.85, 1.0), C_CART_TEAL_DARK, xf)
	metal.add_box_grounded(Vector3(1.4, 0.08, 1.1), C_STEEL, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.85, 0.0)))

	var pan_xf := xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.93, 0.05))
	var pan_pts: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.42, 0.0), Vector2(0.50, 0.05),
		Vector2(0.54, 0.16), Vector2(0.50, 0.16), Vector2(0.46, 0.05), Vector2(0.0, 0.04),
	]
	metal.add_lathe(pan_pts, 12, C_IRON, pan_xf)
	matte.add_cylinder_grounded(0.45, 0.45, 0.02, 12, C_OIL, pan_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.0)))
	for i: int in range(5):
		var a: float = float(i) / 5.0 * TAU + 0.3
		matte.add_cylinder_grounded(0.09, 0.10, 0.05, 7, C_TAAMEYA,
			pan_xf * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.25, 0.06, sin(a) * 0.25)))
	matte.add_box_centered(Vector3(0.06, 0.05, 0.55), C_WOOD_DARK, pan_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, -0.78)))

	var bowl_xf := xf * Transform3D(Basis.IDENTITY, Vector3(-0.45, 0.93, -0.25))
	var bowl_pts: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.18, 0.0), Vector2(0.28, 0.16),
		Vector2(0.26, 0.18), Vector2(0.0, 0.05),
	]
	matte.add_lathe(bowl_pts, 10, C_BOWL, bowl_xf)
	for i: int in range(6):
		var fi: float = float(i)
		matte.add_sphere(0.06, 6, 4, C_TAAMEYA, Vector3(1.0, 0.5, 1.0),
			bowl_xf * Transform3D(Basis.IDENTITY, Vector3(cos(fi) * 0.12, 0.13, sin(fi) * 0.10)))

	if tier >= 1:
		_add_pan_tier_details(matte, metal, origin, tier)


func _add_pan_tier_details(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, tier: int) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	# Tier 1 (Lv 3+): Brass corner trim, sesame garnish bowl, decorative mini-canopy fringe
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			metal.add_box_grounded(Vector3(0.06, 0.88, 0.06), C_GOLD,
				xf * Transform3D(Basis.IDENTITY, Vector3(sx * 0.66, 0.0, sz * 0.51)))
	metal.add_box_centered(Vector3(1.42, 0.04, 0.04), C_GOLD,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.90, 0.56)))

	# Sesame bowl garnish on front-right of stand
	var ses_xf := xf * Transform3D(Basis.IDENTITY, Vector3(0.46, 0.93, -0.28))
	var ses_pts: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.20, 0.11),
		Vector2(0.18, 0.13), Vector2(0.0, 0.04),
	]
	matte.add_lathe(ses_pts, 8, C_BOWL, ses_xf)
	matte.add_sphere(0.13, 6, 4, C_BREAD_TOP, Vector3(1.0, 0.45, 1.0),
		ses_xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 0.0)))

	# Decorative mini-canopy & brass fringe uprights on Tier 1 (or fryer hood uprights on Tier 2)
	for sd: float in [-1.0, 1.0]:
		metal.add_cylinder_grounded(0.03, 0.03, 1.15, 6, C_GOLD,
			xf * Transform3D(Basis.IDENTITY, Vector3(sd * 0.62, 0.93, -0.44)))
	if tier == 1:
		for i: int in range(4):
			var scol: Color = C_CART_CREAM if (i % 2 == 1) else C_CART_RED
			var sx: float = -0.54 + float(i) * 0.36
			matte.add_box_centered(Vector3(0.36, 0.05, 0.62), scol,
				xf * Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(sx, 2.08, -0.18)))
		metal.add_box_centered(Vector3(1.46, 0.05, 0.05), C_GOLD,
			xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.98, 0.12)))

	if tier >= 2:
		# Tier 2+ (Lv 6+): Ornate gold-trim fascia + upgraded steel fryer exhaust hood
		metal.add_box_centered(Vector3(1.36, 0.05, 1.05), C_GOLD,
			xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 0.0)))
		metal.add_box_centered(Vector3(1.36, 0.05, 1.05), C_GOLD,
			xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.14, 0.0)))
		# Upgraded brushed steel & brass fryer exhaust hood
		metal.add_cylinder_grounded(0.68, 0.92, 0.42, 4, C_STEEL,
			xf * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0.0, 1.96, -0.08)))
		metal.add_box_centered(Vector3(1.38, 0.06, 0.92), C_GOLD,
			xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.95, -0.08)))
		metal.add_cylinder_grounded(0.18, 0.22, 0.55, 8, C_COPPER_LIGHT,
			xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 2.38, -0.22)))


func _build_tables_and_stools(matte: LowPolyBuilder, tables: Array, wooden_style: bool, vip_first_table: bool = false) -> void:
	for idx: int in range(tables.size()):
		var t: Dictionary = tables[idx]
		var center: Vector3 = t["center"]
		var tcol: Color = t["color"]
		var is_vip: bool = vip_first_table and idx == 0
		if wooden_style:
			_add_wooden_table(matte, center, C_GOLD if is_vip else tcol)
		else:
			_add_plastic_table(matte, center, tcol)
		var stools: Array = t["stools"]
		var scols: Array = t["stool_colors"]
		for k: int in range(stools.size()):
			var scol: Color = C_VIP_VELVET if is_vip else scols[k]
			_add_stool(matte, stools[k], scol)


func _add_plastic_table(matte: LowPolyBuilder, origin: Vector3, col: Color) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	matte.add_cylinder_grounded(0.55, 0.55, 0.06, 8, col, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 0.0)))
	matte.add_cylinder_grounded(0.06, 0.08, 0.72, 6, col, xf)
	matte.add_cylinder_grounded(0.30, 0.34, 0.05, 8, col, xf)


func _add_wooden_table(matte: LowPolyBuilder, origin: Vector3, col: Color) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	matte.add_cylinder_grounded(0.58, 0.58, 0.07, 10, col, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 0.0)))
	matte.add_cylinder_grounded(0.07, 0.09, 0.72, 8, C_WOOD_DARK, xf)
	matte.add_cylinder_grounded(0.32, 0.36, 0.05, 8, C_WOOD_DARK, xf)


func _add_stool(matte: LowPolyBuilder, origin: Vector3, col: Color) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	matte.add_cylinder_grounded(0.22, 0.20, 0.06, 8, col, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.40, 0.0)))
	for i: int in range(4):
		var a: float = float(i) / 4.0 * TAU + PI * 0.25
		var leg_basis := Basis.from_euler(Vector3(sin(a) * 0.12, 0.0, -cos(a) * 0.12))
		matte.add_box_centered(Vector3(0.05, 0.40, 0.05), col,
			xf * Transform3D(leg_basis, Vector3(cos(a) * 0.17, 0.20, sin(a) * 0.17)))
	matte.add_torus(0.17, 0.018, 4, 8, TAU, col, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.16, 0.0)))


func _add_plant(matte: LowPolyBuilder, origin: Vector3, sc: float) -> void:
	var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), origin)
	matte.add_cylinder_grounded(0.22, 0.16, 0.30, 7, C_POT_CLAY, xf)
	for i: int in range(5):
		var a: float = float(i) / 5.0 * TAU
		var lcol: Color = C_LEAF if (i % 2 == 1) else C_LEAF_LIGHT
		var lbasis := Basis.from_euler(Vector3(sin(a) * 0.35, 0.0, -cos(a) * 0.35))
		matte.add_cone_centered(0.14, 0.60, 5, lcol,
			xf * Transform3D(lbasis, Vector3(cos(a) * 0.12, 0.55, sin(a) * 0.12)))


func _add_garlic_pepper_garland(matte: LowPolyBuilder, top_pos: Vector3) -> void:
	matte.add_cylinder_grounded(0.012, 0.012, 0.52, 4, C_WIRE, Transform3D(Basis.IDENTITY, top_pos + Vector3(0.0, -0.52, 0.0)))
	for k: int in range(4):
		var y: float = top_pos.y - 0.10 - float(k) * 0.12
		var col: Color = C_GARLIC if (k % 2 == 0) else C_CHILI_RED
		matte.add_sphere(0.06, 5, 4, col, Vector3(1.0, 1.25, 1.0), Transform3D(Basis.IDENTITY, Vector3(top_pos.x, y, top_pos.z)))


func _add_lantern_post(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, height: float) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	metal.add_cylinder_grounded(0.06, 0.09, height, 6, C_IRON, xf)
	metal.add_box_centered(Vector3(0.32, 0.06, 0.32), C_IRON, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height + 0.03, 0.0)))
	matte.add_cylinder_grounded(0.14, 0.11, 0.28, 6, C_GOLD, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height + 0.06, 0.0)))
	metal.add_cone_centered(0.18, 0.14, 6, C_CART_TEAL_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height + 0.41, 0.0)))


func _add_hanging_fanous(matte: LowPolyBuilder, metal: LowPolyBuilder, top_pos: Vector3) -> void:
	metal.add_cylinder_grounded(0.012, 0.012, 0.24, 4, C_IRON, Transform3D(Basis.IDENTITY, top_pos + Vector3(0.0, -0.24, 0.0)))
	matte.add_cylinder_grounded(0.12, 0.09, 0.24, 6, C_GOLD, Transform3D(Basis.IDENTITY, top_pos + Vector3(0.0, -0.48, 0.0)))
	metal.add_cone_centered(0.15, 0.12, 6, C_COPPER, Transform3D(Basis.IDENTITY, top_pos + Vector3(0.0, -0.20, 0.0)))


func _add_bunting_garland(matte: LowPolyBuilder, p0: Vector3, p2: Vector3, flag_count: int) -> void:
	var mid := Vector3((p0.x + p2.x) * 0.5, minf(p0.y, p2.y) - 0.45, (p0.z + p2.z) * 0.5)
	matte.add_tube_quadratic(p0, mid, p2, 16, 0.012, 4, C_WIRE)
	var cols: Array[Color] = [C_CART_RED, C_GOLD, C_CART_TEAL, C_CART_CREAM]
	for i: int in range(1, flag_count):
		var t: float = float(i) / float(flag_count)
		var omt: float = 1.0 - t
		var pt: Vector3 = omt * omt * p0 + 2.0 * omt * t * mid + t * t * p2
		matte.add_tri_double(
			pt + Vector3(-0.14, 0.0, 0.0),
			pt + Vector3(0.14, 0.0, 0.0),
			pt + Vector3(0.0, -0.28, 0.0),
			cols[i % cols.size()]
		)


func _add_string_lights(matte: LowPolyBuilder, p0: Vector3, p2: Vector3, sag: float, bulb_count: int) -> void:
	var mid := Vector3((p0.x + p2.x) * 0.5, minf(p0.y, p2.y) - sag, (p0.z + p2.z) * 0.5)
	matte.add_tube_quadratic(p0, mid, p2, 16, 0.015, 4, C_WIRE)
	var bulb_cols: Array[Color] = [Color("#FFD98A"), Color("#F2A65A"), Color("#E86A5A"), Color("#8FD0B0")]
	for i: int in range(1, bulb_count):
		var t: float = float(i) / float(bulb_count)
		var omt: float = 1.0 - t
		var pt: Vector3 = omt * omt * p0 + 2.0 * omt * t * mid + t * t * p2
		matte.add_sphere(0.07, 6, 4, bulb_cols[i % bulb_cols.size()], Vector3.ONE,
			Transform3D(Basis.IDENTITY, pt + Vector3(0.0, -0.09, 0.0)))


func _build_hall_shell(
	root: Node3D,
	matte: LowPolyBuilder,
	layout: Dictionary,
	s: int,
	wall_h: float,
	dado_h: float,
	wall_col: Color,
	left_col: Color,
	tile_a: Color,
	tile_b: Color,
	tile_c: Color,
	ground_col: Color
) -> void:
	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1
	var span_w: float = (bmax.x - bmin.x) + 1.0
	var span_d: float = (bmax.y - bmin.y) + 0.6
	var center_x: float = (bmin.x + bmax.x) * 0.5
	var center_z: float = (bmin.y + bmax.y) * 0.5

	_build_ground(root, ground_col, C_PAVE_LINE, 10)

	var floor_tex: ImageTexture = _get_tile_tex("s%d_floor" % s, tile_a, tile_b, tile_c, 12)
	_add_flat_floor_quad(root, Vector3(center_x, 0.005, center_z - 0.1), Vector2(span_w, span_d),
		floor_tex, Vector2(span_w * 0.5, span_d * 0.5))
	matte.add_box_grounded(Vector3(span_w + 0.2, 0.008, 0.22), C_CURB,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 0.0, bmax.y + 0.2)))

	var w_back: float = span_w + 1.4
	var d_left: float = span_d + 1.6
	matte.add_box_grounded(Vector3(w_back, wall_h, 0.6), wall_col,
		Transform3D(Basis.IDENTITY, Vector3(center_x, 0.0, back_z - 0.3)))
	matte.add_box_grounded(Vector3(w_back + 0.2, 0.22, 0.8), C_ROOF,
		Transform3D(Basis.IDENTITY, Vector3(center_x, wall_h, back_z - 0.3)))
	matte.add_box_grounded(Vector3(w_back + 0.08, 0.10, 0.68), C_WOOD_DARK,
		Transform3D(Basis.IDENTITY, Vector3(center_x, dado_h, back_z - 0.3)))

	matte.add_box_grounded(Vector3(0.6, wall_h - 0.4, d_left), left_col,
		Transform3D(Basis.IDENTITY, Vector3(left_x - 0.3, 0.0, center_z)))
	matte.add_box_grounded(Vector3(0.8, 0.20, d_left + 0.2), C_ROOF,
		Transform3D(Basis.IDENTITY, Vector3(left_x - 0.3, wall_h - 0.4, center_z)))
	matte.add_box_grounded(Vector3(0.68, 0.10, d_left + 0.08), C_WOOD_DARK,
		Transform3D(Basis.IDENTITY, Vector3(left_x - 0.3, dado_h, center_z)))

	var tile_tex: ImageTexture = _get_tile_tex("wain_%d_%s_%s" % [s, tile_b.to_html(false), tile_c.to_html(false)],
		tile_a, tile_b, tile_c, 10)
	_add_textured_quad(root, Vector3(center_x, dado_h * 0.5, back_z + 0.015), Vector2(w_back, dado_h),
		0.0, tile_tex, Vector2(w_back / 1.6, dado_h / 1.6))
	_add_textured_quad(root, Vector3(left_x + 0.015, dado_h * 0.5, center_z), Vector2(d_left, dado_h),
		PI * 0.5, tile_tex, Vector2(d_left / 1.6, dado_h / 1.6))


func _get_fan_rotor_mesh() -> ArrayMesh:
	if _fan_rotor_mesh != null:
		return _fan_rotor_mesh
	var b := LowPolyBuilder.new()
	b.add_cylinder_centered(0.16, 0.18, 0.12, 8, C_COPPER_LIGHT, Transform3D.IDENTITY)
	b.add_sphere(0.09, 6, 4, C_GOLD, Vector3.ONE, Transform3D(Basis.IDENTITY, Vector3(0.0, -0.06, 0.0)))
	for i: int in range(4):
		var a: float = float(i) * PI * 0.5
		var xf := Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.16), Vector3(cos(a) * 0.52, 0.0, -sin(a) * 0.52))
		b.add_box_centered(Vector3(0.76, 0.025, 0.16), C_COPPER, xf)
		b.add_box_centered(Vector3(0.18, 0.03, 0.06), C_GOLD,
			Transform3D(Basis(Vector3.UP, a), Vector3(cos(a) * 0.18, 0.0, -sin(a) * 0.18)))
	_fan_rotor_mesh = b.commit()
	return _fan_rotor_mesh


func _add_ceiling_fan(root: Node3D, metal: LowPolyBuilder, pos: Vector3) -> void:
	# Static downrod & ceiling canopy batched into WorldMetalMesh
	metal.add_cylinder_grounded(0.03, 0.03, 0.72, 6, C_IRON,
		Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.02, 0.0)))
	metal.add_cone_centered(0.13, 0.10, 8, C_COPPER,
		Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.70, 0.0)))

	# Lightweight child rotor MeshInstance3D sharing _mat_metal
	var rotor := MeshInstance3D.new()
	rotor.name = "CeilingFan_%d" % _ceiling_fans.size()
	rotor.mesh = _get_fan_rotor_mesh()
	rotor.material_override = _mat_metal
	rotor.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rotor.position = pos
	root.add_child(rotor)
	_ceiling_fans.append(rotor)


func _add_menu_board(parent: Node3D, matte: LowPolyBuilder, center: Vector3, size: Vector2, text_lines: String) -> void:
	matte.add_box_centered(Vector3(size.x, size.y, 0.045), C_WOOD_LIGHT, Transform3D(Basis.IDENTITY, center))
	matte.add_box_centered(Vector3(size.x - 0.12, size.y - 0.12, 0.055), C_MENU, Transform3D(Basis.IDENTITY, center))

	var lbl := Label3D.new()
	lbl.text = text_lines
	lbl.font = load(FONT_LABEL_PATH) if ResourceLoader.exists(FONT_LABEL_PATH) else null
	lbl.font_size = 42
	lbl.pixel_size = 0.0036
	lbl.modulate = C_SIGN_WARM_BG
	lbl.outline_size = 0
	lbl.shaded = true
	lbl.double_sided = false
	lbl.text_direction = TextServer.DIRECTION_RTL
	lbl.position = center + Vector3(0.0, 0.02, 0.035)
	parent.add_child(lbl)


func _add_pickle_shelf_backdrop(matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, origin: Vector3) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	matte.add_box_centered(Vector3(2.4, 1.55, 0.06), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.65, -0.05)))
	var pickle_cols: Array[Color] = [C_CHILI_RED, C_LEAF, C_GOLD, Color("#B84B6E")]
	for row: int in range(2):
		var sy: float = 0.18 + float(row) * 0.68
		matte.add_box_centered(Vector3(2.35, 0.06, 0.34), C_WOOD_LIGHT,
			xf * Transform3D(Basis.IDENTITY, Vector3(0.0, sy, 0.12)))
		for col_idx: int in range(5):
			var jx: float = -0.92 + float(col_idx) * 0.46
			var jpos: Vector3 = origin + Vector3(jx, sy + 0.03, 0.14)
			glass.add_cylinder_grounded(0.11, 0.11, 0.36, 8, C_JAR, Transform3D(Basis.IDENTITY, jpos))
			matte.add_cylinder_grounded(0.085, 0.085, 0.28, 7, pickle_cols[(row + col_idx) % pickle_cols.size()],
				Transform3D(Basis.IDENTITY, jpos + Vector3(0.0, 0.02, 0.0)))
			metal.add_cylinder_grounded(0.115, 0.115, 0.05, 8, C_GOLD,
				Transform3D(Basis.IDENTITY, jpos + Vector3(0.0, 0.36, 0.0)))


func _add_pendant_lamp(matte: LowPolyBuilder, metal: LowPolyBuilder, top_pos: Vector3, cord_len: float) -> void:
	metal.add_cylinder_grounded(0.015, 0.015, cord_len, 4, C_IRON,
		Transform3D(Basis.IDENTITY, top_pos + Vector3(0.0, -cord_len, 0.0)))
	var lamp_y: float = top_pos.y - cord_len
	metal.add_cone_centered(0.24, 0.18, 8, C_COPPER,
		Transform3D(Basis.IDENTITY, Vector3(top_pos.x, lamp_y, top_pos.z)))
	# Matte warm glowing-look bulb sphere (NO real-time light)
	matte.add_sphere(0.10, 6, 4, Color("#FFE49E"), Vector3.ONE,
		Transform3D(Basis.IDENTITY, Vector3(top_pos.x, lamp_y - 0.10, top_pos.z)))


func _add_shuttered_window_rot_y(matte: LowPolyBuilder, face_pos: Vector3, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), face_pos)
	matte.add_box_centered(Vector3(0.9, 1.3, 0.08), C_WIN_FRAME, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.03)))
	matte.add_box_centered(Vector3(0.72, 1.1, 0.03), C_WIN_PANE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.07)))
	var slat_basis := Basis(Vector3.RIGHT, 0.4)
	for k: int in range(5):
		var sy: float = -0.46 + float(k) * 0.22
		matte.add_box_centered(Vector3(0.74, 0.05, 0.04), C_SHUTTER, xf * Transform3D(slat_basis, Vector3(0.0, sy, 0.10)))


func _add_arched_shuttered_window(matte: LowPolyBuilder, face_pos: Vector3, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), face_pos)
	# Tall rectangular frame + louvered shutters
	matte.add_box_centered(Vector3(1.12, 1.85, 0.10), C_WIN_FRAME, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.04)))
	matte.add_box_centered(Vector3(0.88, 1.60, 0.04), C_WIN_PANE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.04, 0.08)))
	for sd: float in [-1.0, 1.0]:
		matte.add_box_centered(Vector3(0.32, 1.65, 0.06), C_CART_TEAL_DARK,
			xf * Transform3D(Basis.IDENTITY, Vector3(sd * 0.62, -0.02, 0.09)))
	# Stone arch hood & keystone
	matte.add_cylinder_centered(0.62, 0.62, 0.14, 10, C_LEDGE,
		xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.92, 0.06)))
	matte.add_cylinder_centered(0.46, 0.46, 0.16, 10, C_WIN_PANE,
		xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.90, 0.07)))
	matte.add_box_centered(Vector3(0.18, 0.28, 0.20), C_DOWNTOWN_STONE_LIGHT,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.48, 0.10)))


func _add_khedivial_balcony(matte: LowPolyBuilder, metal: LowPolyBuilder, pos: Vector3, width: float, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	matte.add_box_centered(Vector3(width, 0.14, 0.72), C_DOWNTOWN_STONE_LIGHT, xf)
	for sd: float in [-1.0, 0.0, 1.0]:
		matte.add_box_centered(Vector3(0.20, 0.28, 0.56), C_LEDGE,
			xf * Transform3D(Basis.IDENTITY, Vector3(sd * (width * 0.36), -0.20, -0.08)))
	# Wrought-iron railings
	metal.add_box_centered(Vector3(width, 0.05, 0.05), C_IRON,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.80, 0.33)))
	metal.add_box_centered(Vector3(width, 0.04, 0.04), C_IRON,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.33)))
	var bars: int = 9
	for i: int in range(bars):
		var bx: float = -width * 0.46 + float(i) * (width * 0.92 / float(bars - 1))
		metal.add_cylinder_grounded(0.022, 0.022, 0.76, 6, C_IRON,
			xf * Transform3D(Basis.IDENTITY, Vector3(bx, 0.07, 0.33)))
	for sd: float in [-1.0, 1.0]:
		metal.add_box_centered(Vector3(0.05, 0.05, 0.68), C_IRON,
			xf * Transform3D(Basis.IDENTITY, Vector3(sd * (width * 0.48), 0.80, 0.0)))
		metal.add_cylinder_grounded(0.025, 0.025, 0.76, 6, C_IRON,
			xf * Transform3D(Basis.IDENTITY, Vector3(sd * (width * 0.48), 0.07, 0.0)))


func _add_vintage_streetlamp(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, height: float) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	metal.add_cylinder_grounded(0.16, 0.22, 0.45, 8, C_IRON, xf)
	metal.add_cylinder_grounded(0.055, 0.09, height - 0.45, 8, C_IRON,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, 0.0)))
	metal.add_box_centered(Vector3(0.75, 0.06, 0.06), C_IRON,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height + 0.02, 0.0)))
	for sd: float in [-1.0, 1.0]:
		matte.add_sphere(0.15, 7, 5, Color("#FFF0BE"), Vector3(1.0, 1.15, 1.0),
			xf * Transform3D(Basis.IDENTITY, Vector3(sd * 0.34, height + 0.18, 0.0)))
		metal.add_cone_centered(0.16, 0.10, 6, C_IRON,
			xf * Transform3D(Basis.IDENTITY, Vector3(sd * 0.34, height + 0.36, 0.0)))


func _add_corner_stair_hint(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, dir_x: float) -> void:
	# Compact stepped corner staircase hint rising toward the mezzanine (outside station/stool zones)
	for i: int in range(6):
		var step_h: float = 0.38
		var y: float = float(i) * step_h
		var x: float = dir_x * float(i) * 0.12
		var z: float = float(5 - i) * 0.26
		matte.add_box_grounded(Vector3(0.78, step_h, 0.28), C_WOOD if (i % 2 == 0) else C_WOOD_DARK,
			Transform3D(Basis.IDENTITY, origin + Vector3(x, y, z)))
	metal.add_cylinder_grounded(0.025, 0.025, 0.95, 6, C_GOLD,
		Transform3D(Basis.IDENTITY, origin + Vector3(-dir_x * 0.36, 0.35, 1.25)))


func _add_delivery_bay_markings(matte: LowPolyBuilder, metal: LowPolyBuilder, center: Vector3) -> void:
	var y: float = 0.006
	# Painted yellow & white delivery parking bay rectangle around delivery point (stays <= 0.009 so rings render on top)
	matte.add_box_grounded(Vector3(1.90, 0.003, 0.09), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(center.x, y, center.z - 1.15)))
	matte.add_box_grounded(Vector3(1.90, 0.003, 0.09), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(center.x, y, center.z + 1.15)))
	matte.add_box_grounded(Vector3(0.09, 0.003, 2.38), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(center.x + 0.92, y, center.z)))
	for k: int in range(4):
		var sz: float = center.z - 0.78 + float(k) * 0.52
		matte.add_box_grounded(Vector3(0.45, 0.003, 0.12), C_TILE_WHITE,
			Transform3D(Basis(Vector3.UP, 0.45), Vector3(center.x + 0.42, y, sz)))
	# Small outer bay bollard on street side (clear of standing zone at 5.6, 2.2)
	metal.add_cylinder_grounded(0.045, 0.05, 0.95, 6, C_CART_RED,
		Transform3D(Basis.IDENTITY, Vector3(center.x + 1.15, 0.005, center.z - 1.05)))
	metal.add_sphere(0.07, 6, 4, C_GOLD, Vector3.ONE,
		Transform3D(Basis.IDENTITY, Vector3(center.x + 1.15, 0.985, center.z - 1.05)))


func _add_standing_fanous_pedestal(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	matte.add_cylinder_grounded(0.18, 0.22, 0.65, 6, C_DOWNTOWN_STONE, xf)
	metal.add_cylinder_grounded(0.14, 0.11, 0.34, 6, C_GOLD, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.65, 0.0)))
	matte.add_cylinder_grounded(0.11, 0.09, 0.24, 6, Color("#FFE49E"), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.69, 0.0)))
	metal.add_cone_centered(0.17, 0.16, 6, C_COPPER, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.06, 0.0)))


func _add_palm_tree(matte: LowPolyBuilder, origin: Vector3, sc: float = 1.0, yaw: float = 0.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc), origin)
	var seg_h: float = 0.56
	var cur_x: float = 0.0
	var cur_y: float = 0.0
	for i: int in range(7):
		var t: float = float(i) / 6.0
		var r_bot: float = lerpf(0.20, 0.11, t)
		var r_top: float = lerpf(0.18, 0.095, t)
		var lean: float = 0.04 + float(i) * 0.015
		var tcol: Color = C_WOOD_DARK if (i % 2 == 0) else C_WOOD
		matte.add_cylinder_grounded(r_top, r_bot, seg_h, 6, tcol,
			xf * Transform3D(Basis(Vector3.BACK, -lean), Vector3(cur_x, cur_y, 0.0)))
		cur_x += sin(lean) * seg_h * 0.92
		cur_y += cos(lean) * seg_h * 0.94

	var crown := xf * Transform3D(Basis.IDENTITY, Vector3(cur_x, cur_y, 0.0))
	for c_idx: int in range(3):
		var ca: float = float(c_idx) * TAU / 3.0
		matte.add_sphere(0.095, 5, 4, C_WOOD_DARK, Vector3.ONE,
			crown * Transform3D(Basis.IDENTITY, Vector3(cos(ca) * 0.12, -0.05, sin(ca) * 0.12)))

	var frond_count: int = 7
	for f: int in range(frond_count):
		var fa: float = float(f) * TAU / float(frond_count) + 0.2
		var fcol: Color = C_LEAF if (f % 2 == 0) else C_LEAF_LIGHT
		var dir_b := Basis(Vector3.UP, fa)
		matte.add_box_centered(Vector3(0.68, 0.04, 0.24), fcol,
			crown * Transform3D(dir_b * Basis(Vector3.BACK, 0.28), Vector3(cos(fa) * 0.34, 0.12, -sin(fa) * 0.34)))
		matte.add_box_centered(Vector3(0.64, 0.035, 0.20), fcol,
			crown * Transform3D(dir_b * Basis(Vector3.BACK, -0.22), Vector3(cos(fa) * 0.90, 0.12, -sin(fa) * 0.90)))
		matte.add_box_centered(Vector3(0.46, 0.03, 0.12), fcol,
			crown * Transform3D(dir_b * Basis(Vector3.BACK, -0.68), Vector3(cos(fa) * 1.34, -0.08, -sin(fa) * 1.34)))


func _add_colonnade_column(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, height: float) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	matte.add_box_grounded(Vector3(0.56, 0.30, 0.56), C_DOWNTOWN_STONE, xf)
	matte.add_cylinder_grounded(0.19, 0.22, height - 0.54, 8, C_DOWNTOWN_STONE_LIGHT,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.30, 0.0)))
	metal.add_cylinder_grounded(0.22, 0.22, 0.07, 8, C_GOLD,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height - 0.25, 0.0)))
	matte.add_box_grounded(Vector3(0.54, 0.22, 0.54), C_LEDGE,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height - 0.22, 0.0)))


func _add_colonnade_arch(matte: LowPolyBuilder, top_center: Vector3, span_x: float, depth: float) -> void:
	var half_s: float = span_x * 0.45
	for side: float in [-1.0, 1.0]:
		matte.add_box_centered(Vector3(0.55, 0.55, depth), C_DOWNTOWN_STONE,
			Transform3D(Basis.IDENTITY, top_center + Vector3(side * (half_s - 0.25), 0.72, 0.0)))
		matte.add_box_centered(Vector3(0.75, 0.26, depth + 0.04), C_DOWNTOWN_STONE_LIGHT,
			Transform3D(Basis(Vector3.BACK, side * 0.52), top_center + Vector3(side * (half_s - 0.60), 0.36, 0.0)))
		matte.add_box_centered(Vector3(0.75, 0.26, depth + 0.04), C_DOWNTOWN_STONE_LIGHT,
			Transform3D(Basis(Vector3.BACK, side * 0.22), top_center + Vector3(side * (half_s - 1.18), 0.78, 0.0)))
	# Keystone crown
	matte.add_box_centered(Vector3(0.32, 0.34, depth + 0.08), C_TERRACOTTA,
		Transform3D(Basis.IDENTITY, top_center + Vector3(0.0, 0.92, 0.0)))


func _add_brass_streetlamp(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, height: float) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	metal.add_cylinder_grounded(0.15, 0.21, 0.42, 8, C_IRON, xf)
	metal.add_cylinder_grounded(0.05, 0.08, height - 0.42, 8, C_COPPER_DARK,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)))
	metal.add_cylinder_grounded(0.14, 0.14, 0.08, 8, C_GOLD,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height, 0.0)))
	# Matte warm glowing-look lantern globe (ZERO real-time lights)
	matte.add_sphere(0.18, 7, 5, Color("#FFF0BE"), Vector3(1.0, 1.2, 1.0),
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height + 0.24, 0.0)))
	metal.add_cone_centered(0.20, 0.14, 6, C_GOLD,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height + 0.46, 0.0)))


func _add_maadi_pergola(matte: LowPolyBuilder, metal: LowPolyBuilder, back_z: float) -> void:
	var perg_y: float = 3.85
	var x0: float = 2.6
	var x1: float = 8.45
	var z0: float = back_z + 0.45
	var z1: float = 6.75
	# Perimeter cedar & teal pergola posts (outside all walking/table/delivery zones)
	for pz: float in [z0, -2.5, 0.7, z1]:
		matte.add_box_grounded(Vector3(0.18, perg_y, 0.18), C_CART_TEAL_DARK,
			Transform3D(Basis.IDENTITY, Vector3(x1, 0.005, pz)))
		metal.add_box_grounded(Vector3(0.22, 0.14, 0.22), C_GOLD,
			Transform3D(Basis.IDENTITY, Vector3(x1, 0.005, pz)))
	for px: float in [x0, 5.5]:
		matte.add_box_grounded(Vector3(0.18, perg_y, 0.18), C_CART_TEAL_DARK,
			Transform3D(Basis.IDENTITY, Vector3(px, 0.005, z0)))

	# Main longitudinal cedar/teal beams
	var span_d: float = z1 - z0 + 0.3
	var mid_z: float = (z0 + z1) * 0.5
	for bx: float in [x0, 5.5, x1]:
		matte.add_box_centered(Vector3(0.18, 0.22, span_d), C_WOOD_DARK,
			Transform3D(Basis.IDENTITY, Vector3(bx, perg_y + 0.10, mid_z)))

	# Cross pergola louvers + climbing green foliage clusters & blossoms
	var span_w: float = x1 - x0 + 0.5
	var mid_x: float = (x0 + x1) * 0.5
	var louver_count: int = 11
	for i: int in range(louver_count):
		var lz: float = z0 + float(i) * ((z1 - z0) / float(louver_count - 1))
		var bcol: Color = C_WOOD_LIGHT if (i % 2 == 0) else C_CART_TEAL
		matte.add_box_centered(Vector3(span_w, 0.12, 0.14), bcol,
			Transform3D(Basis.IDENTITY, Vector3(mid_x, perg_y + 0.26, lz)))
		if i % 2 == 0:
			var fx: float = x1 - 0.35 - float((i * 3) % 4) * 1.15
			matte.add_sphere(0.32, 6, 4, C_LEAF if (i % 4 == 0) else C_LEAF_LIGHT, Vector3(1.5, 0.65, 1.1),
				Transform3D(Basis.IDENTITY, Vector3(fx, perg_y + 0.38, lz)))
			matte.add_sphere(0.13, 5, 4, Color("#D85A6A"), Vector3.ONE,
				Transform3D(Basis.IDENTITY, Vector3(fx + 0.22, perg_y + 0.48, lz + 0.10)))


func _add_planter_box(matte: LowPolyBuilder, origin: Vector3, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), origin)
	matte.add_box_grounded(Vector3(1.35, 0.42, 0.48), C_WOOD, xf)
	matte.add_box_grounded(Vector3(1.42, 0.08, 0.54), C_POT_CLAY, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, 0.0)))
	for k: int in range(3):
		var sx: float = -0.38 + float(k) * 0.38
		matte.add_sphere(0.24, 6, 4, C_LEAF if (k % 2 == 0) else C_LEAF_LIGHT, Vector3(1.0, 0.9, 1.0),
			xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.60, 0.0)))


func _add_vip_lounge_corner(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, center: Vector3) -> void:
	# Velvet-red & gold trim carpet under VIP Table 1 (top at 0.009 <= 0.01)
	matte.add_box_grounded(Vector3(2.85, 0.003, 2.55), C_VIP_VELVET,
		Transform3D(Basis.IDENTITY, Vector3(center.x, 0.006, center.z)))
	matte.add_box_grounded(Vector3(2.96, 0.002, 2.66), C_GOLD,
		Transform3D(Basis.IDENTITY, Vector3(center.x, 0.0055, center.z)))

	# Warm gold-trimmed VIP Lounge corner arch behind/right of Table 1
	var arch_z: float = center.z - 1.85
	var arch_r: float = center.x + 1.92
	var arch_l: float = center.x - 1.15
	for px: float in [arch_l, arch_r]:
		matte.add_box_grounded(Vector3(0.22, 2.85, 0.22), C_WOOD_DARK,
			Transform3D(Basis.IDENTITY, Vector3(px, 0.005, arch_z)))
		metal.add_box_grounded(Vector3(0.26, 0.12, 0.26), C_GOLD,
			Transform3D(Basis.IDENTITY, Vector3(px, 2.85, arch_z)))
	matte.add_box_grounded(Vector3(0.22, 2.85, 0.22), C_WOOD_DARK,
		Transform3D(Basis.IDENTITY, Vector3(arch_r, 0.005, center.z + 1.25)))
	metal.add_box_grounded(Vector3(0.26, 0.12, 0.26), C_GOLD,
		Transform3D(Basis.IDENTITY, Vector3(arch_r, 2.85, center.z + 1.25)))
	# Top gold-trimmed VIP beams + crest sign
	matte.add_box_centered(Vector3((arch_r - arch_l) + 0.3, 0.24, 0.24), C_VIP_VELVET,
		Transform3D(Basis.IDENTITY, Vector3((arch_l + arch_r) * 0.5, 3.05, arch_z)))
	metal.add_box_centered(Vector3((arch_r - arch_l) + 0.34, 0.06, 0.28), C_GOLD,
		Transform3D(Basis.IDENTITY, Vector3((arch_l + arch_r) * 0.5, 2.91, arch_z)))
	matte.add_box_centered(Vector3(0.24, 0.24, 3.3), C_VIP_VELVET,
		Transform3D(Basis.IDENTITY, Vector3(arch_r, 3.05, center.z - 0.3)))
	_add_sign_plaque(root, matte, Vector3((arch_l + arch_r) * 0.5, 3.35, arch_z + 0.14), Vector2(1.85, 0.44),
		"ركن VIP", "", 68, 0, true)
	_add_hanging_fanous(matte, metal, Vector3(center.x + 0.35, 3.00, arch_z + 0.35))


func _add_corniche_balustrade(matte: LowPolyBuilder, metal: LowPolyBuilder, x0: float, x1: float, z_pos: float) -> void:
	var total_w: float = x1 - x0
	var mid_x: float = (x0 + x1) * 0.5
	# Stone base curb & top handrail
	matte.add_box_grounded(Vector3(total_w, 0.24, 0.44), C_DOWNTOWN_STONE,
		Transform3D(Basis.IDENTITY, Vector3(mid_x, 0.0, z_pos)))
	matte.add_box_grounded(Vector3(total_w + 0.1, 0.14, 0.48), C_DOWNTOWN_STONE_LIGHT,
		Transform3D(Basis.IDENTITY, Vector3(mid_x, 0.88, z_pos)))

	var bay_count: int = 8
	var bay_w: float = total_w / float(bay_count)
	for i: int in range(bay_count + 1):
		var px: float = x0 + float(i) * bay_w
		matte.add_box_grounded(Vector3(0.42, 1.06, 0.48), C_DOWNTOWN_STONE_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(px, 0.0, z_pos)))
		matte.add_box_grounded(Vector3(0.48, 0.08, 0.54), C_LEDGE,
			Transform3D(Basis.IDENTITY, Vector3(px, 1.06, z_pos)))
		metal.add_sphere(0.10, 6, 4, C_GOLD, Vector3.ONE,
			Transform3D(Basis.IDENTITY, Vector3(px, 1.22, z_pos)))
		if i < bay_count:
			for b: int in range(4):
				var bx: float = px + 0.42 + float(b) * ((bay_w - 0.84) / 3.0)
				matte.add_cylinder_grounded(0.065, 0.085, 0.64, 6, C_TILE_CREAM,
					Transform3D(Basis.IDENTITY, Vector3(bx, 0.24, z_pos)))


func _add_nile_river_backdrop(matte: LowPolyBuilder, bank_z: float) -> void:
	# Vertical stone embankment wall dropping cleanly down to water level (zero gap)
	matte.add_box_centered(Vector3(64.0, 0.45, 0.35), C_DOWNTOWN_STONE,
		Transform3D(Basis.IDENTITY, Vector3(0.0, -0.18, bank_z)))
	# Wide calm low-poly Nile River water plane (#2E668A) extending behind Corniche parapet
	matte.add_box_centered(Vector3(68.0, 0.12, 28.0), C_NILE_WATER,
		Transform3D(Basis.IDENTITY, Vector3(0.0, -0.26, bank_z - 14.0)))
	# Subtle foam edge along Corniche stone bank
	matte.add_box_centered(Vector3(64.0, 0.03, 0.42), C_NILE_FOAM,
		Transform3D(Basis.IDENTITY, Vector3(0.0, -0.195, bank_z - 0.32)))
	# Subtle sunlit water shimmer strips (#4F8EB2) across the Nile
	var shimmers: Array[Vector3] = [
		Vector3(-6.5, -0.195, bank_z - 3.2),
		Vector3(2.8, -0.195, bank_z - 4.6),
		Vector3(-1.8, -0.195, bank_z - 7.4),
		Vector3(7.4, -0.195, bank_z - 9.8),
		Vector3(-8.2, -0.195, bank_z - 12.0),
		Vector3(1.2, -0.195, bank_z - 14.5),
	]
	for idx: int in range(shimmers.size()):
		var w: float = 3.2 + float(idx % 3) * 1.4
		matte.add_box_centered(Vector3(w, 0.02, 0.22), C_NILE_SHIMMER,
			Transform3D(Basis.IDENTITY, shimmers[idx]))
	# Distant Zamalek/Giza soft sandstone skyline strip on far Nile bank
	matte.add_box_grounded(Vector3(64.0, 0.6, 2.0), Color("#C9B79A"),
		Transform3D(Basis.IDENTITY, Vector3(0.0, -0.22, bank_z - 27.5)))


func _add_felucca(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, rot_y: float, sc: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y).scaled(Vector3.ONE * sc), origin)
	# Curved low-poly wooden hull + gunwale + cream deck
	matte.add_box_grounded(Vector3(1.75, 0.28, 0.62), C_WOOD, xf)
	matte.add_box_grounded(Vector3(2.25, 0.22, 0.40), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.08, 0.0)))
	matte.add_box_grounded(Vector3(2.65, 0.16, 0.20), C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, 0.0)))
	matte.add_box_grounded(Vector3(1.50, 0.06, 0.48), C_CART_CREAM, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.26, 0.0)))

	# Tall wooden mast + angled lateen yard spar
	matte.add_cylinder_grounded(0.035, 0.05, 2.75, 6, C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.15, 0.28, 0.0)))
	matte.add_cylinder_centered(0.025, 0.035, 3.20, 6, C_WOOD,
		xf * Transform3D(Basis(Vector3.BACK, 0.56), Vector3(-0.05, 1.85, 0.0)))

	# Tall white triangular lateen sail (double-sided low-poly faceted billow)
	var s_top: Vector3 = xf * Vector3(-0.92, 3.15, 0.0)
	var s_bow: Vector3 = xf * Vector3(1.12, 0.72, 0.0)
	var s_aft: Vector3 = xf * Vector3(-0.62, 0.78, 0.0)
	var s_mid: Vector3 = xf * Vector3(0.05, 1.55, 0.22)
	matte.add_tri_double(s_top, s_mid, s_bow, C_TILE_WHITE)
	matte.add_tri_double(s_top, s_aft, s_mid, C_CART_CREAM)
	matte.add_tri_double(s_aft, s_bow, s_mid, C_TILE_WHITE)

	# Small Cairo gold/red pennant at mast top + gliding water wake ribbons
	metal.add_tri_double(
		xf * Vector3(0.15, 3.00, 0.0),
		xf * Vector3(-0.30, 2.94, 0.0),
		xf * Vector3(0.15, 2.84, 0.0),
		C_CART_RED
	)
	matte.add_box_centered(Vector3(1.2, 0.02, 0.10), C_NILE_FOAM,
		xf * Transform3D(Basis(Vector3.UP, 0.22), Vector3(-1.75, 0.02, 0.24)))
	matte.add_box_centered(Vector3(1.2, 0.02, 0.10), C_NILE_FOAM,
		xf * Transform3D(Basis(Vector3.UP, -0.22), Vector3(-1.75, 0.02, -0.24)))


func _add_corniche_lamppost(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, height: float) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	metal.add_cylinder_grounded(0.16, 0.22, 0.44, 8, C_IRON, xf)
	metal.add_cylinder_grounded(0.055, 0.09, height - 0.44, 8, C_IRON,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, 0.0)))
	metal.add_box_centered(Vector3(0.86, 0.06, 0.06), C_GOLD,
		xf * Transform3D(Basis.IDENTITY, Vector3(0.0, height + 0.02, 0.0)))
	for sd: float in [-1.0, 1.0]:
		# Matte warm glowing-look twin globes (ZERO real-time lights)
		matte.add_sphere(0.15, 7, 5, Color("#FFF2C2"), Vector3(1.0, 1.15, 1.0),
			xf * Transform3D(Basis.IDENTITY, Vector3(sd * 0.39, height + 0.19, 0.0)))
		metal.add_cone_centered(0.16, 0.11, 6, C_GOLD,
			xf * Transform3D(Basis.IDENTITY, Vector3(sd * 0.39, height + 0.38, 0.0)))


# ---------- Cached fast procedural textures ----------

func _get_tile_tex(key: String, col_a: Color, col_b: Color, col_c: Color, n: int) -> ImageTexture:
	if not _tex_cache.has(key):
		_tex_cache[key] = _make_tile_texture(col_a, col_b, col_c, n)
	return _tex_cache[key]


func _get_wall_tex(key: String, base: Color, patch: Color, seed_val: int) -> ImageTexture:
	if not _tex_cache.has(key):
		_tex_cache[key] = _make_wall_texture(base, patch, seed_val)
	return _tex_cache[key]


func _make_paving_texture(base: Color, line_col: Color, n: int) -> ImageTexture:
	var sz: int = 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(base)
	var cell: int = sz / n
	var lw: int = 3
	for j: int in range(n):
		var y: int = j * cell
		img.fill_rect(Rect2i(0, y, sz, lw), line_col)
		var x_off: int = (cell / 2) if (j % 2 == 1) else 0
		for i: int in range(n + 1):
			var x: int = (i * cell + x_off) % sz
			img.fill_rect(Rect2i(x, y, lw, cell), line_col)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var speck := Color(base.r * 1.07, base.g * 1.06, base.b * 1.04, 1.0)
	for _k: int in range(120):
		var rx: int = rng.randi_range(0, sz - 6)
		var ry: int = rng.randi_range(0, sz - 4)
		img.fill_rect(Rect2i(rx, ry, rng.randi_range(2, 6), rng.randi_range(1, 3)), speck)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_tile_texture(col_a: Color, col_b: Color, col_c: Color, n: int) -> ImageTexture:
	var sz: int = 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(C_GROUT)
	var cell: int = sz / n
	var pad: int = 2
	for i: int in range(n):
		for j: int in range(n):
			var k: int = (i + j) % 2
			var col: Color = col_a if k == 1 else (col_c if (i % 4 == 0 and j % 4 == 2) else col_b)
			img.fill_rect(Rect2i(i * cell + pad, j * cell + pad, cell - pad * 2, cell - pad * 2), col)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _make_wall_texture(base: Color, patch: Color, seed_val: int) -> ImageTexture:
	var sz: int = 256
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(base)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for _k: int in range(28):
		var blend: float = rng.randf_range(0.16, 0.38)
		var c: Color = base.lerp(patch, blend)
		var rw: int = rng.randi_range(18, 64)
		var rh: int = rng.randi_range(12, 42)
		var rx: int = rng.randi_range(0, sz - rw)
		var ry: int = rng.randi_range(0, sz - rh)
		img.fill_rect(Rect2i(rx, ry, rw, rh), c)
	var dark_speck: Color = base.darkened(0.08)
	for _k: int in range(140):
		var rx: int = rng.randi_range(0, sz - 3)
		var ry: int = rng.randi_range(0, sz - 3)
		img.fill_rect(Rect2i(rx, ry, rng.randi_range(1, 3), 2), dark_speck)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# ---------- Egyptian Street Dressing & Stage 11-16 Helpers ----------

func _add_produce_crate(matte: LowPolyBuilder, origin: Vector3, kind: String, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), origin)
	matte.add_box_grounded(Vector3(0.68, 0.34, 0.50), C_WOOD, xf)
	matte.add_box_grounded(Vector3(0.72, 0.06, 0.54), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.30, 0.0)))
	matte.add_box_grounded(Vector3(0.62, 0.04, 0.44), C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.28, 0.0)))

	var item_col: Color = C_CHILI_RED
	if kind == "lemon":
		item_col = C_GOLD
	elif kind == "onion":
		item_col = Color("#B04C6A")
	elif kind == "herb":
		item_col = C_LEAF_LIGHT

	for r: int in range(2):
		for c: int in range(3):
			var px: float = -0.18 + float(c) * 0.18
			var pz: float = -0.10 + float(r) * 0.20
			matte.add_sphere(0.085, 5, 4, item_col, Vector3(1.0, 0.85, 1.0),
				xf * Transform3D(Basis.IDENTITY, Vector3(px, 0.36, pz)))
	if kind == "herb":
		for i: int in range(3):
			matte.add_cone_centered(0.11, 0.24, 5, C_LEAF,
				xf * Transform3D(Basis(Vector3.BACK, float(i - 1) * 0.25), Vector3(-0.16 + float(i) * 0.16, 0.44, 0.0)))


func _add_bean_sacks(matte: LowPolyBuilder, origin: Vector3, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), origin)
	# Two plump burlap fava-bean sacks ("شوال فول") + 1 tilted top sack
	matte.add_cylinder_grounded(0.22, 0.27, 0.54, 7, C_BURLAP, xf * Transform3D(Basis.IDENTITY, Vector3(-0.22, 0.0, 0.0)))
	matte.add_cylinder_grounded(0.11, 0.15, 0.12, 6, C_BURLAP_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(-0.22, 0.54, 0.0)))
	matte.add_cylinder_grounded(0.21, 0.26, 0.48, 7, C_BURLAP_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.24, 0.0, 0.06)))
	matte.add_cylinder_grounded(0.10, 0.14, 0.10, 6, C_BURLAP, xf * Transform3D(Basis.IDENTITY, Vector3(0.24, 0.48, 0.06)))
	# Horizontal sack resting across
	matte.add_cylinder_centered(0.18, 0.19, 0.52, 7, C_BURLAP,
		xf * Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.UP, 0.25), Vector3(0.02, 0.60, 0.04)))


func _add_zir_stand(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), origin)
	# Wooden X-frame stand
	for i: int in range(4):
		var a: float = float(i) * PI * 0.5 + PI * 0.25
		matte.add_box_centered(Vector3(0.06, 0.62, 0.06), C_WOOD_DARK,
			xf * Transform3D(Basis.from_euler(Vector3(sin(a) * 0.22, 0.0, -cos(a) * 0.22)), Vector3(cos(a) * 0.18, 0.30, sin(a) * 0.18)))
	matte.add_torus(0.22, 0.03, 5, 8, TAU, C_WOOD, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.52, 0.0)))
	# Traditional Egyptian terracotta zir water jar
	var zir_pts: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.12, 0.06), Vector2(0.24, 0.28),
		Vector2(0.26, 0.50), Vector2(0.18, 0.68), Vector2(0.15, 0.76), Vector2(0.18, 0.80),
	]
	matte.add_lathe(zir_pts, 10, C_POT_CLAY, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.28, 0.0)))
	matte.add_cylinder_grounded(0.19, 0.18, 0.05, 8, C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.08, 0.0)))
	metal.add_cylinder_grounded(0.05, 0.04, 0.09, 7, C_COPPER_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.16, 1.13, 0.0)))


func _add_tea_samovar_corner(matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, origin: Vector3, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), origin)
	# Small square wooden tea table
	matte.add_box_grounded(Vector3(0.95, 0.07, 0.95), C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.72, 0.0)))
	for sx: float in [-0.38, 0.38]:
		for sz: float in [-0.38, 0.38]:
			matte.add_box_grounded(Vector3(0.07, 0.72, 0.07), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.0, sz)))
	# Gleaming copper samovar urn
	var sam_pts: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.15, 0.0), Vector2(0.12, 0.08),
		Vector2(0.20, 0.26), Vector2(0.18, 0.44), Vector2(0.12, 0.54), Vector2(0.0, 0.58),
	]
	metal.add_lathe(sam_pts, 10, C_COPPER_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(-0.15, 0.79, -0.10)))
	metal.add_cylinder_grounded(0.045, 0.055, 0.16, 6, C_GOLD, xf * Transform3D(Basis.IDENTITY, Vector3(-0.15, 1.36, -0.10)))
	# Small glass tea cups on brass tray
	metal.add_cylinder_grounded(0.22, 0.22, 0.02, 8, C_GOLD, xf * Transform3D(Basis.IDENTITY, Vector3(0.22, 0.79, 0.16)))
	for tx: float in [-0.07, 0.07]:
		glass.add_cylinder_grounded(0.045, 0.035, 0.10, 7, C_JAR, xf * Transform3D(Basis.IDENTITY, Vector3(0.22 + tx, 0.81, 0.16)))


func _add_street_bench(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), origin)
	for sx: float in [-0.75, 0.75]:
		metal.add_box_grounded(Vector3(0.08, 0.44, 0.52), C_IRON, xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.0, 0.0)))
		metal.add_box_grounded(Vector3(0.07, 0.46, 0.07), C_IRON, xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.44, -0.22)))
	matte.add_box_grounded(Vector3(1.75, 0.07, 0.48), C_WOOD, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, 0.02)))
	matte.add_box_grounded(Vector3(1.75, 0.34, 0.06), C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, -0.22)))


func _add_market_stall(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, rot_y: float, accent_col: Color) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), origin)
	matte.add_box_grounded(Vector3(2.2, 0.92, 1.0), C_WOOD, xf)
	matte.add_box_grounded(Vector3(2.24, 0.14, 1.04), accent_col, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.0)))
	matte.add_box_grounded(Vector3(2.3, 0.07, 1.08), C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.92, 0.0)))
	for sd: float in [-1.0, 1.0]:
		metal.add_cylinder_grounded(0.035, 0.04, 1.45, 6, C_IRON, xf * Transform3D(Basis.IDENTITY, Vector3(sd * 1.02, 0.95, -0.44)))
	for i: int in range(6):
		var scol: Color = C_CART_CREAM if (i % 2 == 1) else accent_col
		var sx: float = -0.95 + float(i) * 0.38
		matte.add_box_centered(Vector3(0.38, 0.05, 1.28), scol,
			xf * Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(sx, 2.32, 0.10)))
	# Produce display bowls on stall counter
	matte.add_sphere(0.18, 6, 4, C_CHILI_RED, Vector3(1.0, 0.55, 1.0), xf * Transform3D(Basis.IDENTITY, Vector3(-0.55, 1.02, 0.05)))
	matte.add_sphere(0.18, 6, 4, C_GOLD, Vector3(1.0, 0.55, 1.0), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.02, 0.05)))
	matte.add_sphere(0.18, 6, 4, C_LEAF_LIGHT, Vector3(1.0, 0.55, 1.0), xf * Transform3D(Basis.IDENTITY, Vector3(0.55, 1.02, 0.05)))


func _add_striped_umbrella(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, col_a: Color, col_b: Color, sc: float = 1.0) -> void:
	var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), origin)
	metal.add_cylinder_grounded(0.08, 0.12, 0.25, 6, C_IRON, xf)
	metal.add_cylinder_grounded(0.035, 0.04, 2.35, 6, C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.25, 0.0)))
	var apex := xf * Vector3(0.0, 2.75, 0.0)
	var rim_r: float = 1.35
	var rim_y: float = 2.32
	for i: int in range(8):
		var a0: float = float(i) * TAU / 8.0
		var a1: float = float(i + 1) * TAU / 8.0
		var p1 := xf * Vector3(cos(a0) * rim_r, rim_y, sin(a0) * rim_r)
		var p2 := xf * Vector3(cos(a1) * rim_r, rim_y, sin(a1) * rim_r)
		matte.add_tri_double(apex, p1, p2, col_a if (i % 2 == 0) else col_b)


func _add_bougainvillea_planter(matte: LowPolyBuilder, origin: Vector3, sc: float = 1.0) -> void:
	var xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sc), origin)
	matte.add_cylinder_grounded(0.28, 0.20, 0.36, 7, C_POT_CLAY, xf)
	matte.add_sphere(0.32, 6, 4, C_LEAF, Vector3(1.0, 0.85, 1.0), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.56, 0.0)))
	for i: int in range(5):
		var a: float = float(i) * TAU / 5.0
		matte.add_sphere(0.14, 5, 4, C_BOUGAINVILLEA, Vector3.ONE,
			xf * Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.22, 0.68 + float(i % 2) * 0.10, sin(a) * 0.22)))


func _add_mashrabiya_window(matte: LowPolyBuilder, face_pos: Vector3, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), face_pos)
	# Projecting wooden lattice bay window
	matte.add_box_centered(Vector3(1.18, 0.14, 0.44), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, -0.68, 0.20)))
	matte.add_box_centered(Vector3(1.08, 1.25, 0.38), C_WOOD, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.18)))
	matte.add_box_centered(Vector3(0.86, 0.98, 0.41), C_WIN_PANE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.19)))
	for lx: float in [-0.24, 0.0, 0.24]:
		matte.add_box_centered(Vector3(0.05, 1.02, 0.43), C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(lx, 0.0, 0.20)))
	for ly: float in [-0.28, 0.0, 0.28]:
		matte.add_box_centered(Vector3(0.90, 0.05, 0.43), C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, ly, 0.20)))
	matte.add_box_centered(Vector3(1.22, 0.12, 0.48), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.68, 0.22)))


func _add_rooftop_details(matte: LowPolyBuilder, roof_pos: Vector3, w: float, d: float, seed_val: int) -> void:
	# Low parapet blocks + Cairo rooftop water barrel/tank silhouette
	for sx: float in [-0.36, 0.0, 0.36]:
		matte.add_box_grounded(Vector3(w * 0.22, 0.28, 0.24), C_LEDGE,
			Transform3D(Basis.IDENTITY, roof_pos + Vector3(w * sx, 0.0, d * 0.5 - 0.12)))
	if seed_val % 2 == 1:
		matte.add_cylinder_grounded(0.32, 0.34, 0.72, 8, C_GAS,
			Transform3D(Basis.IDENTITY, roof_pos + Vector3(w * 0.22, 0.0, -d * 0.15)))
		matte.add_cylinder_grounded(0.35, 0.35, 0.08, 8, C_STEEL_DARK,
			Transform3D(Basis.IDENTITY, roof_pos + Vector3(w * 0.22, 0.72, -d * 0.15)))


func _add_curb_bollard(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	metal.add_cylinder_grounded(0.09, 0.10, 0.56, 7, C_CART_TEAL_DARK, xf)
	matte.add_cylinder_grounded(0.095, 0.095, 0.12, 7, C_GOLD, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.36, 0.0)))
	metal.add_sphere(0.09, 6, 4, C_GOLD, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.58, 0.0)))


func _add_courtyard_fountain(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	matte.add_cylinder_grounded(1.35, 1.45, 0.42, 8, C_ZAMALEK_LIMESTONE, xf)
	matte.add_cylinder_grounded(1.18, 1.18, 0.06, 8, C_NILE_SHIMMER, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, 0.0)))
	matte.add_cylinder_grounded(0.24, 0.32, 0.78, 8, C_ZAMALEK_LIMESTONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, 0.0)))
	metal.add_cylinder_grounded(0.55, 0.22, 0.18, 8, C_GOLD, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.18, 0.0)))
	metal.add_sphere(0.14, 6, 4, C_GOLD, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.46, 0.0)))


func _add_sea_backdrop(matte: LowPolyBuilder, bank_z: float) -> void:
	matte.add_box_centered(Vector3(68.0, 0.45, 0.35), C_ALEX_WHITE,
		Transform3D(Basis.IDENTITY, Vector3(0.0, -0.18, bank_z)))
	matte.add_box_centered(Vector3(72.0, 0.12, 32.0), C_ALEX_SEA,
		Transform3D(Basis.IDENTITY, Vector3(0.0, -0.26, bank_z - 16.0)))
	matte.add_box_centered(Vector3(68.0, 0.03, 0.55), C_ALEX_WHITE,
		Transform3D(Basis.IDENTITY, Vector3(0.0, -0.195, bank_z - 0.38)))
	var wave_xs: Array[float] = [-8.0, -2.5, 3.2, 8.6, -5.2, 1.4]
	for idx: int in range(wave_xs.size()):
		var wz: float = bank_z - 3.0 - float(idx) * 2.2
		matte.add_box_centered(Vector3(3.8, 0.02, 0.26), C_ALEX_SEA_LIGHT,
			Transform3D(Basis.IDENTITY, Vector3(wave_xs[idx], -0.195, wz)))


func _add_alexandria_lighthouse(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	matte.add_box_grounded(Vector3(2.4, 0.75, 2.4), C_DOWNTOWN_STONE, xf)
	matte.add_cylinder_grounded(0.62, 0.92, 4.4, 8, C_ALEX_WHITE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.75, 0.0)))
	matte.add_cylinder_grounded(0.68, 0.68, 0.35, 8, C_ALEX_COBALT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 3.8, 0.0)))
	matte.add_cylinder_grounded(0.75, 0.65, 0.22, 8, C_ALEX_WHITE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 5.15, 0.0)))
	matte.add_cylinder_grounded(0.42, 0.42, 0.65, 8, Color("#FFF0BE"), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 5.37, 0.0)))
	metal.add_cone_centered(0.54, 0.55, 8, C_ALEX_COBALT, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 6.28, 0.0)))
