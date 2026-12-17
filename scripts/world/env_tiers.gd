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
	_build_kitchen_rooms_and_walls(world, root, matte, metal, glass, spec, tier, s, z_back, door_w)
	_build_corridor_mouth(world, root, matte, metal, tier, spec)
	_build_dining_hall_walls_and_rug(world, root, matte, metal, spec, tier)
	_build_sidewalk_and_exterior_props(root, matte, metal, spec, tier)
	_build_multimesh_props(root, layout, spec, tier, mat_matte, mat_metal)


# ==============================================================================
# TIER 1 / STAGE 1 («عربية الفول») — EXACT MATCH TO stage1.png
# ==============================================================================

static func build_tier_1(
	_world: Node,
	root: Node3D,
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	glass: LowPolyBuilder,
	layout: Dictionary,
	mat_matte: StandardMaterial3D,
	_mat_metal: StandardMaterial3D,
	assembly_tier: int = 0
) -> void:
	# 1. Sidewalk (x: -24..24, z: -4.0..4.2), raised curb (z = 4.2), and asphalt street (z = 4.2..16.0)
	var pave_tex: ImageTexture = _get_pave_tex("s1_sw_pave", Color("#B7A88E"), Color("#A39479"))
	_add_floor_quad(root, "Stage1Sidewalk", Vector3(0.0, -0.002, 0.10), Vector2(48.0, 8.2), pave_tex, Vector2(20.0, 4.0))

	matte.add_box_grounded(Vector3(48.0, 0.14, 0.30), Color("#C8BA9E"), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.135, 4.2)))
	matte.add_box_grounded(Vector3(48.0, 0.015, 0.28), Color("#D2C4A9"), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.010, 4.2)))
	matte.add_box_grounded(Vector3(48.0, 0.04, 11.8), Color("#6F675F"), Transform3D(Basis.IDENTITY, Vector3(0.0, -0.175, 10.1)))
	var dash_x: float = -12.0
	while dash_x <= 12.0:
		matte.add_box_grounded(Vector3(1.15, 0.012, 0.14), Color("#9C9386"), Transform3D(Basis.IDENTITY, Vector3(dash_x, -0.135, 7.6)))
		dash_x += 2.30

	# 2. Checkered tile mat (x: -3.6..3.6, z: -3.0..3.4) + 0.22m ornate border frame
	var mat_tex: ImageTexture = _get_tile_tex("s1_mat_checker", Color("#E2D5BA"), Color("#CEBE9C"), Color("#B8A684"), 8)
	_add_floor_quad(root, "Stage1TileMat", Vector3(0.0, 0.005, 0.20), Vector2(7.2, 6.4), mat_tex, Vector2(3.5, 3.1))

	var border_tex: ImageTexture = _get_border_tile_tex("s1_mat_border", Color("#406E64"), Color("#7D3B2E"), Color("#A67D46"), Color("#D8C8A8"))
	_add_floor_quad(root, "Stage1MatBorderN", Vector3(0.0, 0.006, -3.11), Vector2(7.64, 0.22), border_tex, Vector2(15.0, 1.0))
	_add_floor_quad(root, "Stage1MatBorderS", Vector3(0.0, 0.006, 3.51), Vector2(7.64, 0.22), border_tex, Vector2(15.0, 1.0))
	var west_border := MeshInstance3D.new()
	west_border.name = "Stage1MatBorderW"
	var w_plane := PlaneMesh.new()
	w_plane.size = Vector2(6.40, 0.22)
	var b_mat := StandardMaterial3D.new()
	b_mat.albedo_texture = border_tex
	b_mat.uv1_scale = Vector3(12.5, 1.0, 1.0)
	b_mat.roughness = 0.90
	b_mat.metallic = 0.0
	b_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	west_border.mesh = w_plane
	west_border.material_override = b_mat
	west_border.position = Vector3(-3.71, 0.006, 0.20)
	west_border.rotation.y = PI * 0.5
	west_border.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(west_border)
	var east_border := west_border.duplicate() as MeshInstance3D
	east_border.name = "Stage1MatBorderE"
	east_border.position = Vector3(3.71, 0.006, 0.20)
	root.add_child(east_border)

	# 3. Classic Cairo stone building facade at z = -3.5, x = -12..12, h = 12.0m
	_build_stage1_cairo_facade(root, matte, metal)

	# 4. Two dark iron street lantern posts at (-3.9, 0.0, -2.9) and (3.9, 0.0, -2.9)
	_build_stage1_lantern_posts(root, matte, metal)

	# 5. Hero wooden ful cart at (-0.9, 0.0, -1.4)
	var cart_pos: Vector3 = layout.get("cart_pos", Vector3(-0.9, 0.0, -1.4))
	_build_stage1_hero_cart(root, matte, metal, glass, cart_pos, assembly_tier)

	# 6. Green-and-white striped cafe umbrella at (1.9, 0.0, -1.9)
	_build_stage1_umbrella(matte, metal, Vector3(1.9, 0.0, -1.9), 1.0, 2.25)

	# 7. Small red Egyptian kilim carpet (1.45m x 1.05m) at (-0.9, 0.008, 1.2)
	var kilim_tex: ImageTexture = _get_rug_tex("s1_kilim", C_RUG_RED, C_RUG_OCHRE, C_RUG_TEAL, C_RUG_CREAM)
	_add_floor_quad(root, "Stage1KilimCarpet", Vector3(-0.9, 0.008, 1.2), Vector2(1.45, 1.05), kilim_tex, Vector2(1.0, 1.0))
	for fi: int in range(9):
		var fz: float = 1.2 - 0.44 + float(fi) * 0.11
		matte.add_box_grounded(Vector3(0.05, 0.004, 0.03), C_RUG_CREAM, Transform3D(Basis.IDENTITY, Vector3(-0.9 - 0.75, 0.006, fz)))
		matte.add_box_grounded(Vector3(0.05, 0.004, 0.03), C_RUG_CREAM, Transform3D(Basis.IDENTITY, Vector3(-0.9 + 0.75, 0.006, fz)))

	# 8. Two round cream cafe tables with 3 stools each & ful bowls/plates on top
	_build_stage1_tables_and_stools(matte, layout.get("tables", []))

	# 9. Wooden crate at (-3.1, 0.0, -2.2), potted plants at (3.2, 0.0, -2.4) & (-3.2, 0.0, 2.7), ginger cat at (0.9, 0.0, 0.4)
	_build_stage1_crate(matte, Vector3(-3.1, 0.0, -2.2))
	var planter_xforms: Array[Transform3D] = [
		Transform3D(Basis.IDENTITY, Vector3(3.2, 0.0, -2.4)),
		Transform3D(Basis.IDENTITY, Vector3(-3.2, 0.0, 2.7)),
	]
	_spawn_multimesh(root, "MM_Stage1Planters", _build_planter_mesh(), planter_xforms, mat_matte, true)
	_build_stage1_ginger_cat(matte, Vector3(0.9, 0.0, 0.4))


static func _build_stage1_cairo_facade(root: Node3D, matte: LowPolyBuilder, metal: LowPolyBuilder) -> void:
	var facade_w: float = 24.0
	var facade_h: float = 12.0
	var facade_d: float = 3.6
	var front_z: float = -3.5
	var center_z: float = front_z - facade_d * 0.5

	# Ashlar limestone wall + dark plinth + horizontal string courses at y = 3.3 and y = 6.1
	matte.add_box_grounded(Vector3(facade_w, facade_h, facade_d), C_STONE, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, center_z)))
	matte.add_box_grounded(Vector3(facade_w + 0.12, 0.52, facade_d + 0.08), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, center_z)))
	for sc_y: float in [3.3, 6.1]:
		matte.add_box_grounded(Vector3(facade_w + 0.14, 0.15, facade_d + 0.14), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(0.0, sc_y, center_z)))
		matte.add_box_grounded(Vector3(facade_w + 0.10, 0.07, facade_d + 0.10), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(0.0, sc_y - 0.07, center_z)))

	# Ashlar stone block texture overlay on the front face
	var stone_tex: ImageTexture = _get_stone_tex("s1_facade_stone", C_STONE, C_STONE_LIGHT, C_STONE_DARK)
	_add_vertical_quad(root, "Stage1FacadeStone", Vector3(0.0, facade_h * 0.5, front_z + 0.008), Vector2(facade_w, facade_h), 0.0, stone_tex, Vector2(8.0, 4.0))

	# Vertical pilasters
	for px: float in [-9.6, -4.8, 0.0, 4.8, 9.6]:
		matte.add_box_grounded(Vector3(0.36, facade_h, 0.12), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(px, 0.0, front_z + 0.04)))
		matte.add_box_grounded(Vector3(0.42, 0.22, 0.16), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(px, 3.08, front_z + 0.05)))
		matte.add_box_grounded(Vector3(0.42, 0.22, 0.16), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(px, 5.88, front_z + 0.05)))

	# Ground floor: 2 recessed arched windows with green shutters (sill y = 0.55)
	for wx: float in [-3.2, 3.2]:
		_add_stage1_cairo_window(matte, Vector3(wx, 0.55 + 0.65, front_z + 0.02))

	# 1st floor: full-width stone balcony (w = 8.4m, x = -0.1, y = 3.62) + wrought-iron railing
	var bal_w: float = 8.4
	var bal_x: float = -0.1
	var bal_y: float = 3.62
	var bal_d: float = 0.78
	var bal_z: float = front_z + bal_d * 0.5
	matte.add_box_grounded(Vector3(bal_w, 0.14, bal_d), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(bal_x, bal_y, bal_z)))
	matte.add_box_grounded(Vector3(bal_w + 0.06, 0.06, bal_d + 0.04), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(bal_x, bal_y + 0.10, bal_z)))
	for ci: int in range(6):
		var cx: float = lerpf(bal_x - bal_w * 0.45, bal_x + bal_w * 0.45, float(ci) / 5.0)
		matte.add_box_grounded(Vector3(0.18, 0.24, 0.58), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(cx, bal_y - 0.24, front_z + 0.28)))

	var rail_z: float = front_z + bal_d - 0.04
	metal.add_box_grounded(Vector3(bal_w, 0.05, 0.05), C_IRON, Transform3D(Basis.IDENTITY, Vector3(bal_x, bal_y + 0.74, rail_z)))
	metal.add_box_grounded(Vector3(bal_w, 0.04, 0.04), C_IRON, Transform3D(Basis.IDENTITY, Vector3(bal_x, bal_y + 0.58, rail_z)))
	metal.add_box_grounded(Vector3(bal_w, 0.04, 0.04), C_IRON, Transform3D(Basis.IDENTITY, Vector3(bal_x, bal_y + 0.16, rail_z)))
	for sd: float in [-1.0, 1.0]:
		var end_x: float = bal_x + sd * (bal_w * 0.5 - 0.03)
		metal.add_box_grounded(Vector3(0.05, 0.05, bal_d), C_IRON, Transform3D(Basis.IDENTITY, Vector3(end_x, bal_y + 0.74, bal_z)))
		metal.add_box_grounded(Vector3(0.04, 0.04, bal_d), C_IRON, Transform3D(Basis.IDENTITY, Vector3(end_x, bal_y + 0.16, bal_z)))
	var post_n: int = 24
	for p_i: int in range(post_n + 1):
		var p_x: float = lerpf(bal_x - bal_w * 0.49, bal_x + bal_w * 0.49, float(p_i) / float(post_n))
		metal.add_box_grounded(Vector3(0.03, 0.64, 0.03), C_IRON, Transform3D(Basis.IDENTITY, Vector3(p_x, bal_y + 0.12, rail_z)))
		if p_i < post_n:
			var next_px: float = lerpf(bal_x - bal_w * 0.49, bal_x + bal_w * 0.49, float(p_i + 1) / float(post_n))
			metal.add_torus(0.085, 0.015, 5, 8, TAU, C_IRON, Transform3D(Basis.IDENTITY, Vector3((p_x + next_px) * 0.5, bal_y + 0.40, rail_z)))

	# 1st floor (sill y = 3.9) & 2nd floor (sill y = 6.7): 4 arched windows with green shutters
	for row_y: float in [3.9 + 0.65, 6.7 + 0.65]:
		for wx: float in [-3.6, -1.2, 1.2, 3.6]:
			_add_stage1_cairo_window(matte, Vector3(wx, row_y, front_z + 0.02))


