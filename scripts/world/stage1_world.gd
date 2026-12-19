@tool
extends Node3D

## Multi-stage world builder for "ملك الفول" (Stages 1..10).
## Stages 1 and 2 use the Hara corner; higher stages share the indoor shop plan.
## Batches static low-poly geometry into 3 ArrayMeshes (WorldMatteMesh, WorldMetalMesh, WorldGlassMesh)
## sharing mat_matte, mat_metal, and mat_glass + fast procedural textures + Label3D signs.

const StageLayoutsScript := preload("res://scripts/world/stage_layouts.gd")
const StageDressingScript := preload("res://scripts/world/stage_dressing.gd")
const EnvTiersScript := preload("res://scripts/world/env_tiers.gd")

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

const BASE_SUN_ENERGY: float = 1.45

var _mat_matte: StandardMaterial3D
var _mat_metal: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _tex_cache: Dictionary = {}

var _current_stage: int = 1
var _last_assembly_tier: int = 0
var _last_taameya_tier: int = 0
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
			if game.has_signal("pad_completed"):
				game.connect("pad_completed", Callable(self, "_on_pad_completed"))
	build_stage(initial_stage, false)


func _on_stage_changed(stage_number: int, _stage_name: String, is_transformation: bool) -> void:
	build_stage(stage_number, is_transformation)


func _on_decor_unlocked(stage_num: int, _decor_id: String) -> void:
	if stage_num == _current_stage:
		build_stage(_current_stage, false)


func _on_pad_completed(_pad_id: String = "") -> void:
	if StageLayoutsScript.tier_for_stage(_current_stage) > 1:
		build_stage(_current_stage, false)


func _on_station_upgraded(station_id: String, _axis: String, _level: int) -> void:
	if station_id != "assembly" and station_id != "taameya":
		return
	var new_assembly_tier: int = _get_visual_tier("assembly")
	var new_taameya_tier: int = _get_visual_tier("taameya")
	if new_assembly_tier == _last_assembly_tier and new_taameya_tier == _last_taameya_tier:
		return
	build_stage(_current_stage, false)


func _get_visual_tier(station_id: String) -> int:
	if Engine.is_editor_hint() or not is_inside_tree():
		return 0
	var game: Node = get_node_or_null("/root/Game")
	if game == null or not game.has_method("get_station_visual_tier"):
		return 0
	# Game.get_station_visual_tier returns 1 (base), 2 (Lv 3+ upgrades), 3 (Lv 6+ upgrades).
	return maxi(0, int(game.call("get_station_visual_tier", station_id)) - 1)


func build_stage(stage_num: int, animate_transform: bool = false) -> void:
	var s: int = clampi(stage_num, 1, 16)
	_current_stage = s
	var layout: Dictionary = StageLayoutsScript.get_layout(s)
	_ceiling_fans.clear()

	_last_assembly_tier = _get_visual_tier("assembly")
	_last_taameya_tier = _get_visual_tier("taameya")

	var existing: Node = get_node_or_null("GeneratedArt")
	if existing != null:
		remove_child(existing)
		existing.queue_free()

	_mat_matte = _load_or_make_mat(MAT_MATTE_PATH, 0.90, 0.0, false)
	_mat_metal = _load_or_make_mat(MAT_METAL_PATH, 0.50, 0.30, false)
	_mat_glass = _load_or_make_mat(MAT_GLASS_PATH, 0.35, 0.10, true)

	var root := Node3D.new()
	root.name = "GeneratedArt"
	add_child(root)

	var matte := LowPolyBuilder.new()
	var metal := LowPolyBuilder.new()
	var glass := LowPolyBuilder.new()

	var surface: Material = _mat_matte
	if layout.tier == 1:
		EnvTiersScript.build_tier_1(root, matte, metal, glass, layout)
		surface = preload("res://scripts/world/hara_corner.gd").weathered_material()
	elif s in [4, 5]:
		var shop := preload("res://scripts/world/neighborhood_shop.gd").new()
		shop.build(root, matte, metal, glass, layout, EnvTiersScript._get_halo_tex())
	else:
		EnvTiersScript.build(self, root, matte, metal, glass, layout, _mat_matte, _mat_metal)

	# Commit batched static meshes (strictly 3 ArrayMeshes)
	_spawn_mesh(root, "WorldMatteMesh", matte.commit(), surface, true)
	_spawn_mesh(root, "WorldMetalMesh", metal.commit(), _mat_metal, true)
	_spawn_mesh(root, "WorldGlassMesh", glass.commit(), _mat_glass, false)

	_rebuild_world_collision(layout)
	_apply_tier_ambient(int(layout.get("tier", 1)))

	if animate_transform and not Engine.is_editor_hint():
		_play_transformation_effect(root)