static func _add_stage1_cairo_window(matte: LowPolyBuilder, pos: Vector3) -> void:
	var arch_y: float = 0.46
	var arch_r: float = 0.44
	# Stone sill, recessed jambs, arched surround & keystone
	matte.add_box_centered(Vector3(1.18, 0.11, 0.15), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.66, 0.04)))
	matte.add_box_centered(Vector3(0.12, 1.08, 0.10), C_STONE_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(-0.50, -0.09, 0.02)))
	matte.add_box_centered(Vector3(0.12, 1.08, 0.10), C_STONE_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.50, -0.09, 0.02)))
	matte.add_torus(arch_r + 0.06, 0.065, 8, 14, PI, C_STONE_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, arch_y, 0.02)))
	matte.add_box_centered(Vector3(0.15, 0.19, 0.12), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, arch_y + arch_r + 0.06, 0.04)))

	# Dark recessed glass pane (rectangular + upper arch)
	var win_dark := Color("#1D2426")
	matte.add_box_centered(Vector3(0.88, 1.06, 0.04), win_dark, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.08, 0.03)))
	matte.add_cylinder_centered(arch_r, arch_r, 0.04, 14, win_dark, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pos + Vector3(0.0, arch_y, 0.03)))

	# Cream mullions
	matte.add_box_centered(Vector3(0.04, 1.44, 0.05), C_AWN_CREAM, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.10, 0.045)))
	matte.add_box_centered(Vector3(0.88, 0.04, 0.05), C_AWN_CREAM, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.44, 0.045)))
	matte.add_box_centered(Vector3(0.88, 0.036, 0.05), C_AWN_CREAM, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.08, 0.045)))

	# Open louvered green shutters (#4D6B57) flanking the window
	for sd: float in [-1.0, 1.0]:
		var sx: float = sd * 0.67
		matte.add_box_centered(Vector3(0.05, 1.18, 0.07), C_SHUTTER, Transform3D(Basis.IDENTITY, pos + Vector3(sx - 0.14, -0.03, 0.06)))
		matte.add_box_centered(Vector3(0.05, 1.18, 0.07), C_SHUTTER, Transform3D(Basis.IDENTITY, pos + Vector3(sx + 0.14, -0.03, 0.06)))
		matte.add_box_centered(Vector3(0.33, 0.06, 0.07), C_SHUTTER, Transform3D(Basis.IDENTITY, pos + Vector3(sx, 0.53, 0.06)))
		matte.add_box_centered(Vector3(0.33, 0.06, 0.07), C_SHUTTER, Transform3D(Basis.IDENTITY, pos + Vector3(sx, -0.59, 0.06)))
		for sl_i: int in range(7):
			var sy: float = lerpf(-0.45, 0.41, float(sl_i) / 6.0)
			matte.add_box_centered(Vector3(0.25, 0.036, 0.05), C_SHUTTER, Transform3D(Basis(Vector3.RIGHT, 0.35), pos + Vector3(sx, sy, 0.06)))


static func _build_stage1_lantern_posts(root: Node3D, _matte: LowPolyBuilder, metal: LowPolyBuilder) -> void:
	var posts: Array[Vector3] = [Vector3(-3.9, 0.0, -2.9), Vector3(3.9, 0.0, -2.9)]
	var glass_xforms: Array[Transform3D] = []
	var halo_xforms: Array[Transform3D] = []
	for lp: Vector3 in posts:
		metal.add_cylinder_grounded(0.11, 0.15, 0.16, 8, C_IRON, Transform3D(Basis.IDENTITY, lp))
		metal.add_cylinder_grounded(0.045, 0.065, 1.48, 8, C_IRON, Transform3D(Basis.IDENTITY, lp + Vector3(0.0, 0.16, 0.0)))
		metal.add_box_centered(Vector3(0.22, 0.045, 0.22), C_IRON, Transform3D(Basis.IDENTITY, lp + Vector3(0.0, 1.66, 0.0)))
		metal.add_cone_centered(0.14, 0.12, 6, C_IRON, Transform3D(Basis.IDENTITY, lp + Vector3(0.0, 1.92, 0.0)))
		for ci: int in range(4):
			var ang: float = float(ci) * PI * 0.5 + PI * 0.25
			metal.add_box_centered(Vector3(0.02, 0.20, 0.02), C_IRON, Transform3D(Basis.IDENTITY, lp + Vector3(cos(ang) * 0.075, 1.77, sin(ang) * 0.075)))
		glass_xforms.append(Transform3D(Basis.IDENTITY, lp + Vector3(0.0, 1.77, 0.0)))
		halo_xforms.append(Transform3D(Basis.IDENTITY, lp + Vector3(0.0, 1.77, 0.0)))

	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = C_LANTERN_GLOW
	glass_mat.emission_enabled = true
	glass_mat.emission = C_LANTERN_GLOW
	glass_mat.emission_energy_multiplier = 1.65
	glass_mat.roughness = 0.3
	_spawn_multimesh(root, "MM_Stage1LanternGlass", _build_lantern_glass_mesh(), glass_xforms, glass_mat, false)

	var halo_quad := QuadMesh.new()
	halo_quad.size = Vector2(0.82, 0.82)
	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_texture = _get_halo_tex()
	halo_mat.albedo_color = Color(1.0, 0.84, 0.50, 0.38)
	halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_spawn_multimesh(root, "MM_Stage1LanternHalos", halo_quad, halo_xforms, halo_mat, false)


static func _build_stage1_hero_cart(
	root: Node3D,
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	glass: LowPolyBuilder,
	origin: Vector3,
	tier: int
) -> void:
	var xf := Transform3D(Basis.IDENTITY, origin)
	var oxblood := Color("#7E2E26")
	var walnut := Color("#5A3624")
	var cream := Color("#E3D5B6")
	var w_body: float = 1.84
	var h_body: float = 0.98
	var d_body: float = 0.94

	# Wooden/oxblood cart body raised slightly on underside chassis (wheels support it)
	matte.add_box_grounded(Vector3(w_body, h_body - 0.14, d_body), oxblood, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.14, 0.0)))
	# Dark walnut frame posts, bottom rail, and counter tabletop (y = 1.05)
	for sx: float in [-w_body * 0.5 + 0.04, 0.0, w_body * 0.5 - 0.04]:
		matte.add_box_grounded(Vector3(0.08, h_body - 0.10, d_body + 0.03), walnut, xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.12, 0.0)))
	matte.add_box_grounded(Vector3(w_body + 0.04, 0.08, d_body + 0.04), walnut, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)))
	matte.add_box_grounded(Vector3(w_body + 0.12, 0.07, d_body + 0.12), walnut, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.98, 0.0)))

	# Brass rail along the front and sides of the countertop
	metal.add_box_centered(Vector3(w_body + 0.12, 0.032, 0.032), C_BRASS, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 1.12, d_body * 0.5 + 0.06)))
	for sd: float in [-1.0, 1.0]:
		metal.add_box_centered(Vector3(0.032, 0.032, d_body + 0.10), C_BRASS, xf * Transform3D(Basis.IDENTITY, Vector3(sd * (w_body * 0.5 + 0.05), 1.12, 0.0)))
		metal.add_cylinder_grounded(0.02, 0.02, 0.08, 6, C_BRASS, xf * Transform3D(Basis.IDENTITY, Vector3(sd * (w_body * 0.5 + 0.05), 1.05, d_body * 0.5 + 0.05)))
		metal.add_cylinder_grounded(0.02, 0.02, 0.08, 6, C_BRASS, xf * Transform3D(Basis.IDENTITY, Vector3(sd * (w_body * 0.5 + 0.05), 1.05, -d_body * 0.5 - 0.04)))

	# Cream front sign panel («فول وطعمية»)
	_add_sign_plaque(root, matte, matte, origin + Vector3(0.0, 0.56, d_body * 0.5 + 0.03), Vector2(1.16, 0.30), "فول وطعمية", "", 54, 0, C_SIGN_CREAM, C_WOOD_DARK, Color("#2A211B"))

	# Glass display case on front-right of cart top with taameya patties inside
	var case_pos := Vector3(0.32, 1.05, 0.22)
	glass.add_box_grounded(Vector3(0.66, 0.32, 0.34), Color(0.84, 0.90, 0.90, 0.32), xf * Transform3D(Basis.IDENTITY, case_pos))
	metal.add_box_centered(Vector3(0.68, 0.03, 0.36), C_BRASS, xf * Transform3D(Basis.IDENTITY, case_pos + Vector3(0.0, 0.32, 0.0)))
	for ti: int in range(3):
		matte.add_cylinder_grounded(0.06, 0.065, 0.045, 7, Color("#6B7A2E"), xf * Transform3D(Basis.IDENTITY, case_pos + Vector3(-0.18 + float(ti) * 0.18, 0.02, 0.0)))

	# Copper ful pot (قدرة #A8673C) & bread basket on cart top
	_add_copper_qidra(metal, matte, origin + Vector3(-0.66, 1.05, -0.22), 1.15, C_COPPER)
	matte.add_cylinder_grounded(0.18, 0.14, 0.12, 8, C_WOOD_LIGHT, xf * Transform3D(Basis.IDENTITY, Vector3(0.64, 1.05, -0.24)))
	for bi: int in range(3):
		matte.add_cylinder_grounded(0.10, 0.10, 0.035, 8, C_BREAD, xf * Transform3D(Basis.IDENTITY, Vector3(0.64 + (float(bi) - 1.0) * 0.04, 1.16 + float(bi) * 0.03, -0.24)))

	# 4 brass canopy posts rising to pitched red-and-white striped awning (#7E3A30 / #E3D5B6)
	for sx: float in [-w_body * 0.46, w_body * 0.46]:
		for sz: float in [-d_body * 0.42, d_body * 0.42]:
			metal.add_cylinder_grounded(0.026, 0.03, 1.05, 8, C_BRASS, xf * Transform3D(Basis.IDENTITY, Vector3(sx, 1.05, sz)))

	var awn_w: float = w_body + 0.22
	var stripes: int = 7
	var sw: float = awn_w / float(stripes)
	var awn_tilt := Basis(Vector3.RIGHT, 0.22)
	var awn_origin := origin + Vector3(0.0, 2.20, 0.0)
	for i: int in range(stripes):
		var sx: float = -awn_w * 0.5 + sw * (float(i) + 0.5)
		var scol: Color = oxblood if (i % 2 == 0) else cream
		matte.add_box_centered(Vector3(sw + 0.004, 0.055, d_body + 0.36), scol, Transform3D(awn_tilt, awn_origin + Vector3(sx, 0.0, 0.04)))
		# Front valance drop
		matte.add_box_centered(Vector3(sw + 0.004, 0.15, 0.04), scol, Transform3D(Basis.IDENTITY, awn_origin + Vector3(sx, -0.18, (d_body + 0.36) * 0.5 + 0.02)))

	# Dark green top sign (#2F4F45) with Arabic label «عم حسن»
	_add_sign_plaque(root, matte, metal if tier >= 1 else matte, awn_origin + Vector3(0.0, 0.05, (d_body + 0.36) * 0.5 + 0.06), Vector2(1.18, 0.28), "عم حسن", "", 54, 0, C_SIGN_GREEN, C_BRASS if tier >= 1 else C_SIGN_CREAM, C_HANDOFF_TXT)

	# Wooden spoked wheels with brass hubs on left & right sides (x = ±(w_body*0.5 + 0.06))
	var wheel_r: float = 0.38
	var wheel_y: float = wheel_r
	var wheel_x_basis := Basis(Vector3.BACK, PI * 0.5)
	for sd: float in [-1.0, 1.0]:
		var wx: float = sd * (w_body * 0.5 + 0.05)
		var wpos := Vector3(wx, wheel_y, 0.04)
		# Outer brass/iron tire + wood rim
		metal.add_torus(wheel_r, 0.032, 8, 16, TAU, C_WOOD_DARK, xf * Transform3D(wheel_x_basis, wpos))
		metal.add_torus(wheel_r + 0.025, 0.015, 6, 16, TAU, C_IRON, xf * Transform3D(wheel_x_basis, wpos))
		# Brass hub
		metal.add_cylinder_centered(0.08, 0.08, 0.10, 10, C_BRASS, xf * Transform3D(wheel_x_basis, wpos))
		# 8 wooden spokes
		for sp_i: int in range(4):
			var sp_rot := Basis(Vector3.RIGHT, float(sp_i) * PI / 4.0)
			matte.add_box_centered(Vector3(0.03, wheel_r * 1.92, 0.03), C_WOOD, xf * Transform3D(sp_rot, wpos))
		# Wooden push handles extending from sides
		matte.add_box_centered(Vector3(0.32, 0.05, 0.05), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(sd * (w_body * 0.5 + 0.14), 0.90, -0.20)))
		matte.add_cylinder_centered(0.032, 0.032, 0.16, 6, C_WOOD, xf * Transform3D(wheel_x_basis, Vector3(sd * (w_body * 0.5 + 0.28), 0.90, -0.20)))