func _apply_tier_ambient(tier: int) -> void:
	var neighborhood := _current_stage in [4, 5]
	var we := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we != null and we.environment != null:
		var base_col := Color(0.95, 0.86, 0.75, 1.0)
		if tier == 1 or neighborhood:
			we.environment.ambient_light_color = Color("#ffebdc")
			we.environment.ambient_light_sky_contribution = 0.12
			we.environment.ambient_light_energy = 0.39 if neighborhood else 0.33
			we.environment.tonemap_exposure = 0.76 if neighborhood else 0.8
		elif tier >= 5:
			we.environment.ambient_light_color = base_col.lerp(Color("#FFC27A"), 0.35)
			we.environment.ambient_light_sky_contribution = 0.85
			we.environment.ambient_light_energy = 1.20
			we.environment.tonemap_exposure = 1.0
		elif tier == 4:
			we.environment.ambient_light_color = base_col.lerp(Color("#FFB46A"), 0.25)
			we.environment.ambient_light_sky_contribution = 0.85
			we.environment.ambient_light_energy = 1.10
			we.environment.tonemap_exposure = 1.0
		else:
			we.environment.ambient_light_color = base_col
			we.environment.ambient_light_sky_contribution = 0.85
			we.environment.ambient_light_energy = 0.85
			we.environment.tonemap_exposure = 1.0

	var sun := get_node_or_null("SunLight") as DirectionalLight3D
	if sun != null:
		if not sun.has_meta("shop_basis"):
			sun.set_meta("shop_basis", sun.basis)
		if tier == 1 or neighborhood:
			sun.basis = Basis.looking_at(Vector3(1.0, -1.41, 0.37) if tier == 1 else Vector3(0.65, -1.6, -0.84))
			sun.light_color = Color("#fff2e0")
			sun.light_energy = 1.10 if neighborhood else 1.28
			sun.shadow_normal_bias = 0.25
			sun.shadow_blur = 1.65
			sun.directional_shadow_max_distance = 44.0
		else:
			sun.basis = sun.get_meta("shop_basis")
			sun.light_color = Color(1.0, 0.945098, 0.839216, 1.0)
			sun.light_energy = BASE_SUN_ENERGY
			sun.shadow_normal_bias = 1.0
			sun.shadow_blur = 1.5
			sun.directional_shadow_max_distance = 45.0


# ==============================================================================
# STAGE 1: عربية الفول (Preserves approved design/02-gameplay-stage1.png)
# ==============================================================================

func _build_stage_1(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	_build_ground(root, C_ASPHALT, C_PAVE_LINE, 8)

	# Sidewalk along the back
	matte.add_box_grounded(Vector3(30.0, 0.12, 3.2), C_SIDEWALK, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -6.2)))
	matte.add_box_grounded(Vector3(30.0, 0.125, 0.14), C_CURB, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -4.62)))

	# Alley buildings
	_build_building(root, matte, Vector3(-4.2, 0.0, -9.6), Vector3(6.5, 7.5, 4.0),
		C_OCHRE, C_OCHRE_LIGHT, C_TILE_WHITE, C_TILE_GREEN, C_TILE_BLUE, true, false, 11, layout)
	_build_building(root, matte, Vector3(3.0, 0.0, -9.8), Vector3(7.5, 6.4, 4.0),
		C_ROSE, C_ROSE_LIGHT, C_TILE_WHITE, C_TILE_BLUE, C_TILE_GREEN, true, true, 23, layout)
	_build_building(root, matte, Vector3(9.2, 0.0, -9.4), Vector3(5.0, 8.2, 4.0),
		C_CREAM_WALL, C_CREAM_WALL_LIGHT, C_TILE_WHITE, C_TILE_RED, C_TILE_GREEN, true, false, 37, layout)
	_build_building(root, matte, Vector3(-8.6, 0.0, -1.5), Vector3(4.0, 7.0, 12.0),
		C_BLUE_WALL, C_BLUE_WALL_LIGHT, C_TILE_WHITE, C_TILE_GREEN, C_TILE_BLUE, false, false, 53, layout)

	# Ful cart + Taameya pan stand
	_build_ful_cart(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), true, _last_assembly_tier)
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier)

	# Tables & stools from StageLayouts (2 round tables matching stage1.png)
	_build_tables_and_stools(matte, layout["tables"], false)

	# Green-and-white striped sidewalk umbrella (#466E5A / #E4D9C2) next to cart & tables
	_add_striped_umbrella(matte, metal, Vector3(3.15, 0.12, -5.85), 1.35, 2.65)

	# Potted plant in back-left corner
	_add_plant(matte, Vector3(-6.0, 0.12, -6.6), 1.1)

	# String lights across the alley
	_add_string_lights(matte, Vector3(-6.6, 5.2, -7.4), Vector3(6.5, 5.0, -7.6), 0.9, 12)
	_add_string_lights(matte, Vector3(-6.6, 5.6, -3.0), Vector3(-1.0, 5.6, -7.4), 0.7, 8)


# ==============================================================================
# STAGE 2: الكشك (Wooden painted kiosk booth + striped awning + lanterns + garlands)
# ==============================================================================