static func _build_stage1_umbrella(matte: LowPolyBuilder, metal: LowPolyBuilder, origin: Vector3, radius: float, height: float) -> void:
	metal.add_cylinder_grounded(0.22, 0.26, 0.06, 8, C_IRON, Transform3D(Basis.IDENTITY, origin))
	matte.add_cylinder_grounded(0.038, 0.045, height, 8, C_WOOD_DARK, Transform3D(Basis.IDENTITY, origin))
	metal.add_sphere(0.05, 6, 4, C_BRASS, Vector3.ONE, Transform3D(Basis.IDENTITY, origin + Vector3(0.0, height + 0.08, 0.0)))
	var top := origin + Vector3(0.0, height, 0.0)
	var segs: int = 8
	for i: int in range(segs):
		var a0: float = TAU * float(i) / float(segs)
		var a1: float = TAU * float(i + 1) / float(segs)
		var p0 := top + Vector3(cos(a0) * radius, -0.28, sin(a0) * radius)
		var p1 := top + Vector3(cos(a1) * radius, -0.28, sin(a1) * radius)
		var col: Color = C_AWN_GREEN if (i % 2 == 0) else C_AWN_CREAM
		matte.add_tri_double(top + Vector3(0.0, 0.06, 0.0), p1, p0, col)
		var d0 := p0 + Vector3(0.0, -0.11, 0.0)
		var d1 := p1 + Vector3(0.0, -0.11, 0.0)
		matte.add_tri_double(p0, p1, d1, col)
		matte.add_tri_double(p0, d1, d0, col)


static func _build_stage1_tables_and_stools(matte: LowPolyBuilder, tables: Array) -> void:
	for t_var in tables:
		if not (t_var is Dictionary):
			continue
		var t: Dictionary = t_var
		var c: Vector3 = t["center"]
		var t_col: Color = t.get("color", C_MARBLE)
		# Round cream cafe tabletop + dark pedestal base + ful bowls & plates on top
		matte.add_cylinder_grounded(0.48, 0.48, 0.05, 14, t_col, Transform3D(Basis.IDENTITY, c + Vector3(0.0, 0.65, 0.0)))
		matte.add_cylinder_grounded(0.055, 0.07, 0.65, 8, C_IRON, Transform3D(Basis.IDENTITY, c))
		matte.add_cylinder_grounded(0.24, 0.28, 0.05, 10, C_IRON, Transform3D(Basis.IDENTITY, c))

		# Ful bowl, flatbread & side plate on tabletop
		matte.add_cylinder_grounded(0.12, 0.09, 0.03, 10, C_BOWL, Transform3D(Basis.IDENTITY, c + Vector3(-0.10, 0.70, 0.04)))
		matte.add_cylinder_grounded(0.085, 0.07, 0.035, 10, C_FUL_BROWN, Transform3D(Basis.IDENTITY, c + Vector3(-0.10, 0.715, 0.04)))
		matte.add_cylinder_grounded(0.10, 0.10, 0.025, 10, C_BREAD, Transform3D(Basis.IDENTITY, c + Vector3(0.12, 0.70, -0.05)))
		matte.add_cylinder_grounded(0.07, 0.055, 0.025, 8, C_BOWL, Transform3D(Basis.IDENTITY, c + Vector3(-0.08, 0.70, -0.14)))

		var stools: Array = t.get("stools", [])
		var scols: Array = t.get("stool_colors", [])
		for k: int in range(stools.size()):
			var spos: Vector3 = stools[k]
			var scol: Color = scols[k] if k < scols.size() else C_STOOL_RED
			matte.add_cylinder_grounded(0.17, 0.155, 0.05, 10, scol, Transform3D(Basis.IDENTITY, spos + Vector3(0.0, 0.36, 0.0)))
			matte.add_cylinder_grounded(0.155, 0.155, 0.025, 10, C_WOOD, Transform3D(Basis.IDENTITY, spos + Vector3(0.0, 0.335, 0.0)))
			for lx: float in [-0.08, 0.08]:
				for lz: float in [-0.08, 0.08]:
					matte.add_cylinder_grounded(0.02, 0.024, 0.34, 6, C_WOOD_DARK, Transform3D(Basis.IDENTITY, spos + Vector3(lx, 0.0, lz)))


static func _build_stage1_crate(matte: LowPolyBuilder, origin: Vector3) -> void:
	var xf := Transform3D(Basis(Vector3.UP, 0.08), origin)
	matte.add_box_grounded(Vector3(0.56, 0.04, 0.40), C_WOOD_DARK, xf)
	for sz: float in [-0.18, 0.18]:
		matte.add_box_grounded(Vector3(0.56, 0.24, 0.04), C_WOOD, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, sz)))
	for sx: float in [-0.26, 0.26]:
		matte.add_box_grounded(Vector3(0.04, 0.24, 0.40), C_WOOD, xf * Transform3D(Basis.IDENTITY, Vector3(sx, 0.04, 0.0)))
	for cx: float in [-0.25, 0.25]:
		for cz: float in [-0.17, 0.17]:
			matte.add_box_grounded(Vector3(0.05, 0.28, 0.05), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(cx, 0.0, cz)))


static func _build_stage1_ginger_cat(matte: LowPolyBuilder, origin: Vector3) -> void:
	var ginger := Color("#B98A5A")
	var ginger_dark := Color("#8C5E35")
	var cream := Color("#E2C69E")
	var xf := Transform3D(Basis(Vector3.UP, -0.45), origin)
	# Sitting body & chest
	matte.add_cylinder_grounded(0.095, 0.125, 0.24, 8, ginger, xf)
	matte.add_sphere(0.075, 6, 4, cream, Vector3(0.9, 1.1, 0.7), xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.11, 0.075)))
	# Head + ears + snout
	matte.add_sphere(0.09, 8, 6, ginger, Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.29, 0.04)))
	for sd: float in [-1.0, 1.0]:
		matte.add_cone_centered(0.036, 0.07, 4, ginger_dark, xf * Transform3D(Basis(Vector3.BACK, sd * 0.25), Vector3(sd * 0.055, 0.37, 0.04)))
		matte.add_box_centered(Vector3(0.018, 0.018, 0.015), C_IRON, xf * Transform3D(Basis.IDENTITY, Vector3(sd * 0.034, 0.30, 0.122)))
	matte.add_sphere(0.018, 4, 3, Color("#C47B6A"), Vector3.ONE, xf * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.275, 0.128)))
	# Front paws & curled tail
	for sd: float in [-1.0, 1.0]:
		matte.add_cylinder_grounded(0.024, 0.026, 0.10, 6, cream, xf * Transform3D(Basis.IDENTITY, Vector3(sd * 0.04, 0.0, 0.10)))
	matte.add_torus(0.11, 0.024, 5, 8, PI * 1.15, ginger_dark, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.04, 0.025, -0.04)))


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

	# Main limestone block + molded cornice + dentils + string courses + rusticated plinth
	matte.add_box_grounded(Vector3(facade_w, facade_h, facade_d), C_STONE, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, fz_center)))
	matte.add_box_grounded(Vector3(facade_w + 0.14, 0.55, facade_d + 0.14), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, fz_center)))
	matte.add_box_grounded(Vector3(facade_w + 0.22, 0.22, facade_d + 0.22), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(0.0, facade_h, fz_center)))
	matte.add_box_grounded(Vector3(facade_w + 0.14, 0.14, facade_d + 0.14), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(0.0, 3.85, fz_center)))
	matte.add_box_grounded(Vector3(facade_w + 0.14, 0.14, facade_d + 0.14), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(0.0, 6.20, fz_center)))

	# Cornice dentils along top molding
	var dentil_n: int = int(round(facade_w / 0.45))
	for di: int in range(dentil_n + 1):
		var dx: float = lerpf(-facade_w * 0.48, facade_w * 0.48, float(di) / float(dentil_n))
		matte.add_box_grounded(Vector3(0.16, 0.12, 0.14), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(dx, facade_h - 0.12, front_face_z + 0.06)))

	# Subtle stone wall texture overlay on the front face
	var stone_tex: ImageTexture = _get_stone_tex("facade_stone", C_STONE, C_STONE_LIGHT, C_STONE_DARK)
	_add_vertical_quad(root, "FacadeStoneTex", Vector3(0.0, facade_h * 0.5, front_face_z + 0.008), Vector2(facade_w, facade_h), 0.0, stone_tex, Vector2(facade_w / 3.0, facade_h / 3.0))

	# Vertical stone pilasters with molded bases & capitals
	var pilaster_count: int = 4 if tier <= 3 else 5
	for i: int in range(pilaster_count):
		var t: float = float(i) / float(pilaster_count - 1)
		var px: float = lerpf(-facade_w * 0.46, facade_w * 0.46, t)
		matte.add_box_grounded(Vector3(0.30, facade_h, 0.12), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(px, 0.0, front_face_z + 0.04)))
		matte.add_box_grounded(Vector3(0.38, 0.28, 0.18), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(px, 3.62, front_face_z + 0.05)))
		matte.add_box_grounded(Vector3(0.38, 0.24, 0.18), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(px, 5.96, front_face_z + 0.05)))

	# Upper shuttered arched windows (2 rows x cols)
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

	# Ground-floor flanking arched shuttered windows outside kitchen width
	for side_s: float in [-1.0, 1.0]:
		_add_facade_window(matte, Vector3(side_s * (half_w + 0.72), 2.15, front_face_z + 0.02))

	# Khedivial iron balcony across the 2nd floor (with stone brackets & scroll rings)
	var bal_w: float = width + 0.6
	var bal_y: float = 3.92
	var bal_z: float = front_face_z + 0.36
	matte.add_box_grounded(Vector3(bal_w, 0.14, 0.78), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(0.0, bal_y, bal_z)))
	matte.add_box_grounded(Vector3(bal_w + 0.06, 0.06, 0.82), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, Vector3(0.0, bal_y + 0.10, bal_z)))
	var corbel_n: int = maxi(4, int(round(bal_w / 1.8)))
	for ci: int in range(corbel_n + 1):
		var cx: float = lerpf(-bal_w * 0.45, bal_w * 0.45, float(ci) / float(corbel_n))
		matte.add_box_grounded(Vector3(0.18, 0.24, 0.56), C_STONE_DARK, Transform3D(Basis.IDENTITY, Vector3(cx, bal_y - 0.24, front_face_z + 0.26)))
	metal.add_box_grounded(Vector3(bal_w, 0.055, 0.055), C_IRON, Transform3D(Basis.IDENTITY, Vector3(0.0, bal_y + 0.76, front_face_z + 0.71)))
	metal.add_box_grounded(Vector3(bal_w, 0.04, 0.04), C_IRON, Transform3D(Basis.IDENTITY, Vector3(0.0, bal_y + 0.60, front_face_z + 0.71)))
	metal.add_box_grounded(Vector3(bal_w, 0.04, 0.04), C_IRON, Transform3D(Basis.IDENTITY, Vector3(0.0, bal_y + 0.16, front_face_z + 0.71)))
	var post_n: int = int(round(bal_w / 0.34))
	for p_i: int in range(post_n + 1):
		var px: float = lerpf(-bal_w * 0.49, bal_w * 0.49, float(p_i) / float(post_n))
		metal.add_box_grounded(Vector3(0.032, 0.66, 0.032), C_IRON, Transform3D(Basis.IDENTITY, Vector3(px, bal_y + 0.12, front_face_z + 0.71)))
		if p_i < post_n:
			var next_px: float = lerpf(-bal_w * 0.49, bal_w * 0.49, float(p_i + 1) / float(post_n))
			metal.add_torus(0.09, 0.016, 6, 8, TAU, C_IRON, Transform3D(Basis.IDENTITY, Vector3((px + next_px) * 0.5, bal_y + 0.42, front_face_z + 0.71)))

	# Striped awning above the kitchen (#466E5A / #E4D9C2) with scalloped valance & iron brackets
	var awn_w: float = width - 0.10
	var stripe_w: float = 0.36
	var stripe_count: int = maxi(14, int(round(awn_w / stripe_w)))
	var actual_sw: float = awn_w / float(stripe_count)
	var awn_tilt := Basis(Vector3.RIGHT, 0.28)
	var awn_y: float = 3.16
	var awn_z: float = front_face_z + 0.68
	for i: int in range(stripe_count):
		var sx: float = -awn_w * 0.5 + actual_sw * (float(i) + 0.5)
		var scol: Color = C_AWN_GREEN if (i % 2 == 0) else C_AWN_CREAM
		matte.add_box_centered(Vector3(actual_sw + 0.005, 0.065, 1.42), scol, Transform3D(awn_tilt, Vector3(sx, awn_y, awn_z)))
		# Scallop fringe tabs along front edge
		var edge_y: float = awn_y - 0.19
		var edge_z: float = front_face_z + 1.36
		matte.add_box_centered(Vector3(actual_sw + 0.004, 0.14, 0.045), scol, Transform3D(Basis.IDENTITY, Vector3(sx, edge_y - 0.06, edge_z)))
		matte.add_cylinder_centered(actual_sw * 0.48, actual_sw * 0.48, 0.045, 6, scol, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx, edge_y - 0.13, edge_z)))

	# Support iron awning arms
	for arm_i: int in range(4):
		var ax: float = lerpf(-awn_w * 0.42, awn_w * 0.42, float(arm_i) / 3.0)
		metal.add_tube_quadratic(
			Vector3(ax, 2.55, front_face_z + 0.04),
			Vector3(ax, 2.86, front_face_z + 0.68),
			Vector3(ax, awn_y - 0.18, front_face_z + 1.32),
			5, 0.025, 6, C_IRON
		)

	# Tier 4 & 5 awning gold fringe + sign brass frame
	if tier >= 4:
		metal.add_box_centered(Vector3(awn_w + 0.04, 0.05, 0.05), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.0, awn_y - 0.31, front_face_z + 1.38)))

	# Main shop sign («ملك الفول» / «مطعم ملك الفول») mounted clearly on the front edge of the awning
	var sign_w: float = minf(4.4, width * 0.48)
	var sign_h: float = 0.94
	var sign_pos := Vector3(0.0, 3.18, front_face_z + 1.44)
	var frame_col: Color = C_BRASS if tier >= 4 else C_SIGN_CREAM
	var title_txt: String = str(layout.get("sign_street", "ملك الفول"))
	var sub_txt: String = str(layout.get("sign_sub", "فول · طعمية · عيش"))
	_add_sign_plaque(root, matte, metal if tier >= 4 else matte, sign_pos, Vector2(sign_w, sign_h), title_txt, sub_txt, 118, 44, C_SIGN_GREEN, frame_col, C_HANDOFF_TXT)