func _build_stage_2(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, glass: LowPolyBuilder, layout: Dictionary) -> void:
	_build_ground(root, C_ASPHALT, C_PAVE_LINE, 8)

	var bmin: Vector2 = layout["bounds_min_xz"]
	var back_z: float = bmin.y - 0.4
	var left_x: float = bmin.x - 0.1

	# Slightly wider sidewalk apron
	matte.add_box_grounded(Vector3(32.0, 0.12, 3.6), C_SIDEWALK, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -6.2)))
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

	# Wooden painted kiosk booth behind the cart/bakery/fryer line
	var kiosk_center := Vector3(-1.8, 0.12, -6.7)
	# Back wooden + teal paneled wall & side wings (keeps front open for stations)
	matte.add_box_grounded(Vector3(7.6, 2.75, 0.24), C_WOOD, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(0.0, 0.0, -0.55)))
	matte.add_box_grounded(Vector3(7.5, 1.15, 0.28), C_CART_TEAL, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(0.0, 0.0, -0.53)))
	matte.add_box_grounded(Vector3(7.65, 0.08, 0.30), C_CART_CREAM, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(0.0, 1.15, -0.53)))
	# Wood timber ribs + side panels
	for px: float in [-3.7, -1.85, 0.0, 1.85, 3.7]:
		matte.add_box_grounded(Vector3(0.16, 2.85, 0.32), C_WOOD_DARK, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(px, 0.0, -0.52)))
	for sd: float in [-1.0, 1.0]:
		matte.add_box_grounded(Vector3(0.20, 2.75, 1.65), C_WOOD, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(sd * 3.75, 0.0, 0.22)))
		matte.add_box_grounded(Vector3(0.24, 1.15, 1.67), C_CART_TEAL_DARK, Transform3D(Basis.IDENTITY, kiosk_center + Vector3(sd * 3.75, 0.0, 0.22)))

	# Pitched striped corrugated awning spanning over kiosk front
	var roof_origin: Vector3 = kiosk_center + Vector3(0.0, 2.82, -0.55)
	var roof_tilt := Basis(Vector3.RIGHT, 0.22)
	for i: int in range(16):
		var scol: Color = C_CART_CREAM if (i % 2 == 1) else (C_CART_TEAL if (i % 4 == 0) else C_CART_RED)
		var sx: float = -3.84 + 0.24 + float(i) * 0.48
		matte.add_box_centered(Vector3(0.48, 0.07, 2.15), scol, Transform3D(roof_tilt, roof_origin + Vector3(sx, -0.10, 0.96)))
		# Hanging scallops
		var ey: float = roof_origin.y - 0.33
		var ez: float = roof_origin.z + 2.01
		matte.add_tri_double(
			Vector3(roof_origin.x + sx - 0.24, ey, ez),
			Vector3(roof_origin.x + sx + 0.24, ey, ez),
			Vector3(roof_origin.x + sx, ey - 0.22, ez),
			scol
		)

	# Kiosk fascia sign ("الكشك")
	_add_sign_plaque(root, matte, kiosk_center + Vector3(0.0, 3.22, 0.12), Vector2(3.1, 0.78),
		str(layout["sign_cart"]), str(layout["sign_sub"]), 94, 34)

	# Hanging garlic & pepper garlands along kiosk eaves
	for gx: float in [-2.8, -0.9, 1.0, 2.7]:
		_add_garlic_pepper_garland(matte, kiosk_center + Vector3(gx, 2.40, 1.38))

	# Two flanking wooden lantern posts (behind sidewalk edge, zero walk block)
	_add_lantern_post(matte, metal, Vector3(-6.2, 0.12, -6.9), 2.95)
	_add_lantern_post(matte, metal, Vector3(2.8, 0.12, -6.9), 2.95)

	# Ful cart + pan stand + table + stools
	_build_ful_cart(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), true, _last_assembly_tier)
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier)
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
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), _last_assembly_tier)
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier, true)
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
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), _last_assembly_tier)
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier, true)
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
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), _last_assembly_tier)
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier, true)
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
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), _last_assembly_tier)
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier, true)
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
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), _last_assembly_tier)
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier, true)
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

	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), _last_assembly_tier)
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier, true)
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
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), _last_assembly_tier, "maadi")
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier, true)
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
	_build_indoor_counter(root, matte, metal, glass, layout["cart_pos"], str(layout["sign_cart"]), _last_assembly_tier, "flagship")
	_build_pan_stand(matte, metal, layout["taameya_pos"], _last_taameya_tier, true)
	_build_tables_and_stools(matte, layout["tables"], true)

	_add_plant(matte, Vector3(bmin.x + 0.55, 0.005, back_z + 1.0), 1.15)
	_add_plant(matte, Vector3(bmax.x - 0.55, 0.005, back_z + 1.0), 1.15)
	_add_string_lights(matte, Vector3(bmin.x + 0.2, 5.2, back_z + 1.3), Vector3(bmax.x - 0.2, 5.2, back_z + 1.3), 0.7, 16)


# ==============================================================================
# DECOR PROPS (unlocked via Game.is_decor_unlocked)
# ==============================================================================