static func _add_facade_window(matte: LowPolyBuilder, pos: Vector3) -> void:
	var arch_y: float = 0.42
	var arch_r: float = 0.38
	# Stone sill & side jambs + arched lintel surround
	matte.add_box_centered(Vector3(1.06, 0.10, 0.14), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.62, 0.03)))
	matte.add_box_centered(Vector3(0.11, 1.00, 0.09), C_STONE_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(-0.43, -0.08, 0.01)))
	matte.add_box_centered(Vector3(0.11, 1.00, 0.09), C_STONE_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.43, -0.08, 0.01)))
	# Stone arch surround & arched fanlight with higher segment detail
	matte.add_torus(arch_r + 0.05, 0.06, 8, 14, PI, C_STONE_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, arch_y, 0.02)))
	matte.add_box_centered(Vector3(0.14, 0.18, 0.12), C_STONE_LIGHT, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, arch_y + arch_r + 0.05, 0.04)))

	# Dark glass pane (rectangular lower + arched upper fanlight)
	matte.add_box_centered(Vector3(0.76, 0.98, 0.04), C_WIN_PANE, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.07, 0.03)))
	matte.add_cylinder_centered(arch_r, arch_r, 0.04, 14, C_WIN_PANE, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), pos + Vector3(0.0, arch_y, 0.03)))

	# Cream muntins (vertical, horizontal & radial fanlight spokes)
	matte.add_box_centered(Vector3(0.038, 1.32, 0.05), C_AWN_CREAM, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.08, 0.045)))
	matte.add_box_centered(Vector3(0.76, 0.04, 0.05), C_AWN_CREAM, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.42, 0.045)))
	matte.add_box_centered(Vector3(0.76, 0.035, 0.05), C_AWN_CREAM, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.06, 0.045)))
	for spoke_a: float in [-0.65, 0.65]:
		var s_rot := Basis(Vector3.FORWARD, spoke_a)
		matte.add_box_centered(Vector3(0.03, arch_r, 0.05), C_AWN_CREAM, Transform3D(s_rot, pos + Vector3(sin(spoke_a) * arch_r * 0.48, arch_y + cos(spoke_a) * arch_r * 0.48, 0.045)))

	# Louvered green shutters on both sides
	for sd: float in [-1.0, 1.0]:
		var sx: float = sd * 0.58
		matte.add_box_centered(Vector3(0.05, 1.12, 0.07), C_SHUTTER, Transform3D(Basis.IDENTITY, pos + Vector3(sx - 0.13, -0.02, 0.06)))
		matte.add_box_centered(Vector3(0.05, 1.12, 0.07), C_SHUTTER, Transform3D(Basis.IDENTITY, pos + Vector3(sx + 0.13, -0.02, 0.06)))
		matte.add_box_centered(Vector3(0.31, 0.06, 0.07), C_SHUTTER, Transform3D(Basis.IDENTITY, pos + Vector3(sx, 0.51, 0.06)))
		matte.add_box_centered(Vector3(0.31, 0.06, 0.07), C_SHUTTER, Transform3D(Basis.IDENTITY, pos + Vector3(sx, -0.55, 0.06)))
		for sl_i: int in range(7):
			var sy: float = lerpf(-0.42, 0.38, float(sl_i) / 6.0)
			matte.add_box_centered(Vector3(0.24, 0.036, 0.05), C_SHUTTER, Transform3D(Basis(Vector3.RIGHT, 0.35), pos + Vector3(sx, sy, 0.06)))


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

	# Kitchen central corridor floor (warm cream patterned cement tile)
	var corr_tex: ImageTexture = _get_tile_tex("corr_tile_v2", C_TILE_CREAM, Color("#D6C6A4"), C_GROUT, 8)
	_add_floor_quad(root, "CorridorFloor", Vector3(0.0, 0.002, z_back + kitchen_d * 0.5), Vector2(corridor_w, kitchen_d), corr_tex, Vector2(corridor_w * 0.85, kitchen_d * 0.85))

	# 6 room floors (Open = patterned station cement tiles; Locked = dark grey patterned tiles)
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
			tex = _get_dining_tile_tex("rm_p_%s" % st_id, col_b, col_a, C_GROUT, col_a.darkened(0.18))
		else:
			tex = _get_dining_tile_tex("rm_locked_p", C_LOCK_FLOOR, C_LOCK_FLOOR_ALT, Color("#3B3D3F"), Color("#434548"))
		_add_floor_quad(root, "RoomFloor_%s" % st_id, Vector3(rx, 0.002, rz), Vector2(room_w, rd), tex, Vector2(room_w * 1.1, rd * 1.1))

	# Dining hall floor + geometric patterned perimeter border
	var dining_center_z: float = zd + dining_d * 0.5
	var border_w: float = 0.34
	if tier >= 5:
		var marble_tex: ImageTexture = _get_marble_tex("t5_marble_v2", Color("#EAE4D8"), C_MARBLE_VEIN, C_BRASS)
		_add_floor_quad(root, "DiningFloor", Vector3(0.0, 0.002, dining_center_z), Vector2(width, dining_d), marble_tex, Vector2(width * 0.38, dining_d * 0.38))
		var b_tex5: ImageTexture = _get_border_tile_tex("border_t5", C_TEAL_VIP, C_GOLD, C_CRIMSON, C_MARBLE)
		_add_floor_quad(root, "DiningBorderN", Vector3(0.0, 0.004, zd + border_w * 0.5 + 0.08), Vector2(width - 0.16, border_w), b_tex5, Vector2((width - 0.16) * 2.2, 1.0))
		_add_floor_quad(root, "DiningBorderS", Vector3(0.0, 0.004, z_front - border_w * 0.5 - 0.08), Vector2(width - 0.16, border_w), b_tex5, Vector2((width - 0.16) * 2.2, 1.0))
		_add_floor_quad(root, "DiningBorderW", Vector3(-half_w + border_w * 0.5 + 0.08, 0.004, dining_center_z), Vector2(border_w, dining_d - 0.16), b_tex5, Vector2(1.0, (dining_d - 0.16) * 2.2))
		_add_floor_quad(root, "DiningBorderE", Vector3(half_w - border_w * 0.5 - 0.08, 0.004, dining_center_z), Vector2(border_w, dining_d - 0.16), b_tex5, Vector2(1.0, (dining_d - 0.16) * 2.2))
		# Brass inlay lines inside marble floor
		matte.add_box_grounded(Vector3(width - 1.0, 0.006, 0.045), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.001, zd + 0.54)))
		matte.add_box_grounded(Vector3(width - 1.0, 0.006, 0.045), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.001, z_front - 0.54)))
	else:
		var din_tex: ImageTexture = _get_dining_tile_tex("din_rosette", Color("#E4D8BF"), Color("#CDBB99"), C_GROUT, C_TILE_TEAL)
		_add_floor_quad(root, "DiningFloor", Vector3(0.0, 0.002, dining_center_z), Vector2(width, dining_d), din_tex, Vector2(width * 1.15, dining_d * 1.15))
		var b_tex: ImageTexture = _get_border_tile_tex("border_std", C_RUG_TEAL, C_RUG_OCHRE, C_RUG_RED, C_TILE_CREAM)
		_add_floor_quad(root, "DiningBorderN", Vector3(0.0, 0.004, zd + border_w * 0.5 + 0.08), Vector2(width - 0.16, border_w), b_tex, Vector2((width - 0.16) * 2.0, 1.0))
		_add_floor_quad(root, "DiningBorderS", Vector3(0.0, 0.004, z_front - border_w * 0.5 - 0.08), Vector2(width - 0.16, border_w), b_tex, Vector2((width - 0.16) * 2.0, 1.0))
		_add_floor_quad(root, "DiningBorderW", Vector3(-half_w + border_w * 0.5 + 0.08, 0.004, dining_center_z), Vector2(border_w, dining_d - 0.16), b_tex, Vector2(1.0, (dining_d - 0.16) * 2.0))
		_add_floor_quad(root, "DiningBorderE", Vector3(half_w - border_w * 0.5 - 0.08, 0.004, dining_center_z), Vector2(border_w, dining_d - 0.16), b_tex, Vector2(1.0, (dining_d - 0.16) * 2.0))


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
	stage_num: int,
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
	_low_wall_x(matte, Vector3(0.0, 0.0, z_back), width + WALL_THICK, OUTER_KITCHEN_H, WALL_THICK, C_TILE_CREAM, C_STONE_LIGHT, trim_col)
	_low_wall_z(matte, Vector3(-half_w, 0.0, z_back + kitchen_d * 0.5), kitchen_d, OUTER_KITCHEN_H, WALL_THICK, C_TILE_CREAM, C_STONE_LIGHT, trim_col)
	_low_wall_z(matte, Vector3(half_w, 0.0, z_back + kitchen_d * 0.5), kitchen_d, OUTER_KITCHEN_H, WALL_THICK, C_TILE_CREAM, C_STONE_LIGHT, trim_col)

	# Room partition walls (0.45m high so camera sees clearly inside every room)
	for div_i: int in [1, 2]:
		var pz: float = z_back + rd * float(div_i)
		_low_wall_x(matte, Vector3(-(corridor_half + room_w * 0.5), 0.0, pz), room_w, PART_WALL_H, PART_WALL_THICK, C_TILE_CREAM, C_STONE_LIGHT, trim_col)
		_low_wall_x(matte, Vector3(corridor_half + room_w * 0.5, 0.0, pz), room_w, PART_WALL_H, PART_WALL_THICK, C_TILE_CREAM, C_STONE_LIGHT, trim_col)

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
		_low_wall_z(matte, Vector3(wall_x, 0.0, z0 + stub_len * 0.5), stub_len, CORRIDOR_WALL_H, INNER_WALL_THICK, C_TILE_CREAM, C_STONE_LIGHT, trim_col)
		_low_wall_z(matte, Vector3(wall_x, 0.0, z1 - stub_len * 0.5), stub_len, CORRIDOR_WALL_H, INNER_WALL_THICK, C_TILE_CREAM, C_STONE_LIGHT, trim_col)

		# Flat green room sign plaque above the room's back pier/partition edge
		var plaque_x: float = side * (corridor_half + 0.55)
		var plaque_z: float = z0 + 0.14
		var label_txt: String = str(r_dict["label"])
		_add_sign_plaque(root, matte, metal if tier >= 4 else matte, Vector3(plaque_x, 1.04, plaque_z), Vector2(1.26, 0.36), label_txt, "", 60, 0, C_SIGN_GREEN, C_SIGN_CREAM, C_HANDOFF_TXT)

		# Room contents: Locked look vs Open look
		var st_id: String = str(r_dict["station_id"])
		var room_center := Vector3(side * (corridor_half + room_w * 0.5), 0.0, z_mid)
		if is_room_open(st_id):
			_build_open_room_props(matte, metal, glass, st_id, side, half_w, z0, z1, tier)
		else:
			_build_locked_room_marker(root, matte, metal, room_center, st_id, label_txt, tier, stage_num)


static func _locked_room_price_text(st_id: String, tier: int, stage_num: int) -> String:
	var cost: int = 0
	var tree := Engine.get_main_loop() as SceneTree
	if tree != null:
		var game := tree.root.get_node_or_null("Game")
		if game != null and game.has_method("get_stage_pads") and game.has_method("pad_cost"):
			var pads: Array = game.call("get_stage_pads", stage_num)
			for p_var in pads:
				if p_var is Dictionary:
					var pd: Dictionary = p_var
					if str(pd.get("station_unlock", "")) == st_id:
						cost = int(game.call("pad_cost", str(pd.get("id", ""))))
						break
	if cost <= 0:
		match st_id:
			"egg":
				cost = 6500
			"potato":
				cost = 14000
			"pickles":
				cost = 24000 if tier <= 2 else 96000
			_:
				cost = 6500
	# Format with Latin digits and comma grouping (e.g. 6,500 / 14,000 / 24,000 / 96,000)
	var s: String = str(cost)
	var out: String = ""
	var cnt: int = 0
	for idx: int in range(s.length() - 1, -1, -1):
		if cnt > 0 and cnt % 3 == 0:
			out = "," + out
		out = s[idx] + out
		cnt += 1
	return out


static func _build_locked_room_marker(
	root: Node3D,
	matte: LowPolyBuilder,
	metal: LowPolyBuilder,
	center: Vector3,
	st_id: String,
	room_label: String,
	tier: int,
	stage_num: int
) -> void:
	# Inlaid padlock plaque on the dark floor matching stage2/stage3 renders
	matte.add_box_grounded(Vector3(1.38, 0.018, 1.38), C_LOCK_PAD, Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.002, 0.0)))
	matte.add_box_grounded(Vector3(1.24, 0.021, 1.24), Color("#7B7E80"), Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.003, 0.0)))
	matte.add_box_grounded(Vector3(1.10, 0.024, 1.10), Color("#D7CEBC"), Transform3D(Basis.IDENTITY, center + Vector3(0.0, 0.004, 0.0)))

	# Detailed 3D padlock resting flat on upper part of plaque
	var lock_c := center + Vector3(0.0, 0.028, -0.20)
	metal.add_box_grounded(Vector3(0.32, 0.036, 0.25), Color("#5D6166"), Transform3D(Basis.IDENTITY, lock_c + Vector3(0.0, 0.0, 0.06)))
	metal.add_torus(0.11, 0.026, 6, 8, PI, Color("#888C91"), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), lock_c + Vector3(0.0, 0.016, -0.05)))
	metal.add_cylinder_grounded(0.032, 0.032, 0.042, 6, Color("#2D3033"), Transform3D(Basis.IDENTITY, lock_c + Vector3(0.0, 0.0, 0.07)))

	var lbl_font: Font = load(FONT_LABEL_PATH) if ResourceLoader.exists(FONT_LABEL_PATH) else null
	var price_lbl := Label3D.new()
	price_lbl.text = _locked_room_price_text(st_id, tier, stage_num)
	price_lbl.font = lbl_font
	price_lbl.font_size = 54
	price_lbl.pixel_size = 0.0036
	price_lbl.modulate = Color("#2A211B")
	price_lbl.outline_size = 0
	price_lbl.shaded = false
	price_lbl.double_sided = false
	price_lbl.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	price_lbl.position = center + Vector3(0.0, 0.032, 0.14)
	root.add_child(price_lbl)

	var name_lbl := Label3D.new()
	name_lbl.text = "غرفة %s" % room_label
	name_lbl.font = lbl_font
	name_lbl.font_size = 38
	name_lbl.pixel_size = 0.0032
	name_lbl.modulate = Color("#4A3D32")
	name_lbl.outline_size = 0
	name_lbl.shaded = false
	name_lbl.double_sided = false
	name_lbl.text_direction = TextServer.DIRECTION_RTL
	name_lbl.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	name_lbl.position = center + Vector3(0.0, 0.032, 0.38)
	root.add_child(name_lbl)