func _build_unlocked_decor(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder, layout: Dictionary, s: int) -> void:
	if s <= 1 or Engine.is_editor_hint() or not is_inside_tree():
		return
	var game: Node = get_node_or_null("/root/Game")
	if game == null or not game.has_method("is_decor_unlocked"):
		return

	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]
	var back_z: float = bmin.y - 0.4
	var front_y: float = 0.005 if s >= 3 else 0.0
	var back_y: float = 0.005 if s >= 3 else 0.12
	var garland_z: float = back_z + (2.25 if s >= 6 else 1.55)

	if bool(game.call("is_decor_unlocked", s, "lights")):
		_add_string_lights(matte, Vector3(bmin.x + 0.2, 5.45, back_z + 1.8), Vector3(bmax.x - 0.2, 5.45, back_z + 1.8), 0.95, 18)
		_add_string_lights(matte, Vector3(bmin.x + 0.3, 5.35, -1.5), Vector3(bmin.x + 0.3, 5.35, bmax.y - 1.0), 0.7, 10)
		if s >= 4:
			_add_string_lights(matte, Vector3(3.2, 4.95, back_z + 2.4), Vector3(bmax.x - 0.2, 4.95, bmax.y - 1.2), 0.65, 12)

	if bool(game.call("is_decor_unlocked", s, "plants")):
		_add_plant(matte, Vector3(bmin.x + 0.55, front_y, bmax.y - 0.55), 1.15)
		_add_plant(matte, Vector3(bmax.x - 0.55, back_y, back_z + 1.25), 1.15)
		_add_plant(matte, Vector3(0.0, back_y, back_z + 0.80), 0.95)
		_add_plant(matte, Vector3(bmax.x - 0.55, front_y, bmax.y - 0.55), 1.05)

	if bool(game.call("is_decor_unlocked", s, "banners")):
		_add_bunting_garland(matte, Vector3(bmin.x + 0.8, 3.85, garland_z), Vector3(bmax.x - 0.8, 3.85, garland_z), 16)
		_add_bunting_garland(matte, Vector3(bmin.x + 0.45, 3.95, -5.0), Vector3(bmin.x + 0.45, 3.95, bmax.y - 1.2), 10)

	if bool(game.call("is_decor_unlocked", s, "lanterns")):
		var lan_y: float = 3.55 if s >= 6 else 3.15
		for lx: float in [-4.5, -1.5, 1.5, 4.5]:
			_add_hanging_fanous(matte, metal, Vector3(lx, lan_y, garland_z + 0.15))
		_add_standing_fanous_pedestal(matte, metal, Vector3(bmin.x + 0.55, front_y, bmax.y - 1.45))
		_add_standing_fanous_pedestal(matte, metal, Vector3(bmax.x - 0.55, back_y, back_z + 1.85))


# ==============================================================================
# WORLD COLLISION (dynamically matched to StageLayouts)
# ==============================================================================

func _rebuild_world_collision(layout: Dictionary) -> void:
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

	if layout.tier > 1:
		_rebuild_tier_shop_collision(wc, layout)
		return

	var bmin: Vector2 = layout["bounds_min_xz"]
	var bmax: Vector2 = layout["bounds_max_xz"]

	var wall_span_x: float = (bmax.x - bmin.x) + 4.0
	var wall_span_z: float = (bmax.y - bmin.y) + 4.0
	var mid_x: float = (bmin.x + bmax.x) * 0.5
	var mid_z: float = (bmin.y + bmax.y) * 0.5

	# Storefronts and the two runs of curb.
	var back_z_col: float = bmin.y - 0.60
	var left_x_col: float = bmin.x - 0.55
	var right_x_col: float = bmax.x + 0.55
	var front_z_col: float = bmax.y + 0.75

	_add_collider(wc, "BackWallCollider", Vector3(wall_span_x, 6.0, 1.0), Vector3(mid_x, 3.0, back_z_col))
	_add_collider(wc, "LeftWallCollider", Vector3(1.0, 6.0, wall_span_z), Vector3(left_x_col, 3.0, mid_z))
	_add_collider(wc, "RightBoundCollider", Vector3(1.0, 6.0, wall_span_z), Vector3(right_x_col, 3.0, mid_z))
	_add_collider(wc, "FrontBoundCollider", Vector3(wall_span_x, 6.0, 1.0), Vector3(mid_x, 3.0, front_z_col))

	# Keep the player on the clipped corner and within the portrait frame.
	for side: int in [-1, 1]:
		var edge := "FrameEdge%d" % side
		_add_collider(wc, edge, Vector3(0.3, 3, 18), Vector3(4.34 * side, 1.5, 4.34 * side))
		(wc.get_node(edge) as Node3D).rotation.y = -PI / 4
	_add_collider(wc, "Corner", Vector3(6, 3, 0.3), Vector3(-6, 1.5, 6))
	(wc.get_node("Corner") as Node3D).rotation.y = -PI / 4

	var cart_pos: Vector3 = layout["cart_pos"]
	var bakery_pos: Vector3 = layout["bakery_pos"]
	var taameya_pos: Vector3 = layout["taameya_pos"]
	if layout.shop_counter:
		# Extend to the facade without moving the playable front edge.
		_add_collider(wc, "CartCollider", Vector3(4.08, 2, 2.46), cart_pos + Vector3(0.57, 1, -0.30))
	else:
		_add_collider(wc, "CartCollider", Vector3(3.0, 2, 1.32), cart_pos + Vector3.UP)
	(wc.get_node("CartCollider") as Node3D).rotation.y = layout["cart_yaw"]
	_add_collider(wc, "BakeryCollider", Vector3(3.26, 1, 1.02), bakery_pos + Vector3.UP * 0.5)
	_add_collider(wc, "PanStandCollider", Vector3(2.11, 1.4, 1.72), taameya_pos + Vector3(0.11, 0.7, 0))


func _rebuild_tier_shop_collision(wc: StaticBody3D, layout: Dictionary) -> void:
	var tier: int = int(layout.get("tier", 2))
	var spec: Dictionary = StageLayoutsScript.get_tier_spec(tier)
	var half_w: float = float(spec["half_w"])
	var width: float = float(spec["width"])
	var kitchen_d: float = float(spec["kitchen_d"])
	var rd: float = float(spec["rd"])
	var zd: float = float(spec["zd"])
	var dining_d: float = float(spec["dining_d"])
	var z_front: float = float(spec["z_front"])
	var corridor_half: float = float(spec["corridor_half"])
	var door_w: float = float(spec["door_w"])
	var z_back: float = StageLayoutsScript.KITCHEN_BACK_Z
	var room_w: float = half_w - corridor_half

	# Outer shop walls (back, left, right)
	_add_collider(wc, "BackWallCollider", Vector3(width + 0.6, 3.0, 0.4), Vector3(0.0, 1.5, z_back - 0.12))
	_add_collider(wc, "LeftWallCollider", Vector3(0.4, 3.0, kitchen_d + dining_d + 0.6), Vector3(-half_w - 0.12, 1.5, (z_back + z_front) * 0.5))
	_add_collider(wc, "RightWallCollider", Vector3(0.4, 3.0, kitchen_d + dining_d + 0.6), Vector3(half_w + 0.12, 1.5, (z_back + z_front) * 0.5))

	# Front wall with 3.0m OPEN door gap (x in [-1.50, +1.50])
	var front_seg_w: float = half_w - 1.50
	_add_collider(wc, "FrontWallLeft", Vector3(front_seg_w, 2.0, 0.24), Vector3(-1.50 - front_seg_w * 0.5, 1.0, z_front))
	_add_collider(wc, "FrontWallRight", Vector3(front_seg_w, 2.0, 0.24), Vector3(1.50 + front_seg_w * 0.5, 1.0, z_front))

	# Sidewalk outer perimeter bounds (so player can walk through front door onto sidewalk)
	_add_collider(wc, "SidewalkFrontBound", Vector3(width + 2.0, 2.0, 0.5), Vector3(0.0, 1.0, z_front + 2.15))
	_add_collider(wc, "SidewalkLeftBound", Vector3(0.5, 2.0, 2.4), Vector3(-half_w - 0.45, 1.0, z_front + 1.0))
	_add_collider(wc, "SidewalkRightBound", Vector3(0.5, 2.0, 2.4), Vector3(half_w + 0.45, 1.0, z_front + 1.0))

	if layout.stage in [4, 5]:
		_add_collider(wc, "BakeryCollider", Vector3(3.91, 1.6, 2.27), Vector3(-3.50, 0.80, -3.86))
		_add_collider(wc, "PrepBench", Vector3(2.53, 1.1, 0.91), Vector3(-3.95, 0.55, -1.49))
		_add_collider(wc, "BakeryLeftJamb", Vector3(0.65, 1.8, 0.21), Vector3(-5.08, 0.90, -0.36))
		_add_collider(wc, "BakeryRightJamb", Vector3(1.62, 1.8, 0.21), Vector3(-2.61, 0.90, -0.36))
		_add_collider(wc, "BakeryReturn", Vector3(0.20, 1.75, 0.76), Vector3(-1.90, 0.87, -0.76))
		_add_collider(wc, "SpiceRack", Vector3(1.17, 1.1, 0.44), Vector3(-2.61, 0.55, -0.04))
		_add_collider(wc, "BackShelf", Vector3(1.18, 1.5, 0.85), Vector3(0, 0.75, -4.84))
		_add_collider(wc, "FulHearth", Vector3(3.84, 1.6, 1.94), Vector3(3.49, 0.8, -4.03))
		_add_collider(wc, "FryerSplash", Vector3(3.74, 0.57, 0.17), Vector3(3.51, 0.28, -2.68))
		_add_collider(wc, "PanStandCollider", Vector3(1.72, 1.2, 1.56), layout.taameya_pos + Vector3.UP * 0.48)
		if EnvTiersScript.is_room_open("egg"):
			_add_collider(wc, "EggBacksplash", Vector3(3.74, 1.16, 0.17), Vector3(3.51, 0.58, 0.26))
			_add_collider(wc, "EggBurners", Vector3(1.96, 1, 1.35), Vector3(4.35, 0.50, 1.32))
			_add_collider(wc, "EggFront", Vector3(3.74, 0.76, 0.17), Vector3(3.51, 0.38, 2.06))
		var extension: float = layout.get("counter_extension", 0.0)
		_add_collider(wc, "HandoffCounterCollider", Vector3(4.94 + extension, 1.4, 1.04), Vector3(-2.92 + extension / 2, 0.70, zd))
		if layout.stage == 5:
			for side in [-1, 1]:
				_add_collider(wc, "Basket%d" % side, Vector3(0.59, 0.63, 0.59), Vector3(side * 1.03, 0.31, -4.68))
		_add_collider(wc, "Bench", Vector3(1.65, 1, 0.50), Vector3(-3.13, 0.5, 10.68))
		_add_collider(wc, "CrateStand", Vector3(1.52, 1, 0.65), Vector3(4.45, 0.5, 10.61))
		_add_furniture_collision(wc, layout)
		return

	# Kitchen partitions between rooms (0.45m low walls)
	for div_i: int in [1, 2]:
		var pz: float = z_back + rd * float(div_i)
		_add_collider(wc, "PartLeft_%d" % div_i, Vector3(room_w, 1.6, 0.16), Vector3(-(corridor_half + room_w * 0.5), 0.8, pz))
		_add_collider(wc, "PartRight_%d" % div_i, Vector3(room_w, 1.6, 0.16), Vector3(corridor_half + room_w * 0.5, 0.8, pz))

	# Corridor inner wall piers (leave every room's doorway open!)
	for row_i: int in range(3):
		var z0: float = z_back + rd * float(row_i)
		var z1: float = z0 + rd
		var stub_len: float = maxf(0.18, (rd - door_w) * 0.5)
		for side: float in [-1.0, 1.0]:
			var tag: String = "L" if side < 0.0 else "R"
			_add_collider(wc, "CorrPier_%s%d_A" % [tag, row_i], Vector3(0.18, 1.8, stub_len), Vector3(side * corridor_half, 0.9, z0 + stub_len * 0.5))
			_add_collider(wc, "CorrPier_%s%d_B" % [tag, row_i], Vector3(0.18, 1.8, stub_len), Vector3(side * corridor_half, 0.9, z1 - stub_len * 0.5))

	# Corridor mouth: dividing walls + «تسليم أكل» counter (walk-through x in [-0.075, +corridor_half] stays OPEN!)
	_add_collider(wc, "MouthWallLeft", Vector3(room_w, 1.8, 0.18), Vector3(-(corridor_half + room_w * 0.5), 0.9, zd))
	_add_collider(wc, "MouthWallRight", Vector3(room_w, 1.8, 0.18), Vector3(corridor_half + room_w * 0.5, 0.9, zd))
	_add_collider(wc, "HandoffCounterCollider", Vector3(1.75, 1.6, 0.64), Vector3(-0.95, 0.8, zd))

	# Core station colliders inside their rooms
	var cart_pos: Vector3 = layout["cart_pos"]
	var bakery_pos: Vector3 = layout["bakery_pos"]
	var taameya_pos: Vector3 = layout["taameya_pos"]
	_add_collider(wc, "CartCollider", Vector3(2.2, 2.0, 1.0), Vector3(cart_pos.x, 1.0, cart_pos.z))
	_add_collider(wc, "BakeryCollider", Vector3(1.1, 1.5, 1.1), Vector3(bakery_pos.x, 0.75, bakery_pos.z))
	_add_collider(wc, "PanStandCollider", Vector3(1.1, 1.5, 1.1), Vector3(taameya_pos.x, 0.75, taameya_pos.z))
	_add_furniture_collision(wc, layout)

	if tier == 5:
		var vip_z: float = zd + 9.10
		for mx: float in [-3.40, 3.40]:
			_add_collider(wc, "MashrabiyaCol_%d" % int(signf(mx)), Vector3(0.18, 1.5, 1.30), Vector3(mx, 0.75, vip_z))