static func _add_copper_qidra(metal: LowPolyBuilder, matte: LowPolyBuilder, pos: Vector3, scale_v: float, body_col: Color) -> void:
	var profile: Array[Vector2] = [
		Vector2(0.0, 0.0),
		Vector2(0.11 * scale_v, 0.0),
		Vector2(0.18 * scale_v, 0.14 * scale_v),
		Vector2(0.17 * scale_v, 0.25 * scale_v),
		Vector2(0.10 * scale_v, 0.34 * scale_v),
		Vector2(0.13 * scale_v, 0.39 * scale_v),
		Vector2(0.09 * scale_v, 0.42 * scale_v),
		Vector2(0.0, 0.44 * scale_v),
	]
	metal.add_lathe(profile, 10, body_col, Transform3D(Basis.IDENTITY, pos))
	metal.add_cylinder_grounded(0.14 * scale_v, 0.14 * scale_v, 0.025 * scale_v, 10, C_BRASS, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.35 * scale_v, 0.0)))
	# Lid knob & ladle handle
	metal.add_sphere(0.032 * scale_v, 6, 4, C_BRASS, Vector3.ONE, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.46 * scale_v, 0.0)))
	matte.add_box_centered(Vector3(0.025, 0.24 * scale_v, 0.025), C_WOOD_DARK, Transform3D(Basis(Vector3.FORWARD, 0.35), pos + Vector3(0.09 * scale_v, 0.44 * scale_v, 0.0)))


static func _add_burlap_sack(matte: LowPolyBuilder, pos: Vector3, col: Color) -> void:
	var profile: Array[Vector2] = [
		Vector2(0.0, 0.0),
		Vector2(0.17, 0.0),
		Vector2(0.22, 0.14),
		Vector2(0.18, 0.30),
		Vector2(0.08, 0.38),
		Vector2(0.13, 0.44),
		Vector2(0.0, 0.42),
	]
	matte.add_lathe(profile, 8, col, Transform3D(Basis.IDENTITY, pos))
	matte.add_cylinder_grounded(0.09, 0.09, 0.03, 8, C_WOOD_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.36, 0.0)))