func _add_furniture_collision(wc: StaticBody3D, layout: Dictionary) -> void:
	# Extra station colliders (only when unlocked)
	var extra_cfg: Dictionary = layout.get("extra_stations", {})
	for kind: String in ["egg", "potato", "pickles", "platter", "delivery"]:
		if EnvTiersScript.is_room_open(kind) and extra_cfg.has(kind):
			var ed: Dictionary = extra_cfg[kind]
			if ed.has("pos") and ed["pos"] is Vector3 and not ed.get("on_counter", false):
				var ep: Vector3 = ed["pos"]
				_add_collider(wc, "ExtraCol_%s" % kind, ed.get("size", Vector3(0.95, 1.4, 0.85)), Vector3(ep.x, 0.7, ep.z))

	# Tables
	var tables: Array = layout["tables"]
	for i: int in range(tables.size()):
		var t_dict: Dictionary = tables[i]
		var tc: Vector3 = t_dict["center"]
		var is_vip: bool = bool(t_dict.get("is_vip", false))
		var t_size: Vector3 = Vector3(1.48, 1.2, 0.94) if is_vip else Vector3(1.18, 1.2, 1.18)
		_add_collider(wc, "TableCollider_%d" % i, t_size, Vector3(tc.x, 0.6, tc.z))


func _add_striped_umbrella(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, radius: float, height: float) -> void:
	metal.add_cylinder_grounded(0.035, 0.045, height, 6, C_WOOD_DARK, Transform3D(Basis.IDENTITY, origin))
	metal.add_cylinder_grounded(0.24, 0.28, 0.06, 8, C_IRON, Transform3D(Basis.IDENTITY, origin))
	var top := origin + Vector3(0.0, height, 0.0)
	var segs: int = 8
	var c_green := Color("#466E5A")
	var c_cream := Color("#E4D9C2")
	for i: int in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var p0 := top + Vector3(cos(a0) * radius, -0.34, sin(a0) * radius)
		var p1 := top + Vector3(cos(a1) * radius, -0.34, sin(a1) * radius)
		var col: Color = c_green if (i % 2 == 0) else c_cream
		matte.add_tri_double(top + Vector3(0.0, 0.08, 0.0), p1, p0, col)
		# Small valance drop along each wedge edge
		var d0 := p0 + Vector3(0.0, -0.14, 0.0)
		var d1 := p1 + Vector3(0.0, -0.14, 0.0)
		matte.add_tri_double(p0, p1, d1, col)
		matte.add_tri_double(p0, d1, d0, col)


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
		sun.light_energy = BASE_SUN_ENERGY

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
		_transform_tween.tween_property(sun, "light_energy", 1.85, 0.42) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		_transform_tween.tween_property(sun, "light_energy", BASE_SUN_ENERGY, 0.43) \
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
		for sx: float in [-0.25, 0.25]:
			_add_shuttered_window(matte, Vector3(pos.x + w * sx, pos.y + h * 0.62, pos.z + d * 0.5))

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


func _get_pave_tex(key: String, base: Color, line: Color) -> ImageTexture:
	if not _tex_cache.has(key):
		_tex_cache[key] = _make_paving_texture(base, line, 8)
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