static func _add_wall_shelf(matte: LowPolyBuilder, pos: Vector3, size_xz: Vector2, rot_y: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, rot_y), pos)
	matte.add_box_centered(Vector3(size_xz.x, 0.04, size_xz.y), C_WOOD_LIGHT, xf)
	matte.add_box_centered(Vector3(0.05, 0.14, size_xz.y * 0.8), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(-size_xz.x * 0.38, -0.09, 0.0)))
	matte.add_box_centered(Vector3(0.05, 0.14, size_xz.y * 0.8), C_WOOD_DARK, xf * Transform3D(Basis.IDENTITY, Vector3(size_xz.x * 0.38, -0.09, 0.0)))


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
			# Counter along outer left wall with 3 copper ful qidras, wall shelf & bean sack
			var cnt_len: float = (z1 - z0) - 0.45
			var z_mid: float = (z0 + z1) * 0.5
			matte.add_box_grounded(Vector3(0.46, 0.68, cnt_len), C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z_mid)))
			matte.add_box_grounded(Vector3(0.50, 0.05, cnt_len + 0.04), C_MARBLE, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.68, z_mid)))
			for k: int in range(3):
				var qz: float = lerpf(z0 + 0.44, z1 - 0.44, float(k) / 2.0)
				_add_copper_qidra(metal, matte, Vector3(wall_x, 0.73, qz), 0.92, accent)
			# Wall shelf with spice bowls
			_add_wall_shelf(matte, Vector3(side * (half_w - 0.20), 1.18, z_mid), Vector2(0.95, 0.22), PI * 0.5)
			for j: int in range(3):
				var jz: float = z_mid - 0.30 + float(j) * 0.30
				matte.add_cylinder_grounded(0.06, 0.05, 0.14, 7, [C_TILE_RED, C_TILE_OCHRE, C_TILE_TEAL][j], Transform3D(Basis.IDENTITY, Vector3(side * (half_w - 0.20), 1.20, jz)))
			# Extra floor copper pot & bean sack in inner-back corner
			_add_copper_qidra(metal, matte, Vector3(side * (half_w - 0.88), 0.0, z0 + 0.34), 1.10, C_COPPER_DARK)
			_add_burlap_sack(matte, Vector3(wall_x + 0.48, 0.0, z1 - 0.36), Color("#B89766"))
		"egg":
			# Brass tea samovar counter along back-left + green cast-iron juice press + fruit crates
			var z_mid: float = (z0 + z1) * 0.5
			var cnt_x: float = side * (half_w - 0.34)
			matte.add_box_grounded(Vector3(0.46, 0.68, 1.35), C_WOOD, Transform3D(Basis.IDENTITY, Vector3(cnt_x, 0.0, z_mid)))
			matte.add_box_grounded(Vector3(0.50, 0.05, 1.40), C_SIGN_CREAM, Transform3D(Basis.IDENTITY, Vector3(cnt_x, 0.68, z_mid)))
			# Ornate lathed brass samovar
			var sam_pos := Vector3(cnt_x, 0.73, z0 + 0.46)
			var sam_prof: Array[Vector2] = [
				Vector2(0.0, 0.0), Vector2(0.14, 0.0), Vector2(0.09, 0.08),
				Vector2(0.17, 0.24), Vector2(0.15, 0.36), Vector2(0.08, 0.44),
				Vector2(0.11, 0.49), Vector2(0.06, 0.55), Vector2(0.0, 0.57),
			]
			metal.add_lathe(sam_prof, 10, C_BRASS, Transform3D(Basis.IDENTITY, sam_pos))
			metal.add_torus(0.09, 0.018, 5, 8, TAU, C_COPPER, Transform3D(Basis.IDENTITY, sam_pos + Vector3(0.0, 0.28, 0.14)))
			# Brass tray with tea glasses
			metal.add_cylinder_grounded(0.18, 0.16, 0.025, 8, C_GOLD, Transform3D(Basis.IDENTITY, Vector3(cnt_x, 0.73, z_mid)))
			for g_i: int in range(3):
				glass.add_cylinder_grounded(0.032, 0.025, 0.10, 6, Color(0.88, 0.42, 0.16, 0.8), Transform3D(Basis.IDENTITY, Vector3(cnt_x + (float(g_i) - 1.0) * 0.06, 0.755, z_mid)))
			# Green manual juice press on front corner of counter
			var jp_pos := Vector3(cnt_x, 0.73, z1 - 0.46)
			matte.add_box_grounded(Vector3(0.26, 0.06, 0.26), C_SHUTTER, Transform3D(Basis.IDENTITY, jp_pos))
			matte.add_cylinder_grounded(0.03, 0.03, 0.38, 6, C_SHUTTER, Transform3D(Basis.IDENTITY, jp_pos + Vector3(0.0, 0.06, -0.07)))
			metal.add_cylinder_grounded(0.09, 0.08, 0.16, 8, C_MARBLE_VEIN, Transform3D(Basis.IDENTITY, jp_pos + Vector3(0.0, 0.18, 0.02)))
			metal.add_torus(0.10, 0.018, 5, 8, TAU, C_SHUTTER, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), jp_pos + Vector3(0.0, 0.46, 0.0)))
			# Crate of oranges beside counter
			matte.add_box_grounded(Vector3(0.36, 0.22, 0.36), C_WOOD_LIGHT, Transform3D(Basis.IDENTITY, Vector3(side * (half_w - 0.86), 0.0, z1 - 0.34)))
			for ok: int in range(4):
				matte.add_sphere(0.055, 5, 4, Color("#E58528"), Vector3.ONE, Transform3D(Basis.IDENTITY, Vector3(side * (half_w - 0.86) + (float(ok % 2) - 0.5) * 0.11, 0.23, z1 - 0.34 + (float(ok / 2) - 0.5) * 0.11)))
			_add_wall_shelf(matte, Vector3(side * (half_w - 0.20), 1.24, z_mid), Vector2(1.0, 0.22), PI * 0.5)
		"potato":
			# Potato fryer cabinet + oil vat + wire baskets + potato sacks & crates
			var z_mid: float = (z0 + z1) * 0.5
			matte.add_box_grounded(Vector3(0.48, 0.72, 1.20), C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z_mid)))
			metal.add_box_grounded(Vector3(0.44, 0.08, 0.90), C_MARBLE_VEIN, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.72, z_mid)))
			# Deep fryer oil vat & 2 wire baskets
			matte.add_box_grounded(Vector3(0.32, 0.04, 0.58), Color("#D89D32"), Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.80, z_mid)))
			for bi: int in range(2):
				var bz: float = z_mid - 0.15 + float(bi) * 0.30
				metal.add_box_grounded(Vector3(0.22, 0.11, 0.20), C_IRON, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.82, bz)))
				matte.add_sphere(0.07, 5, 4, Color("#E8B948"), Vector3(1.1, 0.6, 1.0), Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.86, bz)))
			# Plump burlap potato sacks & oil can in corners
			_add_burlap_sack(matte, Vector3(side * (half_w - 0.82), 0.0, z0 + 0.34), Color("#C69B56"))
			_add_burlap_sack(matte, Vector3(side * (half_w - 0.42), 0.0, z0 + 0.34), Color("#B88B4A"))
			metal.add_cylinder_grounded(0.13, 0.13, 0.36, 8, C_BRASS_DARK, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z1 - 0.30)))
			_add_wall_shelf(matte, Vector3(side * (half_w - 0.20), 1.24, z_mid), Vector2(0.95, 0.22), PI * 0.5)
		"pickles":
			# Oak pickle barrels + tiered wooden rack with colorful glass pickle jars
			var z_mid: float = (z0 + z1) * 0.5
			for k: int in range(2):
				var bx: float = side * (half_w - 0.46 - float(k) * 0.48)
				var barrel_prof: Array[Vector2] = [
					Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.21, 0.26),
					Vector2(0.16, 0.52), Vector2(0.0, 0.52),
				]
				matte.add_lathe(barrel_prof, 8, C_WOOD, Transform3D(Basis.IDENTITY, Vector3(bx, 0.0, z0 + 0.34)))
				metal.add_cylinder_grounded(0.205, 0.205, 0.04, 8, C_IRON, Transform3D(Basis.IDENTITY, Vector3(bx, 0.14, z0 + 0.34)))
				metal.add_cylinder_grounded(0.205, 0.205, 0.04, 8, C_IRON, Transform3D(Basis.IDENTITY, Vector3(bx, 0.36, z0 + 0.34)))
			# Tiered jar shelf along right wall
			matte.add_box_grounded(Vector3(0.40, 0.64, 1.05), C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z_mid + 0.18)))
			_add_wall_shelf(matte, Vector3(side * (half_w - 0.22), 1.08, z_mid + 0.18), Vector2(0.95, 0.24), PI * 0.5)
			var jar_cols: Array[Color] = [Color(0.85, 0.26, 0.24, 0.8), Color(0.44, 0.72, 0.28, 0.8), Color(0.92, 0.68, 0.22, 0.8)]
			for ji: int in range(6):
				var jz: float = z_mid - 0.24 + float(ji % 3) * 0.30
				var jy: float = 0.64 if ji < 3 else 1.10
				var jx: float = wall_x if ji < 3 else side * (half_w - 0.22)
				glass.add_cylinder_grounded(0.085, 0.085, 0.22, 7, jar_cols[ji % 3], Transform3D(Basis.IDENTITY, Vector3(jx, jy, jz)))
				metal.add_cylinder_grounded(0.075, 0.075, 0.03, 7, C_BRASS, Transform3D(Basis.IDENTITY, Vector3(jx, jy + 0.22, jz)))
		"bakery":
			# Two multi-tier wooden bread racks with golden baladi loaves + flour sacks + dough paddle
			for rk_z: float in [z0 + 0.36, z1 - 0.36]:
				var rx: float = side * (half_w - 0.42)
				for post_dx: float in [-0.24, 0.24]:
					matte.add_box_grounded(Vector3(0.05, 1.12, 0.05), C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(rx + post_dx, 0.0, rk_z - 0.18)))
					matte.add_box_grounded(Vector3(0.05, 1.12, 0.05), C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(rx + post_dx, 0.0, rk_z + 0.18)))
				for sh_y: float in [0.32, 0.66, 1.00]:
					matte.add_box_grounded(Vector3(0.54, 0.04, 0.42), C_WOOD_LIGHT, Transform3D(Basis.IDENTITY, Vector3(rx, sh_y, rk_z)))
					for lx: float in [-0.13, 0.13]:
						matte.add_cylinder_grounded(0.11, 0.11, 0.035, 7, C_BREAD, Transform3D(Basis.IDENTITY, Vector3(rx + lx, sh_y + 0.04, rk_z)))
			_add_burlap_sack(matte, Vector3(side * (half_w - 0.96), 0.0, z0 + 0.34), C_AWN_CREAM)
			_add_burlap_sack(matte, Vector3(side * (half_w - 0.96), 0.0, z1 - 0.34), C_AWN_CREAM)
		"taameya":
			# Wooden prep counter, large green taameya batter bowl, oil tins & herb crates
			var z_mid: float = (z0 + z1) * 0.5
			matte.add_box_grounded(Vector3(0.44, 0.58, 0.86), C_WOOD, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z0 + 0.52)))
			var bowl_prof: Array[Vector2] = [
				Vector2(0.0, 0.0), Vector2(0.12, 0.0), Vector2(0.20, 0.14), Vector2(0.18, 0.15), Vector2(0.0, 0.08)
			]
			matte.add_lathe(bowl_prof, 8, C_WOOD_LIGHT, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.58, z0 + 0.38)))
			matte.add_sphere(0.15, 6, 4, Color("#4F7B32"), Vector3(1.0, 0.55, 1.0), Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.68, z0 + 0.38)))
			metal.add_cylinder_grounded(0.12, 0.12, 0.24, 8, C_COPPER, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.58, z0 + 0.72)))
			# Brass oil tins & herb crate in front corner
			metal.add_box_grounded(Vector3(0.24, 0.34, 0.24), C_BRASS, Transform3D(Basis.IDENTITY, Vector3(wall_x, 0.0, z1 - 0.32)))
			metal.add_box_grounded(Vector3(0.22, 0.30, 0.22), C_GOLD_DARK, Transform3D(Basis.IDENTITY, Vector3(side * (half_w - 0.68), 0.0, z1 - 0.32)))
			_add_wall_shelf(matte, Vector3(side * (half_w - 0.20), 1.18, z_mid), Vector2(0.95, 0.22), PI * 0.5)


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
	# Carved corner pilasters on mashrabiya frame + filigree gold bosses
	for sx: float in [-0.045, 0.045]:
		metal.add_box_grounded(Vector3(0.025, 1.12, 0.025), C_GOLD_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(sx, 0.08, -0.56)))
		metal.add_box_grounded(Vector3(0.025, 1.12, 0.025), C_GOLD_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(sx, 0.08, 0.56)))
	metal.add_sphere(0.055, 6, 4, C_GOLD, Vector3.ONE, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 1.38, -0.62)))
	metal.add_sphere(0.055, 6, 4, C_GOLD, Vector3.ONE, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 1.38, 0.62)))
	# Finer wooden lattice crossbars inside mashrabiya frame for rich silhouette
	for ri: int in range(5):
		var rz: float = lerpf(-0.46, 0.46, float(ri) / 4.0)
		matte.add_box_grounded(Vector3(0.03, 1.06, 0.03), C_WOOD_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.14, rz)))
	for ry: int in range(4):
		var y_bar: float = lerpf(0.28, 1.06, float(ry) / 3.0)
		matte.add_box_grounded(Vector3(0.03, 0.03, 1.18), C_WOOD_DARK, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, y_bar, 0.0)))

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

	# Slatted wooden sidewalk bench with iron armrests on the left side of the entrance
	var bench_pos := Vector3(-minf(half_w - 1.2, 3.10), 0.0, z_front + 0.92)
	for sl_z: float in [-0.12, 0.0, 0.12]:
		matte.add_box_grounded(Vector3(1.38, 0.045, 0.10), C_WOOD, Transform3D(Basis.IDENTITY, bench_pos + Vector3(0.0, 0.42, sl_z)))
	for bk_y: float in [0.54, 0.68]:
		matte.add_box_grounded(Vector3(1.38, 0.10, 0.05), C_WOOD, Transform3D(Basis.IDENTITY, bench_pos + Vector3(0.0, bk_y, -0.20)))
	for sx: float in [-0.58, 0.58]:
		metal.add_box_grounded(Vector3(0.06, 0.44, 0.42), C_IRON, Transform3D(Basis.IDENTITY, bench_pos + Vector3(sx, 0.0, 0.0)))
		metal.add_box_grounded(Vector3(0.05, 0.22, 0.36), C_IRON, Transform3D(Basis.IDENTITY, bench_pos + Vector3(sx, 0.44, -0.02)))

	# Vegetable crate stand on the right sidewalk (clear of delivery stand at x=3.45 in Tiers 4-5)
	var veg_x: float = minf(half_w - 0.72, 5.15) if tier >= 4 else minf(half_w - 0.58, 4.10)
	var veg_pos := Vector3(veg_x, 0.0, z_front + 0.92)
	matte.add_box_grounded(Vector3(1.06, 0.56, 0.62), C_WOOD_DARK, Transform3D(Basis.IDENTITY, veg_pos))
	matte.add_box_grounded(Vector3(1.12, 0.05, 0.68), C_WOOD_LIGHT, Transform3D(Basis.IDENTITY, veg_pos + Vector3(0.0, 0.56, 0.0)))
	var crate_cols: Array[Color] = [Color("#C83E2B"), Color("#568238"), Color("#E09B32")]
	for ci: int in range(3):
		var cx: float = -0.34 + float(ci) * 0.34
		matte.add_box_grounded(Vector3(0.30, 0.14, 0.44), C_WOOD, Transform3D(Basis.IDENTITY, veg_pos + Vector3(cx, 0.61, 0.0)))
		for p_k: int in range(4):
			var px: float = (float(p_k % 2) - 0.5) * 0.11
			var pz: float = (float(p_k / 2) - 0.5) * 0.14
			matte.add_sphere(0.068, 6, 4, crate_cols[ci], Vector3.ONE, Transform3D(Basis.IDENTITY, veg_pos + Vector3(cx + px, 0.78, pz)))
	_add_sign_plaque(root, matte, matte, veg_pos + Vector3(0.0, 0.98, 0.0), Vector2(0.76, 0.22), "خضار طازة", "", 36, 0, C_SIGN_GREEN, C_SIGN_CREAM, C_HANDOFF_TXT)

	# Ornate street lamps flanking the sidewalk outside the front corners
	for sd: float in [-1.0, 1.0]:
		var lp_pos := Vector3(sd * (half_w + 0.65), 0.0, z_front + 1.50)
		metal.add_cylinder_grounded(0.14, 0.20, 0.26, 8, C_IRON, Transform3D(Basis.IDENTITY, lp_pos))
		metal.add_cylinder_grounded(0.055, 0.085, 2.35, 8, C_IRON, Transform3D(Basis.IDENTITY, lp_pos))
		metal.add_torus(0.11, 0.022, 5, 8, TAU, C_IRON, Transform3D(Basis.IDENTITY, lp_pos + Vector3(0.0, 2.24, 0.0)))
		metal.add_box_centered(Vector3(0.30, 0.06, 0.30), C_IRON, Transform3D(Basis.IDENTITY, lp_pos + Vector3(0.0, 2.38, 0.0)))
		matte.add_cylinder_grounded(0.13, 0.10, 0.26, 6, C_LANTERN_GLOW, Transform3D(Basis.IDENTITY, lp_pos + Vector3(0.0, 2.41, 0.0)))
		metal.add_cone_centered(0.18, 0.16, 6, C_IRON, Transform3D(Basis.IDENTITY, lp_pos + Vector3(0.0, 2.74, 0.0)))
		metal.add_sphere(0.04, 6, 4, C_GOLD if tier >= 4 else C_IRON, Vector3.ONE, Transform3D(Basis.IDENTITY, lp_pos + Vector3(0.0, 2.84, 0.0)))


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
	var top_col: Color = C_MARBLE
	var rim_col: Color = C_GOLD if tier >= 5 else (C_BRASS if tier >= 4 else C_WOOD_LIGHT)
	var leg_col: Color = C_WOOD_DARK
	# Cream marble tabletop + molded rim + lathed pedestal + 4 splayed feet
	b.add_cylinder_grounded(0.56, 0.56, 0.055, 16, top_col, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.68, 0.0)))
	b.add_cylinder_grounded(0.58, 0.58, 0.03, 16, rim_col, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.655, 0.0)))
	var ped_prof: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.28, 0.0), Vector2(0.24, 0.05),
		Vector2(0.075, 0.12), Vector2(0.055, 0.34), Vector2(0.085, 0.44),
		Vector2(0.06, 0.65), Vector2(0.0, 0.66),
	]
	b.add_lathe(ped_prof, 10, leg_col, Transform3D.IDENTITY)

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
		b.add_cylinder_grounded(0.19, 0.17, 0.055, 12, sc, Transform3D(Basis.IDENTITY, o + Vector3(0.0, 0.38, 0.0)))
		b.add_cylinder_grounded(0.175, 0.175, 0.03, 12, C_WOOD, Transform3D(Basis.IDENTITY, o + Vector3(0.0, 0.355, 0.0)))
		for lx: float in [-0.09, 0.09]:
			for lz: float in [-0.09, 0.09]:
				b.add_cylinder_grounded(0.022, 0.026, 0.36, 6, C_WOOD_DARK, Transform3D(Basis.IDENTITY, o + Vector3(lx, 0.0, lz)))
	return b.commit()


static func _build_vip_table_unit_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	# Marble tabletop + gold rim + 4 turned legs + central stretcher
	b.add_box_grounded(Vector3(1.44, 0.065, 0.88), C_MARBLE, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.70, 0.0)))
	b.add_box_grounded(Vector3(1.48, 0.032, 0.92), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.672, 0.0)))
	for sx: float in [-0.56, 0.56]:
		for sz: float in [-0.30, 0.30]:
			b.add_cylinder_grounded(0.038, 0.048, 0.68, 6, C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(sx, 0.0, sz)))
	b.add_box_grounded(Vector3(1.06, 0.04, 0.05), C_GOLD_DARK, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.0)))

	# 6 upholstered dining chairs (3 per long side) with seat cushions, 4 legs & curved backs
	for side_z: float in [-1.0, 1.0]:
		for idx: int in range(3):
			var cx: float = (float(idx) - 1.0) * 0.46
			var cz: float = side_z * 0.66
			var seat_col: Color = C_CRIMSON if ((idx + (0 if side_z < 0.0 else 1)) % 2 == 0) else C_TEAL_VIP
			b.add_box_grounded(Vector3(0.32, 0.065, 0.32), seat_col, Transform3D(Basis.IDENTITY, Vector3(cx, 0.38, cz)))
			b.add_box_grounded(Vector3(0.32, 0.38, 0.055), seat_col, Transform3D(Basis.IDENTITY, Vector3(cx, 0.44, cz + side_z * 0.14)))
			b.add_box_grounded(Vector3(0.34, 0.04, 0.06), C_GOLD, Transform3D(Basis.IDENTITY, Vector3(cx, 0.82, cz + side_z * 0.14)))
			for lx: float in [-0.12, 0.12]:
				for lz: float in [-0.12, 0.12]:
					b.add_cylinder_grounded(0.022, 0.024, 0.38, 5, C_WOOD_DARK, Transform3D(Basis.IDENTITY, Vector3(cx + lx, 0.0, cz + lz)))
	return b.commit()


static func _build_table_plates_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	b.add_cylinder_grounded(0.14, 0.11, 0.03, 10, C_BOWL, Transform3D(Basis.IDENTITY, Vector3(-0.11, 0.0, 0.04)))
	b.add_cylinder_grounded(0.10, 0.08, 0.04, 10, C_FUL_BROWN, Transform3D(Basis.IDENTITY, Vector3(-0.11, 0.02, 0.04)))
	b.add_cylinder_grounded(0.12, 0.12, 0.035, 10, C_BREAD, Transform3D(Basis.IDENTITY, Vector3(0.13, 0.0, -0.05)))
	b.add_cylinder_grounded(0.04, 0.032, 0.075, 8, C_GOLD, Transform3D(Basis.IDENTITY, Vector3(0.14, 0.0, 0.12)))
	b.add_cylinder_grounded(0.075, 0.06, 0.025, 8, C_BOWL, Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.0, -0.14)))
	return b.commit()


static func _build_planter_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	var pot_prof: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(0.16, 0.0), Vector2(0.22, 0.24),
		Vector2(0.25, 0.28), Vector2(0.22, 0.30), Vector2(0.0, 0.27),
	]
	b.add_lathe(pot_prof, 10, C_TERRACOTTA, Transform3D.IDENTITY)
	for i: int in range(8):
		var a: float = float(i) / 8.0 * TAU
		var lcol: Color = C_LEAF if (i % 2 == 0) else C_LEAF_LIGHT
		var lbasis := Basis.from_euler(Vector3(sin(a) * 0.42, 0.0, -cos(a) * 0.42))
		b.add_cone_centered(0.11, 0.50, 6, lcol, Transform3D(lbasis, Vector3(cos(a) * 0.12, 0.46, sin(a) * 0.12)))
	b.add_cone_centered(0.10, 0.48, 6, C_LEAF_LIGHT, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.0)))
	return b.commit()


static func _build_lantern_body_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	b.add_box_centered(Vector3(0.18, 0.04, 0.18), C_IRON, Transform3D.IDENTITY)
	b.add_cone_centered(0.15, 0.12, 6, C_IRON, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.30, 0.0)))
	b.add_sphere(0.035, 6, 4, C_GOLD, Vector3.ONE, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, 0.0)))
	for ci: int in range(4):
		var ang: float = float(ci) * PI * 0.5 + PI * 0.25
		b.add_box_centered(Vector3(0.022, 0.24, 0.022), C_IRON, Transform3D(Basis.IDENTITY, Vector3(cos(ang) * 0.09, 0.14, sin(ang) * 0.09)))
	return b.commit()


static func _build_lantern_glass_mesh() -> ArrayMesh:
	var b := LowPolyBuilder.new()
	b.add_cylinder_centered(0.09, 0.075, 0.20, 8, C_LANTERN_GLOW, Transform3D.IDENTITY)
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
	matte.add_box_grounded(Vector3(len_x + 0.03, 0.08, thick + 0.03), C_STONE_DARK, Transform3D(Basis.IDENTITY, pos))
	matte.add_box_grounded(Vector3(len_x + 0.05, 0.075, thick + 0.06), cap_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h, 0.0)))
	if h >= 0.60:
		matte.add_box_grounded(Vector3(len_x + 0.02, 0.16, thick + 0.02), trim_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h * 0.56, 0.0)))
		var tile_n: int = maxi(2, int(floor(len_x / 0.36)))
		var step_x: float = len_x / float(tile_n)
		for ti: int in range(tile_n):
			var tx: float = -len_x * 0.5 + step_x * (float(ti) + 0.5)
			var t_col: Color = C_TILE_CREAM if (ti % 2 == 0) else C_RUG_OCHRE
			matte.add_box_grounded(Vector3(step_x * 0.56, 0.10, thick + 0.03), t_col, Transform3D(Basis.IDENTITY, pos + Vector3(tx, h * 0.56 + 0.03, 0.0)))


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
	matte.add_box_grounded(Vector3(thick + 0.03, 0.08, len_z + 0.03), C_STONE_DARK, Transform3D(Basis.IDENTITY, pos))
	matte.add_box_grounded(Vector3(thick + 0.06, 0.075, len_z + 0.05), cap_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h, 0.0)))
	if h >= 0.60:
		matte.add_box_grounded(Vector3(thick + 0.02, 0.16, len_z + 0.02), trim_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h * 0.56, 0.0)))
		var tile_n: int = maxi(2, int(floor(len_z / 0.36)))
		var step_z: float = len_z / float(tile_n)
		for ti: int in range(tile_n):
			var tz: float = -len_z * 0.5 + step_z * (float(ti) + 0.5)
			var t_col: Color = C_TILE_CREAM if (ti % 2 == 0) else C_RUG_OCHRE
			matte.add_box_grounded(Vector3(thick + 0.03, 0.10, step_z * 0.56), t_col, Transform3D(Basis.IDENTITY, pos + Vector3(0.0, h * 0.56 + 0.03, tz)))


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


static func _get_dining_tile_tex(key: String, base: Color, pattern: Color, grout: Color, center_dot: Color) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz: int = 128
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(base)
	var cell: int = 32
	for ty: int in range(4):
		for tx: int in range(4):
			var ox: int = tx * cell
			var oy: int = ty * cell
			img.fill_rect(Rect2i(ox, oy, cell, 1), grout)
			img.fill_rect(Rect2i(ox, oy, 1, cell), grout)
			# Geometric rosette / diamond motif per tile
			for dy: int in range(-9, 10):
				var span: int = 9 - absi(dy)
				img.fill_rect(Rect2i(ox + 16 - span, oy + 16 + dy, span * 2 + 1, 1), pattern)
			for dy: int in range(-5, 6):
				var span: int = 5 - absi(dy)
				img.fill_rect(Rect2i(ox + 16 - span, oy + 16 + dy, span * 2 + 1, 1), base)
			img.fill_rect(Rect2i(ox + 14, oy + 14, 4, 4), center_dot)
	img.generate_mipmaps()
	_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


static func _get_border_tile_tex(key: String, col_a: Color, col_b: Color, col_c: Color, cream: Color) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var sz: int = 64
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(cream)
	img.fill_rect(Rect2i(0, 4, sz, 6), col_a)
	img.fill_rect(Rect2i(0, sz - 10, sz, 6), col_a)
	for i: int in range(4):
		var cx: int = i * 16 + 8
		for dy: int in range(-7, 8):
			var span: int = 7 - absi(dy)
			img.fill_rect(Rect2i(cx - span, sz / 2 + dy, span * 2 + 1, 1), col_b if (i % 2 == 0) else col_c)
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
	img.fill_rect(Rect2i(0, 64, sz, 2), gold)
	img.fill_rect(Rect2i(64, 0, 2, sz), gold)
	for k: int in range(28):
		var vx: int = (k * 17) % (sz - 14)
		var vy: int = (k * 29) % (sz - 6)
		img.fill_rect(Rect2i(vx, vy, 12, 1), vein)
		img.fill_rect(Rect2i(vx + 3, vy + 1, 8, 1), vein)
	img.generate_mipmaps()
	_tex_cache[key] = ImageTexture.create_from_image(img)
	return _tex_cache[key]


static func _get_rug_tex(key: String, base: Color, border: Color, accent: Color, cream: Color) -> ImageTexture:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var w: int = 512
	var h: int = 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(cream)
	img.fill_rect(Rect2i(8, 8, w - 16, h - 16), border)
	# Repeating geometric ticks in the ochre border
	for ix: int in range(16, w - 16, 16):
		img.fill_rect(Rect2i(ix, 11, 6, 4), accent)
		img.fill_rect(Rect2i(ix, h - 15, 6, 4), accent)
	img.fill_rect(Rect2i(20, 20, w - 40, h - 40), base)
	img.fill_rect(Rect2i(26, 26, w - 52, 3), cream)
	img.fill_rect(Rect2i(26, h - 29, w - 52, 3), cream)
	img.fill_rect(Rect2i(26, 26, 3, h - 52), cream)
	img.fill_rect(Rect2i(w - 29, 26, 3, h - 52), cream)

	# Central large diamond medallion + 4 flanking diamonds
	var centers: Array[int] = [w / 2, w / 4, (3 * w) / 4, w / 6, (5 * w) / 6]
	for idx: int in range(centers.size()):
		var cx: int = centers[idx]
		var rx: int = 48 if idx == 0 else (20 if idx <= 2 else 12)
		var ry: int = 34 if idx == 0 else (15 if idx <= 2 else 10)
		for dy: int in range(-ry, ry + 1):
			var span: int = int(float(rx) * (1.0 - absf(float(dy)) / float(ry + 1)))
			img.fill_rect(Rect2i(cx - span, h / 2 + dy, span * 2 + 1, 1), cream)
		var mrx: int = rx - 5
		var mry: int = ry - 4
		for dy: int in range(-mry, mry + 1):
			var span: int = int(float(mrx) * (1.0 - absf(float(dy)) / float(mry + 1)))
			img.fill_rect(Rect2i(cx - span, h / 2 + dy, span * 2 + 1, 1), border)
		var irx: int = rx - 11
		var iry: int = ry - 8
		if irx > 2 and iry > 2:
			for dy: int in range(-iry, iry + 1):
				var span: int = int(float(irx) * (1.0 - absf(float(dy)) / float(iry + 1)))
				img.fill_rect(Rect2i(cx - span, h / 2 + dy, span * 2 + 1, 1), accent)
		var crx: int = rx - 20
		var cry: int = ry - 15
		if crx > 2 and cry > 2:
			for dy: int in range(-cry, cry + 1):
				var span: int = int(float(crx) * (1.0 - absf(float(dy)) / float(cry + 1)))
				img.fill_rect(Rect2i(cx - span, h / 2 + dy, span * 2 + 1, 1), base)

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
